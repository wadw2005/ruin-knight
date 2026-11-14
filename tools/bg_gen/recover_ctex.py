"""从 .godot/imported 的 .ctex 里取回上一轮 AI 源图（RIFF/WEBP 负载）。"""
import pathlib, struct, io, sys
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parents[2]
d = ROOT / ".godot" / "imported"
out = ROOT / "out" / "rk020" / "recovered"
out.mkdir(parents=True, exist_ok=True)
ok = fail = 0
for p in sorted(d.glob("*.ctex")):
    if not p.name.startswith("20261114"):
        continue
    b = p.read_bytes()
    magic, ver, w, h, fmt, flags = struct.unpack("<4s5I", b[:24])
    assert magic == b"GST2", p
    i = b.find(b"RIFF")
    if i < 0:
        print("no RIFF:", p.name); fail += 1; continue
    size = struct.unpack("<I", b[i + 4:i + 8])[0] + 8
    payload = b[i:i + size]
    try:
        im = Image.open(io.BytesIO(payload))
        im.load()
        name = p.name.split(".png-")[0] + ".png"
        im.save(out / name)
        print(f"[recover] {name} {im.width}x{im.height} mode={im.mode} fmt={fmt}")
        ok += 1
    except Exception as e:
        print("decode fail", p.name, e); fail += 1
print("ok", ok, "fail", fail)
