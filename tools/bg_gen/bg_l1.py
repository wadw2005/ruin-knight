"""RK-020 L1 苔痕前庭：三层视差背景（程序化生成，0 gen）。

分层口径（style-bible §1.13 / §3.6 / §4.4；GDD §6.1）：
    far  0.2  夜空 + 星点 + 两级山脊 + 神殿残柱剪影             4 色  0..180
    mid  0.5  月照地雾 + 断柱 + 垂落断旗 + 半埋骑士雕像          8 色  0..148（以下 alpha=0）
    near 0.8  前景碎石台 + 苔帽 + 草尖                          10 色 0..148（以下 alpha=0）

灰度口径：取样带 y116..148 要亮（角色 L=0.2645，离差 ≥0.20 → 带内 L≥0.4645），
所以中层是月照地雾：亮石底 + 有序抖动压暗，深色构件压在雾上做剪影。
可平铺：正弦 k 取整数、Bayer 4×4 周期整除 320、特征避开 x=0/319。
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

import band_fit as BF
import bg_kit as K
import bg_tools as T

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "backgrounds" / "l1_temple"
PREV_DIR = ROOT / "out" / "rk020" / "preview"

W, H = K.W, K.H
C = K.C

GROUND = 148
BAND_TARGET = 0.478   # §5.2：带内明度需 ≥0.4645，取 0.478 留余量
FAR_PAL = ("ink", "navy", "steel", "slate")
MID_PAL = ("ink", "navy", "steel", "slate", "mossd", "moss", "rustd", "rust")
NEAR_PAL = ("ink", "navy", "steel", "slate", "rustd", "rust", "clay", "mossd", "moss", "mossl")


def cols(names) -> list:
    return [C[n] for n in names]


# ---------------------------------------------------------------- 远层


def ridge_y(base: float, amps, salt: int) -> np.ndarray:
    x = np.arange(W, dtype=np.float64)
    ys = np.full(W, float(base))
    for i, amp in enumerate(amps):
        k = (1, 2, 3, 5)[i]
        ph = K.hash01(i, salt, 7) * 2.0 * np.pi
        ys += amp * np.sin(2.0 * np.pi * k * x / W + ph)
    return ys


def fill_columns(img, tops: np.ndarray, y_end: int, color) -> None:
    for x in range(W):
        y0 = max(0, int(tops[x]))
        if y0 < y_end:
            K.vline(img, x, y0, y_end - y0, color)


def rim_columns(img, tops: np.ndarray, color) -> None:
    for x in range(W):
        y = int(tops[x])
        if 0 <= y < H:
            K.dot(img, x, y, color)


def build_far() -> np.ndarray:
    img = K.new_layer(C["ink"])

    # 1) 夜空：有序抖动做渐变（深石 → 石中 → 地平线一线亮石）
    T.shade(img, 16, 96, C["navy"], lambda y, x: 0.02 + 0.68 * (y / 80.0) ** 1.25, n=4)
    T.shade(img, 88, 108, C["steel"], lambda y, x: 0.01 + 0.24 * (y / 20.0) ** 1.4, n=4)

    # 2) 星点：2 px 网格上稀疏撒单像素，极少 2×2
    grid = T.block_noise(70, W, 2, 31)
    for y in range(0, 70, 2):
        fade = 0.017 * (1.0 - y / 70.0) + 0.002
        for bx in range(W // 2):
            r = grid[y, bx * 2]
            if r >= fade:
                continue
            x = bx * 2
            if r < fade * 0.08:
                K.rect(img, x, y, 2, 2, C["slate"])
            else:
                K.dot(img, x, y, C["slate"])

    # 3) 两级山脊（逆光黑山 + 亮石脊线）
    back = ridge_y(88.0, (3.5, 2.2, 1.2, 0.6), 3)
    front = ridge_y(99.0, (2.6, 1.6, 1.0, 0.5), 4)
    fill_columns(img, back, GROUND, C["ink"])
    rim_columns(img, back, C["steel"])
    fill_columns(img, front, GROUND, C["ink"])
    rim_columns(img, front, C["steel"])

    draw_temple(img)

    # 4) 山脚薄雾：只提亮 102..112（不盖住上层构件），再落回深石
    T.shade(img, 102, 112, C["navy"], lambda y, x: 0.25 + 0.30 * y / 10.0, n=4)
    T.shade(img, 102, 112, C["steel"], lambda y, x: 0.02 + 0.10 * y / 10.0, n=4)
    img[112:, :, :3] = C["ink"]
    img[:, :, 3] = 255
    return K.enforce(img, cols(FAR_PAL))


def draw_temple(img) -> None:
    """远景神殿：五根残柱 + 两段残檐 + 断山花；深石填充、脊线 1 px 亮石。"""
    mask = np.zeros((H, W), dtype=bool)
    mask[112:122, 84:236] = True                 # 台基（大半被中层雾带压住）
    tops = {96: 72, 126: 62, 156: 84, 186: 66, 216: 76}
    for cx, top in tops.items():
        mask[top + 5:112, cx - 3:cx + 4] = True   # 柱身
        mask[top:top + 5, cx - 5:cx + 6] = True   # 柱头
    mask[56:62, 90:134] = True                   # 残檐左（断开）
    mask[54:60, 158:190] = True                  # 残檐右
    mask[46:54, 92:110] = True                   # 断山花一小块
    img[mask, :3] = C["ink"]
    img[mask, 3] = 255
    rim = mask & ~np.roll(mask, 1, axis=0)
    img[rim, :3] = C["steel"]
    img[rim, 3] = 255


# ---------------------------------------------------------------- 中层


def fog_top(x: int, base: float, amp: float, k1: int, k2: int, ph1: float, ph2: float) -> float:
    return base + amp * np.sin(2.0 * np.pi * k1 * x / W + ph1) \
        + amp * 0.6 * np.sin(2.0 * np.pi * k2 * x / W + ph2)


BACK_BASE, FRONT_BASE = 110.0, 119.0


def build_mid(ground_k: float = 0.45) -> np.ndarray:
    img = K.new_layer()
    back = np.round([fog_top(x, BACK_BASE, 1.5, 2, 5, 0.4, 2.2) for x in range(W)]).astype(int)
    front = np.round([fog_top(x, FRONT_BASE, 2.0, 3, 7, 1.1, 0.3) for x in range(W)]).astype(int)
    top = int(back.min()) - 2

    # 1) 后层雾：亮石底
    for x in range(W):
        K.vline(img, x, back[x], GROUND - back[x], C["slate"])
    # 顶缘点状过渡（2 行，越往上越稀）
    for x in range(W):
        y = back[x]
        if K.hash01(x, y, 61) < 0.55:
            K.dot(img, x, y - 1, C["slate"])
        if K.hash01(x, y, 63) < 0.28:
            K.dot(img, x, y - 2, C["slate"])

    # 2) 带内：石中按行加深（有序抖动）+ 横向起伏，做出雾的体积
    def dens_back(yy, xx):
        return 0.02 + 0.26 * (yy / max(1.0, float(GROUND - top))) \
            * (0.82 + 0.18 * np.sin(2.0 * np.pi * xx / W + 0.9))
    T.shade(img, top, GROUND, C["steel"], dens_back, n=4)

    # 3) 前层雾：再压一档，雾头顶部 2 行点状
    for x in range(W):
        K.vline(img, x, front[x], GROUND - front[x], C["slate"])
    def dens_front(yy, xx):
        return 0.10 + 0.24 * (yy / max(1.0, float(GROUND - top))) \
            * (0.85 + 0.15 * np.sin(2.0 * np.pi * 2 * xx / W + 2.3))
    T.shade(img, int(front.min()), GROUND, C["steel"], dens_front, n=4)
    for x in range(W):
        y = front[x]
        if K.hash01(x, y, 67) < 0.70:
            K.dot(img, x, y - 1, C["steel"])
        if K.hash01(x, y, 69) < 0.35:
            K.dot(img, x, y, C["steel"])

    # 4) 接地压暗：越靠脚线越暗，避免地板顶边生硬
    T.shade(img, 141, GROUND, C["navy"],
            lambda yy, xx: 0.05 + ground_k * (yy / 7.0) ** 1.6, n=4)

    # 4b) 雾顶硬化修复：两层雾的顶缘各按深度概率清成透明，把横贯全屏的直线打散成毛边
    T.fade_top(img, back, rows=7, salt=401)
    T.fade_top(img, front, rows=5, salt=409)

    # 5) 雾顶苔边（后层雾顶，稀疏 1 px + 少量 2 px 苔点）
    for bx in range(0, W, 4):
        if K.hash01(bx // 4, 0, 89) < 0.5:
            for x in range(bx, bx + 4):
                if K.hash01(x, 1, 97) < 0.75:
                    K.dot(img, x, back[x], C["mossd"] if K.hash01(x, 2, 99) < 0.65 else C["moss"])

    # 6) 断柱 / 断旗 / 半埋雕像
    draw_column(img, 44, 104, 14, salt=5)
    draw_column(img, 258, 112, 12, salt=9)
    draw_banner(img, 58, 111, 18, 30)
    draw_statue(img, 176)

    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(MID_PAL))


def draw_column(img, x: int, top: int, w: int, salt: int = 0) -> None:
    """断柱：石核主体 + 左 2 px 亮石受光 + 右 1 px 背光 + 碎顶 + 柱头残块 + 柱础。"""
    h = GROUND - top
    K.rect(img, x, top, w, h, C["navy"])
    K.vline(img, x, top + 1, h - 1, C["slate"])
    K.vline(img, x + 1, top + 4, h - 4, C["slate"])
    K.vline(img, x + w - 1, top + 2, h - 2, C["ink"])
    # 碎顶：切出锯齿缺口
    for i in range(w):
        cut = 1 + int(K.hash01(x + i, top, salt) * 4)
        K.rect(img, x + i, top, 1, cut, (0, 0, 0), alpha=0)
    # 柱头残块（外挑 2 px，顶面受光）
    if K.hash01(x, top, salt + 1) < 0.7:
        K.rect(img, x - 2, top + 2, w + 4, 3, C["navy"])
        K.hline(img, x - 2, top + 2, w + 4, C["steel"])
    # 石段接缝（只画内部）
    for i, yy in enumerate(range(top + 12, GROUND - 8, 12)):
        off = 2 if i % 2 else 1
        K.hline(img, x + off, yy, w - off - 1, C["ink"])
    # 柱础：两级外扩
    K.rect(img, x - 2, GROUND - 5, w + 4, 2, C["navy"])
    K.hline(img, x - 2, GROUND - 5, w + 4, C["steel"])
    K.rect(img, x - 3, GROUND - 3, w + 6, 2, C["ink"])
    K.hline(img, x - 3, GROUND - 3, w + 6, C["steel"])


def draw_banner(img, x: int, y: int, w: int, h: int) -> None:
    """垂落断旗：石横杆 + 布身 + 四缕参差撕裂 + 竖向折痕（旧布暗红，小面积 §5.11）。"""
    # 横杆：1 px 亮石 + 1 px 石中，两端各探出 5 px，右端断口
    K.hline(img, x - 5, y, w + 9, C["navy"])
    K.hline(img, x - 5, y + 1, w + 7, C["steel"])
    K.dot(img, x - 6, y, C["steel"])
    # 布身：上宽下窄，逐列给出撕裂末端（4 缕，长度差 3..9 px）
    strands = []
    for i in range(w):
        strands.append(h - 4 - int(K.hash01(i // 3, 0, 113) * 10) - (i // 6))
    for i in range(w):
        xx = x + i
        x0 = x + i // 9
        x1 = x + w - i // 7
        if xx < x0 or xx >= x1:
            continue
        end = y + 2 + max(2, strands[i])
        for yy in range(y + 2, min(GROUND, end)):
            if yy == y + 2:
                c = C["rust"]                     # 顶部折边受光
            elif i % 5 == 0:
                c = C["rustd"]                    # 竖向折痕
            elif i % 5 == 2:
                c = C["rust"]
            else:
                c = C["rustd"]
            K.dot(img, xx, yy, c)
    # 破口：右下角撕掉一块，避免整块读成门板
    for i in range(6):
        K.rect(img, x + w - 7 + i // 2, y + 4 + i, 4, 1, (0, 0, 0), alpha=0)


def draw_statue(img, cx: int) -> None:
    """半埋骑士雕像：土丘 + 直插长剑 + 圆盔 + 方盾（剪影优先，全部压在雾带里）。"""
    # 1) 土丘：顶缘 139..143，左右略不对称
    for x in range(cx - 24, cx + 25):
        d = (x - cx) / 24.0
        if abs(d) >= 1.0:
            continue
        hgt = 5.0 + 3.2 * np.sqrt(1.0 - d * d) + 0.8 * np.sin(2.0 * np.pi * 4 * x / W + 1.1)
        top = GROUND - int(round(hgt))
        K.vline(img, x, top, GROUND - top, C["ink"])
        K.dot(img, x, top, C["steel"] if K.hash01(x, top, 131) < 0.6 else C["navy"])

    # 2) 躯干：上窄下宽（肩 123 宽 12 → 埋线 141 宽 19），左缘 1 px 受光
    for y in range(123, 142):
        t = (y - 123) / 18.0
        half = 6 + int(3.5 * t)
        x0 = cx - half - 1
        K.rect(img, x0, y, 2 * half + 2, 1, C["navy"])
        K.dot(img, x0, y, C["steel"])
        K.dot(img, x0 + 2 * half + 1, y, C["ink"])

    # 3) 方盾：躯干右侧，上沿 127，下沿埋进土丘
    for i, y in enumerate(range(127, 143)):
        sx = cx + 4 + i // 6
        w = 12 - i // 8
        K.rect(img, sx, y, w, 1, C["navy"])
        K.dot(img, sx, y, C["steel"])
        K.dot(img, sx + w - 1, y, C["ink"])
    K.hline(img, cx + 4, 127, 12, C["steel"])
    K.rect(img, cx + 8, 131, 3, 3, C["navy"])            # 盾心浮雕
    K.dot(img, cx + 8, 131, C["steel"])

    # 4) 长剑：插在躯干左前方，剑身 2 px 竖直，剑格 8 px
    K.rect(img, cx - 13, 118, 2, 25, C["navy"])
    K.dot(img, cx - 13, 118, C["steel"])
    K.vline(img, cx - 13, 119, 23, C["steel"] if False else C["navy"])
    K.dot(img, cx - 13, 117, C["slate"])                  # 剑尖
    K.hline(img, cx - 17, 130, 10, C["navy"])             # 剑格
    K.hline(img, cx - 17, 129, 10, C["steel"])
    K.rect(img, cx - 12, 120, 1, 9, C["steel"])           # 剑身上半段受光

    # 5) 圆盔：居中偏左，顶 115，左上一段亮弧 + 面甲竖缝
    hx, hy = cx - 1, 121
    T.blob(img, hx, hy, 8, 7, C["navy"], rim=C["steel"], salt=141)
    K.hline(img, hx - 6, hy - 1, 12, C["ink"])            # 面甲横缝
    K.vline(img, hx, hy - 1, 4, C["ink"])                  # 面甲竖缝
    K.dot(img, hx - 6, hy - 5, C["slate"])
    K.vline(img, hx - 1, 111, 3, C["navy"])               # 盔顶残片
    K.dot(img, hx - 1, 110, C["steel"])

    # 6) 苔藓：土丘脊线 + 盔顶残片
    for x in range(cx - 23, cx + 24):
        if K.hash01(x, 7, 149) < 0.5:
            d = (x - cx) / 24.0
            if abs(d) >= 1.0:
                continue
            top = GROUND - int(round(5.0 + 3.2 * np.sqrt(1.0 - d * d)))
            K.dot(img, x, top, C["mossd"] if K.hash01(x, 8, 151) < 0.7 else C["moss"])


# ---------------------------------------------------------------- 近层


def build_near() -> np.ndarray:
    img = K.new_layer()

    # 1) 前景碎石台：8 px 段高度哈希，顶缘 144..147（只比脚线高 1..4 px）
    #    §5.2 约束：台身是深锈石（L≈0.15），若抬到 140 会在取样带 y116..148 里压掉 8 行亮雾，
    #    合成图带内明度掉到 0.44 < 0.4645。故前景只留一道窄边。
    tops = np.zeros(W, dtype=int)
    for bx in range(0, W, 8):
        k = K.hash01(bx // 8, 1, 21)
        tops[bx:bx + 8] = GROUND - (1 + int(k ** 1.4 * 3))

    for x in range(W):
        t = tops[x]
        K.vline(img, x, t, GROUND - t, C["rustd"])
        K.dot(img, x, t, C["rust"] if K.hash01(x, t, 23) < 0.55 else C["clay"])
        K.dot(img, x, min(GROUND - 1, t + 1), C["rust"] if K.hash01(x, t, 29) < 0.45 else C["rustd"])
    # 段缝：每 8 px 一条 1 px 暗缝（只画内部，避免整排读成砖墙）
    for bx in range(0, W, 8):
        K.vline(img, bx, tops[bx] + 1, GROUND - tops[bx] - 1, C["ink"])

    # 2) 大块前景石：ink 剪影 + 顶面 clay + 左缘 slate 受光（圆心在地板线以下，只露顶弧）
    for i, (cx, rx, ry) in enumerate(((30, 15, 9), (118, 11, 7), (214, 17, 10), (292, 12, 7))):
        cy = GROUND + ry - 5
        T.blob(img, cx, cy, rx, ry, C["ink"], rim=C["slate"], salt=67 + i)
        for x in range(cx - rx, cx + rx + 1):
            d = (x - cx) / float(rx)
            if abs(d) >= 1.0:
                continue
            top = cy - int(round(ry * np.sqrt(1.0 - d * d)))
            top = max(top, GROUND - (1 + i % 3))
            if K.hash01(x, top, 71) < 0.35:
                K.dot(img, x, top, C["clay"])
            if K.hash01(x, top, 73) < 0.4:
                K.dot(img, x, top, C["mossd"])

    # 3) 苔帽（顶缘成段，亮苔点缀）
    for bx in range(0, W, 4):
        if K.hash01(bx // 4, 2, 31) < 0.55:
            ln = 2 + int(K.hash01(bx, 3, 37) * 4)
            for x in range(bx, min(W, bx + ln)):
                K.dot(img, x, tops[x], C["mossd"])
                if K.hash01(x, tops[x], 41) < 0.5:
                    K.dot(img, x, tops[x] - 1, C["moss"] if K.hash01(x, tops[x], 43) < 0.6 else C["mossl"])

    # 4) 草尖：每 16 px 至多一丛，最高到 137（进角色带 4..9 px）
    for bx in range(0, W, 16):
        if K.hash01(bx // 16, 4, 43) > 0.72:
            continue
        x = (bx + int(K.hash01(bx, 5, 47) * 12)) % W
        y = tops[x]
        hgt = 2 + int(K.hash01(x, 6, 51) * 5)
        for k in range(hgt):
            c = C["mossl"] if k >= hgt - 2 else C["moss"]
            K.dot(img, x, y - 1 - k, c)
        if K.hash01(x, 7, 53) < 0.4:
            K.dot(img, x + 1, y - 1, C["mossd"])

    # 5) 碎石与亮沙点（近层允许暖色 §3.6）
    for i in range(12):
        x = int(K.hash01(i, 6, 71) * W)
        y = GROUND - 1 - int(K.hash01(i, 7, 73) * 4)
        w = 2 + int(K.hash01(i, 8, 79) * 4)
        K.rect(img, x, y, w, 1, C["clay"])
        K.rect(img, x, y + 1, w, 1, C["rustd"])
    for i in range(8):
        x = int(K.hash01(i, 9, 83) * W)
        y = GROUND - 2 - int(K.hash01(i, 10, 87) * 3)
        K.dot(img, x, y, C["clay"] if i % 2 else C["rust"])

    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(NEAR_PAL))


# ---------------------------------------------------------------- 输出


BUILDERS = {"far": build_far, "mid": build_mid, "near": build_near}


def over(fg: np.ndarray, bg: np.ndarray) -> np.ndarray:
    out = bg.copy()
    m = fg[:, :, 3] == 255
    out[m] = fg[m]
    return out


def preview(layers: dict, tag: str) -> Path:
    PREV_DIR.mkdir(parents=True, exist_ok=True)
    stack = np.zeros((H, W, 4), np.uint8)
    stack[:, :, :] = (24, 20, 30, 255)
    for name in ("far", "mid", "near"):
        if name in layers:
            stack = over(layers[name], stack)
    for name, img in layers.items():
        base = np.zeros((H, W, 4), np.uint8)
        base[:, :, :] = (24, 20, 30, 255)
        Image.fromarray(over(img, base), "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(
            PREV_DIR / f"bg_l1_{name}_320x180_x3.png")
    # 平铺检查：左右各接一张，看首尾接缝
    tiled = np.concatenate([stack, stack], axis=1)
    Image.fromarray(tiled, "RGBA").resize((W * 6, H * 3), Image.NEAREST).save(
        PREV_DIR / f"{tag}_tiled_x3.png")
    out = PREV_DIR / f"{tag}_x3.png"
    Image.fromarray(stack, "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(out)
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="生成 RK-020 L1 三层背景")
    ap.add_argument("--layer", default="all", choices=["all", "far", "mid", "near"])
    ap.add_argument("--preview", action="store_true")
    ap.add_argument("--no-write", action="store_true")
    args = ap.parse_args(argv)

    want = ["far", "mid", "near"] if args.layer == "all" else [args.layer]
    layers = {}
    if "mid" in want:
        other = {"far": build_far(), "near": build_near()}
        k, mid_img, band = BF.fit(build_mid, other, BAND_TARGET)
        layers["mid"] = mid_img
        print(f"[bg-l1] mid ground_k={k:.3f} band_L={band:.4f} target={BAND_TARGET:.4f}")
    bad = 0
    for name in want:
        img = layers[name] if name in layers else BUILDERS[name]()
        layers[name] = img
        if not args.no_write:
            K.save(img, OUT_DIR / f"bg_l1_{name}_320x180.png")
        m, s = T.lum_stats(img)
        pal = T.palette_of(img)
        st = T.seam_stats(img)
        band = T.band_lum(img, 116, GROUND)
        print(f"[bg-l1] layer={name} colors={len(pal)} L_mean={m:.4f} L_std={s:.4f} "
              f"band_L={band:.4f} seam={st['wrap']:.2f}/{st['limit']:.2f} seam_ok={st['ok']}")
        print("[bg-l1] palette=" + " ".join("#{:02x}{:02x}{:02x}".format(*c) for c in pal))
        if not st["ok"]:
            bad += 1
    if args.preview:
        for n in ("far", "mid", "near"):
            if n not in layers:
                layers[n] = BUILDERS[n]()
        p = preview(layers, "bg_l1_stack_320x180")
        print(f"[bg-l1] preview {p}")
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())