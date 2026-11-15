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

十二项与判定
------------
    M1  敌人帧画布 32x32（Boss 64x64，style-bible §1 裁定）        机器（FAIL）
    M2  主调石族面积 >=70%（截图口径，石族 = A/B + 三个过渡色）      机器（无截图 PENDING）
    M3  强调 E 面积 <=5%（截图口径）                               机器（无截图 PENDING）
    M4  单角色用色 <=8（逐文件，另报同主体并集）                    机器（FAIL）
    M5  单瓦片用色 <=4                                             机器（FAIL）
    M6  白色连续面积 <=4 px（4 邻接连通块）                         机器（FAIL）
    M7  角色/背景明度差 >=20%                                      机器（FAIL）
    M8  背景危险色 32x32 分块 = 0                                  机器（FAIL）
    M9  背景层次「远层平均饱和度最低」（RK-020 裁定替代对比度降 10%） 机器（FAIL）
    M10 苔鸦 telegraph 首帧多停 1 tick（数据/运行时）               记录（运行时未实现不 FAIL）
    M11 检查点亮起 3 帧@10fps                                      记录（未实现不 FAIL）
    M12 剪影识别 2 秒                                              人工（HUMAN）

白名单：tools/art_metrics_allow.txt，行格式  M4 <路径或通配> 理由，
命中的 FAIL 降级为 WARN（只用于已裁定的例外，不用于掩盖新问题）。

用法:
    python tools/check_art_metrics.py
    python tools/check_art_metrics.py --json
    python tools/check_art_metrics.py --screenshot out/verify/rk023_l1_art.png

退出码: 0 = 无 FAIL; 1 = 有 FAIL; 2 = 参数或环境错误。
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
from pathlib import Path
from typing import Sequence

sys.path.insert(0, str(Path(__file__).resolve().parent))

from check_asset_names import SHEET, collect, png_size  # noqa: E402
from pixelize import load_rgba  # noqa: E402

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
DEFAULT_SCREENSHOT = "out/verify/rk023_l1_art.png"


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
    """返回 (最长边, 像素数) 的最大纯白 4 邻接连通块。"""
    mask = ((img[:, :, :3] == np.array(WHITE, dtype=np.uint8)).all(axis=2)) & (img[:, :, 3] == 255)
    seen = np.zeros_like(mask, dtype=bool)
    best = (0, 0)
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
            if len(ys) > best[1]:
                best = (int(side), len(ys))
    return best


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


def measure(root: Path, screenshot: str) -> dict:
    assets = root / "assets"
    files = collect(assets)
    results: list[dict] = []

    def add(metric: str, path: str, ok: bool, detail: str, pending: bool = False) -> None:
        if pending:
            status = "PENDING"
        else:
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
        if not rel.stem.endswith("_16x16"):
            continue        # 图集（atlas）是拼合图，不按单瓦片色数判
        img = load_rgba(path)
        opaque = img[:, :, 3] == 255
        rgb = img[:, :, :3][opaque]
        unique = len({tuple(int(v) for v in row) for row in np.unique(rgb, axis=0).tolist()}) if rgb.size else 0
        add("M5", rel.as_posix(), unique <= 4, f"{unique} 色")

    # M6 纯白连通块
    for path in files:
        rel = path.relative_to(root)
        side, count = max_white_block(load_rgba(path))
        add("M6", rel.as_posix(), count <= 4, f"最大纯白块 {side}px/{count} px")

    # M2/M3 截图口径
    shot_path = Path(screenshot) if screenshot else root / DEFAULT_SCREENSHOT
    if shot_path.is_file():
        shot = load_rgba(shot_path)
        ab = ratio_of(shot, [A_COLOR, B_COLOR])
        stone = ratio_of(shot, STONE)
        moss = ratio_of(shot, MOSS)
        e_ratio = ratio_of(shot, [E_COLOR])
        # RK-023 裁定（§2.2 A/B 是石族的两个代表色）：实机截图按石族统计主调面积，
        # 过渡色 #c0cbdc / #5a6988 / #262b44 一并计入；A+B 仍打印为诊断值。
        add("M2", shot_path.as_posix(), stone >= 0.70,
            f"石族 {stone:.4f}（A+B {ab:.4f}，苔族 {moss:.4f}）")
        add("M3", shot_path.as_posix(), e_ratio <= 0.05, f"E {e_ratio:.4f}")
    else:
        add("M2", str(shot_path), True, "无截图，待步骤 5 实测", pending=True)
        add("M3", str(shot_path), True, "无截图，待步骤 5 实测", pending=True)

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

    # M10 telegraph 数据 + 运行时
    table = (root / "data" / "anim_table.tres").read_text(encoding="utf-8")
    block = re.search(r'\[sub_resource type="Resource" id="Resource_mctelegr"\](.*?)\n\n', table, re.S)
    body = block.group(1) if block else ""
    frames = re.search(r"frames = (\d+)", body)
    fps = re.search(r"fps = ([\d.]+)", body)
    hold_note = "首帧多停 1 tick" in body
    runtime_hits = []
    scripts = root / "scripts"
    if scripts.is_dir():
        runtime_hits = [p.as_posix() for p in scripts.rglob("*.gd") if "telegraph" in p.read_text(encoding="utf-8", errors="ignore")]
    detail = (
        f"数据 frames={frames.group(1) if frames else '?'}"
        f" fps={fps.group(1) if fps else '?'}"
        f"，note 含首帧多停={'是' if hold_note else '否'}；运行时命中 {len(runtime_hits)} 处"
        + ("（moss_crow 无场景，RK-022 二期）" if not runtime_hits else "")
    )
    results.append({"metric": "M10", "path": "moss_crow/telegraph", "status": "NOT_IMPLEMENTED", "detail": detail})

    # M11 检查点亮起帧
    checkpoint_art = [p.as_posix() for p in files if "checkpoint" in p.stem]
    results.append(
        {
            "metric": "M11",
            "path": "scripts/levels/graybox_level.gd",
            "status": "NOT_IMPLEMENTED",
            "detail": (
                "检查点为 Polygon2D 变色，assets/ 无 checkpoint 美术帧，3f@10fps 未实现（待素材任务）"
                if not checkpoint_art
                else f"已有 checkpoint 素材 {len(checkpoint_art)} 张，需接帧动画并逐帧计时"
            ),
        }
    )

    # M12 人工
    results.append(
        {
            "metric": "M12",
            "path": "art_source/prompts + out/verify/appendix_a_silhouettes.png",
            "status": "HUMAN",
            "detail": "填黑剪影盲测 2 秒，需人工签核",
        }
    )

    allow = parse_allow(root)
    for r in results:
        if r["status"] != "FAIL":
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
    }


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="check_art_metrics.py",
        description="附录 B 十二项初值校准：量化项自动量测",
    )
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
    root = Path(args.root).resolve()
    if not (root / "assets").is_dir():
        print(f"[check_art_metrics] 找不到素材目录：{root / 'assets'}", file=sys.stderr)
        return EXIT_ARGS
    try:
        payload = measure(root, args.screenshot)
    except FileNotFoundError as exc:
        print(f"[check_art_metrics] 缺文件：{exc}", file=sys.stderr)
        return EXIT_ARGS

    fails = [r for r in payload["results"] if r["status"] == "FAIL"]
    warns = [r for r in payload["results"] if r["status"] == "WARN"]

    if args.json:
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return EXIT_OK if not fails else EXIT_FAIL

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
            if r["status"] in ("PENDING", "NOT_IMPLEMENTED", "HUMAN"):
                print(f"[{r['status']} {r['metric']}] {r['path']}：{r['detail']}")
        print("同主体并集色数：" + "，".join(f"{k} {v}" for k, v in payload["union_colors"].items()))

    if fails:
        print(f"FAIL: {len(fails)} 条初值越界（WARN {len(warns)} 条为已裁定例外）")
        return EXIT_FAIL
    print(f"PASS: 附录 B 量化项全部在初值内（WARN {len(warns)}，PENDING/未实现/人工项见上）")
    return EXIT_OK


if __name__ == "__main__":
    raise SystemExit(main())
