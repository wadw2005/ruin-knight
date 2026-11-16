"""RK-020 背景生成附加工具（已入库：tools/bg_gen/，见 docs/tools.md §2.3）。

在 bg_kit 之上补：块状哈希噪声、按行密度抖动、椭圆石原语、验收指标
（明度统计 / 灰度带均值 / 色表 / 首尾接缝）。
"""

from __future__ import annotations

import numpy as np

from bg_kit import H, W, dot, hash01, rect


# ---------------------------------------------------------------- 抖动 / 噪声


def block_noise(h: int, w: int, bs: int, salt: int) -> np.ndarray:
    """bs×bs 块哈希噪声 (h,w)，同一块内取值相同；w 必须能被 bs 整除（保证平铺）。"""
    ys = (np.arange(h) // bs).astype(np.uint64)
    xs = (np.arange(w) // bs).astype(np.uint64)
    n = ((((xs[None, :] + np.uint64(0x9E37)) * np.uint64(73856093))
          ^ ((ys[:, None] + np.uint64(0x7F4A)) * np.uint64(19349663))
          ^ np.uint64(((salt + 1) * 83492791) & 0xFFFFFFFF)))
    n = (n ^ (n >> np.uint64(13))) * np.uint64(1274126177)
    return ((n ^ (n >> np.uint64(16))) & np.uint64(0xFFFF)).astype(np.float64) / 65536.0


def dither_rows(img, y0: int, y1: int, color, dens, salt: int, bs: int = 2,
                alpha: int = 255) -> None:
    """把 [y0,y1) 内按 bs 块哈希抖动写入 color；dens 可为常数或 f(y)->0..1。"""
    h = y1 - y0
    if h <= 0:
        return
    n = block_noise(h, W, bs, salt)
    if callable(dens):
        d = np.array([dens(y0 + j) for j in range(h)], dtype=np.float64)[:, None]
    else:
        d = np.full((h, 1), float(dens))
    m = n < d
    sub = img[y0:y1]
    sub[..., :3][m] = np.array(color, dtype=np.uint8)
    sub[..., 3][m] = alpha


def dither_box(img, x0: int, x1: int, y0: int, y1: int, color, dens, salt: int,
               bs: int = 2, alpha: int = 255) -> None:
    """矩形区域内的块抖动（相对坐标，x 环回裁剪）。"""
    if x1 <= x0 or y1 <= y0:
        return
    n = block_noise(y1 - y0, x1 - x0, bs, salt)
    if callable(dens):
        d = np.array([dens(y0 + j) for j in range(y1 - y0)], dtype=np.float64)[:, None]
    else:
        d = np.full((y1 - y0, 1), float(dens))
    m = n < d
    sub = img[y0:y1, x0:x1]
    sub[..., :3][m] = np.array(color, dtype=np.uint8)
    sub[..., 3][m] = alpha


def blob(img, cx: int, cy: int, rx: int, ry: int, fill, rim=None, shadow=None,
         salt: int = 0, moss=None) -> None:
    """椭圆石：fill 主体 + rim 左上受光 + shadow 右下压暗；x 方向环回。"""
    for dy in range(-ry, ry + 1):
        y = cy + dy
        if not (0 <= y < H):
            continue
        t = dy / float(max(ry, 1))
        hw = int(round(rx * np.sqrt(max(0.0, 1.0 - t * t))))
        if hw <= 0:
            continue
        rect(img, cx - hw, y, 2 * hw, 1, fill)
        if rim is not None:
            rect(img, cx - hw, y, 2, 1, rim)
        if shadow is not None:
            rect(img, cx + hw - 2, y, 2, 1, shadow)
    if rim is not None and ry > 1:
        rect(img, cx - rx // 2, cy - ry, max(1, rx), 1, rim)
    if moss is not None:
        for x in range(cx - rx + 2, cx + rx - 2):
            if hash01(x, cy - ry, salt) < 0.45:
                dot(img, x, cy - ry + int(hash01(x, cy, salt + 1) * 2), moss)


# ---------------------------------------------------------------- 验收指标


def to_lum(rgb) -> np.ndarray:
    f = np.asarray(rgb, dtype=np.float64) / 255.0
    return 0.2126 * f[..., 0] + 0.7152 * f[..., 1] + 0.0722 * f[..., 2]


def lum_stats(img) -> tuple[float, float]:
    """不透明像素的明度均值 / 标准差（0..1）。"""
    m = img[:, :, 3] == 255
    lum = to_lum(img[:, :, :3])[m]
    return float(lum.mean()), float(lum.std())


def band_lum(img, y0: int, y1: int) -> float:
    sub = img[y0:y1]
    m = sub[:, :, 3] == 255
    if not m.any():
        return 0.0
    return float(to_lum(sub[:, :, :3])[m].mean())


def palette_of(img) -> list:
    m = img[:, :, 3] == 255
    return [tuple(int(v) for v in c) for c in np.unique(img[:, :, :3][m], axis=0)]


BAYER4 = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]],
                    dtype=np.float64) / 16.0
BAYER8 = np.array([
    [0, 32, 8, 40, 2, 34, 10, 42],
    [48, 16, 56, 24, 50, 18, 58, 26],
    [12, 44, 4, 36, 14, 46, 6, 38],
    [60, 28, 52, 20, 62, 30, 54, 22],
    [3, 35, 11, 43, 1, 33, 9, 41],
    [51, 19, 59, 27, 49, 17, 57, 25],
    [15, 47, 7, 39, 13, 45, 5, 37],
    [63, 31, 55, 23, 61, 29, 53, 21],
], dtype=np.float64) / 64.0


def bayer(h: int, w: int, n: int = 4) -> np.ndarray:
    """有序 Bayer 阈值矩阵平铺；n 必须整除 320（平铺后图案仍周期）。"""
    m = BAYER4 if n == 4 else BAYER8
    return np.tile(m, (h // n + 1, w // n + 1))[:h, :w]


def shade(img, y0: int, y1: int, color, dens, n: int = 4) -> None:
    """有序抖动填充：dens 为常数或 f(yy, xx)->0..1（相对坐标，yy 从 0 起）。"""
    h = y1 - y0
    if h <= 0:
        return
    t = bayer(h, W, n)
    if callable(dens):
        yy = np.arange(h, dtype=np.float64)[:, None]
        xx = np.arange(W, dtype=np.float64)[None, :]
        d = dens(yy, xx)
    else:
        d = float(dens)
    m = t < d
    sub = img[y0:y1]
    sub[..., :3][m] = np.array(color, dtype=np.uint8)
    sub[..., 3][m] = 255


BAND_TOP = 116   # §5.2 取样带起点；雾顶毛边只能做在它之上


def fade_top(img, tops, rows: int = 6, salt: int = 401, y_max: int = BAND_TOP) -> None:
    """把每列顶部 rows 行按深度递增的概率清成透明，打散雾顶的硬横线。

    只在 y < y_max 处清空：取样带 y116..148 必须有亮雾覆盖，清掉会露出深色
    远层，把合成图带内明度拉到 0.46 以下。
    """
    for x in range(W):
        y0 = int(tops[x])
        for k in range(rows):
            p = (k + 0.5) / float(rows)
            y = y0 + k
            if 0 <= y < min(H, y_max) and hash01(x, y, salt) > p:
                dot(img, x, y, (0, 0, 0), alpha=0)


def seam_stats(img) -> dict:
    """首尾接缝：第 319 列对第 0 列的平均色差，对照内部相邻列色差的 p95。

    口径：先按列求「相邻列平均色差」（只统计两列都不透明的行），得到内部列差
    分布，取 p95 作为本层的抖动噪声水平；真实接缝（内容错位）会明显超过它。
    判据 wrap <= max(2.0, p95)。

    早期用逐像素 p99，但背景全为 2×2/4×4 有序抖动，逐像素 p99 被抖动撑到
    60..108，判据退化（任何接缝都能过），故废弃。GDScript 验收场景同口径。
    """
    a = img[:, :, :3].astype(np.float64)
    al = img[:, :, 3]
    d = np.abs(np.diff(a, axis=1)).mean(axis=2)
    both = (al[:, :-1] == 255) & (al[:, 1:] == 255)
    cols = []
    for x in range(d.shape[1]):
        m = both[:, x]
        if m.any():
            cols.append(float(d[m, x].mean()))
    cols.sort()
    p95 = cols[int(round((len(cols) - 1) * 0.95))] if cols else 0.0
    wrap_col = np.abs(a[:, -1] - a[:, 0]).mean(axis=1)
    wrap_both = (al[:, -1] == 255) & (al[:, 0] == 255)
    wrap = float(wrap_col[wrap_both].mean()) if wrap_both.any() else 0.0
    limit = max(2.0, p95)
    return {"p95": p95, "wrap": wrap, "limit": limit, "ok": wrap <= limit}

# ---------------------------------------------------------------- 断旗旗杆 + 柱础（L1 定稿参数，L2/Boss 沿用）


_PLINTH_HEIGHTS = [5, 6, 7, 7, 6, 7, 7, 7, 6, 7, 6, 5, 3, 2, 3]  # 15 列，右端两列塌成崩角


def flag_pole(img, cx: int, cloth_bottom: int, ground: int, slate, steel, navy,
              ink, mossd, moss=None, stub_rows: int = 0) -> None:
    """在断旗正下方补一根长方形旗杆 + 破碎柱础（同一层 → 与断旗同步滚动）。

    参数（2026-11-14 用户确认的定稿体量）：
    - 杆身 7 px：左缘 slate 受光、中间 5 列 steel、右缘 navy 背光；
    - 柱础 15 px 宽、顶缘锯齿 5..7 px 高，底行落在 ground-1（地板上缘）；
    - 遗迹细节：杆身右缘两处剥蚀缺口 + 左上角缺 1 px（一律从原像素复原，
      不可用 alpha=0，否则捅穿到远层）、杆身斜裂纹、柱础裂缝、柱础右端崩角、
      右侧崩落碎石 4 px + 地面蹭痕、柱础左缘与顶缘苔藓。

    颜色全部由调用方传入（取该层既有色板），不新增颜色。
    """
    orig = img.copy()
    bottom = ground - 1
    px = cx - 3
    pole_bottom = bottom - 6
    plinth_x0 = cx - 7

    def put(x: int, y: int, color) -> None:
        if 0 <= x < W and 0 <= y < H:
            img[y, x] = [color[0], color[1], color[2], 255]

    # 1) 杆身
    for y in range(cloth_bottom + 1, pole_bottom + 1):
        put(px, y, slate)
        for k in range(1, 6):
            put(px + k, y, steel)
        put(px + 6, y, navy)

    # 1.5) 上段补杆（可选，stub_rows>0）：布底以上几行只补**透明处**——
    #      杆在布后面，布身的实心像素不能盖（用户 2026-11-14 手改把 L1 旗杆
    #      向上接满 7 px，正是「只填透空洞」的效果，m03491 全部采纳）
    for y in range(cloth_bottom - stub_rows + 1, cloth_bottom + 1):
        for k in range(1, 6):
            if 0 <= px + k < W and 0 <= y < H and img[y, px + k, 3] == 0:
                put(px + k, y, steel)
        if 0 <= px + 6 < W and 0 <= y < H and img[y, px + 6, 3] == 0:
            put(px + 6, y, navy)

    # 2) 剥蚀缺口（复原原像素）
    for y in (cloth_bottom + 10, cloth_bottom + 11):
        img[y, px + 6] = orig[y, px + 6]
    for x in (px + 5, px + 6):
        img[cloth_bottom + 5, x] = orig[cloth_bottom + 5, x]

    # 3) 杆身斜裂纹
    put(px + 4, cloth_bottom + 18, ink)
    put(px + 3, cloth_bottom + 19, ink)
    put(px + 3, cloth_bottom + 20, ink)

    # 4) 柱础：锯齿顶缘；顶行 steel、底行 ink 接触阴影、其余 navy
    for i, h in enumerate(_PLINTH_HEIGHTS):
        x = plinth_x0 + i
        top = bottom - h + 1
        for y in range(top, bottom + 1):
            c = steel if y == top else (ink if y == bottom else navy)
            put(x, y, c)
        if i < 2:
            put(x, top + 1, steel)

    # 5) 柱础裂缝
    put(plinth_x0 + 8, bottom - _PLINTH_HEIGHTS[8] + 1, ink)
    put(plinth_x0 + 7, bottom - _PLINTH_HEIGHTS[8] + 2, ink)
    put(plinth_x0 + 7, bottom - _PLINTH_HEIGHTS[8] + 3, ink)

    # 6) 右侧崩落碎石（与柱础留 2 px 缝）
    for dx in range(4):
        put(cx + 9 + dx, bottom - 1, steel if dx < 3 else navy)
        put(cx + 9 + dx, bottom, ink)
    put(cx + 8, bottom, ink)

    # 7) 苔藓（左缘 + 顶缘）
    put(plinth_x0, bottom, mossd)
    put(plinth_x0 + 1, bottom, mossd)
    put(plinth_x0 + 2, bottom, moss if moss is not None else mossd)
    put(plinth_x0 + 1, bottom - 1, mossd)
    put(plinth_x0 + 3, bottom, moss if moss is not None else mossd)
    put(plinth_x0 + 3, bottom - _PLINTH_HEIGHTS[3] + 1, mossd)
    put(plinth_x0 + 4, bottom - _PLINTH_HEIGHTS[4] + 1, moss if moss is not None else mossd)
