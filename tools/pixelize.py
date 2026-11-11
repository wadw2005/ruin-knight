#!/usr/bin/env python3
"""tools/pixelize.py - 批量把「伪像素」图转成真像素精灵（ruin-knight）。

背景
----
AI 出的「伪像素」图看起来像像素画，但每个「像素」其实是 8~16 个真实像素组成的大色块，
边缘还带抗锯齿、半透明与噪点。本脚本把它还原成「1 块 = 1 像素」的真像素图，并强制：

- RGB 只落在 Endesga 32（docs/palette/endesga-32.hex，style-bible §2.1）；
- alpha 只有 0 / 255（style-bible §1.7 / §2.2）；
- 缩放一律 Image.NEAREST，绝不插值。

处理顺序（固定，不跳步，对应 style-bible §9.3）
-----------------------------------------------
去背景 -> 检测块 -> 按块缩小 -> 量化 -> alpha 二值化 -> 去杂点 -> 放入画布 -> 输出

用法
----
    python tools/pixelize.py 输入.png --target 16x24 --canvas 32x32

    python tools/pixelize.py art_source/sprites/enemies/mossguard -r \\
        --target 24x24 --canvas 32x32 --preview

    python tools/pixelize.py -h

输出（默认 out/，验收后再搬进 assets/）
---------------------------------------
    {base}_WxH.png           真像素原图
    {base}_WxH_x8.png        8 倍放大（NEAREST）
    {base}_WxH_report.json   报告
    {base}_WxH_compare.png   仅 --preview：原图 / 结果 并排对照

依赖：Pillow、numpy。rembg 可选：装了走 AI 抠图，没装走四角取色 + 边缘连通抠图。
"""

from __future__ import annotations

import argparse
import json
import math
import os
import sys
import time
from collections import deque
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Sequence

try:
    import numpy as np
    from PIL import Image
except ImportError as exc:  # pragma: no cover - 环境问题，不进正常流程
    sys.exit(
        f"[pixelize] 缺少依赖 {getattr(exc, 'name', exc)}：pip install pillow numpy"
    )

ROOT = Path(__file__).resolve().parent.parent
PALETTE_CANDIDATES = (
    ROOT / "docs" / "palette" / "endesga-32.hex",
    ROOT / "tools" / "palettes" / "endesga-32.hex",
)
DEFAULT_OUT_DIR = ROOT / "out"
IMAGE_SUFFIXES = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}

PREVIEW_SCALE = 8          # _x8.png 的放大倍数（style-bible 用 800% 放大验收）
BG_TOLERANCE = 32          # 取色抠图的单通道容差（0..255）
VARIANCE_TOLERANCE = 0.02  # 块方差 / 全图方差 的容忍系数，见 _detect_cell
MIN_CONFIDENCE = 1.5       # 网格置信度低于此值 -> 认为图已是 1 px，按不缩小处理
EXIT_OK, EXIT_IMAGE_FAIL, EXIT_ARGS = 0, 1, 2

NL = chr(10)


class PixelizeError(Exception):
    """单张图处理失败；抛出时不写任何文件。"""


# ---------------------------------------------------------------------------
# 数据结构
# ---------------------------------------------------------------------------


@dataclass
class Config:
    """命令行参数的规范化结果。"""

    pixel_size: int | None
    target: tuple[int, int] | None
    sample: str
    bg: str
    alpha_threshold: int
    min_island: int
    outline: tuple[int, int, int] | None
    canvas: tuple[int, int] | None
    anchor: str
    preview: bool
    out_dir: Path
    name: str | None
    recursive: bool
    palette_path: Path
    snap_feet: bool = False
    require_body: tuple[int, int] | None = None
    sheet: Path | None = None


@dataclass
class Grid:
    """检测到的「伪像素」网格。"""

    cell: int
    ox: int
    oy: int
    xs: list[tuple[int, int]]
    ys: list[tuple[int, int]]
    confidence: float

    @property
    def cols(self) -> int:
        return len(self.xs)

    @property
    def rows(self) -> int:
        return len(self.ys)

    @property
    def size(self) -> tuple[int, int]:
        return (self.cols, self.rows)


@dataclass
class Report:
    """每张图的处理报告，落盘为 _report.json。"""

    source: str
    output: str = ""
    output_x8: str = ""
    output_compare: str = ""
    src_size: tuple[int, int] = (0, 0)
    bg_mode: str = ""
    cell: int = 1
    origin: tuple[int, int] = (0, 0)
    grid: tuple[int, int] = (0, 0)
    confidence: float = 1.0
    target: tuple[int, int] | None = None
    canvas: tuple[int, int] = (0, 0)
    anchor: str = ""
    offset: tuple[int, int] = (0, 0)
    colors_in: int = 0
    colors_out: int = 0
    palette_bad: int = 0
    semi_alpha: int = 0
    islands_removed: int = 0
    islands_removed_px: int = 0
    outline_px: int = 0
    outline_gaps: int = 0
    trimmed: tuple[int, int] = (0, 0)
    feet_row: int = -1
    body: tuple[int, int] | None = None
    warnings: list[str] = field(default_factory=list)
    elapsed_ms: int = 0


# ---------------------------------------------------------------------------
# 0. 参数与输入
# ---------------------------------------------------------------------------


def parse_size(text: str) -> tuple[int, int]:
    """把 32x32 / 32X32 / 32×32 / 32*32 解析成 (32, 32)。"""
    for sep in ("x", "X", "×", "*"):
        if sep in text:
            head, _, tail = text.partition(sep)
            head, tail = head.strip(), tail.strip()
            if head.isdigit() and tail.isdigit():
                w, h = int(head), int(tail)
                if w > 0 and h > 0:
                    return (w, h)
    raise PixelizeError(f"尺寸格式应为 WxH（例 32x32），收到：{text!r}")


def parse_hex_color(text: str) -> tuple[int, int, int]:
    t = text.strip().lstrip("#")
    if len(t) == 3:
        t = "".join(ch * 2 for ch in t)
    if len(t) != 6:
        raise PixelizeError(f"颜色格式应为 #RRGGBB，收到：{text!r}")
    try:
        return (int(t[0:2], 16), int(t[2:4], 16), int(t[4:6], 16))
    except ValueError as exc:
        raise PixelizeError(f"颜色格式应为 #RRGGBB，收到：{text!r}") from exc


def hex_color(color: Sequence[int]) -> str:
    return "".join(f"{int(c) & 0xFF:02x}" for c in color)


def load_palette(path: Path) -> np.ndarray:
    """读 32 行 hex 色板，返回 (N, 3) uint8。"""
    if not path.is_file():
        raise PixelizeError(f"色板文件不存在：{path}")
    colors: list[tuple[int, int, int]] = []
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#"):
            continue
        colors.append(parse_hex_color(line))
    if not colors:
        raise PixelizeError(f"色板为空：{path}")
    return np.array(colors, dtype=np.uint8)


def default_palette_path() -> Path:
    for p in PALETTE_CANDIDATES:
        if p.is_file():
            return p
    return PALETTE_CANDIDATES[0]


def collect_inputs(paths: Sequence[Path], recursive: bool) -> list[Path]:
    found: list[Path] = []
    for p in paths:
        if not p.exists():
            raise PixelizeError(f"输入不存在：{p}")
        if p.is_dir():
            pattern = "**/*" if recursive else "*"
            found.extend(
                sorted(
                    f
                    for f in p.glob(pattern)
                    if f.is_file() and f.suffix.lower() in IMAGE_SUFFIXES
                )
            )
        elif p.suffix.lower() in IMAGE_SUFFIXES:
            found.append(p)
        else:
            raise PixelizeError(
                f"不支持的图片格式：{p}（支持 {', '.join(sorted(IMAGE_SUFFIXES))}）"
            )
    seen: set[Path] = set()
    unique: list[Path] = []
    for p in found:
        key = p.resolve()
        if key not in seen:
            seen.add(key)
            unique.append(p)
    return unique


def load_rgba(path: Path) -> np.ndarray:
    try:
        with Image.open(path) as im:
            return np.array(im.convert("RGBA"), dtype=np.uint8)
    except Exception as exc:  # PIL 的异常类型很杂，统一转成自己的错误
        raise PixelizeError(f"无法读取图片：{path}（{exc}）") from exc


# ---------------------------------------------------------------------------
# 1. 去背景
# ---------------------------------------------------------------------------


def _border_opaque_ratio(img: np.ndarray) -> float:
    a = img[:, :, 3]
    border = np.concatenate([a[0, :], a[-1, :], a[:, 0], a[:, -1]])
    return float((border >= 128).mean()) if border.size else 0.0


def estimate_bg_color(img: np.ndarray, patch_ratio: float = 0.08) -> np.ndarray | None:
    """四角取中位数当作背景色；取不到不透明像素则返回 None。"""
    h, w = img.shape[:2]
    ph = max(2, int(h * patch_ratio))
    pw = max(2, int(w * patch_ratio))
    patches = [
        img[:ph, :pw],
        img[:ph, -pw:],
        img[-ph:, :pw],
        img[-ph:, -pw:],
    ]
    px = np.concatenate([p.reshape(-1, 4) for p in patches], axis=0)
    opaque = px[px[:, 3] >= 128][:, :3]
    if opaque.size == 0:
        return None
    return np.median(opaque.astype(np.float64), axis=0)


def _flood_from_border(mask: np.ndarray, max_iter: int = 8192) -> np.ndarray:
    """保留与图像边缘 4 连通的部分，避免抠掉身体内部同色区域。"""
    cur = np.zeros_like(mask)
    cur[0, :] = mask[0, :]
    cur[-1, :] = mask[-1, :]
    cur[:, 0] |= mask[:, 0]
    cur[:, -1] |= mask[:, -1]
    cur &= mask
    for _ in range(max_iter):
        grown = cur.copy()
        grown[1:, :] |= cur[:-1, :]
        grown[:-1, :] |= cur[1:, :]
        grown[:, 1:] |= cur[:, :-1]
        grown[:, :-1] |= cur[:, 1:]
        grown &= mask
        if grown.sum() == cur.sum():
            return grown
        cur = grown
    return cur


def key_background(img: np.ndarray, color: np.ndarray) -> np.ndarray:
    """把与 color 相近、且与边缘连通的像素置为全透明。"""
    rgb = img[:, :, :3].astype(np.int16)
    diff = np.abs(rgb - color.reshape(1, 1, 3).astype(np.int16)).max(axis=2)
    near = (diff <= BG_TOLERANCE) & (img[:, :, 3] >= 128)
    outside = _flood_from_border(near)
    out = img.copy()
    out[outside, 3] = 0
    out[out[:, :, 3] == 0] = 0
    return out


def _rembg_remove(img: np.ndarray) -> np.ndarray | None:
    try:
        from rembg import remove  # type: ignore
    except Exception:
        return None
    import io

    try:
        src = Image.fromarray(img, "RGBA")
        buf = io.BytesIO()
        remove(src).save(buf, format="PNG")
        buf.seek(0)
        out = np.array(Image.open(buf).convert("RGBA"), dtype=np.uint8)
    except Exception as exc:
        raise PixelizeError(f"rembg 处理失败：{exc}") from exc
    if out.shape != img.shape:
        raise PixelizeError(f"rembg 返回尺寸异常：{out.shape} != {img.shape}")
    return out


def remove_background(img: np.ndarray, cfg: Config) -> tuple[np.ndarray, str]:
    mode = cfg.bg
    if mode == "none":
        return img, "none"
    if mode == "rembg":
        out = _rembg_remove(img)
        if out is None:
            raise PixelizeError(
                "--bg rembg 需要 rembg（未安装）。安装：pip install rembg；"
                "或改用 --bg auto / --bg '#RRGGBB'"
            )
        return out, "rembg"
    if mode == "auto":
        out = _rembg_remove(img)
        if out is not None:
            return out, "rembg"
        if _border_opaque_ratio(img) < 0.2:
            return img, "existing-alpha"
        color = estimate_bg_color(img)
        if color is None:
            return img, "existing-alpha"
        return key_background(img, color), "key#" + hex_color(color)
    if mode.startswith("#"):
        color = np.array(parse_hex_color(mode), dtype=np.float64)
        return key_background(img, color), "key#" + hex_color(color)
    raise PixelizeError(f"--bg 取值非法：{mode!r}（auto / rembg / none / #RRGGBB）")


# ---------------------------------------------------------------------------
# 2. 检测块
# ---------------------------------------------------------------------------


def _spans(phase: int, size: int, cell: int) -> list[tuple[int, int]]:
    """按 cell 切块；phase 为网格线相位（0..cell-1）。

    首/尾不足一整块的边条并入相邻块，避免把一个像素列切成两个薄片。
    """
    s = phase % cell
    spans: list[tuple[int, int]] = []
    x = 0
    if s and s < size:
        first_end = min(size, s + cell)
        spans.append((0, first_end))
        x = first_end
    while x < size:
        x1 = min(size, x + cell)
        spans.append((x, x1))
        x = x1
    return spans


def _integral(a: np.ndarray) -> np.ndarray:
    """带 0 边界的二维前缀和。"""
    shape = (a.shape[0] + 1, a.shape[1] + 1) + a.shape[2:]
    p = np.zeros(shape, dtype=np.float64)
    p[1:, 1:] = np.cumsum(np.cumsum(a, axis=0), axis=1)
    return p


def _edge_energy(rgb: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """边缘能量图；两侧都记分，便于把边界相位对齐到列/行索引。"""
    f = rgb.astype(np.float32) * mask[:, :, np.newaxis]
    e = np.zeros(mask.shape, dtype=np.float32)
    gx = np.abs(np.diff(f, axis=1)).sum(axis=2)
    gy = np.abs(np.diff(f, axis=0)).sum(axis=2)
    e[:, :-1] += gx
    e[:, 1:] += gx
    e[:-1, :] += gy
    e[1:, :] += gy
    return e


def _best_phase(profile: np.ndarray, cell: int) -> tuple[int, float] | None:
    """返回块起点相位 s（0..cell-1）与其对比度（边界均值 / 全体均值）。

    边界能量在分界线两侧的像素上都会记分，所以相位 p 与 p+1 得分几乎相同。
    这里统一换算成「块起点」s=(p+1)%cell，同分时取最小的 s，
    避免整数倍放大图被斜切 1 px（会把两个像素列混进同一块）。
    """
    overall = float(profile.mean())
    if overall <= 1e-6:
        return None
    scores: list[tuple[int, float]] = []
    for p in range(cell):
        seg = profile[p::cell]
        if seg.size < 2:
            continue
        scores.append((p, float(seg.mean())))
    if not scores:
        return None
    best_v = max(v for _, v in scores)
    cands = [(p, v) for p, v in scores if v >= best_v * 0.995]
    p, v = min(cands, key=lambda pv: (pv[0] + 1) % cell)
    return (p + 1) % cell, v / overall


def _phase_for_cell(
    rgb: np.ndarray, mask: np.ndarray, cell: int
) -> tuple[int, int]:
    """给定块大小，求 x/y 方向的网格起点相位。"""
    energy = _edge_energy(rgb, mask)
    ex = energy.sum(axis=0)
    ey = energy.sum(axis=1)
    px = _best_phase(ex, cell)
    py = _best_phase(ey, cell)
    ox = px[0] if px else 0
    oy = py[0] if py else 0
    return ox, oy


def _block_variance(
    i_w: np.ndarray,
    i_s: np.ndarray,
    i_q: np.ndarray,
    img_shape: tuple[int, int],
    xs: Sequence[tuple[int, int]],
    ys: Sequence[tuple[int, int]],
) -> float:
    """用前缀和求「每个块内部方差」的均值（只在 alpha>=128 的像素上统计）。"""
    if not xs or not ys:
        return 0.0
    x0 = np.array([s[0] for s in xs])
    x1 = np.array([s[1] for s in xs])
    y0 = np.array([s[0] for s in ys])
    y1 = np.array([s[1] for s in ys])
    yy0, yy1 = y0[:, np.newaxis], y1[:, np.newaxis]
    xx0, xx1 = x0[np.newaxis, :], x1[np.newaxis, :]

    n = i_w[yy1, xx1] - i_w[yy0, xx1] - i_w[yy1, xx0] + i_w[yy0, xx0]
    s = i_s[yy1, xx1] - i_s[yy0, xx1] - i_s[yy1, xx0] + i_s[yy0, xx0]
    q = i_q[yy1, xx1] - i_q[yy0, xx1] - i_q[yy1, xx0] + i_q[yy0, xx0]

    valid = n > 0.5
    if not valid.any():
        return 0.0
    nv = n[valid][:, np.newaxis]
    mean = s[valid] / nv
    var = np.clip(q[valid] / nv - mean * mean, 0.0, None)
    return float(var.mean())


def _detect_cell(
    rgb: np.ndarray, mask: np.ndarray, max_cell: int
) -> tuple[int, int, int, float]:
    """自动检测块大小与网格起点。

    评分 = 边界对比度 x 块内平整度：
    - 对比度：真实块大小的整数倍都对得上边界，取「边界能量 / 平均能量」；
    - 平整度：块内方差越小越像「一块 = 一像素」，用来排除把 1 px 图像误缩小。
    取置信度最高者；若多个候选接近，取最小（避免把 8 选成 16）。
    """
    h, w = mask.shape
    energy = _edge_energy(rgb, mask)
    ex = energy.sum(axis=0)
    ey = energy.sum(axis=1)
    if float(ex.sum()) <= 1e-6 or float(ey.sum()) <= 1e-6:
        return 1, 0, 0, 1.0

    maskf = mask.astype(np.float64)
    imgf = rgb.astype(np.float64) * maskf[:, :, np.newaxis]
    i_w = _integral(maskf)
    i_s = _integral(imgf)
    i_q = _integral(imgf * rgb.astype(np.float64))
    whole = np.clip(
        i_q[h, w] / max(i_w[h, w], 1.0) - (i_s[h, w] / max(i_w[h, w], 1.0)) ** 2,
        0.0,
        None,
    )
    var_all = float(whole.mean())
    if var_all <= 1e-9:
        var_all = 1.0

    scores: list[tuple[int, int, int, float]] = []
    for cell in range(2, max_cell + 1):
        px = _best_phase(ex, cell)
        py = _best_phase(ey, cell)
        if px is None or py is None:
            continue
        ox, cx = px
        oy, cy = py
        contrast = math.sqrt(max(cx, 1e-6) * max(cy, 1e-6))
        xs = _spans(ox, w, cell)
        ys = _spans(oy, h, cell)
        v = _block_variance(i_w, i_s, i_q, (h, w), xs, ys)
        flat = 1.0 / (1.0 + v / (VARIANCE_TOLERANCE * var_all))
        scores.append((cell, ox, oy, contrast * flat))

    if not scores:
        return 1, 0, 0, 1.0
    best = max(s[3] for s in scores)
    if best < MIN_CONFIDENCE:
        return 1, 0, 0, best
    for cell, ox, oy, score in scores:  # scores 已按 cell 升序
        if score >= best * 0.95:
            return cell, ox, oy, score
    return 1, 0, 0, best


def detect_grid(img: np.ndarray, cfg: Config) -> tuple[Grid, list[str]]:
    """确定块大小、起点，并切出 x/y 区间。"""
    warnings: list[str] = []
    h, w = img.shape[:2]
    mask = img[:, :, 3] >= 128
    if not mask.any():
        raise PixelizeError(
            "去背景后没有不透明像素：试试 --bg none 或 --bg '#RRGGBB'"
        )
    rgb = img[:, :, :3]

    max_cell = max(2, min(64, min(h, w) // 3))
    auto_cell, auto_ox, auto_oy, auto_conf = _detect_cell(rgb, mask, max_cell)

    hint: int | None = None
    if cfg.target is not None:
        tw, th = cfg.target
        if w % tw == 0 and h % th == 0 and (w // tw) == (h // th) and w // tw >= 1:
            hint = w // tw

    if cfg.pixel_size is not None:
        cell = cfg.pixel_size
        ox, oy = _phase_for_cell(rgb, mask, cell)
        confidence = 1.0
        if cell * cell > h * w:
            raise PixelizeError(f"--pixel-size {cell} 大于整张图")
    elif hint is not None:
        cell, ox, oy, confidence = hint, 0, 0, 1.0
        if auto_conf >= MIN_CONFIDENCE and auto_cell != hint:
            warnings.append(
                f"尺寸推算 cell={hint}，自动检测 cell={auto_cell}（confidence={auto_conf:.2f}）"
            )
    else:
        cell, ox, oy, confidence = auto_cell, auto_ox, auto_oy, auto_conf
        if confidence < MIN_CONFIDENCE:
            warnings.append(
                f"未检测到可靠网格（confidence={confidence:.2f}），按 1 px 处理；"
                "若是放大图请显式指定 --pixel-size"
            )

    xs = _spans(ox, w, cell)
    ys = _spans(oy, h, cell)
    grid = Grid(cell=cell, ox=ox, oy=oy, xs=xs, ys=ys, confidence=confidence)
    return grid, warnings


# ---------------------------------------------------------------------------
# 3. 按块缩小（只用取样，不 resize）
# ---------------------------------------------------------------------------


def _sample_color(
    rgb: np.ndarray, alpha: np.ndarray, y0: int, y1: int, x0: int, x1: int, method: str
) -> np.ndarray:
    """取块内颜色代表值。

    优先只看块中心的 50%：AI 输出常有 1~2 px 模糊，块边缘会渗进相邻像素的颜色，
    用整块取众数会把细节吃掉；中心区域在没有模糊时结果相同。
    """
    bh, bw = y1 - y0, x1 - x0
    my, mx = max(0, bh // 4), max(0, bw // 4)
    for cy0, cy1, cx0, cx1 in (
        (y0 + my, y1 - my, x0 + mx, x1 - mx),
        (y0, y1, x0, x1),
    ):
        block = rgb[cy0:cy1, cx0:cx1]
        keep = alpha[cy0:cy1, cx0:cx1] >= 128
        if keep.any():
            px = block[keep]
            break
    else:
        return np.zeros(3, dtype=np.float32)
    if method == "center":
        cy = (y0 + y1 - 1) // 2
        cx = (x0 + x1 - 1) // 2
        return rgb[cy, cx].astype(np.float32)
    if method == "mean":
        return px.astype(np.float32).mean(axis=0)
    # mode：块内出现最多的颜色（AI 图有噪点时最稳）
    colors, counts = np.unique(px.reshape(-1, 3), axis=0, return_counts=True)
    return colors[int(counts.argmax())].astype(np.float32)


def shrink(img: np.ndarray, grid: Grid, method: str) -> np.ndarray:
    """1 块 -> 1 像素。alpha 取块内不透明覆盖率，供第 5 步二值化。"""
    out = np.zeros((grid.rows, grid.cols, 4), dtype=np.uint8)
    rgb = img[:, :, :3]
    alpha = img[:, :, 3]
    for j, (y0, y1) in enumerate(grid.ys):
        for i, (x0, x1) in enumerate(grid.xs):
            a = alpha[y0:y1, x0:x1]
            coverage = float(a.mean()) / 255.0
            out[j, i, :3] = np.clip(
                _sample_color(rgb, alpha, y0, y1, x0, x1, method).round(), 0, 255
            ).astype(np.uint8)
            out[j, i, 3] = int(round(coverage * 255.0))
    return out


# ---------------------------------------------------------------------------
# 4. 量化（只动 RGB）
# ---------------------------------------------------------------------------


def quantize(small: np.ndarray, palette: np.ndarray) -> np.ndarray:
    """RGB 最近邻吸附到色板；alpha 原样保留。"""
    out = small.copy()
    if out.size == 0:
        return out
    rgb = out[:, :, :3].astype(np.int32)
    flat = rgb.reshape(-1, 3)
    pal = palette.astype(np.int32)
    d = ((flat[:, np.newaxis, :] - pal[np.newaxis, :, :]) ** 2).sum(axis=2)
    idx = d.argmin(axis=1)
    out[:, :, :3] = palette[idx].reshape(rgb.shape).astype(np.uint8)
    return out


# ---------------------------------------------------------------------------
# 5. alpha 二值化
# ---------------------------------------------------------------------------


def binarize(small: np.ndarray, threshold: int) -> np.ndarray:
    out = small.copy()
    out[:, :, 3] = np.where(out[:, :, 3] >= threshold, 255, 0).astype(np.uint8)
    out[out[:, :, 3] == 0] = 0
    return out


# ---------------------------------------------------------------------------
# 6. 去杂点
# ---------------------------------------------------------------------------


def drop_islands(small: np.ndarray, min_area: int) -> tuple[np.ndarray, int, int]:
    """删除面积 < min_area 的 4 连通不透明块。min_area <= 1 视为关闭。"""
    if min_area <= 1:
        return small, 0, 0
    h, w = small.shape[:2]
    solid = small[:, :, 3] == 255
    seen = np.zeros((h, w), dtype=bool)
    comps_removed = 0
    px_removed = 0
    out = small.copy()
    for y in range(h):
        for x in range(w):
            if not solid[y, x] or seen[y, x]:
                continue
            queue: deque[tuple[int, int]] = deque([(y, x)])
            seen[y, x] = True
            comp: list[tuple[int, int]] = []
            while queue:
                cy, cx = queue.popleft()
                comp.append((cy, cx))
                for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                    if 0 <= ny < h and 0 <= nx < w and solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        queue.append((ny, nx))
            if len(comp) < min_area:
                for cy, cx in comp:
                    out[cy, cx] = 0
                comps_removed += 1
                px_removed += len(comp)
    return out, comps_removed, px_removed


# ---------------------------------------------------------------------------
# 6b. 闭合外轮廓（style-bible §4.1：1 px #181425 闭合外轮廓）
# ---------------------------------------------------------------------------


def silhouette_ring(solid: np.ndarray) -> np.ndarray:
    """不透明像素里，4 邻域含透明（或已出画布边）的那一圈。"""
    if not solid.any():
        return np.zeros_like(solid)
    pad = np.zeros((solid.shape[0] + 2, solid.shape[1] + 2), dtype=bool)
    pad[1:-1, 1:-1] = solid
    inner = (
        pad[1:-1, 1:-1] & pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    )
    return solid & ~inner


def close_outline(
    small: np.ndarray, color: Sequence[int] | None
) -> tuple[np.ndarray, int]:
    """把轮廓那一圈涂成描边色；只改 RGB，不动 alpha。返回 (新图, 改动像素数)。"""
    if color is None:
        return small, 0
    ring = silhouette_ring(small[:, :, 3] > 0)
    if not ring.any():
        return small, 0
    out = small.copy()
    target = np.array([int(c) for c in color], dtype=np.uint8)
    before = out[:, :, :3][ring]
    changed = int((before != target).any(axis=1).sum())
    out[:, :, :3][ring] = target
    return out, changed


# ---------------------------------------------------------------------------
# 7. 放入画布
# ---------------------------------------------------------------------------


def anchor_offset(
    sprite: tuple[int, int], canvas: tuple[int, int], anchor: str
) -> tuple[int, int]:
    sw, sh = sprite
    cw, ch = canvas
    if anchor == "center_bottom":
        return ((cw - sw) // 2, ch - sh)
    if anchor == "center":
        return ((cw - sw) // 2, (ch - sh) // 2)
    return (0, 0)  # topleft


def place(
    small: np.ndarray, canvas: tuple[int, int], anchor: str
) -> tuple[np.ndarray, tuple[int, int]]:
    sh, sw = small.shape[:2]
    cw, ch = canvas
    if sw > cw or sh > ch:
        raise PixelizeError(
            f"精灵 {sw}x{sh} 超出画布 {cw}x{ch}：按规则不缩放，请改 --canvas 或 --target"
        )
    x, y = anchor_offset((sw, sh), (cw, ch), anchor)
    out = np.zeros((ch, cw, 4), dtype=np.uint8)
    out[y : y + sh, x : x + sw] = small
    return out, (x, y)


def trim_transparent_edges(small: np.ndarray) -> tuple[np.ndarray, tuple[int, int]]:
    """裁掉四周全透明的行列；返回 (新图, (dx, dy))。"""
    solid = small[:, :, 3] > 0
    if not solid.any():
        raise PixelizeError("图里没有不透明像素")
    ys = np.where(solid.any(axis=1))[0]
    xs = np.where(solid.any(axis=0))[0]
    y0, y1 = int(ys[0]), int(ys[-1]) + 1
    x0, x1 = int(xs[0]), int(xs[-1]) + 1
    if (y0, y1, x0, x1) == (0, small.shape[0], 0, small.shape[1]):
        return small, (0, 0)
    return small[y0:y1, x0:x1].copy(), (x0, y0)


def feet_row(img: np.ndarray) -> int:
    """最下面一行有不透明像素的行号；全透明返回 -1。"""
    solid = img[:, :, 3] > 0
    if not solid.any():
        return -1
    return int(np.where(solid.any(axis=1))[0][-1])


def body_size(img: np.ndarray) -> tuple[int, int]:
    """身体可见框（不透明像素的包围盒）宽高；全透明返回 (0, 0)。"""
    solid = img[:, :, 3] > 0
    if not solid.any():
        return (0, 0)
    ys = np.where(solid.any(axis=1))[0]
    xs = np.where(solid.any(axis=0))[0]
    return (int(xs[-1] - xs[0] + 1), int(ys[-1] - ys[0] + 1))


def snap_feet(img: np.ndarray) -> tuple[np.ndarray, int]:
    """把最低不透明行平移到画布最后一行（style-bible §1.20 / §1.21）。

    只做整像素平移，不缩放；精灵高于画布时无法对齐，抛 PixelizeError。
    返回 (新图, 对齐后的脚底行号)。
    """
    row = feet_row(img)
    if row < 0:
        raise PixelizeError("图里没有不透明像素，无法对齐脚底")
    ch = img.shape[0]
    dy = (ch - 1) - row
    if dy == 0:
        return img, row
    solid = img[:, :, 3] > 0
    ys = np.where(solid.any(axis=1))[0]
    if (int(ys[-1] - ys[0] + 1)) > ch:
        raise PixelizeError(f"身体高 {int(ys[-1] - ys[0] + 1)} 超过画布 {ch}，不能对齐脚底")
    out = np.zeros_like(img)
    out[dy:, :] = img[: ch - dy, :]
    return out, ch - 1


def build_sheet(frames: list[np.ndarray]) -> np.ndarray:
    """按顺序横向拼接，帧距 0、帧宽等宽（style-bible §1.10 / §6.5）。"""
    if not frames:
        raise PixelizeError("--sheet 没有可拼接的帧")
    h0, w0 = frames[0].shape[:2]
    for i, f in enumerate(frames):
        if f.shape[:2] != (h0, w0):
            raise PixelizeError(
                f"帧尺寸不一致：第 1 帧 {w0}x{h0}，第 {i + 1} 帧 {f.shape[1]}x{f.shape[0]}"
            )
    strip = np.zeros((h0, w0 * len(frames), 4), dtype=np.uint8)
    for i, f in enumerate(frames):
        strip[:, i * w0 : (i + 1) * w0] = f
    return strip


def write_sheet(frames: list[np.ndarray], path: Path) -> dict:
    """拼条带并落盘（原尺寸 + _x8 + _report.json），脚底行必须一致。"""
    strip = build_sheet(frames)
    h0, w0 = frames[0].shape[:2]
    rows = [feet_row(f) for f in frames]
    if len(set(rows)) != 1:
        raise PixelizeError(f"各帧脚底行不一致 {rows}（style-bible §1.21）")
    save_png(strip, path, 1)
    save_png(strip, path.with_name(path.stem + "_x8.png"), PREVIEW_SCALE)
    rep = {
        "n": len(frames),
        "frame_w": w0,
        "frame_h": h0,
        "strip_w": int(strip.shape[1]),
        "strip_h": int(strip.shape[0]),
        "feet_rows": rows,
        "output": str(path),
    }
    path.with_name(path.stem + "_report.json").write_text(
        json.dumps(rep, ensure_ascii=False, indent=2) + NL, encoding="utf-8"
    )
    return rep


# ---------------------------------------------------------------------------
# 8. 输出与自检
# ---------------------------------------------------------------------------


def verify(
    img: np.ndarray, palette: np.ndarray, outline: Sequence[int] | None = None
) -> dict:
    """硬验收：调色板外色数 = 0，半透明像素 = 0；顺带数轮廓缺口。"""
    a = img[:, :, 3]
    opaque = a == 255
    pal_set = {tuple(int(v) for v in c) for c in palette.tolist()}
    rgb = img[:, :, :3][opaque]
    bad = sum(1 for px in rgb.tolist() if tuple(int(v) for v in px) not in pal_set)
    semi = int(((a > 0) & (a < 255)).sum())
    gaps = 0
    if outline is not None:
        ring = silhouette_ring(a > 0)
        if ring.any():
            target = np.array([int(c) for c in outline], dtype=np.uint8)
            gaps = int((img[:, :, :3][ring] != target).any(axis=1).sum())
    return {
        "palette_bad": bad,
        "semi_alpha": semi,
        "outline_gaps": gaps,
        "size": (int(img.shape[1]), int(img.shape[0])),
        "colors_out": int(len(np.unique(rgb.reshape(-1, 3), axis=0))) if rgb.size else 0,
    }


def save_png(img: np.ndarray, path: Path, scale: int = 1) -> None:
    """只允许整数倍 NEAREST 放大，绝不插值。"""
    path.parent.mkdir(parents=True, exist_ok=True)
    im = Image.fromarray(img, "RGBA")
    if scale != 1:
        im = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    im.save(path, format="PNG", optimize=True)


def write_compare(src: np.ndarray, out_img: np.ndarray, path: Path) -> None:
    big = Image.fromarray(out_img, "RGBA")
    big = big.resize(
        (big.width * PREVIEW_SCALE, big.height * PREVIEW_SCALE), Image.NEAREST
    )
    small = Image.fromarray(src, "RGBA")
    ratio = big.height / max(small.height, 1)
    small = small.resize((max(1, int(round(small.width * ratio))), big.height), Image.NEAREST)
    gap = 4
    sheet = Image.new(
        "RGBA", (small.width + gap + big.width, big.height), (24, 20, 37, 255)
    )
    sheet.alpha_composite(small, (0, 0))
    sheet.alpha_composite(big, (small.width + gap, 0))
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path, format="PNG")


def write_report(rep: Report, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(asdict(rep), ensure_ascii=False, indent=2) + NL, encoding="utf-8"
    )


def output_base(path: Path, name: str | None, size: tuple[int, int]) -> str:
    """基名：去掉旧的 _WxH 后缀，再拼上本次尺寸（style-bible §7.2）。"""
    stem = name if name else path.stem
    head, sep, tail = stem.rpartition("_")
    if sep:
        parts = tail.lower().split("x")
        if len(parts) == 2 and all(p.isdigit() for p in parts):
            stem = head
    return f"{stem}_{size[0]}x{size[1]}"


# ---------------------------------------------------------------------------
# 单张 / 批量
# ---------------------------------------------------------------------------


def process_one(
    path: Path, cfg: Config, palette: np.ndarray, collect: list | None = None
) -> Report:
    t0 = time.perf_counter()
    rep = Report(source=str(path))

    img = load_rgba(path)
    rep.src_size = (int(img.shape[1]), int(img.shape[0]))
    img, rep.bg_mode = remove_background(img, cfg)
    rep.colors_in = int(len(np.unique(img[:, :, :3].reshape(-1, 3), axis=0)))

    grid, warnings = detect_grid(img, cfg)
    rep.warnings.extend(warnings)
    rep.cell = grid.cell
    rep.origin = (grid.ox, grid.oy)
    rep.grid = grid.size
    rep.confidence = round(grid.confidence, 3)

    small = shrink(img, grid, cfg.sample)
    small = quantize(small, palette)
    small = binarize(small, cfg.alpha_threshold)

    if cfg.target is not None and (small.shape[1], small.shape[0]) != cfg.target:
        try:
            cand, off = trim_transparent_edges(small)
        except PixelizeError:
            raise
        if (cand.shape[1], cand.shape[0]) == cfg.target:
            small = cand
            rep.trimmed = off
            rep.warnings.append(f"裁掉全透明边 dx={off[0]} dy={off[1]}")
        else:
            raise PixelizeError(
                f"检测到 {small.shape[1]}x{small.shape[0]} 块，与 --target "
                f"{cfg.target[0]}x{cfg.target[1]} 不符（不缩放）；"
                "可用 --pixel-size 指定块大小，或改 --target"
            )

    small, comps, px = drop_islands(small, cfg.min_island)
    rep.islands_removed = comps
    rep.islands_removed_px = px

    small, rep.outline_px = close_outline(small, cfg.outline)

    canvas = cfg.canvas if cfg.canvas is not None else (int(small.shape[1]), int(small.shape[0]))
    placed, offset = place(small, canvas, cfg.anchor)
    rep.canvas = canvas
    rep.anchor = cfg.anchor
    rep.offset = offset
    rep.target = cfg.target

    if cfg.snap_feet:
        row_before = feet_row(placed)
        placed, rep.feet_row = snap_feet(placed)
        if row_before != rep.feet_row:
            rep.warnings.append(f"脚底对齐 row {row_before} -> {rep.feet_row}")
    else:
        rep.feet_row = feet_row(placed)

    if cfg.require_body is not None:
        rep.body = body_size(placed)
        need_w, need_h = cfg.require_body
        if rep.body[0] > need_w or rep.body[1] > need_h:
            raise PixelizeError(
                f"身体可见框 {rep.body[0]}x{rep.body[1]} 超出 --require-body "
                f"{need_w}x{need_h}（style-bible §1.16，不缩放）"
            )

    stats = verify(placed, palette, cfg.outline)
    rep.palette_bad = int(stats["palette_bad"])
    rep.semi_alpha = int(stats["semi_alpha"])
    rep.outline_gaps = int(stats["outline_gaps"])
    rep.colors_out = int(stats["colors_out"])
    if stats["size"] != canvas:
        raise PixelizeError(f"输出尺寸 {stats['size']} 与画布 {canvas} 不符")
    if rep.palette_bad or rep.semi_alpha:
        raise PixelizeError(
            f"自检失败 palette_bad={rep.palette_bad} semi_alpha={rep.semi_alpha}"
        )

    base = output_base(path, cfg.name, canvas)
    out_png = cfg.out_dir / f"{base}.png"
    out_x8 = cfg.out_dir / f"{base}_x8.png"
    out_json = cfg.out_dir / f"{base}_report.json"
    save_png(placed, out_png, 1)
    save_png(placed, out_x8, PREVIEW_SCALE)
    write_report(rep, out_json)
    rep.output = str(out_png)
    rep.output_x8 = str(out_x8)
    if cfg.preview:
        out_cmp = cfg.out_dir / f"{base}_compare.png"
        write_compare(load_rgba(path), placed, out_cmp)
        rep.output_compare = str(out_cmp)
    # 报告里补上产物路径后再写一次
    write_report(rep, out_json)

    rep.elapsed_ms = int((time.perf_counter() - t0) * 1000)
    write_report(rep, out_json)
    if collect is not None:
        collect.append(placed)
    return rep


def popup_warning(title: str, message: str) -> None:
    """弹窗提示（Windows MessageBox / tkinter 兜底 / 最后退回 stderr）。"""
    if os.environ.get("PIXELIZE_NO_GUI"):
        print(f"[pixelize] {title}: {message}", file=sys.stderr)
        return
    if sys.platform == "win32":
        try:
            import ctypes

            ctypes.windll.user32.MessageBoxW(None, message, title, 0x00000030)
            return
        except Exception:
            pass
    try:
        import tkinter
        from tkinter import messagebox

        root = tkinter.Tk()
        root.withdraw()
        messagebox.showwarning(title, message)
        root.destroy()
        return
    except Exception:
        pass
    print(f"[pixelize] {title}: {message}", file=sys.stderr)


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(
        prog="pixelize.py",
        description="批量把「伪像素」图转成真像素精灵（Endesga 32 · alpha 0/255）",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=NL.join(
            [
                "例子：",
                "  python tools/pixelize.py in.png --target 16x24 --canvas 32x32",
                "  python tools/pixelize.py art_source/sprites -r --canvas 32x32 --preview",
            ]
        ),
    )
    p.add_argument("inputs", nargs="+", help="输入图片或目录（可多个）")
    p.add_argument(
        "--pixel-size",
        default="auto",
        help="源图一个伪像素块的边长（auto 或 2..64，默认 auto）",
    )
    p.add_argument("--target", default="auto", help="缩小后的真像素尺寸，例 16x24")
    p.add_argument(
        "--sample",
        default="mode",
        choices=["center", "mode", "mean"],
        help="每块取样方式（默认 mode：块内最多色）",
    )
    p.add_argument(
        "--dither",
        default="none",
        help="抖动；本项目只允许 none（style-bible §2.10）",
    )
    p.add_argument(
        "--bg",
        default="auto",
        help="去背景：auto / rembg / none / '#RRGGBB'（默认 auto）",
    )
    p.add_argument(
        "--alpha-threshold",
        type=int,
        default=128,
        help="alpha 二值化阈值 0..255（默认 128）",
    )
    p.add_argument(
        "--min-island",
        type=int,
        default=1,
        help="删除面积 < N 的孤立块；1 = 关闭（默认 1）",
    )
    p.add_argument(
        "--outline",
        default="#181425",
        help="外轮廓色 #RRGGBB；none 关闭（style-bible §4.1，默认 #181425）",
    )
    p.add_argument("--canvas", default="auto", help="最终帧画布，例 32x32")
    p.add_argument(
        "--anchor",
        default="center_bottom",
        choices=["center_bottom", "center", "topleft"],
        help="画布内对位（默认 center_bottom：脚底贴帧底）",
    )
    p.add_argument(
        "--snap-feet",
        action="store_true",
        help="把每帧最低不透明行平移到画布最后一行（style-bible §1.20 / §1.21）",
    )
    p.add_argument(
        "--require-body",
        default="auto",
        help="身体可见框上限，例 16x24；超出即失败（style-bible §1.16）",
    )
    p.add_argument(
        "--sheet",
        default=None,
        help="把本次处理的所有帧横向拼成条带，例 out/player_idle_sheet_4f_32x32.png",
    )
    p.add_argument("--preview", action="store_true", help="额外输出 _compare.png")
    p.add_argument(
        "-o",
        "--out-dir",
        default=str(DEFAULT_OUT_DIR),
        help="输出目录（默认 项目根/out）",
    )
    p.add_argument(
        "--palette", default=str(default_palette_path()), help="色板文件路径"
    )
    p.add_argument("--name", default=None, help="单张输出基名（批量时禁用）")
    p.add_argument("-r", "--recursive", action="store_true", help="目录递归")
    return p


def build_config(args: argparse.Namespace) -> Config:
    pixel_size: int | None
    if str(args.pixel_size).lower() == "auto":
        pixel_size = None
    else:
        try:
            pixel_size = int(args.pixel_size)
        except ValueError as exc:
            raise PixelizeError(f"--pixel-size 必须是 auto 或整数：{args.pixel_size!r}") from exc
        if pixel_size < 1 or pixel_size > 4096:
            raise PixelizeError(f"--pixel-size 越界：{pixel_size}（1..4096）")

    target = None if str(args.target).lower() == "auto" else parse_size(args.target)
    canvas = None if str(args.canvas).lower() == "auto" else parse_size(args.canvas)
    require_body = (
        None
        if str(args.require_body).lower() == "auto"
        else parse_size(args.require_body)
    )
    sheet = None if not args.sheet else Path(args.sheet)

    outline: tuple[int, int, int] | None
    if str(args.outline).lower() in ("none", "off", ""):
        outline = None
    else:
        outline = parse_hex_color(args.outline)

    if not 0 <= args.alpha_threshold <= 255:
        raise PixelizeError(f"--alpha-threshold 必须在 0..255：{args.alpha_threshold}")
    if args.min_island < 0:
        raise PixelizeError(f"--min-island 不能为负：{args.min_island}")

    return Config(
        pixel_size=pixel_size,
        target=target,
        sample=args.sample,
        bg=args.bg,
        alpha_threshold=args.alpha_threshold,
        min_island=args.min_island,
        outline=outline,
        canvas=canvas,
        anchor=args.anchor,
        preview=bool(args.preview),
        out_dir=Path(args.out_dir),
        name=args.name,
        recursive=bool(args.recursive),
        palette_path=Path(args.palette),
        snap_feet=bool(args.snap_feet),
        require_body=require_body,
        sheet=sheet,
    )


def main(argv: Sequence[str] | None = None) -> int:
    parser = build_parser()
    args = parser.parse_args(list(argv) if argv is not None else None)

    if args.dither != "none":
        msg = NL.join(
            [
                "--dither 只接受 none。",
                "",
                "依据 docs/style-bible.md §2.10：角色禁止抖动；",
                "本项目量化后必须是纯色块，抖动会引入色板外的中间色。",
                "",
                f"收到的值：{args.dither}",
            ]
        )
        popup_warning("pixelize - 拒绝抖动", msg)
        print(
            f"[pixelize] 参数错误 dither={args.dither} 只允许 none（style-bible §2.10）",
            file=sys.stderr,
        )
        return EXIT_ARGS

    try:
        cfg = build_config(args)
        palette = load_palette(cfg.palette_path)
        inputs = collect_inputs([Path(p) for p in args.inputs], cfg.recursive)
    except PixelizeError as exc:
        print(f"[pixelize] 参数错误 {exc}", file=sys.stderr)
        return EXIT_ARGS

    if not inputs:
        print(
            "[pixelize] 没有找到可处理的图片（.png/.jpg/.jpeg/.webp/.bmp）。"
            "请先把图放进 art_source/ 或指定具体文件。",
            file=sys.stderr,
        )
        return EXIT_ARGS
    if cfg.name and len(inputs) > 1:
        print("[pixelize] 参数错误 --name 只能用于单张图", file=sys.stderr)
        return EXIT_ARGS

    ok = 0
    failed = 0
    frames: list = []
    for path in inputs:
        try:
            rep = process_one(path, cfg, palette, collect=frames)
        except PixelizeError as exc:
            failed += 1
            print(f"[pixelize] fail file={path.name} reason={exc}", file=sys.stderr)
            continue
        except Exception as exc:  # 兜底：单张崩不拖垮整批
            failed += 1
            print(
                f"[pixelize] fail file={path.name} reason=unexpected {type(exc).__name__}: {exc}",
                file=sys.stderr,
            )
            continue
        ok += 1
        print(
            f"[pixelize] ok file={path.name} src={rep.src_size[0]}x{rep.src_size[1]} "
            f"bg={rep.bg_mode} cell={rep.cell} grid={rep.grid[0]}x{rep.grid[1]} "
            f"out={rep.canvas[0]}x{rep.canvas[1]} palette_bad={rep.palette_bad} "
            f"semi_alpha={rep.semi_alpha} ms={rep.elapsed_ms}"
        )
        for w in rep.warnings:
            print(f"[pixelize] warn file={path.name} {w}")

    if cfg.sheet is not None and frames:
        try:
            sheet_rep = write_sheet(frames, cfg.sheet)
        except PixelizeError as exc:
            failed += 1
            print(f"[pixelize] fail sheet={cfg.sheet.name} reason={exc}", file=sys.stderr)
        else:
            print(
                f"[pixelize] sheet out={sheet_rep['strip_w']}x{sheet_rep['strip_h']} "
                f"n={sheet_rep['n']} frame={sheet_rep['frame_w']}x{sheet_rep['frame_h']} "
                f"feet_rows={sheet_rep['feet_rows']} path={cfg.sheet}"
            )

    print(f"[pixelize] done ok={ok} fail={failed}")
    return EXIT_OK if failed == 0 else EXIT_IMAGE_FAIL


if __name__ == "__main__":
    raise SystemExit(main())
