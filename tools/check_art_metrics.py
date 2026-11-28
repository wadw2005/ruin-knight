#!/usr/bin/env python3
"""附录 B 十二项初值校准：能量化项自动量测（ruin-knight）。

规则来源
--------
- docs/style-bible.md:516-531（附录 B「第 07 课统一校准」十二项）。
- docs/style-bible.md:136-148（A/B/C/D/E 颜色角色）。
- docs/backlog.md:243（RK-020 九张背景实测口径：合成带 y116..147、危险色 32×32 分块）。
- docs/GDD.md:728（60 FPS 验收 >=58）。

量测口径（与 RK-020 记录一致，便于对照）
--------------------------------------
- 合成：far -> mid -> near 依次以 alpha==255 覆盖（同 out/rk020/compare_old_vs_current.py）。
- 明度：0.2126R + 0.7152G + 0.0722B（0..1）。
- 饱和度：chroma/255 = (max(R,G,B) - min(R,G,B)) / 255（RK-020 用户裁定口径，§3.6）。
- 角色/背景明度差：合成带 y116..147 平均明度 vs 玩家待机 f0 不透明像素平均明度。

状态（2026-11-15 门禁整改，用户裁定 Q4=A「看不见就不能算通过」）
----------------------------------------------------------------
    PASS     机器判据满足
    FAIL     机器判据越界（退出码 1）
    WARN     FAIL 命中 tools/art_metrics_allow.txt 的已裁定例外
    BLOCKED  本环境无法验证（缺运行时接线 / 需人工），不影响退出码，
             但汇总**首行强制**打印「未验证 N 项」，并且必须登记 docs/bugs.md

十二项与判定
------------
    M1  敌人帧画布 32x32（Boss 64x64，style-bible §1 裁定）        机器（FAIL）
    M2  主调石族面积 >=70%（入库截图口径，石族 = A/B + 三个过渡色）  机器（缺图即 FAIL）
    M3  强调 E 面积 <=5%（入库截图口径）                            机器（缺图即 FAIL）
    M4  单角色用色 <=8（逐文件，另报同主体并集）                    机器（FAIL）
    M5  单瓦片用色 <=4（按 PNG 尺寸 16x16 认单瓦片，图集不判）       机器（FAIL）
    M6  白色连续面积 <=4 px（4 邻接连通块）                         机器（FAIL）
    M7  角色/背景明度差 >=20%                                      机器（FAIL）
    M8  背景危险色 32x32 分块 = 0                                  机器（FAIL）
    M9  背景层次「远层平均饱和度最低」（RK-020 裁定替代对比度降 10%） 机器（FAIL）
    M10 苔鸦 telegraph 首帧多停 1 tick：数据取自 anim_table.telegraph  数据 FAIL / 无运行时 BLOCKED
    M11 检查点亮起 3 帧@10fps：data/props/checkpoint_pillar.tres + 运行时 play("light")  机器（FAIL）
    M12 剪影识别 2 秒：读 tools/human_signoff.txt                      已签 PASS / 未签 BLOCKED

白名单：tools/art_metrics_allow.txt，行格式  M4 <路径或通配> 理由，
命中的 FAIL 降级为 WARN（只用于已裁定的例外，不用于掩盖新问题）。

用法:
    python tools/check_art_metrics.py
    python tools/check_art_metrics.py --json
    python tools/check_art_metrics.py --screenshot docs/evidence/rk023_l1_art_320x180.png

退出码: 0 = 无 FAIL（可能含 BLOCKED）; 1 = 有 FAIL; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import math
import re
import sys
from pathlib import Path
from typing import Sequence

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_asset_names import SHEET, collect, png_size  # noqa: E402
from pixelize import PixelizeError, load_rgba  # noqa: E402

import numpy as np  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2

A_COLOR = (0x8B, 0x9B, 0xB4)
B_COLOR = (0x3A, 0x44, 0x66)
STONE = [(0xC0, 0xCB, 0xDC), A_COLOR, (0x5A, 0x69, 0x88), B_COLOR, (0x26, 0x2B, 0x44)]
MOSS = [(0x63, 0xC7, 0x4D), (0x3E, 0x89, 0x48), (0x26, 0x5C, 0x42), (0x19, 0x3C, 0x3E)]
E_COLOR = (0xE4, 0x3B, 0x44)
DANGER = [(0xE4, 0x3B, 0x44), (0xF7, 0x76, 0x22), (0xFE, 0xAE, 0x34), (0xA2, 0x26, 0x33)]
WHITE = (0xFF, 0xFF, 0xFF)
BAND_ROWS = (116, 148)          # 与 RK-020 一致，含 116 不含 148
BG_SETS = (
    ("l1_temple", "assets/backgrounds/l1_temple", "bg_l1"),
    ("l2_ruin", "assets/backgrounds/l2_ruin", "bg_l2"),
    ("boss", "assets/backgrounds/boss", "bg_boss"),
)
PLAYER_IDLE = "assets/sprites/player/player_idle_sheet_4f_32x32.png"
FRAME_CANVAS = {"boss": (64, 64)}   # 其余敌人 32x32
# 量测口径 = 入库截图 docs/evidence/rk023_l1_art_320x180.png（out/ 被 .gitignore，新克隆里没有副本，不能作为口径）。
DEFAULT_SCREENSHOT = "docs/evidence/rk023_l1_art_320x180.png"
SIGN_OFF_FILE = "tools/human_signoff.txt"
ANIM_TABLE = "data/anim_table.tres"
CHECKPOINT_PROP = "data/props/checkpoint_pillar.tres"
SHOT_SIZE = (320, 180)          # M2/M3 量测口径固定 320x180（style-bible §1 基础分辨率）
# FPS 允许集唯一来源：生成器/运行时/合同测试共用的 const FPS_ALLOWED（BUG-112 收口）。
# 改前这里写死一份元组、生成器/player/contract 各写一份，四处静默分叉。
FPS_SOURCE = "scripts/shared/anim_consts.gd"
FPS_ALLOWED_RE = re.compile(r"^const\s+FPS_ALLOWED\b[^\n=]*=\s*\[([^\]]*)\]", re.MULTILINE)
# 只认「定义」（const/var = [...]），不认 .has()/.size() 之类引用；全仓定义只允许出现在 FPS_SOURCE。
FPS_DEF_RE = re.compile(r"^\s*(?:const|var)\s+FPS_ALLOWED\b[^\n=]*=\s*\[", re.MULTILINE)
# 换名复制也拦：任何 .gd 出现完整允许集字面量都算副本（BUG-112 审计补强）。
FPS_LITERAL_RE = re.compile(r"\[\s*4\.0\s*,\s*6\.0\s*,\s*8\.0\s*,\s*10\.0\s*,\s*12\.0\s*\]")


def lum01(rgb: np.ndarray) -> np.ndarray:
    arr = rgb.astype(np.float64) / 255.0
    return arr[..., 0] * 0.2126 + arr[..., 1] * 0.7152 + arr[..., 2] * 0.0722


def chroma01(rgb: np.ndarray) -> np.ndarray:
    arr = rgb.astype(np.float64)
    return (arr.max(axis=-1) - arr.min(axis=-1)) / 255.0


def ratio_of(img: np.ndarray, colors: Sequence[tuple[int, int, int]]) -> float:
    rgb = img[:, :, :3].reshape(-1, 3)
    total = rgb.shape[0]
    if not total:
        return 0.0
    mask = np.zeros(total, dtype=bool)
    for color in colors:
        mask |= (rgb == np.array(color, dtype=np.uint8)).all(axis=1)
    return float(mask.sum()) / total


def max_white_block(img: np.ndarray) -> tuple[int, int]:
    """返回 (最长白边, 最大白块像素数) —— 同一事实两套口径，不再由面积最大块代报边长。

    side  = 所有纯白 4 邻接连通块里最大的 bbox 边长（检测「是否有一道 ≥5px 白边」）；
    count = 所有纯白连通块里最大的像素面积（M6 判据 count <= 4 用这个值）。
    改前以面积最大的块同时报边与面积，2x2+1x3 会报 side=2（真长边为 3），
    导致「最长白边」这个 detail 数值说假话（历史遗留：同一事实两套口径）。
    """
    mask = ((img[:, :, :3] == np.array(WHITE, dtype=np.uint8)).all(axis=2)) & (img[:, :, 3] == 255)
    seen = np.zeros_like(mask, dtype=bool)
    side_best = 0
    count_best = 0
    h, w = mask.shape
    for y in range(h):
        for x in range(w):
            if not mask[y, x] or seen[y, x]:
                continue
            stack = [(y, x)]
            seen[y, x] = True
            ys, xs = [], []
            while stack:
                cy, cx = stack.pop()
                ys.append(cy)
                xs.append(cx)
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            side = max(max(ys) - min(ys), max(xs) - min(xs)) + 1
            side_best = max(side_best, side)
            count_best = max(count_best, len(ys))
    return side_best, count_best


def frames_of(stem: str) -> int:
    match = SHEET.match(stem)
    return int(match["n"]) if match else 1


def subject_of(rel: Path) -> str:
    parts = rel.parts
    if len(parts) >= 4 and parts[1] == "sprites":
        return parts[3] if parts[2] == "enemies" else parts[2]
    return parts[-2] if len(parts) >= 2 else ""


def danger_blocks(img: np.ndarray) -> tuple[int, int]:
    rgb = img[:, :, :3]
    mask = np.zeros(rgb.shape[:2], dtype=bool)
    for color in DANGER:
        mask |= (rgb == np.array(color, dtype=np.uint8)).all(axis=2)
    h, w = mask.shape
    blocks = 0
    for by in range(0, h, 32):
        for bx in range(0, w, 32):
            if mask[by : by + 32, bx : bx + 32].any():
                blocks += 1
    return int(mask.sum()), blocks


def composite_set(root: Path, directory: str, prefix: str) -> np.ndarray:
    base = None
    for layer in ("far", "mid", "near"):
        path = root / directory / f"{prefix}_{layer}_320x180.png"
        img = load_rgba(path)
        if base is None:
            base = img.copy()
            continue
        opaque = img[:, :, 3] == 255
        base[opaque] = img[opaque]
    if base is None:
        raise FileNotFoundError(directory)
    return base


def player_idle_lum(root: Path) -> float:
    img = load_rgba(root / PLAYER_IDLE)
    frames = frames_of(Path(PLAYER_IDLE).stem)
    frame = img[:, : img.shape[1] // frames]
    opaque = frame[:, :, 3] == 255
    if not opaque.any():
        return 0.0
    return float(lum01(frame[:, :, :3][opaque]).mean())


def parse_allow(root: Path) -> list[tuple[str, str, str]]:
    path = root / "tools" / "art_metrics_allow.txt"
    entries: list[tuple[str, str, str]] = []
    if not path.is_file():
        return entries
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split(None, 2)
        if len(parts) < 2:
            continue
        entries.append((parts[0], parts[1], parts[2] if len(parts) > 2 else ""))
    return entries


def load_fps_allowed(root: Path = ROOT) -> tuple[float, ...] | None:
    """从共享常量文件的 const FPS_ALLOWED 解析允许集；任何失败返回 None（调用方 fail-closed）。

    - 只认行首的 const FPS_ALLOWED（行首锚定，避免读到注释里的旧值或 *_LEGACY）；
    - 缺文件 / 无匹配 / 非数字 / 未闭合 → None，绝不静默回退到写死的元组。
    """
    try:
        text = (root / FPS_SOURCE).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        # 坏编码/坏 UTF-8 也是「解析不出允许集」，必须走同一 fail-closed，不能崩栈。
        return None
    match = FPS_ALLOWED_RE.search(text)
    if match is None:
        return None
    values: list[float] = []
    for part in match.group(1).split(","):
        part = part.strip()
        if not part:
            continue
        try:
            values.append(float(part))
        except ValueError:
            return None
    return tuple(values) if values else None


def quant_fps(value: float) -> float:
    """按生成器 snappedf(value, 0.001) 的口径量化：四舍五入到 1e-3，.5 远离零。

    Python 内置 round() 是 banker's rounding（.5 取偶）：6.0005 得 6.0，而 GDScript
    的 snappedf 得 6.001（2026-11-28 在 4.7.2 实测）。用内置 round 会让门禁把生成器
    必然拒收的 fps 判成合规（假绿），故显式实现 half-away-from-zero。
    """
    scaled = value * 1000
    rounded = math.floor(scaled + 0.5) if scaled >= 0 else math.ceil(scaled - 0.5)
    return rounded / 1000


def parse_anim_entries(path: Path) -> dict[tuple[str, str], dict[str, str]]:
    """读 anim_table.tres 的 sub_resource 条目，键为 (subject, state)。"""
    entries: dict[tuple[str, str], dict[str, str]] = {}
    if not path.is_file():
        return entries
    text = path.read_text(encoding="utf-8")
    for block in re.split(r"(?=\[sub_resource )", text):
        if "subject =" not in block:
            continue
        fields = {
            key: value.strip().strip('"')
            for key, value in re.findall(
                r"^(subject|layer|state|frames|fps|loop|anchor|note) = (.+)$", block, re.M
            )
        }
        if "subject" in fields and "state" in fields:
            entries[(fields["subject"], fields["state"])] = fields
    return entries


def parse_prop_fields(path: Path) -> dict[str, str]:
    """读 prop_def .tres 的顶层字段与贴图路径。"""
    fields: dict[str, str] = {}
    if not path.is_file():
        return fields
    text = path.read_text(encoding="utf-8")
    for key, value in re.findall(
        r"^(frames|fps|loop|frame_size|texture) = (.+)$", text, re.M
    ):
        fields[key] = value.strip()
    tex = re.search(r'\[ext_resource type="Texture2D" path="res://([^"]+)"', text)
    if tex:
        fields["texture_path"] = tex.group(1)
    return fields


def read_signoffs(root: Path) -> dict[str, dict[str, str]]:
    """读 tools/human_signoff.txt：每行 `键 | 日期 | 说明`（键如 M12 / Q5 / Q6 / Q9 / Q10）。"""
    path = root / SIGN_OFF_FILE
    out: dict[str, dict[str, str]] = {}
    if not path.is_file():
        return out
    for line in path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = [part.strip() for part in line.split("|")]
        if len(parts) < 3:
            continue
        count = parts[2] if len(parts) >= 4 and parts[2].isdigit() else ""
        note = parts[3] if len(parts) >= 4 and parts[2].isdigit() else parts[2]
        out[parts[0]] = {"date": parts[1], "count": count, "note": note}
    return out


def measure(root: Path, screenshot: str) -> dict:
    assets = root / "assets"
    files = collect(assets)
    results: list[dict] = []

    def add(metric: str, path: str, ok: bool, detail: str, status: str = "") -> None:
        """ok 只决定 PASS/FAIL；BLOCKED 必须显式传 status 并写清 why。"""
        if not status:
            status = "PASS" if ok else "FAIL"
        results.append({"metric": metric, "path": path, "status": status, "detail": detail})

    # M1 敌人帧画布
    for path in files:
        rel = path.relative_to(root)
        if rel.parts[:3] != ("assets", "sprites", "enemies") or rel.parts[3] == "weapon":
            continue
        subject = rel.parts[3]
        want = FRAME_CANVAS.get(subject, (32, 32))
        match = SHEET.match(path.stem)
        got = (int(match["w"]), int(match["h"])) if match else png_size(path)
        add("M1", rel.as_posix(), got == want, f"帧画布 {got[0]}x{got[1]}，初值 {want[0]}x{want[1]}")

    # M4 逐文件色数（sprites/ 全量）+ 同主体并集诊断
    unions: dict[str, set[tuple[int, int, int]]] = {}
    for path in files:
        rel = path.relative_to(root)
        if rel.parts[:2] != ("assets", "sprites"):
            continue
        img = load_rgba(path)
        opaque = img[:, :, 3] == 255
        rgb = img[:, :, :3][opaque]
        if not rgb.size:
            continue
        unique = {tuple(int(v) for v in row) for row in np.unique(rgb, axis=0).tolist()}
        unions.setdefault(subject_of(rel), set()).update(unique)
        add("M4", rel.as_posix(), len(unique) <= 8, f"{len(unique)} 色")

    # M5 单瓦片色数
    for path in files:
        rel = path.relative_to(root)
        if rel.parts[:2] != ("assets", "tiles"):
            continue
        if png_size(path) != (16, 16):
            continue        # 图集（atlas）是拼合图，按 PNG 实际尺寸认单瓦片，不靠文件名后缀
        img = load_rgba(path)
        opaque = img[:, :, 3] == 255
        rgb = img[:, :, :3][opaque]
        unique = len({tuple(int(v) for v in row) for row in np.unique(rgb, axis=0).tolist()}) if rgb.size else 0
        add("M5", rel.as_posix(), unique <= 4, f"{unique} 色")

    # M6 纯白连通块
    for path in files:
        rel = path.relative_to(root)
        side, count = max_white_block(load_rgba(path))
        add("M6", rel.as_posix(), count <= 4, f"最长白边 {side}px，最大面积 {count} px")

    # M2/M3 截图口径（RK-023 裁定：截图必须入库；缺图或缺尺寸即 FAIL，不再 PENDING 放行）
    shot_path = Path(screenshot) if screenshot else root / DEFAULT_SCREENSHOT
    shot = None
    if shot_path.is_file():
        shot = load_rgba(shot_path)
    shot_why = ""
    if shot is None:
        shot_why = (
            f"缺入库截图 {shot_path.as_posix()}：M2/M3 口径要求 320x180 实机截图入库"
            "（out/ 被 .gitignore，不能作为量测来源）"
        )
    elif (shot.shape[1], shot.shape[0]) != SHOT_SIZE:
        shot_why = (
            f"截图尺寸 {shot.shape[1]}x{shot.shape[0]} 不等于量测口径 "
            f"{SHOT_SIZE[0]}x{SHOT_SIZE[1]}"
        )
    if shot_why:
        add("M2", shot_path.as_posix(), False, shot_why)
        add("M3", shot_path.as_posix(), False, shot_why)
    else:
        ab = ratio_of(shot, [A_COLOR, B_COLOR])
        stone = ratio_of(shot, STONE)
        moss = ratio_of(shot, MOSS)
        e_ratio = ratio_of(shot, [E_COLOR])
        # RK-023 裁定（§2.2 A/B 是石族的两个代表色）：实机截图按石族统计主调面积，
        # 过渡色 #c0cbdc / #5a6988 / #262b44 一并计入；A+B 仍打印为诊断值。
        add("M2", shot_path.as_posix(), stone >= 0.70,
            f"石族 {stone:.4f}（A+B {ab:.4f}，苔族 {moss:.4f}，图 {shot_path.name}）")
        add("M3", shot_path.as_posix(), e_ratio <= 0.05, f"E {e_ratio:.4f}")

    # M7 明度差 / M8 危险色 / M9 层次饱和度
    player_l = player_idle_lum(root)
    for key, directory, prefix in BG_SETS:
        comp = composite_set(root, directory, prefix)
        band = float(lum01(comp[BAND_ROWS[0] : BAND_ROWS[1], :, :3]).mean())
        delta = abs(band - player_l)
        add("M7", f"{directory}（合成带）", delta >= 0.20, f"带 L={band:.4f}，玩家 {player_l:.4f}，Δ={delta:.4f}")
        px, blocks = danger_blocks(comp)
        add("M8", f"{directory}（合成带）", blocks == 0, f"危险色 {px} px / {blocks} 块")
        sats = {}
        for layer in ("far", "mid", "near"):
            img = load_rgba(root / directory / f"{prefix}_{layer}_320x180.png")
            opaque = img[:, :, 3] == 255
            chroma = chroma01(img[:, :, :3])
            sats[layer] = float(chroma[opaque].mean()) if opaque.any() else 0.0
        order = " < ".join(f"{layer} {sats[layer]:.4f}" for layer in ("far", "mid", "near"))
        add("M9", f"{directory}（分层）", sats["far"] < sats["mid"] and sats["far"] < sats["near"], f"饱和度 {order}")

    # M10 苔鸦 telegraph 首帧多停 1 tick（数据取 anim_table，运行时属 M3 敌人 AI）
    entries = parse_anim_entries(root / ANIM_TABLE)
    crow = entries.get(("moss_crow", "telegraph"))
    scripts = root / "scripts"
    runtime_hits = []
    if scripts.is_dir():
        runtime_hits = [
            hit.as_posix()
            for hit in scripts.rglob("*.gd")
            if "telegraph" in hit.read_text(encoding="utf-8", errors="ignore")
        ]
    if crow is None:
        add("M10", "moss_crow/telegraph", False, f"{ANIM_TABLE} 无 moss_crow/telegraph 条目")
    else:
        frames_txt = crow.get("frames", "?")
        fps_txt = crow.get("fps", "?")
        hold_ok = "首帧多停 1 tick" in crow.get("note", "")
        try:
            fps_val = float(fps_txt)
        except ValueError:
            fps_val = -1.0
        fps_allowed = load_fps_allowed(root)
        # 与 builder 的 snappedf(entry.fps, 0.001) 对齐：先量化到 1e-3 再比较，避免 8.0004 这类
        # 表里写得进去、生成器接受、门禁却判红的假红（BUG 条目：M10 精度未对齐）。
        fps_quant = quant_fps(fps_val)
        data_ok = (
            hold_ok
            and frames_txt.isdigit()
            and int(frames_txt) >= 2
            and fps_allowed is not None
            and fps_quant in fps_allowed
        )
        detail = (
            f"数据 frames={frames_txt} fps={fps_txt} loop={crow.get('loop', '?')}"
            f"，note 含首帧多停={'是' if hold_ok else '否'}；运行时命中 {len(runtime_hits)} 处"
        )
        if fps_allowed is None:
            detail += f"；FPS 允许集解析失败（{FPS_SOURCE} 的 const FPS_ALLOWED），按 fail-closed 判红"
        if not data_ok:
            add("M10", "moss_crow/telegraph", False, detail + "；数据不满足 telegraph 前提（frames>=2 且 fps 合规且 note 写首帧停）")
        elif runtime_hits:
            add("M10", "moss_crow/telegraph", True, detail)
        else:
            add(
                "M10",
                "moss_crow/telegraph",
                True,
                detail + "；运行时未接线：苔鸦无场景，talk/telegraph 属 M3 敌人 AI（G-06）",
                status="BLOCKED",
            )

    # M11 检查点亮起 3 帧 @10fps（数据 + 素材几何 + 运行时接线）
    prop = parse_prop_fields(root / CHECKPOINT_PROP)
    tex_rel = prop.get("texture_path", "")
    png_detail = "缺 " + CHECKPOINT_PROP
    png_ok = False
    if tex_rel:
        png_path = root / tex_rel
        if png_path.is_file():
            width, height = png_size(png_path)
            frames_txt = prop.get("frames", "0")
            match = re.match(r"Vector2i\((\d+), (\d+)\)", prop.get("frame_size", ""))
            frame_w, frame_h = (int(match.group(1)), int(match.group(2))) if match else (0, 0)
            png_ok = (
                frames_txt.isdigit()
                and int(frames_txt) == 3
                and frame_w > 0
                and width == 3 * frame_w
                and height == frame_h
            )
            png_detail = f"{tex_rel} {width}x{height}，frames={frames_txt} frame_size={prop.get('frame_size', '?')}"
        else:
            png_detail = f"缺素材 {tex_rel}"
    fps_ok = prop.get("fps", "") in {"10", "10.0"}
    loop_ok = prop.get("loop", "") == "false"
    level_gd = (root / "scripts/levels/graybox_level.gd").read_text(encoding="utf-8")
    runtime_ok = "_build_checkpoint_frames" in level_gd and 'play("light")' in level_gd
    detail = (
        f"{png_detail}；fps={prop.get('fps', '?')} loop={prop.get('loop', '?')}"
        f"；运行时 {'已接线' if runtime_ok else '未接线'}（graybox_level.gd play(\"light\")）"
    )
    add("M11", "data/props/checkpoint_pillar.tres", png_ok and fps_ok and loop_ok and runtime_ok, detail)

    # M12 剪影盲测（人工签核，读 tools/human_signoff.txt）
    signs = read_signoffs(root)
    sil = root / "docs" / "evidence" / "appendix_a_silhouettes.png"
    sil_note = f"盲测图 {sil.as_posix()}" if sil.is_file() else f"盲测图未入库（{sil.as_posix()}）"
    signed = signs.get("M12")
    if signed:
        add("M12", sil.as_posix(), True, f"已签收 {signed['date']}：{signed['note']}；{sil_note}")
    else:
        add(
            "M12",
            sil.as_posix(),
            True,
            f"需人工签核 2 秒剪影盲测（Q9 同批 36 处）；{sil_note}；签收后写入 {SIGN_OFF_FILE}",
            status="BLOCKED",
        )

    allow = parse_allow(root)
    for r in results:
        if r["status"] != "FAIL":   # 白名单只能降 FAIL；BLOCKED 必须靠补验证关掉
            continue
        for metric, pattern, reason in allow:
            if r["metric"] == metric and fnmatch.fnmatch(r["path"], pattern):
                r["status"] = "WARN"
                r["allow"] = reason
                break

    return {
        "checked": len(results),
        "player_lum": round(player_l, 4),
        "results": results,
        "union_colors": {k: len(v) for k, v in sorted(unions.items())},
        "blocked": [r["metric"] for r in results if r["status"] == "BLOCKED"],
    }


def run_self_test(root: Path = ROOT) -> int:
    """FPS 允许集解析的故障注入自检（判据单一来源的防假绿/假红）。"""
    import tempfile

    def fixture(text: str) -> Path:
        root = Path(tempfile.mkdtemp(prefix="e1_fps_"))
        target = root / FPS_SOURCE
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(text, encoding="utf-8")
        return root

    def read_rel(rel: str) -> str:
        """读仓库相对文件；缺失/解码失败返回空串，自检不因夹具残缺崩栈。"""
        try:
            return (root / rel).read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            return ""

    def scan_defs(pattern: re.Pattern[str]) -> list[str]:
        """扫 scripts/ tests/ tools/ 下 .gd，返回命中 pattern 的仓库相对路径。"""
        found: list[str] = []
        # 全仓 .gd 目录：autoload/scripts/tests/tools；autoload 也有 .gd，
        # 漏掉它会让「允许集字面量只允许一处」在 autoload 留后门（审计 R3）。
        for base_dir in ("autoload", "scripts", "tests", "tools"):
            for path in sorted((root / base_dir).rglob("*.gd")):
                if pattern.search(read_rel(path.relative_to(root).as_posix())):
                    found.append(path.relative_to(root).as_posix())
        return found

    def fps_defs() -> list[str]:
        """扫 FPS_ALLOWED 定义（含换名复制检查的另一半）。"""
        return scan_defs(FPS_DEF_RE)

    def literal_copies() -> list[str]:
        """扫完整允许集字面量；唯一来源文件除外。"""
        return [p for p in scan_defs(FPS_LITERAL_RE) if p != FPS_SOURCE]

    base = load_fps_allowed(root)
    try:
        real_text = (root / FPS_SOURCE).read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        # 自检自身不能因为源缺失而崩栈；也不要再造一份允许集字面量（判据必须单一来源），
        # 源缺失时 real_repo / comment_shadow / legacy_prefix / source_tamper 全部判红。
        real_text = ""
    tampered, n = FPS_ALLOWED_RE.subn(
        "const FPS_ALLOWED: Array[float] = [4.0, 7.0]", real_text, count=1
    )
    cases: list[tuple[str, bool, str]] = [
        ("real_repo", base is not None and 8.0 in base, f"parsed={base}"),
        (
            "comment_shadow",
            base is not None
            and load_fps_allowed(fixture("# const FPS_ALLOWED: Array[float] = [4.0, 14.0]\n" + real_text)) == base,
            "注释里的旧允许集必须被忽略",
        ),
        (
            "legacy_prefix",
            base is not None
            and load_fps_allowed(fixture("const FPS_ALLOWED_LEGACY: Array[float] = [4.0, 14.0]\n" + real_text)) == base,
            "相似常量名不得被当成 FPS_ALLOWED",
        ),
        (
            "source_tamper",
            n == 1 and load_fps_allowed(fixture(tampered)) == (4.0, 7.0),
            f"subn={n}",
        ),
        (
            "unterminated",
            load_fps_allowed(fixture("const FPS_ALLOWED: Array[float] = [4.0, 6.0\n")) is None,
            "未闭合应返回 None（fail-closed）",
        ),
        (
            "single_source_no_repo_defs",
            fps_defs() == [FPS_SOURCE]
            and all(FPS_SOURCE in read_rel(rel) for rel in ("scripts/player/player.gd", "tests/anim_contract_test.gd"))
            and literal_copies() == [],
            f"defs={fps_defs()} literal={literal_copies()}",
        ),
        (
            "half_away_fps",
            quant_fps(6.0005) == 6.001
            and quant_fps(8.0004) == 8.0
            and base is not None
            and quant_fps(6.0005) not in base,
            f"quant(6.0005)={quant_fps(6.0005)} quant(8.0004)={quant_fps(8.0004)}",
        ),
    ]
    failed = 0
    for name, ok, detail in cases:
        print(f"[self-test] case={name} ok={str(ok).lower()} detail={detail}")
        failed += 0 if ok else 1
    if failed:
        print(f"[self-test] FAIL: {len(cases) - failed}/{len(cases)} 例")
        return EXIT_FAIL
    print(f"[self-test] PASS: {len(cases)}/{len(cases)} 例")
    return EXIT_OK


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_art_metrics.py",
        description="附录 B 十二项初值校准：量化项自动量测",
    )
    p.add_argument("--self-test", dest="self_test", action="store_true", help="跑 7 例夹具自测（FPS 允许集解析、单一来源与量化防假绿/假红）")
    p.add_argument("--root", default=str(ROOT), help="仓库根（默认脚本上一级）")
    p.add_argument("--json", action="store_true", help="输出 JSON")
    p.add_argument("--quiet", action="store_true", help="只报 FAIL/WARN 与汇总")
    p.add_argument(
        "--screenshot",
        default="",
        help=f"320x180 实机截图（M2/M3 口径）；默认找 {DEFAULT_SCREENSHOT}",
    )
    return p


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    if args.self_test:
        return run_self_test()
    root = Path(args.root).resolve()
    if not (root / "assets").is_dir():
        print(f"[check_art_metrics] 找不到素材目录：{root / 'assets'}", file=sys.stderr)
        return EXIT_ARGS
    try:
        payload = measure(root, args.screenshot)
    except FileNotFoundError as exc:
        print(f"[check_art_metrics] 缺文件：{exc}", file=sys.stderr)
        return EXIT_ARGS
    except (OSError, PixelizeError) as exc:
        # 素材读不出来是环境问题（exit 2），不能裸抛 Python 栈
        print(f"[check_art_metrics] 读取素材失败：{exc}", file=sys.stderr)
        return EXIT_ARGS

    fails = [r for r in payload["results"] if r["status"] == "FAIL"]
    warns = [r for r in payload["results"] if r["status"] == "WARN"]
    blocked = [r for r in payload["results"] if r["status"] == "BLOCKED"]
    blocked_line = ""
    if blocked:
        names = "、".join(sorted({r["metric"] for r in blocked}, key=lambda m: int(m[1:])))
        blocked_line = (
            f"未验证 {len(blocked)} 条：{names}"
            "（BLOCKED：本环境无法判定，退出码不受影响，但必须登记 docs/bugs.md）"
        )

    if args.json:
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return EXIT_OK if not fails else EXIT_FAIL

    # 汇总首行强制打印「未验证 N 条」（用户裁定 Q4=A），quiet 模式同样打印
    if blocked_line:
        print(blocked_line)

    if not args.quiet:
        print(f"检查附录 B（十二项初值）：{payload['checked']} 条量测，玩家待机 L={payload['player_lum']}")
        for metric in sorted({r["metric"] for r in payload["results"]}, key=lambda m: int(m[1:])):
            rows = [r for r in payload["results"] if r["metric"] == metric]
            for r in rows:
                if r["status"] not in ("FAIL", "WARN"):
                    continue
                suffix = f"（白名单：{r.get('allow','')}）" if r["status"] == "WARN" else ""
                print(f"[{r['status']} {metric}] {r['path']}：{r['detail']}{suffix}")
        for r in payload["results"]:
            if r["status"] == "BLOCKED":
                print(f"[BLOCKED {r['metric']}] {r['path']}：{r['detail']}")
        print("同主体并集色数：" + "，".join(f"{k} {v}" for k, v in payload["union_colors"].items()))

    if fails:
        print(f"FAIL: {len(fails)} 条初值越界（WARN {len(warns)} 条为已裁定例外，BLOCKED {len(blocked)} 条未验证）")
        return EXIT_FAIL
    print(f"PASS: 附录 B 量化项全部在初值内（WARN {len(warns)}，BLOCKED {len(blocked)}）")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
