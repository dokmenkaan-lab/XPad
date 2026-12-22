#!/usr/bin/env python3
"""
Generates a 1024x1024 XPad AppIcon PNG using pure Python stdlib (no Pillow).
Design: Obsidian console square with glowing Xbox-emerald jewel orb and stylized luminous X.
"""
import math
import pathlib
import struct
import sys
import zlib

SIZE = 1024
OUT = pathlib.Path(
    sys.argv[1]
    if len(sys.argv) > 1
    else "XPad/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
)


def clamp(v: float) -> int:
    return max(0, min(255, int(round(v))))


def smoothstep(edge0: float, edge1: float, x: float) -> float:
    t = max(0.0, min(1.0, (x - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def main() -> None:
    OUT.parent.mkdir(parents=True, exist_ok=True)
    rows = bytearray()
    cx = (SIZE - 1) * 0.5
    cy = (SIZE - 1) * 0.5
    orb_r = SIZE * 0.345

    for y in range(SIZE):
        rows.append(0)  # PNG filter 0
        ny = (y - cy) / (SIZE * 0.5)
        for x in range(SIZE):
            nx = (x - cx) / (SIZE * 0.5)
            dist = math.hypot(nx, ny)

            # Deep obsidian-to-emerald dark console background
            r = 7 + 8 * max(0.0, 1.0 - dist * 0.85)
            g = 11 + 22 * max(0.0, 1.0 - dist * 0.8)
            b = 14 + 16 * max(0.0, 1.0 - dist * 0.85)

            # Ambient radial emerald aura behind the orb
            aura = max(0.0, 1.0 - dist / 1.02)
            aura3 = aura * aura * aura
            r += 16 * aura3
            g += 118 * aura3
            b += 38 * aura3

            # Subtle concentric radar rings
            ring1 = math.exp(-((dist - 0.78) / 0.008) ** 2) * 0.28
            ring2 = math.exp(-((dist - 0.89) / 0.006) ** 2) * 0.14
            ring = ring1 + ring2
            r += 52 * ring
            g += 205 * ring
            b += 86 * ring

            # Main jewel orb sphere
            px = x - cx
            py = y - cy
            pd = math.hypot(px, py)
            orb_alpha = 1.0 - smoothstep(orb_r - 2.5, orb_r + 2.5, pd)
            if orb_alpha > 0.0:
                snx = px / orb_r
                sny = py / orb_r
                snz = math.sqrt(max(0.0, 1.0 - min(1.0, snx * snx + sny * sny)))

                # Sphere lighting
                lx, ly, lz = -0.35, -0.45, 0.82
                diff = max(0.0, snx * lx + sny * ly + snz * lz)
                spec = max(0.0, snx * -0.28 + sny * -0.42 + snz * 0.86) ** 24
                rim = (1.0 - snz) ** 2.6

                # Base metallic dark-emerald sphere
                sr = 12 + 24 * diff + 46 * rim + 95 * spec
                sg = 32 + 128 * diff + 185 * rim + 215 * spec
                sb = 18 + 44 * diff + 72 * rim + 115 * spec

                # Glowing Xbox-style curved X slashes carved across the sphere
                ax = abs(snx)
                # Slightly curved diagonal ribbon geometry
                curve_y = sny + 0.06 * (ax * ax)
                d1 = abs(curve_y - (0.98 * snx))
                d2 = abs(curve_y + (0.98 * snx))
                slash_w = 0.195 - 0.055 * (1.0 - min(1.0, math.hypot(snx, sny)))
                # Taper near top/bottom poles for crisp X look
                envelope = 1.0 - smoothstep(0.68, 0.96, abs(sny))
                in_slash1 = (1.0 - smoothstep(slash_w - 0.03, slash_w + 0.03, d1)) * envelope
                in_slash2 = (1.0 - smoothstep(slash_w - 0.03, slash_w + 0.03, d2)) * envelope
                slash = max(in_slash1, in_slash2)

                # Inner bright glow core inside the X
                core1 = (1.0 - smoothstep(slash_w * 0.42, slash_w * 0.92, d1)) * envelope
                core2 = (1.0 - smoothstep(slash_w * 0.42, slash_w * 0.92, d2)) * envelope
                core = max(core1, core2)

                # Outer neon halo along slash edges
                halo = max(
                    math.exp(-((d1 - slash_w) / 0.08) ** 2),
                    math.exp(-((d2 - slash_w) / 0.08) ** 2),
                ) * envelope * 0.55

                sr += 30 * halo
                sg += 145 * halo
                sb += 50 * halo

                if slash > 0.0:
                    xr = 62 + 178 * core
                    xg = 225 + 30 * core
                    xb = 96 + 135 * core
                    sr = sr * (1.0 - slash) + xr * slash
                    sg = sg * (1.0 - slash) + xg * slash
                    sb = sb * (1.0 - slash) + xb * slash

                # Subtle bevel rim border
                border = math.exp(-((pd - (orb_r - 3.0)) / 3.2) ** 2) * 0.85
                sr = sr * (1.0 - border) + 128 * border
                sg = sg * (1.0 - border) + 250 * border
                sb = sb * (1.0 - border) + 148 * border

                r = r * (1.0 - orb_alpha) + sr * orb_alpha
                g = g * (1.0 - orb_alpha) + sg * orb_alpha
                b = b * (1.0 - orb_alpha) + sb * orb_alpha

            # Outer subtle top specular sheen
            sheen = max(0.0, (-ny - 0.15) * 0.12) * max(0.0, 1.0 - abs(nx) * 0.8)
            r += 10 * sheen
            g += 38 * sheen
            b += 18 * sheen

            rows.extend((clamp(r), clamp(g), clamp(b), 255))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(rows), level=6)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    OUT.write_bytes(png)
    print(f"Generated {OUT} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
