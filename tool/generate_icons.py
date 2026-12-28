#!/usr/bin/env python3
"""Generate app icons with the Python standard library only.

Design: dark navy field, three phase bars (R red, S amber, T stone)
and a bold amber bolt in the centre. Writes Android mipmaps and the
iOS AppIcon set into the generated platform shells; missing shells
are skipped so the script also works before setup_platforms.sh.
"""
import pathlib
import struct
import zlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
SIZE = 1024

# Bolt polygon in 1024-space.
_BOLT_RAW = [
    (565, 120), (330, 560), (470, 560), (415, 905),
    (700, 450), (545, 450), (640, 120),
]
# Scaled to sit above the phase bars without swallowing the S bar.
BOLT = [(512 + (x - 512) * 0.68, 400 + (y - 512) * 0.68) for x, y in _BOLT_RAW]
# Phase bars: (x0, x1, top, colour)
BARS = [
    (150, 300, 600, (239, 68, 68)),
    (437, 587, 520, (245, 158, 11)),
    (724, 874, 660, (168, 162, 158)),
]
BAR_BOTTOM = 890
BAR_RADIUS = 36


def in_polygon(x, y, poly):
    inside = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        if (yi > y) != (yj > y):
            x_cross = (xj - xi) * (y - yi) / (yj - yi) + xi
            if x < x_cross:
                inside = not inside
        j = i
    return inside


def in_rounded_bar(x, y, x0, x1, top):
    if x < x0 or x > x1 or y < top or y > BAR_BOTTOM:
        return False
    r = BAR_RADIUS
    cx = min(max(x, x0 + r), x1 - r)
    cy = min(max(y, top + r), BAR_BOTTOM - r)
    return (x - cx) ** 2 + (y - cy) ** 2 <= r * r


def render_master():
    """Return rows of RGB bytes at SIZE x SIZE (2x supersampled)."""
    ss = 2
    big = SIZE * ss
    rows = []
    for by in range(big):
        y = by / ss
        t = by / big
        # Navy vertical gradient #0B1220 -> #16213A, amber glow top.
        base = (
            int(11 + (22 - 11) * t),
            int(18 + (33 - 18) * t),
            int(32 + (58 - 32) * t),
        )
        row = bytearray()
        for bx in range(big):
            x = bx / ss
            r, g, b = base
            # Soft amber glow behind the bolt.
            dx = (x - 512) / 430.0
            dy = (y - 430) / 430.0
            glow = max(0.0, 1.0 - (dx * dx + dy * dy))
            glow = glow * glow * 0.35
            r = min(255, int(r + 245 * glow))
            g = min(255, int(g + 158 * glow))
            b = min(255, int(b + 11 * glow))
            for x0, x1, top, colour in BARS:
                if in_rounded_bar(x, y, x0, x1, top):
                    r, g, b = colour
                    break
            if in_polygon(x, y, BOLT):
                r, g, b = (251, 191, 36)
            row += bytes((r, g, b))
        rows.append(bytes(row))
    # Box-downsample ss x ss -> SIZE.
    out = []
    for y in range(SIZE):
        row = bytearray()
        for x in range(SIZE):
            acc = [0, 0, 0]
            for dy in range(ss):
                src = rows[y * ss + dy]
                for dx in range(ss):
                    i = (x * ss + dx) * 3
                    acc[0] += src[i]
                    acc[1] += src[i + 1]
                    acc[2] += src[i + 2]
            n = ss * ss
            row += bytes((acc[0] // n, acc[1] // n, acc[2] // n))
        out.append(bytes(row))
    return out


def downscale(rows, size):
    if size == SIZE:
        return rows
    out = []
    for y in range(size):
        y0 = y * SIZE // size
        y1 = max(y0 + 1, (y + 1) * SIZE // size)
        row = bytearray()
        for x in range(size):
            x0 = x * SIZE // size
            x1 = max(x0 + 1, (x + 1) * SIZE // size)
            acc = [0, 0, 0]
            count = 0
            for sy in range(y0, y1):
                src = rows[sy]
                for sx in range(x0, x1):
                    i = sx * 3
                    acc[0] += src[i]
                    acc[1] += src[i + 1]
                    acc[2] += src[i + 2]
                    count += 1
            row += bytes((acc[0] // count, acc[1] // count, acc[2] // count))
        out.append(bytes(row))
    return out


def write_png(path, rows):
    size = len(rows)
    raw = b"".join(b"\x00" + row for row in rows)

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)
    print(f"icon: {path.relative_to(ROOT)} ({size}x{size})")


ANDROID = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}
IOS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}


def main():
    master = render_master()
    cache = {SIZE: master}

    def rows_for(size):
        if size not in cache:
            cache[size] = downscale(master, size)
        return cache[size]

    android_res = ROOT / "android/app/src/main/res"
    if android_res.exists():
        for folder, size in ANDROID.items():
            write_png(android_res / folder / "ic_launcher.png", rows_for(size))
    else:
        print("skip android icons (shell missing)")

    ios_icons = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    if ios_icons.exists():
        for name, size in IOS.items():
            write_png(ios_icons / name, rows_for(size))
    else:
        print("skip ios icons (shell missing)")


if __name__ == "__main__":
    main()
