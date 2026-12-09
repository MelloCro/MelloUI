"""
The talking head in Oldschool's Book look (2.1.117; the user's pick "1. Talking head: A" of the concept
concept_talkinghead_TH0: dark stone in an iron rail with brass corner brackets, the face in a round brass ring, the
name on its own plate). Plan: docs/plans/window-shell.md (16.20).

ChatGPT painted the three pieces EMPTY to build with (the order TH1, the design chat, 2026-12-09:
masters/gilded_chronicle/production/talkinghead_pieces_take1, on a transparent ground). Nothing is redrawn:
  * the panel, as the game's own text background (TalkingHeads-TextBackground, 570 x 155) shows it: the piece whole,
    brackets and all, as tall as the frame; it is a little shorter than the frame's proportions, so a span of its even
    middle is laid in once more (the span picked where its two edges match best: the stone and the rails run on);
  * the ring, along its own painted edge, its middle clear (the game's 3D face shows through), stored at the size the
    game's face fills its opening (the face's square, 115, inside the opening);
  * the name plate, its two pointed ends and its even middle, to be lengthened to the name (the engine repeats the
    middle);
  * the hole: a mask of the ring's own disc (white, its alpha 0 inside the disc's middle, out to half the brass
    band), so the panel's stone laid over the face's square corners shows only round the ring. A mask, not art.

  Media/TalkingHead/panel.tga   the panel (998 x 271 px of a 1024 x 512 file)
  Media/TalkingHead/parts.tga   the ring and the plate
  Media/TalkingHead/hole.tga    the ring's hole mask (the ring's box over the whole file)
  Media/TalkingHeadBook.lua     their numbers (ns.TalkingHeadBookData), read by Modules/TalkingHeadBook.lua

    python Tools/make_book_talkinghead.py             write them
    python Tools/make_book_talkinghead.py --check     exit 1 unless every file is up to date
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
MASTER = "talkinghead_pieces_take1"
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TalkingHead")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "TalkingHeadBook.lua")

FRAME = (570.0, 155.0)   # TalkingHeadFrame (TalkingHeadUI.xml) and its text background's atlas, units
FACE = 115.0             # the game's face (MainFrame.Model) and its backdrop (TalkingHeads-PortraitBg), units square
STORE = 1.75             # px a unit
PLATE_H = 30.0           # units: the plate as stored (the module draws it at the name's own size)
PANEL_SHEET = (1024, 512)
PARTS_SHEET = (512, 512)
HOLE_FILE = 256
PAD = 2
# a point inside each piece on TH1 (px of the 1536 x 1024 sheet, its alpha's shapes, measured 2026-12-09)
AT = {"panel": (768, 260), "ring": (285, 545), "plate": (1030, 720)}
END_SEARCH = (0.30, 0.70)   # the panel's span looked for between these shares of its width (clear of the brackets)
PLATE_END = 0.62            # the plate's ends, of its height (past each pointed end's chamfer)


def master():
    with Image.open(os.path.join(PROD, MASTER + ".png")) as im:
        a = np.asarray(im.convert("RGBA")).astype(np.float64)
    # (ChatGPT's alpha stops at 251-253: a solid px is 255 here)
    a[..., 3] = np.clip(a[..., 3] * 255 / 251, 0, 255)
    return a


def piece(m, lab, at):
    """the piece whose shape holds `at`: its px (alpha outside it 0) and its box (x0, y0, x1, y1)"""
    n = lab[at[1], at[0]]
    if n == 0:
        raise SystemExit("%s: no piece at %s" % (MASTER, at))
    ys, xs = np.where(lab == n)
    x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
    p = m[y0:y1, x0:x1].copy()
    p[..., 3] *= (lab[y0:y1, x0:x1] == n)
    return p, (x0, y0, x1, y1)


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


def panel(p):
    """the panel at the frame's proportions: a span of its even middle laid in once more"""
    h, w = p.shape[:2]
    want = int(round(h * FRAME[0] / FRAME[1]))
    L = want - w
    if L <= 0:
        return p, None
    lo, hi = int(w * END_SEARCH[0]), int(w * END_SEARCH[1]) - L
    best, at = None, lo
    for s in range(lo, hi):
        d = np.abs(p[:, s] - p[:, s + L]).mean()
        if best is None or d < best:
            best, at = d, s
    return np.concatenate([p[:, :at + L], p[:, at:]], axis=1), (int(at), int(L))


def disc(alpha):
    """the ring's shape: (its filled disc, its hole) as masks, from its alpha"""
    solid = alpha > 128
    filled = ndimage.binary_fill_holes(solid)
    return filled, filled & ~solid


def build():
    m = master()
    lab, _ = ndimage.label(m[..., 3] > 8)
    P, B = {}, {}
    for name, at in AT.items():
        P[name], B[name] = piece(m, lab, at)

    # the panel: lengthened, then stored at STORE
    pan, insert = panel(P["panel"])
    pw, ph = int(round(FRAME[0] * STORE)), int(round(FRAME[1] * STORE))
    pan = bleed(resize(pan, pw, ph))
    sheet = np.zeros((PANEL_SHEET[1], PANEL_SHEET[0], 4))
    sheet[:ph, :pw] = pan

    # the ring: its opening as wide as the face's square, the hole's mask from its own disc
    ring = P["ring"]
    filled, hole = disc(ring[..., 3])
    r_out = np.sqrt(filled.sum() / np.pi)
    r_open = np.sqrt(hole.sum() / np.pi)
    cy, cx = ndimage.center_of_mass(filled)
    rh, rw = ring.shape[:2]
    k = FACE / (2 * r_open)                       # units a px of the painting
    across = rw * k
    ring_px = int(round(across * STORE))
    ring_s = bleed(resize(ring, ring_px, int(round(rh * k * STORE))))
    yy, xx = np.mgrid[0:HOLE_FILE, 0:HOLE_FILE]
    # (the file over the ring's box: a px of the file is rw / HOLE_FILE px of the painting)
    d = np.hypot((xx + 0.5) * rw / HOLE_FILE - cx, (yy + 0.5) * rh / HOLE_FILE - cy)
    r_hole = (r_open + r_out) / 2
    edge = rw / HOLE_FILE
    mask = np.zeros((HOLE_FILE, HOLE_FILE, 4))
    mask[..., :3] = 255
    mask[..., 3] = np.clip((d - r_hole) / edge + 0.5, 0, 1) * 255

    # the plate: stored PLATE_H units tall, its ends past their chamfers
    plate = P["plate"]
    qh, qw = plate.shape[:2]
    plate_h = int(round(PLATE_H * STORE))
    plate_w = int(round(qw * plate_h / float(qh)))
    plate_s = bleed(resize(plate, plate_w, plate_h))
    end = int(round(plate_h * PLATE_END))

    parts = np.zeros((PARTS_SHEET[1], PARTS_SHEET[0], 4))
    rx0, ry0 = PAD, PAD
    parts[ry0:ry0 + ring_s.shape[0], rx0:rx0 + ring_s.shape[1]] = ring_s
    qx0, qy0 = PAD, ry0 + ring_s.shape[0] + 2 * PAD
    if max(qx0 + plate_w, rx0 + ring_s.shape[1]) > PARTS_SHEET[0] or qy0 + plate_h > PARTS_SHEET[1]:
        raise SystemExit("the parts' sheet is full")
    parts[qy0:qy0 + plate_h, qx0:qx0 + plate_w] = plate_s

    data = {
        "frame": [r4(FRAME[0]), r4(FRAME[1])],
        "face": r4(FACE),
        "panel": {"file": "panel", "sheet": list(PANEL_SHEET), "box": [0, 0, pw, ph],
                  "insert": list(insert) if insert else None},
        "parts": {"file": "parts", "sheet": list(PARTS_SHEET)},
        "ring": {"box": [rx0, ry0, rx0 + ring_s.shape[1], ry0 + ring_s.shape[0]],
                 "w": r4(across), "h": r4(rh * k),
                 # the disc's middle from the box's middle, units (right, down)
                 "dx": r4((cx - rw / 2.0) * k), "dy": r4((cy - rh / 2.0) * k),
                 "open": r4(r_open * k), "out": r4(r_out * k)},
        "hole": {"file": "hole", "r": r4(r_hole * k)},
        "plate": {"box": [qx0, qy0, qx0 + plate_w, qy0 + plate_h], "h": r4(PLATE_H),
                  "w": r4(plate_w / STORE), "ends": [end, end]},
    }
    files = {
        os.path.join(OUT_DIR, "panel.tga"): tga(sheet),
        os.path.join(OUT_DIR, "parts.tga"): tga(parts),
        os.path.join(OUT_DIR, "hole.tga"): tga(mask),
    }
    return files, data


HEADER = """--------------------------------------------------------------------------------
-- MelloUI Oldschool - the talking head in the Book look (2.1.117: ChatGPT's TH1 pieces, used as made). Made by
-- Tools/make_book_talkinghead.py (docs/plans/window-shell.md): do not edit by hand, run the tool again.
--   frame, face: the game's TalkingHeadFrame and its face (MainFrame.Model), units
--   panel: Media/TalkingHead/panel.tga, its px box (the game's whole text background; insert: the span laid in once
--     more, px of the painting)
--   parts: Media/TalkingHead/parts.tga -- ring.box (px), its drawn w and h, the disc's middle from the box's (dx,
--     dy), its opening's and its edge's radius (units); plate.box (px), its stored height and width (units), its ends
--     (px of the file)
--   hole: Media/TalkingHead/hole.tga over the ring's box, r: the hole's radius (units)
--------------------------------------------------------------------------------
local _, ns = ...
ns.TalkingHeadBookData = """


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
    for k in ("panel", "ring", "hole", "plate"):
        print("  %s %s" % (k, data[k]))
    return 0


if __name__ == "__main__":
    np.seterr(all="ignore")
    sys.exit(main())
