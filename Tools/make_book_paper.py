"""The Character Book's painted pages with their reading areas inside the Design Standard's paper (docs/DESIGN-STANDARD.md
4.8, "Paper behind text": the Character Book page).

A painted page's paper is darker and more orange than a text may stand on. Only where a text can stand is it brought to
the standard's tone: the paper inside each page's own aged edge, without its painted lines (a rule, the list's groove,
the stitched border) -- those are drawn again on the new paper as dark as they were, and the edge and everything round
the paper stay the painter's. The page's broad shade, its mottling and its grain are each pressed into a share of the
room the standard leaves round the base tone; the corrected area fades into the painting over FADE px.

It writes COPIES, never the shipped file: the user sees the original beside the corrected page and says yes first.

  python Tools/make_book_paper.py questlog            -> <output>/design_standard/bookpaper/questlog.tga,
                                                          questlog_compare.png, questlog_mask.png
  python Tools/make_book_paper.py questlog --to DIR    the corrected copy into DIR as well (a test client's folder)

(2026-12-07, the user: "i dont want you to manually create this artwork yourself, chatgpt is the one making changes to
it") The correction above is a stand-in for measuring only and never ships. The page that may ship is CUT from
ChatGPT's own picture of it (TAKEN below; docs/DESIGN-STANDARD.md 4.8, "Art: three hands"): each page's paper inside
the picture's stitched border is fitted onto the painting's in one resampling and laid into the shipped painting's
reading area over the same fade; a rule the picture was painted without is the shipped one, laid over its paper. Its
tone, grain and colours are never touched here; a join that shows is reported, not repaired.

  python Tools/make_book_paper.py questlog --take [--to DIR]   -> .../bookpaper/questlog_gpt.tga, questlog_gpt_compare.png
"""
import argparse
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from paths import ADDON, OUTPUT  # noqa: E402
import make_design_standard as design  # noqa: E402
from make_book_backpack import tga  # noqa: E402

ART = os.path.join(ADDON, "MelloUI_Book", "Media", "Oldschool")
OUT = os.path.join(OUTPUT, "design_standard", "bookpaper")
PIC = (1469, 1002)   # the painting inside its canvas (Book.lua's PIC_W, PIC_H)
K = 800 / 1364       # units a painting px (Book.lua's K)
FADE = 8 / K         # the corrected area's fade into the painting: 8 units on the screen
PAGE = 50000         # px a patch of paper holds before it is a page (a small one is a part of the binding)
NARROW = 20          # px: a part of a page less deep than this holds no text
GRAIN = 9            # how much darker than the paper round it a painted line is at the least (the grain stays under it)
DRAWN = 13           # a line drawn again on the new paper is at least this much darker
LINE = 15            # the same for a line that shuts a part of the page off (the list's groove)
FINE, BROAD = 6, 40  # px: the grain's scale, the page's broad shade
ROOM = 3             # levels kept clear of each limit (the game's own drawing shifts a pixel by up to 2)
SPARE = 0.02         # the share of pixels at each end the fit leaves to the limits
LUMA = np.array([0.2126, 0.7152, 0.0722])

# ChatGPT's own pictures of a page: the file (under <output>/ai_art) and, a page, the box of its paper inside its own
# stitched border (in the picture's px, a few px in so that none of its stitching comes along) and the box of the
# painting that paper is fitted onto (in the painting's px; the left page's right side is the groove's left edge in
# both). Measured on the two pictures along lines through each page; `--take` checks the outcome. `rule`: the picture
# was painted without the page's rule, so the shipped one is laid over its paper.
TAKEN = {
    # (v3, ChatGPT's third: painted lighter than the standard's tone on purpose, as its cut comes out darker; v2's
    #  boxes were (118, 261, 662, 929) and (776, 234, 1335, 931))
    "questlog": {"file": os.path.join("design_standard_book_questlog", "book_questlog_gpt_v3.png"), "rule": True,
                 "left": ((131, 262, 661, 926), (125, 249, 633, 888)),   # (10 px further in on the left: its rim's
                 #                                                         stain reached 18 px into its paper there)
                 "right": ((776, 235, 1333, 930), (747, 222, 1276, 893))},
}
EDGE = 24            # px: the report tells the pixels out of range this near a reading area's edge from the others
RULE = 200           # px: a painted line this long and as dark as a rule is one (a scratch is not)


def paper(rgb, alpha):
    """where the painting is a page's paper"""
    lum = rgb @ LUMA
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    m = (lum > 150) & (r > g) & (g > b) & (r - b > 35) & (r - b < 130) & (alpha > 250)
    m = ndimage.binary_opening(m, iterations=2)
    lab, n = ndimage.label(m)
    if not n:
        return m
    sizes = ndimage.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [i + 1 for i in range(n) if sizes[i] >= PAGE])


def soft(x, mask, sigma):
    """x blurred over the masked pixels alone (what lies outside lends it nothing)"""
    w = np.maximum(ndimage.gaussian_filter(mask.astype(np.float64), sigma), 1e-6)
    if x.ndim == 2:
        return ndimage.gaussian_filter(x * mask, sigma) / w
    return np.stack([ndimage.gaussian_filter(x[..., c] * mask, sigma) for c in range(x.shape[-1])], axis=-1) / w[..., None]


def long_parts(mask, least):
    lab, n = ndimage.label(mask, structure=np.ones((3, 3)))
    if not n:
        return mask
    keep = [i + 1 for i, s in enumerate(ndimage.find_objects(lab))
            if max(s[0].stop - s[0].start, s[1].stop - s[1].start) >= least]
    return np.isin(lab, keep)


def correct(art, more=False):
    a = np.asarray(Image.open(os.path.join(ART, art + ".tga")).convert("RGBA")).astype(np.float64)
    px = a[..., :3]
    lum = px @ LUMA
    pages = paper(px, a[..., 3])
    # a page's own outline, smooth (its stains and lines are holes in the colour test, not its edge)
    whole = ndimage.gaussian_filter(ndimage.binary_fill_holes(
        ndimage.binary_closing(pages, iterations=30)).astype(np.float64), 8) > 0.5
    inner = ndimage.distance_transform_edt(whole)
    # the painter's lines: darker than the paper round them and long (a speck of grain is not a line)
    near = soft(lum, whole, 6)
    rough = whole & (lum < near - GRAIN)
    plain = whole & ~ndimage.binary_dilation(rough, iterations=1)
    low = soft(px, plain, FINE)          # the paper's tone without its lines
    fine = px - low
    drawn = long_parts(whole & (fine @ LUMA < -DRAWN), 60)
    # a narrow part of a page shut off by lines (the list's groove) is not where a text stands
    parts = whole & ~ndimage.binary_dilation(long_parts(whole & (fine @ LUMA < -LINE), 60), iterations=3)
    lab, n = ndimage.label(parts)
    idx = range(1, n + 1)
    depth = ndimage.maximum(ndimage.distance_transform_edt(parts), lab, idx)
    sizes = ndimage.sum(parts, lab, idx)
    shut = np.isin(lab, [i for i in idx if depth[i - 1] < NARROW and sizes[i - 1] >= 2000])
    body = whole & ~ndimage.binary_dilation(shut, iterations=6)
    where = np.clip(ndimage.distance_transform_edt(body) / FADE, 0, 1)
    text = (where >= 0.999) & ~ndimage.binary_dilation(drawn, iterations=int(round(4 / K)))   # (4 units off a line)

    base, dark, light = (np.array([int(t[i:i + 2], 16) for i in (0, 2, 4)], np.float64)
                         for t in design.ruled_row("Paper behind text", "Character Book page"))
    down, up = base - dark - ROOM, light - base - ROOM
    shade = soft(px, plain, BROAD)       # the page's broad shade (its darker edges)
    bands = ((shade - px[text].mean(0), 0.10), (low - shade, 0.35), (fine, 0.55))
    out = np.zeros_like(px) + base
    kept = []
    for band, share in bands:
        area = band[text]
        lo, hi = np.percentile(area, 100 * SPARE, axis=0), np.percentile(area, 100 * (1 - SPARE), axis=0)
        k = min(1.0, float(np.min(share * down / np.maximum(-lo, 1e-6))), float(np.min(share * up / np.maximum(hi, 1e-6))))
        out += k * band
        kept.append(k)
    out = np.clip(out, dark + ROOM, light - ROOM)
    # (a faint scratch is pressed like the grain; a line as dark as the rule stays whole)
    strong = np.clip((-(fine @ LUMA) - DRAWN) / 15, 0, 1) * drawn
    ink = np.clip(ndimage.gaussian_filter(strong, 1.0) * 1.8, 0, 1)[..., None]
    out += np.minimum(fine, 0) * ink     # the lines drawn again on the new paper, as dark as they were
    res = a.copy()
    res[..., :3] = px + (out - px) * where[..., None]
    if more:
        return a, res, where, text, kept, fine, drawn
    return a, res, where, text, kept


def take(art):
    """the shipped painting with each page's reading area from ChatGPT's own picture -> painting, result, where, text,
    the lines of the picture that stand where the painting has none (a join that would show)"""
    spec = TAKEN[art]
    a, _, where, text, _, fine, drawn = correct(art, True)   # (its masks alone: the scripted correction is not used)
    lab, n = ndimage.label(where > 0)
    res = a.copy()
    stray = np.zeros(where.shape, bool)
    ship = a[..., :3] @ LUMA
    theirs = ndimage.binary_dilation(ship < ndimage.gaussian_filter(ship, 6) - GRAIN, iterations=4)
    with Image.open(os.path.join(OUTPUT, "ai_art", spec["file"])) as im:
        pic = im.convert("RGB")
        for i, s in enumerate(ndimage.find_objects(lab)):
            side = "left" if (s[1].start + s[1].stop) / 2 < PIC[0] / 2 else "right"
            (sx0, sy0, sx1, sy1), (dx0, dy0, dx1, dy1) = spec[side]
            kx, ky = (sx1 - sx0) / (dx1 - dx0), (sy1 - sy0) / (dy1 - dy0)
            # the reading area's own box, and where that lies in the picture: one resampling brings it over
            y0, y1, x0, x1 = s[0].start, s[0].stop, s[1].start, s[1].stop
            box = (sx0 + (x0 - dx0) * kx, sy0 + (y0 - dy0) * ky, sx0 + (x1 - dx0) * kx, sy0 + (y1 - dy0) * ky)
            assert box[0] >= 0 and box[1] >= 0 and box[2] <= pic.width and box[3] <= pic.height, \
                "the picture does not cover the %s page's reading area" % side
            laid = np.asarray(pic.resize((x1 - x0, y1 - y0), Image.LANCZOS, box=box)).astype(np.float64)
            m = (lab[s] == i + 1)
            w = (where[s] * m)[..., None]
            res[s][..., :3] = res[s][..., :3] + (laid - res[s][..., :3]) * w
            # the picture's own long lines inside the reading area where the painting has no line near: a second
            # groove, a piece of its stitching
            lum = laid @ LUMA
            mine = long_parts(m & (where[s] > 0.5) & (lum < ndimage.gaussian_filter(lum, 6) - DRAWN), 60)
            stray[s] |= mine & ~theirs[s]
    if spec.get("rule"):
        # the shipped rule on the new paper: what the painter's line adds to and takes from its own paper (the
        # carved line and the light under it), within a few px of the line and nowhere else
        strong = np.clip((-(fine @ LUMA) - DRAWN) / 15, 0, 1) * drawn
        rule = long_parts(strong > 0.5, RULE) & (where >= 0.999)
        zone = np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(rule, iterations=4).astype(np.float64), 1.2)
                       * 1.6, 0, 1)
        res[..., :3] = np.clip(res[..., :3] + fine * zone[..., None], 0, 255)
    return a, res, where, text, stray


def light(px):
    """the relative luminance of sRGB pixels (the measure the standard's contrast numbers use)"""
    c = px / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4) @ LUMA


def report(art, out, text):
    """each reading area against the standard's limits: its mean, its darkest and lightest, the share out of range"""
    base, dark, light_ = (np.array([int(t[i:i + 2], 16) for i in (0, 2, 4)], np.float64)
                          for t in design.ruled_row("Paper behind text", "Character Book page"))
    ld, ll = light(dark), light(light_)

    def hx(v):
        return "#%02X%02X%02X" % tuple(int(round(c)) for c in v)
    lines = ["limits: darkest %s (L %.4f), base %s (L %.4f), lightest %s (L %.4f)"
             % (hx(dark), ld, hx(base), light(base), hx(light_), ll)]
    lab, n = ndimage.label(text)
    fine_ = True
    for i, s in enumerate(ndimage.find_objects(lab)):
        m = lab == i + 1
        if m.sum() < 5000:
            continue
        side = "left page" if (s[1].start + s[1].stop) / 2 < PIC[0] / 2 else "right page"
        px = out[..., :3][m]
        lum = light(px)
        under, over = (lum < ld).mean() * 100, (lum > ll).mean() * 100
        fine_ = fine_ and under == 0 and over == 0
        # where the ones out of range lie: near the area's edge (the picture's own stained rim) or out on the page
        deep = ndimage.distance_transform_edt(m)[m]
        bad = (lum < ld) | (lum > ll)
        place = ""
        if bad.any():
            ys, xs = np.nonzero(m)
            place = ("; out of range %d px, %.0f %% of them within %d px of the area's edge, in rows %d to %d, columns "
                     "%d to %d; away from the edge %.2f %% of the area is out of range"
                     % (bad.sum(), (deep[bad] <= EDGE).mean() * 100, EDGE, ys[bad].min(), ys[bad].max(),
                        xs[bad].min(), xs[bad].max(), (bad & (deep > EDGE)).sum() * 100.0 / max((deep > EDGE).sum(), 1)))
        lines.append("%-10s from row %4d: mean %s, L min %.3f max %.3f, p1 %.3f p99 %.3f, darkest %s lightest %s, "
                     "under the dark limit %.1f %%, over the light limit %.1f %%, %d px%s"
                     % (side, s[0].start, hx(px.mean(0)), lum.min(), lum.max(), np.percentile(lum, 1),
                        np.percentile(lum, 99), hx(px[lum.argmin()]), hx(px[lum.argmax()]), under, over, m.sum(),
                        place))
    lines.append("%s: %s" % (art, "every reading pixel inside the limits" if fine_ else "OUTSIDE the limits: back to ChatGPT"))
    return "\n".join(lines)


def tones(px, text):
    area = px[text][:, :3]
    lum = area @ LUMA
    def hx(v):
        return "#%02X%02X%02X" % tuple(int(round(c)) for c in v)
    return hx(area[lum.argmin()]), hx(area.mean(0)), hx(area[lum.argmax()])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("art")
    ap.add_argument("--to")
    ap.add_argument("--take", action="store_true", help="the reading areas from ChatGPT's own picture (TAKEN)")
    args = ap.parse_args()
    if args.take:
        a, out, where, text, stray = take(args.art)
        os.makedirs(OUT, exist_ok=True)
        data = tga(out)
        for folder in filter(None, (OUT, args.to)):
            with open(os.path.join(folder, args.art + "_gpt.tga"), "wb") as f:
                f.write(data)
        w, h = PIC
        pair = np.concatenate([a[:h, :w, :3], out[:h, :w, :3]], axis=1)
        Image.fromarray(np.clip(pair + 0.5, 0, 255).astype(np.uint8), "RGB").save(
            os.path.join(OUT, args.art + "_gpt_compare.png"))
        Image.fromarray(np.clip(out[:h, :w] + 0.5, 0, 255).astype(np.uint8), "RGBA").save(
            os.path.join(OUT, args.art + "_gpt.png"))
        print("%s taken from %s; lines of its own where the painting has none: %d px%s"
              % (args.art, TAKEN[args.art]["file"], stray.sum(), " (A JOIN SHOWS: report it)" if stray.sum() else ""))
        print(report(args.art, out, text))
        return
    a, out, where, text, kept = correct(args.art)
    os.makedirs(OUT, exist_ok=True)
    data = tga(out)
    with open(os.path.join(OUT, args.art + ".tga"), "wb") as f:
        f.write(data)
    if args.to:
        with open(os.path.join(args.to, args.art + "_v03.tga"), "wb") as f:
            f.write(data)
    w, h = PIC
    pair = np.concatenate([a[:h, :w, :3], out[:h, :w, :3]], axis=1)
    Image.fromarray(np.clip(pair + 0.5, 0, 255).astype(np.uint8), "RGB").save(
        os.path.join(OUT, args.art + "_compare.png"))
    Image.fromarray((where[:h, :w] * 255).astype(np.uint8), "L").save(os.path.join(OUT, args.art + "_mask.png"))
    Image.fromarray((text[:h, :w] * 255).astype(np.uint8), "L").save(os.path.join(OUT, args.art + "_text.png"))
    print("%s: kept of the broad shade %.2f, the mottling %.2f, the grain %.2f; darkest / mean / lightest behind text  "
          "before %s  after %s" % ((args.art,) + tuple(kept) + (" ".join(tones(a, text)), " ".join(tones(out, text)))))


if __name__ == "__main__":
    main()
