#!/usr/bin/env python3
"""Warm -> cold temple tiles for outdoor levels (ruin-knight / RK-023 palette v1).

The warm originals are never rewritten: the Boss level keeps the orange terrain.
This script derives `*_cold_*` twins by remapping the warm colour slots onto the
ENDESGA stone ramp and keeping the moss green. Exact slot replacement only: no
blending, alpha copied byte for byte (must stay 0/255), every output colour must
exist in docs/palette/endesga-32.hex.

    py -3.12 tools/recolor_tiles.py            # regenerate the cold twins
    py -3.12 tools/recolor_tiles.py --check    # compare decoded pixels with disk, no write

Exit codes: 0 = ok / no drift; 1 = drift; 2 = argument or rule error.
"""
from __future__ import annotations

import argparse
import hashlib
import re
import io
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TILE_DIR = "assets/tiles/temple"
PALETTE_FILE = "docs/palette/endesga-32.hex"

# warm source -> cold twin (both inside assets/tiles/temple/)
# Only the two atlases: L1 samples cells out of them (same pixels as L2's TileMapLayer),
# so the four standalone cold tiles the first draft derived are no longer produced.
TARGETS = {
    "temple_ground_atlas_4x4_64x64.png": "temple_ground_atlas_4x4_cold_64x64.png",
    "temple_named_atlas_4x2_64x32.png": "temple_named_atlas_4x2_cold_64x32.png",
}

# v1 slot -> cold stone colour (chosen by the user from the A-route test sheet)
SLOT_MAP = {
    (0x73, 0x3E, 0x39): (0x3A, 0x44, 0x66),
    (0xB8, 0x6F, 0x50): (0x5A, 0x69, 0x88),
    (0xC2, 0x85, 0x69): (0x8B, 0x9B, 0xB4),
    (0xE8, 0xB7, 0x96): (0xC0, 0xCB, 0xDC),
    (0xEA, 0xD4, 0xAA): (0xC0, 0xCB, 0xDC),
}

# v1 deliberately collapses the two warm top-face highlights onto one cold
# highlight (art_source/prompts/temple_tiles_cold_palette.md:34-36, user pick).
# Keep that trade-off explicit: a *new* accidental collision must fail instead
# of silently producing an atlas with one fewer colour.
ALLOWED_COLLAPSES = {
    ((0xE8, 0xB7, 0x96), (0xEA, 0xD4, 0xAA)): "v1: both top-face highlights -> #c0cbdc",
}

EXIT_OK, EXIT_FAIL, EXIT_ARGS = 0, 1, 2


class RecolorError(Exception):
    pass


def hex_colors(colors):
    return " ".join("#%02x%02x%02x" % c for c in colors)


def collapsed_slots():
    """Return {target: (sorted source colours)} for every shared cold slot."""
    by_target = {}
    for src, dst in SLOT_MAP.items():
        by_target.setdefault(dst, []).append(src)
    return {dst: tuple(sorted(srcs)) for dst, srcs in by_target.items() if len(srcs) > 1}


def validate_slot_map():
    """Fail on a slot collapse that was not explicitly accepted in v1."""
    for dst, srcs in collapsed_slots().items():
        if srcs not in ALLOWED_COLLAPSES:
            raise RecolorError(
                "unexpected slot collapse: %s -> %s (add ALLOWED_COLLAPSES entry only after a visual decision)"
                % (hex_colors(srcs), "#%02x%02x%02x" % dst)
            )


def load_palette(root):
    path = root / PALETTE_FILE
    if not path.is_file():
        raise RecolorError("missing palette file: %s" % PALETTE_FILE)
    colors = set()
    for raw in path.read_text(encoding="utf-8").splitlines():
        s = raw.strip().lower()
        if len(s) != 6:
            continue
        colors.add((int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16)))
    if len(colors) != 32:
        raise RecolorError("palette must hold 32 colours, got %d" % len(colors))
    return colors


def md5_bytes(data):
    return hashlib.md5(data).hexdigest()


def compute(src, palette):
    """Recolor in memory. Returns (png_bytes, stats)."""
    from PIL import Image

    validate_slot_map()
    img = Image.open(src)
    if img.mode != "RGBA":
        img = img.convert("RGBA")
    w, h = img.size
    before = {p[:3] for p in img.getdata() if p[3] != 0}
    unknown = sorted(c for c in before if c not in palette)
    if unknown:
        raise RecolorError("%s: source colour not in palette: %s" % (src.name, hex_colors(unknown)))
    px = img.load()
    changed = 0
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (0, 0, 0, 0)
                continue
            if a != 255:
                raise RecolorError("%s: alpha must be 0/255, got %d at (%d,%d)" % (src.name, a, x, y))
            slot = SLOT_MAP.get((r, g, b))
            if slot is not None:
                px[x, y] = (slot[0], slot[1], slot[2], 255)
                changed += 1
    after = {p[:3] for p in img.getdata() if p[3] != 0}
    bad = sorted(c for c in after if c not in palette)
    if bad:
        raise RecolorError("%s: output colour not in palette: %s" % (src.name, hex_colors(bad)))
    buf = io.BytesIO()
    img.save(buf, format="PNG", optimize=False)
    data = buf.getvalue()
    return data, {
        "size": "%dx%d" % (w, h),
        "width": w,
        "height": h,
        "pixels": img.tobytes(),
        "colors_before": len(before),
        "colors_after": len(after),
        "changed": changed,
        "md5": md5_bytes(data),
        "colors": hex_colors(sorted(after)),
    }


# ---------------------------------------------------------------------------
# cold TileSet twin (L2 paints with it; the Boss level keeps the warm one)
# ---------------------------------------------------------------------------

WARM_TILESET = "assets/tiles/temple/temple_tileset.tres"
COLD_TILESET = "assets/tiles/temple/temple_cold_tileset.tres"


def import_uid(root, rel):
    imp = root / (rel + ".import")
    if not imp.is_file():
        raise RecolorError("missing .import for %s (run tools/mkimport.py first)" % rel)
    m = re.search(r'uid="(uid://[^"]+)"', imp.read_text(encoding="utf-8"))
    if not m:
        raise RecolorError("no uid in %s.import" % rel)
    return m.group(1)


def derive_uid(seed):
    """Same deterministic uid scheme as tools/mkimport.py (base36, 13 chars)."""
    alphabet = "0123456789abcdefghijklmnopqrstuvwxyz"
    digest = hashlib.sha256(("ruin-knight:0:" + seed).encode("utf-8")).digest()
    n = int.from_bytes(digest[:8], "big") >> 2
    chars = []
    while n:
        n, rem = divmod(n, len(alphabet))
        chars.append(alphabet[rem])
    return "uid://" + "".join(reversed(chars)).rjust(13, "0")


UID_RE = re.compile(r'uid="uid://[^"]+"')


def mask_uids(text):
    """Ignore Godot-assigned uids when comparing: the editor owns them and may
    re-issue one when it first imports a file, so pinning them in --check would
    report false drift."""
    return UID_RE.sub('uid="uid://*"', text)


def cold_tileset_text(root):
    warm = (root / WARM_TILESET).read_text(encoding="utf-8")
    text = warm
    for atlas in ("temple_ground_atlas_4x4_64x64.png", "temple_named_atlas_4x2_64x32.png"):
        cold_atlas = TARGETS[atlas]
        warm_uid = import_uid(root, TILE_DIR + "/" + atlas)
        cold_uid = import_uid(root, TILE_DIR + "/" + cold_atlas)
        text = text.replace('uid="%s" path="res://%s/%s"' % (warm_uid, TILE_DIR, atlas),
                            'uid="%s" path="res://%s/%s"' % (cold_uid, TILE_DIR, cold_atlas))
    # Keep the uid the editor already gave the tileset (re-deriving it on every run
    # would make scenes that reference it by uid go stale); only mint one on first write.
    existing = root / COLD_TILESET
    root_uid = derive_uid(COLD_TILESET)
    if existing.is_file():
        m = UID_RE.search(existing.read_text(encoding="utf-8"))
        if m:
            root_uid = m.group(0).split('"')[1]
    return re.sub(r'uid="uid://[^"]+"', 'uid="%s"' % root_uid, text, count=1)

def _self_test() -> int:
    """Permanent probe: v1 collapse is explicit; a new collision is rejected."""
    failures = []
    expected = {(0xC0, 0xCB, 0xDC): ((0xE8, 0xB7, 0x96), (0xEA, 0xD4, 0xAA))}
    got = collapsed_slots()
    if got != expected:
        failures.append("collapsed_slots=%r" % (got,))
    old = dict(SLOT_MAP)
    SLOT_MAP[(0x26, 0x2B, 0x44)] = (0xC0, 0xCB, 0xDC)
    try:
        validate_slot_map()
    except RecolorError:
        pass
    else:
        failures.append("new collision accepted")
    finally:
        SLOT_MAP.clear()
        SLOT_MAP.update(old)
    if failures:
        print("[recolor] self-test FAIL: %s" % "; ".join(failures))
        return EXIT_FAIL
    print("[recolor] self-test PASS: allowed_collapse=1 new_collision_rejected=1")
    return EXIT_OK


def main(argv=None):
    ap = argparse.ArgumentParser(description="derive cold temple tiles from the warm originals (0 gen)")
    ap.add_argument("--check", action="store_true", help="compare with disk, never write")
    ap.add_argument("--root", default=str(ROOT))
    ap.add_argument("--tileset", action="store_true", help="also derive assets/tiles/temple/temple_cold_tileset.tres")
    ap.add_argument("--self-test", action="store_true", help="run the slot-collapse protection probe")
    args = ap.parse_args(argv)
    if args.self_test:
        return _self_test()
    root = Path(args.root).resolve()
    try:
        palette = load_palette(root)
        print("%-40s %-42s %-8s %6s %8s  %s" % ("source", "-> cold twin", "size", "colors", "changed", "md5"))
        drift = 0
        for src_name, dst_name in TARGETS.items():
            src = root / TILE_DIR / src_name
            dst = root / TILE_DIR / dst_name
            if not src.is_file():
                raise RecolorError("missing source: %s" % src_name)
            data, st = compute(src, palette)
            if args.check:
                ok = False
                if dst.is_file():
                    from PIL import Image
                    try:
                        with Image.open(dst) as on_disk:
                            disk = on_disk.convert("RGBA")
                        ok = disk.size == (st["width"], st["height"]) and disk.tobytes() == st["pixels"]
                    except OSError:
                        ok = False  # unreadable/corrupt output is drift, not a crash
                drift += 0 if ok else 1
                print("%-40s %-42s %-8s %6d %8d  %s  %s" % (src_name, dst_name, st["size"], st["colors_after"], st["changed"], st["md5"], "OK" if ok else "DRIFT"))
                continue
            dst.write_bytes(data)
            print("%-40s %-42s %-8s %6d %8d  %s" % (src_name, dst_name, st["size"], st["colors_after"], st["changed"], st["md5"]))
        if args.check and drift:
            print("[recolor] FAIL: %d cold tile(s) differ from the generator" % drift, file=sys.stderr)
            return EXIT_FAIL
        if args.tileset:
            ts_text = cold_tileset_text(root)
            ts_path = root / COLD_TILESET
            if args.check:
                if not ts_path.is_file() or mask_uids(ts_path.read_text(encoding="utf-8")) != mask_uids(ts_text):
                    print("[recolor] cold tileset DRIFT: %s" % COLD_TILESET, file=sys.stderr)
                    return EXIT_FAIL
                print("[recolor] cold tileset OK: %s" % COLD_TILESET)
            else:
                ts_path.write_text(ts_text, encoding="utf-8")
                print("[recolor] wrote %s" % COLD_TILESET)
        return EXIT_OK
    except RecolorError as exc:
        print("[recolor] %s" % exc, file=sys.stderr)
        return EXIT_ARGS


if __name__ == "__main__":
    sys.exit(main())