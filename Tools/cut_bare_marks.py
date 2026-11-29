"""The map's bare marks (2.1.98; the user, 2026-11-28: "i just wanted you to take the current icons that we had, remove
the background and border, to make them cleaner like we did with rare icons and chests"): each map pin's picture --
MelloUI's round one (its coloured disc and dark rim) and Oldschool's square one (its iron frame and painted backdrop) --
cut to the thing it shows (the door, the raid's door, the ship, the zeppelin, the wing, the mailbox), each fitted to
the same share of its square (FILL), as mark_<kind>: the masters Tools/make_icons.py turns into the icons, their
sizes and their shades (the "marks" group: the dark shade round a shape, as the bare rares' skull). Default keeps
the game's own pictures
(Core/Skin.lua).

The cut: the backdrop's colour read in a band just inside the frame or rim, then a fill from that band inward through
pixels each close to the one it came from (a painted gradient and grain pass, the object's dark outline stops it) and
not too far from the band's colour; what the fill leaves is the object. Small specks go; enclosed pockets of the
backdrop's colour go too where a kind asks (the gaps between a ship's sails), never a door's own portal.

    python Tools/cut_bare_marks.py            the masters and a preview (BuildData/output/bare_marks_preview.png)
"""
import os
import sys
from collections import deque

import cv2
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import OUTPUT, master  # noqa: E402

ARTS = os.path.dirname(os.path.dirname(master("x")))   # (Tools/make_icons.py's icons_v2 and icons_oldschool beside it)
MODERN = os.path.join(ARTS, "icons_v2", "out")
OLDSCHOOL = os.path.join(ARTS, "icons_oldschool", "png128")
OUT_MODERN = os.path.join(MODERN, "marks", "png128")
PREVIEW = os.path.join(OUTPUT, "bare_marks_preview.png")

# kind: (MelloUI's picture, its group folder, pockets of the backdrop's colour inside the object cut too)
KINDS = {
    "dungeon": ("pin_dungeon", "pins", False),
    "raid": ("pin_raid", "pins", False),
    "boat": ("pin_boat", "pins", True),
    "zeppelin": ("pin_zeppelin", "pins", True),
    "flight": ("svc_flight", "services", True),
    # (the user, 2026-11-28: "remove the border and background of mailbox icon") the town marks' mailbox
    "mail": ("svc_mail", "services", True),
}
SIZE = 128
# the round pictures: the disc's middle and the radius the dark rim ends at; the seed band just inside it
ROUND_IN, ROUND_SEED = 55.5, (50.0, 55.0)
# the square pictures: the iron frame's width; the seed band just inside it
SQUARE_IN, SQUARE_SEED = 16, (17, 21)
STEP = 34.0      # a pixel joins the fill when this close (RGB) to the one it came from ...
FAR = 120.0      # ... and this close to the band's colour
POCKET = 46.0    # an enclosed pocket this close to the band's colour is backdrop (where a kind asks)
# (the user, 2026-11-28: "make sure that the icon sizes are matched") every cut thing fitted to this share of its
# square on its long side, in the middle -- the bare rares' skull and chest fill 0.94 to 1.0 of theirs; cut where
# they stood, the marks filled 0.61 to 0.80 (Oldschool's frame wider than Modern's rim, a ship wider than a door)
FILL = 0.94
SPECK = 10       # object pieces under this many pixels go ...
SHARE = 0.12     # ... and those under this share of the biggest (a disc's shine arc left over)
GRAB_ROUNDS = 8  # Oldschool's painted pictures: GrabCut's rounds (their outlines too soft for the fill)
# where the object wears the backdrop's own colours (Oldschool's zeppelin: its wooden gondola and the balloon's shaded
# underside on the ochre, all about (80, 45, 5)), its outline traced by hand (points at 128 px, along its thick dark
# line): the cut keeps what lies 2 px inside, drops what lies 3 px outside, and finds the edge between -- the balloon
# with its nose and tail fins, the hull with its prow, the middle struts, the two ropes (the ochre between them stays
# out)
# (the user, of the first cut: "the right side of the dungeon entrance locations and raid entrance is being cut off")
# Oldschool's doors: their right-hand stones are shaded as dark as the backdrop, so the arch is traced too -- one
# shape for both (the raid's door is the dungeon's in green), mirrored about the middle, the steps at its foot
ARCH = [(56, 19), (72, 19), (83, 23), (92, 28), (98, 35), (102, 42), (104, 50), (104, 94), (107, 95), (107, 112),
        (21, 112), (21, 95), (24, 94), (24, 50), (26, 42), (30, 35), (36, 28), (45, 23)]
HINTS = {"dungeon": [ARCH], "raid": [ARCH], "zeppelin": [
    [(13, 58), (20, 51), (30, 38), (44, 26), (60, 19), (76, 18), (90, 22), (97, 28), (110, 26), (111, 33), (104, 38),
     (108, 44), (104, 50), (110, 69), (98, 63), (93, 57), (84, 64), (72, 68), (56, 70), (42, 68), (30, 63), (20, 62)],
    [(32, 92), (38, 88), (40, 81), (56, 80), (78, 79), (91, 80), (94, 85), (91, 92), (85, 100), (80, 106), (60, 108),
     (48, 104), (42, 97), (33, 96)],
    [(66, 64), (80, 64), (80, 81), (66, 81)],
    [(40, 66), (45, 66), (48, 80), (43, 80)],
    [(85, 64), (90, 64), (93, 80), (88, 80)],
]}
TRACE_IN, TRACE_OUT = 2, 3


def interior_and_seed(shape):
    yy, xx = np.mgrid[0:SIZE, 0:SIZE].astype(np.float64)
    if shape == "round":
        d = np.hypot(xx - (SIZE - 1) / 2, yy - (SIZE - 1) / 2)
        return d < ROUND_IN, (d >= ROUND_SEED[0]) & (d < ROUND_SEED[1])
    inset = np.minimum(np.minimum(xx, yy), np.minimum(SIZE - 1 - xx, SIZE - 1 - yy))
    return inset >= SQUARE_IN, (inset >= SQUARE_SEED[0]) & (inset < SQUARE_SEED[1])


def grab(rgb, inside, seed, dist, hints=()):
    """Oldschool's painted backdrops (grain, vignette, soft outlines): OpenCV's GrabCut from the frame as backdrop for
    certain, the band's colour as backdrop likely, the rest as object likely"""
    mask = np.full(inside.shape, cv2.GC_PR_FGD, np.uint8)
    mask[dist < FAR * 0.35] = cv2.GC_PR_BGD
    mask[~inside | seed] = cv2.GC_BGD
    if hints:
        # a traced outline: certain inside, certain outside, the cut decides the band between
        shape = np.zeros(inside.shape, np.uint8)
        for pts in hints:
            cv2.fillPoly(shape, [np.array(pts, np.int32)], 1)
        shape = shape.astype(bool)
        mask[:] = cv2.GC_BGD
        mask[ndi.binary_dilation(shape, iterations=TRACE_OUT) & inside] = cv2.GC_PR_FGD
        mask[ndi.binary_erosion(shape, iterations=TRACE_IN)] = cv2.GC_FGD
    bgd, fgd = np.zeros((1, 65), np.float64), np.zeros((1, 65), np.float64)
    cv2.grabCut(np.ascontiguousarray(rgb[..., ::-1].astype(np.uint8)), mask, None, bgd, fgd, GRAB_ROUNDS,
                cv2.GC_INIT_WITH_MASK)
    return inside & ((mask == cv2.GC_FGD) | (mask == cv2.GC_PR_FGD))


def cut(img, shape, pockets, hints=()):
    rgba = np.asarray(img.convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)).astype(np.float64)
    rgb, alpha = rgba[..., :3], rgba[..., 3]
    inside, seed = interior_and_seed(shape)
    band = rgb[seed & (alpha > 200)]
    med = np.median(band, axis=0)
    dist = np.linalg.norm(rgb - med, axis=2)
    if shape == "square":
        # (GrabCut decides the pockets itself: the clean-up's backdrop-colour rule would take the gondola again)
        return finish(rgb, alpha, grab(rgb, inside, seed, dist, hints) & (alpha > 8), inside, dist, False)
    # the seeds: the band's pixels of the backdrop (an object reaching into the band is no seed)
    spread = np.median(np.linalg.norm(band - med, axis=1))
    seeds = seed & (dist < max(3 * spread, 24.0)) & (alpha > 200)
    bg = np.zeros((SIZE, SIZE), bool)
    q = deque()
    for y, x in zip(*np.nonzero(seeds)):
        bg[y, x] = True
        q.append((y, x))
    while q:
        y, x = q.popleft()
        c = rgb[y, x]
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < SIZE and 0 <= nx < SIZE and not bg[ny, nx] and inside[ny, nx] and dist[ny, nx] < FAR \
                    and np.linalg.norm(rgb[ny, nx] - c) < STEP:
                bg[ny, nx] = True
                q.append((ny, nx))
    return finish(rgb, alpha, inside & ~bg & (alpha > 8), inside & ~bg, dist, pockets)


def finish(rgb, alpha, obj, open_, dist, pockets):
    """the object's mask cleaned (pockets of backdrop, specks, leftovers), then cut out with a soft edge"""
    if pockets:
        lab, n = ndi.label(open_ & (dist < POCKET))
        for i in range(1, n + 1):
            part = lab == i
            if part.sum() >= 4:
                obj &= ~part
    lab, n = ndi.label(obj)
    if n:
        sizes = ndi.sum(obj, lab, index=np.arange(1, n + 1))
        obj = np.isin(lab, 1 + np.nonzero((sizes >= SPECK) & (sizes >= SHARE * sizes.max()))[0])
    # a soft edge: the mask at four times the size, smoothed a little, back down with the picture
    m = Image.fromarray((obj * 255).astype(np.uint8)).resize((SIZE * 4, SIZE * 4), Image.BILINEAR)
    m = np.asarray(m).astype(np.float64) / 255
    m = ndi.gaussian_filter(m, 1.2)
    m = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.LANCZOS)) / 255.0
    out = np.dstack([rgb, np.clip(m * alpha, 0, 255)])
    out[out[..., 3] < 2] = 0
    return fit(Image.fromarray(out.round().astype(np.uint8), "RGBA"))


def fit(img):
    """the cut thing at FILL of the square on its long side, in its middle"""
    a = np.asarray(img)[..., 3]
    ys, xs = np.nonzero(a > 16)
    if not len(xs):
        return img
    pad = 2   # (its soft edge kept)
    box = (max(xs.min() - pad, 0), max(ys.min() - pad, 0), min(xs.max() + 1 + pad, SIZE), min(ys.max() + 1 + pad, SIZE))
    part = img.crop(box)
    k = FILL * SIZE / (max(xs.max() - xs.min(), ys.max() - ys.min()) + 1)
    part = part.resize((max(1, round(part.width * k)), max(1, round(part.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    out.alpha_composite(part, ((SIZE - part.width) // 2, (SIZE - part.height) // 2))
    return out


def cave_arch(door):
    """(the user, 2026-11-28: "add cave entrance marks too", their pick "Dark arch") a cave's mouth: the dungeon door's
    cut arch with its portal turned to the dark of a cave -- every blue, glowing
    pixel to a deep brown-black by its own light, the stone kept"""
    a = np.asarray(door).astype(np.float64)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    portal = (b > r + 35) & (b > 70) & (a[..., 3] > 0)
    # (the whole opening: the portal, the holes in it and its white glow round it)
    portal = ndi.binary_dilation(ndi.binary_fill_holes(portal), iterations=2) & (a[..., 3] > 0)
    lum = (0.3 * r + 0.59 * g + 0.11 * b) / 255
    dark = np.stack([22 + 26 * lum, 18 + 20 * lum, 16 + 14 * lum], axis=-1)
    out = a.copy()
    out[portal, :3] = dark[portal] * 0.6
    out[portal, 3] = 255
    return Image.fromarray(out.round().astype(np.uint8), "RGBA")


def main():
    os.makedirs(OUT_MODERN, exist_ok=True)
    rows = []
    for kind, (name, group, pockets) in KINDS.items():
        modern = Image.open(os.path.join(MODERN, group, "png128", name + ".png"))
        old = Image.open(os.path.join(OLDSCHOOL, name + ".png"))
        a = cut(modern, "round", pockets)
        b = cut(old, "square", pockets, HINTS.get(kind, ()))
        a.save(os.path.join(OUT_MODERN, "mark_" + kind + ".png"))
        b.save(os.path.join(OLDSCHOOL, "mark_" + kind + ".png"))
        rows.append((modern, a, old, b))
        if kind == "dungeon":
            ca, cb = cave_arch(a), cave_arch(b)
            ca.save(os.path.join(OUT_MODERN, "mark_cave.png"))
            cb.save(os.path.join(OLDSCHOOL, "mark_cave.png"))
            rows.append((modern, ca, old, cb))
    # the preview: each kind's pictures before and after, on a light and a dark ground
    cell = 132
    sheet = Image.new("RGBA", (cell * 6, cell * len(rows)), (0, 0, 0, 255))
    for r, (m0, m1, o0, o1) in enumerate(rows):
        for c, (im, ground) in enumerate(((m0, (70, 70, 70)), (m1, (214, 200, 160)), (m1, (60, 70, 50)),
                                          (o0, (70, 70, 70)), (o1, (214, 200, 160)), (o1, (60, 70, 50)))):
            tile = Image.new("RGBA", (cell - 4, cell - 4), ground + (255,))
            tile.alpha_composite(im.convert("RGBA").resize((cell - 4, cell - 4), Image.LANCZOS))
            sheet.paste(tile, (c * cell + 2, r * cell + 2))
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    sheet.save(PREVIEW)
    print("cut %d kinds; masters in %s and %s; preview %s" % (len(rows), OUT_MODERN, OLDSCHOOL, PREVIEW))


if __name__ == "__main__":
    main()
