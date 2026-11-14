"""RK-020 Boss 锈王座厅：三层视差背�?v2（程序化 0 gen）�?

用户 2026-11-14 裁定（m01224 + 五问答复）：Boss 房改�?*独立一套遗迹内�?*语言�?
不复�?L2 亮石城墙；主题为锈橙（style-bible §2.2 主调 D 锈橙 #d77643）；画面�?
破碎的王座（推到右侧 cx=232，避开战斗区）与残檐断壁（塌顶 + 断壁 + 破洞）；
顶部改为塌顶露出暗夜天光�?*拆掉旧版两座月光拱窗**；远层色数上限放�?8�?

    far  0.2  塌顶外的暗夜 + 远处断墙断拱 + 低饱和石�?     8 �? 0..180
    mid  0.5  锈橙砖墙�?6×16 瓦片模块�? 残檐断壁 + 破碎王座 + 断旗   8 �? 0..148
    near 0.8  前景塌石�?+ 塌石 + 铁链 + 苔草 + 骨屑         10 �?0..148

灰度判据（�?.2）：带内 y116..148 平均 L �?0.4645（玩�?idle L=0.2645，差 �?.20）�?
旧版靠「月照地雾」亮带过线；v2 �?*锈橙砖墙自身够亮**�?d77643 L=0.529�?
#b86f50 L=0.487）过线——这也是用户要「橙色主题」时反而更容易达标的原因�?

禁色：不�?#181425（�?.4 背景无描边）�?e43b44 / #a22633（危险色 §5.3）�?
#f77622 / #feae34（�?.12 橙色=可弹反专用）。橙感一律用 #d77643 锈橙族�?
"""

from __future__ import annotations

import argparse
from pathlib import Path

import numpy as np
from PIL import Image

import bg_kit as K
import bg_tools as T
import boss_walls as BW
import hand_edits as HE

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "backgrounds" / "boss"
PREV_DIR = ROOT / "out" / "rk020" / "preview"

W, H = K.W, K.H
C = K.C
GROUND = 148
BAND_TOP = 116
THRONE_CX = 232
# 近层铁链：用户 2026-11-14 手改时删掉了两段（m03491「铁链是我有意删除的内容」），
# 置 False 与手改一致；改回 True 可恢复旧版（恢复后须同步 hand_edits 与文档 md5）。
DRAW_CHAINS = False

# 墙脚亮带（替代被用户否决的点阵抖动辉光）：把下两段砌层整体提亮一档。
# 用户 2026-11-14 裁定「背景不要一颗颗的点点」→ 亮度改由实砌色阶承担，密度 0 点阵。
LIFT_ONE = {C["rustd"]: C["rust"], C["rust"]: C["clay"], C["clay"]: C["ember"]}
# 用户 2026-11-14 选定「橙色提亮」：亮带只走锈橙族（连提两档），不引入 cream 大面积浅色。
LIFT_BAND_PASSES = 2
NEAR_LIFT = {C["rustd"]: C["rust"], C["rust"]: C["clay"]}
# 纯橙族最高只能到 ember(L=0.529)，合成带均值上限约 0.458，够不到 0.4645；
# 故最底 8 px 单独引入 cream(L=0.749) 作「火光最近处」。
LIFT_CREAM_TOP = 138
LIFT_SECOND_TOP = 136
LIFT_CREAM = {C["ember"]: C["cream"], C["clay"]: C["cream"]}
LIFT_STEPS = ((BAND_TOP, LIFT_ONE),
              (LIFT_SECOND_TOP, LIFT_ONE),
              (LIFT_CREAM_TOP, LIFT_CREAM))

FAR_PAL = ("rustd", "ink", "navy", "steel", "slate", "rust", "mossd", "moss")
MID_PAL = ("ember", "clay", "rust", "rustd", "cream", "bone", "mossd", "moss")
NEAR_PAL = ("ink", "navy", "steel", "rustd", "rust", "clay", "ember", "bone", "mossd", "moss")


def cols(names):
    return [C[n] for n in names]


def warm_glow(img, y0: int, y1: int, col, dens, salt: int = 0) -> None:
    """有序抖动提亮（火光掠射）：只在已不透明像素上点，密度可�?y 变化�?"""
    for y in range(y0, y1):
        for x in range(W):
            if img[y, x, 3] == 0:
                continue
            d = dens(y, x) if callable(dens) else float(dens)
            if T.BAYER4[y % 4][x % 4] < d:
                K.dot(img, x, y, col)


# ---------------------------------------------------------------- 远层


def build_far() -> np.ndarray:
    """塌顶之外的厅堂纵深：暗夜顶光 + 远处断墙 + 三座倒塌的拱 + 低饱和石地�?"""
    img = K.new_layer(C["ink"])

    # 1) 顶部暗夜：ink 底上稀�?slate 2×2，越往上越稀（是「破洞里透进来的夜晚」）
    # 用户 2026-11-14：背景不要一颗颗的点点 → 暗夜改用整行色阶，不点阵
    for y in range(0, 34):
        K.hline(img, 0, y, W, C["ink"] if y < 24 else C["rustd"])

    # 2) 远处厅堂墙：rustd 砖面 + ink 灰缝�?2 px 皮，几乎无亮砖（远层低饱和）
    img[30:124, :, :3] = C["rustd"]
    img[30:124, :, 3] = 255
    for r, y in enumerate(range(30, 124, 12)):
        K.hline(img, 0, y, W, C["ink"])
        off = 12 if r % 2 else 0
        for bx in range(-24, W + 24, 24):
            K.vline(img, (bx + off) % W, y, 12, C["ink"])
            if K.hash01((bx + off) // 24, r, 313) < 0.05:
                K.rect(img, (bx + off + 4) % W, y + 3, 9, 2, C["rust"])

    # 3) 三座倒塌的拱：券�?rust，洞�?ink，拱顶有缺口（残檐断壁的纵深�?
    for i, cx in enumerate((56, 160, 264)):
        top = 62 + int(K.hash01(i, 3, 317) * 8)
        K.arch(img, cx, 122, top, 22, C["ink"], C["rust"], slit=None, thick=2)
        cut = 6 + int(K.hash01(i, 5, 319) * 8)
        for x in range(cx - 22, cx + 23):
            for y in range(top - 2, top + cut):
                if 0 <= x < W and 0 <= y < H:
                    K.dot(img, x, y, C["rustd"])

    # 4) 墙脚与石地：124 一线，往下压暗，左上一�?slate 反光（冷，保持远层低饱和�?
    K.hline(img, 0, 122, W, C["ink"])
    K.hline(img, 0, 123, W, C["rustd"])
    # 石地压暗：同样不用抖动，改三段整行色阶（远端浅、近端深）
    for y in range(124, 180):
        t = (y - 124) / 56.0
        K.hline(img, 0, y, W, C["rustd"] if t < 0.35 else C["ink"])
    for i in range(14):
        x = int(K.hash01(i, 7, 323) * W)
        y = 126 + int(K.hash01(i, 11, 331) * 50)
        K.rect(img, x, y, 2 + int(K.hash01(i, 13, 337) * 4), 1, C["rustd"] if i % 3 else C["slate"])

    # 5) 墙脚苔（极少量，避免把远层饱和度顶上去）
    for i in range(18):
        x = int(K.hash01(i, 17, 347) * W)
        K.dot(img, x, 121, C["mossd"])

    img[:, :, 3] = 255
    return K.enforce(img, cols(FAR_PAL))


# ---------------------------------------------------------------- 中层


def build_mid(glow: bool = False, contact_rows: int = 2) -> np.ndarray:
    img = K.new_layer()

    # 1) 锈橙砖墙：面 ember(#d77643) / 暗面 clay / 缝 rust / 深影 rustd
    BW.tile_wall(img, 32, GROUND, C["ember"], C["clay"], C["rust"], C["rustd"],
                 C["cream"], C["mossd"], C["moss"], C["bone"],
                 salt=607, moss_p=0.30, shade_frac=0.22, lit_frac=0.06,
                 hole_y_max=BAND_TOP - 8, brick_h=16)

    # 1.5) 竖向明度梯：整行换色阶（保留砌体纹理），上暗下亮 = 火光在地上
    darken = {
        C["ember"]: C["rust"], C["clay"]: C["rustd"], C["cream"]: C["clay"],
        C["bone"]: C["clay"], C["moss"]: C["mossd"],
    }
    BW.remap_rows(img, 32, 56, darken)
    mid_step = {
        C["ember"]: C["clay"], C["cream"]: C["clay"], C["bone"]: C["clay"],
    }
    BW.remap_rows(img, 56, 80, mid_step)
    BW.remap_rows(img, 80, 104, {C["bone"]: C["clay"]})

    # 2) 断壁轮廓：每 16 px 一档的塌顶 + 1 px 受光断口 + 残檐挑石
    tops = np.zeros(W, dtype=int)
    BW.stone_top(tops, base=44, step=8, salt=613, cols=W // 16)
    BW.carve_top(img, tops, C["cream"], C["rust"], salt=617)
    BW.cornice(img, tops, C["clay"], C["cream"], C["bone"], C["rust"], salt=619)

    # 2.55) 塌了一半的券洞（左三之一）：洞内露远层，给整面墙一个进深出口
    open_arch(img, 68, 126, 56, 40, salt=637)

    # 2.6) 壁柱（断裂的附壁石柱）：给 320 px 宽的墙立竖向节奏，避免读成砖墙贴图
    draw_pilaster(img, 12, 16, 52, salt=631)
    draw_pilaster(img, 100, 14, 64, salt=641)
    draw_pilaster(img, 282, 16, 48, salt=643)

    # 3) 接地接触阴影：只压最底 contact_rows 行，且写在亮带之前，
    #    让亮带把它一起提亮（否则墙脚留一条死黑，反而打穿 §5.2）
    for y in range(GROUND - contact_rows, GROUND):
        m = img[y, :, 3] == 255
        img[y, m, :3] = np.array(C["rustd"], dtype=np.uint8)

    # 4) 墙脚火光：默认「实砌亮带」（0 点阵）；glow=True 是已废弃的 Bayer 抖动版，仅留作回退
    if glow:
        T.shade(img, BAND_TOP - 18, GROUND, C["cream"],
                lambda yy, xx: 0.004 + 0.26 * ((yy + 18.0) / 50.0) ** 2.0, n=4)
        T.shade(img, GROUND - 10, GROUND, C["bone"],
                lambda yy, xx: 0.02 + 0.30 * ((yy + 10.0) / 10.0) ** 2.0, n=4)
    else:
        # 实砌亮带（用户 2026-11-14 选定「橙色提亮」方案，0 点阵）：
        # 竖向三段 —— 整带先提一档（保留上部阴影），下段再提一档，最底 8 px 进 cream 火光
        for y0, mp in LIFT_STEPS:
            BW.remap_rows(img, y0, GROUND, mp)

    # 4.5) 墙脚塌石带：打断墙底那条直线，读作塌落的砌体
    for i in range(26):
        bx = int(K.hash01(i, 3, 701) * (W - 10))
        bw = 4 + int(K.hash01(i, 5, 709) * 8)
        bh = 2 + int(K.hash01(i, 7, 719) * 5)
        by = GROUND - bh
        K.rect(img, bx, by, bw, bh, C["rustd"] if i % 2 else C["clay"])
        K.hline(img, bx, by, bw, C["cream"])
        if i % 3 == 0:
            K.dot(img, bx + bw - 1, by + bh - 1, C["rust"])

    # 5) 破碎王座（右侧，避开战斗区） + 垂落断旗 ×2 + 旗杆柱础
    draw_throne(img, THRONE_CX)
    draw_banner(img, 124, 90, 20, 38)
    draw_banner(img, 176, 96, 16, 30)
    T.flag_pole(img, 124 + 20 // 2, 90 + 38 - 10, GROUND,
                C["clay"], C["ember"], C["rust"], C["rustd"], C["mossd"], C["moss"])
    T.flag_pole(img, 176 + 16 // 2, 96 + 30 - 9, GROUND,
                C["clay"], C["ember"], C["rust"], C["rustd"], C["mossd"], C["moss"])

    # 用户 2026-11-14 手改像素（拱洞附近墙脚/檐口细节）→ hand_edits.py
    HE.apply_edits(img, "boss", "mid")

    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(MID_PAL))


def vignette(img, y0: int, y1: int, col, strength: float = 0.42, edge: int = 48) -> None:
    """左右暗角：越靠画面边缘越暗（只压 y<y1，不影响带内亮雾/接地的判据区下半段）�?"""

    def dens(yy, xx):
        x = xx.astype(np.float32)
        dl = np.clip((edge - x) / float(edge), 0.0, 1.0)
        dr = np.clip((x - (W - 1 - edge)) / float(edge), 0.0, 1.0)
        return np.clip(strength * np.maximum(dl, dr) * (0.55 + 0.45 * (yy / float(H))), 0.0, 1.0)

    T.shade(img, y0, y1, col, dens, n=4)


def zone_shade(img, y0: int, y1: int, col, pfun, salt: int = 0, bw: int = 16, bh: int = 24) -> None:
    """按砌块整块压暗（不做逐像素抖动）：pfun(y) 给出该高度上「被压暗的砌块比例」�?

    逐像�?Bayer 抖动铺满整面会读成网�?铁丝网（用户两轮返工的主因），改成整块换色后�?
    明暗变化落在石块边界上，才读作「只有下半截被火光照到」的砖石墙�?
    """

    def _vh(c, r):
        x = c.astype(np.uint64) + np.uint64(0x9E37)
        y = r.astype(np.uint64) + np.uint64(0x7F4A)
        v = (x * np.uint64(73856093)) ^ (y * np.uint64(19349663)) ^ np.uint64(
            ((salt + 1) * 83492791) & 0xFFFFFFFF)
        v ^= v >> np.uint64(33)
        v *= np.uint64(0xFF51AFD7ED558CCD)
        v ^= v >> np.uint64(33)
        return (v & np.uint64(0xFFFFFF)).astype(np.float64) / float(0x1000000)

    def dens(yy, xx):
        X = xx.astype(np.int64)
        Y = yy + y0
        c = X // bw
        r = Y // bh
        p = pfun(Y) if callable(pfun) else np.full(Y.shape, float(pfun))
        # 接缝安全：最�?最右一块砌块取同样的处理，避免首末列色差把 wrap 顶过�?
        p = np.where((c == 0) | (c == c.max()), 0.0, p)
        hit = _vh(c, r) < p
        return np.where(hit, 1.0, 0.0)

    T.shade(img, y0, y1, col, dens, n=4)


def open_arch(img, cx: int, sill: int, top: int, half: int, salt: int = 0) -> None:
    """在墙上开一个塌了一半的券洞：洞�?alpha=0 露远层（会看到远处的暗夜与断拱）�?

    洞口边缘 1 px 受光（cream�? 1 px 暗边（rustd），券顶加参差缺口与落石�?
    """
    cy = top + half
    mask = set()
    for y in range(top, sill):
        if y < cy:
            dy = cy - y
            span = int(np.sqrt(max(0.0, half * half - dy * dy)))
        else:
            span = half
        for x in range(cx - span, cx + span + 1):
            mask.add((x, y))
    # 券顶参差缺口：顶�?6 行按列随机多�?0..5 px
    for x in range(cx - half, cx + half + 1):
        cut = int(K.hash01(x, 3, salt) * 6)
        for y in range(top + cut, top + cut - 1, -1):
            mask.discard((x, y))
    for (x, y) in mask:
        if 0 <= x < W and 0 <= y < H:
            img[y, x] = (0, 0, 0, 0)
    # 洞口内缘：上/左受光，�?右暗�?
    for (x, y) in mask:
        up = (x, y - 1) not in mask
        left = (x - 1, y) not in mask
        if up or left:
            if 0 <= y - 1 < H and up:
                K.dot(img, x, y - 1, C["cream"])
            if 0 <= x - 1 < W and left:
                K.dot(img, x - 1, y, C["cream"])
        if (x, y + 1) not in mask and 0 <= y + 1 < H:
            K.dot(img, x, y + 1, C["rustd"])
    # 洞口落石：洞底堆几块
    for i in range(10):
        bx = cx - half + 4 + int(K.hash01(i, 7, salt + 5) * (2 * half - 8))
        by = sill - 1 - int(K.hash01(i, 11, salt + 9) * 3)
        bw = 3 + int(K.hash01(i, 13, salt + 11) * 5)
        K.rect(img, bx, by, bw, sill - by, C["rustd"])
        K.hline(img, bx, by, bw, C["glow"] if False else C["cream"])


def draw_pilaster(img, x: int, w: int, top: int, salt: int = 0) -> None:
    """附壁断柱：竖向石柱，左受光（bone/cream�? 右背光（rustd/ink），柱身�?10 px 一道石缝�?

    柱头是断的：顶部逐列�?hash 削掉 0..7 px（透明 = 露出远层暗夜），读作被砸断的附壁柱�?
    """
    for y in range(top, GROUND):
        # 柱身一整块：只用「比墙略暗的赭石�? 一条左受光线，不做网格纹（否则读成梯子�?
        K.rect(img, x, y, w, 1, C["clay"])
        K.vline(img, x + 1, y, 1, C["cream"])
        K.vline(img, x + w - 2, y, 1, C["rustd"])
        K.vline(img, x + w - 1, y, 1, C["rustd"])
    # 断头：逐列削顶 + 断口受光
    for i in range(w):
        cut = 1 + int(K.hash01(x + i, 3, salt) * 7)
        for j in range(cut):
            img[top + j, x + i] = (0, 0, 0, 0)
        K.dot(img, x + i, top + cut, C["bone"] if i < w // 2 else C["clay"])
    # 投影：光源在左上，所以柱身右侧墙上有一�?8 px 宽的落影
    K.rect(img, x + w, top + 2, 8, GROUND - top - 2, C["rust"])
    K.rect(img, x + w + 8, top + 6, 4, GROUND - top - 6, C["rustd"])
    # 柱础：外�?2 px + 苔压�?
    K.rect(img, x - 2, GROUND - 6, w + 4, 6, C["rustd"])
    K.hline(img, x - 2, GROUND - 6, w + 4, C["cream"])
    K.hline(img, x - 2, GROUND - 5, w + 4, C["clay"])
    for i in range(w + 4):
        if K.hash01(x + i, 7, salt + 5) < 0.55:
            K.dot(img, x - 2 + i, GROUND - 7, C["mossd"])
            if K.hash01(x + i, 11, salt + 9) < 0.30:
                K.dot(img, x - 2 + i, GROUND - 8, C["moss"])


def draw_throne(img, cx: int) -> None:
    """破碎王座：三级台�?+ 倾斜座面 + 断靠�?+ 断扶手，锈橙石材（左受光右背光）�?"""
    # 深一档的石材 + 受光边：比墙(ember)暗一档才读得出轮廓，但不能整块掉成黑�?
    # （首版亮成门板、次版暗成黑洞，都不可读�?
    face, lite = C["rust"], C["cream"]
    shade, dark = C["rustd"], C["ink"]
    # 1) 台基：三级台阶（外扩 42/36/30），顶缘受光
    for i, (y, half) in enumerate(((GROUND - 18, 34), (GROUND - 13, 29), (GROUND - 8, 24))):
        K.rect(img, cx - half, y, 2 * half, 5, dark)
        K.hline(img, cx - half, y, 2 * half, lite)
        K.hline(img, cx - half, y + 1, 2 * half, shade)
        K.vline(img, cx - half, y, 5, shade)
        K.vline(img, cx + half - 1, y, 5, dark)
    # 2) 座面：比靠背�?10 px，受光更亮（靠背暗、座面亮，才读作「有座面的椅子」）
    sx0, sx1 = cx - 27, cx + 27
    K.rect(img, sx0, GROUND - 28, sx1 - sx0, 9, C["clay"])
    K.hline(img, sx0, GROUND - 28, sx1 - sx0, lite)
    K.hline(img, sx0, GROUND - 27, sx1 - sx0, C["ember"])
    K.vline(img, sx0, GROUND - 28, 9, C["cream"])
    K.vline(img, sx1 - 1, GROUND - 28, 9, dark)
    K.rect(img, sx0, GROUND - 19, sx1 - sx0, 1, C["rustd"])
    # 2.1) 座腿：两条（座面下留出空档，剪影才不是一块板�?
    for lx in (cx - 19, cx + 12):
        K.rect(img, lx, GROUND - 19, 8, 13, face)
        K.vline(img, lx, GROUND - 19, 13, C["cream"])
        K.vline(img, lx + 7, GROUND - 19, 13, dark)
        K.rect(img, lx - 1, GROUND - 7, 10, 2, C["rustd"])
    # 3) 断靠背：34 宽，比座面窄；右上塌掉一块，竖向凿痕 + 中央三角纹样
    bx0, bx1 = cx - 17, cx + 17
    by0 = GROUND - 74
    for y in range(by0, GROUND - 28):
        K.rect(img, bx0, y, bx1 - bx0, 1, face)
        K.dot(img, bx0, y, C["cream"])
        K.dot(img, bx0 + 1, y, C["cream"] if y % 11 else face)
        K.dot(img, bx1 - 1, y, dark)
        K.dot(img, bx1 - 2, y, C["rustd"])
    for gx in (bx0 + 7, bx0 + 16, bx0 + 25):
        K.vline(img, gx, by0 + 5, GROUND - 28 - by0 - 8, C["rustd"])
    # 右上塌口
    for i in range(16):
        h = 16 - i
        K.rect(img, bx1 - 7 + i, by0, h, 3, (0, 0, 0), alpha=0)
    for i in range(7):
        K.rect(img, bx1 - 6 + i, by0 + 3, 4, 2, (0, 0, 0), alpha=0)
    # 断冠：左半残存高一级（两个尖）
    for i in range(9):
        K.rect(img, bx0 + i, by0 - (7 - i // 2), 9 - i, 1, face)
        K.dot(img, bx0 + i, by0 - (7 - i // 2), C["cream"])
    K.rect(img, bx0 + 2, by0 - 10, 3, 10, face)
    K.dot(img, bx0 + 3, by0 - 11, C["cream"])
    # 4) 两根侧柱：比靠背再高 6 px，断�?+ 柱头受光（这是「王座」而不是柜子的关键�?
    for px in (cx - 24, cx + 18):
        K.rect(img, px, GROUND - 80, 7, 52, face)
        K.vline(img, px, GROUND - 80, 52, C["cream"])
        K.vline(img, px + 6, GROUND - 80, 52, dark)
        for i in range(7):
            if K.hash01(px + i, 5, 347) < 0.5:
                K.dot(img, px + i, GROUND - 80 - 1, C["cream"])
        K.rect(img, px - 1, GROUND - 82, 9, 2, C["rust"])
    # 中央三角纹样（王座记号）
    for i in range(7):
        K.rect(img, cx - 3 + i, GROUND - 58 + i, 7 - 2 * i, 1, C["rustd"])
    # 5) 三级台基的接触阴�?+ 锈色碎屑 + 苔压�?
    K.rect(img, cx - 38, GROUND - 3, 76, 3, C["rustd"])
    K.rect(img, cx - 36, GROUND - 1, 72, 1, C["rust"])
    for i in range(18):
        x = cx - 40 + int(K.hash01(i, 3, 331) * 80)
        y = GROUND - 16 + int(K.hash01(i, 4, 337) * 14)
        K.dot(img, x, y, C["rust"] if i % 3 else dark)
    for x in range(cx - 42, cx + 42):
        if K.hash01(x, 5, 341) < 0.45:
            K.dot(img, x, GROUND - 17, C["mossd"])

def draw_banner(img, x: int, y: int, w: int, h: int) -> None:
    """垂落断旗：铁�?+ 布身 + 参差撕裂 + 竖折痕（旧布暗红，小面积 §5.11）�?"""
    # 铁杆：比布宽 4 px，两端各露出一截（布从杆下沿垂落，不能悬空�?
    K.hline(img, x - 4, y, w + 8, C["rustd"])
    K.hline(img, x - 4, y + 1, w + 8, C["rust"])
    K.dot(img, x - 5, y, C["rustd"])
    K.dot(img, x + w + 4, y, C["rustd"])
    # 布身：顶端贴杆，底端参差撕裂（每 4 px 一段不同缺口）
    for i in range(w):
        xx = x + i
        taper = max(0, 2 - abs(i - w // 2) // max(1, w // 4))
        end = y + 2 + h - int(K.hash01(i // 4, 0, 113) * 9) - taper
        for yy in range(y + 2, min(GROUND, end)):
            if i % 7 in (3, 4):
                c = C["rustd"]
            else:
                c = C["rust"]
            K.dot(img, xx, yy, c)
        # 布的下摆撕口：每列底端补一道暗边，读作布而不是贴�?
        K.dot(img, xx, min(GROUND - 1, end), C["rustd"])
        K.dot(img, xx, y + 2, C["clay"])
        K.dot(img, xx, y + 2, C["rust"])
    # 破口：右上缺一�?+ 中部裂缝
    for i in range(5):
        K.rect(img, x + w - 6 + i // 2, y + 3 + i, 5, 1, (0, 0, 0), alpha=0)
    for i in range(8):
        K.dot(img, x + w // 3 + i // 3, y + 12 + i, C["rustd"])


# ---------------------------------------------------------------- 近层


def build_near(lift_passes: int = 1) -> np.ndarray:
    img = K.new_layer()

    # 前景塌石台：顶缘 144..147（只比脚线高 1..4 px，压多了会打�?§5.2�?
    tops = np.zeros(W, dtype=int)
    for bx in range(0, W, 8):
        k = K.hash01(bx // 8, 7, 41)
        tops[bx:bx + 8] = GROUND - (1 + int(k ** 1.3 * 3))
    for x in range(W):
        t = int(tops[x])
        K.vline(img, x, t, GROUND - t, C["rustd"])
        K.dot(img, x, t, C["ember"] if K.hash01(x, t, 43) < 0.4 else C["clay"])
        K.dot(img, x, min(GROUND - 1, t + 1), C["rustd"])
    for bx in range(0, W, 8):
        K.vline(img, bx, int(tops[bx]) + 1, GROUND - int(tops[bx]) - 1, C["ink"])

    # 大块塌石：深石剪�?+ 锈橙受光顶面
    for i, (cx, rx, ry) in enumerate(((38, 17, 9), (140, 13, 7), (206, 15, 8), (300, 12, 7))):
        cy = GROUND + ry - 5
        T.blob(img, cx, cy, rx, ry, C["ink"], rim=C["steel"], salt=73 + i)
        for x in range(cx - rx, cx + rx + 1):
            d = (x - cx) / float(rx)
            if abs(d) >= 1.0:
                continue
            top = max(cy - int(round(ry * np.sqrt(1.0 - d * d))), GROUND - (1 + i % 3))
            if K.hash01(x, top, 79) < 0.35:
                K.dot(img, x, top, C["clay"])
            if K.hash01(x, top, 83) < 0.35:
                K.dot(img, x, top, C["mossd"])

    # 铁链：两段垂�?
    if DRAW_CHAINS:
        for cx0, span, sag, y0 in ((84, 34, 5, 118), (252, 28, 4, 124)):
            for i in range(span):
                x = (cx0 + i) % W
                y = y0 + int(round(sag * np.sin(np.pi * i / span))) + i // 6
                K.dot(img, x, y, C["steel"] if i % 4 < 2 else C["slate"])
                if i % 4 == 0:
                    K.dot(img, x, y + 1, C["ink"])

    # 苔帽与草�?
    for bx in range(0, W, 4):
        if K.hash01(bx // 4, 9, 53) < 0.5:
            for x in range(bx, min(W, bx + 3)):
                K.dot(img, x, int(tops[x]), C["mossd"])
                if K.hash01(x, int(tops[x]), 59) < 0.4:
                    K.dot(img, x, int(tops[x]) - 1, C["moss"])
    for bx in range(0, W, 16):
        if K.hash01(bx // 16, 11, 61) > 0.74:
            continue
        x = (bx + int(K.hash01(bx, 13, 67) * 12)) % W
        y = int(tops[x])
        for k in range(2 + int(K.hash01(x, 17, 71) * 4)):
            K.dot(img, x, y - 1 - k, C["moss"])

    # 碎石与骨白亮�?
    for i in range(10):
        x = int(K.hash01(i, 19, 73) * W)
        y = GROUND - 1 - int(K.hash01(i, 23, 79) * 4)
        w = 2 + int(K.hash01(i, 29, 83) * 4)
        K.rect(img, x, y, w, 1, C["clay"])
        K.rect(img, x, y + 1, w, 1, C["rustd"])
    for i in range(6):
        x = int(K.hash01(i, 31, 89) * W)
        y = GROUND - 2 - int(K.hash01(i, 37, 97) * 3)
        K.dot(img, x, y, C["bone"])

    # 最底一行（y=147）是一整条实心暗石，会�?§5.2 取样带均值拖�?0.01 左右�?
    # �?L1 同样处理：清掉这一行，让脚下的亮墙透出来（游戏里本来也被地板压住）�?
    # 近层墙脚同步提一档（与中层亮带同口径），只动锈橙族
    for _ in range(lift_passes):
        BW.remap_rows(img, GROUND - 12, GROUND, NEAR_LIFT)

    img[GROUND - 1, :, :] = 0
    img[GROUND:, :, :] = 0
    return K.enforce(img, cols(NEAR_PAL))


# ---------------------------------------------------------------- 输出

BUILDERS = {"far": build_far, "mid": build_mid, "near": build_near}


def over(fg, bg):
    out = bg.copy()
    m = fg[:, :, 3] == 255
    out[m] = fg[m]
    return out


def flat(img):
    base = np.zeros((H, W, 4), np.uint8)
    base[:, :, :] = (24, 20, 30, 255)
    return over(img, base)


def measure(name: str, img) -> dict:
    m, s = T.lum_stats(img)
    pal = T.palette_of(img)
    st = T.seam_stats(img)
    band = T.band_lum(img, BAND_TOP, GROUND)
    rgb = flat(img)
    sat = 0.0
    n = 0
    for y in range(H):
        for x in range(W):
            r, g, b = int(rgb[y, x, 0]), int(rgb[y, x, 1]), int(rgb[y, x, 2])
            if img[y, x, 3] == 0:
                continue
            sat += (max(r, g, b) - min(r, g, b)) / 255.0
            n += 1
    sat = sat / n if n else 0.0
    print(f"[bg-boss] layer={name} colors={len(pal)} L_mean={m:.4f} L_std={s:.4f} "
          f"sat={sat:.4f} band_L={band:.4f} seam={st['wrap']:.2f}/{st['limit']:.2f} seam_ok={st['ok']}")
    print("[bg-boss] palette=" + " ".join("#{:02x}{:02x}{:02x}".format(*c) for c in pal))
    return {"colors": len(pal), "sat": sat, "band": band, "seam_ok": st["ok"]}


def preview(layers, tag):
    PREV_DIR.mkdir(parents=True, exist_ok=True)
    stack = np.zeros((H, W, 4), np.uint8)
    stack[:, :, :] = (24, 20, 30, 255)
    for name in ("far", "mid", "near"):
        stack = over(layers[name], stack)
    for name, img in layers.items():
        Image.fromarray(flat(img), "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(
            PREV_DIR / f"bg_boss_{name}_320x180_x3.png")
    Image.fromarray(np.concatenate([stack, stack], axis=1), "RGBA").resize(
        (W * 6, H * 3), Image.NEAREST).save(PREV_DIR / f"{tag}_tiled_x3.png")
    out = PREV_DIR / f"{tag}_x3.png"
    Image.fromarray(stack, "RGBA").resize((W * 3, H * 3), Image.NEAREST).save(out)
    return out


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="生成 RK-020 Boss 三层背景 v2（锈橙遗迹内部）")
    ap.add_argument("--layer", default="all", choices=["all", "far", "mid", "near"])
    ap.add_argument("--preview", action="store_true")
    ap.add_argument("--no-write", action="store_true")
    args = ap.parse_args(argv)
    want = ["far", "mid", "near"] if args.layer == "all" else [args.layer]
    layers = {}
    bad = 0
    for name in want:
        img = BUILDERS[name]()
        layers[name] = img
        if not args.no_write:
            K.save(img, OUT_DIR / f"bg_boss_{name}_320x180.png")
        res = measure(name, img)
        if not res["seam_ok"]:
            bad += 1
    if "far" in layers and "mid" in layers and "near" in layers:
        comp = np.zeros((H, W, 4), np.uint8)
        comp[:, :, :] = (24, 20, 30, 255)
        for name in ("far", "mid", "near"):
            comp = over(layers[name], comp)
        band = T.band_lum(comp, BAND_TOP, GROUND)
        print(f"[bg-boss] composite band_L={band:.4f} (need >= 0.4645, target 0.478)")
        if band < 0.4645:
            bad += 1
    if args.preview:
        for n in ("far", "mid", "near"):
            if n not in layers:
                layers[n] = BUILDERS[n]()
        print(f"[bg-boss] preview {preview(layers, 'bg_boss_stack_320x180')}")
    return 1 if bad else 0


if __name__ == "__main__":
    raise SystemExit(main())
