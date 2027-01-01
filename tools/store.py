#!/usr/bin/env python3
"""Share the packed blocks of the extended game among the free parts of its memory.

Usage: store.py LABELS BLOCK=FILE@TARGET... reads the limits of the parts from the labels of the first pass and writes build/store.asm with the table of blocks and build/store-1.bin to store-4.bin with the data.
"""
import re, sys
from pathlib import Path

labels = {m[1]: int(m[2].replace("$", "0x"), 0) for m in re.finditer(r"^(\w+)\s*=\s*(\$?[0-9a-f]+)$", Path(sys.argv[1]).read_text(), re.M)}
# One stream runs through all parts. Each part ends at a page, where unpack.asm goes on with the next one.
parts = [(labels["storeOne"], 0x2000), (labels["storeTwo"], 0x8000), (labels["storeThree"], 0xa000), (0xc800, 0xe000)]
stream, lows, highs, targets = b"", [], [], []
for argument in sys.argv[2:]:
    path, target = argument.split("=", 1)[1].split("@")
    at = len(stream)
    for start, end in parts:
        if at < end - start:
            break
        at -= end - start
    lows.append((start + at) & 255); highs.append((start + at) >> 8); targets.append(int(target, 0) >> 8)
    stream += Path(path).read_bytes()
room = sum(end - start for start, end in parts)
print(f"store: {len(stream)} of {room} bytes in {len(lows)} blocks")
if len(stream) > room:
    raise SystemExit("the store is full")
for i, (start, end) in enumerate(parts, 1):
    Path(f"build/store-{i}.bin").write_bytes(stream[:end - start]); stream = stream[end - start:]
Path("build/store.asm").write_text("".join(f"{label:<15} .byte {','.join(map(str, values))}\n" for label, values in (
    ("blockLow", lows), ("blockHigh", highs), ("blockTarget", targets))))
