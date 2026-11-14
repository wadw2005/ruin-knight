"""RK-020 L2 断旗回廊：三层视差背景（程序化生成，0 gen）。

用户 2026-11-14 改版裁定（m01010 / m01020）：
  - 拆掉中层「月照地雾」亮带（横贯全屏的亮雾被否），只保留
    前景（断旗 + 苔藓）与后景（城墙）两层关系；
  - 城墙改**亮石**（月照浅石），承担 §5.2 灰度判据；墙体要有破损感 +
    苔藓附着（遗迹感），4 座券洞保留；
  - 城墙用 16×16 瓦片模块（wall_tiles.py）拼成单张 320×180 可平铺 PNG；
  - 中层其余构件（崩塌地砖、积水 ×2）保留；远层色数 ≤ 8。

分层：
    far  0.2  亮石城墙（瓦片集拼贴：错缝砖 + 塌砖/裂缝/缺角/锈斑 + 苔藓）+ 4 券洞壁龛 + 塌顶 + 石地
    mid  0.5  垂落断旗 ×2（带旗杆柱础）+ 崩塌地砖 + 积水 ×2 + 墙脚苔藓
    near 0.8  前景塌砖台 + 铁链 + 苔草

禁色同 L1：不用 #181425 / #e43b44 / #f77622 / #a22633。
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

import band_fit as BF
import bg_kit as K
import bg_tools as T
import hand_edits as HE
import wall_tiles as WT

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "backgrounds" / "l2_ruin"
PREV_DIR = ROOT / "out" / "rk020" / "preview"

W, H = K.W, K.H
C = K.C
GROUND = 148
BAND_TARGET = 0.478   # §5.2：带内明度需 ≥0.4645，取 0.478 留余量
ARCH_STEP = 80
# 近层铁链：用户 2026-11-14 手改时删掉了两段（m03491「铁链是我有意删除的内容」），
# 置 False 与手改一致；改回 True 可恢复旧版（恢复后须同步 hand_edits 与文档 md5）。
DRAW_CHAINS = False

LITE = (0xC0, 0xCB, 0xDC)   # Endesga32 亮灰：月照受光边 / 券洞外缘

FAR_PAL = ("slate", "steel", "navy", "ink", "mossd", "moss", "rust")
MID_PAL = ("ink", "navy", "steel", "slate", "blue", "mossd", "rustd", "rust")
NEAR_PAL = ("ink", "navy", "steel", "slate", "rustd", "rust", "clay", "mossd", "moss")


def cols(names):
    return [C[n] for n in names]


# ---------------------------------------------------------------- 远层


def draw_niche(img, cx: int, sill: int, top: int, half_w: int) -> None:
    """券洞壁龛：亮石墙上挖出的暗龛（外缘 1 px 亮石、内壁 2 px 深石递退、内底 ink）。"""
    K.arch(img, cx, sill, top, half_w, C["ink"], LITE, slit=None, thick=1)
    K.arch(img, cx, sill - 1, top + 1, half_w - 1, C["navy"], C["navy"], slit=None, thick=2)
    K.arch(img, cx, sill - 3, top + 3, half_w - 3, C["ink"], C["navy"], slit=None, thick=1)
    K.hline(img, cx - half_w, sill - 1, half_w * 2 + 1, LITE)
    K.hline(img, cx - half_w, sill, half_w * 2 + 1, C["navy"])


def paint_wall(img, face, shade, joint, deep, lite, mossd, moss, rust, salt: int) -> None:
    """铺墙 + 砖对齐的上层压暗（把 face→shade、shade→deep 整块换色，不引入抖动噪点）。"""
    WT.tile_wall(img, 16, GROUND, face, shade, joint, deep, lite, mossd, moss, rust,
                 salt=salt, moss_p=0.32, shade_frac=0.18)
    # 塌顶阴影线：按 16 px 单元整档取高差、并对齐 8 px 砖行（不用连续正弦，
    # 连续边界会把墙切成一片片斜向亮块，读作「斜切色带」而不是屋顶阴影）
    bounds = np.zeros(W, dtype=int)
    for bx in range(0, W, 16):
        step = (-1, 0, 0, 1, 0)[int(K.hash01(bx // 16, 7, 311) * 5) % 5]
        bounds[bx:bx + 16] = 88 + 8 * step
    for x in range(W):
        boundary = int(bounds[x])
        for y in range(16, boundary):
            px = img[y, x]
            if px[3] == 0:
                continue
            c = (int(px[0]), int(px[1]), int(px[2]))
            if c == face:
                img[y, x] = (*shade, 255)
            elif c == shade:
                img[y, x] = (*deep, 255)


def build_far() -> np.ndarray:
    img = K.new_layer(C["ink"])

    # 1) 亮石城墙：顺砖 + 破损（塌砖/裂缝/缺角/锈渍）+ 苔藓附着，16×16 单元整铺
    paint_wall(img, C["slate"], C["steel"], C["navy"], C["ink"], LITE,
               C["mossd"], C["moss"], C["rust"], 307)

    # 2) 塌顶：16 px 台阶锯齿（整数 k 正弦，首尾相接），锯齿以上是屋顶黑洞
    cuts = np.round(26.0 + 6.0 * np.sin(2.0 * np.pi * 3 * np.arange(W) / W + 0.7)
                    + 3.0 * np.sin(2.0 * np.pi * 7 * np.arange(W) / W + 2.1)).astype(int)
    cuts = (cuts // 2) * 2
    for x in range(W):
        K.vline(img, x, 0, cuts[x], C["ink"])
        # 破口下缘只有朝下的一面受光：1 px 亮石 + 1 px 石中，读作断口而非描边
        K.dot(img, x, cuts[x], LITE)
        K.dot(img, x, cuts[x] + 1, C["steel"])

    # 3) 券洞壁龛 ×4（sill=112 < 取样带 116，暗龛不占带内亮度）
    for cx in range(ARCH_STEP // 2, W, ARCH_STEP):
        draw_niche(img, cx, 112, 74, 21)

    # 3.5) 墙脚潮湿带：贴地 10 行把砖面压深一档（水线），并沿水线加密苔斑
    for yy in range(GROUND - 10, GROUND):
        t = (yy - (GROUND - 10)) / 10.0
        for x in range(W):
            px = img[yy, x]
            if px[3] == 0:
                continue
            c = (int(px[0]), int(px[1]), int(px[2]))
            if K.hash01(x, yy, 331) > 0.35 + 0.4 * t:
                continue
            if c == C["slate"]:
                img[yy, x] = (*C["steel"], 255)
            elif c == C["steel"]:
                img[yy, x] = (*C["navy"], 255)
    for i in range(30):
        cx = int(K.hash01(i, 337, 341) * W)
        w = 4 + int(K.hash01(i, 349, 353) * 9)
        h = 1 + int(K.hash01(i, 359, 367) * 4)
        for x in range(cx, cx + w):
            xx = x % W
            for yy in range(GROUND - h, GROUND):
                if K.hash01(xx, yy, 373) < 0.8:
                    K.dot(img, xx, yy, C["mossd"] if K.hash01(xx, yy, 379) < 0.6 else C["moss"])

    # 4) 石地：148 一线为墙脚，地砖 32 px 铺到 180，向下压深
    for yy in range(GROUND, 180):
        t = (yy - GROUND) / 32.0
        base = C["slate"] if t < 0.12 else (C["steel"] if t < 0.45 else C["navy"])
        for x in range(W):
            K.dot(img, x, yy, base)
    K.hline(img, 0, GROUND, W, LITE)
    K.hline(img, 0, GROUND + 1, W, C["steel"])
    for bx in range(16, W, 32):
        K.vline(img, bx, GROUND + 2, 30, C["navy"])
    for yy in range(GROUND + 6, 180, 8):
        K.hline(img, 0, yy, W, C["navy"] if K.hash01(yy, 3, 233) < 0.5 else C["ink"])
    # 墙脚碎石
    for i in range(12):
        x = int(K.hash01(i, 41, 229) * W)
        w = 3 + int(K.hash01(i, 43, 233) * 6)
        K.rect(img, x, GROUND - 2, w, 1, C["slate"])
        K.rect(img, x, GROUND - 1, w, 1, C["navy"])
    img[:, :, 3] = 255
    # 用户 2026-11-14 手改像素（锈渍改色 / 补苔 / 墙面划痕）→ hand_edits.py
    HE.apply_edits(img, "l2_ruin", "far")
    return K.enforce(img, cols(FAR_PAL) + [LITE])

# ---------------------------------------------------------------- 中层

def build_mid() -> np.ndarray:
    """中层只留构件：断旗（带旗杆柱础）、崩塌地砖、积水、墙脚苔藓；其余透明。"""
    img = K.new_layer()

    draw_banner(img, 92, 112, 15, 26)        # 垂落断旗（大）
    draw_banner(img, 236, 115, 13, 18)       # 垂落断旗（小）
    # 断旗下方补旗杆 + 破碎柱础（体量同 L1 定稿；布底 y 由实测给出，不新增颜色）
    T.flag_pole(img, 92 + 15 // 2, 130, GROUND,
                C["slate"], C["steel"], C["navy"], C["ink"], C["mossd"])
    T.flag_pole(img, 236 + 13 // 2, 124, GROUND,
                C["slate"], C["steel"], C["navy"], C["ink"], C["mossd"])
    draw_fallen_tiles(img, 150, 132)         # 崩塌地砖堆
    draw_puddle(img, 42, 146)                # 积水 1
    draw_puddle(img, 268, 147)               # 积水 2

    # 墙脚苔藓：贴墙根散生 1..3 px 高（与远层贴墙苔藓同族，不新增颜色）
    for i in range(26):
        cx = int(K.hash01(i, 53, 241) * W)
        h = 1 + int(K.hash01(i, 59, 243) * 3)
        w = 3 + int(K.hash01(i, 61, 247) * 7)
        for x in range(cx, cx + w):
            xx = x % W
            for yy in range(GROUND - h, GROUND):
                if K.hash01(xx, yy, 251) < 0.75:
                    K.dot(img, xx, yy, C["mossd"] if K.hash01(xx, yy, 253) < 0.65 else C["moss"])

    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(MID_PAL))


def draw_banner(img, x: int, y: int, w: int, h: int) -> None:
    """垂落断旗：石横杆 + 布身 + 参差撕裂 + 竖折痕（旧布暗红，小面积 §5.11）。"""
    K.hline(img, x - 6, y, w + 11, C["navy"])
    K.hline(img, x - 6, y + 1, w + 9, C["steel"])
    for i in range(w):
        xx = x + i
        x0 = x + i // 10
        x1 = x + w - i // 8
        if xx < x0 or xx >= x1:
            continue
        end = y + 2 + h - 6 - int(K.hash01(i // 3, 0, 113) * 8) - i // 7
        for yy in range(y + 2, min(GROUND, end)):
            if yy == y + 2:
                c = C["rust"]
            elif i % 5 == 0:
                c = C["rustd"]
            elif i % 5 == 2:
                c = C["rust"]
            else:
                c = C["rustd"]
            K.dot(img, xx, yy, c)
    for i in range(7):
        K.rect(img, x + w - 8 + i // 2, y + 5 + i, 5, 1, (0, 0, 0), alpha=0)


def draw_fallen_tiles(img, cx: int, top: int) -> None:
    """崩塌地砖堆：三块倾斜石板，顶面亮石、侧面石中、缝里深石。"""
    for i, (dx, w, h, lift) in enumerate(((-16, 18, 7, 0), (2, 22, 9, 2), (20, 14, 6, -3))):
        x0 = cx + dx
        y0 = GROUND - h - lift
        K.rect(img, x0, y0, w, h, C["navy"])
        K.hline(img, x0, y0, w, C["slate"])
        K.hline(img, x0, y0 + 1, w, C["steel"])
        K.vline(img, x0, y0, h, C["ink"])
        K.vline(img, x0 + w - 1, y0, h, C["ink"])
        K.dot(img, x0 + w // 2, y0 + h - 1, C["ink"])


def draw_puddle(img, cx: int, y: int) -> None:
    """积水：冷蓝水膜 + 亮石反光，扁椭圆贴地。"""
    rx, ry = 26, 4
    for yy in range(y - ry, y + 1):
        t = (y - yy) / float(ry)
        hw = int(round(rx * np.sqrt(max(0.0, 1.0 - t * t))))
        for xx in range(cx - hw, cx + hw + 1):
            x = xx % W
            if K.hash01(x, yy, 223) < 0.55:
                K.dot(img, x, yy, C["blue"])
            elif K.hash01(x, yy, 227) < 0.25:
                K.dot(img, x, yy, C["steel"])
    K.hline(img, cx - rx // 2, y - 1, rx, C["slate"])


# ---------------------------------------------------------------- 近层


def build_near() -> np.ndarray:
    img = K.new_layer()

    # 1) 前景塌砖台：8 px 段，顶缘 144..147（只比脚线高 1..4 px，理由同 L1：深石压带内亮雾）
    tops = np.zeros(W, dtype=int)
    for bx in range(0, W, 8):
        k = K.hash01(bx // 8, 11, 31)
        tops[bx:bx + 8] = GROUND - (1 + int(k ** 1.3 * 3))
    for x in range(W):
        t = tops[x]
        K.vline(img, x, t, GROUND - t, C["rustd"])
        K.dot(img, x, t, C["slate"] if K.hash01(x, t, 41) < 0.5 else C["steel"])
    for bx in range(0, W, 8):
        K.vline(img, bx, tops[bx] + 1, GROUND - tops[bx] - 1, C["ink"])

    # 2) 三块大塌砖：ink 剪影 + 顶面 slate 受光（圆心在地板线以下）
    for i, (cx, rx, ry) in enumerate(((46, 16, 9), (152, 20, 10), (272, 14, 8))):
        cy = GROUND + ry - 5
        T.blob(img, cx, cy, rx, ry, C["ink"], rim=C["slate"], salt=71 + i)
        for x in range(cx - rx, cx + rx + 1):
            d = (x - cx) / float(rx)
            if abs(d) >= 1.0:
                continue
            top = max(cy - int(round(ry * np.sqrt(1.0 - d * d))), GROUND - (1 + i % 3))
            if K.hash01(x, top, 73) < 0.4:
                K.dot(img, x, top, C["rust"])
            if K.hash01(x, top, 79) < 0.3:
                K.dot(img, x, top, C["mossd"])

    # 3) 链环：两段悬垂铁链（1 px 亮石 + 1 px 深石，节距 4 px）
    if DRAW_CHAINS:
        for cx0, span, sag in ((70, 40, 6), (236, 32, 4)):
            for i in range(span):
                x = (cx0 + i) % W
                y = GROUND - 22 + int(round(sag * np.sin(np.pi * i / span)))
                K.dot(img, x, y, C["steel"] if i % 4 < 2 else C["slate"])
                if i % 4 == 0:
                    K.dot(img, x, y + 1, C["ink"])

    # 4) 苔与草尖
    for bx in range(0, W, 4):
        if K.hash01(bx // 4, 13, 53) < 0.5:
            for x in range(bx, min(W, bx + 3)):
                K.dot(img, x, tops[x], C["mossd"])
                if K.hash01(x, tops[x], 59) < 0.4:
                    K.dot(img, x, tops[x] - 1, C["moss"])
    for bx in range(0, W, 16):
        if K.hash01(bx // 16, 17, 61) > 0.7:
            continue
        x = (bx + int(K.hash01(bx, 19, 67) * 12)) % W
        y = tops[x]
        for k in range(2 + int(K.hash01(x, 23, 71) * 4)):
            K.dot(img, x, y - 1 - k, C["moss"])

    # 5) 碎石
    for i in range(10):
        x = int(K.hash01(i, 29, 73) * W)
        y = GROUND - 1 - int(K.hash01(i, 31, 79) * 4)
        w = 2 + int(K.hash01(i, 37, 83) * 4)
        K.rect(img, x, y, w, 1, C["clay"])
        K.rect(img, x, y + 1, w, 1, C["rustd"])

    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(NEAR_PAL))


# ---------------------------------------------------------------- 输出

BUILDERS = {"far": build_far, "mid": build_mid, "near": build_near}


def over(fg, bg):
    out = bg.copy()
    m = fg[:, :, 3] == 255
    out[m] = fg[m]
    return out


def preview(layers, tag):
    PREV_DIR.mkdir(parents=True, exist_ok=True)
    stack = np.zeros((H, W, 4), np.uint8)
    stack[:, :, :] = (24, 20, 30, 255)
    for name in ("far", "mid", "near"):
        stack = over(layers[name], stack)
    for name, img in layers.items():
        base = np.zeros((H, W, 4), np.uint8)
        base[:, :, :] = (24, 20, 30, 255)
        Image.fromarray(over(img, base), "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(
            PREV_DIR / f"bg_l2_{name}_320x180_x3.png")
    Image.fromarray(np.concatenate([stack, stack], axis=1), "RGBA").resize(
        (W * 6, H * 3), Image.NEAREST).save(PREV_DIR / f"{tag}_tiled_x3.png")
    out = PREV_DIR / f"{tag}_x3.png"
    Image.fromarray(stack, "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(out)
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="生成 RK-020 L2 三层背景")
    ap.add_argument("--layer", default="all", choices=["all", "far", "mid", "near"])
    ap.add_argument("--preview", action="store_true")
    ap.add_argument("--no-write", action="store_true")
    args = ap.parse_args(argv)
    want = ["far", "mid", "near"] if args.layer == "all" else [args.layer]
    layers = {name: BUILDERS[name]() for name in want}
    if "mid" in want and "far" in want:
        band = BF.band_of(layers)
        print(f"[bg-l2] composite band_L={band:.4f} target={BAND_TARGET:.4f} ok={band >= BAND_TARGET}")
    bad = 0
    for name in want:
        img = layers[name] if name in layers else BUILDERS[name]()
        if not args.no_write:
            K.save(img, OUT_DIR / f"bg_l2_{name}_320x180.png")
        m, s = T.lum_stats(img)
        pal = T.palette_of(img)
        st = T.seam_stats(img)
        band = T.band_lum(img, 116, GROUND)
        print(f"[bg-l2] layer={name} colors={len(pal)} L_mean={m:.4f} L_std={s:.4f} "
              f"band_L={band:.4f} seam={st['wrap']:.2f}/{st['limit']:.2f} seam_ok={st['ok']}")
        print("[bg-l2] palette=" + " ".join("#{:02x}{:02x}{:02x}".format(*c) for c in pal))
        if not st["ok"]:
            bad += 1
    if args.preview:
        for n in ("far", "mid", "near"):
            if n not in layers:
                layers[n] = BUILDERS[n]()
        print(f"[bg-l2] preview {preview(layers, 'bg_l2_stack_320x180')}")
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())