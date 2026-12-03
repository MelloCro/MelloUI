"""The map fog's three pictures (2.1.107; the user's picks of mapfog_sketch, 2026-12-01: "C and 1" -- C Night, the dark
cloud over land not explored; 1 Blows away, the fog thinning from where you walked in), drawn here from numbers alone:

  MelloUI_Map/Media/Fog/night.tga   the fog's ground: the sketch's one dark blue
  MelloUI_Map/Media/Fog/cloud.tga   the drifting cloud: four octaves of value noise on a lattice that wraps, so the
                                    picture tiles (the map lays it by the world's own coordinates, REPEAT); its colour
                                    the sketch's blue grey, its alpha the cloud
  MelloUI_Map/Media/Fog/hole.tga    the discovery's clearing, a mask: clear in the middle, full at its rim (its edge
                                    texels full, so a mask clamped to its edge stays full past it); the map grows it

    python Tools/map_fog_art.py [--check]
"""
import math
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "MelloUI_Map", "Media", "Fog")

NIGHT = (13, 19, 33)            # the sketch's FOG.C.base
CLOUD = (96, 118, 160)          # ... and its wisps
CLOUD_PX = 256
HOLE_PX = 64
HOLE_CLEAR = 0.3                # the clearing: none of the fog out to this share of its radius, all of it at the rim


def tga(w, h, at):
    """32-bit uncompressed TGA, top-left origin; at(x, y) -> (r, g, b, a)"""
    head = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28)
    body = bytearray()
    for y in range(h):
        for x in range(w):
            r, g, b, a = at(x, y)
            body += bytes((b, g, r, a))
    return head + bytes(body)


def smooth(v):
    v = min(1.0, max(0.0, v))
    return v * v * (3 - 2 * v)


def cloud():
    seed = [7]

    def rnd():
        seed[0] = (seed[0] * 1664525 + 1013904223) & 0xFFFFFFFF
        return seed[0] / 4294967296.0

    octaves = [4, 8, 16, 32]
    grids = [[rnd() for _ in range(n * n)] for n in octaves]

    def at(g, n, u, v):
        x0, y0 = int(math.floor(u)) % n, int(math.floor(v)) % n
        x1, y1 = (x0 + 1) % n, (y0 + 1) % n
        fx, fy = u - math.floor(u), v - math.floor(v)
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a, b, e, f = g[y0 * n + x0], g[y0 * n + x1], g[y1 * n + x0], g[y1 * n + x1]
        return a + (b - a) * fx + (e - a) * fy + (a - b - e + f) * fx * fy

    def px(x, y):
        v, amp, tot = 0.0, 0.5, 0.0
        for g, n in zip(grids, octaves):
            v += at(g, n, x / CLOUD_PX * n, y / CLOUD_PX * n) * amp
            tot += amp
            amp *= 0.5
        v = min(1.0, max(0.0, (v / tot - 0.38) * 2.6))
        return CLOUD + (int(round(v * 255)),)

    return tga(CLOUD_PX, CLOUD_PX, px)


def hole():
    mid = (HOLE_PX - 1) / 2.0

    def px(x, y):
        r = math.hypot(x - mid, y - mid) / mid
        return (255, 255, 255, int(round(smooth((r - HOLE_CLEAR) / (1 - HOLE_CLEAR)) * 255)))

    return tga(HOLE_PX, HOLE_PX, px)


def main():
    check = "--check" in sys.argv[1:]
    want = {"night.tga": tga(8, 8, lambda x, y: NIGHT + (255,)), "cloud.tga": cloud(), "hole.tga": hole()}
    stale = []
    for name, data in sorted(want.items()):
        path = os.path.join(OUT, name)
        old = open(path, "rb").read() if os.path.isfile(path) else None
        if old != data:
            stale.append(name)
            if not check:
                os.makedirs(OUT, exist_ok=True)
                open(path, "wb").write(data)
    if check:
        print("map fog art: %s" % ("up to date" if not stale else "stale: " + ", ".join(stale)))
        sys.exit(1 if stale else 0)
    print("map fog art: %d written" % len(stale))


if __name__ == "__main__":
    main()
