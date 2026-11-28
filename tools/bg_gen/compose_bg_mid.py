"""RK-020 中层合成：程序化底板 + PixelLab 生成的断柱/断旗/雕像/柱基。

本脚本只做确定性合成：最近邻缩放（保持色板与 alpha 二值）+ 整数坐标摆放
+ 越过 320 的件在 x-320 处再画一次（wrap-around），保证水平首尾相接无缝。

底板由 build_bg_mid.build() 现算，不再读已入库成品；旗杆与 finalize_l1 的定稿步骤
同源（同一 banner_bbox / flag_pole 调用），所以重跑结果只取决于源件与代码，
与上一次写出的 PNG 无关。

用法：
    python tools/bg_gen/compose_bg_mid.py                  # 写默认输出
    python tools/bg_gen/compose_bg_mid.py --check          # 只比对，不写
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

import build_bg_mid
import finalize_l1 as F
import bg_tools as T

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / "art_source" / "backgrounds" / "l1_temple"
OUT = ROOT / "assets" / "backgrounds" / "l1_temple" / "bg_l1_mid_320x180.png"
REFERENCE = OUT

W, H = 320, 180
GROUND = 148

# (文件, x, 目标高, 底对齐 y 基准) —— 底对齐=GROUND 表示站在地面线上
# (文件, x, 目标高, 雾化强度) —— 底对齐 GROUND；断旗单独顶对齐
PIECES = [
    ("20261114_pixellab_l1_temple_mid_v2.png", 24, 96, 0.00),      # 高断柱（左）
    ("20261114_pixellab_l1_temple_mid_base_v1.png", 118, 38, 0.06), # 柱基石（中）
    ("20261114_pixellab_l1_temple_mid_statue_v1.png", 178, 58, 0.05),  # 半埋骑士雕像
    ("20261114_pixellab_l1_temple_mid_v.png", 252, 74, 0.00),       # 短断柱（右，跨界）
    # 断旗：中层已无墙体，改为系在高断柱（x24..96，顶 y52）右侧的残檐断口上
    ("20261114_pixellab_l1_temple_mid_banner_v1.png", 84, 66, 0.03),
]


def resolve(pattern: str) -> Path:
    """把 v.png 这种占位名解析成实际文件（mid_v1 / mid_v2 ...）。"""
    if (ART / pattern).is_file():
        return ART / pattern
    stem = pattern[:-4]
    cands = sorted(ART.glob(stem + "[0-9]*.png"))
    if not cands:
        raise FileNotFoundError(pattern)
    return cands[0]


PALETTE = [
    (0x26, 0x2B, 0x44), (0x3A, 0x44, 0x66), (0x5A, 0x69, 0x88), (0x12, 0x4E, 0x89),
    (0x73, 0x3E, 0x39), (0x26, 0x5C, 0x42), (0x19, 0x3C, 0x3E), (0x8B, 0x9B, 0xB4),
]
FOG_RGB = (0x8B, 0x9B, 0xB4)


# 中层件的明度提亮一档：AI 件原色偏暗（#262b44/#3a4466）与远层剪影撞色，
# 提亮一档后中层读作「更近的石材」，与远层剪影拉开层次（§3.6 越近越亮）。
LIFT = {
    (0x26, 0x2B, 0x44): (0x3A, 0x44, 0x66),
    (0x3A, 0x44, 0x66): (0x5A, 0x69, 0x88),
}


def lift_step(arr: np.ndarray) -> np.ndarray:
    """把件内的一档深色抬到下一档（不动已经更亮的像素）。"""
    solid = arr[:, :, 3] == 255
    rgb = arr[:, :, :3]
    for src, dst in LIFT.items():
        m = np.zeros(solid.shape, dtype=bool)
        for c in range(3):
            m &= rgb[:, :, c] == src[c]
        rgb[m] = dst
    return arr


def fade_and_quantize(arr: np.ndarray, fade: float) -> np.ndarray:
    """把 AI 件按大气透视往雾色混合，再量化回中层 8 色（保持 alpha）。

    fade=0 表示原样；越大越像远处受雾的物件。量化保证不出现色板外颜色。
    """
    out = arr.copy()
    solid = out[:, :, 3] == 255
    if fade > 0:
        rgb = out[:, :, :3].astype(np.float64)
        mixed = rgb * (1.0 - fade) + np.array(FOG_RGB, dtype=np.float64) * fade
        out[:, :, :3] = np.clip(np.round(mixed), 0, 255).astype(np.uint8)
    pal = np.array(PALETTE, dtype=np.int64)
    flat = out[:, :, :3][solid].astype(np.int64)
    d = ((flat[:, None, :] - pal[None, :, :]) ** 2).sum(axis=2)
    out[:, :, :3][solid] = pal[d.argmin(axis=1)].astype(np.uint8)
    return lift_step(out)


def scale_nearest(img: Image.Image, target_h: int) -> Image.Image:
    w, h = img.size
    target_w = max(1, int(round(w * target_h / h)))
    return img.resize((target_w, target_h), Image.NEAREST)


def blit_wrap(dst: np.ndarray, src: np.ndarray, x: int, y: int) -> None:
    """把带透明通道的 src 叠加到 dst；越过右边界时在 x-W 处再画一次。"""
    h, w = src.shape[:2]
    for dx in (x, x - W, x + W):
        x0, x1 = max(dx, 0), min(dx + w, W)
        if x0 >= x1:
            continue
        sx0 = x0 - dx
        y0, y1 = max(y, 0), min(y + h, H)
        if y0 >= y1:
            continue
        sy0 = y0 - y
        sub = src[sy0 : sy0 + (y1 - y0), sx0 : sx0 + (x1 - x0)]
        solid = sub[:, :, 3] == 255
        region = dst[y0:y1, x0:x1]
        # 必须同时写 alpha：底板在雾顶以上是透明的，只写 RGB 会让件在合成结果里消失
        region[:, :, :3][solid] = sub[:, :, :3][solid]
        region[:, :, 3][solid] = 255


def build() -> tuple[np.ndarray, list[str]]:
    # 旧版在这里 Image.open(OUT)：第二次重跑会把上一次的成品（含旧件/旧手改）
    # 当底板，改动件后旧的像素仍留在底下。底板必须是纯程序化结果。
    canvas = build_bg_mid.build()
    used: list[str] = []
    for name, x, target_h, fade in PIECES:
        path = resolve(name)
        piece = scale_nearest(Image.open(path).convert("RGBA"), target_h)
        arr = fade_and_quantize(np.array(piece), fade)
        if name.endswith("banner_v1.png"):
            y = 54  # 断旗顶对齐，挂在高断柱顶部的断口上
        else:
            y = GROUND - arr.shape[0]
        blit_wrap(canvas, arr, x, y)
        used.append(f"{path.name} -> {arr.shape[1]}x{arr.shape[0]} @ ({x},{y})")
    # 旗杆属于中层定稿的一部分（finalize_l1.py 原先在写盘前补），
    # 这里用同一组 banner_bbox / flag_pole 让 compose 单独重跑也能复现入库图。
    bx0, _by0, bx1, by1 = F.banner_bbox(canvas)
    T.flag_pole(canvas, (bx0 + bx1) // 2, by1, GROUND, F.SLATE, F.STEEL, F.NAVY, F.INK, F.MOSSD, F.MOSS, stub_rows=7)
    return canvas, used


def main(argv: list[str] | None = None) -> int:
    global OUT
    ap = argparse.ArgumentParser(description="合成 L1 中层背景")
    ap.add_argument("--out", default=str(OUT))
    ap.add_argument("--check", action="store_true", help="与 --reference 比对像素，不写盘")
    ap.add_argument("--reference", default=str(REFERENCE), help="--check 的参照 PNG")
    ap.add_argument("--preview", action="store_true")
    args = ap.parse_args(argv)
    OUT = Path(args.out)

    canvas, used = build()
    if args.check:
        try:
            ref = np.array(Image.open(args.reference).convert("RGBA"))
        except OSError as exc:
            print(f"[compose-mid] check reference={args.reference} unreadable: {exc} -> FAIL")
            return 1
        ok = ref.shape == canvas.shape and np.array_equal(ref, canvas)
        diff = int(np.any(ref != canvas, axis=2).sum()) if ref.shape == canvas.shape else -1
        print(f"[compose-mid] check reference={args.reference} diff_px={diff} -> {'PASS' if ok else 'FAIL'}")
        return 0 if ok else 1
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(canvas, "RGBA").save(OUT)

    rgb = canvas[:, :, :3].astype(np.float64) / 255.0
    lum = 0.2126 * rgb[:, :, 0] + 0.7152 * rgb[:, :, 1] + 0.0722 * rgb[:, :, 2]
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    alpha = canvas[:, :, 3]
    print(f"[compose-mid] wrote {OUT}")
    for line in used:
        print(f"[compose-mid]   {line}")
    print(f"[compose-mid] L_mean={lum.mean():.4f} S_mean={sat.mean():.3f} "
          f"band(y116..148)={lum[116:148].mean():.3f} opaque={(alpha > 0).mean():.3f}")

    if args.preview:
        big = Image.fromarray(canvas, "RGBA").resize((W * 3, H * 3), Image.NEAREST)
        prev = ROOT / "out" / "rk020" / "preview" / (OUT.stem + "_x3.png")
        prev.parent.mkdir(parents=True, exist_ok=True)
        big.save(prev)
        print(f"[compose-mid] preview {prev}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
