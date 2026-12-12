"""The Quest XP stretch's glass for Oldschool's Book experience bar (2.1.117; the user's pick "A", 2026-12-09: ChatGPT's
amber gold take of ORDER QX1, docs/plans/hud-meter-threat.md's quest XP section).

Source (masters/gilded_chronicle/production, ChatGPT's painting, saved with gilded_piece.py):
  quest_xp_takes_qx1   take A on top (the stretch beside a rested and a normal fill, then the stretch alone), take B
                       under it. Only take A's stretch alone is cut: its amber glass with its own dark outline and
                       rounded ends, inside the brass rim ChatGPT drew round it (the rail keeps its own frame).

The glass is laid out as the rail's own fill is (Tools/make_book_bar.py's fill.tga: the strip whole, which the bar
cuts at its value): the same master size, the glass's two rounded ends whole, its even middle laid between them as
painted, each repeat turned over from the last (seamless, nothing redrawn), then the same resampling to the fill's file
size. The game lays the stretch with the part of this strip it covers (Modules/Tweaks.lua's QuestXP): the amber and
the fill meet as one glass, its rounded end only at the bar's end.

  MelloUI_Oldschool/Media/QuestXP/glass.tga   the strip (1024 x 32, as fill.tga)

    python Tools/make_book_questxp.py           write it
    python Tools/make_book_questxp.py --check   exit 1 unless it is up to date
"""
import os
import sys

import numpy as np

from make_book_backpack import bleed, resize, tga
from make_book_bar import PROD, XP_FILL, XP_ROWS, MEDIA
from make_book_chat import gilded

SRC = "quest_xp_takes_qx1"
OUT = os.path.join(MEDIA, "QuestXP", "glass.tga")

# take A's stretch alone (the third bar), master px: the glass and its dark outline, the brass rim left out
CUT = (477, 367, 1068, 422)           # 591 x 55
# its rounded ends, measured on the painting: an ellipse's half each (the outline's: 20.5 across, 27 high), their
# middles 20.5 px in from the cut's ends
END_A, END_B = 20.5, 27.0
CAP = 24                              # a rounded end's px kept whole (the ellipse and a little of the even glass)
SS = 4                                # the mask's supersampling


def mask(w, h):
    """the glass's shape over the cut (0..1): an even band, an ellipse's half at each end"""
    ys = (np.arange(h * SS) + 0.5) / SS
    xs = (np.arange(w * SS) + 0.5) / SS
    X, Y = np.meshgrid(xs, ys)
    cy = h / 2
    left, right = END_A, w - END_A
    dx = np.where(X < left, left - X, np.where(X > right, X - right, 0))
    inside = (dx / END_A) ** 2 + ((Y - cy) / END_B) ** 2 <= 1
    return inside.reshape(h, SS, w, SS).mean(axis=(1, 3))


def glass():
    a = gilded(os.path.join(PROD, SRC + ".png"))
    x0, y0, x1, y1 = CUT
    g = a[y0:y1, x0:x1].copy()
    h, w = g.shape[:2]
    g[..., 3] = g[..., 3] * mask(w, h)
    # the fill's own master size: the ends whole, the even middle between them repeated turned over each time
    fx0, fy0, fx1, fy1 = XP_ROWS["fill"]
    W = fx1 - fx0
    assert fy1 - fy0 == h, "the fill's rows and the cut differ in height"
    left, mid, right = g[:, :CAP], g[:, CAP:w - CAP], g[:, w - CAP:]
    run, flip = [], False
    need = W - 2 * CAP
    while need > 0:
        piece = mid[:, ::-1] if flip else mid
        run.append(piece[:, :need])
        need -= min(need, piece.shape[1])
        flip = not flip
    strip = np.concatenate([left] + run + [right], axis=1)
    return bleed(resize(strip, XP_FILL[0], XP_FILL[1]))


def main():
    raw = tga(glass())
    old = None
    if os.path.exists(OUT):
        with open(OUT, "rb") as f:
            old = f.read()
    if "--check" in sys.argv:
        print("up to date" if old == raw else "stale: " + OUT)
        return 0 if old == raw else 1
    if old != raw:
        os.makedirs(os.path.dirname(OUT), exist_ok=True)
        with open(OUT, "wb") as f:
            f.write(raw)
        print("wrote", OUT)
    else:
        print("up to date")
    return 0


if __name__ == "__main__":
    sys.exit(main())
