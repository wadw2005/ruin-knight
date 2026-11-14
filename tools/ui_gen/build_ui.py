# -*- coding: utf-8 -*-
"""RK-021 UI 素材确定性生成器（0 gen / 全程序化）。

产出：
  assets/ui/ui_player_hp_bar_full_60x4.png
  assets/ui/ui_player_hp_bar_track_60x4.png
  assets/ui/ui_boss_hp_bar_full_200x5.png
  assets/ui/ui_boss_hp_bar_p2_full_200x5.png
  assets/ui/ui_boss_hp_bar_track_200x5.png
  assets/fonts/ui_font_8x8_atlas_128x32.png

用法：
  python tools/ui_gen/build_ui.py            # 生成并自检
  python tools/ui_gen/build_ui.py --check    # 只自检已存在的 PNG

约束（见 docs/style-bible.md §2.1 / §5.9）：
  - 颜色必须来自 docs/palette/endesga-32.hex；alpha 只有 0/255。
  - 所有外观是 solid 的边界像素必须是 #181425（assets/ui、assets/fonts 不豁免描边）。
"""
from __future__ import annotations

import hashlib
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
PALETTE_FILE = ROOT / "docs/palette/endesga-32.hex"
OUT_UI = ROOT / "assets/ui"
OUT_FONT = ROOT / "assets/fonts"

BORDER = "181425"
TEXT = "ead4aa"

# ---------------------------------------------------------------- palette ----

def load_palette() -> set[tuple[int, int, int]]:
    raw = PALETTE_FILE.read_text(encoding="utf-8")
    cols: set[tuple[int, int, int]] = set()
    for tok in raw.replace("|", " ").replace(",", " ").split():
        tok = tok.strip().lower()
        if len(tok) == 6:
            cols.add((int(tok[0:2], 16), int(tok[2:4], 16), int(tok[4:6], 16)))
    assert len(cols) == 32, f"palette size {len(cols)}"
    return cols


PALETTE = load_palette()


def rgba(hex6: str, a: int = 255) -> tuple[int, int, int, int]:
    h = hex6.lower()
    c = (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))
    assert c in PALETTE, f"color #{h} 不在 Endesga 32 色板内"
    return (c[0], c[1], c[2], a)

# -------------------------------------------------------------------- bars ---

BARS = [
    # (文件名, 宽, 高, 内部每行颜色)
    ("ui_player_hp_bar_full_60x4.png", 60, 4, ["63c74d", "3e8948"]),
    ("ui_player_hp_bar_track_60x4.png", 60, 4, ["262b44", "262b44"]),
    ("ui_boss_hp_bar_full_200x5.png", 200, 5, ["feae34", "f77622", "d77643"]),
    ("ui_boss_hp_bar_p2_full_200x5.png", 200, 5, ["f6757a", "e43b44", "a22633"]),
    ("ui_boss_hp_bar_track_200x5.png", 200, 5, ["262b44", "262b44", "262b44"]),
]


def build_bar(w: int, h: int, rows: list[str]) -> Image.Image:
    """1 px #181425 边框 + 内部横向色带；边框计入 w×h（内部 (w-2)×(h-2)）。"""
    assert len(rows) == h - 2, f"内部行数 {len(rows)} != {h - 2}"
    img = Image.new("RGBA", (w, h), rgba(BORDER))
    px = img.load()
    for y in range(1, h - 1):
        c = rgba(rows[y - 1])
        for x in range(1, w - 1):
            px[x, y] = c
    return img

# -------------------------------------------------------------------- font ---

CHARSET = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,:;!?'\"-+/%()<>=*#&@[]_$~|"
CELL = 8
COLS = 16
ROWS = 4

GLYPHS: dict[str, list[str]] = {
    " ": [".....", ".....", ".....", ".....", ".....", "....."],
    "A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#"],
    "B": ["####.", "#...#", "####.", "#...#", "#...#", "####."],
    "C": [".###.", "#...#", "#....", "#....", "#...#", ".###."],
    "D": ["####.", "#...#", "#...#", "#...#", "#...#", "####."],
    "E": ["#####", "#....", "####.", "#....", "#....", "#####"],
    "F": ["#####", "#....", "####.", "#....", "#....", "#...."],
    "G": [".###.", "#...#", "#....", "#.###", "#...#", ".###."],
    "H": ["#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
    "I": ["#####", "..#..", "..#..", "..#..", "..#..", "#####"],
    "J": ["..###", "...#.", "...#.", "...#.", "#..#.", ".##.."],
    "K": ["#...#", "#..#.", "##...", "#.#..", "#..#.", "#...#"],
    "L": ["#....", "#....", "#....", "#....", "#....", "#####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#"],
    "N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#"],
    "O": [".###.", "#...#", "#...#", "#...#", "#...#", ".###."],
    "P": ["####.", "#...#", "####.", "#....", "#....", "#...."],
    "Q": [".###.", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
    "R": ["####.", "#...#", "####.", "#.#..", "#..#.", "#...#"],
    "S": [".####", "#....", ".###.", "....#", "....#", "####."],
    "T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
    "V": ["#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
    "W": ["#...#", "#...#", "#.#.#", "#.#.#", "##.##", "#...#"],
    "X": ["#...#", ".#.#.", "..#..", "..#..", ".#.#.", "#...#"],
    "Y": ["#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
    "Z": ["#####", "....#", "...#.", "..#..", ".#...", "#####"],
    "0": [".###.", "#...#", "#..##", "#.#.#", "##..#", ".###."],
    "1": ["..#..", ".##..", "..#..", "..#..", "..#..", "#####"],
    "2": [".###.", "#...#", "...#.", "..#..", ".#...", "#####"],
    "3": ["####.", "....#", ".###.", "....#", "....#", "####."],
    "4": ["...#.", "..##.", ".#.#.", "#####", "...#.", "...#."],
    "5": ["#####", "#....", "####.", "....#", "....#", "####."],
    "6": [".###.", "#....", "####.", "#...#", "#...#", ".###."],
    "7": ["#####", "....#", "...#.", "..#..", "..#..", "..#.."],
    "8": [".###.", "#...#", ".###.", "#...#", "#...#", ".###."],
    "9": [".###.", "#...#", "#...#", ".####", "....#", ".###."],
    ".": [".....", ".....", ".....", ".....", ".##..", ".##.."],
    ",": [".....", ".....", ".....", ".##..", ".##..", ".#..."],
    ":": [".....", ".##..", ".##..", ".....", ".##..", ".##.."],
    ";": [".....", ".##..", ".##..", ".....", ".##..", ".#..."],
    "!": ["..#..", "..#..", "..#..", "..#..", ".....", "..#.."],
    "?": [".###.", "#...#", "...#.", "..#..", ".....", "..#.."],
    "'": ["..#..", "..#..", ".....", ".....", ".....", "....."],
    "\"": [".#.#.", ".#.#.", ".....", ".....", ".....", "....."],
    "-": [".....", ".....", ".....", ".###.", ".....", "....."],
    "+": [".....", "..#..", "..#..", "#####", "..#..", "..#.."],
    "/": ["....#", "...#.", "...#.", "..#..", ".#...", "#...."],
    "%": ["##..#", "##.#.", "...#.", "..#..", ".#.##", "#..##"],
    "(": ["...#.", "..#..", "..#..", "..#..", "..#..", "...#."],
    ")": [".#...", "..#..", "..#..", "..#..", "..#..", ".#..."],
    "<": ["...#.", "..#..", ".#...", "..#..", "...#.", "....."],
    ">": [".#...", "..#..", "...#.", "..#..", ".#...", "....."],
    "=": [".....", ".....", "#####", ".....", "#####", "....."],
    "*": [".....", "..#..", "#.#.#", ".###.", "#.#.#", "..#.."],
    "#": [".#.#.", "#####", ".#.#.", "#####", ".#.#.", "....."],
    "&": [".##..", "#..#.", ".##..", "#..#.", "#..#.", ".##.#"],
    "@": [".###.", "#...#", "#.###", "#.#.#", "#.##.", ".###."],
    "[": [".###.", ".#...", ".#...", ".#...", ".#...", ".###."],
    "]": [".###.", "...#.", "...#.", "...#.", "...#.", ".###."],
    "_": [".....", ".....", ".....", ".....", ".....", "#####"],
    "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####."],
    "~": [".....", ".....", ".##.#", "#.##.", ".....", "....."],
    "|": ["..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
}


def glyph_cell(ch: str) -> Image.Image:
    """8×8 单元：5×6 主体（+1,+1 起）+ 1 px 描边；闭合内孔填描边色。"""
    cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
    rows = GLYPHS[ch]
    body = [[False] * CELL for _ in range(CELL)]
    for gy, line in enumerate(rows):
        assert len(line) == 5, f"glyph {ch!r} 行宽 {len(line)}"
        for gx, c in enumerate(line):
            if c == "#":
                body[gy + 1][gx + 1] = True

    plate = [[False] * CELL for _ in range(CELL)]
    for y in range(CELL):
        for x in range(CELL):
            if not body[y][x]:
                continue
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < CELL and 0 <= nx < CELL:
                        plate[ny][nx] = True

    # 从单元边界泛洪，标出与外部连通的透明区；剩下的透明格 = 闭合内孔 → 填描边色
    outside = [[False] * CELL for _ in range(CELL)]
    stack = [(0, 0)]
    while stack:
        y, x = stack.pop()
        if not (0 <= y < CELL and 0 <= x < CELL):
            continue
        if outside[y][x] or plate[y][x]:
            continue
        outside[y][x] = True
        stack.extend(((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)))
    for y in range(CELL):
        for x in range(CELL):
            if plate[y][x] or not outside[y][x]:
                if not body[y][x]:
                    plate[y][x] = True

    px = cell.load()
    dark = rgba(BORDER)
    light = rgba(TEXT)
    for y in range(CELL):
        for x in range(CELL):
            if body[y][x]:
                px[x, y] = light
            elif plate[y][x]:
                px[x, y] = dark
    return cell


def build_font_atlas() -> Image.Image:
    assert len(CHARSET) == COLS * ROWS, f"charset {len(CHARSET)} != {COLS * ROWS}"
    assert set(GLYPHS) == set(CHARSET), f"glyph 覆盖不一致: {set(CHARSET) ^ set(GLYPHS)}"
    atlas = Image.new("RGBA", (COLS * CELL, ROWS * CELL), (0, 0, 0, 0))
    for i, ch in enumerate(CHARSET):
        atlas.paste(glyph_cell(ch), ((i % COLS) * CELL, (i // COLS) * CELL))
    return atlas

# ------------------------------------------------------------------ checks ---

def check_png(path: Path) -> list[str]:
    im = Image.open(path).convert("RGBA")
    w, h = im.size
    px = im.load()
    problems: list[str] = []
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a not in (0, 255):
                problems.append(f"{path.name} ({x},{y}) alpha={a}")
                continue
            if a == 255 and (r, g, b) not in PALETTE:
                problems.append(f"{path.name} ({x},{y}) #{r:02x}{g:02x}{b:02x} 色板外")
    # 外轮廓：solid 且四邻不全 solid 的像素必须是 #181425
    solid = lambda x, y: 0 <= x < w and 0 <= y < h and px[x, y][3] == 255
    dark = rgba(BORDER)[:3]
    for y in range(h):
        for x in range(w):
            if not solid(x, y):
                continue
            if solid(x - 1, y) and solid(x + 1, y) and solid(x, y - 1) and solid(x, y + 1):
                continue
            if px[x, y][:3] != dark:
                problems.append(f"{path.name} ({x},{y}) 轮廓非 #181425")
    return problems

# -------------------------------------------------------------------- main ---

def main() -> int:
    check_only = "--check" in sys.argv
    written: list[Path] = []

    if not check_only:
        OUT_UI.mkdir(parents=True, exist_ok=True)
        OUT_FONT.mkdir(parents=True, exist_ok=True)
        for name, w, h, rows in BARS:
            p = OUT_UI / name
            build_bar(w, h, rows).save(p)
            written.append(p)
        atlas = OUT_FONT / "ui_font_8x8_atlas_128x32.png"
        build_font_atlas().save(atlas)
        written.append(atlas)
    else:
        written = [OUT_UI / n for n, _, _, _ in BARS] + [
            OUT_FONT / "ui_font_8x8_atlas_128x32.png"
        ]

    problems: list[str] = []
    for p in written:
        if not p.exists():
            problems.append(f"缺失 {p}")
            continue
        problems.extend(check_png(p))

    for p in written:
        if p.exists():
            md5 = hashlib.md5(p.read_bytes()).hexdigest()
            im = Image.open(p)
            print(f"[ui_gen] file={p.relative_to(ROOT).as_posix()} size={im.size[0]}x{im.size[1]} md5={md5}")

    if problems:
        for msg in problems[:40]:
            print(f"[ui_gen] FAIL {msg}")
        print(f"[ui_gen] summary problems={len(problems)} verdict=fail")
        return 1
    print(f"[ui_gen] summary files={len(written)} charset={len(CHARSET)} cell={CELL} verdict=ok")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
