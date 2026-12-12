"""
The trade inset's outline from ChatGPT's painting (2.1.117, the Design Standard's ART REQUEST 3): the pieces
Tools/make_book_hud.py writes for a trade side's panel -- four corners, and an edge's one repeat for each side -- cut
from ONE picture ChatGPT painted: on a flat ground, one complete rectangular outline with clipped corners (a moulded
outer line, an aged band inside it fading to the ground).

Who does what (docs/DESIGN-STANDARD.md 4.8; ChatGPT's rulings, BuildData/output/design_standard/gpt/
answer_art_request3_question.md and answer_art_request3_take1.md): ChatGPT paints, this tool only integrates.
  - "Scale: cut it at 18 painted px = 1 unit" (PAINTED): the outer line 1 unit, the aged zone gone by about 4;
  - "One resize only" (Lanczos, to PX px a unit), each piece from a picture whose own outer side stands on a whole
    px, so no side's line is softer than another's;
  - "Lift/composite exactly as approved: outline over the tiled v2 fill": the pieces keep their OWN transparency and
    are drawn over the panel's live paper (Media/Hud/paper.tga, the tooltip's parchment). A px is `alpha` the
    outline's: 1 from the outside to the band's ridge and, past it, the px's strength against the ground over the
    ridge's; its colour is the painted px less (1 - alpha) of the ground, so over the paper the result is the painted
    px plus (1 - alpha) x (paper - ground), no tone of the painting changed;
  - an edge's repeat is closed, and a corner joins the repeat beside it, with a blend SEAM px wide (2 units; the
    ruling's widest is 8 art px of the tooltip, 2.8 units);
  - "No colour correction by script."
What it measures is returned as `report`.
"""
import numpy as np
from PIL import Image
from scipy import ndimage

from book_tooltip_paper import back, hexa, lanczos, lerp, oriented, premul, unpremul

PAINTED = 18        # painted px a unit (the ruling)
PX = 3              # px of the pieces a unit: ONE resize, PAINTED / PX painted px a px
DEPTH = 14          # px: an edge's depth (the aged zone is gone inside it)
CORNER = 24         # px: a corner's square (its clipped point and the band's turn)
TILE = {"top": 64, "bottom": 64, "left": 128, "right": 128}   # px: an edge's one repeat (whole parts of 512)
SEAM = 6            # px: the widest blend
LINE = (10, 22)     # painted px in from the outside: where the outer line's groove is looked for


def lift(a):
    """the painting as (premultiplied RGBA float, the outline's box, the depth profile's numbers)"""
    ground = np.median(np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3)]), 0)
    d = np.abs(a - ground).max(2)
    hard = ndimage.binary_fill_holes(ndimage.binary_opening(d > 30, iterations=1))
    lab, n = ndimage.label(hard)
    if n < 1:
        raise SystemExit("the painting holds no outline")
    hard = lab == (int(np.argmax(ndimage.sum(hard, lab, range(1, n + 1)))) + 1)
    ys, xs = np.nonzero(hard)
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    if (hard[box[1]:box[3], box[0]:box[2]]).mean() < 0.97:
        raise SystemExit("the painting's outline is not one closed rectangle")
    dist = ndimage.distance_transform_edt(hard)
    # the profile across the straight sides: the strength by depth (the corners left out)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    far = 8 * PAINTED
    straight = hard & ((np.minimum(xx - box[0], box[2] - 1 - xx) > far) | (np.minimum(yy - box[1], box[3] - 1 - yy) > far))
    deep = 8 * PAINTED
    idx = np.clip(dist.astype(int), 0, deep)
    prof = np.array([np.median(d[straight & (idx == i)]) for i in range(1, deep)])
    groove = LINE[0] + int(np.argmin(prof[LINE[0]:LINE[1]]))
    ref = float(prof[groove:groove + 2 * PAINTED].max())
    ridge = groove + int(np.nonzero(prof[groove:groove + 2 * PAINTED] >= 0.9 * ref)[0].max())
    whole = np.clip((ridge + 1 + 4 - dist) / 4.0, 0, 1)     # (prof[i] is the depth i + 1)
    alpha = np.maximum(np.clip((d - 3) / (ref - 3), 0, 1), whole) * hard
    pm = np.clip(a - (1 - alpha[..., None]) * ground, 0, 255) * (alpha[..., None] > 0)
    half = groove + int(np.argmax(prof[groove:] < 0.5 * ref))
    tenth = groove + int(np.argmax(prof[groove:] < 0.1 * ref))
    gone = groove + int(np.argmax(prof[groove:] < 0.02 * ref))
    # the corners' clip: how far along a side the outline starts, the longest of the eight
    clip = 0
    for row in (hard[box[1] + 1, box[0]:box[2]], hard[box[3] - 2, box[0]:box[2]],
                hard[box[1]:box[3], box[0] + 1], hard[box[1]:box[3], box[2] - 2]):
        clip = max(clip, int(np.argmax(row)), int(np.argmax(row[::-1])))
    return np.dstack([pm, alpha * 255]).astype(np.float32), box, {
        "ground": ground, "groove": groove + 1, "ridge": ridge + 1, "ref": ref, "half": half + 1, "tenth": tenth + 1,
        "gone": gone + 1, "clip": clip}


def sheet(pm, box, right, bottom):
    """the lifted outline resized ONCE, the box's left or right and top or bottom side on a whole px: (RGBA, not
    premultiplied, the box's side at the picture's own edge)"""
    f = PAINTED // PX
    x0, y0, x1, y1 = box
    w = -(-(x1 - x0) // f) * f
    h = -(-(y1 - y0) // f) * f
    X = x1 - w if right else x0
    Y = y1 - h if bottom else y0
    canvas = np.zeros((h, w, 4), np.float32)
    sx0, sy0 = max(X, 0), max(Y, 0)
    part = pm[sy0:Y + h, sx0:X + w]
    canvas[sy0 - Y:sy0 - Y + part.shape[0], sx0 - X:sx0 - X + part.shape[1]] = part
    small = lanczos(canvas, w // f, h // f)
    small[..., 3] = np.clip(small[..., 3], 0, 255)
    k = np.maximum(small[..., 3:4], 1e-3) / 255
    small[..., :3] = np.where(small[..., 3:4] > 0.5, np.clip(small[..., :3] / k, 0, 255), 0)
    return small


def fixed_repeat(s, T, k):
    """one repeat T px long of a strip (top orientation): its last k px blended into the k px before its first, cut
    where the two match best. (tile, (cost, start))"""
    p = premul(s)
    n = s.shape[1]
    best = None
    for st in range(k, n - T + 1):
        c = float(np.abs(p[:, st + T - k:st + T] - p[:, st - k:st]).mean())
        if best is None or c < best[0]:
            best = (c, st)
    if best is None:
        raise SystemExit("a side of the outline is too short for a repeat of %d px" % T)
    st = best[1]
    tile = s[:, st:st + T].copy()
    w = np.linspace(0, 1, k, dtype=np.float32)[None, :, None]
    tile[:, T - k:] = lerp(tile[:, T - k:], s[:, st - k:st], w)
    return tile, best


def cut(path):
    """the pieces, PX px a unit: {corners: {tl, tr, bl, br}, edges: {top, bottom, left, right} (each its one repeat,
    in the picture's orientation), depth, corner, tile, px, inset (units: how far in the paper may start, hidden under
    the outline everywhere), report}"""
    a = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    pm, box, n = lift(a)
    f = PAINTED // PX
    bw, bh = box[2] - box[0], box[3] - box[1]
    report = ["the painting %d x %d, its ground %s; the outline %d x %d painted px = %.1f x %.1f units at %d painted "
              "px a unit; one resize to %d px a unit (%d painted px a px)"
              % (a.shape[1], a.shape[0], hexa(n["ground"]), bw, bh, bw / PAINTED, bh / PAINTED, PAINTED, PX, f),
              "across a straight side, from the outside: the line's groove at %d painted px (%.2f units), the band "
              "whole to %d (%.2f), half at %d (%.2f), a tenth at %d (%.2f), gone by %d (%.2f units)"
              % (n["groove"], n["groove"] / PAINTED, n["ridge"], n["ridge"] / PAINTED, n["half"], n["half"] / PAINTED,
                 n["tenth"], n["tenth"] / PAINTED, n["gone"], n["gone"] / PAINTED)]
    if n["gone"] / f > DEPTH:
        raise SystemExit("the aged zone (%d painted px) is deeper than an edge piece (%d px)" % (n["gone"], DEPTH))
    S = {(r, b): sheet(pm, box, r, b) for r in (False, True) for b in (False, True)}
    W, H = S[(False, False)].shape[1], S[(False, False)].shape[0]
    edges, costs = {}, {}
    for side in ("top", "bottom", "left", "right"):
        s = S[(side == "right", side == "bottom")]
        if side == "top":
            strip = s[:DEPTH, CORNER:W - CORNER]
        elif side == "bottom":
            strip = s[H - DEPTH:, CORNER:W - CORNER]
        elif side == "left":
            strip = s[CORNER:H - CORNER, :DEPTH]
        else:
            strip = s[CORNER:H - CORNER, W - DEPTH:]
        tile, best = fixed_repeat(oriented(strip, side), TILE[side], SEAM)
        edges[side], costs[side] = tile, best
        report.append("%s: one repeat %d px (%.2f units) from %d px along it, the seam's step %.2f of 255 before its "
                      "blend over %d px" % (side, TILE[side], TILE[side] / PX, best[1], best[0], SEAM))
    corners = {}
    w = np.linspace(0, 1, SEAM, dtype=np.float32)
    for name in ("tl", "tr", "bl", "br"):
        s = S[(name[1] == "r", name[0] == "b")]
        X = 0 if name[1] == "l" else W - CORNER
        Y = 0 if name[0] == "t" else H - CORNER
        piece = s[Y:Y + CORNER, X:X + CORNER].copy()
        hz, vt = ("top" if name[0] == "t" else "bottom"), ("left" if name[1] == "l" else "right")
        Hh = np.zeros((CORNER, TILE[hz], 4), np.float32)
        hrows = slice(0, DEPTH) if name[0] == "t" else slice(CORNER - DEPTH, CORNER)
        Hh[hrows] = back(edges[hz], hz)
        Vv = np.zeros((TILE[vt], CORNER, 4), np.float32)
        vcols = slice(0, DEPTH) if name[1] == "l" else slice(CORNER - DEPTH, CORNER)
        Vv[:, vcols] = back(edges[vt], vt)
        # (the edge beside it is laid in whole repeats: after a left / top corner comes a repeat's head, so the corner
        #  runs into the repeat's tail; before a right / bottom corner stands a repeat's tail, so it starts as a head)
        if name[1] == "l":
            piece[hrows, CORNER - SEAM:] = lerp(piece[hrows, CORNER - SEAM:], Hh[hrows, TILE[hz] - SEAM:], w[None, :, None])
        else:
            piece[hrows, :SEAM] = lerp(piece[hrows, :SEAM], Hh[hrows, :SEAM], (1 - w)[None, :, None])
        if name[0] == "t":
            piece[CORNER - SEAM:, vcols] = lerp(piece[CORNER - SEAM:, vcols], Vv[TILE[vt] - SEAM:, vcols], w[:, None, None])
        else:
            piece[:SEAM, vcols] = lerp(piece[:SEAM, vcols], Vv[:SEAM, vcols], (1 - w)[:, None, None])
        corners[name] = piece
    # where the paper may start (painted px in from the outside): past the clipped corners' diagonal (the paper's own
    # corner 3 px inside it) and no deeper than the band is whole (2 px short of its ridge), halfway between the two
    lo, hi = n["clip"] / 2.0 + 3 / np.sqrt(2), n["ridge"] - 2.0
    if hi - lo < 4:
        raise SystemExit("no depth at which the paper is hidden on every side and round every corner (%.1f to %.1f "
                         "painted px)" % (lo, hi))
    inset = (lo + hi) / 2 / PAINTED
    # (proved on the pieces: the outline's alpha along the paper's boundary, each edge's repeat and each corner)
    ip = inset * PX
    i0, t = int(ip), ip - int(ip)
    least = 255.0
    for side, tile in edges.items():
        least = min(least, float((tile[i0, :, 3] * (1 - t) + tile[i0 + 1, :, 3] * t).min()))
    for name, c in corners.items():
        cc = c[:, ::-1] if name[1] == "r" else c
        cc = cc[::-1] if name[0] == "b" else cc
        al = cc[..., 3]
        row = al[i0, i0 + 1:] * (1 - t) + al[i0 + 1, i0 + 1:] * t
        col = al[i0 + 1:, i0] * (1 - t) + al[i0 + 1:, i0 + 1] * t
        least = min(least, float(row.min()), float(col.min()))
    report.append("the corners are clipped %d painted px (%.2f units); the paper starts %.2f units in (between %.2f "
                  "and %.2f), where the outline's least alpha along the paper's boundary is %.0f of 255"
                  % (n["clip"], n["clip"] / PAINTED, inset, lo / PAINTED, hi / PAINTED, least))
    if least < 245:
        raise SystemExit("the outline does not hide the paper's boundary (least alpha %.0f of 255)" % least)
    edges = {side: back(t, side) for side, t in edges.items()}
    full = unpremul(premul(S[(False, False)]))
    return {"corners": corners, "edges": edges, "depth": DEPTH, "corner": CORNER, "tile": dict(TILE), "px": PX,
            "inset": inset, "report": report, "sheet": full, "numbers": n}
