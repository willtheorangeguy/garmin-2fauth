"""Generate the original launcher icon using only the Python standard library."""
import math
import struct
import zlib
from pathlib import Path

SIZE = 54
SHIELD = ((17, 17), (27, 13), (37, 17), (36, 29), (33, 35), (27, 40), (21, 35), (18, 29))
CHECK = ((22, 26), (26, 30), (33, 22))


def distance(x, y, a, b):
    ax, ay = a
    dx, dy = b[0] - ax, b[1] - ay
    t = min(1, max(0, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(x - ax - t * dx, y - ay - t * dy)


def pixel(x, y):
    radius = math.hypot(x - 27, y - 27)
    if min(distance(x, y, a, b) for a, b in zip(CHECK, CHECK[1:])) < 1.25:
        return (89, 214, 149)
    if min(distance(x, y, a, b) for a, b in zip(SHIELD, SHIELD[1:] + SHIELD[:1])) < 1.1:
        return (101, 212, 255)
    if 21 < radius < 23:
        return (101, 212, 255) if math.atan2(y - 27, x - 27) < 0.9 else (27, 54, 66)
    return (8, 8, 8)


def chunk(kind, data):
    return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))


def main():
    rows = bytearray()
    for y in range(SIZE):
        rows.append(0)
        for x in range(SIZE):
            samples = [pixel(x + dx, y + dy) for dx in (.125, .375, .625, .875)
                       for dy in (.125, .375, .625, .875)]
            rows.extend(sum(sample[channel] for sample in samples) // 16 for channel in range(3))
    data = b"\x89PNG\r\n\x1a\n"
    data += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    data += chunk(b"IDAT", zlib.compress(rows))
    data += chunk(b"IEND", b"")
    (Path(__file__).resolve().parents[1] / "resources/drawables/launcher.png").write_bytes(data)


if __name__ == "__main__":
    main()
