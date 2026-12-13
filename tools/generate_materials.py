"""Deterministic, seamless KINETIC PBR textures. Python standard library only.

Run from any directory: python tools/generate_materials.py
Original procedural assets, no third-party source imagery.
"""
from pathlib import Path
import math
import struct
import zlib

SIZE = 512
OUT = Path(__file__).resolve().parents[1] / "assets" / "textures"


def noise(x, y, seed=0):
    n = ((x % SIZE) * 374761393 + (y % SIZE) * 668265263 + seed * 1274126177) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) / 4294967295


def smooth(x, y, cell, seed):
    ix, iy = math.floor(x / cell), math.floor(y / cell)
    u, v = (x / cell) % 1, (y / cell) % 1
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    def at(a, b):
        return noise((a * cell) % SIZE, (b * cell) % SIZE, seed)
    return ((1-u)*at(ix, iy)+u*at(ix+1, iy))*(1-v)+((1-u)*at(ix, iy+1)+u*at(ix+1, iy+1))*v


def png(path, pixels):
    def chunk(name, data):
        return struct.pack(">I", len(data)) + name + data + struct.pack(">I", zlib.crc32(name + data))
    raw = b"".join(b"\0" + pixels[y*SIZE*4:(y+1)*SIZE*4] for y in range(SIZE))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


def generate(kind):
    height, colors, rough, metal = [], [], [], []
    for y in range(SIZE):
        for x in range(SIZE):
            grain = noise(x, y, 9)
            cloud = smooth(x, y, 64, 3) * 0.65 + smooth(x, y, 16, 2) * 0.35
            if kind == "concrete":
                seam = min(y % 128, 128-y % 128) < 2
                tie = math.hypot((x+32) % 128-64, (y+32) % 128-64) < 3
                pit = max(0, grain-0.94)*7
                h = cloud*0.10 + grain*0.012 - seam*0.045 - tie*0.08 - pit*0.045
                value = 0.78 + cloud*0.4 - pit*0.3 - seam*0.12 - tie*0.25
                color = [min(174, int(c*value)) for c in (136, 139, 138)]
                r, m = 0.77+grain*0.2, 0
            elif kind in ("steel", "gunmetal"):
                brush = noise(x, y//2, 5)*0.035 + noise(0, y, 8)*0.07
                chip = smooth(x, y, 8, 19) > 0.88 and grain > 0.72
                scratch = grain > 0.985 or (y % 91 == 0 and smooth(x, y, 32, 1) > 0.5)
                h = brush + scratch*0.03
                value = 0.6+cloud*0.8+brush
                base = (36, 38, 36) if kind == "steel" else (67, 72, 76)
                color = [int(c*value + chip*25 + scratch*8) for c in base]
                r, m = 0.38+cloud*0.25-chip*0.15, 0.72+chip*0.25
            elif kind == "grip":
                rib = (x+y//32*8) % 24 < 5
                scuff = max(0.0, smooth(x, y, 16, 27)-0.55)*2.5 if (x-y//3) % 37 < 13 else 0.0
                h = rib*0.045+grain*0.012-scuff*0.008
                color = [int(c*(0.7+cloud*0.6) + rib*3-scuff*8) for c in (65, 61, 54)]
                r, m = 0.88-scuff*0.2, 0.12
            else:
                stipple = ((x % 6-3)**2+(y % 6-3)**2) < 5
                h = stipple*0.055+grain*0.025
                color = [int(c*(0.8+cloud*0.4)+grain*4) for c in (23, 24, 24)]
                r, m = 0.85+grain*0.1, 0
            height.append(h)
            colors.extend((*color, 255))
            rough.append(r)
            metal.append(m)
    normal, orm = bytearray(), bytearray()
    for y in range(SIZE):
        for x in range(SIZE):
            i = y*SIZE+x
            dx = (height[y*SIZE+(x-1) % SIZE]-height[y*SIZE+(x+1) % SIZE])*2.2
            dy = (height[((y-1) % SIZE)*SIZE+x]-height[((y+1) % SIZE)*SIZE+x])*2.2
            length = math.sqrt(dx*dx+dy*dy+1)
            normal.extend((int((dx/length*0.5+0.5)*255), int((dy/length*0.5+0.5)*255), int((1/length*0.5+0.5)*255), 255))
            orm.extend((255, int(min(1, rough[i])*255), int(min(1, metal[i])*255), 255))
    for suffix, data in (("albedo", bytes(colors)), ("normal", normal), ("orm", orm)):
        png(OUT / f"{kind}_{suffix}.png", data)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for material in ("concrete", "steel", "grip", "polymer", "gunmetal"):
        generate(material)
        print(f"Generated {material}: albedo, normal, ORM ({SIZE}x{SIZE})")
