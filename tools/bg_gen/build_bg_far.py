"""RK-020 远层背景（L1 神殿前庭 / parallax 0.2）——程序化生成，0 gen。

构图（自下而上，越靠地平线越亮，山脊压暗）：
    y 138..180  远景地面（深石）
    y 116..138  山谷雾带（石中底 + 亮石抖动，越靠山脚越亮）
    y  96..116  天际辉光（石中 → 亮石，地平线最亮）
    y  60..104  两级远山脊线（深石填充 + 1 px 亮石脊线）
    y   0.. 96  夜空（顶部深石 → 石中），稀疏星点
    y  68..152  神殿剪影（深石填充 + 1 px 亮石轮廓，逆光才读得出）

构造性可平铺：山脊为 320 周期多正弦叠加（k 取整数），星点按 320 周期哈希散布，
神殿整体落在 x 40..281 内不跨界 —— 首尾相接处只有连续地形与均匀噪声。
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = ROOT / "assets" / "backgrounds" / "l1_temple" / "bg_l1_far_320x180.png"

W, H = 320, 180

DARK = (0x26, 0x2B, 0x44)
MID = (0x3A, 0x44, 0x66)
LIGHT = (0x5A, 0x69, 0x88)
STAR = (0x8B, 0x9B, 0xB4)

# 可调参数（tune_far.py 会扫这几个值）
SKY_DARK_END = 66       # 顶部纯深石到这一行
SKY_FADE_END = 82       # 深石 → 石中 的抖动结束行
MIST_TOP = 116          # 山谷雾带顶（山脊 104/112 从雾里露头）
MIST_BOTTOM = 136       # 雾带底，再往下是远景地面
MIST_DENS_TOP = 0.10    # 雾带顶部亮石抖动密度
MIST_DENS_BOTTOM = 0.46  # 雾带底部亮石抖动密度
STAR_DENS = 0.34        # 雾带下半段更亮的雾絮密度（提高远层对比度）


def hash01(bx: int, by: int, salt: int) -> float:
    h = (bx * 374761393 + by * 668265263 + salt * 2246822519) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65536.0


def dither(img: np.ndarray, y0: int, y1: int, dst, density, salt: int) -> None:
    """在 y0..y1 内把 2x2 块替换为 dst；density 可为每行取值函数。"""
    for y in range(y0, y1):
        d = density(y) if callable(density) else density
        if d <= 0.0:
            continue
        for x in range(0, W, 2):
            if hash01(x // 2, y // 2, salt) < d:
                img[y : y + 2, x : x + 2] = dst


def dither_block(img: np.ndarray, y0: int, y1: int, dst, density, salt: int, bs: int = 4) -> None:
    """按 bs×bs 块抖动（bs=4 用于把亮雾絮做成块状，而不是 2 px 噪点）。"""
    for y in range(y0, y1, bs):
        for x in range(0, W, bs):
            if hash01(x // bs, y // bs, salt) < density:
                img[y : y + bs, x : x + bs] = dst


def ridge_y(x: np.ndarray, base: float, amps: tuple[float, ...], salt: int) -> np.ndarray:
    """320 周期的多正弦山脊线；k 只取整数，保证首尾相接。"""
    ys = np.full(x.shape, base, dtype=np.float64)
    for i, amp in enumerate(amps):
        k = (1, 2, 3, 5)[i]
        phase = hash01(i, salt, 7) * 2.0 * np.pi
        ys += amp * np.sin(2.0 * np.pi * k * x / W + phase)
    return ys


def draw_sky(img: np.ndarray) -> None:
    img[0:H] = MID
    img[0:SKY_DARK_END] = DARK
    span = max(SKY_FADE_END - SKY_DARK_END, 1)
    dither(img, SKY_DARK_END, SKY_FADE_END, DARK,
           lambda y: 0.92 - (y - SKY_DARK_END) / span * 0.88, salt=11)


def draw_stars(img: np.ndarray) -> None:
    for by in range(0, 30):
        for bx in range(0, 160):
            r = hash01(bx, by, 31)
            if r < 0.045:
                x, y = bx * 2, by * 2
                img[y, x] = LIGHT
                if r < 0.010:
                    img[y, x] = STAR
                if r < 0.004:
                    img[y : y + 2, x : x + 2] = STAR


def draw_ridges(img: np.ndarray) -> None:
    x = np.arange(W)
    back = ridge_y(x, 104.0, (4.0, 2.5, 1.5, 0.8), 3)
    front = ridge_y(x, 112.0, (2.5, 1.5, 1.0, 0.6), 4)
    for ridge in (back, front):
        for xi in range(W):
            top = int(round(ridge[xi]))
            img[top:140, xi] = DARK
            img[top, xi] = LIGHT


def draw_mist(img: np.ndarray) -> None:
    """山谷雾带：地平线下方一层亮雾，越靠山脚越亮，顶部再撒少量更亮的雾絮。"""
    img[MIST_TOP:MIST_BOTTOM] = MID
    img[MIST_BOTTOM:H] = DARK
    span = max(MIST_BOTTOM - MIST_TOP, 1)
    dither(img, MIST_TOP + 2, MIST_BOTTOM, LIGHT,
           lambda y: MIST_DENS_TOP + (y - MIST_TOP) / span * (MIST_DENS_BOTTOM - MIST_DENS_TOP),
           salt=53)
    dither_block(img, MIST_TOP + (MIST_BOTTOM - MIST_TOP) // 2, MIST_BOTTOM, STAR,
                 STAR_DENS, salt=61, bs=4)


def draw_temple(img: np.ndarray) -> None:
    """神殿前庭剪影：断柱列 + 两段残檐 + 台基；深石填充、1 px 亮石轮廓。"""
    mask = np.zeros((H, W), dtype=bool)
    mask[136:144, 40:281] = True
    tops = {64: 82, 104: 82, 144: 96, 184: 74, 224: 90, 264: 90}
    for cx, top in tops.items():
        mask[top + 4 : 136, cx - 3 : cx + 4] = True
        mask[top : top + 4, cx - 5 : cx + 6] = True
    mask[78:82, 58:112] = True
    mask[86:90, 216:272] = True

    img[mask] = DARK
    rim = mask & ~np.roll(mask, 1, axis=0)
    img[rim] = LIGHT
    img[136, 40:281] = LIGHT


def build() -> np.ndarray:
    img = np.zeros((H, W, 3), dtype=np.uint8)
    draw_sky(img)
    draw_stars(img)
    draw_ridges(img)   # 山脊压在天空上，读作逆光黑山
    draw_mist(img)     # 谷雾盖住山脚，山脊从雾里露头
    draw_temple(img)
    return img


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="生成 L1 远层背景")
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    ap.add_argument("--preview", action="store_true", help="另存 3 倍最近邻放大图")
    args = ap.parse_args(argv)

    rgb = build()
    rgba = np.dstack([rgb, np.full((H, W), 255, dtype=np.uint8)])
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(out)

    f = rgb.reshape(-1, 3).astype(np.float64) / 255.0
    lum = 0.2126 * f[:, 0] + 0.7152 * f[:, 1] + 0.0722 * f[:, 2]
    uniq = np.unique(rgb.reshape(-1, 3), axis=0).tolist()
    print(f"[bg-far] wrote {out}")
    print(f"[bg-far] colors={len(uniq)} L_mean={lum.mean():.4f} L_std={lum.std():.4f}")
    print("[bg-far] palette=" + " ".join("#{:02x}{:02x}{:02x}".format(*c) for c in uniq))

    if args.preview:
        big = Image.fromarray(rgba, "RGBA").resize((W * 3, H * 3), Image.NEAREST)
        prev = ROOT / "out" / "rk020" / "preview" / (out.stem + "_x3.png")
        prev.parent.mkdir(parents=True, exist_ok=True)
        big.save(prev)
        print(f"[bg-far] preview {prev}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
