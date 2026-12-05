"""
The tooltip in the book's look (2.1.116; the user, 2026-12-05: "Remake the tooltip to follow the Theme ... ChatGPT has
to make the Concept for it, in the same way the Book Feature is made"; picked "B for 'With Parchment On' option and C
With the Parchment Turned off"; then, on the reskins, "are you trying to reskin the default tooltip or did you create it
from scratch?" -> "Yes, from scratch" -> "Build sketch 6"): sketch 6's pieces turned into the textures
MelloUI_Oldschool's TooltipPanel draws its OWN tooltip with, and the numbers it lays them by (Media/TooltipBook.lua).
Plan: docs/plans/book-tooltip.md (step 12).

The source is the approved sketch itself (the build matches the sketch): BuildData/output/book_tooltip_sketch/
tt_sketch6.py cuts every piece from ChatGPT's two concepts (tooltip_concepts/concept_b.jpg, concept_c.jpg) in concept
px; this tool takes those very arrays (Look6(key).c) and writes them out:
  - frame: the rim layer's four corners (one atlas) and four edges (each one seamless repeat), drawn over
  - shade: the same pieces' shading of the paper / stone, a MOD layer under the frame (white where nothing is shaded,
    and in the outer ring the fill never reaches); on B it also carries the paper's darkening toward the frame,
    measured on the concept (tt_sketch6.Look6.B_PAPER), the darker of the two kept as the sketch keeps it
  - fill: the paper / stone tile (B's evened to the concept's paper colour as the sketch evens it, then brought to the
    Character Book's page, BOOK_PAGE)
  - plate (B) / banner (C): the caps whole (their inner ends fading into the middle), the middle one repeat; C's gem
    as a grey layer the client colours (plus its highlights, an ADD layer)
  - rule: the concept's gold rule (three-slice: its ends whole, its middle one seamless repeat)
  - trough: the health bar's trough (three-slice: caps whole, the straight middle), the bar's red fill (seamless) and
    its grey (coloured by the client for a bar that is not an enemy's), each a whole file (a status bar lays its
    texture whole)
Every texture at concept px (P = 1 / PPU UI units a px: the sketch's scale), a 32-bit TGA on a power-of-two canvas.
A repeating piece carries one px of its own wrap round it (its slice margins: the client cuts it, Tiled, and the part
between them is exactly the repeat); the box it is laid in grows by that px on each side.
The face: Alegreya's Regular and SemiBold with their lining figures as the plain digits (the concepts' digits; the
game cannot ask a font for lnum), written beside the textures (OFL 1.1, no reserved name; its licence copied along).
Deterministic.

    python Tools/make_book_tooltip.py            write them (MelloUI_Oldschool/Media/Tooltip/, Media/TooltipBook.lua)
    python Tools/make_book_tooltip.py --check    exit 1 unless every file is up to date
"""
import importlib
import io
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

from paths import ADDON, OUTPUT

SKETCH = os.path.join(OUTPUT, "book_tooltip_sketch")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Tooltip")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TooltipBook.lua")
FONT_SRC = os.path.join(ADDON, "Media", "Fonts", "Alegreya")
SHADE_REACH = {"B": 100, "C": None}    # px: how far in the paper darkens toward the frame (B_PAPER's last distance)
# B's paper: the Character Book's page (MelloUI_Book/Media/Oldschool/character.tga, the right page's paper: median
# (230, 184, 124), measured 2026-12-05). The user, 2026-12-05: "the parchment option is so hard to read", then "Compare
# its brightness with the Character Book parchment": the concept's paper (253, 239, 193) was about 60 % brighter (linear
# light) and glared in the game; the fill's median is brought to the page, the darkening toward the frame along with it.
BOOK_PAGE = (230, 184, 124)


def sketch():
    sys.path.insert(0, SKETCH)
    sys.path.insert(0, os.path.join(SKETCH, "work"))
    return importlib.import_module("tt_sketch6"), importlib.import_module("lining_figures")


# ---------------------------------------------------------------- texture helpers
def img(a):
    return Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA")


def pot(n):
    p = 1
    while p < n:
        p *= 2
    return p


def tga(a):
    buf = io.BytesIO()
    img(a).save(buf, format="TGA")
    return buf.getvalue()


def r4(v):
    return round(float(v), 4)


def canvas(a, wrap_x=False, wrap_y=False):
    """the piece at the top left of a power-of-two canvas, the rest its own wrap along a repeating axis (else its edge
    texels): (canvas, its share across, its share down)"""
    h, w = a.shape[:2]
    W, H = pot(w), pot(h)
    c = np.pad(a, ((0, H - h), (0, 0), (0, 0)), mode="wrap" if wrap_y else "edge")
    c = np.pad(c, ((0, 0), (0, W - w), (0, 0)), mode="wrap" if wrap_x else "edge")
    return c, w / W, h / H


def bordered(a, wrap_x, wrap_y):
    """one px round the piece: its own wrap along a repeating axis, its edge texels across it (the slice margins)"""
    a = np.concatenate([a[:, -1:], a, a[:, :1]], axis=1) if wrap_x else np.pad(a, ((0, 0), (1, 1), (0, 0)), mode="edge")
    a = np.concatenate([a[-1:], a, a[:1]], axis=0) if wrap_y else np.pad(a, ((1, 1), (0, 0), (0, 0)), mode="edge")
    return a


class Out:
    def __init__(self, key):
        self.key = key.lower()
        self.files = {}

    def plain(self, name, a):
        """a piece drawn whole: its file, its size and share of the file"""
        c, u, v = canvas(a)
        self.files[os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": a.shape[1], "h": a.shape[0], "u": r4(u), "v": r4(v)}

    def tiled(self, name, a, wrap_x=True, wrap_y=False):
        """a repeating piece: one px of its wrap round it (the client's slice margins, 1 px each side)"""
        b = bordered(a, wrap_x, wrap_y)
        c, u, v = canvas(b, wrap_x, wrap_y)
        self.files[os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": b.shape[1], "h": b.shape[0], "u": r4(u), "v": r4(v),
                "margins": [1, 1, 1, 1]}

    def three(self, name, a, left, right):
        """a three-slice: its ends whole (left / right px), its middle repeated, one px of edge texels over and under"""
        b = np.pad(a, ((1, 1), (0, 0), (0, 0)), mode="edge")
        c, u, v = canvas(b)
        self.files[os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": b.shape[1], "h": b.shape[0], "u": r4(u), "v": r4(v),
                "margins": [left, 1, right, 1]}

    def whole_file(self, name, a, w, h):
        """a piece that is a whole file (a status bar maps its texture whole): resized to w by h px"""
        r = np.array(img(a).resize((w, h), Image.LANCZOS)).astype(np.float32)
        self.files[os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))] = tga(r)
        return {"file": "%s_%s" % (self.key, name), "w": a.shape[1], "h": a.shape[0], "u": 1, "v": 1}

    def atlas(self, name, pieces):
        """pieces drawn whole, side by side in one file: name -> {x, y, w, h}"""
        h = max(p.shape[0] for p in pieces.values())
        w = sum(p.shape[1] for p in pieces.values()) + 2 * (len(pieces) - 1)
        W, H = pot(w), pot(h)
        c = np.zeros((H, W, 4), np.float32)
        boxes, x = {}, 0
        for n, p in pieces.items():
            c[:p.shape[0], x:x + p.shape[1]] = p
            boxes[n] = [x, 0, p.shape[1], p.shape[0]]
            x += p.shape[1] + 2
        self.files[os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "W": W, "H": H, "boxes": boxes}


# ---------------------------------------------------------------- one look
def white_ring(mod, outer, inset):
    """the MOD layer's colour where it shades nothing: white (the client multiplies whatever lies under it), its
    alpha folded in; the outer ring the fill never reaches white too (the frame covers it)"""
    a = mod[..., 3:4] / 255
    rgb = mod[..., :3] * a + 255 * (1 - a)
    rgb = np.where((outer < inset)[..., None], 255.0, rgb)
    return np.dstack([rgb, np.full(mod.shape[:2], 255.0)])


def build_look(s6, key, files, log):
    L = s6.Look6(key)
    c, s = L.c, s6.LOOK[key]
    sp = s6.t4.SPEC[key]
    out = Out(key)
    cs, d = sp["cs"], sp["d"]
    P = s6.P
    # the fill's inset: past the deepest the art's own outline reaches in (the frame's opaque rim covers the rest)
    depth = 0
    for n in ("tl", "top", "left", "right", "bottom"):
        m = getattr(c, n + "_mod")[..., 3]
        if n in ("top", "bottom"):
            a = m if n == "top" else m[::-1]
            depth = max(depth, max(int(np.argmax(a[:, x] > 250)) for x in range(a.shape[1])))
        elif n in ("left", "right"):
            a = m if n == "left" else m[:, ::-1]
            depth = max(depth, max(int(np.argmax(a[y] > 250)) for y in range(a.shape[0])))
        else:
            depth = max(depth, max(int(np.argmax(m[y] > 250)) for y in range(m.shape[0])))
    inset = depth + 1
    assert inset < sp["rim"], "the fill would show past the rim"
    # the fill (B: evened to the concept's paper as the sketch evens it: no patch lighter than the paper's colour)
    fill = c.fill.copy()
    page = np.ones(3, np.float32)
    if key == "B":
        base = np.array(s6.Look6.B_PAPER[-1][1], np.float32)
        local = np.dstack([ndimage.gaussian_filter(fill[..., ch], 6, mode="wrap") for ch in range(3)])
        fill[..., :3] *= np.clip(base / np.maximum(local, 1), 0, 1)
        # then the whole paper brought to the book's page (its grain and its darkening toward the frame kept)
        page = np.array(BOOK_PAGE, np.float32) / np.median(fill[..., :3].reshape(-1, 3), 0)
        fill[..., :3] *= page
    data = {"P": r4(P), "inset": inset}
    data["fill"] = out.tiled("fill", fill, True, True)
    # the frame: corners whole, edges one repeat each
    frame = {"cs": cs, "d": d}
    frame["corners"] = out.atlas("corners", {n: getattr(c, n) for n in ("tl", "tr", "bl", "br")})
    for n in ("top", "bottom"):
        frame[n] = out.tiled(n, getattr(c, n), True, False)
    for n in ("left", "right"):
        frame[n] = out.tiled(n, getattr(c, n), False, True)
    data["frame"] = frame
    # the shade (MOD): the frame pieces' shading, B's paper darkening by distance folded in
    reach = SHADE_REACH[key]
    M = max(cs, reach or 0)
    D = max(d, reach or 0)
    if reach:
        ds = np.array([q for q, _ in s6.Look6.B_PAPER], np.float32)
        cols = np.array([q for _, q in s6.Look6.B_PAPER], np.float32) * page
        mean = fill[..., :3].reshape(-1, 3).mean(0)

        def target(dist):
            return np.dstack([np.interp(dist, ds, cols[:, ch]) / mean[ch] for ch in range(3)]) * 255
    yy, xx = np.mgrid[0:M, 0:M].astype(np.float32)
    shade = {}
    # the corners (M square): the corner piece at the outer corner, the edges' first columns / rows beside it (as
    # the sketch lays them: the edges start at cs), shade 1 elsewhere
    for n, fx, fy in (("tl", False, False), ("tr", True, False), ("bl", False, True), ("br", True, True)):
        sq = np.full((M, M, 4), 255.0, np.float32)
        sq[:, :, 3] = 255
        piece = getattr(c, n + "_mod")
        # build in TL orientation, then flip
        p = piece[:, ::-1] if fx else piece
        p = p[::-1] if fy else p
        # the edges beside it, their outer side first (row / column 0)
        hz = c.top_mod if not fy else c.bottom_mod[::-1]
        vt = c.left_mod if not fx else c.right_mod[:, ::-1]
        if M > cs:
            strip = hz[:, :M - cs] if not fx else hz[:, hz.shape[1] - (M - cs):][:, ::-1]
            sq[:hz.shape[0], cs:M] = white_ring(strip, np.broadcast_to(np.arange(hz.shape[0])[:, None], strip.shape[:2]), inset)
            strip = vt[:M - cs] if not fy else vt[vt.shape[0] - (M - cs):][::-1]
            sq[cs:M, :vt.shape[1]] = white_ring(strip, np.broadcast_to(np.arange(vt.shape[1])[None, :], strip.shape[:2]), inset)
        sq[:cs, :cs] = white_ring(p, np.minimum(xx[:cs, :cs], yy[:cs, :cs]), inset)
        if reach:
            sq[..., :3] = np.minimum(sq[..., :3], np.maximum(target(np.minimum(xx, yy)), 0))
            sq[..., :3] = np.where((np.minimum(xx, yy) < inset)[..., None], 255.0, sq[..., :3])
        sq[..., :3] = np.minimum(sq[..., :3], 255)
        sq = sq[:, ::-1] if fx else sq
        sq = sq[::-1] if fy else sq
        shade[n] = sq
    mod = {"m": M, "d": D}
    mod["corners"] = out.atlas("shade_corners", shade)
    roll = M - cs
    for n in ("top", "bottom", "left", "right"):
        piece = getattr(c, n + "_mod")
        horiz = n in ("top", "bottom")
        # in the top's orientation: rows from the outer side
        p = piece if n in ("top", "left") else (piece[::-1] if n == "bottom" else piece[:, ::-1])
        if not horiz:
            p = np.transpose(p, (1, 0, 2))
        outer = np.broadcast_to(np.arange(p.shape[0])[:, None], p.shape[:2])
        e = np.full((D, p.shape[1], 4), 255.0, np.float32)
        e[:p.shape[0]] = white_ring(p, outer, inset)
        if reach:
            dist = np.broadcast_to(np.arange(D, dtype=np.float32)[:, None], e.shape[:2])
            e[..., :3] = np.minimum(e[..., :3], target(dist))
            e[:inset, :, :3] = 255
        e[..., :3] = np.minimum(e[..., :3], 255)
        e = np.roll(e, -roll, axis=1)       # the edge starts M in; the sketch's starts at cs
        if not horiz:
            e = np.transpose(e, (1, 0, 2))
        e = e if n in ("top", "left") else (e[::-1] if n == "bottom" else e[:, ::-1])
        mod[n] = out.tiled("shade_" + n, e, horiz, not horiz)
    data["shade"] = mod
    # the plate / banner
    plate = {"rows": list(c.band_rows), "body": list(c.band_body), "feather": s6.FEATHER}
    plate["left"] = out.plain("cap_left", c.left_cap)
    plate["right"] = out.plain("cap_right", c.right_cap)
    plate["mid"] = out.tiled("plate_mid", c.mid, True, False)
    if key == "C":
        cap = c.left_cap
        rgb = cap[..., :3]
        r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
        m = ((b > g + 30) & (r > g + 10) & (cap[..., 3] > 100)).astype(np.float32)
        lum = rgb.mean(2) / 150.0
        grey = np.clip(lum, 0, 1)[..., None] * 255
        plate["gem"] = out.plain("gem", np.dstack([np.repeat(grey, 3, 2), m * 255]))
        lift = np.clip(lum - 1, 0, 1)[..., None] * 255
        plate["gemLift"] = out.plain("gem_lift", np.dstack([np.repeat(lift, 3, 2) * m[..., None], m * 255]))
        # the gem's own box in the cap (px: left, top, right, bottom): a unit's class emblem stands on it (step 13)
        ys, xs = np.nonzero(m)
        plate["gemBox"] = [int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1]
    data["plate"] = plate
    # the rule: ends whole, its middle one seamless repeat
    ends = s6.SEPARATOR["ends"]
    sep = c.separator
    midr = s6.tt.seamless_x(sep[:, ends:-ends])
    rule = np.concatenate([sep[:, :ends], midr, sep[:, -ends:]], axis=1)
    data["rule"] = dict(out.three("rule", rule, ends, ends), ends=ends)
    # the trough: caps whole, the straight middle; the bar's red and its grey
    La, Ra = c.trough_caps
    T = c.trough
    trough = np.concatenate([T[:, :La], c.trough_mid, T[:, T.shape[1] - Ra:]], axis=1)
    data["trough"] = dict(out.three("trough", trough, La, Ra), caps=[La, Ra], chan=list(c.trough_chan))
    red = s6.tt.seamless_x(c.red)
    red[..., 3] = 255
    # (a status bar lays its texture whole across the bar: a power-of-two file of its own, the red stretched along)
    data["red"] = out.whole_file("red", red, 512, 32)
    grey = red.copy()
    grey[..., :3] = np.clip(red[..., :3].mean(2, keepdims=True) / 140.0, 0, 1) * 255
    data["grey"] = out.whole_file("grey", grey, 512, 32)
    # the layout, concept px (the panel multiplies by P)
    lay = {k: v for k, v in s.items() if isinstance(v, (int, float)) and not isinstance(v, bool)}
    lay["bar"] = dict(s["bar"])
    lay["text"] = s["text"][1]
    lay["name"] = r4(s["name"][1])
    # the name's capitals centred on the plate's body (the user, 2026-12-05: "in the painted tooltip, the header text is
    # not centered vertically on the cloth": the sketch set C's 4.5 px over the cloth's middle; B's was on it)
    lay["name_mid"] = r4(s["plate_body"] + (plate["body"][1] - plate["body"][0]) / 2)
    data["layout"] = lay
    data["ink"] = list(s["ink"]) if s.get("ink") else None
    data["cream"] = list(s["cream"]) if s.get("cream") else None
    data["green"] = list(s["green"]) if s.get("green") else None
    data["shadow"] = bool(s["shadow"])
    files.update(out.files)
    log.append("%s: fill inset %d px, %d files" % (key, inset, len(out.files)))
    return data


def lua(v, ind=""):
    if isinstance(v, dict):
        inner = ind + "\t"
        parts = []
        for k in sorted(v, key=lambda x: (not isinstance(v[x], (int, float, str, bool)) or v[x] is None, str(x))):
            if v[k] is None:
                continue
            key = k if k.isidentifier() else '["%s"]' % k
            parts.append("%s%s = %s," % (inner, key, lua(v[k], inner)))
        return "{\n" + "\n".join(parts) + "\n" + ind + "}"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }"
    if isinstance(v, str):
        return '"%s"' % v
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (float, np.floating)):
        s = ("%.4f" % v).rstrip("0").rstrip(".")
        return s if s not in ("-0", "") else "0"
    return str(int(v))


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the book tooltip's art and numbers (2.1.116, sketch 6). Made by Tools/make_book_tooltip.py from
-- the approved sketch's pieces (docs/plans/book-tooltip.md, step 12): do not edit by hand, run the tool again.
--   b (Parchment on), c (off); every size in concept px, P UI units a px (the sketch's scale).
--   A piece: file (Media/Tooltip/<file>.tga), w, h (px), u, v (its share of the file); a repeating one has margins
--     (the client cuts it, Tiled: its box grows by one px each side). An atlas: W, H and each piece's box.
--   fill: the paper / stone, `inset` px in from the box. frame: corners (cs square) and edges (d deep), drawn over.
--   shade: the paper's / stone's shading (MOD), corners m square, edges d deep.
--   plate: caps whole, the middle under their fading ends (`feather` px); rows / body: the art's rows and the plate's
--     body rows (its face); C: gem (grey, coloured), gemLift (ADD) and gemBox (the gem in the cap, px: l, t, r, b).
--   rule: ends whole; trough: caps and channel rows; red / grey: the bar's fill.
--   layout: sketch 6's LOOK (P), text / name sizes in UI units.
--------------------------------------------------------------------------------
local _, ns = ...
ns.TooltipBookData = """


def build():
    s6, lf = sketch()
    files, log, data = {}, [], {}
    for key in ("B", "C"):
        data[key.lower()] = build_look(s6, key, files, log)
    data["shared"] = {"minWrap": s6.MIN_WRAP, "rightGap": s6.RIGHT_GAP, "coin": s6.COIN}
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    # the face: lining figures as the plain digits
    tmp = os.path.join(SKETCH, "work", "_lf.ttf")
    for cut in ("Regular", "SemiBold"):
        lf.main(os.path.join(FONT_SRC, "Alegreya-%s.ttf" % cut), tmp)
        with open(tmp, "rb") as f:
            files[os.path.join(OUT_DIR, "Alegreya-%s-LF.ttf" % cut)] = f.read()
    os.remove(tmp)
    with open(os.path.join(FONT_SRC, "OFL.txt"), "rb") as f:
        files[os.path.join(OUT_DIR, "OFL.txt")] = f.read()
    return files, log


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, log = build()
    stale = []
    for path, data in sorted(files.items()):
        old = None
        if os.path.exists(path):
            with open(path, "rb") as f:
                old = f.read()
        if old != data:
            stale.append(path)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(data)
    if check:
        if stale:
            print("%d of %d files out of date:" % (len(stale), len(files)))
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            return 1
        print("all %d files up to date" % len(files))
        return 0
    # the old pieces (sketch 1's band / bar / frame / tab) no longer made: removed
    made = {os.path.normcase(p) for p in files}
    for n in sorted(os.listdir(OUT_DIR)):
        p = os.path.join(OUT_DIR, n)
        if os.path.normcase(p) not in made:
            os.remove(p)
            log.append("removed " + n)
    print("\n".join(log))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
