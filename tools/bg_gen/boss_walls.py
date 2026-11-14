"""RK-020 Boss 锈王座厅 专属砖石瓦片模块（16×16 单元，程序化 0 gen）。

用户 2026-11-14 裁定（m01224）：Boss 房独立一套「遗迹内部」场景，主题为锈橙
（style-bible §2.2 主调 D 锈橙 #d77643），含破碎王座与残檐断壁；不复用 L2
亮石墙语言。瓦片集只作中间件，最终仍拼成单张 320×180 可平铺 PNG（§1.13）。

石块比 L2 墙更大（brick_h 默认 16，L2 是 8）：Boss 是室内近景，8 px 砖在 320 宽
里会读成密网纹；16 px 皮 + 32 px 错缝才读作「巨石砌体」。

变体按 16×16 单元用 hash01 抽；首末两列单元强制 plain（接缝处不允许随机差异），
最右一列并入砖面（理由见 wall_tiles.py）。

变体：plain / stain / chip / crack / hole（alpha=0 露远层，只在 y<hole_y_max）/
moss_patch / moss_drip。
"""

from __future__ import annotations

import numpy as np

import bg_kit as K

W, H = K.W, K.H
TILE = 16


def _put(img, x: int, y: int, col) -> None:
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = (col[0], col[1], col[2], 255)


def _clear(img, x: int, y: int) -> None:
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = (0, 0, 0, 0)


def paint_bricks(img, y0: int, y1: int, face, shade, joint, glow, salt: int = 0,
                 shade_frac: float = 0.16, lit_frac: float = 0.10,
                 brick_h: int = 16) -> None:
    """整幅巨石砌体：face 主石面、shade 暗石面、joint 灰缝（1 px）；顺砌错缝半块。"""
    for y in range(y0, y1):
        course = (y - y0) // brick_h
        in_joint = ((y - y0) % brick_h) == brick_h - 1
        for x in range(W):
            if in_joint:
                _put(img, x, y, joint)
                continue
            off = (TILE if course % 2 else 0)
            if (x + off) % (TILE * 2) == TILE * 2 - 1:
                _put(img, x, y, face if x == W - 1 else shade)
                continue
            bid = (x + off) // (TILE * 2) + course * 5
            h = K.hash01(bid, course, salt + 11)
            _put(img, x, y, shade if h < shade_frac else face)
            if (y - y0) % brick_h == 0 and K.hash01(bid, course, salt + 13) < lit_frac:
                _put(img, x, y, glow)


def paint_masonry(img, y0: int, y1: int, tones, joint, salt: int = 0,
                  bh: int = 16, bw: int = 32) -> None:
    """整幅砌体：明度由高度与到边缘的距离决定（上暗下亮 = 火盆在地面），

    同一条带上相邻石块只差一档色阶，所以读作「被火光照到的石墙」，而不是伪装迷彩。
    灰缝 1 px（横向每 bh、纵向每 bw，隔皮错开半块）。
    """
    tones = list(tones)
    n = len(tones)

    def base_tone(y: int, x: int) -> int:
        if y < 56:
            b = 0
        elif y < 80:
            b = 1
        elif y < 104:
            b = 2
        elif y < 116:
            b = 3
        else:
            b = 3
        d = min(x, W - 1 - x)
        if d < 40 and y >= 56:
            b -= 1
        return max(0, min(b, n - 2))

    for y in range(y0, y1):
        r = (y - y0) // bh
        off = (bw // 2) if (r % 2) else 0
        in_joint = ((y - y0) % bh) == bh - 1
        for x in range(W):
            if in_joint or ((x + off) % bw) == 0:
                _put(img, x, y, joint)
                continue
            bx = ((x + off) // bw)
            b = base_tone(y, x)
            if min(x, W - 1 - x) < 40:
                # 接缝安全：靠近首末两列的砌块不抖色阶，两侧才会完全对上
                _put(img, x, y, tones[b])
                continue
            h = K.hash01(bx, r, salt)
            k = b
            if h < 0.22:
                k = b + 1
            elif h < 0.34:
                k = max(0, b - 1)
            _put(img, x, y, tones[min(k, n - 1)])

def remap_rows(img, y0: int, y1: int, mapping) -> None:
    """按行整体换色阶（保持砌体纹理不变）：用于「上暗下亮」的竖向明度梯。"""
    for y in range(max(0, y0), min(H, y1)):
        for x in range(W):
            if img[y, x, 3] == 0:
                continue
            key = (int(img[y, x, 0]), int(img[y, x, 1]), int(img[y, x, 2]))
            if key in mapping:
                _put(img, x, y, mapping[key])

def _variant(r: int, c: int, salt: int, moss_p: float, cols: int, rows: int,
             hole_ok: bool) -> str:
    if c == 0 or c == cols - 1:
        return "plain"
    moss_ok = r >= rows * 0.45
    h = K.hash01(c, r, salt + 31)
    if moss_ok and h < moss_p * 0.5:
        return "moss_patch"
    if moss_ok and h < moss_p * 0.8:
        return "moss_drip"
    h2 = K.hash01(c, r, salt + 37)
    if hole_ok and h2 < 0.020:
        return "hole"
    if h2 < 0.055:
        return "crack"
    if h2 < 0.095:
        return "chip"
    if h2 < 0.135:
        return "stain"
    return "plain"


def damage(img, y0: int, y1: int, face, shade, joint, deep, lite, mossd, moss,
           glow, salt: int = 0, moss_p: float = 0.30, hole_y_max: int = 100,
           brick_h: int = 16) -> None:
    rows = max(0, (y1 - y0) // TILE)
    cols = W // TILE
    for r in range(rows):
        cy0 = y0 + r * TILE
        hole_ok = cy0 + TILE <= hole_y_max
        for c in range(cols):
            v = _variant(r, c, salt, moss_p, cols, rows, hole_ok)
            y = cy0
            x = c * TILE
            if v == "plain":
                continue
            if v == "stain":
                cy = y + brick_h - 1 + brick_h * int(K.hash01(c, r, salt + 41) * 1.2)
                for i in range(1 + int(K.hash01(c, r, salt + 43) * 3)):
                    xx = x + 1 + int(K.hash01(c, r, salt + 47 + i) * 14)
                    _put(img, xx, cy, deep)
            elif v == "chip":
                left = K.hash01(c, r, salt + 53) < 0.5
                cx = x if left else x + TILE - 5
                cy = y + brick_h * int(K.hash01(c, r, salt + 57) * 1.1)
                for j in range(4):
                    for i in range(5 - j):
                        _put(img, cx + (i if left else 4 - i), cy + j, deep)
                _put(img, cx + (0 if left else 4), cy, lite)
                _put(img, cx + (0 if left else 4), cy + 1, lite)
            elif v == "crack":
                cx = x + 3 + int(K.hash01(c, r, salt + 59) * 9)
                cy = y + (brick_h - 1 if K.hash01(c, r, salt + 63) < 0.5 else brick_h + 3)
                n = 4 + int(K.hash01(c, r, salt + 61) * 5)
                for i in range(n):
                    _put(img, cx, cy + i, deep)
                    if i % 2 == 1:
                        _put(img, cx + 1, cy + i, shade)
            elif v == "hole":
                by = y + brick_h * int(K.hash01(c, r, salt + 71) * 0.8)
                bx = x + 2 + int(K.hash01(c, r, salt + 73) * 3)
                hw = 6 + int(K.hash01(c, r, salt + 79) * 5)
                hh = 5 + int(K.hash01(c, r, salt + 83) * 5)
                for j in range(hh):
                    for i in range(hw):
                        _clear(img, bx + i, by + j)
                for i in range(hw):
                    _put(img, bx + i, by - 1, lite)
                    _put(img, bx + i, by + hh, lite if K.hash01(i, hh, salt + 89) < 0.5 else glow)
            elif v == "moss_patch":
                cy = y + brick_h - 1 + brick_h * int(K.hash01(c, r, salt + 97) * 1.2)
                w = 5 + int(K.hash01(c, r, salt + 101) * 6)
                x0 = x + 1 + int(K.hash01(c, r, salt + 103) * (TILE - 1 - w))
                for i in range(w):
                    xx = x0 + i
                    edge = i == 0 or i == w - 1
                    _put(img, xx, cy, mossd if edge else moss)
                    _put(img, xx, cy - 1, mossd if K.hash01(xx, cy, salt + 107) < 0.6 else moss)
                    if K.hash01(xx, cy, salt + 109) < 0.45:
                        _put(img, xx, cy - 2, mossd)
            elif v == "moss_drip":
                cy = y + brick_h - 1 + brick_h * int(K.hash01(c, r, salt + 113) * 0.6)
                n = 2 + int(K.hash01(c, r, salt + 127) * 4)
                cx = x + 2 + int(K.hash01(c, r, salt + 131) * (TILE - 4))
                for i in range(n):
                    _put(img, cx, cy + i, mossd)
                    if K.hash01(cx, cy + i, salt + 137) < 0.5:
                        _put(img, cx + 1, cy + i, moss)


def tile_wall(img, y0: int, y1: int, face, shade, joint, deep, lite, mossd, moss,
              glow, salt: int = 0, moss_p: float = 0.30, shade_frac: float = 0.16,
              lit_frac: float = 0.10, hole_y_max: int = 100, brick_h: int = 16) -> None:
    paint_bricks(img, y0, y1, face, shade, joint, glow, salt=salt,
                 shade_frac=shade_frac, lit_frac=lit_frac, brick_h=brick_h)
    damage(img, y0, y1, face, shade, joint, deep, lite, mossd, moss, glow,
           salt=salt, moss_p=moss_p, hole_y_max=hole_y_max, brick_h=brick_h)


def stone_top(tops, base: int = 44, step: int = 8, salt: int = 0, cols: int = 20) -> np.ndarray:
    """断壁轮廓：每 16 px 一档的塌顶高度（整数档，首末两列归零保证可平铺）。"""
    for c in range(cols):
        v = 0
        if 0 < c < cols - 1:
            h = K.hash01(c, 1, salt + 7)
            if h < 0.20:
                v = -step
            elif h < 0.46:
                v = step
            elif h < 0.56:
                v = 2 * step
        tops[c * TILE:(c + 1) * TILE] = base + v
    return tops


def carve_top(img, tops, rim, deep, salt: int = 0) -> None:
    """按 tops 裁掉墙上缘以上（alpha=0 露远层），沿断口点 1 px 受光边。"""
    for x in range(W):
        t = int(tops[x])
        for y in range(0, t):
            _clear(img, x, y)
        _put(img, x, t, rim)
        if K.hash01(x, t, salt + 11) < 0.35:
            _put(img, x, t + 1, deep)


def cornice(img, tops, face, lite, glow, deep, salt: int = 0, cols: int = 20) -> None:
    """残檐：断口处挑出的檐口石，缺口段不出檐（直接露远层）。"""
    for c in range(cols):
        if 0 < c < cols - 1 and K.hash01(c, 3, salt + 17) < 0.30:
            continue
        for i in range(TILE):
            x = c * TILE + i
            tt = int(tops[x])
            _put(img, x, tt - 1, lite)
            _put(img, x, tt - 2, face)
            if K.hash01(x, tt, salt + 19) < 0.30:
                _put(img, x, tt - 3, face)
                _put(img, x, tt - 1, glow)
        if K.hash01(c, 5, salt + 23) < 0.40:
            xx = c * TILE + 3 + int(K.hash01(c, 7, salt + 29) * (TILE - 6))
            yy = int(tops[xx]) - 3
            for j in range(2 + int(K.hash01(c, 11, salt + 31) * 4)):
                _put(img, xx, yy - j, deep)

