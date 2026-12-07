"""
The tooltip in the book's look: the pieces MelloUI_Oldschool's TooltipPanel draws its OWN tooltip with, and the numbers
it lays them by (Media/TooltipBook.lua). Plan: docs/plans/book-tooltip.md.

2.1.117, the redo (the user, 2026-12-07, on the iron band: "not good, still too busy, can you redo it in chatgpt maybe a
we move away from it having the header and the borders ... have a stone version and a parchment version of it" -> the
two concepts -> "Yes, build it"): no plate, no banner, no iron frame. A plain panel with the concept's thin worn edge,
the item's or spell's icon in its thin gold frame at the top left, the name beside it, a gold rule with a diamond under
the header, a plain rule before Equip, the health bar in its slim trough.

The source is the concepts themselves (the build matches the sketch): BuildData/output/tooltip_redo_sketch/tt_redo.py
cuts every piece from ChatGPT's two concepts (ai_art/book_tooltip_redo/stone_master.png, parchment_master.png) in
concept px and measures the layout on them; this tool takes those very arrays (tt_redo.Redo(key)) and writes them out:
  - the worn edge: four corners (one atlas) and four edges (each one seamless repeat, laid as whole repeats between the
    corners), their inner side fading into the fill
  - fill: the stone / the paper (evened, seamless; the paper brought to the Character Book's page, BOOK_PAGE)
  - rule: the header rule's line (three-slice: its ends whole, its middle one repeat), with the diamond whole between
    its two halves; sep: the plain rule's line
  - ring: the icon's square frame (its inside clear: the icon shows through)
  - trough: the health bar's trough (three-slice), the bar's red fill and its grey (each a whole file)
Every texture at concept px (P UI units a px), a 32-bit TGA on a power-of-two canvas. A repeating piece carries one px
of its own wrap round it (its slice margins); the box it is laid in grows by that px on each side.
The faces: Noto Sans (SemiBold, Bold) from MelloUI's own fonts, at the concepts' letters' widths. The book's Alegreya
with its lining figures is still made here for the chat bubbles and the talk scroll (OFL 1.1; its licence copied along).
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

from paths import ADDON, OUTPUT

SKETCH = os.path.join(OUTPUT, "tooltip_redo_sketch")
OLD_SKETCH = os.path.join(OUTPUT, "book_tooltip_sketch")   # (its work/lining_figures.py: Alegreya's figures)
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Tooltip")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TooltipBook.lua")
FONT_SRC = os.path.join(ADDON, "Media", "Fonts", "Alegreya")
CAP = 0.714          # Noto Sans' capitals, of its size (OS/2 sCapHeight 714 / 1000)
LINE_ENDS = 6        # px: a rule's ends drawn whole


def sketch():
    sys.path.insert(0, SKETCH)
    sys.path.insert(0, os.path.join(OLD_SKETCH, "work"))
    return importlib.import_module("tt_redo"), importlib.import_module("lining_figures")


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

    def path(self, name):
        return os.path.join(OUT_DIR, "%s_%s.tga" % (self.key, name))

    def plain(self, name, a):
        """a piece drawn whole: its file, its size and share of the file"""
        c, u, v = canvas(a)
        self.files[self.path(name)] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": a.shape[1], "h": a.shape[0], "u": r4(u), "v": r4(v)}

    def tiled(self, name, a, wrap_x=True, wrap_y=False):
        """a repeating piece: one px of its wrap round it (the client's slice margins, 1 px each side)"""
        b = bordered(a, wrap_x, wrap_y)
        c, u, v = canvas(b, wrap_x, wrap_y)
        self.files[self.path(name)] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": b.shape[1], "h": b.shape[0], "u": r4(u), "v": r4(v),
                "margins": [1, 1, 1, 1]}

    def three(self, name, a, left, right):
        """a three-slice: its ends whole (left / right px), its middle repeated, one px of edge texels over and under"""
        b = np.pad(a, ((1, 1), (0, 0), (0, 0)), mode="edge")
        c, u, v = canvas(b)
        self.files[self.path(name)] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "w": b.shape[1], "h": b.shape[0], "u": r4(u), "v": r4(v),
                "margins": [left, 1, right, 1]}

    def whole_file(self, name, a, w, h):
        """a piece that is a whole file (a status bar maps its texture whole): resized to w by h px"""
        r = np.array(img(a).resize((w, h), Image.LANCZOS)).astype(np.float32)
        self.files[self.path(name)] = tga(r)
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
        self.files[self.path(name)] = tga(c)
        return {"file": "%s_%s" % (self.key, name), "W": W, "H": H, "boxes": boxes}


def line(redo, piece):
    """a rule's line: its ends whole, its middle one seamless repeat"""
    e = LINE_ENDS
    mid = redo.seamless_x(piece[:, e:-e])
    return np.concatenate([piece[:, :e], mid, piece[:, -e:]], axis=1)


# ---------------------------------------------------------------- one look
def build_look(tr, key, files, log):
    R = tr.Redo(key)
    L = tr.LAYOUT
    out = Out(key)
    P = tr.P
    data = {"P": r4(P), "inset": R.inset, "cs": tr.CS, "d": tr.D}
    data["fill"] = out.tiled("fill", R.fill, True, True)
    data["corners"] = out.atlas("corners", {n: R.corners[n] for n in ("tl", "tr", "bl", "br")})
    for n in ("top", "bottom"):
        data[n] = out.tiled(n, R.edge[n], True, False)
    for n in ("left", "right"):
        data[n] = out.tiled(n, R.edge[n], False, True)
    data["rule"] = dict(out.three("rule", line(tr, R.rule), LINE_ENDS, LINE_ENDS), ends=LINE_ENDS)
    data["sep"] = dict(out.three("sep", line(tr, R.sep), LINE_ENDS, LINE_ENDS), ends=LINE_ENDS)
    data["diamond"] = out.plain("diamond", R.diamond)
    # the icon's frame: drawn 2 px out round the icon's box (its shade), the ring L.icon_ring px deep inside it
    data["ring"] = dict(out.plain("ring", R.ring), pad=2)
    cl, cr, inset = R.trough_caps
    data["trough"] = dict(out.three("trough", R.trough, cl, cr), caps=[cl, cr], chan=list(R.trough_chan),
                          inset=inset)
    red = R.red.copy()
    red[..., 3] = 255
    # (a status bar lays its texture whole across the bar: a power-of-two file of its own, the red stretched along)
    data["red"] = out.whole_file("red", red, 512, 32)
    grey = red.copy()
    grey[..., :3] = np.clip(red[..., :3].mean(2, keepdims=True) / 140.0, 0, 1) * 255
    data["grey"] = out.whole_file("grey", grey, 512, 32)
    # the layout, concept px (the panel multiplies by P); the faces' sizes in UI units
    lay = {k: v for k, v in L.items() if k not in ("text_cap", "name_cap", "right_gap")}
    lay["text"] = r4(L["text_cap"] * P / CAP)
    lay["name"] = r4(L["name_cap"] * P / CAP)
    data["layout"] = lay
    inks = tr.INKS[key]
    for k in ("ink", "cream", "muted", "green", "gold"):
        data[k] = list(inks[k]) if k in inks else None
    data["shadow"] = key == "C"
    files.update(out.files)
    log.append("%s: fill inset %d px, corners from %s, %d files" % (key, R.inset, R.corner_from, len(out.files)))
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
-- MelloUI Oldschool - the book tooltip's art and numbers (2.1.117, the redo without header and frame). Made by
-- Tools/make_book_tooltip.py from ChatGPT's two concepts (docs/plans/book-tooltip.md): do not edit by hand, run the
-- tool again.
--   b (Parchment on), c (off); every size in concept px, P UI units a px.
--   A piece: file (Media/Tooltip/<file>.tga), w, h (px), u, v (its share of the file); a repeating one has margins
--     (the client cuts it, Tiled: its box grows by one px each side). An atlas: W, H and each piece's box.
--   fill: the paper / stone, `inset` px in from the box. corners (cs square) and top / bottom / left / right (d deep):
--     the worn edge, drawn over; an edge laid as whole repeats between the corners.
--   rule / sep: the header rule's line and the plain rule's (ends whole); diamond: between the rule's halves.
--   ring: the icon's frame, drawn `pad` px out round the icon's box; trough: caps, channel rows and the bar's inset;
--     red / grey: the bar's fill.
--   layout: the concepts' numbers (px); text / name: the faces' sizes in UI units. Inks: the concepts' colours.
--------------------------------------------------------------------------------
local _, ns = ...
ns.TooltipBookData = """


def build():
    tr, lf = sketch()
    files, log, data = {}, [], {}
    for key in ("B", "C"):
        data[key.lower()] = build_look(tr, key, files, log)
    data["shared"] = {"minWrap": 175, "rightGap": tr.LAYOUT["right_gap"]}
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    # the book's face for the chat bubbles and the talk scroll: lining figures as the plain digits
    tmp = os.path.join(OLD_SKETCH, "work", "_lf.ttf")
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
    made = {os.path.normcase(p) for p in files}
    gone = [n for n in sorted(os.listdir(OUT_DIR)) if os.path.normcase(os.path.join(OUT_DIR, n)) not in made]
    if check:
        if stale or gone:
            print("%d of %d files out of date, %d no longer made:" % (len(stale), len(files), len(gone)))
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            for n in gone:
                print("  (old) " + n)
            return 1
        print("all %d files up to date" % len(files))
        return 0
    # the old pieces (sketch 6's plate, banner, gem, shade and iron frame) no longer made: removed
    for n in gone:
        os.remove(os.path.join(OUT_DIR, n))
        log.append("removed " + n)
    print("\n".join(log))
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
