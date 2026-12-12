"""
The Oldschool tooltip's parchment from ChatGPT's painting (2.1.117, the Design Standard's ART REQUEST 1): the pieces
Tools/make_book_tooltip.py writes for look B, cut from ONE picture ChatGPT painted to its own targets -- on a flat
ground, a rectangle of the paper (the fill) on the left and one complete rectangular outline of the worn edge, fading
to the ground on its inner side, on the right.

Who does what (docs/DESIGN-STANDARD.md 4.8, "Art: three hands"; ChatGPT's ruling of 2026-12-07,
BuildData/output/design_standard/gpt/answer_art_request1_takes.md): ChatGPT paints, this tool only integrates. What it
does, and nothing else:
  - crops; resizes each piece ONCE (Lanczos, SCALE art px a painted px);
  - closes the fill's wrap with a blend at most SEAM art px wide per boundary, and each edge strip's repeat and each
    corner's join to the strip beside it likewise (all "approved" in the ruling);
  - lifts the outline off the flat ground (approved) and lays it OVER the painting's own paper, so the paper follows
    the worn outline: a px of the outline is `alpha` its own and the rest the paper's, alpha 1 from the outline to
    its ridge and, past it, the px's strength against the ground over the ridge's -- so the result is the painted px
    plus (1 - alpha) x (paper - ground), no tone of the painting changed;
  - fades each edge piece out over the paper inside it (paper into paper: FEATHER), so the tiled fill takes over.
It never changes a hue, a brightness, the grain or the ageing gradient. What it measures is returned as `report`
(the fill against the standard's limits before and after the wrap's blend, the wrap's step, the edge's depths in art
px, each repeat's length and join); a painting outside its limits goes back to ChatGPT, it is not corrected here.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

import make_design_standard as design
from paths import MASTERS

SCALE = 0.44        # art px a painted px: the worn edge's depths land inside the ruling's (3-6 and 8-14 art px)
SEAM = 8            # art px: the widest blend a boundary may have (the ruling's)
CS = 36             # art px: a corner's square (tt_redo.CS, the panel's `cs`)
D = 36              # art px: an edge's depth (tt_redo.D)
FEATHER = (17, 29)  # art px in from the outline: a piece whole to the first, faded out by the second (paper on paper)
PAD = 8             # art px of ground kept round the outline's box
LIMITS = ((0xDA, 0xB9, 0x82), (0xDF, 0xC1, 0x8E), (0xE8, 0xCC, 0x9D))   # darkest, nominal, lightest (F1.6)
WEIGHTS = np.array([0.2126, 0.7152, 0.0722], np.float32)
# the one parchment (ChatGPT's ruling of 2026-12-07, gpt/answer_art_request2.md): the painting every paper of the
# family is cut from, the side of the file its square tile repeats in, and the units an art px of the tooltip is on
# the screen (TooltipBook.lua's P) -- a painted px is SCALE * P units wherever the paper lies
PAINTING = os.path.join(MASTERS, "book_tooltip", "gpt_request1", "tooltip_paper_v2.png")
TILE_PX = 256
P = 0.3538


def hexa(v):
    return "#%02X%02X%02X" % tuple(int(round(float(x))) for x in v)


def lanczos(a, w, h):
    """one resampling of a float picture (any channels), each channel by itself"""
    chans = [np.asarray(Image.fromarray(a[..., c].astype(np.float32), "F").resize((w, h), Image.LANCZOS))
             for c in range(a.shape[2])]
    return np.dstack(chans).astype(np.float32)


def premul(a):
    b = a.copy()
    b[..., :3] *= a[..., 3:4] / 255
    return b


def unpremul(b):
    a = b.copy()
    k = np.maximum(b[..., 3:4], 1e-3) / 255
    a[..., :3] = np.where(b[..., 3:4] > 0.5, b[..., :3] / k, 0)
    return a


def lerp(a, b, w):
    """two RGBA pieces blended (premultiplied), w the share of b"""
    return unpremul(premul(a) * (1 - w) + premul(b) * w)


def pieces_of(a, ground):
    """the picture's two pieces: (the fill's box, the outline's box), each (x0, y0, x1, y1)"""
    d = np.abs(a - ground).max(2)
    lab, n = ndimage.label(ndimage.binary_closing(d > 30, iterations=2))
    found = []
    for i, sl in enumerate(ndimage.find_objects(lab)):
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        if h * w >= 0.05 * a.shape[0] * a.shape[1]:
            found.append(((lab[sl] == i + 1).mean(), (sl[1].start, sl[0].start, sl[1].stop, sl[0].stop)))
    if len(found) != 2:
        raise SystemExit("the painting holds %d large pieces, not a fill and an outline" % len(found))
    found.sort(reverse=True)
    if found[0][0] < 0.97 or found[1][0] > 0.5:
        raise SystemExit("the painting's pieces are not a full rectangle and a hollow outline (%.2f, %.2f filled)"
                         % (found[0][0], found[1][0]))
    return found[0][1], found[1][1]


def tones(rgb, art_px, mode="wrap"):
    """a fill's reading tones: its colour over the room a letter stands on (12 art px of the tooltip), a px of `rgb`
    being `art_px` of them (a painted px SCALE, a px of the tooltip's pieces 1)"""
    k = max(int(round(12 / art_px)), 1)
    return np.dstack([ndimage.uniform_filter(rgb[..., c], k, mode=mode) for c in range(3)])


def fill_numbers(rgb, art_px, mode="wrap", limits=LIMITS):
    lo, nom, hi = (np.array(v, np.float32) for v in limits)
    low = tones(rgb, art_px, mode)
    L = low @ WEIGHTS
    flat = low.reshape(-1, 3)
    mean = rgb.reshape(-1, 3).mean(0)
    return {
        "mean": mean, "off": mean - nom,
        "dark": flat[np.argmin(L)], "light": flat[np.argmax(L)],
        "under": float((low < lo - 0.5).any(2).mean()), "over": float((low > hi + 0.5).any(2).mean()),
        "low": low,
    }


def wrap_step(rgb, art_px):
    """the tone step across each wrap against the step between neighbours inside: (left-right, top-bottom)"""
    low = tones(rgb, art_px)
    out = []
    for ax in (1, 0):
        b = np.moveaxis(low, ax, 0)
        out.append((float(np.abs(b[0] - b[-1]).mean()), float(np.abs(np.diff(b, axis=0)).mean())))
    return out


def seamless_fill(src, x0, y0, w, h, k):
    """the fill's tile w x h from (x0, y0) of the painted fill, its last k px along each way blended into the k px
    before its first (so its end runs on into its start)"""
    a = src[y0 - k:y0 + h, x0 - k:x0 + w]
    wx = np.linspace(0, 1, k, dtype=np.float32)[None, :, None]
    b = a[:, k:].copy()
    b[:, w - k:] = b[:, w - k:] * (1 - wx) + a[:, :k] * wx
    c = b[k:].copy()
    wy = np.linspace(0, 1, k, dtype=np.float32)[:, None, None]
    c[h - k:] = c[h - k:] * (1 - wy) + b[:k] * wy
    return c


def oriented(arr, side):
    """a piece in the picture's orientation turned so its outer side is row 0 and it runs along x"""
    if side == "top":
        return arr
    if side == "bottom":
        return arr[::-1]
    if side == "left":
        return np.transpose(arr, (1, 0, 2))
    return np.transpose(arr[:, ::-1], (1, 0, 2))


def back(arr, side):
    if side == "top":
        return arr
    if side == "bottom":
        return arr[::-1]
    if side == "left":
        return np.transpose(arr, (1, 0, 2))
    return np.transpose(arr, (1, 0, 2))[:, ::-1]


def outline_depth(s):
    """per column: the first row whose alpha is over half (the outline's depth)"""
    on = s[..., 3] > 127
    return np.where(on.any(0), np.argmax(on, 0), s.shape[0]).astype(np.float32)


def repeat_of(s, k):
    """one repeat of a strip (top orientation), as long as the painting allows: its last k px blended into the k px
    before its first, cut where the outline's depth and the colours there match best. (tile, (cost, start, length))"""
    depth = outline_depth(s)
    lum = premul(s)[..., :3].mean(2)
    n = s.shape[1]
    best = None
    for T in range(int(n * 0.6), n - k + 1):
        for st in range(k, n - T + 1):
            a, b = slice(st + T - k, st + T), slice(st - k, st)
            c = float(np.abs(depth[a] - depth[b]).mean() + np.abs(lum[:, a] - lum[:, b]).mean() / 20.0)
            if best is None or c < best[0]:
                best = (c, st, T)
    _, st, T = best
    tile = s[:, st:st + T].copy()
    w = np.linspace(0, 1, k, dtype=np.float32)[None, :, None]
    tile[:, T - k:] = lerp(tile[:, T - k:], s[:, st - k:st], w)
    return tile, best


class Sheet:
    """the outline laid over the painting's paper, in art px: its art, its alpha the outline's (faded inward by
    FEATHER), its box (the outline's outermost px)"""

    def __init__(self, rgb, ground):
        g = float(np.mean(ground))
        lum = rgb.mean(2)
        hard = ndimage.binary_opening(lum > g + 9, iterations=2)
        hard = ndimage.binary_fill_holes(hard)
        lab, n = ndimage.label(hard)
        sizes = ndimage.sum(hard, lab, range(1, n + 1))
        hard = lab == (int(np.argmax(sizes)) + 1)
        soft = np.clip((lum - g - 3) / 14.0, 0, 1)
        inner = ndimage.binary_erosion(hard, iterations=3)
        alpha = np.where(inner, 1.0, soft * ndimage.binary_dilation(hard, iterations=2))
        a3 = np.maximum(alpha, 1e-3)[..., None]
        self.rgb = np.clip((rgb - (1 - alpha[..., None]) * np.asarray(ground, np.float32)) / a3, 0, 255)
        self.alpha = alpha
        self.dist = ndimage.distance_transform_edt(alpha > 0.5)
        f0, f1 = FEATHER
        self.feather = np.clip((f1 - self.dist) / float(f1 - f0), 0, 1)
        ys, xs = np.nonzero(alpha > 0.5)
        self.box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)

    def rgba(self, x0, y0, x1, y1):
        sl = (slice(y0, y1), slice(x0, x1))
        return np.dstack([self.rgb[sl], self.alpha[sl] * self.feather[sl] * 255]).astype(np.float32)

    def strip(self, side):
        """the edge between two corners, D deep, in the top's orientation"""
        x0, y0, x1, y1 = self.box
        if side == "top":
            a = self.rgba(x0 + CS, y0, x1 - CS, y0 + D)
        elif side == "bottom":
            a = self.rgba(x0 + CS, y1 - D, x1 - CS, y1)
        elif side == "left":
            a = self.rgba(x0, y0 + CS, x0 + D, y1 - CS)
        else:
            a = self.rgba(x1 - D, y0 + CS, x1, y1 - CS)
        return oriented(a, side)

    def corner(self, n, tiles, k):
        """a corner's square, its two inner sides blended into the repeats beside it over k px"""
        x0, y0, x1, y1 = self.box
        X = x0 if n[1] == "l" else x1 - CS
        Y = y0 if n[0] == "t" else y1 - CS
        piece = self.rgba(X, Y, X + CS, Y + CS)
        hz = "top" if n[0] == "t" else "bottom"
        vt = "left" if n[1] == "l" else "right"
        H = back(tiles[hz], hz)      # (D, T)
        V = back(tiles[vt], vt)      # (T, D)
        w = np.linspace(0, 1, k, dtype=np.float32)
        if n[1] == "l":   # its right side runs into the horizontal edge's first column: toward that edge's tail
            piece[:, CS - k:] = lerp(piece[:, CS - k:], H[:, H.shape[1] - k:], w[None, :, None])
        else:             # its left side follows the horizontal edge's last column: from that edge's head
            piece[:, :k] = lerp(piece[:, :k], H[:, :k], (1 - w)[None, :, None])
        if n[0] == "t":
            piece[CS - k:] = lerp(piece[CS - k:], V[V.shape[0] - k:], w[:, None, None])
        else:
            piece[:k] = lerp(piece[:k], V[:k], (1 - w)[:, None, None])
        return piece


def fill_origin(a):
    """the painted fill's usable rectangle: (x0, y0, widest, tallest, unit, k) -- its origin a margin and the blend's
    room in from the painted rectangle, the room for a tile in whole units, the unit (25 painted px are 11 art px) and
    the widest blend, all painted px. One reckoning for every surface that wears the painting"""
    ground = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3)]), 0)
    fbox, _ = pieces_of(a, ground)
    unit = int(round(1 / SCALE * 11))
    assert abs(unit * SCALE - 11) < 1e-6, "SCALE must turn a whole number of painted px into 11 art px"
    k = int(SEAM / SCALE)
    edge = 8
    x0, y0 = fbox[0] + edge + k, fbox[1] + edge + k
    return x0, y0, (fbox[2] - edge - x0) // unit * unit, (fbox[3] - edge - y0) // unit * unit, unit, k


def square_tile(path, out, limits):
    """the painting's fill as ONE square tile for a surface that repeats a whole file both ways (the chat's and the
    Quest Tracker's paper; ChatGPT's ruling of 2026-12-07, gpt/answer_art_request2.md: "ONE PARCHMENT ... at the same
    grain size on screen as the tooltip"): the tooltip's own origin, units and wrap blend, the longest square of
    whole units, resized ONCE to `out` px a side (a file that repeats is a power of two). `limits`: this surface's
    (darkest, nominal, lightest). -> {tile (RGBA), side (painted px: at SCALE art px a px, the tooltip's units an art
    px, its one repeat on the screen), report, ok}"""
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    x0, y0, fw, fh, unit, k = fill_origin(a)
    side = min(fw, fh)
    raw = a[y0:y0 + side, x0:x0 + side]
    tile = seamless_fill(a, x0, y0, side, side, k)
    # (the wrap's own px round it for the one resize, a whole number of the file's px)
    pad = next(p for p in range(unit, side, unit) if abs(p * out / side - round(p * out / side)) < 1e-6)
    padded = np.pad(tile, ((pad, pad), (pad, pad), (0, 0)), mode="wrap")
    n = int(round(padded.shape[0] * out / side))
    m = int(round(pad * out / side))
    done = lanczos(padded, n, n)[m:-m, m:-m]
    assert done.shape[:2] == (out, out), done.shape
    px = SCALE * side / out   # art px of the tooltip a px of the file
    report = ["the tile %d x %d painted px from (%d, %d), blended over %d painted px a boundary, one resize to %d px "
              "(%.3f px a painted px)" % (side, side, x0, y0, k, out, out / side)]
    numbers = {}
    for name, pic, art in (("as painted", raw, SCALE), ("after the wrap's blend", tile, SCALE), ("in the file", done, px)):
        v = numbers[name] = fill_numbers(pic, art, limits=limits)
        report.append("%s: mean %s (off the nominal %s by %+d %+d %+d), reading tones %s to %s, under the darkest limit "
                      "%.1f %%, over the lightest %.1f %%"
                      % (name, hexa(v["mean"]), hexa(limits[1]), *[int(round(x)) for x in v["off"]], hexa(v["dark"]),
                         hexa(v["light"]), v["under"] * 100, v["over"] * 100))
    for name, pic, art in (("as painted", raw, SCALE), ("in the file", done, px)):
        (lr, lr_in), (tb, tb_in) = wrap_step(pic, art)
        report.append("wrap %s: tone step left-right %.2f, top-bottom %.2f (inside %.3f and %.3f a px)"
                      % (name, lr, tb, lr_in, tb_in))
    final = numbers["in the file"]
    rgba = np.dstack([np.clip(done, 0, 255), np.full(done.shape[:2], 255.0, np.float32)])
    return {"tile": rgba, "side": side, "report": report, "ok": final["under"] == 0 and final["over"] == 0}


def family_tile(row):
    """The family's square tile for the surface the Design Standard's "Paper behind text" calls `row` (the HUD's
    paper, the Bags' footer): (the file's picture, one copy's side in units, what was measured, that row's limits as
    darkest, nominal, lightest). One painting, one cut and one density for all of them; only the limits it is
    measured against are the surface's own. A painting outside them is not corrected here: the build stops."""
    nominal, dark, light = (tuple(int(t[i:i + 2], 16) for i in (0, 2, 4))
                            for t in design.ruled_row("Paper behind text", row))
    c = square_tile(PAINTING, TILE_PX, (dark, nominal, light))
    if not c["ok"]:
        raise SystemExit("the painting is outside the limits of '%s': it goes back to ChatGPT; %s"
                         % (row, "; ".join(c["report"])))
    return c["tile"], c["side"] * SCALE * P, c["report"], (dark, nominal, light)


def cut(path, text_in=(34, 34)):
    """the painting's pieces in art px: {fill, corners, edge, inset, report}. `text_in`: how far in from the panel's
    box a text may stand at the sides and over / under, art px (the layout's padding): the background there is
    measured as it is composited (ChatGPT, 2026-12-07: "wherever text can appear, including the inner edge
    transition")"""
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    ground = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3)]), 0)
    fbox, obox = pieces_of(a, ground)
    report = ["the painting %d x %d, its ground %s; the fill %d x %d, the outline %d x %d painted px; %.2f art px a px"
              % (a.shape[1], a.shape[0], hexa(ground), fbox[2] - fbox[0], fbox[3] - fbox[1],
                 obox[2] - obox[0], obox[3] - obox[1], SCALE)]
    # ---- the fill: the largest tile of whole units inside the painted rectangle, a margin and the blend's room kept
    # (unit: 25 painted px are 11 art px, every crop a whole number of both; k: the widest blend, painted px)
    fx0, fy0, fw, fh, unit, k = fill_origin(a)
    raw = a[fy0:fy0 + fh, fx0:fx0 + fw]
    tile = seamless_fill(a, fx0, fy0, fw, fh, k)
    before, after = fill_numbers(raw, SCALE), fill_numbers(tile, SCALE)
    padded = np.pad(tile, ((unit, unit), (unit, unit), (0, 0)), mode="wrap")
    W, H = int(round(padded.shape[1] * SCALE)), int(round(padded.shape[0] * SCALE))
    fill = lanczos(padded, W, H)[11:-11, 11:-11]
    final = fill_numbers(fill, 1.0)
    for name, n in (("as painted", before), ("after the wrap's blend", after), ("at art px", final)):
        report.append("fill %s: mean %s (off the nominal %s by %+d %+d %+d), reading tones %s to %s, under the darkest "
                      "limit %.1f %%, over the lightest %.1f %%"
                      % (name, hexa(n["mean"]), hexa(LIMITS[1]), *[int(round(v)) for v in n["off"]], hexa(n["dark"]),
                         hexa(n["light"]), n["under"] * 100, n["over"] * 100))
    for name, pic, px in (("as painted", raw, SCALE), ("the tile", fill, 1.0)):
        (lr, lr_in), (tb, tb_in) = wrap_step(pic, px)
        report.append("fill wrap %s: tone step left-right %.2f, top-bottom %.2f (inside %.3f and %.3f a px)"
                      % (name, lr, tb, lr_in, tb_in))
    report.append("fill tile %d x %d art px (%d x %d painted), blended over %d painted px = %.1f art px a boundary"
                  % (fill.shape[1], fill.shape[0], fw, fh, k, k * SCALE))

    # ---- the outline over the painting's paper
    pad = int(np.ceil(PAD / SCALE)) + 2   # the ground kept round it (Sheet's own margin)
    ow = -(-(obox[2] - obox[0] + 2 * pad) // unit) * unit
    oh = -(-(obox[3] - obox[1] + 2 * pad) // unit) * unit
    ox0 = min(obox[0] - pad, a.shape[1] - ow)
    oy0 = min(obox[1] - pad, a.shape[0] - oh)
    if ox0 < 0 or oy0 < 0 or ox0 + ow < obox[2] + pad or oy0 + oh < obox[3] + pad:
        raise SystemExit("the outline stands too near the picture's side to keep %d px of ground round it" % pad)
    o = a[oy0:oy0 + oh, ox0:ox0 + ow]
    d = np.abs(o - ground).max(2)
    sil = ndimage.binary_fill_holes(ndimage.binary_opening(d > 12, iterations=2))
    lab, n = ndimage.label(sil)
    sil = lab == (int(np.argmax(ndimage.sum(sil, lab, range(1, n + 1)))) + 1)
    dist = ndimage.distance_transform_edt(sil)
    # the strength against the ground by the depth in from the outline: its ridge, and where it is gone
    depths = np.arange(1, int(D / SCALE) + 20)
    prof = np.array([np.median(d[(dist > r - 0.5) & (dist <= r + 0.5)]) for r in depths])
    ridge = int(depths[np.argmax(prof)])
    ref = float(prof.max())
    gone = int(depths[np.argmax((prof < 0.03 * ref) & (depths > ridge))])
    half = int(depths[np.argmax((prof < 0.5 * ref) & (depths > ridge))])
    whole = np.clip((ridge + 4 - dist) / 4.0, 0, 1)             # 1 from the outline to its ridge, 0 four px past it
    alpha = np.where(sil, np.maximum(np.clip(d / ref, 0, 1), whole), 1.0)
    paper = np.tile(tile, (oh // fh + 1, ow // fw + 1, 1))[:oh, :ow]
    sheet = o + (1 - alpha[..., None]) * (paper - ground)
    art = lanczos(sheet, int(round(ow * SCALE)), int(round(oh * SCALE)))
    sh = Sheet(art, ground)
    report.append("outline: its ridge %d painted px in (%.1f art px: the worn edge), half gone by %d, gone by %d (%.1f "
                  "art px; the ageing zone %.1f art px); the ridge's colour %s"
                  % (ridge, ridge * SCALE, half, gone, gone * SCALE, (gone - ridge) * SCALE,
                     hexa(np.median(o[(dist > ridge - 1) & (dist <= ridge + 1)], 0))))
    bx0, by0, bx1, by1 = sh.box
    report.append("sheet %d x %d art px, the outline's box %d x %d" % (art.shape[1], art.shape[0], bx1 - bx0, by1 - by0))
    # the composited background where a text can stand: the sheet inside the text's margins, and the ring of it a
    # text's first and last 12 art px lie on (the nearest the ageing zone comes to a letter)
    tx, ty = int(text_in[0]), int(text_in[1])
    room = sh.rgb[by0 + ty:by1 - ty, bx0 + tx:bx1 - tx]
    n = fill_numbers(room, 1.0, "nearest")
    ring = np.ones(room.shape[:2], bool)
    ring[12:-12, 12:-12] = False
    low = n["low"][ring]
    lo, _, hi = (np.array(v, np.float32) for v in LIMITS)
    report.append("where a text can stand (from %d art px in at the sides, %d over and under): reading tones %s to %s, "
                  "under the darkest limit %.1f %%, over the lightest %.1f %%; on its outermost 12 art px: %s to %s, "
                  "out of range %.1f %%"
                  % (tx, ty, hexa(n["dark"]), hexa(n["light"]), n["under"] * 100, n["over"] * 100,
                     hexa(low[np.argmin(low @ WEIGHTS)]), hexa(low[np.argmax(low @ WEIGHTS)]),
                     float(((low < lo - 0.5) | (low > hi + 0.5)).any(1).mean()) * 100))
    # ... and how far in the ageing zone still shows: the first depth at which the sheet is the paper's own tone
    depth_tone = []
    for r in range(0, 34):
        band = sh.rgb[(sh.dist > r) & (sh.dist <= r + 1)]
        depth_tone.append(band.mean(0))
    clear = next((r for r, c in enumerate(depth_tone) if np.all(c >= lo - 0.5)), None)
    report.append("the edge's tone by depth: %s; inside the limits from %s art px in from the outline"
                  % (" ".join("%d:%s" % (r, hexa(depth_tone[r])) for r in (0, 2, 4, 6, 8, 10, 12, 14, 16, 20)), clear))

    # ---- the edges (one repeat each) and the corners
    tiles, edges = {}, {}
    for side in ("top", "bottom", "left", "right"):
        s = sh.strip(side)
        t, (cost, st, T) = repeat_of(s, SEAM)
        tiles[side] = t
        edges[side] = back(t, side)
        deep = outline_depth(t)
        report.append("edge %s: one repeat %d of %d art px (from %d), its join's cost %.2f; the outline %d to %d px deep; "
                      "alpha on its inner row %.1f %%"
                      % (side, T, s.shape[1], st, cost, deep.min(), deep.max(), t[-1, :, 3].mean() / 2.55))
    corners = {n: sh.corner(n, tiles, SEAM) for n in ("tl", "tr", "bl", "br")}
    deepest = 0
    for t in tiles.values():
        deepest = max(deepest, int(outline_depth(t).max()))
    for n, c in corners.items():
        cc = c[:, ::-1] if n[1] == "r" else c
        cc = cc[::-1] if n[0] == "b" else cc
        on = cc[..., 3] > 127
        for i in range(CS // 2, CS):
            deepest = max(deepest, int(np.argmax(on[:, i])), int(np.argmax(on[i])))
    inset = deepest + 2
    report.append("the fill starts %d art px in (the outline reaches %d px in at its deepest)" % (inset, deepest))
    whole_until = FEATHER[0]
    report.append("each edge piece is the painting over its own paper, whole for %d art px and faded out by %d (paper "
                  "into the tiled paper)" % (whole_until, FEATHER[1]))
    fill4 = np.dstack([np.clip(fill, 0, 255), np.full(fill.shape[:2], 255.0, np.float32)])
    ok = final["under"] == 0 and final["over"] == 0
    return {"fill": fill4, "corners": corners, "edge": edges, "inset": inset, "report": report, "ok": ok,
            "sheet": np.dstack([sh.rgb, sh.alpha * 255])}
