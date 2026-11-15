#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""RK-059 场景道具确定性生成器（0 gen / 全程序化）。

产出（assets/sprites/props/ 与 assets/sprites/fx/、assets/tiles/temple/）：
    props_checkpoint_pillar_light_sheet_3f_16x40.png
    props_save_marker_8x16.png
    props_stele_12x28.png
    props_gate_closed_32x64.png / props_gate_open_32x64.png
    props_boss_pillar_24x64.png
    props_rubble_platform_48x8.png
    props_heal_fountain_24x24.png
    props_slab_crumble_sheet_3f_16x8.png
    temple_spikes_16x16.png
    fx_telegraph_mark_48x48.png / fx_telegraph_mark_24x24.png
    fx_shockwave_16x10.png / fx_stomp_crack_48x8.png / fx_crown_shard_8x8.png

两段式流程（用户裁定，2026-11-15）：
    ① `--stage`（默认）：成品帧写进 art_source/ 的「原始生成区」，文件名按 art_source/README.md
       `<日期>_proc_<对象>_<动作>_v1.png`，**不碰 assets/**；
    ② 人工验收通过后 `--promote`：把 art_source 里的原图按 §7.2 入库名复制进 assets/；
    ③ 再跑 `py -3.12 tools/mkimport.py` 生成 .import。

用法：
    py -3.12 tools/prop_gen/build_props.py            # 生成全部到 art_source/（待验收）
    py -3.12 tools/prop_gen/build_props.py --promote  # 验收通过后：art_source -> assets 入库名
    py -3.12 tools/prop_gen/build_props.py --check    # 只断言 assets/ 里已入库的 PNG，不写盘
    py -3.12 tools/prop_gen/build_props.py --check --strict   # 缺文件也算失败
    py -3.12 tools/prop_gen/build_props.py --list     # 列出规格表
    py -3.12 tools/prop_gen/build_props.py --only checkpoint   # 只处理名字含该串的项
    py -3.12 tools/prop_gen/build_props.py --preview  # 额外输出 8x 预览到 out/rk059/preview/
    py -3.12 tools/prop_gen/build_props.py --day 20261115        # 指定原图文件名里的日期

约束（docs/style-bible.md）：
    - 颜色必须来自 docs/palette/endesga-32.hex（§2.1），alpha 只有 0/255（§1.7 / §2.2），禁纯黑（§2.4）；
    - props 1 px #181425 闭合外轮廓（§4.9）；尖刺属瓦片，无描边（§4.10）；FX 无描边（§4.5）；
    - 白色连通块 ≤ 4 px（§2.5）；单件道具用色 ≤ MAX_COLORS；
    - 条带等宽、帧宽/帧高必须与文件名里的 _{w}x{h} 一致（§7 命名）。

本文件只做「规格表 + 断言 + 落盘」，具体像素绘制函数随 RK-059 的 S2–S6 分批加进 BUILDERS。
"""
from __future__ import annotations

import argparse
import re
import shutil
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Callable, Sequence

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

import pixelize as px  # noqa: E402  共用色板 / 读图 / 描边环

PALETTE_FILE = ROOT / "docs" / "palette" / "endesga-32.hex"
OUT_PROPS = ROOT / "assets" / "sprites" / "props"
OUT_FX = ROOT / "assets" / "sprites" / "fx"
OUT_TILES = ROOT / "assets" / "tiles" / "temple"
PREVIEW_DIR = ROOT / "out" / "rk059" / "preview"
STAGE_ROOT = ROOT / "art_source"
# assets 目录 -> art_source 原始生成区（<对象> 段 = 目录名，check_art_source 要求与所在目录一致）
STAGE_MAP = {
    OUT_PROPS: STAGE_ROOT / "sprites" / "props",
    OUT_FX: STAGE_ROOT / "sprites" / "fx",
    OUT_TILES: STAGE_ROOT / "tiles" / "temple",
}
RAW_PREFIX = "proc"             # <工具> 段：程序化生成，非 AI 模型

OUTLINE = (24, 20, 37)          # #181425
WHITE = (255, 255, 255)         # Endesga 32 的白 #ffffff（§2.5 只做 ≤4 px 高光）
WHITE_MAX_RUN = 4               # §2.5
MAX_COLORS = 8                  # 单件道具用色上限
FX_MAX_COLORS = 4               # §2.9 单特效用色上限
TILE_MAX_COLORS = 4             # §2.9 单瓦片
PREVIEW_SCALE = 8

PALETTE = px.load_palette(PALETTE_FILE)
PALETTE_SET = {tuple(int(v) for v in c) for c in PALETTE.tolist()}

SHEET_RE = re.compile(r"^(?P<base>.+?)_sheet_(?P<n>\d+)f_(?P<w>\d+)x(?P<h>\d+)$")
SINGLE_RE = re.compile(r"^(?P<base>.+)_(?P<w>\d+)x(?P<h>\d+)$")

EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2
NL = chr(10)


# ---------------------------------------------------------------------------
# 规格表
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class Spec:
    """一个入库文件的硬规格，尺寸/帧数直接从文件名解析，避免两处写两遍。"""

    name: str
    out_dir: Path
    w: int
    h: int
    frames: int
    outline: bool
    max_colors: int
    note: str = ""

    @property
    def path(self) -> Path:
        return self.out_dir / self.name


def spec(name: str, out_dir: Path, *, outline: bool = True,
         max_colors: int = MAX_COLORS, note: str = "") -> Spec:
    stem = name[: -len(".png")] if name.endswith(".png") else name
    sheet = SHEET_RE.match(stem)
    if sheet is not None:
        return Spec(name + ".png", out_dir, int(sheet.group("w")), int(sheet.group("h")),
                    int(sheet.group("n")), outline, max_colors, note)
    single = SINGLE_RE.match(stem)
    if single is None:
        raise SystemExit(f"[build_props] 文件名缺少 _{{w}}x{{h}}：{name}")
    return Spec(name + ".png", out_dir, int(single.group("w")), int(single.group("h")),
                1, outline, max_colors, note)


SPECS: tuple[Spec, ...] = (
    # S2 机关
    spec("props_checkpoint_pillar_light_sheet_3f_16x40", OUT_PROPS,
         note="f0 未激活；0.30 s 亮起由代码停在末帧"),
    spec("props_save_marker_8x16", OUT_PROPS, note="纯装饰，不参与碰撞"),
    spec("props_stele_12x28", OUT_PROPS, note="实体障碍，教学文字走 8x8 字模"),
    spec("props_gate_closed_32x64", OUT_PROPS, note="终点门关态"),
    spec("props_gate_open_32x64", OUT_PROPS, note="终点门开态"),
    # S4 Boss 场地
    spec("props_boss_pillar_24x64", OUT_PROPS, note="Boss 场地左右各一根"),
    spec("props_rubble_platform_48x8", OUT_PROPS, note="阶段二可站平台，单向碰撞"),
    spec("props_heal_fountain_24x24", OUT_PROPS, note="一次性回满"),
    # S6 L2
    spec("props_slab_crumble_sheet_3f_16x8", OUT_PROPS,
         note="完整 -> 开裂 -> 坠落"),
    spec("temple_spikes_16x16", OUT_TILES, outline=False,
         max_colors=TILE_MAX_COLORS, note="瓦片类，无描边（§4.10）"),
    # S5 残留 FX
    spec("fx_telegraph_mark_48x48", OUT_FX, outline=False, max_colors=FX_MAX_COLORS, note="Boss 跃击落点"),
    spec("fx_telegraph_mark_24x24", OUT_FX, outline=False, max_colors=FX_MAX_COLORS, note="碎冠投掷落点"),
    spec("fx_shockwave_16x10", OUT_FX, outline=False, max_colors=FX_MAX_COLORS, note="践踏双向震波，另一侧 flip_h"),
    spec("fx_stomp_crack_48x8", OUT_FX, outline=False, max_colors=FX_MAX_COLORS, note="践踏落地裂纹"),
    spec("fx_crown_shard_8x8", OUT_FX, outline=False, max_colors=FX_MAX_COLORS, note="碎冠投掷物"),
)

SPEC_BY_NAME: dict[str, Spec] = {s.name: s for s in SPECS}

# 绘制函数在 S2–S6 分批加入：name -> () -> list[np.ndarray]（每帧一张 RGBA）
BUILDERS: dict[str, Callable[[], list[np.ndarray]]] = {}


# ---------------------------------------------------------------------------
# 断言
# ---------------------------------------------------------------------------


def _components(mask: np.ndarray) -> int:
    """4 连通白色像素的最大连通块大小。"""
    seen = np.zeros_like(mask, dtype=bool)
    best = 0
    h, w = mask.shape
    for y in range(h):
        for x in range(w):
            if not mask[y, x] or seen[y, x]:
                continue
            stack = [(y, x)]
            seen[y, x] = True
            size = 0
            while stack:
                cy, cx = stack.pop()
                size += 1
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        stack.append((ny, nx))
            best = max(best, size)
    return best


def validate_frame(frame: np.ndarray, spec: Spec, index: int) -> list[str]:
    """单帧断言：尺寸 / alpha / 色板 / 禁色 / 白块 / 描边。"""
    problems: list[str] = []
    tag = f"{spec.name} f{index}"
    if frame.shape[0] != spec.h or frame.shape[1] != spec.w:
        return [f"{tag}: 帧尺寸 {frame.shape[1]}x{frame.shape[0]} != {spec.w}x{spec.h}"]

    alpha = frame[:, :, 3]
    if not (alpha > 0).any():
        problems.append(f"{tag}: 整帧全透明")
        return problems
    semi = int(((alpha > 0) & (alpha < 255)).sum())
    if semi:
        problems.append(f"{tag}: 半透明像素 {semi}（alpha 只能 0/255）")

    opaque = alpha == 255
    rgb = frame[:, :, :3]
    colors = {tuple(int(v) for v in c) for c in rgb[opaque].tolist()}
    outside = sorted(c for c in colors if c not in PALETTE_SET)
    if outside:
        problems.append(f"{tag}: 色板外颜色 {len(outside)} 种 {outside[:3]}")
    if (0, 0, 0) in colors:
        problems.append(f"{tag}: 出现纯黑 #000000（§2.4 禁止）")
    if len(colors) > spec.max_colors:
        problems.append(f"{tag}: 用色 {len(colors)} > 上限 {spec.max_colors}")

    white_mask = np.all(rgb == np.array(WHITE, dtype=np.uint8), axis=2) & opaque
    run = _components(white_mask)
    if run > WHITE_MAX_RUN:
        problems.append(f"{tag}: 白色连通块 {run} px > {WHITE_MAX_RUN}（§2.5）")

    if spec.outline:
        ring = px.silhouette_ring(alpha > 0)
        if ring.any():
            target = np.array(OUTLINE, dtype=np.uint8)
            gaps = int((rgb[ring] != target).any(axis=1).sum())
            if gaps:
                problems.append(f"{tag}: 外轮廓缺口 {gaps} px（应为 1 px #181425）")
    return problems


def validate_array(frames: list[np.ndarray], spec: Spec) -> list[str]:
    if len(frames) != spec.frames:
        return [f"{spec.name}: 帧数 {len(frames)} != {spec.frames}"]
    problems: list[str] = []
    for i, frame in enumerate(frames):
        problems.extend(validate_frame(frame, spec, i))
    return problems


def validate_file(spec: Spec) -> list[str]:
    if not spec.path.is_file():
        return []
    img = px.load_rgba(spec.path)
    want_w = spec.w * spec.frames
    if img.shape[:2] != (spec.h, want_w):
        return [f"{spec.name}: 条带 {img.shape[1]}x{img.shape[0]} != {want_w}x{spec.h}"]
    frames = [img[:, i * spec.w:(i + 1) * spec.w] for i in range(spec.frames)]
    return validate_array(frames, spec)


# ---------------------------------------------------------------------------
# 绘制工具（§2.1 只取 Endesga 32；§3 光源左上 45°）
# ---------------------------------------------------------------------------

STONE_LIGHT = (0x8B, 0x9B, 0xB4)   # A 石亮
STONE_MID = (0x5A, 0x69, 0x88)     # A/B 之间
STONE_DARK = (0x3A, 0x44, 0x66)    # B 石暗
STONE_DEEP = (0x26, 0x2B, 0x44)    # 凹槽 / 门洞
MOSS_DARK = (0x3E, 0x89, 0x48)     # C 苔绿
MOSS_LIGHT = (0x63, 0xC7, 0x4D)
AMBER = (0xFE, 0xAE, 0x34)         # §5.12 状态灯
AMBER_LIGHT = (0xFE, 0xE7, 0x61)
BONE = (0xEA, 0xD4, 0xAA)          # 门内暖光
CYAN = (0x00, 0x99, 0xDB)          # SAVE 灯（§5.3 青）
CYAN_LIGHT = (0x2C, 0xE8, 0xF5)


def new_frame(w: int, h: int) -> np.ndarray:
    return np.zeros((h, w, 4), dtype=np.uint8)


def rect(img: np.ndarray, x0: int, y0: int, x1: int, y1: int,
         color: Sequence[int]) -> None:
    """含端点画实心矩形；自动裁到画布内。"""
    h, w = img.shape[:2]
    xa, xb = sorted((max(0, min(w - 1, x0)), max(0, min(w - 1, x1))))
    ya, yb = sorted((max(0, min(h - 1, y0)), max(0, min(h - 1, y1))))
    img[ya:yb + 1, xa:xb + 1, :3] = np.array(color, dtype=np.uint8)
    img[ya:yb + 1, xa:xb + 1, 3] = 255


def clear(img: np.ndarray, x0: int, y0: int, x1: int, y1: int) -> None:
    """把矩形清成透明（用来做崩口 / 凹形）。"""
    h, w = img.shape[:2]
    xa, xb = sorted((max(0, min(w - 1, x0)), max(0, min(w - 1, x1))))
    ya, yb = sorted((max(0, min(h - 1, y0)), max(0, min(h - 1, y1))))
    img[ya:yb + 1, xa:xb + 1] = 0


def outline_frame(img: np.ndarray) -> np.ndarray:
    """按剪影做 4 连通膨胀，整环涂 1 px #181425（§4.9，props 不豁免）。"""
    solid = img[:, :, 3] > 0
    dil = solid.copy()
    dil[1:, :] |= solid[:-1, :]
    dil[:-1, :] |= solid[1:, :]
    dil[:, 1:] |= solid[:, :-1]
    dil[:, :-1] |= solid[:, 1:]
    out = np.zeros_like(img)
    out[dil] = np.array((*OUTLINE, 255), dtype=np.uint8)
    out[solid] = img[solid]
    return out


# ---------------------------------------------------------------------------
# S2 机关：检查点柱 / SAVE 标记 / 石碑 / 终点门（关·开）
# ---------------------------------------------------------------------------


def build_checkpoint_pillar() -> list[np.ndarray]:
    """16x40 三帧：f0 未激活 → f1 半亮 → f2 全亮（0.30 s / 3f@10fps）。"""
    frames: list[np.ndarray] = []
    for state in (0, 1, 2):
        f = new_frame(16, 40)
        # 柱础
        rect(f, 1, 34, 14, 34, STONE_LIGHT)
        rect(f, 1, 35, 14, 37, STONE_MID)
        rect(f, 1, 38, 14, 38, STONE_DARK)
        # 柱身
        rect(f, 5, 7, 10, 33, STONE_MID)
        rect(f, 5, 7, 5, 33, STONE_LIGHT)
        rect(f, 10, 7, 10, 33, STONE_DARK)
        rect(f, 5, 21, 10, 22, STONE_DARK)     # 石箍，打断柱身高度
        # 柱头
        rect(f, 3, 1, 12, 6, STONE_MID)
        rect(f, 3, 1, 12, 1, STONE_LIGHT)
        rect(f, 3, 5, 12, 6, STONE_DARK)
        # 灯龛（凹）
        rect(f, 6, 12, 9, 18, STONE_DEEP)
        rect(f, 7, 13, 8, 17, STONE_DEEP)
        # 基部苔
        rect(f, 2, 36, 3, 37, MOSS_DARK)
        if state == 1:
            rect(f, 7, 14, 8, 17, AMBER)
        elif state == 2:
            rect(f, 7, 13, 8, 15, AMBER_LIGHT)
            rect(f, 7, 16, 8, 17, AMBER)
            rect(f, 3, 5, 12, 5, AMBER)
        frames.append(outline_frame(f))
    return frames


def build_save_marker() -> list[np.ndarray]:
    """8x16 单帧：青灯 + 石杆 + 基座（纯装饰，不参与碰撞）。"""
    f = new_frame(8, 16)
    rect(f, 1, 1, 6, 5, STONE_DEEP)
    rect(f, 2, 2, 5, 4, CYAN)
    rect(f, 2, 2, 3, 3, CYAN_LIGHT)
    rect(f, 3, 6, 4, 12, STONE_MID)
    rect(f, 3, 6, 3, 12, STONE_LIGHT)
    rect(f, 4, 6, 4, 12, STONE_DARK)
    rect(f, 1, 13, 6, 13, STONE_LIGHT)
    rect(f, 1, 14, 6, 14, STONE_DARK)
    return [outline_frame(f)]


def build_stele() -> list[np.ndarray]:
    """12x28 单帧：残碑 + 刻痕 + 崩口 + 苔（实体障碍，教学文字走字模）。"""
    f = new_frame(12, 28)
    # 基座
    rect(f, 1, 23, 10, 23, STONE_LIGHT)
    rect(f, 1, 24, 10, 25, STONE_MID)
    rect(f, 1, 26, 10, 26, STONE_DARK)
    # 碑体
    rect(f, 2, 1, 9, 22, STONE_MID)
    rect(f, 2, 1, 2, 22, STONE_LIGHT)
    rect(f, 2, 1, 9, 2, STONE_LIGHT)
    rect(f, 9, 1, 9, 22, STONE_DARK)
    rect(f, 2, 22, 9, 22, STONE_DARK)
    # 刻痕（§4.2 内部结构线用最暗色）
    for y in (6, 9, 12):
        rect(f, 4, y, 7, y, STONE_DEEP)
    rect(f, 6, 15, 6, 18, STONE_DEEP)
    # 右上崩口
    clear(f, 8, 1, 9, 1)
    clear(f, 9, 2, 9, 2)
    # 苔
    rect(f, 2, 20, 4, 21, MOSS_DARK)
    rect(f, 3, 20, 3, 20, MOSS_LIGHT)
    return [outline_frame(f)]


def _gate_frame(is_open: bool) -> np.ndarray:
    f = new_frame(32, 64)
    # 基座
    rect(f, 1, 58, 30, 58, STONE_LIGHT)
    rect(f, 1, 59, 30, 61, STONE_MID)
    rect(f, 1, 62, 30, 62, STONE_DARK)
    # 两根门柱（外列亮、内列暗，§3 左上光）
    for x0 in (2, 24):
        rect(f, x0, 9, x0 + 5, 57, STONE_MID)
        rect(f, x0, 9, x0, 57, STONE_LIGHT)
        rect(f, x0 + 5, 9, x0 + 5, 57, STONE_DARK)
    # 门楣
    rect(f, 2, 2, 29, 8, STONE_MID)
    rect(f, 2, 2, 29, 2, STONE_LIGHT)
    rect(f, 2, 7, 29, 8, STONE_DARK)
    # 门框内缘 1 px 高亮（§5.8 矩形 + 高亮边）
    rect(f, 8, 10, 8, 57, STONE_LIGHT)
    rect(f, 23, 10, 23, 57, STONE_LIGHT)
    if is_open:
        rect(f, 9, 10, 22, 57, STONE_DEEP)
        rect(f, 9, 10, 9, 57, STONE_DARK)
        rect(f, 22, 10, 22, 57, STONE_DARK)
        # 自下而上的暖光锥：核心实心，外缘 2x2 抖动（不用半透明，§2.7 手法）
        for i, y in enumerate(range(57, 37, -1)):
            half = 6 - (i * 5) // 19
            rect(f, 16 - (half - 1), y, 15 + (half - 1), y, BONE)
            rect(f, 16 - (half // 2), y, 15 + (half // 2), y, AMBER_LIGHT)
            for x in (16 - half, 15 + half):
                if (x + y) % 2 == 0:
                    rect(f, x, y, x, y, BONE)
        # 地面光斑 + 琥珀底边
        rect(f, 12, 55, 19, 57, BONE)
        rect(f, 14, 56, 17, 57, AMBER_LIGHT)
        rect(f, 9, 57, 22, 57, AMBER)
        # 门楣下缘 2 px 琥珀灯
        rect(f, 9, 8, 22, 9, AMBER)
    else:
        rect(f, 9, 10, 22, 57, STONE_MID)
        rect(f, 15, 10, 16, 57, STONE_DEEP)      # 中缝
        rect(f, 9, 21, 22, 22, STONE_DARK)       # 横向石带
        rect(f, 9, 39, 22, 40, STONE_DARK)
        rect(f, 14, 28, 17, 31, AMBER)           # 琥珀锁盘（状态灯，§5.12 允许）
        rect(f, 15, 29, 16, 30, STONE_DEEP)      # 锁孔
        rect(f, 2, 56, 6, 57, MOSS_DARK)
    return outline_frame(f)


def build_gate_closed() -> list[np.ndarray]:
    return [_gate_frame(False)]


def build_gate_open() -> list[np.ndarray]:
    return [_gate_frame(True)]


# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# S4 Boss 场地：石柱 / 碎石平台 / 回血泉
# ---------------------------------------------------------------------------

RUST = (0xD7, 0x76, 0x43)   # 主调 D 锈橙（§2.1：只做锈迹点缀，5~10%）


def build_boss_pillar() -> list[np.ndarray]:
    """24x64 单帧：Boss 场地石柱（右柱实例 flip_h）。

    柱础 + 柱身凹槽 + 柱头 + 锈迹 + 基部苔；脚底贴 y=63。
    """
    f = new_frame(24, 64)
    # 柱础（三段，越往下越暗）
    rect(f, 1, 56, 22, 56, STONE_LIGHT)
    rect(f, 1, 57, 22, 59, STONE_MID)
    rect(f, 1, 60, 22, 61, STONE_DARK)
    rect(f, 1, 56, 1, 61, STONE_LIGHT)
    rect(f, 22, 57, 22, 61, STONE_DARK)
    # 柱身（左窄条受光 / 中调主体 / 右条背光）
    rect(f, 5, 10, 18, 55, STONE_MID)
    rect(f, 5, 10, 6, 55, STONE_LIGHT)
    rect(f, 17, 10, 18, 55, STONE_DARK)
    # 竖向凹槽：暗调且打断成两段，避免读成三条竖杠
    for x in (9, 13):
        rect(f, x, 14, x, 33, STONE_DARK)
        rect(f, x, 35, x, 52, STONE_DARK)
    rect(f, 9, 24, 9, 26, STONE_DEEP)      # 局部崩缝
    rect(f, 13, 42, 13, 45, STONE_DEEP)
    # 柱头
    rect(f, 2, 2, 21, 9, STONE_MID)
    rect(f, 2, 2, 21, 2, STONE_LIGHT)
    rect(f, 2, 8, 21, 9, STONE_DARK)
    rect(f, 2, 2, 2, 9, STONE_LIGHT)
    rect(f, 21, 3, 21, 9, STONE_DARK)
    rect(f, 4, 5, 19, 5, STONE_DARK)
    # 锈迹：自柱头下缘往下淌，1 px 细流（不成片）
    for x, y0, y1 in ((7, 10, 17), (8, 10, 13), (16, 10, 27), (15, 10, 14)):
        rect(f, x, y0, x, y1, RUST)
    rect(f, 18, 57, 19, 57, RUST)          # 础面锈斑
    # 基部苔（贴住柱础，1 px 亮边点缀）
    rect(f, 2, 53, 4, 55, MOSS_DARK)
    rect(f, 3, 54, 3, 54, MOSS_LIGHT)
    rect(f, 2, 55, 2, 55, MOSS_LIGHT)
    rect(f, 19, 54, 21, 55, MOSS_DARK)
    rect(f, 20, 54, 20, 54, MOSS_LIGHT)
    return [outline_frame(f)]


def build_rubble_platform() -> list[np.ndarray]:
    """48x8 单帧：阶段二可站碎石平台（单向碰撞）。顶面受光 + 竖向崩缝 + 两端崩口 + 垂苔。"""
    f = new_frame(48, 8)
    rect(f, 1, 1, 46, 6, STONE_MID)
    rect(f, 1, 1, 46, 1, STONE_LIGHT)
    rect(f, 1, 5, 46, 6, STONE_DARK)
    rect(f, 1, 2, 1, 6, STONE_LIGHT)
    rect(f, 46, 1, 46, 6, STONE_DARK)
    # 崩缝：长短不一，别排成等距竖杠
    for x, y0, y1 in ((9, 2, 5), (18, 2, 4), (27, 2, 5), (36, 2, 3)):
        rect(f, x, y0, x, y1, STONE_DEEP)
    # 两端崩口（剪影不规则）
    clear(f, 1, 1, 3, 1)
    clear(f, 46, 1, 46, 1)
    clear(f, 45, 5, 46, 6)
    clear(f, 1, 6, 2, 6)
    # 底部垂苔：贴住下缘，不做孤立方块
    rect(f, 6, 5, 7, 6, MOSS_DARK)
    rect(f, 6, 5, 6, 5, MOSS_LIGHT)
    rect(f, 25, 6, 26, 6, MOSS_DARK)
    rect(f, 39, 5, 40, 6, MOSS_DARK)
    rect(f, 40, 6, 40, 6, MOSS_LIGHT)
    return [outline_frame(f)]


def build_heal_fountain() -> list[np.ndarray]:
    """24x24 单帧：Boss 门外回血泉（一次性回满）。

    矩形石池（§5.8 机关 = 矩形 + 高亮边）+ 青色水面 + 升起的水光；
    脚底贴 y=22，y=23 留给描边。
    """
    f = new_frame(24, 24)
    # 后沿（池背壁顶面受光）
    rect(f, 4, 12, 19, 12, STONE_LIGHT)
    # 水面：可见两层，后缘高光，两侧 1 px 内壁
    rect(f, 4, 13, 19, 15, CYAN)
    rect(f, 4, 13, 19, 13, CYAN_LIGHT)
    rect(f, 3, 12, 3, 15, STONE_DEEP)
    rect(f, 20, 12, 20, 15, STONE_DEEP)
    # 前壁（池沿顶面受光 + 三段砌石 + 竖向接缝）
    rect(f, 2, 16, 21, 16, STONE_LIGHT)
    rect(f, 2, 17, 21, 20, STONE_MID)
    rect(f, 2, 17, 2, 20, STONE_LIGHT)
    rect(f, 21, 17, 21, 20, STONE_DARK)
    rect(f, 2, 21, 21, 21, STONE_DARK)
    rect(f, 8, 17, 8, 19, STONE_DARK)
    rect(f, 15, 17, 15, 19, STONE_DARK)
    # 底座（略窄，收进一档）
    rect(f, 3, 22, 20, 22, STONE_DARK)
    # 泉光交给代码（使用时的粒子），静帧只保留水面高光，避免悬空光点读成天线
    # 池底苔（贴住下缘的一薄条）
    rect(f, 3, 21, 5, 21, MOSS_DARK)
    rect(f, 18, 21, 20, 21, MOSS_DARK)
    return [outline_frame(f)]


# ---------------------------------------------------------------------------
# S5 残留 FX：落点虚影 / 践踏震波 / 践踏裂纹 / 碎冠碎片
#     §4.5 特效无描边；§2.9 单个特效 ≤4 色；§1.7 alpha 只有 0/255（发光靠抖动，不用半透明）
# ---------------------------------------------------------------------------

FX_HOT = (0xEA, 0xD4, 0xAA)        # 亮芯
FX_FIRE = (0xF7, 0x76, 0x22)       # 火橙
FX_BLOOD = (0xE4, 0x3B, 0x44)      # 危险红（§5.3）
FX_DEEP_RED = (0xA2, 0x26, 0x33)   # 危险暗红（尾焰）
GOLD = (0xFE, 0xAE, 0x34)          # 碎冠主色
GOLD_LIGHT = (0xFE, 0xE7, 0x61)    # 碎冠高光
BRONZE = (0xB8, 0x6F, 0x50)        # 碎冠暗缘


def _telegraph(w: int, h: int, thick: float) -> list[np.ndarray]:
    """椭圆环：径向带宽 thick（占半径比例），2x2 棋盘交替青亮/青，与既有 16/26 px 虚影同语言。"""
    f = new_frame(w, h)
    cx = (w - 1) / 2.0
    cy = (h - 1) / 2.0
    rx = (w - 1) / 2.0
    ry = (h - 1) / 2.0
    inner = 1.0 - thick
    for y in range(h):
        for x in range(w):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            d = dx * dx + dy * dy
            if inner <= d <= 1.0:
                color = CYAN_LIGHT if ((x // 2 + y // 2) % 2 == 0) else CYAN
                f[y, x, :3] = color
                f[y, x, 3] = 255
    return [f]


def build_telegraph_48() -> list[np.ndarray]:
    """48x48：Boss 跃击落点（直径 48，GDD §5.2）。环带比 16/26 px 厚一档，避免远看像细线。"""
    return _telegraph(48, 48, 0.22)


def build_telegraph_24() -> list[np.ndarray]:
    """24x24：碎冠投掷落点（爆炸半径 24 px，GDD §5.2）。"""
    return _telegraph(24, 24, 0.20)


def build_shockwave() -> list[np.ndarray]:
    """16x10：践踏双向震波（高 10 px，90 px/s），向右飞；向左由 flip_h。

    画成向右凸的弧形冲击面（中段最靠右、上下两端收成尖），左侧只留点状拖尾，
    避免上版「实心红色透镜」读成一团。
    """
    f = new_frame(16, 10)
    # 每行「接触面」的右端 x（中段最凸），带宽 2..3 px
    rows = ((0, 7, 8), (1, 9, 11), (2, 11, 13), (3, 13, 15), (4, 14, 15),
            (5, 14, 15), (6, 13, 15), (7, 11, 13), (8, 9, 11), (9, 7, 8))
    for y, x0, x1 in rows:
        rect(f, x0, y, x1, y, FX_BLOOD)
        rect(f, x1, y, x1, y, FX_FIRE)            # 接触面火橙
        rect(f, x1 - 1, y, x1 - 1, y, FX_HOT)     # 接触面亮芯
        rect(f, x0, y, x0, y, FX_DEEP_RED)        # 内缘暗红
    # 拖尾：内缘左侧 2 px 点状（隔格），alpha 只有 0/255
    for y, x0, x1 in rows:
        for x in range(max(0, x0 - 2), x0):
            if (x + y) % 2 == 0:
                rect(f, x, y, x, y, FX_DEEP_RED)
    return [f]


def _line(img: np.ndarray, pts: list[tuple[int, int]], color: Sequence[int]) -> None:
    """把点列连成 4 连通 1 px 折线。"""
    for i in range(len(pts) - 1):
        x0, y0 = pts[i]
        x1, y1 = pts[i + 1]
        steps = max(abs(x1 - x0), abs(y1 - y0))
        for s in range(steps + 1):
            x = x0 + (x1 - x0) * s // steps if steps else x0
            y = y0 + (y1 - y0) * s // steps if steps else y0
            rect(img, x, y, x, y, color)


def build_stomp_crack() -> list[np.ndarray]:
    """48x8：践踏落地裂纹贴图（地面 decal，无描边）：中心小凹坑 + 左右镜像主裂缝 + 分支。

    主裂缝全程 1 px（上版中段加粗读成一块石砖），靠分支与碎屑提供体量。
    """
    f = new_frame(48, 8)
    main_left = [(22, 2), (20, 2), (18, 3), (15, 3), (13, 4), (10, 4),
                 (7, 5), (4, 5), (2, 6), (0, 6)]
    main_right = [(47 - x, y) for x, y in main_left]
    _line(f, main_left, STONE_DEEP)
    _line(f, main_right, STONE_DEEP)
    # 上缘零散提亮（只在折点附近，避免连成一条亮带）
    for x, y in ((20, 2), (15, 3), (10, 4), (4, 5), (27, 2), (32, 3), (37, 4), (43, 5)):
        if f[y - 1, x, 3] == 0:
            rect(f, x, y - 1, x, y - 1, STONE_DARK)
    # 落地凹坑：中心 3x2，只比主缝略厚
    rect(f, 22, 3, 24, 3, STONE_DEEP)
    rect(f, 23, 4, 23, 4, STONE_DEEP)
    # 分支裂缝（左右对称）
    _line(f, [(15, 3), (15, 5), (16, 6)], STONE_DEEP)
    _line(f, [(32, 3), (32, 5), (31, 6)], STONE_DEEP)
    _line(f, [(10, 4), (9, 6)], STONE_DEEP)
    _line(f, [(37, 4), (38, 6)], STONE_DEEP)
    # 飞溅碎屑（1 px，散点）
    for x, y in ((5, 3), (12, 6), (29, 6), (34, 3), (41, 5), (19, 6)):
        rect(f, x, y, x, y, STONE_MID)
    return [f]


def build_crown_shard() -> list[np.ndarray]:
    """8x8：碎冠投掷物（向右飞的冠片：左端两道断齿，右端收成尖端）。"""
    f = new_frame(8, 8)
    # 剪影：显式像素图，避免 1 px 单点突出（上版右侧那根「刺」）
    rows = (
        (0, ((2, GOLD), (4, GOLD))),
        (1, ((2, GOLD), (3, GOLD), (4, GOLD), (5, GOLD))),
        (2, ((1, GOLD), (2, GOLD), (3, GOLD), (4, GOLD), (5, GOLD), (6, GOLD))),
        (3, ((1, GOLD), (2, GOLD), (3, GOLD), (4, GOLD), (5, GOLD), (6, GOLD), (7, GOLD))),
        (4, ((1, GOLD), (2, GOLD), (3, GOLD), (4, GOLD), (5, GOLD), (6, GOLD))),
        (5, ((2, GOLD), (3, GOLD), (4, GOLD), (5, GOLD), (6, GOLD))),
        (6, ((3, GOLD), (4, GOLD), (5, GOLD))),
        (7, ((4, GOLD),)),
    )
    for y, cells in rows:
        for x, color in cells:
            rect(f, x, y, x, y, color)
    # 高光：左上受光（沿断齿口）
    rect(f, 2, 1, 4, 1, GOLD_LIGHT)
    rect(f, 1, 2, 3, 2, GOLD_LIGHT)
    # 暗缘：右下（冠的厚度）
    rect(f, 6, 3, 6, 4, BRONZE)
    rect(f, 5, 5, 6, 5, BRONZE)
    rect(f, 4, 6, 4, 6, BRONZE)
    return [f]


# ---------------------------------------------------------------------------
# S6 L2 机关：崩塌石台（3 帧）+ 尖刺瓦片
#     石台走 props 规则（§4.9 1 px 闭合描边）；尖刺是瓦片类（§4.10 无描边、≤4 色、顶行高光）
# ---------------------------------------------------------------------------

# 神庙暖石瓦片色（与 assets/tiles/temple/*_16x16.png 同一套）
TILE_STONE_DEEP = (0x73, 0x3E, 0x39)   # #733e39
TILE_STONE_MID = (0xB8, 0x6F, 0x50)    # #b86f50
TILE_STONE_LIGHT = (0xC2, 0x85, 0x69)  # #c28569
TILE_STONE_HI = (0xE8, 0xB7, 0x96)     # #e8b796


def build_slab_crumble() -> list[np.ndarray]:
    """16x8 x 3 帧：完整 -> 开裂 -> 已断成三片并下沉（GDD §6.2 踩上 0.60 s 塌，间隔 56 px）。

    三帧共用同一占位（x1..14 / y2..6 一带），坠落交给代码下移整数像素，图里只表现「断开」。
    """
    frames: list[np.ndarray] = []

    def base(top: int) -> np.ndarray:
        """一块 16x8 的石台：顶行受光、底行压暗、左缘亮右缘暗。"""
        f = new_frame(16, 8)
        rect(f, 1, top, 14, 6, STONE_MID)
        rect(f, 1, top, 14, top, STONE_LIGHT)
        rect(f, 1, 6, 14, 6, STONE_DARK)
        rect(f, 1, top + 1, 1, 5, STONE_LIGHT)
        rect(f, 14, top + 1, 14, 5, STONE_DARK)
        return f

    # f0 完整：中线接缝 + 顶面一处薄苔 + 底缘一点垂苔
    f = base(2)
    rect(f, 8, 2, 8, 5, STONE_DARK)
    rect(f, 2, 2, 4, 2, MOSS_DARK)
    rect(f, 3, 2, 3, 2, MOSS_LIGHT)
    rect(f, 12, 6, 14, 6, MOSS_DARK)
    clear(f, 6, 2, 6, 2)                     # 顶缘小崩口
    frames.append(f)

    # f1 开裂：两条贯穿裂纹 + 顶缘两处崩口 + 右缘崩口，苔被撑开
    f = base(2)
    _line(f, [(4, 2), (3, 4), (4, 6)], STONE_DEEP)
    _line(f, [(11, 2), (12, 4), (11, 6)], STONE_DEEP)
    _line(f, [(8, 2), (8, 3)], STONE_DEEP)
    _line(f, [(7, 4), (6, 5)], STONE_DEEP)
    clear(f, 6, 2, 6, 2)
    clear(f, 13, 2, 13, 2)
    clear(f, 0, 3, 0, 3)
    clear(f, 15, 4, 15, 5)
    rect(f, 2, 2, 3, 2, MOSS_DARK)
    rect(f, 2, 2, 2, 2, MOSS_LIGHT)
    rect(f, 12, 6, 14, 6, MOSS_DARK)
    frames.append(f)

    # f2 已断：三片错位下沉（左片最高、中片最低），缝里露出深色断面，苔只剩左片一角
    f = new_frame(16, 8)
    # 左片 x1..5，顶 y2
    rect(f, 1, 2, 5, 6, STONE_MID)
    rect(f, 1, 2, 5, 2, STONE_LIGHT)
    rect(f, 1, 6, 5, 6, STONE_DARK)
    rect(f, 1, 3, 1, 5, STONE_LIGHT)
    rect(f, 5, 3, 5, 6, STONE_DEEP)          # 左片断面
    # 中片 x6..10，顶 y4（沉下去 2 px）
    rect(f, 6, 4, 10, 6, STONE_MID)
    rect(f, 6, 4, 10, 4, STONE_LIGHT)
    rect(f, 6, 6, 10, 6, STONE_DARK)
    rect(f, 10, 5, 10, 6, STONE_DEEP)        # 中片断面
    # 右片 x11..14，顶 y3
    rect(f, 11, 3, 14, 6, STONE_MID)
    rect(f, 11, 3, 14, 3, STONE_LIGHT)
    rect(f, 11, 6, 14, 6, STONE_DARK)
    rect(f, 14, 4, 14, 5, STONE_DARK)
    # 断面之间的暗槽（读作已裂开）
    rect(f, 6, 2, 6, 3, STONE_DEEP)
    rect(f, 11, 2, 11, 2, STONE_DEEP)
    rect(f, 1, 2, 2, 2, MOSS_DARK)           # 残苔
    rect(f, 8, 2, 9, 2, STONE_DARK)          # 飞起的碎渣
    frames.append(f)

    return [outline_frame(fr) for fr in frames]


def build_temple_spikes() -> list[np.ndarray]:
    """16x16：尖刺瓦片（L2 184 px 尖刺坑）。瓦片类：无描边、4 色（§4.3/§4.10）。

    4 根尖刺、4 px 一个周期，峰高 9 px、谷高 3 px；受光面统一亮色，只有尖端与右侧暗棱上色差，
    避免上版「每列一色」读成栅栏。
    """
    f = new_frame(16, 16)
    heights = (3, 6, 9, 6)                   # 周期内 4 列的地面以上高度（峰在第 3 列）
    base_top = 13                            # 底座从 y=13 起
    for x in range(16):
        off = x % 4
        top = base_top - heights[off]
        rect(f, x, top, x, base_top - 1, TILE_STONE_LIGHT)
        if off == 3:                         # 右侧暗棱
            rect(f, x, top, x, base_top - 1, TILE_STONE_MID)
    # 尖端 2 px 高光（峰列及其左侧一列）
    for tip in (2, 6, 10, 14):
        rect(f, tip, base_top - heights[2], tip, base_top - heights[2] + 1, TILE_STONE_HI)
        rect(f, tip - 1, base_top - heights[1], tip - 1, base_top - heights[1], TILE_STONE_HI)
    # 底座：顶行亮、下两行暗
    rect(f, 0, base_top, 15, base_top, TILE_STONE_MID)
    rect(f, 0, base_top + 1, 15, 15, TILE_STONE_DEEP)
    return [f]


BUILDERS.update({
    "props_checkpoint_pillar_light_sheet_3f_16x40.png": build_checkpoint_pillar,
    "props_save_marker_8x16.png": build_save_marker,
    "props_stele_12x28.png": build_stele,
    "props_gate_closed_32x64.png": build_gate_closed,
    "props_gate_open_32x64.png": build_gate_open,
    "props_boss_pillar_24x64.png": build_boss_pillar,
    "props_rubble_platform_48x8.png": build_rubble_platform,
    "props_heal_fountain_24x24.png": build_heal_fountain,
    "fx_telegraph_mark_48x48.png": build_telegraph_48,
    "fx_telegraph_mark_24x24.png": build_telegraph_24,
    "fx_shockwave_16x10.png": build_shockwave,
    "fx_stomp_crack_48x8.png": build_stomp_crack,
    "fx_crown_shard_8x8.png": build_crown_shard,
    "props_slab_crumble_sheet_3f_16x8.png": build_slab_crumble,
    "temple_spikes_16x16.png": build_temple_spikes,
})


# ---------------------------------------------------------------------------
# 落盘
# ---------------------------------------------------------------------------


def build_sheet(frames: list[np.ndarray], spec: Spec) -> np.ndarray:
    for i, f in enumerate(frames):
        if f.shape[0] != spec.h or f.shape[1] != spec.w:
            raise SystemExit(
                f"[build_props] {spec.name} f{i} 尺寸 {f.shape[1]}x{f.shape[0]} "
                f"!= {spec.w}x{spec.h}"
            )
    sheet = np.zeros((spec.h, spec.w * spec.frames, 4), dtype=np.uint8)
    for i, f in enumerate(frames):
        sheet[:, i * spec.w:(i + 1) * spec.w] = f
    return sheet


def write_png(img: np.ndarray, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, "RGBA").save(path, format="PNG", optimize=True)


def save(sheet: np.ndarray, spec: Spec) -> None:
    """写进 assets/ 的入库名（只在人工验收通过后由 --promote 调用）。"""
    write_png(sheet, spec.path)


def save_preview(img: np.ndarray, label: str) -> None:
    big = Image.fromarray(img, "RGBA")
    big = big.resize((big.width * PREVIEW_SCALE, big.height * PREVIEW_SCALE), Image.NEAREST)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    big.save(PREVIEW_DIR / (label + "_x8.png"), format="PNG")


# ---------------------------------------------------------------------------
# 两段式：art_source 原始生成区 -> assets 入库名
# ---------------------------------------------------------------------------


def stage_dir(spec: Spec) -> Path:
    return STAGE_MAP[spec.out_dir]


def raw_stem(spec: Spec, day: str) -> str:
    """art_source/README.md：<日期>_<工具>_<对象>_<动作>_v<版本>，<对象> = 所在目录名。"""
    subject = stage_dir(spec).name
    stem = spec.name[: -len(".png")]
    action = stem[len(subject) + 1:] if stem.startswith(subject + "_") else stem
    return f"{day}_{RAW_PREFIX}_{subject}_{action}_v1"


def find_staged(spec: Spec) -> Path | None:
    """在原始生成区找该道具的最近一版原图（验收通过后据此复制）。"""
    subject = stage_dir(spec).name
    stem = spec.name[: -len(".png")]
    action = stem[len(subject) + 1:] if stem.startswith(subject + "_") else stem
    hits = sorted(stage_dir(spec).glob(f"*_{RAW_PREFIX}_{subject}_{action}_v*.png"))
    return hits[-1] if hits else None


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="build_props.py",
        description="RK-059 场景道具确定性生成器（Endesga 32 · alpha 0/255 · 1 px #181425 描边）",
    )
    p.add_argument("--stage", action="store_true",
                   help="把帧写进 art_source/ 原始生成区（默认行为，待人工验收）")
    p.add_argument("--promote", action="store_true",
                   help="人工验收通过后：art_source 原图 -> assets/ 入库名")
    p.add_argument("--check", action="store_true", help="只断言 assets/ 已入库的 PNG，不写盘")
    p.add_argument("--strict", action="store_true", help="配合 --check：缺文件也算失败")
    p.add_argument("--list", action="store_true", help="列出规格表")
    p.add_argument("--only", default=None, help="只处理文件名含该子串的项")
    p.add_argument("--preview", action="store_true", help=f"额外输出 {PREVIEW_SCALE}x 预览到 out/rk059/preview/")
    p.add_argument("--day", default=time.strftime("%Y%m%d"),
                   help="原图文件名里的 8 位日期（默认今天）")
    return p


def select_specs(only: str | None) -> list[Spec]:
    return [s for s in SPECS if only is None or only in s.name]


def promote_one(spec: Spec) -> tuple[bool, str]:
    src = find_staged(spec)
    if src is None:
        return False, f"{spec.name}: art_source 里没有原图（先 --stage 生成并等人工验收）"
    write_png(px.load_rgba(src), spec.path)
    return True, f"{src.relative_to(ROOT).as_posix()} -> {spec.path.relative_to(ROOT).as_posix()}"


def main(argv: Sequence[str] | None = None) -> int:
    args = build_parser().parse_args(list(argv) if argv is not None else None)
    specs = select_specs(args.only)
    if not specs:
        print(f"[build_props] --only {args.only!r} 没有匹配项", file=sys.stderr)
        return EXIT_ARGS

    if args.list:
        for s in specs:
            kind = "sheet" if s.frames > 1 else "single"
            print(f"{s.name:48s} {s.w}x{s.h} {kind} f={s.frames} "
                  f"outline={int(s.outline)} max_colors={s.max_colors}  {s.note}")
        print(f"[build_props] specs={len(specs)}")
        return EXIT_OK

    problems: list[str] = []
    done = 0
    pending: list[str] = []
    staged: list[str] = []

    for s in specs:
        builder = BUILDERS.get(s.name)

        # ① 验收通过后：原图 -> assets 入库名
        if args.promote:
            ok, msg = promote_one(s)
            if not ok:
                pending.append(s.name)
                print(f"[build_props] SKIP {msg}", file=sys.stderr)
            else:
                done += 1
                staged.append(msg)
                if args.preview and s.path.is_file():
                    save_preview(px.load_rgba(s.path), s.path.stem)
            continue

        # ② 只断言 assets/ 里已验收的文件
        if args.check:
            if s.path.is_file():
                done += 1
                problems.extend(validate_file(s))
            else:
                src = find_staged(s)
                pending.append(s.name)
                note = f"（art_source 已有原图 {src.name}，待验收）" if src else ""
                if args.strict:
                    problems.append(f"{s.name}: assets/ 缺文件{note}")
            continue

        # ③ 默认：生成到 art_source/ 原始生成区
        if builder is None:
            src = find_staged(s)
            if src is None:
                pending.append(s.name)
            else:
                staged.append(f"{src.relative_to(ROOT).as_posix()}（已有原图，等验收）")
            continue
        frames = builder()
        frame_problems = validate_array(frames, s)
        if frame_problems:
            problems.extend(frame_problems)
            continue
        sheet = build_sheet(frames, s)
        target = stage_dir(s) / (raw_stem(s, args.day) + ".png")
        write_png(sheet, target)
        done += 1
        staged.append(target.relative_to(ROOT).as_posix())
        if args.preview:
            save_preview(sheet, target.stem)

    for problem in problems:
        print(f"[build_props] FAIL {problem}", file=sys.stderr)
    mode = "promote" if args.promote else ("check" if args.check else "stage")
    print(
        f"[build_props] mode={mode} specs={len(specs)} done={done} "
        f"pending={len(pending)} problems={len(problems)}"
    )
    for item in staged:
        print(f"[build_props] {mode}: {item}")
    if pending and not args.strict:
        print(f"[build_props] 待做（S2–S6 补绘制函数）：{', '.join(pending)}")
    return EXIT_OK if not problems else EXIT_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
