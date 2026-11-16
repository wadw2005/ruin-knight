"""RK-020 背景程序化工具库（已入库：tools/bg_gen/，见 docs/tools.md §2.3）。

只做通用原语：整数哈希、块抖动、环回绘制、最近色量化、RK-018 瓦片装载、
地板/地面拼装。场景构图在 gen_<scene>.py 里。
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))
from pixelize import load_rgba  # noqa: E402

W, H = 320, 180
TILE_DIR = ROOT / "assets" / "tiles" / "temple"

# Endesga32 子集（背景只会用到这些键）
C = {
    "ink": (0x26, 0x2B, 0x44),
    "navy": (0x3A, 0x44, 0x66),
    "steel": (0x5A, 0x69, 0x88),
    "slate": (0x8B, 0x9B, 0xB4),
    "rustd": (0x3E, 0x27, 0x31),
    "rust": (0x73, 0x3E, 0x39),
    "clay": (0xB8, 0x6F, 0x50),
    "ember": (0xD7, 0x76, 0x43),
    "bone": (0xEA, 0xD4, 0xAA),
    "cream": (0xE8, 0xB7, 0x96),
    "mossd": (0x26, 0x5C, 0x42),
    "moss": (0x3E, 0x89, 0x48),
    "mossl": (0x63, 0xC7, 0x4D),
    "blue": (0x12, 0x4E, 0x89),
    "wine": (0xA2, 0x26, 0x33),
    "orange": (0xF7, 0x76, 0x22),
}


# ---------------------------------------------------------------- 基础原语


def hash01(x: int, y: int, salt: int = 0) -> float:
    """整数哈希 -> [0,1)；不依赖 random，保证可复现。"""
    n = ((int(x) + 0x9E37) * 73856093) ^ ((int(y) + 0x7F4A) * 19349663) ^ ((salt + 1) * 83492791)
    n &= 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65536.0


def new_layer(fill=None) -> np.ndarray:
    """全透明 RGBA 画布；给 fill 则整张不透明填色。"""
    img = np.zeros((H, W, 4), np.uint8)
    if fill is not None:
        img[:, :, :3] = fill
        img[:, :, 3] = 255
    return img


def rect(img, x, y, w, h, color, alpha: int = 255) -> None:
    """画实心矩形；x 方向按 320 环回（保证左右平铺一致）。"""
    y0, y1 = max(0, int(y)), min(H, int(y) + int(h))
    if y0 >= y1 or w <= 0 or h <= 0:
        return
    xs = np.arange(int(x), int(x) + int(w)) % W
    img[y0:y1, xs, :3] = color
    img[y0:y1, xs, 3] = alpha


def dot(img, x, y, color, alpha: int = 255) -> None:
    """画单点；越界忽略，x 环回。"""
    if 0 <= int(y) < H:
        xi = int(x) % W
        img[int(y), xi, :3] = color
        img[int(y), xi, 3] = alpha


def hline(img, x, y, w, color) -> None:
    rect(img, x, y, w, 1, color)


def vline(img, x, y, h, color) -> None:
    rect(img, x, y, 1, h, color)


def quantize(rgb: np.ndarray, colors) -> np.ndarray:
    """最近色量化；距离用 int32 累加（int16 会溢出）。"""
    pal = np.array(colors, dtype=np.int32)
    src = np.asarray(rgb, dtype=np.int32)[..., :3]
    d = ((src[..., None, :] - pal) ** 2).sum(axis=-1)
    return pal[d.argmin(axis=-1)].astype(np.uint8)


def enforce(img, colors) -> np.ndarray:
    """整层收尾：alpha 二值化 + 整张量化到该层色板。"""
    out = img.copy()
    out[:, :, 3] = np.where(out[:, :, 3] > 0, 255, 0).astype(np.uint8)
    m = out[:, :, 3] == 255
    out[m, :3] = quantize(out[:, :, :3][m][None, :, :], colors)[0]
    return out


def save(img, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(img, "RGBA").save(path)


# ---------------------------------------------------------------- RK-018 瓦片


_TILE_CACHE: dict[str, np.ndarray] = {}


def tile(name: str) -> np.ndarray:
    """读 assets/tiles/temple/<name>_16x16.png，返回 (16,16,4) uint8。"""
    if name not in _TILE_CACHE:
        _TILE_CACHE[name] = load_rgba(TILE_DIR / f"{name}_16x16.png")
    return _TILE_CACHE[name]


def recolor(t: np.ndarray, mapping: dict) -> np.ndarray:
    """瓦片里指定颜色换掉（如把苔绿换成锈色，避免暖色场景出冷斑）。"""
    out = t.copy()
    for src, dst in mapping.items():
        m = np.all(out[:, :, :3] == np.array(src, np.uint8), axis=-1)
        out[m, :3] = dst
    return out


# ---------------------------------------------------------------- 地板 / 地面

FLOOR_TOP = 116          # 地板带顶行（中层自该行起满幅不透明）
SEAM_Y = 132             # 远排/近排之间的 1 px 行缝
EDGE_Y = 147             # 地板带最后一行（近边线）
GROUND_TOP = 148         # 脚下地面起点（与脚线一致）
COURSE_A = (117, 15)     # 远排：16 px 石板，15 行
COURSE_B = (133, 14)     # 近排：32 px 石板，14 行

# 逐行纵深档位：(上界 t, 该行允许色)；近排最亮档含骨白，是抬灰度带的主力
TIERS = (
    (0.22, ("rustd", "rust", "clay")),
    (0.45, ("rustd", "rust", "clay", "ember")),
    (9.00, ("rust", "clay", "ember", "bone")),
)


def floor_tier(y: int) -> list:
    """第 y 行允许的色（按纵深三档）。"""
    t = (y - FLOOR_TOP) / float(EDGE_Y - FLOOR_TOP)
    for lim, names in TIERS:
        if t < lim:
            return [C[n] for n in names]
    return [C[n] for n in TIERS[-1][1]]


COURSE_TIERS = {
    "a": ("rustd", "rust", "clay"),
    "b": ("rust", "clay", "ember", "bone"),
}

# (y0, y1 不含, 色档名)：可视需要把一排再拆成上下两档
FLOOR_BANDS = [(117, 132, "a"), (133, 147, "b")]


def dither_to(img, y0: int, y1: int, src, dst, p: float, salt: int = 0) -> None:
    """把 [y0,y1) 内的 src 色按 2x2 块哈希抖动替换成 dst（降对比用）。"""
    block = img[y0:y1, :, :3]
    hit = (block == np.array(src, dtype=np.uint8)).all(axis=2)
    for y in range(0, block.shape[0], 2):
        for x in range(0, K_W(block), 2):
            if hit[y, x] and hash01(x // 2, (y0 + y) // 2, salt) < p:
                block[y:y + 2, x:x + 2] = np.array(dst, dtype=np.uint8)
    img[y0:y1, :, :3] = block


def K_W(arr) -> int:
    return arr.shape[1]


def build_floor(
    img,
    tiles=("temple_floor_top_a", "temple_floor_top_b"),
    salt: int = 331,
    moss_to=None,
    bands=None,
    tiers=None,
) -> None:
    """按 HANDOFF §3.3 拼地板：远排 16 px、近排 32 px，逐行量化到纵深档。"""
    ta, tb = tile(tiles[0]), tile(tiles[1])
    if moss_to is not None:
        swap = {(0x3E, 0x89, 0x48): moss_to}
        ta, tb = recolor(ta, swap), recolor(tb, swap)

    y0, rows = COURSE_A
    for i in range(W // 16):
        t = ta if hash01(i, 1, salt) < 0.5 else tb
        img[y0:y0 + rows, i * 16:(i + 1) * 16, :3] = t[:rows, :, :3]

    y1, rows2 = COURSE_B
    for i in range(W // 32):
        t = ta if hash01(i, 2, salt) < 0.5 else tb
        t2 = np.repeat(t, 2, axis=1)
        img[y1:y1 + rows2, i * 32:(i + 1) * 32, :3] = t2[:rows2, :, :3]

    # 分档量化：整段一个色档，保留瓦片内部结构（逐行量化会把石块打碎）
    table = dict(COURSE_TIERS)
    table.update(tiers or {})
    for y0, y1, name in (bands or FLOOR_BANDS):
        img[y0:y1, :, :3] = quantize(img[y0:y1, :, :3], [C[n] for n in table[name]])
    img[FLOOR_TOP:EDGE_Y + 1, :, 3] = 255

    hline(img, 0, FLOOR_TOP, W, C["rust"])   # 远边线
    hline(img, 0, SEAM_Y, W, C["rustd"])     # 行缝
    hline(img, 0, EDGE_Y, W, C["rust"])      # 近边线


def build_ground(img, top_row="clay", bend_row="rust") -> None:
    """脚下地面：fill_stone 铺满后压暗一档，两行接缝提示留给 tilemap。"""
    fs = tile("temple_fill_stone")
    band = fs[np.arange(H - GROUND_TOP) % 16]
    band = np.tile(band, (W // 16 + 1, 1))[:, :W]
    img[GROUND_TOP:H, :, :3] = band[:, :, :3]
    img[GROUND_TOP:H, :, 3] = 255

    sub = quantize(img[GROUND_TOP:H, :, :3], [C["clay"], C["rust"], C["rustd"]])
    for src, dst in ((C["clay"], C["rust"]), (C["rust"], C["rustd"])):
        sub[np.all(sub == np.array(src, np.uint8), axis=-1)] = dst
    img[GROUND_TOP:H, :, :3] = sub
    img[GROUND_TOP:H, :, 3] = 255

    hline(img, 0, GROUND_TOP, W, C[top_row])
    hline(img, 0, GROUND_TOP + 1, W, C[bend_row])


def light_pools(img, centers, cy=131, rx=54, ry=15, top=FLOOR_TOP + 1, salt=917,
                dens0=0.10, dens1=0.45, bone_at=0.55) -> None:
    """拱窗光池：2x2 块抖动，中心用骨白、边缘用陶土。"""
    for by in range(top, EDGE_Y + 1, 2):
        for bx in range(0, W, 2):
            cx = bx + 1
            fall = 0.0
            for c in centers:
                dx = abs(cx - c)
                dx = min(dx, W - dx)
                dy = by + 1 - cy
                val = 1.0 - (dx / rx) ** 2 - (dy / ry) ** 2
                fall = max(fall, val)
            if fall <= 0.0:
                continue
            dens = dens0 + dens1 * fall
            if hash01(bx // 2, by // 2, salt) < dens:
                col = C["bone"] if fall > bone_at else C["clay"]
                img[by:by + 2, bx:bx + 2, :3] = col


# ---------------------------------------------------------------- 石构件


def brick_wall(
    img,
    x: int,
    y: int,
    w: int,
    h: int,
    base,
    mortar,
    bh: int = 8,
    bw: int = 40,
    hi=None,
    hi_frac: float = 0.0,
    salt: int = 0,
    jag: int = 0,
) -> None:
    """错缝砖墙；hi 为亮砖色，hi_frac 控制亮砖比例，jag 让下沿碎掉。"""
    rect(img, x, y, w, h, base)
    half = bw // 2
    rows = h // bh + 1
    for r in range(rows):
        yy = y + r * bh
        if yy >= y + h:
            break
        off = half if r % 2 else 0
        for bx in range(-bw, w + bw, bw):
            xx = x + bx + off
            rect(img, xx, yy, bw, bh, base)
            hline(img, xx, yy, bw, mortar)
            vline(img, xx, yy, bh, mortar)
            if hi is not None and hash01((bx + off) // bw, r, salt) < hi_frac:
                rect(img, xx + 1, yy + 1, bw - 2, bh - 1, hi)
    if jag:
        for bx in range(x, x + w, 8):
            cut = int(hash01(bx, y, salt + 7) * jag)
            if cut:
                rect(img, bx, y + h - cut, 8, cut, C["ink"])


def arch(img, cx: int, sill: int, top: int, half_w: int, inner, rim, slit=None,
         thick: int = 1) -> None:
    """券洞：实心 1 px 券边（按掩膜求边界，避免半径跳变处断线）。"""
    r = half_w
    h_box = sill - top + 1
    w_box = 2 * r + 3
    mask = np.zeros((h_box, w_box), dtype=bool)
    for yy in range(h_box):
        y = top + yy
        if y < top + r:
            dy = (top + r) - y
            hw = int(round(r * np.sqrt(max(0.0, 1.0 - (dy / r) ** 2))))
        else:
            hw = r
        mask[yy, (r + 1) - hw:(r + 1) + hw + 1] = True
    dil = mask.copy()
    for _ in range(thick):
        d = dil.copy()
        d[1:, :] |= dil[:-1, :]
        d[:-1, :] |= dil[1:, :]
        d[:, 1:] |= dil[:, :-1]
        d[:, :-1] |= dil[:, 1:]
        dil = d
    ring = dil & ~mask
    x0 = cx - r - 1
    sub = img[top:top + h_box, x0:x0 + w_box, :3]
    sub[mask] = np.array(inner, dtype=np.uint8)
    if rim is not None:
        sub[ring] = np.array(rim, dtype=np.uint8)
    img[top:top + h_box, x0:x0 + w_box, :3] = sub
    if slit is not None:
        vline(img, cx + r - 5, top + r, sill - (top + r) + 1, slit)


def stone_column(img, x: int, y: int, w: int, h: int, base, lite, dark, salt: int = 0) -> None:
    """断柱：错缝石段 + 2 px 左受光 + 2 px 右背光 + 碎顶 + 柱基。

    石段高 9 px，接缝只画在柱子内部（不横穿整根，避免读成栏杆）。
    """
    rect(img, x, y, w, h, base)
    vline(img, x, y, h, lite)
    vline(img, x + 1, y + 3, h - 3, lite)
    vline(img, x + w - 1, y, h, dark)
    vline(img, x + w - 2, y + 2, h - 2, dark)

    step = 9
    for i, yy in enumerate(range(y + step, y + h - 4, step)):
        off = 2 if i % 2 else 0
        hline(img, x + off, yy, w - off - 1, dark)
    # 石段内的浅色受光块
    for i, yy in enumerate(range(y + step + 1, y + h - 4, step)):
        lx = x + 2 + (i * 5) % max(1, w - 6)
        rect(img, lx, yy, 3, 2, lite)

    # 碎顶：锯齿缺口
    for i in range(w):
        cut = int(hash01(x + i, y, salt) * 3)
        if cut:
            rect(img, x + i, y, 1, cut, (0, 0, 0), alpha=0)
    if w > 8:
        for i in range(0, w, 7):
            if hash01(x + i, y, salt + 3) < 0.6:
                rect(img, x + i, y + 1, 3, 2, lite)


def debris(img, xs, y: int, colors, salt: int = 0, span: int = 10) -> None:
    """地面碎屑：块状小石，沿 x 撒。"""
    for i, x in enumerate(xs):
        w = 2 + int(hash01(x, y, salt) * span)
        h = 1 + int(hash01(x, y, salt + 1) * 3)
        col = colors[int(hash01(x, y, salt + 2) * len(colors)) % len(colors)]
        rect(img, x, y - h, w, h, col)