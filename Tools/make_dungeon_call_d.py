"""
Dungeon Call's Oldschool look in the Book's style, take D "Gatehouse" (2.1.116; the user, 2026-12-06: "Ok now, lets
remake the dungeon call in the same way", then "D", "Yes, save them", "Parchment only"): ChatGPT's empty pieces turned
into the textures MelloUI_DungeonCall lays in Oldschool, and the numbers it lays them by (printed, for
DungeonCallLook's ART.oldschool). Plan: docs/plans/dungeon-call-oldschool.md.

The masters (read only): BuildData/masters/dungeon_call_d/sources -- D's own chat's empty redraws (a .json beside
each): dungeon_call_d_card_empty.png, dungeon_call_d_list_empty.png, dungeon_call_d_notice_empty.png,
dungeon_call_d_buttons.png (buttons x states, the close, the group ring, two label plates, an ink rule),
dungeon_call_d_gate.png (the niche's gate shut and open).

Cut (the sketch lays the same files):
  - notice (PX_NOTICE texture px a unit, its own pixels): the left end (the cap, the curtain, the niche with its opening
    made clear, the second curtain, the parchment's left edge), ONE middle that repeats seamlessly (one rail rivet in
    it; its end blended into its start, so the left end runs into it), the right end (its start blended from the
    middle's, so the last middle runs into it).
  - open / shut: the niche's gate, laid under the left end, covering its opening (the gate's width over the opening,
    its foot on the opening's foot, the rest of the square the niche's dark).
  - card (PX_CARD): the call card's frame, the plain middle of its parchment taken out (rivet to rivet on the side
    rails, a blended seam) to 3 : 4, at PX_CARD texture px a unit, CARD_W units wide.
  - list: the caller's list's frame as one painting (Kit:OwnWindow's painting, as the Book's pages), its own pixels,
    LIST_W units wide.
  - wide / small (x rest, lit, down, off), close (x rest, lit, down), ring, plate1, plate2, rule: the buttons' sheet's
    pieces, each its own file (the buttons cut by the client: SetTextureSliceMargins), at PX_CARD.
Every file a 32-bit TGA on a power-of-two canvas. Deterministic.

    python Tools/make_dungeon_call_d.py                  write them (MelloUI_DungeonCall/Media/oldschool/)
    python Tools/make_dungeon_call_d.py --check          exit 1 unless every file is up to date
    python Tools/make_dungeon_call_d.py --out <folder>   write them there instead (the sketch's pieces)
    python Tools/make_dungeon_call_d.py --sketch <folder>   also lay the three windows from the files there
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import ADDON, MASTERS  # noqa: E402

SRC = os.path.join(MASTERS, "dungeon_call_d", "sources")
OUT_DIR = os.path.join(ADDON, "MelloUI_DungeonCall", "Media", "oldschool")
FONTS = os.path.join(ADDON, "Media", "Fonts")
ICONS = os.path.join(ADDON, "Media", "Textures", "Icons")

PX_NOTICE = 3.0        # texture px a unit: the notice's pieces and the gate (as today's)
PX_CARD = 2.0          # the card and the buttons' pieces (as today's)
CARD_W = 340.0         # units
LIST_W = 540.0         # units

# the notice (px of the trimmed bar, 1489 x 207): the middle's start and its period (one rivet apart on the rails),
# the left end up to the middle's start, the right end from RIGHT_AT, SEAM px blended at each joint
NOTICE_TRIM = (24, 405, 1513, 612)
MID_AT, MID_P, RIGHT_AT, SEAM = 691, 213, 1380, 24
HOLE_BOX = (75, 30, 242, 178)      # where the niche's opening is looked for
HOLE_SEED = (157, 120)
WORDS_X = 314                      # the words' left (the parchment's left edge 300, a little in)
WORDS_MID = 116                    # the parchment strip's middle (58..174)
# the card (px of the trimmed frame, 927 x 1461): the parchment's plain middle taken out, rivet to rivet
CARD_TRIM = (48, 34, 975, 1495)
CARD_CUT = (778, 1003)
CARD_SEAM = 14
# the list (px of the trimmed frame, 1370 x 999)
LIST_TRIM = (83, 6, 1453, 1005)
# the buttons' sheet (px of the 1536 x 1024 sheet): each piece's box, found as the opaque blobs
GATE_FILL = (38, 36, 36)

# the units the build lays by (the sketch's; px of the trimmed pictures turned to units here)
CARD_AT = {"title": (462, 179.5), "panel": (59, 535, 865, 1286), "strip": (1286, 1440)}
LIST_AT = {"title": (685, 137.5), "plate": (297, 203, 686, 323), "places": (690, 203, 1320, 323),
           "panel": (52, 345, 1320, 857), "strip": (857, 965)}

# the stand-in words' faces and inks (the Book's: Alegreya, QuestInk's inks)
INK_TITLE, INK_TEXT, INK_FADED = (42, 29, 18), (58, 42, 28), (79, 65, 51)
IVORY, FAINT = (232, 226, 211), (163, 156, 140)


# ---------------------------------------------------------------- helpers
def pot(n):
    p = 1
    while p < n:
        p *= 2
    return p


def img(a):
    return Image.fromarray(np.clip(np.rint(a), 0, 255).astype(np.uint8), "RGBA")


def tga(a):
    buf = io.BytesIO()
    img(a).save(buf, format="TGA")
    return buf.getvalue()


def canvas(a):
    """the piece at the top left of a power-of-two canvas, the rest clear: (canvas, share across, share down)"""
    h, w = a.shape[:2]
    c = np.zeros((pot(h), pot(w), 4), np.float32)
    c[:h, :w] = a
    return c, w / c.shape[1], h / c.shape[0]


def sheet(name):
    with Image.open(os.path.join(SRC, name)) as im:
        im.load()
        return np.array(im.convert("RGBA")).astype(np.float32)


def resize(a, w, h):
    """premultiplied resize (no dark fringes at the clear edges)"""
    pm = a.copy()
    pm[..., :3] *= pm[..., 3:4] / 255.0
    im = img(pm).resize((max(1, int(round(w))), max(1, int(round(h)))), Image.LANCZOS)
    out = np.array(im).astype(np.float32)
    al = out[..., 3:4]
    out[..., :3] = np.where(al > 0, out[..., :3] * 255.0 / np.maximum(al, 1), 0)
    return out


def blend_cols(a, b, n):
    """n columns going from a's into b's"""
    t = np.linspace(0, 1, n + 2)[1:-1][None, :, None]
    return a * (1 - t) + b * t


def r4(v):
    return round(float(v), 4)


# ---------------------------------------------------------------- the notice
def build_notice(files, data):
    bar = sheet("dungeon_call_d_notice_empty.png")
    x0, y0, x1, y1 = NOTICE_TRIM
    bar = bar[y0:y1, x0:x1].copy()
    h = bar.shape[0]
    # the niche's opening (plain dark stone inside the brass ring), made clear for the gate under it
    mx = bar[..., :3].max(axis=2)
    sat = mx - bar[..., :3].min(axis=2)
    cand = (mx < 100) & (sat < 30) & (bar[..., 3] > 200)
    lim = np.zeros_like(cand)
    lim[HOLE_BOX[1]:HOLE_BOX[3], HOLE_BOX[0]:HOLE_BOX[2]] = True
    lab, _ = ndimage.label(cand & lim)
    hole = ndimage.binary_fill_holes(lab == lab[HOLE_SEED[1], HOLE_SEED[0]])
    soft = ndimage.gaussian_filter(ndimage.binary_dilation(hole, iterations=1).astype(np.float32), 0.7)
    left = bar[:, :MID_AT].copy()
    left[..., 3] *= 1 - soft[:, :MID_AT]
    # the middle: MID_P px from MID_AT, its last SEAM px blended into what came before its start (so it loops, and
    # the left end's last column runs into its first)
    mid = bar[:, MID_AT:MID_AT + MID_P].copy()
    mid[:, -SEAM:] = blend_cols(bar[:, MID_AT + MID_P - SEAM:MID_AT + MID_P], bar[:, MID_AT - SEAM:MID_AT], SEAM)
    # the right end: its first SEAM px blended from the middle's start (the last middle's end runs into it)
    right = bar[:, RIGHT_AT:].copy()
    right[:, :SEAM] = blend_cols(bar[:, MID_AT:MID_AT + SEAM], bar[:, RIGHT_AT:RIGHT_AT + SEAM], SEAM)
    pieces = {}
    for name, a in (("left", left), ("mid", mid), ("right", right)):
        c, sx, sy = canvas(a)
        files[os.path.join(OUT_DIR, name + ".tga")] = tga(c)
        data[name] = (a.shape[1], a.shape[0], r4(sx), r4(sy))
        pieces[name] = a
    # the gate: covering the opening, its foot on the opening's foot, in a square of the niche's dark
    ys, xs = np.where(hole)
    hx0, hx1, hy0, hy1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    g = sheet("dungeon_call_d_gate.png")
    lab, n = ndimage.label(ndimage.binary_closing(g[..., 3] > 128, iterations=3))
    boxes = sorted(((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop) for sl in ndimage.find_objects(lab)
                    if (sl[1].stop - sl[1].start) > 200), key=lambda b: b[0])
    gates = {"shut": boxes[0], "open": boxes[1]}
    gw, gh = boxes[0][2] - boxes[0][0], boxes[0][3] - boxes[0][1]
    k = max((hx1 - hx0) / gw, (hy1 - hy0) / gh)
    side = int(round(gw * k))
    gx0, gy0 = int(round((hx0 + hx1) / 2 - side / 2)), hy1 - side
    # the gate wears the opening's shape (a little wider, tucked under the brass ring): nothing of it past the niche
    shape = np.zeros((side, side), np.float32)
    grown = ndimage.gaussian_filter(ndimage.binary_dilation(hole, iterations=3).astype(np.float32), 0.7)
    sy0, sx0 = max(0, gy0), max(0, gx0)
    shape[sy0 - gy0:, sx0 - gx0:] = grown[sy0:gy0 + side, sx0:gx0 + side][:side - (sy0 - gy0), :side - (sx0 - gx0)]
    for state, (bx0, by0, bx1, by1) in gates.items():
        piece = resize(g[by0:by1, bx0:bx1], side, (by1 - by0) * k)
        sq = np.zeros((side, side, 4), np.float32)
        sq[..., :3] = GATE_FILL
        sq[..., 3] = 255
        ph = piece.shape[0]
        al = piece[..., 3:4] / 255.0
        sq[side - ph:, :piece.shape[1], :3] = piece[..., :3] * al + sq[side - ph:, :piece.shape[1], :3] * (1 - al)
        sq[..., 3] = 255 * shape
        c, sx, sy = canvas(sq)
        files[os.path.join(OUT_DIR, state + ".tga")] = tga(c)
        data[state] = (side, side, r4(sx), r4(sy))
        pieces[state] = sq
    cx, cy = gx0 + side / 2, gy0 + side / 2
    data["notice"] = {"h": r4(h / PX_NOTICE), "text": r4(WORDS_X / PX_NOTICE), "mid": r4(WORDS_MID / PX_NOTICE),
                      "pic": (r4(cx / PX_NOTICE), r4(cy / PX_NOTICE), r4(side / PX_NOTICE))}
    return pieces, (hx0, hy0, hx1, hy1)


# ---------------------------------------------------------------- the card and the list
def build_card(files, data):
    a = sheet("dungeon_call_d_card_empty.png")
    x0, y0, x1, y1 = CARD_TRIM
    a = a[y0:y1, x0:x1].copy()
    c0, c1 = CARD_CUT
    f = CARD_SEAM
    top, bot = a[:c0 + f], a[c1 - f:]
    t = np.linspace(0, 1, f + 2)[1:-1][:, None, None]
    seam = top[-f:] * (1 - t) + bot[:f] * t
    a = np.concatenate([top[:-f], seam, bot[f:]], axis=0)
    u = CARD_W / a.shape[1]                      # units a trimmed px
    pic = resize(a, CARD_W * PX_CARD, a.shape[0] * u * PX_CARD)
    c, sx, sy = canvas(pic)
    files[os.path.join(OUT_DIR, "card.tga")] = tga(c)
    data["card"] = (pic.shape[1], pic.shape[0], r4(sx), r4(sy))

    def y(v):   # a row of the original's, past the cut
        return (v - (c1 - c0) if v >= c1 else v) * u
    px0, py0, px1, py1 = CARD_AT["panel"]
    data["cardAt"] = {"w": r4(CARD_W), "h": r4(a.shape[0] * u), "panel": (r4(px0 * u), r4(y(py0)), r4(px1 * u),
                      r4(y(py1))), "title": r4(y(CARD_AT["title"][1])), "titleX": r4(CARD_AT["title"][0] * u),
                      "strip": (r4(y(CARD_AT["strip"][0])), r4(y(CARD_AT["strip"][1])))}
    return pic


def build_list(files, data):
    a = sheet("dungeon_call_d_list_empty.png")
    x0, y0, x1, y1 = LIST_TRIM
    a = a[y0:y1, x0:x1].copy()
    u = LIST_W / a.shape[1]
    c, sx, sy = canvas(a)
    files[os.path.join(OUT_DIR, "list.tga")] = tga(c)
    data["list"] = (a.shape[1], a.shape[0], r4(sx), r4(sy))
    at = {"w": r4(LIST_W), "h": r4(a.shape[0] * u), "k": r4(u)}
    for key, v in LIST_AT.items():
        at[key] = tuple(r4(q * u) for q in v)
    data["listAt"] = at
    return a


# ---------------------------------------------------------------- the buttons' sheet
def build_buttons(files, data):
    s = sheet("dungeon_call_d_buttons.png")
    lab, n = ndimage.label(ndimage.binary_closing(s[..., 3] > 128, iterations=3))
    blobs = []
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        if (lab[sl] == i).sum() > 500:
            blobs.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
    rows = {}
    for b in blobs:
        rows.setdefault(round((b[1] + b[3]) / 2 / 120), []).append(b)
    rows = [sorted(v, key=lambda b: b[0]) for _, v in sorted(rows.items())]
    assert [len(r) for r in rows] == [4, 4, 6, 1], [len(r) for r in rows]
    names = {
        "wide": rows[0][0], "wide_lit": rows[0][1], "wide_down": rows[0][2], "wide_off": rows[0][3],
        "small": rows[1][0], "small_lit": rows[1][1], "small_down": rows[1][2], "small_off": rows[1][3],
        "close": rows[2][0], "close_lit": rows[2][1], "close_down": rows[2][2], "ring": rows[2][3],
        "plate1": rows[2][4], "plate2": rows[2][5], "rule": rows[3][0],
    }
    # the drawn heights in units (the sketch's): the wide 30, the small 22, the close 26, the ring 46 (the card's
    # medallions), the plates as drawn at the wide's scale, the rule 2.5
    heights = {"wide": 30, "small": 22, "close": 26, "ring": 46, "plate1": 18, "plate2": 31, "rule": 2.5}
    pieces = {}
    for name, (bx0, by0, bx1, by1) in names.items():
        kind = name.split("_")[0]
        a = s[by0:by1, bx0:bx1]
        hpx = heights[kind] * PX_CARD
        k = min(1.0, hpx / a.shape[0])          # never bigger than its file
        p = resize(a, a.shape[1] * k, a.shape[0] * k)
        c, sx, sy = canvas(p)
        files[os.path.join(OUT_DIR, name + ".tga")] = tga(c)
        data[name] = (p.shape[1], p.shape[0], r4(sx), r4(sy))
        pieces[name] = p
    return pieces


def build():
    files, data = {}, {}
    notice, hole = build_notice(files, data)
    card = build_card(files, data)
    lst = build_list(files, data)
    buttons = build_buttons(files, data)
    return files, data, {"notice": notice, "hole": hole, "card": card, "list": lst, "buttons": buttons}


def lua(v, ind="\t\t"):
    if isinstance(v, dict):
        inner = ind + "\t"
        return "{\n" + "\n".join("%s%s = %s," % (inner, k, lua(v[k], inner)) for k in sorted(v)) + "\n" + ind + "}"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x, ind) for x in v) + " }"
    return repr(v)


# ---------------------------------------------------------------- the sketch (the build's layout, from the files)
def font(face, px):
    path = {"body": "Alegreya/Alegreya-Regular.ttf", "semi": "Alegreya/Alegreya-SemiBold.ttf",
            "bold": "Alegreya/Alegreya-Bold.ttf", "title": "AlegreyaSC/AlegreyaSC-Bold.ttf"}[face]
    return ImageFont.truetype(os.path.join(FONTS, path), max(6, int(round(px))))


class Sheet:
    def __init__(self, w_u, h_u, s):
        self.s = s
        self.im = Image.new("RGBA", (int(round(w_u * s)), int(round(h_u * s))), (0, 0, 0, 0))

    def lay(self, a, x, y, w, h, alpha=1.0):
        p = resize(a, w * self.s, h * self.s)
        if alpha < 1:
            p[..., 3] *= alpha
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        layer.paste(img(p), (int(round(x * self.s)), int(round(y * self.s))))
        self.im = Image.alpha_composite(self.im, layer)

    def slice3(self, a, x, y, w, h, cap_u=None):
        """a button cut by the client: its ends kept at its own scale, its middle laid to the width"""
        k = h / a.shape[0]                      # units a texture px
        cap = int(round(a.shape[1] * 0.14))
        cap_w = cap * k
        self.lay(a[:, :cap], x, y, cap_w, h)
        self.lay(a[:, cap:-cap], x + cap_w, y, w - 2 * cap_w, h)
        self.lay(a[:, -cap:], x + w - cap_w, y, cap_w, h)

    def text(self, x, y, words, face, size, colour, anchor="la", alpha=1.0):
        layer = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((x * self.s, y * self.s), words, font=font(face, size * self.s),
                                   fill=colour + (int(255 * alpha),), anchor=anchor)
        self.im = Image.alpha_composite(self.im, layer)


def role_icon(letter):
    name = {"T": "role_tank", "H": "role_healer", "D": "role_damage"}[letter]
    with Image.open(os.path.join(ICONS, name + ".tga")) as im:
        ic = im.convert("RGBA").resize((256, 256), Image.LANCZOS)
    inner = ic.crop((44, 44, 212, 212))
    m = Image.new("L", (168, 168), 0)
    ImageDraw.Draw(m).ellipse((0, 0, 167, 167), fill=255)
    a = np.array(inner).astype(np.float32)
    a[..., 3] = np.minimum(a[..., 3], np.array(m).astype(np.float32))
    return a


CLASS = {"Priest": (255, 255, 255), "Warrior": (199, 156, 110), "Rogue": (255, 244, 104), "Druid": (255, 124, 10),
         "Mage": (63, 199, 235), "Hunter": (170, 211, 114)}


def deep(c):
    return tuple(int(v * 0.42 + w * 0.18) for v, w in zip(c, INK_TITLE))


def lay_sketch(sh, data, P, ox, oy):
    B = P["buttons"]
    s = sh

    def button(x, y, w, h, words, kind, size, colour):
        s.slice3(B[kind], x, y, w, h)
        s.text(x + w / 2, y + h / 2 + 0.5, words, "semi", size, colour, "mm")

    def medal(cx, cy, d, letter, alpha=1.0):
        s.lay(B["ring"], cx - d / 2, cy - d / 2, d, d, alpha)
        if letter:
            s.lay(role_icon(letter), cx - d * 0.37, cy - d * 0.37, d * 0.74, d * 0.74, alpha)

    def plate(cx, top, w, h, lines, kind, size, alpha=1.0):
        s.lay(B[kind], cx - w / 2, top, w, h, alpha)
        n = len(lines)
        for i, line in enumerate(lines):
            dy = 0.6 if n == 1 else (1.0 if i == 0 else -0.2)
            s.text(cx, top + h * (i + 1) / (n + 1) + dy, line, "semi", size, INK_TITLE, "mm", 0.55 if alpha < 1 else 1)

    # the notice: the left end, middles as the words need, the right end; the gate under the left end
    n = data["notice"]
    x, y = ox + 280, oy
    lw, h = data["left"][0] / PX_NOTICE, data["left"][1] / PX_NOTICE
    mw = data["mid"][0] / PX_NOTICE
    rw = data["right"][0] / PX_NOTICE
    head, sub = "Dungeon call: Shadowfang Keep", "Healer and Damage open - click to answer"
    tw = font("bold", 15).getlength(head)
    need = max(1, n["text"] + tw + 10 - lw)
    px, py, side = n["pic"]
    s.lay(P["notice"]["open"], x + px - side / 2, y + py - side / 2, side, side)
    s.lay(P["notice"]["left"], x, y, lw, h)
    at = 0
    while at < need:
        take = min(mw, need - at)
        cut = P["notice"]["mid"]
        part = cut[:, int(round(cut.shape[1] * (1 - take / mw))):]
        s.lay(part, x + lw + at, y, take, h)
        at += take
    s.lay(P["notice"]["right"], x + lw + need, y, rw, h)
    s.text(x + n["text"], y + n["mid"] - 8.5, head, "bold", 15, INK_TITLE, "lm")
    s.text(x + n["text"], y + n["mid"] + 9, sub, "body", 12.5, INK_TEXT, "lm")

    # the card
    A = data["cardAt"]
    x, y = ox, oy + 100
    s.lay(P["card"], x, y, A["w"], A["h"])
    px0, py0, px1, py1 = A["panel"]
    cx = x + (px0 + px1) / 2
    s.text(x + A["titleX"], y + A["title"] + 0.5, "Dungeon Call", "title", 17, INK_TITLE, "mm")
    button_close = B["close"]
    s.lay(button_close, x + A["w"] - 50, y + A["title"] - 12, 24, 24)
    p0 = y + py0
    s.text(cx, p0 + 22, "Shadowfang Keep", "bold", 18, INK_TITLE, "mm")
    s.text(cx, p0 + 42, "Levels 22 to 30", "body", 12.5, INK_TEXT, "mm")
    s.lay(B["rule"], cx - 120, p0 + 54, 240, 2.5, 0.75)
    s.text(cx, p0 + 70, "Brakka (Tank, level 25) is looking for:", "body", 12.5, INK_TEXT, "mm")
    for i, (letter, lines, on) in enumerate((("T", ["Tank", "taken"], False), ("H", ["Healer", "1 open"], True),
                                             ("D", ["Damage", "3 open"], True))):
        mx = cx + (i - 1) * 86
        medal(mx, p0 + 110, 46, letter, 1 if on else 0.5)
        plate(mx, p0 + 137, 68, 31, lines, "plate2", 10.5, 1 if on else 0.55)
    fy = y + (A["strip"][0] + A["strip"][1]) / 2
    button(cx - 141, fy - 15, 152, 30, "Join as Healer", "wide", 13, IVORY)
    button(cx + 19, fy - 15, 112, 30, "Not now", "wide", 13, IVORY)

    # the list
    L = data["listAt"]
    x, y = ox + 380, oy + 110
    s.lay(P["list"], x, y, L["w"], L["h"])
    s.text(x + L["title"][0], y + L["title"][1] + 0.5, "Dungeon Call", "title", 17, INK_TITLE, "mm")
    s.lay(button_close, x + L["w"] - 52, y + L["title"][1] - 12, 24, 24)
    p = L["plate"]
    s.text(x + p[0] + 12, y + p[1] + (p[3] - p[1]) * 0.36, "Shadowfang Keep", "bold", 15, INK_TITLE, "lm")
    s.text(x + p[0] + 12, y + p[1] + (p[3] - p[1]) * 0.72, "Levels 22 to 30  -  6 answers", "body", 11.5, INK_TEXT,
           "lm")
    q = L["places"]
    span = q[2] - q[0]
    my = y + q[1] + (q[3] - q[1]) * 0.4
    for i in range(5):
        pcx = x + q[0] + span * (i + 0.5) / 5
        medal(pcx, my, 28, "T" if i == 0 else None)
        plate(pcx, my + 16, 42, 15, ["You" if i == 0 else "open"], "plate1", 9.5)
    pan = L["panel"]
    top, left, right = y + pan[1] + 6, x + pan[0], x + pan[2]
    rows = (("H", "Elyra", "Priest", 24, True), ("D", "Tomlin", "Warrior", 26, False),
            ("D", "Vexx", "Rogue", 24, False), ("H", "Morrowin", "Druid", 25, False),
            ("D", "Grukk", "Hunter", 23, False), ("D", "Sahra", "Mage", 24, False))
    rh = 29
    for i, (letter, name, cls, lvl, invited) in enumerate(rows):
        ry = top + i * rh
        medal(left + 18, ry + rh / 2, 23, letter)
        s.text(left + 36, ry + rh / 2 + 0.5, name, "bold", 14, deep(CLASS[cls]), "lm")
        s.text(left + 200, ry + rh / 2 + 0.5, "Level %d %s" % (lvl, cls), "body", 12.5, INK_TEXT, "lm")
        if invited:
            button(right - 92, ry + 4, 82, rh - 8, "Invited", "small_off", 11.5, FAINT)
        else:
            button(right - 92, ry + 4, 82, rh - 8, "Invite", "small", 11.5, IVORY)
        if i < len(rows) - 1:
            s.lay(B["rule"], left + 8, ry + rh - 1, right - left - 16, 1.8, 0.45)
    s.text(left + 12, top + 6 * rh + 7, "and 2 more", "body", 11.5, INK_FADED, "lm")
    st = L["strip"]
    fy = y + (st[0] + st[1]) / 2
    cx = x + L["w"] / 2
    button(cx - 166, fy - 15, 170, 30, "Call Again (4:20)", "wide", 13, IVORY)
    button(cx + 20, fy - 15, 120, 30, "End Call", "wide", 13, IVORY)


def states_strip(data, P, s):
    """the buttons' states in a row (rest, lit, pressed, off), and the gate shut / open"""
    B = P["buttons"]
    sh = Sheet(900, 40, s)
    x = 0
    for kind, w, h in (("wide", 110, 30), ("small", 70, 22)):
        for st in ("", "_lit", "_down", "_off"):
            sh.slice3(B[kind + st], x, 4, w, h)
            x += w + 8
        x += 10
    sh2 = Sheet(900, 64, s)
    x = 0
    for st in ("close", "close_lit", "close_down"):
        sh2.lay(B[st], x, 6, 26, 26)
        x += 34
    side = data["notice"]["pic"][2]
    for st in ("shut", "open"):
        sh2.lay(P["notice"][st], x + 10, 0, side, side)
        x += side + 14
    return sh.im, sh2.im


def sketch(folder, data, P):
    os.makedirs(folder, exist_ok=True)
    shot_path = os.path.join(os.path.dirname(ADDON), "..", "..", "World of Warcraft")   # unused fallback
    shot = None
    for cand in (r"F:/World of Warcraft/_forever_/Screenshots/WoWScrnShot_120126_085053.jpg",):
        if os.path.exists(cand):
            with Image.open(cand) as im:
                im.load()
                shot = im.convert("RGB")
    del shot_path
    for s, name in ((944 / 800, "sketch_game_size.jpg"), (2.0, "sketch_2x.png")):
        sh = Sheet(930, 575, s)
        lay_sketch(sh, data, P, 0, 4)
        g = sh.im
        if name.endswith(".jpg") and shot is not None:
            base = shot.crop((700, 60, 700 + g.width + 120, 60 + g.height + 80)).convert("RGBA")
            base.alpha_composite(g, (60, 40))
            d = ImageDraw.Draw(base)
            d.rectangle((0, base.height - 34, 700, base.height), fill=(0, 0, 0, 255))
            d.text((10, base.height - 30), "Dungeon Call, Oldschool D: the sketch (game size, 1.18 px a unit)",
                   fill=(255, 240, 200, 255), font=font("semi", 20))
            base.convert("RGB").save(os.path.join(folder, name), quality=90)
        else:
            a, b = states_strip(data, P, s)
            bg = Image.new("RGBA", (g.width + 80, g.height + 80 + a.height + b.height + 40), (26, 26, 28, 255))
            bg.alpha_composite(g, (40, 40))
            bg.alpha_composite(a, (40, g.height + 60))
            bg.alpha_composite(b, (40, g.height + 60 + a.height + 10))
            bg.convert("RGB").save(os.path.join(folder, name))


def main():
    global OUT_DIR
    args = sys.argv[1:]
    check = "--check" in args
    opts = {}
    for flag in ("--out", "--sketch"):
        if flag in args:
            i = args.index(flag)
            opts[flag] = args[i + 1] if i + 1 < len(args) else None
    bad = [a for a in args if a not in ("--check", "--out", "--sketch") and a not in opts.values()]
    if bad or None in opts.values():
        print("unknown argument: %s (nothing written)\n" % " ".join(bad or ["--out / --sketch without a folder"]))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    if "--out" in opts:
        OUT_DIR = os.path.abspath(opts["--out"])
    files, data, P = build()
    stale = []
    for path, blob in sorted(files.items()):
        path = os.path.join(OUT_DIR, os.path.basename(path))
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
    if "--sketch" in opts:
        sketch(opts["--sketch"], data, P)
    print("\toldschool = " + lua(data) + ",")
    print("%d files written to %s" % (len(stale), OUT_DIR) if stale else "nothing changed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
