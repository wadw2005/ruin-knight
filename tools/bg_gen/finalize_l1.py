"""RK-020 L1 定稿：far/mid 用旧版重建件（中层补旗杆支柱），near 用当前版并裁掉最底 1 行。

- 风险1 方案 A：near 的 y147 一行为 320/320 列实心暗色，裁掉后合成 band 由 0.4688 → 0.4740。
- 风险3：断旗下方补一根长方形旗杆（slate/steel/navy 三列），从布底下一行到 y147。
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
from pixelize import load_rgba
import bg_tools as T

W, H = 320, 180
GROUND = 148
ASSETS = ROOT / "assets" / "backgrounds" / "l1_temple"
OLD = ROOT / "out" / "rk020" / "old_style"
PREV = ROOT / "out" / "rk020" / "preview"

INK = (0x26, 0x2B, 0x44)
NAVY = (0x3A, 0x44, 0x66)
STEEL = (0x5A, 0x69, 0x88)
SLATE = (0x8B, 0x9B, 0xB4)
RUST = (0x73, 0x3E, 0x39)
MOSS = (0x3E, 0x89, 0x48)
MOSSD = (0x26, 0x5C, 0x42)
BANNED = [(0x18, 0x14, 0x25), (0xE4, 0x3B, 0x44), (0xF7, 0x76, 0x22), (0xA2, 0x26, 0x33)]
DANGER = [(0xE4, 0x3B, 0x44), (0xF7, 0x76, 0x22), (0xFE, 0xAE, 0x34), (0xA2, 0x26, 0x33)]
MAX = {"far": 4, "mid": 8, "near": 10}
PLAYER_L = 0.2645
BANNER_X0, BANNER_X1 = 80, 140
BANNER_Y0, BANNER_Y1 = 40, 112  # 布身只在上半（y>112 是雾带与地面，锈色不是旗）


def lum01(rgb: np.ndarray) -> np.ndarray:
    c = rgb.astype(np.float64) / 255.0
    return 0.2126 * c[..., 0] + 0.7152 * c[..., 1] + 0.0722 * c[..., 2]


def banner_bbox(mid: np.ndarray) -> tuple[int, int, int, int]:
    """在 mid 的 BANNER_X0..BANNER_X1 内找布身（锈色系）bbox。"""
    sub = mid[BANNER_Y0:BANNER_Y1, BANNER_X0:BANNER_X1, :]
    r, g, b, a = sub[:, :, 0].astype(int), sub[:, :, 1].astype(int), sub[:, :, 2].astype(int), sub[:, :, 3]
    warm = (a == 255) & (r > g) & (r > b) & (r > 0x50)  # 暖色布身
    cols = warm.sum(axis=0)
    xs = np.where(cols >= 5)[0]  # 布身竖向连续，滤掉零星锈点
    if not len(xs):
        raise SystemExit("[l1] banner not found")
    x0, x1 = BANNER_X0 + int(xs.min()), BANNER_X0 + int(xs.max())
    rows = warm[:, xs.min():xs.max() + 1].any(axis=1)
    ys = np.where(rows)[0]
    return x0, BANNER_Y0 + int(ys.min()), x1, BANNER_Y0 + int(ys.max())


def check_layer(name: str, img: np.ndarray) -> bool:
    op = img[:, :, 3] == 255
    uniq = np.unique(img[op][:, :3].reshape(-1, 3), axis=0)
    banned = 0
    for (r, g, b) in BANNED:
        banned += int((op & (img[:, :, 0] == r) & (img[:, :, 1] == g) & (img[:, :, 2] == b)).sum())
    seam = T.seam_stats(img)
    L = lum01(img[:, :, :3])[op]
    ok = len(uniq) <= MAX[name] and banned == 0 and seam["ok"]
    print(f"[l1] {name:4s} colors={len(uniq)}/{MAX[name]} banned={banned} L_std={L.std():.4f} "
          f"seam wrap={seam['wrap']:.2f} limit={seam['limit']:.2f} -> {'ok' if ok else 'BAD'}")
    return ok


def main() -> int:
    far = load_rgba(OLD / "bg_l1_far_320x180.png")
    mid = load_rgba(OLD / "bg_l1_mid_320x180.png")
    near = load_rgba(ASSETS / "bg_l1_near_320x180.png")

    # 风险3：补旗杆
    bx0, by0, bx1, by1 = banner_bbox(mid)
    print(f"[l1] banner bbox x={bx0}..{bx1} y={by0}..{by1}")
    # stub_rows=7：用户 2026-11-14 手改把旗杆向上接满 7 px（填布身透空洞），m03491 全部采纳
    T.flag_pole(mid, (bx0 + bx1) // 2, by1, GROUND, SLATE, STEEL, NAVY, INK, MOSSD, MOSS,
                stub_rows=7)
    print(f"[l1] pole x={(bx0 + bx1) // 2 - 3}..{(bx0 + bx1) // 2 + 3} y={by1 + 1}..{GROUND - 1}")

    # 风险1 方案 A：裁掉 near 最底 1 行
    near[GROUND - 1:, :, 3] = 0
    print(f"[l1] near bottom row {GROUND - 1} cleared")

    bad = 0
    for name, img in (("far", far), ("mid", mid), ("near", near)):
        bad += 0 if check_layer(name, img) else 1

    comp = np.zeros((H, W, 4), np.uint8)
    comp[:, :, 3] = 255
    for img in (far, mid, near):
        m = img[:, :, 3] == 255
        comp[m] = img[m]
    band = lum01(comp[116:148, :, :3]).mean()
    diff = abs(band - PLAYER_L)
    print(f"[l1] composite band_L={band:.4f} player_L={PLAYER_L} diff={diff:.4f} -> {'ok' if diff >= 0.20 else 'BAD'}")
    bad += 0 if diff >= 0.20 else 1

    rgb = comp[:, :, :3]
    dm = np.zeros((H, W), bool)
    for (r, g, b) in DANGER:
        dm |= (rgb[:, :, 0] == r) & (rgb[:, :, 1] == g) & (rgb[:, :, 2] == b)
    blocks = sum(1 for by in range(0, H, 32) for bx in range(0, W, 32) if dm[by:by + 32, bx:bx + 32].any())
    print(f"[l1] danger pixels={int(dm.sum())} ratio={dm.mean():.4f} blocks32={blocks}")
    bad += 0 if (blocks == 0 and dm.mean() <= 0.05) else 1

    if bad:
        print("[l1] ABORT: checks failed, assets untouched")
        return 1

    from PIL import Image
    PREV.mkdir(parents=True, exist_ok=True)
    for name, img in (("far", far), ("mid", mid), ("near", near)):
        Image.fromarray(img, "RGBA").save(ASSETS / f"bg_l1_{name}_320x180.png")
        Image.fromarray(img, "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(
            PREV / f"bg_l1_{name}_320x180_x3.png")
    Image.fromarray(comp, "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(
        PREV / "bg_l1_stack_320x180_x3.png")
    Image.fromarray(np.tile(comp, (1, 2, 1)), "RGBA").resize((W * 6, H * 3), Image.NEAREST).save(
        PREV / "bg_l1_stack_320x180_tiled_x3.png")
    print("[l1] assets + previews written")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())