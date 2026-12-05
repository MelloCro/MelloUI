"""The Talents page's arrows: the ChatGPT sheet (Workspace/BuildData/output/ai_art/book_arrows/book_arrows_sheet.png,
three rows: gold = a met link, iron = not met, red = a link a refund would break; each a rod, an arrow, an elbow)
cut into MelloUI_Book/Media/Oldschool/talent_arrows.tga (512 x 256).

Per state: the rod's middle (no caps; it stretches along its length), the same rod turned to run down (lit on the left,
its shadow on the right), the arrowhead without its collar (pointing right, and turned to point down the same way) and
the elbow's corner (across, then down). Everything is kept at SCALE of the painting, twice the size the page draws it
(BookTalents.lua's ARROW table: drawn = these sizes / 2). Run:  python Tools/make_book_arrows.py
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import OUTPUT  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHEET = os.path.join(OUTPUT, "ai_art", "book_arrows", "book_arrows_sheet.png")
OUT = os.path.join(ROOT, "MelloUI_Book", "Media", "Oldschool", "talent_arrows.tga")
PREVIEW = os.path.join(OUTPUT, "book_arrows", "talent_arrows_preview.png")

SCALE = 0.36                 # the painting's rod is 46 px thick: kept 16.6 px, drawn 8.3 units
ROWS = ("gold", "iron", "red")
ROW_BANDS = ((60, 360), (370, 670), (680, 990))   # the sheet's three rows, top to bottom
ATLAS = (512, 256)
SHADOW_UP, SHADOW_DOWN = 14, 26                    # the soft shadow round a rod, in painting px
REF_THICK = 46                                     # the gold rod's thickness in the painting
REF_HEAD = 101                                     # the gold arrowhead's length in the painting


def box(alpha, x0, y0, x1, y1, t=128):
    a = alpha[y0:y1, x0:x1] > t
    ys, xs = np.where(a)
    return x0 + xs.min(), y0 + ys.min(), x0 + xs.max() + 1, y0 + ys.max() + 1


def scaled(img, f):
    w, h = img.size
    return img.resize((max(1, round(w * f)), max(1, round(h * f))), Image.LANCZOS)


def main():
    sheet = Image.open(SHEET).convert("RGBA")
    alpha = np.asarray(sheet)[..., 3]
    atlas = Image.new("RGBA", ATLAS, (0, 0, 0, 0))
    table = {}
    y = 2
    vx = 330
    for name, (top, bottom) in zip(ROWS, ROW_BANDS):
        # the rod: its body's rows at its middle, its caps left off
        rx0, ry0, rx1, ry1 = box(alpha, 60, top, 640, bottom)
        thick = ry1 - ry0
        rod = sheet.crop((rx0 + 70, ry0 - SHADOW_UP, rx1 - 70, ry1 + SHADOW_DOWN))
        # the arrow: the pyramid from where it grows past the collar to its tip (and the tip's shadow)
        hx0, hy0, hx1, hy1 = box(alpha, 640, top, 1040, bottom)
        full = hy1 - hy0
        base = next(x for x in range(hx1 - 140, hx1)
                    if (lambda c: len(c) and (c.max() - c.min()) > 0.8 * full)(np.where(alpha[hy0:hy1, x] > 128)[0]))
        head = sheet.crop((base, hy0 - 8, hx1 + 12, hy1 + 18))
        head_mid = (ry0 + ry1) / 2 - (hy0 - 8)          # (the rod's middle on the head, from its top)
        # the elbow: its corner, both legs straight where cut; scaled so its legs are as thick as the rod
        ex0, ey0, ex1, ey1 = box(alpha, 1060, top, 1460, bottom)
        legv = np.where(alpha[ey1 - 40, ex0:ex1] > 128)[0]
        vleft, vright = ex0 + legv.min(), ex0 + legv.max() + 1   # the down leg's sides
        legh = np.where(alpha[ey0:ey1, ex0 + 40] > 128)[0]
        htop, hbot = ey0 + legh.min(), ey0 + legh.max() + 1      # the across leg's top and foot
        cut_x0, cut_y1 = vleft - 70, hbot + 70
        elbow = sheet.crop((cut_x0, htop - SHADOW_UP, ex1 + 16, cut_y1))
        ef = thick / ((vright - vleft + hbot - htop) / 2)
        elbow_h_mid = ((htop + hbot) / 2 - (htop - SHADOW_UP)) * ef   # the across leg's middle, from the top
        elbow_v_mid = ((vleft + vright) / 2 - cut_x0) * ef           # the down leg's middle, from the left
        # kept at SCALE, each row scaled so its rod is as thick as the gold one
        f = SCALE * REF_THICK / thick
        rod_s = scaled(rod, f)
        hf = SCALE * REF_HEAD / (hx1 - base)           # (each head as long as the gold one)
        head_s = scaled(head, hf)
        elbow_s = scaled(elbow, f * ef)
        down = rod_s.rotate(90, expand=True)                                   # lit left, shadow right
        head_down = head_s.transpose(Image.FLIP_TOP_BOTTOM).rotate(-90, expand=True)
        x = 2
        pieces = {}
        for key, img in (("rod", rod_s), ("head", head_s), ("headDown", head_down), ("elbow", elbow_s)):
            atlas.alpha_composite(img, (x, y))
            pieces[key] = (x, y, x + img.width, y + img.height)
            x += img.width + 4
        atlas.alpha_composite(down, (vx, 2))
        pieces["rodDown"] = (vx, 2, vx + down.width, 2 + down.height)
        vx += down.width + 4
        pieces["rodMid"] = (SHADOW_UP + thick / 2) * f      # the rod's middle from its top (rodDown: from its left)
        pieces["headMid"] = head_mid * hf                   # the rod's line on the head from its top (headDown: left)
        pieces["headLen"] = (hx1 - base) * hf               # its tip from its left (headDown: from its top)
        pieces["elbowY"] = elbow_h_mid * f                  # the across leg's middle from the elbow's top
        pieces["elbowX"] = elbow_v_mid * f                  # the down leg's middle from its left
        table[name] = pieces
        y += max(p[3] - p[1] for k, p in pieces.items() if isinstance(p, tuple) and k != "rodDown") + 4
    assert y <= ATLAS[1] and vx <= ATLAS[0], (y, vx)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    atlas.save(OUT)
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    bg = Image.new("RGBA", ATLAS, (60, 48, 36, 255))
    bg.alpha_composite(atlas)
    bg.resize((ATLAS[0] * 2, ATLAS[1] * 2), Image.NEAREST).save(PREVIEW)
    print("-- the arrows' pieces in talent_arrows.tga (Tools/make_book_arrows.py prints this table)")
    print("local ARROWS = {")
    for name in ROWS:
        t = table[name]
        rects = ", ".join("%s = { %d, %d, %d, %d }" % ((k,) + tuple(int(v) for v in t[k]))
                          for k in ("rod", "rodDown", "head", "headDown", "elbow"))
        nums = ", ".join("%s = %.1f" % (k, t[k]) for k in ("rodMid", "headMid", "headLen", "elbowY", "elbowX"))
        print("\t%s = { %s,\n\t\t%s }," % (name, rects, nums))
    print("}")
    print("wrote", OUT)


if __name__ == "__main__":
    main()
