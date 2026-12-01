#!/usr/bin/env python3
"""Generate the 1024x1024 app icon PNG with the standard library only.

The icon PNG is a binary file, so it is not committed to the repository
(the GitHub snapshot push only carries UTF-8 text). CI runs this script
before xcodebuild to recreate it; locally it can also be run by hand.

Design: dark graphite background, one vermillion circle (the "probe" eye),
matching the app's dark + single-accent design rules.
"""
import struct
import zlib
from pathlib import Path

SIZE = 1024
BG = (24, 24, 27)        # graphite
FG = (232, 64, 32)       # vermillion
CENTER = SIZE // 2
RADIUS = 300
RING = 340


def pixel(x: int, y: int):
    dx = x - CENTER
    dy = y - CENTER
    d2 = dx * dx + dy * dy
    if d2 <= RADIUS * RADIUS:
        return FG
    if d2 <= RING * RING:
        # thin light ring just outside the disc
        return (90, 90, 96)
    return BG


def main() -> None:
    raw = bytearray()
    for y in range(SIZE):
        raw.append(0)  # filter: none
        for x in range(SIZE):
            raw.extend(pixel(x, y))

    def chunk(typ: bytes, data: bytes) -> bytes:
        out = struct.pack(">I", len(data)) + typ + data
        out += struct.pack(">I", zlib.crc32(typ + data) & 0xFFFFFFFF)
        return out

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 6))
    png += chunk(b"IEND", b"")

    out_path = (
        Path(__file__).resolve().parent.parent
        / "NativeProbe" / "Assets.xcassets" / "AppIcon.appiconset" / "Icon-1024.png"
    )
    out_path.write_bytes(png)
    print(f"wrote {out_path} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
