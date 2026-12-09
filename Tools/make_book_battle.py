"""
The battleground parts in Oldschool's Book look (2.1.117; the user's pick "3. Battleground parts: A" of the concept
concept_battleground_BG0: dark stone, iron rails, brass caps; the capture bar, the scores, the encounter bar and the
queue eye through one dress). Plan: docs/plans/window-shell.md (16.21).

ChatGPT painted take A's parts EMPTY to build with (the order BG1, the design chat, 2026-12-09:
masters/gilded_chronicle/production/battleground_pieces_take1, on a transparent ground). Nothing is redrawn; each piece
is cut along its own painted edge and stored at STORE px a unit:
  * the capture bar's frame, whole: drawn at the size its trough holds the game's fill span (the capture bar widget's
    124 units, its defaultBarInfo) -- the piece's own proportions, nothing laid in;
  * the gold marker, whole;
  * the four fills (blue, grey, red, green), each with its two rounded ends and its even middle (the module draws an
    end where a fill ends, the middle stretched along its length: an even gloss);
  * the score panel, whole (its brass corners, its rails, its stone), lengthened once by a span of its even middle:
    the module lays its corners whole, its rails and its stone cropped to the panel's size (stretched only past it);
  * the encounter bar's frame: its rail's left end, its brass right cap and its even middle, lengthened once by a span
    of that middle (picked where its edges match best) to the status bar widget's default 215 units;
  * the queue eye's brass ring and the green eye, whole; the ring's opening measured and cut clear (the game's own
    moving eye shows through it), the eye sized to fill it.
Not cut: take A's square icon frame and the score panel's brass divider (no part of this client's widgets wears an
icon beside a status bar or a second column of scores).

  Media/Battle/parts.tga      every piece
  Media/BattleBook.lua        their numbers (ns.BattleBookData), read by Modules/BattleBook.lua

    python Tools/make_book_battle.py             write them
    python Tools/make_book_battle.py --check     exit 1 unless every file is up to date
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_book_backpack import bleed  # noqa: E402
from make_book_tooltip import lua, r4, tga  # noqa: E402
from paths import ADDON, MASTERS  # noqa: E402

PROD = os.path.join(MASTERS, "gilded_chronicle", "production")
MASTER = "battleground_pieces_take1"
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Battle")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "BattleBook.lua")

STORE = 3.0              # px a unit
SHEET = (1024, 512)
PAD = 2
CAPTURE_SPAN = 124.0     # the capture bar's fill span (UIWidgetTemplateCaptureBar: defaultBarInfo.barWidth), units
STATUS_W, STATUS_H = 215.0, 15.0   # the status bar widget's bar (UIWidgetTemplateStatusBar: DEFAULT_BAR_WIDTH, Bar)
PANEL_K = 0.2            # the score panel: units a px of the painting (its brass corners ~17 units)
PANEL_CORNER = 92        # px of the painting: a corner of the panel (its brass cap and the rail under it)
PANEL_LAY = 400          # px of the painting: the score panel lengthened once by a span of its even middle (a battle's
                         # two score lines with their crests are ~230 units: the panel's stone then crops, never stretches)
RING_OUT = 44.0          # units: the ring across (the queue button is 45)
FILL_END = 0.2           # a fill's rounded end, of its height
BAR_END = (0.30, 0.95)   # the encounter frame's ends, of its height (the rail's end; the brass cap)
SPAN_SEARCH = (0.30, 0.62)   # the encounter frame's span looked for between these shares of its width
# a point inside each piece on BG1 (px of the 1536 x 1024 sheet, its alpha's shapes, measured 2026-12-09)
AT = {"capframe": (745, 95), "blue": (248, 223), "grey": (687, 223), "red": (1134, 223), "marker": (1433, 205),
      "panel": (611, 456), "barframe": (625, 744), "green": (465, 906), "ring": (1156, 718), "eye": (1403, 814)}


def master():
    with Image.open(os.path.join(PROD, MASTER + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float64)
    # (ChatGPT's alpha stops short of 255: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / max(1.0, np.percentile(a[..., 3][a[..., 3] > 128], 99)), 0, 255)
    return a


def piece(m, lab, at):
    """the piece whose shape holds `at`: its px (alpha outside it 0)"""
    n = lab[at[1], at[0]]
    if n == 0:
        raise SystemExit("%s: no piece at %s" % (MASTER, at))
    ys, xs = np.where(lab == n)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    p = m[y0:y1, x0:x1].copy()
    p[..., 3] *= (lab[y0:y1, x0:x1] == n)
    return p


def resize(a, w, h):
    """a at w x h px, alpha premultiplied while it is resampled (no dark fringe)"""
    pre = a.copy()
    pre[..., :3] *= pre[..., 3:4] / 255.0
    out = np.zeros((h, w, 4))
    for c in range(4):
        out[..., c] = np.asarray(Image.fromarray(pre[..., c].astype(np.float32), "F").resize((w, h), Image.LANCZOS))
    out = np.clip(out, 0, 255)
    al = out[..., 3:4]
    out[..., :3] = np.where(al > 0.5, out[..., :3] * 255.0 / np.maximum(al, 1e-6), 0)
    return np.clip(out, 0, 255)


def run(lum, mid, dark=40.0):
    """the run of dark values round `mid` (the trough between the rails), as (first, past the last)"""
    a = b = mid
    while a > 0 and lum[a - 1] < dark:
        a -= 1
    while b < len(lum) and lum[b] < dark:
        b += 1
    return a, b


def trough(p):
    """a frame's trough (x0, y0, x1, y1, px): the dark run across and down its middle, averaged over a band"""
    h, w = p.shape[:2]
    lum = p[..., :3].mean(axis=2)
    across = np.median(lum[int(h * 0.4):int(h * 0.6)], axis=0)
    down = np.median(lum[:, int(w * 0.4):int(w * 0.6)], axis=1)
    x0, x1 = run(across, w // 2)
    y0, y1 = run(down, h // 2)
    return x0, y0, x1, y1


def lengthen(p, L, search):
    """p with a span L px of its even middle laid in once more (the span picked where its edges match best)"""
    w = p.shape[1]
    lo, hi = int(w * search[0]), int(w * search[1]) - L
    best, at = None, lo
    for s in range(lo, max(lo + 1, hi)):
        d = np.abs(p[:, s] - p[:, s + L]).mean()
        if best is None or d < best:
            best, at = d, s
    return np.concatenate([p[:, :at + L], p[:, at:]], axis=1), (int(at), int(L))


class Sheet:
    """pieces packed in rows on one file"""

    def __init__(self):
        self.a = np.zeros((SHEET[1], SHEET[0], 4))
        self.x, self.y, self.row = PAD, PAD, 0

    def put(self, img):
        h, w = img.shape[:2]
        if self.x + w + PAD > SHEET[0]:
            self.x, self.y, self.row = PAD, self.y + self.row + 2 * PAD, 0
        if self.y + h + PAD > SHEET[1] or w + 2 * PAD > SHEET[0]:
            raise SystemExit("the parts' sheet is full")
        x, y = self.x, self.y
        self.a[y:y + h, x:x + w] = img
        self.x += w + 2 * PAD
        self.row = max(self.row, h)
        return [x, y, x + w, y + h]


def stored(p, k):
    """p drawn at k units a px of the painting, stored at STORE: (its px, drawn w, drawn h)"""
    h, w = p.shape[:2]
    sw, sh = int(round(w * k * STORE)), int(round(h * k * STORE))
    return bleed(resize(p, sw, sh)), sw / STORE, sh / STORE


def build():
    m = master()
    lab, _ = ndimage.label(m[..., 3] > 8)
    P = {name: piece(m, lab, at) for name, at in AT.items()}
    sheet = Sheet()
    data = {"store": r4(STORE), "sheet": list(SHEET)}

    # the capture bar: its frame whole, at the size its trough holds the fill span
    cap = P["capframe"]
    tx0, ty0, tx1, ty1 = trough(cap)
    k = CAPTURE_SPAN / float(tx1 - tx0)
    img, w, h = stored(cap, k)
    ch, cw = cap.shape[:2]
    data["capture"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h),
                       # the trough's middle from the frame's (units, right and down) and its height
                       "dx": r4(((tx0 + tx1) / 2.0 - cw / 2.0) * k), "dy": r4(((ty0 + ty1) / 2.0 - ch / 2.0) * k),
                       "trough": r4((ty1 - ty0) * k), "span": r4(CAPTURE_SPAN)}
    img, w, h = stored(P["marker"], k)
    data["marker"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h)}

    # the fills: stored at the capture bar's density (the encounter bar draws them at its own height)
    for name in ("blue", "grey", "red", "green"):
        img, w, h = stored(P[name], k)
        end = int(round(img.shape[0] * FILL_END))
        data[name] = {"box": sheet.put(img), "w": r4(w), "h": r4(h), "ends": [end, end]}

    # the encounter bar's frame: its trough as tall as the status bar, lengthened to its default width
    bar = P["barframe"]
    bx0, by0, bx1, by1 = trough(bar)
    kb = STATUS_H / float(by1 - by0)
    want = int(round(STATUS_W / kb)) - (bx1 - bx0)
    insert = None
    if want > 0:
        bar, insert = lengthen(bar, want, SPAN_SEARCH)
        bx1 += want
    img, w, h = stored(bar, kb)
    bh = img.shape[0]
    data["status"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h),
                      "ends": [int(round(bh * BAR_END[0])), int(round(bh * BAR_END[1]))],
                      # the trough's edges from the frame's (units: left, top, right, bottom)
                      "inset": [r4(bx0 * kb), r4(by0 * kb), r4((bar.shape[1] - bx1) * kb),
                                r4((bar.shape[0] - by1) * kb)],
                      "insert": list(insert) if insert else None}

    # the score panel, whole, lengthened once; its corner's px in the file
    pan, pins = lengthen(P["panel"], PANEL_LAY, SPAN_SEARCH)
    img, w, h = stored(pan, PANEL_K)
    data["panel"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h),
                     "corner": int(round(PANEL_CORNER * PANEL_K * STORE)), "insert": list(pins)}

    # the queue eye: the ring RING_OUT across, its opening measured along its own band; the eye filling it
    ring = P["ring"]
    solid = ring[..., 3] > 128
    filled = ndimage.binary_fill_holes(solid)
    cy, cx = ndimage.center_of_mass(filled)
    r_out = np.sqrt(filled.sum() / np.pi)
    yy, xx = np.mgrid[0:ring.shape[0], 0:ring.shape[1]]
    d = np.hypot(xx - cx, yy - cy)
    lum = ring[..., :3].mean(axis=2)
    radii = np.arange(int(r_out * 0.5), int(r_out))
    prof = np.array([np.median(lum[(d >= r) & (d < r + 1) & filled]) for r in radii])
    # (the stone inside is dark, the brass bright: the opening is where the light starts going out)
    r_open = float(radii[np.argmax(prof > 70)])
    kr = RING_OUT / (2 * r_out)
    # the opening cut clear (the painting's dark stone inside dropped, a 2-px feather at the band's inner edge): the
    # game's own moving eye shows through it, the ring over it, and the painted eye under the ring while it is still
    ring = ring.copy()
    ring[..., 3] = (ring[..., 3] * np.clip((d - (r_open - 2.0)) / 2.0, 0.0, 1.0)).astype(ring.dtype)
    img, w, h = stored(ring, kr)
    data["ring"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h), "open": r4(r_open * kr),
                    "dx": r4((cx - ring.shape[1] / 2.0) * kr), "dy": r4((cy - ring.shape[0] / 2.0) * kr)}
    eye = P["eye"]
    r_eye = np.sqrt(ndimage.binary_fill_holes(eye[..., 3] > 128).sum() / np.pi)
    ke = r_open * kr / r_eye
    img, w, h = stored(eye, ke)
    data["eye"] = {"box": sheet.put(img), "w": r4(w), "h": r4(h)}

    files = {os.path.join(OUT_DIR, "parts.tga"): tga(sheet.a)}
    return files, data


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the battleground parts in the Book look (2.1.117: ChatGPT's BG1 pieces, used as made). Made by
-- Tools/make_book_battle.py (docs/plans/window-shell.md): do not edit by hand, run the tool again.
--   store: px a unit; sheet: Media/Battle/parts.tga's px. Every piece: box (px of the file), w and h (drawn, units)
--   capture: the capture bar's frame whole -- its trough's middle from its own (dx, dy), its height, the fill span
--   marker: the gold marker; blue, grey, red, green: the fills (ends: px of the file, each rounded end)
--   status: the encounter bar's frame (ends: px of the file; inset: its trough's edges from its own, units)
--   panel: the score panel (corner: px of the file, each corner laid whole)
--   ring: the queue eye's ring (open: its opening's radius; dx, dy: the disc's middle from the box's, units); eye
--------------------------------------------------------------------------------
local _, ns = ...
ns.BattleBookData = """


def main():
    args = sys.argv[1:]
    check = "--check" in args
    bad = [a for a in args if a != "--check"]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, data = build()
    files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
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
            for p in stale:
                print("  " + os.path.relpath(p, ADDON))
            return 1
        print("all %d files up to date" % len(files))
        return 0
    print("%d files, %d written" % (len(files), len(stale)))
    for k in ("capture", "marker", "blue", "status", "panel", "ring", "eye"):
        print("  %s %s" % (k, data[k]))
    return 0


if __name__ == "__main__":
    np.seterr(all="ignore")
    sys.exit(main())
