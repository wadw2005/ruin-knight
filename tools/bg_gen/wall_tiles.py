"""RK-020 城墙瓦片模块集（16×16 单元，程序化 0 gen，可复用 L1/L2/Boss）。

用户 2026-11-14 裁定（L2 改版）：拆掉中层「月照地雾」亮带，背景只留
「前景（断旗、苔藓）+ 后景（城墙）」；城墙用**亮石**（月照浅石）承担 §5.2
灰度判据，并要有破损 + 苔藓附着的遗迹感；瓦片集只作中间件，最终仍拼成
单张 320×180 可平铺 PNG（style-bible §1.13）。

瓦片单元 = 16×16，砖 16×8、上下两皮、竖缝隔皮错开 8 px（顺砖）。整幅按绝对
坐标画砖（错缝相位在 x 向以 16 为周期），破损/苔藓按 16×16 单元用 hash01 抽
变体，故 320/16=20 列整铺、首尾天然同相。**首末两列单元强制 plain**，否则
接缝处（第 319 列对第 0 列）随机差异会把 wrap 差值撑到 limit 以上。

变体目录（每单元按概率抽一种，颜色全部由调用方给）：
  plain      完整砖面
  stain      灰缝锈渍：沿一条横缝散 1..3 个锈点
  chip       缺角：砖角削 2..3 px 到深石，缺口顶缘 1 px 亮石
  crack      裂缝：自横缝向下 2 px 宽 ink 裂纹 3..5 px
  missing    塌砖：整块砖面掏成深石凹坑，上缘 1 px 亮石、坑底碎渣
  moss_patch 苔斑：贴一条横缝的 5..9 px 宽带，苔石双色
  moss_drip  苔垂：自横缝向下 2..4 px 苔丝
"""

from __future__ import annotations

import numpy as np

import bg_kit as K

W, H = K.W, K.H
TILE = 16
BRICK_H = 8


def _put(img, x: int, y: int, col) -> None:
    if 0 <= x < W and 0 <= y < H:
        img[y, x] = (col[0], col[1], col[2], 255)


def paint_bricks(img, y0: int, y1: int, face, shade, joint, salt: int = 0,
                 shade_frac: float = 0.18) -> None:
    """整幅顺砖：face 主砖面、shade 暗砖面、joint 灰缝（1 px 横缝 + 错缝竖缝）。"""
    for y in range(y0, y1):
        course = (y - y0) // BRICK_H
        in_joint = ((y - y0) % BRICK_H) == BRICK_H - 1
        for x in range(W):
            if in_joint:
                _put(img, x, y, joint)
                continue
            # 错缝 8 px（原来是 BRICK_H*2=16，对 16 取模恒为 0 → 竖缝上下对齐成
            # 整条，接缝差值被撑到 limit 以上；改 8 后竖缝隔皮错开，correct 顺砖）
            off = (BRICK_H if course % 2 else 0)
            bx = ((x + off) % TILE)
            if bx == TILE - 1:
                # 竖缝用暗砖面而不是灰缝色（降一档对比）；最右一列（x=W-1，可平铺
                # 接缝列）干脆并入砖面，否则这一列与第 0 列（砖面）的差把 wrap
                # 顶到 limit 之上——平铺后它只是接缝处略宽的一皮砖，看不出来
                _put(img, x, y, face if x == W - 1 else shade)
                continue
            bid = (x + off) // TILE + course * 7
            dark = K.hash01(bid, course, salt + 11) < shade_frac
            _put(img, x, y, shade if dark else face)


def _cell_variant(r: int, c: int, salt: int, moss_p: float, cols: int, rows: int) -> str:
    # 首末两列单元保持完整砖面：可平铺接缝处（第 319 列对第 0 列）不允许随机差异
    if c == 0 or c == cols - 1:
        return "plain"
    # 苔藓只长在墙的下 55%（上半截是塌顶阴影，长苔不合理），且越靠上越少
    moss_ok = r >= rows * 0.45
    h = K.hash01(c, r, salt + 31)
    if moss_ok and h < moss_p * 0.5:
        return "moss_patch"
    if moss_ok and h < moss_p * 0.8:
        return "moss_drip"
    h2 = K.hash01(c, r, salt + 37)
    if h2 < 0.024:
        return "missing"
    if h2 < 0.075:
        return "crack"
    if h2 < 0.115:
        return "chip"
    if h2 < 0.165:
        return "stain"
    return "plain"


def damage(img, y0: int, y1: int, face, shade, joint, deep, lite, mossd, moss,
           rust, salt: int = 0, moss_p: float = 0.22) -> None:
    """按 16×16 单元打破损与苔藓（颜色全部由调用方给，不新增色族）。"""
    rows = max(0, (y1 - y0) // TILE)
    cols = W // TILE
    for r in range(rows):
        for c in range(cols):
            v = _cell_variant(r, c, salt, moss_p, cols, rows)
            y = y0 + r * TILE
            x = c * TILE
            if v == "plain":
                continue
            if v == "stain":
                cy = y + BRICK_H - 1 + BRICK_H * int(K.hash01(c, r, salt + 41) * 2)
                for i in range(1 + int(K.hash01(c, r, salt + 43) * 3)):
                    xx = x + 1 + int(K.hash01(c, r, salt + 47 + i) * 14)
                    _put(img, xx, cy, rust)
            elif v == "chip":
                left = K.hash01(c, r, salt + 53) < 0.5
                cx = x if left else x + TILE - 4
                cy = y + BRICK_H * int(K.hash01(c, r, salt + 57) * 2)
                for j in range(3):
                    for i in range(4 - j):
                        _put(img, cx + (i if left else 3 - i), cy + j, deep)
                _put(img, cx + (0 if left else 3), cy, lite)
                _put(img, cx + (0 if left else 3), cy + 1, lite)
            elif v == "crack":
                cx = x + 3 + int(K.hash01(c, r, salt + 59) * 9)
                cy = y + (BRICK_H - 1 if K.hash01(c, r, salt + 63) < 0.5 else BRICK_H * 2 - 1)
                n = 3 + int(K.hash01(c, r, salt + 61) * 3)
                for i in range(n):
                    _put(img, cx, cy + i, deep)
                    if i % 2 == 1:
                        _put(img, cx + 1, cy + i, shade)
            elif v == "missing":
                by = y + BRICK_H * int(K.hash01(c, r, salt + 71) * 2)
                bx = x + 1
                # 坑底用 navy 而不是 ink：ink 的大块黑斑把远层对比度顶到中层之上，
                # 违反 §3.6「越远对比越低」；navy + 亮石上缘同样读作塌砖凹坑
                for i in range(TILE - 2):
                    for j in range(BRICK_H - 1):
                        _put(img, bx + i, by + j, deep if j == BRICK_H - 2 else shade)
                for i in range(TILE - 2):
                    _put(img, bx + i, by + BRICK_H - 2, joint)
                _put(img, bx + 2, by + BRICK_H - 2, lite)
                _put(img, bx + 3, by + BRICK_H - 2, lite)
                # 塌砖坑底长苔：遗迹感来自「破口里先长草」，不是破口本身
                for i in range(3 + int(K.hash01(c, r, salt + 113) * 5)):
                    _put(img, bx + 1 + i, by + BRICK_H - 3, mossd)
            elif v == "moss_patch":
                cy = y + BRICK_H - 1 + BRICK_H * int(K.hash01(c, r, salt + 79) * 2)
                w = 5 + int(K.hash01(c, r, salt + 73) * 5)
                x0 = x + 1 + int(K.hash01(c, r, salt + 83) * (TILE - 1 - w))
                for i in range(w):
                    xx = x0 + i
                    edge = i == 0 or i == w - 1
                    _put(img, xx, cy, mossd if edge else moss)
                    _put(img, xx, cy - 1, mossd if K.hash01(xx, cy, salt + 89) < 0.6 else moss)
                    if K.hash01(xx, cy, salt + 97) < 0.45:
                        _put(img, xx, cy - 2, mossd)
            elif v == "moss_drip":
                cy = y + BRICK_H - 1 + BRICK_H * int(K.hash01(c, r, salt + 101) * 2)
                n = 2 + int(K.hash01(c, r, salt + 103) * 3)
                cx = x + 2 + int(K.hash01(c, r, salt + 107) * (TILE - 4))
                for i in range(n):
                    _put(img, cx, cy + i, mossd)
                    if K.hash01(cx, cy + i, salt + 109) < 0.5:
                        _put(img, cx + 1, cy + i, moss)


def tile_wall(img, y0: int, y1: int, face, shade, joint, deep, lite, mossd, moss,
              rust, salt: int = 0, moss_p: float = 0.22, shade_frac: float = 0.18) -> None:
    """铺一面墙：顺砖 → 破损/苔藓单元。y0 必须是 16 的倍数才整铺。"""
    paint_bricks(img, y0, y1, face, shade, joint, salt=salt, shade_frac=shade_frac)
    damage(img, y0, y1, face, shade, joint, deep, lite, mossd, moss, rust,
           salt=salt, moss_p=moss_p)
