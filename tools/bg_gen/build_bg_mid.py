"""RK-020 中层背景（L1 神殿前庭 / parallax 0.5）——底板程序化，0 gen。

用户裁定 2026-11-14：中层不铺满幅石墙（会整块遮掉远层夜空/山脊/神殿剪影），
只保留「地面雾光带 + 断柱/断旗/半埋骑士雕像」。y<雾顶一律透明，让远层透出来。

构图（自下而上）：
    y 148..180  地面（石暗 + 深石阴影；被近层遮住，只保证角色带以下不留透明）
    y 116..148  雾光带（亮石底板，顶缘有机起伏 + 苔藓边 + 顶边抖动过渡）
    y   0..126  透明（远层天空/山脊/神殿剪影从这里透出）

构造性可平铺：雾顶为 320 周期正弦叠加（k 取整数），所有抖动网格偏移 1 px
使 x=319 与 x=0 落在同一抖动单元内。
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = ROOT / "assets" / "backgrounds" / "l1_temple" / "bg_l1_mid_320x180.png"

W, H = 320, 180
SEED = 20261115

DARK = (0x26, 0x2B, 0x44)
MID = (0x3A, 0x44, 0x66)
LIGHT = (0x5A, 0x69, 0x88)
PALE = (0x8B, 0x9B, 0xB4)
BLUE = (0x12, 0x4E, 0x89)
MOSS = (0x26, 0x5C, 0x42)
RUST = (0x73, 0x3E, 0x39)

FOG_BOTTOM = 148


def hash01(bx: int, by: int, salt: int) -> float:
    h = (bx * 374761393 + by * 668265263 + salt * 2246822519) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65536.0


def dither_cells(img: np.ndarray, y0: int, y1: int, dst, density, salt: int) -> None:
    """2x2 抖动，网格在 x 方向偏移 1 px：接缝落在抖动单元内部，平铺无接缝列差。"""
    for y in range(y0, y1, 2):
        for k in range(W // 2):
            if hash01(k, y // 2, salt) < density:
                x0 = (2 * k - 1) % W
                x1 = (x0 + 1) % W
                img[y : y + 2, x0] = dst
                img[y : y + 2, x1] = dst


def fog_top(x: int) -> int:
    """雾光带顶缘：320 周期正弦叠加，112..122 之间起伏（首尾相接）。

    顶缘必须不高于 116：灰度测试取样带 y116..148 若露出远层夜空（L~0.20），
    会把带内平均明度拉低到 0.463 以下而不达标（§5.2）。
    """
    v = 113.0
    v += 1.8 * np.sin(2.0 * np.pi * 2 * x / W + 0.7)
    v += 1.0 * np.sin(2.0 * np.pi * 5 * x / W + 2.1)
    return int(round(v))


def draw_fog(img: np.ndarray) -> None:
    """雾光带：顶部 3 行石中抖动过渡，中段石亮，底部 2 行石亮接地。"""
    for x in range(W):
        top = fog_top(x)
        img[top:FOG_BOTTOM, x] = PALE
        for y in range(top, top + 3):
            if hash01(x, y, 131) < 0.72 - (y - top) * 0.22:
                img[y, x] = MID
    for x in range(W):
        for y in range(fog_top(x) + 3, FOG_BOTTOM - 2):
            if hash01(x, y, 139) < 0.05:
                img[y, x] = LIGHT
    img[FOG_BOTTOM - 2 : FOG_BOTTOM] = LIGHT


def draw_ground(img: np.ndarray) -> None:
    """地面：石暗底 + 深石阴影，148 一行受光边（近层会盖住大部分）。"""
    img[FOG_BOTTOM:H] = MID
    dither_cells(img, FOG_BOTTOM, H, DARK, 0.40, 157)
    img[FOG_BOTTOM, :] = PALE


def draw_detail(img: np.ndarray) -> None:
    """雾顶苔藓边 + 雾体湿影：只用本层 8 色，抬中层饱和度（§3.6 远低近高）。"""
    for x in range(W):
        top = fog_top(x)
        for dy in range(0, 3):
            r = hash01(x, top + dy, 171)
            if r < 0.34 - dy * 0.10:
                img[top + dy, x] = MOSS
    # 雾带上的苔藓床（原为蓝色湿痕，读不出「水」且往下压明度，2026-11-14 改为苔藓）
    for i in range(22):
        cx = int(hash01(i, 0, 181) * W)
        cy = 132 + int(hash01(i, 1, 191) * 13)
        rx = 4 + int(hash01(i, 2, 193) * 8)
        ry = 2 + int(hash01(i, 3, 197) * 2)
        for dy in range(-ry, ry + 1):
            for dx in range(-rx, rx + 1):
                if (dx * dx) / max(rx * rx, 1) + (dy * dy) / max(ry * ry, 1) > 1.0:
                    continue
                if hash01(cx + dx, cy + dy, 199) > 0.66:
                    continue
                yy = cy + dy
                if 0 <= yy < FOG_BOTTOM - 2:
                    img[yy, (cx + dx) % W] = MOSS
    # 竖向锈痕原为 1 px 虚线，在亮雾带上读作「漂浮的红点」而非水渍，已移除；
    # 若将来要水渍，应做 2 px 宽连续条 + 顶部渐隐，而不是稀疏点列。
    for _i in range(0):
        pass


def build() -> np.ndarray:
    img = np.zeros((H, W, 3), dtype=np.uint8)
    alpha = np.zeros((H, W), dtype=np.uint8)
    draw_fog(img)
    draw_ground(img)
    draw_detail(img)
    alpha[img.sum(axis=2) > 0] = 255
    return np.dstack([img, alpha])


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="生成 L1 中层背景底板")
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    ap.add_argument("--preview", action="store_true")
    args = ap.parse_args(argv)

    rgba = build()
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgba, "RGBA").save(out)

    op = rgba[:, :, 3] == 255
    rgb = rgba[op][:, :3].astype(np.float64) / 255.0
    lum = 0.2126 * rgb[:, 0] + 0.7152 * rgb[:, 1] + 0.0722 * rgb[:, 2]
    mx = rgb.max(axis=1)
    mn = rgb.min(axis=1)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0.0)
    uniq = np.unique(rgba[op][:, :3], axis=0).tolist()
    print(f"[bg-mid] wrote {out}")
    print(f"[bg-mid] colors={len(uniq)} L_mean={lum.mean():.4f} S_mean={sat.mean():.3f} cover={op.mean():.3f}")
    band = rgba[:, :, :3][116:148][op[116:148]].astype(np.float64) / 255.0
    bl = 0.2126 * band[:, 0] + 0.7152 * band[:, 1] + 0.0722 * band[:, 2]
    print(f"[bg-mid] band y116..148 L={bl.mean():.3f}")

    if args.preview:
        big = Image.fromarray(rgba, "RGBA").resize((W * 3, H * 3), Image.NEAREST)
        prev = ROOT / "out" / "rk020" / "preview" / (out.stem + "_x3.png")
        prev.parent.mkdir(parents=True, exist_ok=True)
        big.save(prev)
        print(f"[bg-mid] preview {prev}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
