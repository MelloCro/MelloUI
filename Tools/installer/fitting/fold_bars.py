"""Write MelloUI's own bars' places and sizes into the shipped Edit Mode layout's bar records (2.1.107, the user's
layout of 2026-12-01).

MelloUI's own bars (Modules/OwnBars.lua, OwnActionBars.lua, OwnMicroMenu.lua) stand in for the game's. Arranged in
Edit Layout they get places of their own in MelloUI's store, and sizes of their own in Own Bars' settings: the game's
bar records in the Edit Mode layout stay wherever they last were. A layout exported so is right only together with the
profile that holds those places. Alone -- a player who refits Mello's layout over their own settings, one with Own
Bars off -- it shows the game's bars at their stale places (in the export of 2026-12-01: Action Bar 3 across Action
Bar 2). This tool writes each bar's place and size from the profile into the record the bar stands in for, so the
layout by itself shows the arrangement; with the profile, MelloUI's places still win, at the same spots.

    python fold_bars.py PROFILE_TEXT            what it would change in Media/EditModeLayout.lua's `layout`
    python fold_bars.py PROFILE_TEXT --write    writes it there (then anchor_layout.py --check, golden.py, the bake)

PROFILE_TEXT: a profile's settings text -- the bake keeps the string's beside its snapshot
(BuildData/installer/full_string_<date>/profile_text.txt).

What goes over, bar by bar (a bar with no place of its own in the profile keeps its record):
  the place     the record held to the screen by the place's own points, its offsets the place's times the frame's
                scale (a place is kept in the frame's own units: the place's scale, else the game's -- the bag bar's
                Size); Action Bar 2 flush on Action Bar 1 stays hung on it (the painted panel's bars are chained)
  the sizes     Own Bars' # of Rows, # of Icons, Icon Padding, Bar Visible, and Icon Size times the place's scale, to
                the game's step of 10 % (a mover's 104 % of an 80 % bar is 80 % in the game's own terms)
The experience bar's own width has no setting in the game's layout (its Size starts at 50 %): the record gets the
place alone.
  on the screen a record the game's own sizes then put past the design screen's edge (a bar a step larger than the
                mover had it, held by its middle; the micro menu's plate, 14 round the row in the fitter's model) is
                moved in by what is over, as Core's put-back does with MelloUI's own place of it
"""
import argparse
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "lib"))
import layoutcodec as C  # noqa: E402
import hud               # noqa: E402

ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
FILE = os.path.join(ROOT, "Media", "EditModeLayout.lua")
LAYOUT_RX = re.compile(r"(\blayout\s*=\s*\[(=*)\[)(.*?)(\]\2\])", re.S)

# the store's key -> the layout record it stands in for (Core/LayoutFit.lua's OwnBarRec; the stance, pet and possess
# bars of ours: Modules/OwnActionBars.lua)
RECORDS = {"MelloUIActionBar%d" % n: "0:%d" % (n - 1) for n in range(1, 9)}
RECORDS.update({"MelloUIStanceBar": "0:10", "MelloUIPetBar": "0:11", "MelloUIPossessBar": "0:12",
                "MelloUIStatusBar1": "15:0", "MelloUIStatusBar2": "15:1", "MelloUIBagBar": "14:-1",
                "MelloUIMicroMenu": "13:-1"})
# Own Bars' per-bar settings -> the record's (Modules/OwnActionBars.lua: bar<n><suffix>)
SIZES = {"Rows": "NumRows", "Icons": "NumIcons", "Padding": "IconPadding", "Visible": "VisibleSetting"}
# the design screen in UIParent units (Core/LayoutFit.lua DESIGN_W, DESIGN_H: 3440 x 1440 at UI scale 0.64)
DESIGN_H = 768 / 0.64
DESIGN_W = DESIGN_H * 3440 / 1440
# what a record's piece reaches past its frame in the fitter's model (Core/LayoutFit.lua's Elements: the micro menu's
# kit row)
REACH = {"13:-1": 14}


def parse_text(text):
    """The profile text's entries: {"Module.key": value text}."""
    out = {}
    for e in text.split(";"):
        k, sep, v = e.partition("=")
        if sep:
            out[k] = v
    return out


def parse_places(value):
    """UIModifications.positions' value -> {key: {field: str | float | bool}}."""
    out = {}
    for name, body in re.findall(r"([\w.\-]+)\{([^}]*)\}", value):
        p = {}
        for field, kind, v in re.findall(r"(\w+):([snb])([^,]*)", body):
            p[field] = v if kind == "s" else float(v) if kind == "n" else v == "1"
        out[name] = p
    return out


def number(entries, key):
    v = entries.get(key)
    return float(v[1:]) if v and v[0] == "n" else None


def setting(rec, name):
    for s in rec["settings"]:
        if s["name"] == name:
            return s
    return None


def game_scale(rec):
    """The scale the game gives the record's frame (Core/LayoutFit.lua's GameScale: here only the bag bar's Size)."""
    if rec["systemName"] == "Bags":
        s = setting(rec, "Size")
        return (75 + 5 * s["value"]) / 100.0 if s else 1.0
    return 1.0


def folded(layout, entries):
    """The layout with the bars' places and sizes from the profile; the changes as text."""
    places = parse_places(entries.get("UIModifications.positions", ""))
    by_key = {s["key"]: s for s in layout["systems"]}
    changes = []
    for key in sorted(RECORDS):
        p, rec = places.get(key), by_key.get(RECORDS[key])
        if not (p and rec):
            continue
        a = rec["anchor"]
        was = "%s->%s %s (%.1f, %.1f)" % (a["point"], a["relativePoint"], a["relativeTo"], a["offsetX"], a["offsetY"])
        own = p.get("scale")
        fs = own if own and own > 0 else game_scale(rec)
        point, rel = p.get("point", "BOTTOMLEFT"), p.get("relPoint", "CENTER")
        x, y = round(p.get("x", 0) * fs, 1) + 0.0, round(p.get("y", 0) * fs, 1) + 0.0
        notes = []
        n = re.match(r"MelloUIActionBar(\d)$", key)
        if n:
            n = int(n.group(1))
            for suffix, name in SIZES.items():
                v, s = number(entries, "OwnBars.bar%d%s" % (n, suffix)), setting(rec, name)
                if v is not None and s is not None and s["value"] != int(v):
                    notes.append("%s %s -> %d" % (name, s["value"], int(v)))
                    s["value"] = int(v)
            s = setting(rec, "IconSize")
            if s is not None:
                pct = number(entries, "OwnBars.bar%dIconSize" % n)
                pct = (pct if pct is not None else 50 + 10 * s["value"]) * (own if own and own > 0 else 1.0)
                raw = max(0, min(15, int(round((pct - 50) / 10.0))))
                if raw != s["value"]:
                    notes.append("IconSize %d%% -> %d%%" % (50 + 10 * s["value"], 50 + 10 * raw))
                    s["value"] = raw
        if key == "MelloUIActionBar2" and "MelloUIActionBar1" in places and point == "BOTTOM" and rel == "BOTTOM":
            # flush on Action Bar 1 (as high as it stands tall): hung on it, as the painted panel's bars are
            one = places["MelloUIActionBar1"]
            b1 = by_key["0:0"]
            size = setting(b1, "IconSize")
            tall = 45 * (50 + 10 * size["value"]) / 100.0
            gap = round(y - (one.get("y", 0) + tall), 1)
            if one.get("point") == "BOTTOM" and one.get("relPoint") == "BOTTOM" and abs(gap) <= 10:
                a.update(point="BOTTOM", relativePoint="TOP", relativeTo="MainActionBar",
                         offsetX=round(x - one.get("x", 0), 1) + 0.0, offsetY=gap + 0.0)
                point = None
        if point:
            a.update(point=point, relativePoint=rel, relativeTo="UIParent", offsetX=x, offsetY=y)
        rec["isInDefaultPosition"] = False
        now = "%s->%s %s (%.1f, %.1f)" % (a["point"], a["relativePoint"], a["relativeTo"], a["offsetX"], a["offsetY"])
        if now != was or notes:
            changes.append("%-5s %-18s %s -> %s%s" % (rec["key"], key, was, now, "; " + ", ".join(notes) if notes else ""))
    # on the design screen by the game's own sizes (twice: a bar hung on another moves with it)
    for _ in range(2):
        rects, _ = hud.solve(layout, DESIGN_W, DESIGN_H)
        for key in sorted(RECORDS):
            rec = by_key.get(RECORDS[key])
            r = rects.get(RECORDS[key])
            if not (rec and r and key in places) or rec["anchor"]["relativeTo"] != "UIParent":
                continue
            m = REACH.get(rec["key"], 0)
            left, top, right, bottom = r[0] - m, r[1] - m, r[2] + m, r[3] + m
            dx = (0.1 - left if left < 0 else 0) - (right - DESIGN_W + 0.1 if right > DESIGN_W else 0)
            dy = (0.1 - top if top < 0 else 0) - (bottom - DESIGN_H + 0.1 if bottom > DESIGN_H else 0)
            if abs(dx) > 0.05 or abs(dy) > 0.05:
                a = rec["anchor"]
                a["offsetX"] = round(a["offsetX"] + dx, 1) + 0.0
                a["offsetY"] = round(a["offsetY"] - dy, 1) + 0.0   # (the layout's y grows upward)
                changes.append("%-5s %-18s moved %.1f, %.1f onto the design screen (the game's own size)"
                               % (rec["key"], key, dx, -dy))
    # held by the point of the screen it hangs from: a bar in a corner by that corner, one at a side by that side (a
    # scaled layout brings the offsets in, the game's sizes go in steps: held by its middle, a bar at the edge would
    # leave the screen)
    AXX = {"TOPLEFT": 0, "TOP": 0.5, "TOPRIGHT": 1, "LEFT": 0, "CENTER": 0.5, "RIGHT": 1, "BOTTOMLEFT": 0, "BOTTOM": 0.5,
           "BOTTOMRIGHT": 1}
    AXY = {"TOPLEFT": 0, "TOP": 0, "TOPRIGHT": 0, "LEFT": 0.5, "CENTER": 0.5, "RIGHT": 0.5, "BOTTOMLEFT": 1, "BOTTOM": 1,
           "BOTTOMRIGHT": 1}
    rects, _ = hud.solve(layout, DESIGN_W, DESIGN_H)
    for key in sorted(RECORDS):
        rec, r = by_key.get(RECORDS[key]), rects.get(RECORDS[key])
        if not (rec and r and key in places):
            continue
        a = rec["anchor"]
        rel = a["relativePoint"]
        if a["relativeTo"] != "UIParent" or a["point"] == rel or rel not in AXX:
            continue
        left, top, right, bottom = r
        was = "%s->%s (%.1f, %.1f)" % (a["point"], rel, a["offsetX"], a["offsetY"])
        a["point"] = rel
        a["offsetX"] = round(left + AXX[rel] * (right - left) - AXX[rel] * DESIGN_W, 1) + 0.0
        a["offsetY"] = round(AXY[rel] * DESIGN_H - (top + AXY[rel] * (bottom - top)), 1) + 0.0
        changes.append("%-5s %-18s held by its own %s: %s -> %s->%s (%.1f, %.1f)"
                       % (rec["key"], key, rel, was, a["point"], rel, a["offsetX"], a["offsetY"]))
    return layout, changes


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("profile_text")
    ap.add_argument("--write", action="store_true")
    a = ap.parse_args()
    entries = parse_text(open(a.profile_text, encoding="utf-8").read())
    src = open(FILE, encoding="utf-8", newline="").read()
    m = LAYOUT_RX.search(src)
    if not m:
        raise SystemExit("no `layout = [[...]]` in " + FILE)
    layout, changes = folded(C.decode(m.group(3)), entries)
    for c in changes:
        print(c)
    print("%d bar records take their place or size from the profile" % len(changes))
    if a.write and changes:
        new = C.encode(layout)
        C.decode(new)   # (the string reads back)
        with open(FILE, "w", encoding="utf-8", newline="") as fh:
            fh.write(src[:m.start(3)] + new + src[m.end(3):])
        print("wrote " + FILE)


if __name__ == "__main__":
    main()
