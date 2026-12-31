"""Put one program on an otherwise empty 1541 disk image, so the game has a disk to save to.

Usage: make_d64.py PROGRAM.prg IMAGE.d64 "DISK NAME" "FILE NAME"
"""

import sys
from pathlib import Path

DIRECTORY_TRACK = 18
SECTORS = [21] * 17 + [19] * 7 + [18] * 6 + [17] * 5
INTERLEAVE = 10


def offset(track, sector):
    """Return the position of a sector in the image."""
    return 256 * (sum(SECTORS[:track - 1]) + sector)


def padded(name):
    """Return a name in PETSCII, filled up to 16 characters as the drive does."""
    return name.upper().encode("ascii")[:16].ljust(16, b"\xa0")


def main():
    """Write the program, the directory and the map of free sectors."""
    program, image_path, disk_name, file_name = sys.argv[1:]
    data = Path(program).read_bytes()
    image = bytearray(256 * sum(SECTORS))
    free = {track: set(range(count)) for track, count in enumerate(SECTORS, 1)}

    chunks = [data[start:start + 254] for start in range(0, len(data), 254)]
    tracks = [17 - n for n in range(17)] + list(range(19, 36))
    places, sector = [], 0
    for _ in chunks:
        track = next(t for t in tracks if free[t])
        while sector % SECTORS[track - 1] not in free[track]:
            sector += 1
        sector %= SECTORS[track - 1]
        free[track].remove(sector)
        places.append((track, sector))
        sector += INTERLEAVE
    for index, chunk in enumerate(chunks):
        last = index == len(chunks) - 1
        link = (0, len(chunk) + 1) if last else places[index + 1]
        start = offset(*places[index])
        image[start:start + 2 + len(chunk)] = bytes(link) + chunk

    free[DIRECTORY_TRACK] -= {0, 1}
    entry = bytes([0x82, *places[0]]) + padded(file_name) + bytes(9) + len(chunks).to_bytes(2, "little")
    start = offset(DIRECTORY_TRACK, 1)
    image[start:start + 2] = b"\x00\xff"
    image[start + 2:start + 2 + len(entry)] = entry

    header = bytearray(b"\x12\x01A\x00")
    for track, count in enumerate(SECTORS, 1):
        bits = sum(1 << sector for sector in free[track])
        header += bytes([len(free[track])]) + bits.to_bytes(3, "little")
    header += padded(disk_name) + b"\xa0\xa0" + b"91" + b"\xa0" + b"2A" + b"\xa0" * 4
    start = offset(DIRECTORY_TRACK, 0)
    image[start:start + len(header)] = header
    Path(image_path).write_bytes(image)
    print(f"{Path(image_path).name}: {len(chunks)} blocks used, {sum(map(len, free.values())) - len(free[18])} free")


if __name__ == "__main__":
    main()
