"""
The chat bubbles in the book's look (2.1.116; the user, 2026-12-06: "Now you will remake the chat bubbles to fit the
theme", "Chat bubles are going to be custom made, disabling the default ones", then of four concepts "I like D very
much, but the player name who talks is not visible", and of three name styles "D with name line"): ChatGPT's piece
sheet for concept D, drawn empty by D's own chat (masters/chat_bubble/sources/chat_bubble_pieces_d.png), cut into the
textures MelloUI_Oldschool's ChatBubbles draws MelloUI's own bubbles with, and the numbers it lays them by
(Media/BubbleBook.lua). Plan: docs/plans/chat-bubbles.md.

Every piece is ChatGPT's, cut and never redrawn, at half the sheet's size (art px; P UI units an art px):
  - frame: the bubble's four corners whole (one atlas) and its four edges, each one seamless repeat cut from the middle
    of its side, CS art px deep. The gold and the rivets stay whole; the paper / stone inside the gold's dark inner
    outline fades out from FADE[0] to FADE[1] art px in, over the fill (so the paper's darkening toward the gold is the
    sheet's own);
  - fill: the paper (b, Parchment on) / stone (c, off) from the bubble's middle, its light evened, one seamless tile;
    b's paper (in the frame too) brought to the Character Book's page as the tooltip's is (BOOK_PAGE: the user's ruling
    of 2026-12-05 on the parchment's glare);
  - rule: the gold rule under the name (three-slice: its pointed ends whole, its middle one seamless repeat);
  - ribbon: the crimson bookmark ribbon, whole, its rolled top hidden behind the bubble.
The layout (LAYOUT, UI units) is measured on the picked concept (chatbubble_concepts/d_names.jpg, column 1) at PPU
concept px a unit: the body's capitals the size of the game's own bubble text's (ChatBubbleFont, FRIZQT 13).
Deterministic.

    python Tools/make_book_bubble.py             write them (MelloUI_Oldschool/Media/Bubble/, Media/BubbleBook.lua)
    python Tools/make_book_bubble.py --check     exit 1 unless every file is up to date
    python Tools/make_book_bubble.py --sketch    lay the game-size sketch (BuildData/output/chat_bubble_sketch/)
"""
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

from paths import ADDON, MASTERS, OUTPUT

SRC = os.path.join(MASTERS, "chat_bubble", "sources", "chat_bubble_pieces_d.png")
OUT_DIR = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Bubble")
DATA = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "BubbleBook.lua")
SKETCH = os.path.join(OUTPUT, "chat_bubble_sketch")
FACE = os.path.join(ADDON, "MelloUI_Oldschool", "Media", "Tooltip", "Alegreya-SemiBold-LF.ttf")

# the pieces on the sheet (sheet px: x0, y0, x1, y1, the art's own bounds)
BOX = {"b": (62, 43, 1134, 403), "c": (62, 458, 1134, 823)}
RULE = (70, 906, 1125, 933)
RIBBON = (1237, 377, 1442, 723)
# the gold's dark inner outline: what is darker than this (luma) bounds the paper / stone inside it
OUTLINE = {"b": 100, "c": 30}
P = 0.4             # UI units an art px (the frame and the fill): the corner caps' reach (87 sheet px) the concept's
                    # 17.4 units
CS = 56             # art px: the corners' square, the edges' depth (past the caps' reach and the paper's darkening)
FADE = (31, 56)     # art px in from the outer edge: the paper / stone of the frame pieces fades out between these
INSET = 9           # art px: the fill's box inside the bubble's (under the gold, inside the bevelled caps)
REPEAT = {"h": 128, "v": 32}     # art px: one repeat of a top / bottom edge, of a side (powers of two: the client
                                 # repeats each along its length, its file exactly one repeat long)
FILL_SRC = (688, 208)            # sheet px of the middle taken for the fill (its repeat + the cross-fade)
FILL_REPEAT = (640, 160)         # sheet px: the fill's repeat
FILL_FILE = (512, 128)           # px of the fill's file (its repeat resampled)
RULE_END, RULE_REPEAT = 24, 128  # art px: the rule's pointed ends, its middle's repeat
RULE_P = 0.2                     # UI units a rule art px: its bar the concept's 1.9 units
RIBBON_BODY = 88.5               # art px: the ribbon's width under its roll
BOOK_PAGE = (230, 184, 124)      # the Character Book's page (make_book_tooltip.py: the parchment's median)
PPU = 2.13                       # concept px (d_names.jpg) a UI unit
LAYOUT = {
    "text": 14.5,        # the text's size (Alegreya SemiBold): its capitals the game's bubble text's
    "name": 16.5,        # the name's size: capitals 1.125 the text's (the concept's 22.5 / 20 px)
    "pitch": 17.1,       # baseline to baseline (36.5 concept px)
    "padTopName": 9.4,   # the frame's top to the name's capitals (20 px)
    "nameRule": 5.9,     # the name's baseline to the rule's middle (12.5 px)
    "ruleText": 8.7,     # the rule's middle to the text's capitals (18.5 px)
    "padTop": 12.5,      # with no name: the frame's top to the text's capitals
    "padBottom": 14.6,   # the last baseline to the frame's bottom (31 px)
    "padSide": 18.0,     # the text's least room each side (33 to 43 px)
    "nameLeft": 23.5,    # the name from the frame's left (50 px), the least room after it
    "ruleSide": 15.0,    # the rule's ends from the frame's sides (28 to 37 px)
    "wrap": 180.0,       # the text's widest line (then evened: as narrow as its number of lines allows)
    "minWidth": 96.0,
    "ribbonWidth": 16.4,     # the ribbon's width under its roll (35 px)
    "ribbonShow": 19.7,      # how far it hangs under the frame (42 px)
}


# ---------------------------------------------------------------- helpers
def load():
    with Image.open(SRC) as im:
        im.load()
        return np.array(im.convert("RGBA")).astype(np.float32)


def premul(a):
    b = a.copy()
    b[..., :3] *= a[..., 3:4] / 255
    return b


def unpremul(b):
    a = b.copy()
    al = np.maximum(b[..., 3:4], 1e-3) / 255
    a[..., :3] = np.where(b[..., 3:4] > 0.5, b[..., :3] / al, 0)
    return a


def resize(a, w, h):
    """a straight-alpha RGBA array resized (premultiplied, so nothing clear bleeds its colour in)"""
    b = premul(a)
    chans = [np.array(Image.fromarray(b[..., c]).resize((w, h), Image.LANCZOS)) for c in range(4)]
    return unpremul(np.clip(np.dstack(chans), 0, 255))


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


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def seam(src, L, K, axis):
    """one repeat of L px along `axis`: its first K px cross-faded with the K px after its end (premultiplied)"""
    s = np.moveaxis(premul(src), axis, 0)
    out = s[:L].copy()
    w = ((np.arange(K) + 0.5) / K).reshape((K,) + (1,) * (s.ndim - 1))
    out[:K] = s[L:L + K] * (1 - w) + s[:K] * w
    return unpremul(np.moveaxis(out, 0, axis))


def luma(a):
    return 0.299 * a[..., 0] + 0.587 * a[..., 1] + 0.114 * a[..., 2]


def even(rgb, sigma):
    """the light evened: each channel over its blur, times its mean (the grain and the mottling kept)"""
    out = np.empty_like(rgb)
    for c in range(3):
        blur = ndimage.gaussian_filter(rgb[..., c], sigma, mode="reflect")
        out[..., c] = rgb[..., c] / np.maximum(blur, 1) * rgb[..., c].mean()
    return out


def r4(v):
    return round(float(v), 4)


# ---------------------------------------------------------------- the pieces
class Out:
    def __init__(self):
        self.files = {}

    def put(self, name, a):
        """a piece at the top left of a power-of-two file: its file, size and share of the file"""
        h, w = a.shape[:2]
        c = np.zeros((pot(h), pot(w), 4), np.float32)
        c[:h, :w] = a
        self.files[os.path.join(OUT_DIR, name + ".tga")] = tga(c)
        return {"file": name, "w": w, "h": h, "u": r4(w / pot(w)), "v": r4(h / pot(h))}

    def atlas(self, name, pieces):
        """pieces side by side in one file, 2 px apart: name -> its box (x, y, w, h)"""
        h = max(p.shape[0] for p in pieces.values())
        w = sum(p.shape[1] for p in pieces.values()) + 2 * (len(pieces) - 1)
        W, H = pot(w), pot(h)
        c = np.zeros((H, W, 4), np.float32)
        boxes, x = {}, 0
        for n, p in pieces.items():
            c[:p.shape[0], x:x + p.shape[1]] = p
            boxes[n] = [x, 0, p.shape[1], p.shape[0]]
            x += p.shape[1] + 2
        self.files[os.path.join(OUT_DIR, name + ".tga")] = tga(c)
        return {"file": name, "W": W, "H": H, "boxes": boxes}


def look_art(sheet, key):
    """the whole bubble at art px, its paper / stone fading out inward, and its fill tile (both straight alpha)"""
    x0, y0, x1, y1 = BOX[key]
    a = sheet[y0:y1, x0:x1].copy()
    H, W = a.shape[:2]
    # inside: what the gold's dark inner outline bounds (a flood from the middle through what is lighter)
    lab, _ = ndimage.label((luma(a) > OUTLINE[key]) & (a[..., 3] > 200))
    inside = lab == lab[H // 2, W // 2]
    assert not (inside[0].any() or inside[-1].any() or inside[:, 0].any() or inside[:, -1].any()), \
        "%s: the paper reaches the art's edge (the outline has a gap)" % key
    inside = ndimage.binary_fill_holes(inside)
    soft = ndimage.gaussian_filter(inside.astype(np.float32), 0.8)
    # b: the paper brought to the book's page (its median), the gold left as it is
    mid = a[H // 2 - 60:H // 2 + 60, W // 2 - 200:W // 2 + 200, :3].reshape(-1, 3)
    k = np.ones(3, np.float32)
    if key == "b":
        k = np.array(BOOK_PAGE, np.float32) / np.median(mid, 0)
        a[..., :3] *= (1 + soft[..., None] * (k - 1))
    # the fill: the middle, evened, one seamless repeat both ways, resampled to its file
    fw, fh = FILL_SRC
    src = sheet[y0 + H // 2 - fh // 2:y0 + H // 2 + fh // 2, x0 + W // 2 - fw // 2:x0 + W // 2 + fw // 2].copy()
    src[..., :3] = even(src[..., :3], 40) * k
    src[..., 3] = 255
    L, K = FILL_REPEAT
    t = seam(src, L, fw - L, 1)
    t = seam(t, K, fh - K, 0)
    fill = resize(t, *FILL_FILE)
    fill[..., 3] = 255
    # the frame: the paper / stone inside the outline fades out inward (by its distance from the nearest side)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    depth = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)) / 2   # art px
    fade = 1 - smooth((depth - FADE[0]) / (FADE[1] - FADE[0]))
    a[..., 3] *= (1 - soft) + soft * fade
    art = resize(a, round(W / 2), round(H / 2))
    return art, fill


def build_look(sheet, key, out):
    art, fill = look_art(sheet, key)
    H, W = art.shape[:2]
    c = CS
    data = {"P": P, "cs": c, "inset": INSET}
    data["corners"] = out.atlas(key + "_corners", {"tl": art[:c, :c], "tr": art[:c, -c:],
                                                    "bl": art[-c:, :c], "br": art[-c:, -c:]})
    L, K = REPEAT["h"], 24
    x = W // 2 - (L + K) // 2
    data["top"] = out.put(key + "_top", seam(art[:c, x:x + L + K], L, K, 1))
    data["bottom"] = out.put(key + "_bottom", seam(art[-c:, x:x + L + K], L, K, 1))
    L, K = REPEAT["v"], 16
    y = H // 2 - (L + K) // 2
    assert y >= c - 4 and y + L + K <= H - c + 4, "the side's repeat reaches into the corners"
    data["left"] = out.put(key + "_left", seam(art[y:y + L + K, :c], L, K, 0))
    data["right"] = out.put(key + "_right", seam(art[y:y + L + K, -c:], L, K, 0))
    data["fill"] = out.put(key + "_fill", fill)
    data["fill"]["P"] = r4(P * (FILL_REPEAT[0] / 2) / FILL_FILE[0])
    return data, art


def build_shared(sheet, out):
    x0, y0, x1, y1 = RULE
    rule = resize(sheet[y0:y1, x0:x1], round((x1 - x0) / 2), round((y1 - y0) / 2))
    h, w = rule.shape[:2]
    E, L, K = RULE_END, RULE_REPEAT, 24
    m = w // 2 - (L + K) // 2
    mid = seam(rule[:, m:m + L + K], L, K, 1)
    strip = np.concatenate([rule[:, :E], mid, rule[:, -E:]], axis=1)
    r = {"P": RULE_P}
    r["ends"] = out.atlas("rule_ends", {"left": rule[:, :E], "right": rule[:, -E:]})
    r["mid"] = out.put("rule_mid", mid)
    x0, y0, x1, y1 = RIBBON
    rib = resize(sheet[y0:y1, x0:x1], round((x1 - x0) / 2), round((y1 - y0) / 2))
    b = out.put("ribbon", rib)
    b.update({"P": r4(LAYOUT["ribbonWidth"] / RIBBON_BODY)})
    return {"rule": r, "ribbon": b}, strip, rib


def lua(v, ind=""):
    if isinstance(v, dict):
        inner = ind + "\t"
        parts = []
        for k in sorted(v, key=lambda x: (isinstance(v[x], (dict, list, tuple)), str(x))):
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
-- MelloUI Oldschool - the chat bubbles' art and numbers (2.1.116, concept D with the name line). Made by
-- Tools/make_book_bubble.py from ChatGPT's piece sheet (docs/plans/chat-bubbles.md): do not edit by hand, run the
-- tool again.
--   b (Parchment on), c (off); every piece's size in art px, P UI units an art px.
--   A piece: file (Media/Bubble/<file>.tga), w, h (px), u, v (its share of the file). An atlas: W, H and boxes.
--   corners: cs px square, drawn whole; top / bottom / left / right: one repeat of an edge, cs deep, its file
--     exactly one repeat long (the client repeats it between the corners); fill: the paper / stone tile, its file
--     one repeat each way (its own P), `inset` px inside the bubble's box.
--   rule: its ends (an atlas, left / right) whole, its middle (one repeat) between them; ribbon: whole, its own P.
--   layout: UI units (sizes, gaps, the ribbon's width and how far it hangs under the frame).
--------------------------------------------------------------------------------
local _, ns = ...
ns.BubbleBookData = """


def build():
    sheet = load()
    out = Out()
    data, arts = {}, {}
    for key in ("b", "c"):
        data[key], arts[key] = build_look(sheet, key, out)
    shared, rule, rib = build_shared(sheet, out)
    data.update(shared)
    data["layout"] = dict(LAYOUT)
    out.files[DATA] = (HEADER + lua(data) + "\n").replace("\n", "\r\n").encode("utf-8")
    return out.files, data


# ---------------------------------------------------------------- the sketch (the build's own drawing, at game size)
U = 1.18     # screen px a UI unit (the user's game: make_book_tooltip's sketch, measured on their tooltip)
SHOTS = r"F:\World of Warcraft\_forever_\Screenshots"
GROUNDS = {"bright": ("WoWScrnShot_120526_184745.jpg", (690, 300, 1970, 1020)),
           "dark": ("WoWScrnShot_120526_070128.jpg", (980, 300, 2260, 1020))}
# the game's chat colours (ChatTypeInfo) and class colours
SAY, PARTY, YELL = (1, 1, 1), (0.667, 0.667, 1), (1, 0.251, 0.251)
CLASS = {"PALADIN": (0.96, 0.55, 0.73), "MAGE": (0.25, 0.78, 0.92), "WARRIOR": (0.78, 0.61, 0.43),
         "PRIEST": (1, 1, 1)}
INK_B, INK_C = (70 / 255, 42 / 255, 16 / 255), (244 / 255, 232 / 255, 208 / 255)   # the tooltip's text inks
NPC_B, NPC_C = (0.165, 0.114, 0.071), (0.965, 0.871, 0.620)                          # QuestInk title / plateLit
SCENES = {
    "bright": [((570, 455), "Aelwen", "PALADIN", SAY, "Have you seen the Defias near the old mill?"),
               ((905, 185), "Brannoc", "MAGE", PARTY, "Pull after this one, I need to drink."),
               ((330, 560), "Gorrak", "WARRIOR", SAY, "lol"),
               ((1120, 420), "Captain Halvor", None, YELL, "Guards! Intruders in the courtyard!")],
    "dark": [((290, 520), "Aelwen", "PALADIN", SAY, "Have you seen the Defias near the old mill?"),
             ((760, 330), "Brannoc", "MAGE", PARTY, "Pull after this one, I need to drink."),
             ((1100, 520), None, None, SAY, "A bubble whose speaker is not known: no name, no rule.")],
}


def lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def srgb(c):
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def ink_of(rgb):
    """QuestInk's InkOf for a colour that means something (not a sheet): its hue at luminance 0.055"""
    r, g, b = rgb
    mx, mn = max(rgb), min(rgb)
    if mx == 0 or (mx - mn) / mx < 0.25:
        return INK_B
    R, G, B = lin(r), lin(g), lin(b)
    L = 0.2126 * R + 0.7152 * G + 0.0722 * B
    if L <= 0.055:
        return rgb
    k = 0.055 / L
    return (srgb(R * k), srgb(G * k), srgb(B * k))


NAME_TARGET = 0.09     # a name's luminance on the paper: 4 : 1 on the book's page (a large, heavy face)


def name_ink(rgb):
    """a name's colour on the paper as the concept draws it: its hue, vivid (saturation at least 0.75), dark enough
    to read (luminance NAME_TARGET); a colourless one the title ink"""
    import colorsys
    mx, mn = max(rgb), min(rgb)
    if mx == 0 or (mx - mn) / mx < 0.25:
        return NPC_B
    h, l, s = colorsys.rgb_to_hls(*rgb)
    s = max(s, 0.75)

    def lum(light):
        r, g, b = colorsys.hls_to_rgb(h, light, s)
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    lo, hi = 0.0, 1.0
    for _ in range(30):
        m = (lo + hi) / 2
        if lum(m) > NAME_TARGET:
            hi = m
        else:
            lo = m
    return colorsys.hls_to_rgb(h, lo, s)


def colours(key, cls, chat):
    if key == "b":
        text = INK_B if chat == SAY else ink_of(chat)
        name = name_ink(CLASS[cls]) if cls else NPC_B
    else:
        text = INK_C if chat == SAY else chat
        name = CLASS[cls] if cls else NPC_C
    return tuple(int(round(c * 255)) for c in text), tuple(int(round(c * 255)) for c in name)


def wrap(font, text, width):
    lines, cur = [], ""
    for word in text.split():
        t = (cur + " " + word).strip()
        if font.getlength(t) <= width or not cur:
            cur = t
        else:
            lines.append(cur)
            cur = word
    return lines + [cur]


def wrap_even(font, text, width):
    """as few lines as `width` allows, then as narrow as that many lines allow (no word left alone on a line)"""
    lines = wrap(font, text, width)
    if len(lines) < 2:
        return lines
    lo, hi = 0.0, width
    for _ in range(14):
        m = (lo + hi) / 2
        if len(wrap(font, text, m)) <= len(lines):
            hi = m
        else:
            lo = m
    return wrap(font, text, hi)


def over(dst, src, x, y):
    """src (straight RGBA float) composited over dst at (x, y) px (clipped)"""
    h, w = src.shape[:2]
    X0, Y0, X1, Y1 = max(x, 0), max(y, 0), min(x + w, dst.shape[1]), min(y + h, dst.shape[0])
    if X0 >= X1 or Y0 >= Y1:
        return
    s = src[Y0 - y:Y1 - y, X0 - x:X1 - x]
    d = dst[Y0:Y1, X0:X1]
    a = s[..., 3:4] / 255
    da = d[..., 3:4] / 255
    oa = a + da * (1 - a)
    d[..., :3] = np.where(oa > 0, (s[..., :3] * a + d[..., :3] * da * (1 - a)) / np.maximum(oa, 1e-6), 0)
    d[..., 3:4] = oa * 255


def strip(dst, piece, x, y, length, axis):
    """an edge's repeat laid side by side from (x, y) for `length` px along axis (the last one cut short)"""
    n = piece.shape[1 - axis] if axis == 0 else piece.shape[0]
    pos = 0
    while pos < length:
        part = min(n, length - pos)
        if axis == 0:
            over(dst, piece[:, :part], x + pos, y)
        else:
            over(dst, piece[:part], x, y + pos)
        pos += part


def lay_bubble(canvas, draw, key, look, shared, head, name, cls, chat, text):
    lay = LAYOUT
    f_text = ImageFont.truetype(FACE, round(lay["text"] * U))
    f_name = ImageFont.truetype(FACE, round(lay["name"] * U))
    cap_t = -f_text.getbbox("H", anchor="ls")[1]
    cap_n = -f_name.getbbox("H", anchor="ls")[1]
    lines = wrap_even(f_text, text, lay["wrap"] * U)
    tw = max(f_text.getlength(l) for l in lines)
    nw = f_name.getlength(name) if name else 0
    W = max(lay["minWidth"] * U, tw + 2 * lay["padSide"] * U, (nw + 2 * lay["nameLeft"] * U) if name else 0)
    if name:
        rule_y = lay["padTopName"] * U + cap_n + lay["nameRule"] * U
        first = rule_y + lay["ruleText"] * U + cap_t
    else:
        first = lay["padTop"] * U + cap_t
    Hh = first + (len(lines) - 1) * lay["pitch"] * U + lay["padBottom"] * U
    Hh = max(Hh, 2 * CS * P * U)
    if Hh > first + (len(lines) - 1) * lay["pitch"] * U + lay["padBottom"] * U and not name:
        first += (Hh - (first + (len(lines) - 1) * lay["pitch"] * U + lay["padBottom"] * U)) / 2
    W, Hh = int(round(W)), int(round(Hh))
    hx, hy = head
    bx = int(round(hx - W / 2))
    by = int(round(hy - lay["ribbonShow"] * U - Hh))
    # the bubble drawn at art px, then brought to the screen's (as the client samples the art down)
    k = 1 / (P * U)                 # art px a screen px
    AW, AH = int(round(W * k)), int(round(Hh * k))
    layer = np.zeros((AH, AW, 4), np.float32)
    fill = look["fill_art"]
    fk = P / look["fill"]["P"]      # fill px an art px
    ft = resize(fill, int(round(fill.shape[1] / fk)), int(round(fill.shape[0] / fk)))
    fh, fw = ft.shape[:2]
    for yy in range(INSET, AH - INSET, fh):
        for xx in range(INSET, AW - INSET, fw):
            over(layer, ft[:min(fh, AH - INSET - yy), :min(fw, AW - INSET - xx)], xx, yy)
    c = CS
    strip(layer, look["top_art"], c, 0, AW - 2 * c, 0)
    strip(layer, look["bottom_art"], c, AH - c, AW - 2 * c, 0)
    strip(layer, look["left_art"], 0, c, AH - 2 * c, 1)
    strip(layer, look["right_art"], AW - c, c, AH - 2 * c, 1)
    for n, (x, y) in (("tl", (0, 0)), ("tr", (AW - c, 0)), ("bl", (0, AH - c)), ("br", (AW - c, AH - c))):
        over(layer, look["corner_art"][n], x, y)
    if name:
        rk = RULE_P / P             # art px a rule px
        r = shared["rule_art"]
        r = resize(r, int(round(r.shape[1] * rk)), max(1, int(round(r.shape[0] * rk))))
        E = int(round(RULE_END * rk))
        mid = r[:, E:r.shape[1] - E]
        x0 = int(round(lay["ruleSide"] / P))
        x1 = AW - x0
        ry = int(round(rule_y * k - r.shape[0] / 2))
        over(layer, r[:, :E], x0, ry)
        strip(layer, mid, x0 + E, ry, x1 - x0 - 2 * E, 0)
        over(layer, r[:, -E:], x1 - E, ry)
    screen = resize(layer, W, Hh)
    # the ribbon behind the bubble
    rib = shared["ribbon_art"]
    s = shared["ribbon"]["P"] * U
    rib = resize(rib, int(round(rib.shape[1] * s)), int(round(rib.shape[0] * s)))
    over(canvas, rib, int(round(hx - rib.shape[1] / 2)), int(round(hy - rib.shape[0])))
    over(canvas, screen, bx, by)
    return (bx, by, W, Hh, first, rule_y if name else None, lines, f_text, f_name, cap_n)


def text_of(draw, key, geo, name, cls, chat):
    bx, by, W, Hh, first, rule_y, lines, f_text, f_name, cap_n = geo
    tcol, ncol = colours(key, cls, chat)
    if name:
        draw.text((bx + LAYOUT["nameLeft"] * U, by + LAYOUT["padTopName"] * U + cap_n), name, font=f_name,
                  fill=ncol + (255,), anchor="ls")
    for i, l in enumerate(lines):
        draw.text((bx + W / 2, by + first + i * LAYOUT["pitch"] * U), l, font=f_text, fill=tcol + (255,), anchor="ms")


def looks_for_sketch():
    sheet = load()
    out = Out()
    looks = {}
    for key in ("b", "c"):
        data, art = build_look(sheet, key, out)
        H, W = art.shape[:2]
        c = CS
        data["corner_art"] = {"tl": art[:c, :c], "tr": art[:c, -c:], "bl": art[-c:, :c], "br": art[-c:, -c:]}
        L, K = REPEAT["h"], 24
        x = W // 2 - (L + K) // 2
        data["top_art"] = seam(art[:c, x:x + L + K], L, K, 1)
        data["bottom_art"] = seam(art[-c:, x:x + L + K], L, K, 1)
        L, K = REPEAT["v"], 16
        y = H // 2 - (L + K) // 2
        data["left_art"] = seam(art[y:y + L + K, :c], L, K, 0)
        data["right_art"] = seam(art[y:y + L + K, -c:], L, K, 0)
        data["fill_art"] = look_art(sheet, key)[1]
        looks[key] = data
    shared, rule, rib = build_shared(sheet, out)
    shared["rule_art"], shared["ribbon_art"] = rule, rib
    return looks, shared


def sketch():
    os.makedirs(SKETCH, exist_ok=True)
    looks, shared = looks_for_sketch()
    made = []
    for ground, (f, box) in GROUNDS.items():
        with Image.open(os.path.join(SHOTS, f)) as im:
            base = np.array(im.convert("RGBA").crop(box)).astype(np.float32)
        for key in ("b", "c"):
            canvas = base.copy()
            geos = []
            for head, name, cls, chat, text in SCENES[ground]:
                geos.append(lay_bubble(canvas, None, key, looks[key], shared, head, name, cls, chat, text))
            pic = img(canvas)
            draw = ImageDraw.Draw(pic)
            for geo, (head, name, cls, chat, text) in zip(geos, SCENES[ground]):
                text_of(draw, key, geo, name, cls, chat)
            p = os.path.join(SKETCH, "bubble_%s_%s_1to1.png" % (key, ground))
            pic.convert("RGB").save(p)
            made.append(p)
    # the concept beside the build, both at the concept's size (the build drawn at PPU px a unit)
    global U
    keepU = U
    U = PPU
    with Image.open(os.path.join(OUTPUT, "chatbubble_concepts", "d_names.jpg")) as im:
        concept = im.convert("RGBA")
    for key, crop in (("b", (20, 135, 410, 400)), ("c", (20, 435, 410, 680))):
        part = np.array(concept.crop(crop)).astype(np.float32)
        side = np.zeros((part.shape[0], int(part.shape[1] * 2.3) + 20, 4), np.float32)
        side[..., :3] = part[..., :3].mean((0, 1))
        side[..., 3] = 255
        side[:, :part.shape[1]] = part
        if key == "b":
            sc = ((part.shape[1] + 20 + part.shape[1] * 0.65, crop[3] - crop[1] - 40), "Aelwen", "PALADIN", SAY,
                  "Have you seen the Defias near the old mill?")
        else:
            sc = ((part.shape[1] + 20 + part.shape[1] * 0.65, crop[3] - crop[1] - 40), "Gorrak", "WARRIOR", PARTY,
                  "Pull after this one, I need mana.")
        geo = lay_bubble(side, None, key, looks[key], shared, *sc)
        pic = img(side)
        text_of(ImageDraw.Draw(pic), key, geo, sc[1], sc[2], sc[3])
        p = os.path.join(SKETCH, "concept_vs_build_%s.png" % key)
        pic.convert("RGB").save(p)
        made.append(p)
    U = keepU
    print("\n".join(made))


def main():
    args = sys.argv[1:]
    if "--sketch" in args:
        sketch()
        return 0
    check = "--check" in args
    bad = [a for a in args if a not in ("--check",)]
    if bad:
        print("unknown argument: %s (nothing written)\n" % " ".join(bad))
        print(__doc__[__doc__.index("    python Tools/"):].rstrip())
        return 2
    files, _ = build()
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
    print("%d files, %d written" % (len(files), len(stale)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
