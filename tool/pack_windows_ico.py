#!/usr/bin/env python3
"""Pack the intermediate Windows PNGs into a multi-size ICO."""
import struct
from pathlib import Path

root = Path(__file__).resolve().parent.parent
res = root / "windows/runner/resources"
sizes = [16, 24, 32, 48, 64, 128, 256]
imgs = []
for size in sizes:
    data = (res / f"app_icon_{size}.png").read_bytes()
    imgs.append((size, data))

out = bytearray(struct.pack("<HHH", 0, 1, len(imgs)))
offset = 6 + 16 * len(imgs)
for size, data in imgs:
    wh = 0 if size >= 256 else size
    out += struct.pack("<BBBBHHII", wh, wh, 0, 0, 1, 32, len(data), offset)
    offset += len(data)
for _, data in imgs:
    out += data

(res / "app_icon.ico").write_bytes(out)
for size in sizes:
    (res / f"app_icon_{size}.png").unlink()
print(f"wrote app_icon.ico ({len(out)} bytes)")
