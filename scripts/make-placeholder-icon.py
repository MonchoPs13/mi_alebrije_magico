#!/usr/bin/env python3
"""Writes a placeholder app icon: a 1024 x 1024 PNG, navy (bgNight) with a marigold circle.

Usage: python3 scripts/make-placeholder-icon.py <path/to/AppIcon.appiconset>   (or `make placeholder-icon`)

Standard library only. The output is byte-for-byte the same on every run. The real icon replaces
this in `release-polish`; after that, stop running this script.
"""

import struct
import sys
import zlib
from pathlib import Path

SIZE = 1024
NAVY = (0x1A, 0x1F, 0x5C)      # ColorToken.bgNight
MARIGOLD = (0xFF, 0x8C, 0x1A)  # ColorToken.marigold
RADIUS = 300

CONTENTS = """{
  "images" : [
    {
      "filename" : "AppIcon.png",
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
"""


def png(width, height, rows):
    """Encodes 8-bit RGB rows (no alpha: App Store icons must be opaque)."""
    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)
    raw = b"".join(b"\x00" + row for row in rows)
    header = struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    center = (SIZE - 1) / 2
    rows = []
    for y in range(SIZE):
        row = bytearray()
        for x in range(SIZE):
            inside = (x - center) ** 2 + (y - center) ** 2 <= RADIUS ** 2
            row += bytes(MARIGOLD if inside else NAVY)
        rows.append(bytes(row))
    (folder / "AppIcon.png").write_bytes(png(SIZE, SIZE, rows))
    (folder / "Contents.json").write_text(CONTENTS)
    print(f"placeholder-icon: wrote {folder}/AppIcon.png")


if __name__ == "__main__":
    main()
