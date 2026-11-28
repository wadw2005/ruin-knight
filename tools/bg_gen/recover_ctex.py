"""从 .godot/imported 的 .ctex 里取回上一轮 AI 源图（RIFF/WEBP 负载）。

目录、文件名前缀、输出目录全部可用参数覆盖；不再把 20261114 写死在
startswith() 里，也不要求 .godot 一定在仓库根。默认前缀 20261114 = 保持旧行为；
--prefix "" 才取目录内全部 .ctex。

    py -3.12 tools/bg_gen/recover_ctex.py --prefix 20261114
    py -3.12 tools/bg_gen/recover_ctex.py --godot-dir <dir> --out <dir> --prefix <p>
    py -3.12 tools/bg_gen/recover_ctex.py --self-test
"""
from __future__ import annotations

import argparse
import io
import pathlib
import struct
import sys
import tempfile

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
DEFAULT_GODOT = ROOT / ".godot" / "imported"
DEFAULT_OUT = ROOT / "out" / "rk020" / "recovered"


def recover_one(path: pathlib.Path) -> tuple[str, Image.Image]:
    """Parse one .ctex and return (output_png_name, decoded image)."""
    b = path.read_bytes()
    if len(b) < 24:
        raise ValueError("ctex shorter than 24-byte header (%d B)" % len(b))
    magic, _ver, _w, _h, fmt, _flags = struct.unpack("<4s5I", b[:24])
    if magic != b"GST2":
        raise ValueError("bad ctex magic %r" % magic)
    i = b.find(b"RIFF")
    if i < 0:
        raise ValueError("no RIFF payload")
    if i + 8 > len(b):
        raise ValueError("truncated RIFF header")
    size = struct.unpack("<I", b[i + 4:i + 8])[0] + 8
    if size <= 8 or i + size > len(b):
        raise ValueError("bad RIFF size %d (file %d B, offset %d)" % (size, len(b), i))
    payload = b[i:i + size]
    im = Image.open(io.BytesIO(payload))
    im.load()
    name = path.name.split(".png-")[0] + ".png"
    return name, im


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description="从 .ctex 取回 AI 源图")
    ap.add_argument("--godot-dir", default=str(DEFAULT_GODOT), help=".ctex 所在目录（默认仓库 .godot/imported）")
    ap.add_argument("--out", default=str(DEFAULT_OUT), help="恢复出的 PNG 目录")
    ap.add_argument("--prefix", default="20261114", help="只取文件名以此开头的 .ctex；默认 20261114（旧行为），空串 = 全部")
    ap.add_argument("--self-test", action="store_true", help="用临时伪造 ctex 跑解析/落盘自测")
    args = ap.parse_args(argv)

    if args.self_test:
        return _self_test()

    d = pathlib.Path(args.godot_dir)
    if not d.is_dir():
        print("[recover] missing ctex dir: %s" % d, file=sys.stderr)
        return 2
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    files = sorted(d.glob("*.ctex"))
    if args.prefix:
        files = [p for p in files if p.name.startswith(args.prefix)]
    if not files:
        print("[recover] no *.ctex matching prefix=%r in %s" % (args.prefix, d))
        return 0

    ok = fail = 0
    for p in files:
        try:
            name, im = recover_one(p)
            im.save(out / name)
            print("[recover] %s %dx%d mode=%s" % (name, im.width, im.height, im.mode))
            ok += 1
        except Exception as exc:
            print("[recover] skip %s: %s" % (p.name, exc))
            fail += 1
    print("[recover] ok=%d fail=%d out=%s prefix=%r" % (ok, fail, out, args.prefix))
    return 0 if fail == 0 else 1


def _self_test() -> int:
    """Permanent probe: fake GST2+RIFF/WEBP ctex parses/writes; bad one is rejected."""
    out_root = ROOT / "out"
    out_root.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=str(out_root)) as td:
        tmp = pathlib.Path(td)
        src = tmp / "src"
        dst = tmp / "dst"
        src.mkdir()
        buf = io.BytesIO()
        Image.new("RGBA", (2, 3), (0x11, 0x22, 0x33, 0xFF)).save(buf, format="WEBP")
        payload = buf.getvalue()
        ctex = struct.pack("<4s5I", b"GST2", 1, 2, 3, 0, 0) + payload
        (src / "20261114_selftest.png-abc.ctex").write_bytes(ctex)
        (src / "20261115_other.png-def.ctex").write_bytes(ctex)
        broken = src / "broken.png-def.ctex"
        broken.write_bytes(b"GST2" + b"\0" * 4)
        try:
            recover_one(broken)
            bad_rejected = False
        except ValueError:
            bad_rejected = True
        rc = main(["--godot-dir", str(src), "--out", str(dst), "--prefix", "20261114"])
        out_png = dst / "20261114_selftest.png"
        other = dst / "20261115_other.png"
        ok = rc == 0 and out_png.is_file() and bad_rejected and not other.exists()
        if ok:
            with Image.open(out_png) as im:
                ok = im.size == (2, 3)
        print("[recover] self-test %s: rc=%d out=%s bad_rejected=%s" % ("PASS" if ok else "FAIL", rc, out_png.name, bad_rejected))
        return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())
