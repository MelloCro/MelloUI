"""
The durability figure in Oldschool's look, AS CHATGPT PAINTED IT (2.1.117; the user's pick "2. Durability figure: A"
of the concept concept_durability_DF0: an iron knight on a dark stone plaque in its iron frame with brass caps, a worn
piece glowing gold, a broken one red). Plan: docs/plans/durability-battleground-book.md.

ChatGPT painted the pieces to build with (the orders DF1 and DF2, the design chat, 2026-12-09:
masters/gilded_chronicle/production/durability_pieces_take2, on a transparent ground): the empty plaque; the knight
without weapons on his plaque three times, line for line the same, in iron, all worn (gold) and all broken (red); the
sword and the kite shield three times each. Nothing is redrawn or recoloured here: each part is cut from the
painting and laid as made, then stored at DENSITY px a unit (one resample with a good filter: the client draws an
addon file with no mipmaps, so a piece stored much bigger than it is drawn turns to specks -- docs/DESIGN-STANDARD.md;
the plaque's layers are resampled on the plaque's own grid, so the slot pieces stay registered on the knight) --
  * the base: the iron knight on his plaque, whole;
  * a slot's worn or broken piece (the game's eight armour slots: head, shoulders, chest, waist, legs, feet, wrists,
    hands): the gold or red knight's own pixels where his figure is (its colour tells it from the stone), in that
    slot's part of the body, cut from his plaque laid over the iron one (the three knights matched by their edges);
  * the iron hands (cut from the base where the fists are lighter than the stone), laid again over a held sword;
  * the swords and the shields as made, at the concept's share of the knight's height (the sword 0.365, the shield
    0.32), the sword's grip on the knight's right fist, the shield over his left (a second sword there, mirrored,
    when the off hand holds a weapon).

  Media/Durability/figure.tga   the base, the slot pieces, the hands, the swords and the shields
  Media/DurabilityBook.lua      their numbers (ns.DurabilityBookData), read by Modules/DurabilityBook.lua

    python Tools/make_book_durability.py             write them
    python Tools/make_book_durability.py --check     exit 1 unless every file is up to date
    python Tools/make_book_durability.py --look      also write a look of the states (BuildData/output)
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

from make_book_tooltip import lua, r4, tga
from paths import ADDON, MASTERS, OUTPUT

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MASTER = "durability_pieces_take2"
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Durability")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "DurabilityBook.lua")
LOOK = os.path.join(OUTPUT, "durability_book", "states_look.png")

HEIGHT = 75.0          # the game's DurabilityFrame (Blizzard_DurabilityFrame.xml: 60 x 75): the plaque as tall
SWORD_SHARE = 0.365    # the concept's sword, tip to pommel, over the knight's height (concept A, the large one)
SHIELD_SHARE = 0.32    # the concept's shield's height over the knight's
SHIELD_DOWN = 0.10     # the shield's middle under the left fist, a share of the knight's height (the concept's)
PAD = 2                # px between parts in the sheet (each part's edge repeated into it)
DENSITY = 2.0          # px of the file a UI unit (the standard's ~2, never over 2.8)
SHEET_W = 512

STATES = ("iron", "worn", "broken")
# the game's armour slots (INVENTORY_ALERT_STATUS_SLOTS 1-8), each with its seeds on the iron knight's plaque (px: x0,
# y0, x1, y1, inside that slot's plates): the figure is shared out from them along the plates' own seams (a watershed
# over the iron knight's edges), so a piece ends where its plate does
SLOTS = (
    ("head", [(145, 50, 170, 95)]),
    ("shoulders", [(85, 120, 108, 140), (208, 120, 232, 140)]),
    ("chest", [(135, 130, 180, 185)]),
    ("waist", [(122, 214, 192, 223)]),
    ("legs", [(125, 240, 190, 270), (112, 300, 138, 330), (178, 300, 204, 330)]),
    ("feet", [(105, 362, 130, 420), (185, 362, 212, 420)]),
    ("wrists", [(70, 178, 94, 232), (221, 178, 246, 232)]),
    ("hands", [(60, 248, 77, 264), (240, 248, 257, 264)]),
)


def pieces(m):
    """the sheet's parts by their alpha: [(x0, y0, x1, y1)] left to right, top row first"""
    al = m[..., 3] > 128
    lab, n = ndimage.label(al)
    boxes = []
    for s in ndimage.find_objects(lab):
        h, w = s[0].stop - s[0].start, s[1].stop - s[1].start
        if h * w > 2000:
            boxes.append((s[1].start, s[0].start, s[1].stop, s[0].stop))
    boxes.sort(key=lambda b: (b[1] > 560, b[0]))
    assert len(boxes) == 10, "the sheet's ten parts, found %d" % len(boxes)
    return boxes


def lum(p):
    return p[..., :3] @ np.array([0.3, 0.59, 0.11])


def register(base, other):
    """other's offset onto base (dx, dy: base x = other x - dx), by the figures' edges"""
    def grad(p):
        L = lum(p)
        return np.hypot(ndimage.sobel(L, 0), ndimage.sobel(L, 1))
    gb, go = grad(base), grad(other)
    wy0, wy1, wx0, wx1 = 60, 430, 50, 260
    ref = gb[wy0:wy1, wx0:wx1]
    ref = (ref - ref.mean()) / ref.std()
    best = None
    for dy in range(-12, 13):
        for dx in range(-12, 13):
            c = go[wy0 + dy:wy1 + dy, wx0 + dx:wx1 + dx]
            if c.shape != ref.shape:
                continue
            c = (c - c.mean()) / (c.std() + 1e-6)
            v = float((c * ref).mean())
            if best is None or v > best[0]:
                best = (v, dx, dy)
    return best


def shifted(p, dx, dy, shape):
    """other's pixels at the base's places (transparent where it has none)"""
    out = np.zeros(shape[:2] + (4,), np.float32)
    H, W = shape[:2]
    for y in range(H):
        sy = y + dy
        if 0 <= sy < p.shape[0]:
            x0, x1 = max(0, -dx), min(W, p.shape[1] - dx)
            out[y, x0:x1] = p[sy, x0 + dx:x1 + dx]
    return out


def coloured(p):
    """the gold or red knight's figure: his colour tells it from the stone (a soft edge one px out)"""
    rgb = p[..., :3]
    mx, mn = rgb.max(-1), rgb.min(-1)
    sat = (mx - mn) / (mx + 1)
    L = lum(p)
    m = (sat > 0.5) & (L > 40)
    m[:30, :] = m[-30:, :] = False
    m[:, :30] = m[:, -30:] = False
    m = ndimage.binary_closing(m, iterations=2)
    m = ndimage.binary_fill_holes(m)
    lab, n = ndimage.label(m)
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    keep = np.isin(lab, [i + 1 for i, s in enumerate(sizes) if s > 150])
    return keep


FIST_BOXES = ((38, 232, 100, 288), (216, 232, 280, 288))   # where the iron fists lie on the base (px)


def fists(p):
    """the iron fists on the base: lighter than the stone, in their boxes"""
    L = lum(p)
    m = np.zeros(L.shape, bool)
    for x0, y0, x1, y1 in FIST_BOXES:
        box = L[y0:y1, x0:x1] > 58
        box = ndimage.binary_closing(box, iterations=2)
        box = ndimage.binary_fill_holes(box)
        lab, n = ndimage.label(box)
        if n:
            sizes = ndimage.sum(box, lab, range(1, n + 1))
            box = lab == (int(np.argmax(sizes)) + 1)
        m[y0:y1, x0:x1] |= box
    return m


def slot_labels(mask, base):
    """each figure pixel's slot (1-8 in SLOTS' order; 0 off the figure): flooded from the seeds over the iron knight's
    edges (a seam is a ridge the floods meet on)"""
    L = ndimage.gaussian_filter(lum(base), 0.8)
    edges = np.hypot(ndimage.sobel(L, 0), ndimage.sobel(L, 1))
    elev = np.clip(edges / max(1.0, np.percentile(edges[mask], 99)) * 255, 0, 255).astype(np.uint8)
    markers = np.zeros(mask.shape, np.int16)
    off = len(SLOTS) + 1
    markers[~ndimage.binary_dilation(mask, iterations=3)] = off   # (the stone round the figure)
    for i, (_, boxes) in enumerate(SLOTS):
        for x0, y0, x1, y1 in boxes:
            markers[y0:y1, x0:x1] = i + 1
    lab = ndimage.watershed_ift(elev, markers).astype(np.int32)
    lab[lab == off] = 0
    # (a figure pixel the floods left to the stone: the nearest slot's)
    missing = mask & (lab == 0)
    if missing.any():
        idx = ndimage.distance_transform_edt(lab == 0, return_distances=False, return_indices=True)
        lab = np.where(missing, lab[idx[0], idx[1]], lab)
    return np.where(mask, lab, 0)


def soft(mask):
    """alpha of a cut: the mask one px out, its edge softened"""
    m = ndimage.binary_dilation(mask, iterations=1).astype(np.float32)
    return np.clip(ndimage.gaussian_filter(m, 0.6) * 1.15, 0, 1)


def cut(p, alpha):
    """the part's own px where alpha is, trimmed to them: (array, x0, y0)"""
    ys, xs = np.nonzero(alpha > 0.02)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    out = p[y0:y1, x0:x1].copy()
    out[..., 3] = np.minimum(out[..., 3], alpha[y0:y1, x0:x1] * 255)
    return out, int(x0), int(y0)


def blade(p):
    """a sword's grip (its middle between the pommel's top and the guard's row) and its length, px of the piece"""
    al = p[..., 3] > 128
    ys, xs = np.nonzero(al)
    top = ys.min()
    widths = al.sum(1)
    upper = int(top + (ys.max() - top) * 0.3)
    guard = top + int(np.argmax(widths[top:upper]))
    py, gy = top + 4, guard
    px = float(xs[ys <= top + 8].mean())
    gx = float(np.nonzero(al[guard])[0].mean())
    tip_y = ys.max()
    tip_x = float(xs[ys >= tip_y - 4].mean())
    grip = ((px + gx) / 2.0, (py + gy) / 2.0)
    length = float(np.hypot(tip_x - px, tip_y - py))
    return grip, length


def resample(a, f):
    """an RGBA part resized by f (premultiplied, Lanczos): float array"""
    im = Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA").convert("RGBa")
    w, h = max(1, int(round(im.width * f))), max(1, int(round(im.height * f)))
    return np.asarray(im.resize((w, h), Image.LANCZOS).convert("RGBA")).astype(np.float32)


def on_plaque(parts, size, f):
    """the plaque's own parts (base, slot pieces, hands: scale 1) resampled on the plaque's grid: each laid on a
    plaque-sized layer, the layer resized by f, the part cut from it again -- (array, left, top, 1.0) in the new px"""
    W, H = size
    out = {}
    for name, (a, left, top, s) in parts.items():
        if s != 1.0:
            continue
        layer = np.zeros((H, W, 4), np.float32)
        h, w = a.shape[:2]
        layer[top:top + h, left:left + w] = a
        small = resample(layer, f)
        al = small[..., 3]
        ys, xs = np.nonzero(al > 2)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        out[name] = (small[y0:y1, x0:x1], int(x0), int(y0), 1.0)
    return out


def figure_height(mask):
    ys = np.nonzero(mask.any(1))[0]
    return float(ys.max() - ys.min()), float(ys.min())


def build():
    m = np.asarray(Image.open(os.path.join(PROD, MASTER + ".png")).convert("RGBA")).astype(np.float32)
    boxes = pieces(m)
    empty, k_iron, k_worn, k_broken = boxes[:4]
    swords, shields = boxes[4:7], boxes[7:10]

    def crop(b):
        return m[b[1]:b[3], b[0]:b[2]]

    base = crop(k_iron)
    H, W = base.shape[:2]
    knights = {"worn": crop(k_worn), "broken": crop(k_broken)}
    regs = {}
    for state, p in knights.items():
        v, dx, dy = register(base, p)
        regs[state] = (r4(v), dx, dy)
        knights[state] = shifted(p, dx, dy, base.shape)

    parts = {}       # name -> (array, left px on the plaque, top px on the plaque, scale)
    parts["base"] = (base, 0, 0, 1.0)
    seen = {}
    figs = {state: coloured(p) for state, p in knights.items()}
    lab_all = slot_labels(figs["worn"] | figs["broken"], base)
    for state, p in knights.items():
        fig = figs[state]
        lab = np.where(fig, lab_all, 0)
        for i, (slot, _) in enumerate(SLOTS):
            a = soft(lab == i + 1)
            if a.max() <= 0:
                continue
            arr, x0, y0 = cut(p, a)
            parts["%s_%s" % (slot, state)] = (arr, x0, y0, 1.0)
            seen.setdefault(slot, []).append(state)
        if state == "worn":
            height, top = figure_height(fig)
    hands = fists(base)
    arr, x0, y0 = cut(base, soft(hands))
    parts["hands_iron"] = (arr, x0, y0, 1.0)
    # the fists' middles (px on the plaque): the sword's grip on the right one (the viewer's left), the shield on
    # the left one
    lab, n = ndimage.label(hands)
    cents = sorted(ndimage.center_of_mass(hands, lab, range(1, n + 1)), key=lambda c: c[1])
    assert len(cents) >= 2, "two fists, found %d" % len(cents)
    right_fist, left_fist = (cents[0][1], cents[0][0]), (cents[-1][1], cents[-1][0])

    grips = {}
    for state, b in zip(STATES, swords):
        p = crop(b)
        grip, length = blade(p)
        s = SWORD_SHARE * height / length
        parts["sword_%s" % state] = (p, right_fist[0] - grip[0] * s, right_fist[1] - grip[1] * s, s)
        grips[state] = (r4(grip[0] * s), r4(grip[1] * s), r4(length))
    for state, b in zip(STATES, shields):
        p = crop(b)
        s = SHIELD_SHARE * height / p.shape[0]
        w, h = p.shape[1] * s, p.shape[0] * s
        cx, cy = left_fist[0], left_fist[1] + SHIELD_DOWN * height
        cx = min(cx, W - 28 - w / 2.0)   # (inside the frame's inner edge)
        parts["shield_%s" % state] = (p, cx - w / 2.0, cy - h / 2.0, s)

    # stored at DENSITY px a unit: the plaque's layers on its grid, the swords and shields each by its own scale
    f = DENSITY * HEIGHT / H
    small = on_plaque(parts, (W, H), f)
    for name, (a, pl, pt, ps) in parts.items():
        if ps != 1.0:
            small[name] = (resample(a, f * ps), pl * f, pt * f, 1.0)
    for state in grips:
        g = grips[state]
        grips[state] = (r4(g[0] * f), r4(g[1] * f), g[2])
    right_fist = (right_fist[0] * f, right_fist[1] * f)
    left_fist = (left_fist[0] * f, left_fist[1] * f)
    raw_size = (W, H)
    H, W = small["base"][0].shape[:2]
    parts = small

    # the sheet: a shelf of parts
    order = sorted(parts, key=lambda k: (-parts[k][0].shape[0], k))
    x = y = shelf = 0
    rects = {}
    for k in order:
        a = parts[k][0]
        h, w = a.shape[:2]
        if x + w + 2 * PAD > SHEET_W:
            x, y, shelf = 0, y + shelf, 0
        rects[k] = (x + PAD, y + PAD, x + PAD + w, y + PAD + h)
        x += w + 2 * PAD
        shelf = max(shelf, h + 2 * PAD)
    sheet_h = 1
    while sheet_h < y + shelf:
        sheet_h *= 2
    sheet = np.zeros((sheet_h, SHEET_W, 4), np.float32)
    for k, (x0, y0, x1, y1) in rects.items():
        a = parts[k][0]
        sheet[y0 - PAD:y1 + PAD, x0 - PAD:x1 + PAD] = np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), mode="edge")
        sheet[y0 - PAD:y1 + PAD, x0 - PAD:x1 + PAD, 3] *= np.pad(np.ones(a.shape[:2]), PAD)

    data = {
        "file": "figure",
        "sheet": (SHEET_W, sheet_h),
        "plaque": (W, H),
        "k": r4(HEIGHT / H),
        "slots": [s for s, _ in SLOTS],
        # the fists' middles on the plaque (px: the right one -- the viewer's left -- then the left), and a sword's
        # grip in its piece at its scale (px): an off-hand sword is the main one mirrored, its grip on the left fist
        "fists": [r4(right_fist[0]), r4(right_fist[1]), r4(left_fist[0]), r4(left_fist[1])],
        "grips": {state: [g[0], g[1]] for state, g in grips.items()},
        # name = { x0, y0, x1, y1 (px of the sheet), left, top (px on the plaque), scale }
        "parts": {k: list(rects[k]) + [r4(parts[k][1]), r4(parts[k][2]), r4(parts[k][3])] for k in rects},
    }
    files = {
        os.path.join(OUT_DIR, "figure.tga"): tga(sheet),
        DATA: (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8"),
    }
    log = ["the plaque %d x %d px (%.4f units a px); the knights matched to the iron one: %s" % (W, H, HEIGHT / H, regs),
           "the knight %.0f px tall from %.0f; fists %s %s" % (height, top, right_fist, left_fist),
           "slot pieces: %s" % {s: v for s, v in seen.items()},
           "swords (grip x, y at scale; length px): %s" % grips,
           "sheet %d x %d, %d parts" % (SHEET_W, sheet_h, len(rects))]
    return files, log, parts, (W, H)


def look(parts, size):
    """the states side by side, as the dress lays them (iron; shoulders worn; shoulders, chest, legs worn and the
    hands broken; all broken), at the plaque's px"""
    W, H = size
    cases = [
        {},
        {"shoulders": "worn"},
        {"shoulders": "worn", "chest": "broken", "legs": "worn", "wrists": "worn", "sword": "worn"},
        {s: "broken" for s, _ in SLOTS} | {"sword": "broken", "shield": "broken"},
    ]
    out = Image.new("RGBA", ((W + 20) * len(cases), H + 20), (24, 20, 18, 255))
    for i, case in enumerate(cases):
        canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))

        def put(name):
            a, left, top, s = parts[name]
            im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
            if s != 1.0:
                im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
            canvas.alpha_composite(im, (int(round(left)), int(round(top))))
        put("base")
        for slot, _ in SLOTS:
            if slot != "hands" and case.get(slot):
                put("%s_%s" % (slot, case[slot]))
        put("sword_%s" % case.get("sword", "iron"))
        put("hands_%s" % case["hands"] if case.get("hands") else "hands_iron")
        put("shield_%s" % case.get("shield", "iron"))
        out.alpha_composite(canvas, (10 + i * (W + 20), 10))
    os.makedirs(os.path.dirname(LOOK), exist_ok=True)
    out.save(LOOK)
    return LOOK


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the durability figure (2.1.117: ChatGPT's paintings, used as made). Made by
-- Tools/make_book_durability.py (docs/plans/durability-battleground-book.md): do not edit by hand, run the tool again.
--   file, sheet: Media/Durability/<file>.tga and its size; plaque: the plaque's px (W, H); k: UI units a px (the
--   plaque as tall as the game's frame)
--   slots: the game's armour slots in INVENTORY_ALERT_STATUS_SLOTS' order (1-8)
--   fists: the right fist's and the left one's middles on the plaque (px); grips[state]: a sword's grip in its piece
--     at its scale (px), for the off hand's sword (the piece mirrored, its grip on the left fist)
--   parts[name] = { x0, y0, x1, y1 (px of the sheet), left, top (px on the plaque), scale (its px over a plaque px) }:
--     base (the iron knight on his plaque), <slot>_worn / <slot>_broken, hands_iron, sword_<state>, shield_<state>
--------------------------------------------------------------------------------
local _, ns = ...
ns.DurabilityBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a not in ("--check", "--look")]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, log, parts, size = build()
    stale = []
    for path, blob in sorted(files.items()):
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != blob:
            stale.append(path)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(blob)
    if check:
        if stale:
            print("%d of %d files out of date:" % (len(stale), len(files)))
            for path in stale:
                print("  " + path)
            return 1
        print("durability figure: %d files up to date" % len(files))
        return 0
    for line in log:
        print(line)
    print("wrote %d of %d files" % (len(stale), len(files)))
    if "--look" in args:
        print("look:", look(parts, size))
    return 0


if __name__ == "__main__":
    sys.exit(main())
