"""The Design Standard as game data: docs/DESIGN-STANDARD.md -> MelloUI_Oldschool/Media/DesignStandard.lua.

    python Tools/make_design_standard.py           writes the Lua file
    python Tools/make_design_standard.py --check   fails when the Lua file is not what the document says, or when
                                                   a colour stands under its contrast on its material
    python Tools/make_design_standard.py --contrast [file]   every colour against the worst ground a text may
                                                   stand on in its material (2.9), as a Markdown report

The document is the one source (docs/DESIGN-STANDARD.md: the type roles, the colour roles per material, the shadow
rules, the game's palettes, the control states, the bars). The Lua file is handed to MelloUI.Design
(Core/Design.lua), which every text of the Oldschool look asks by role, material and meaning. Never edit the Lua
file by hand: change the document's table (through the design authority) and run this again.
"""
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
DOC = os.path.join(ROOT, "docs", "DESIGN-STANDARD.md")
OUT = os.path.join(ROOT, "MelloUI_Oldschool", "Media", "DesignStandard.lua")

HEX = re.compile(r"#([0-9A-Fa-f]{6})")
CASES = {"Original": "o", "Title": "t", "Sentence": "s", "Upper": "u"}
# a game palette's column in the document -> the materials it serves (the document's own table, 2.6)
PALETTE_OF = {"LP": "Light", "DP": "Deep", "BP": "Deep", "DS": "Dark", "BI": "Dark", "DI": "Dark", "PC": "Dark",
              "CC": "Bright", "OW": "Bright", "MC": "Bright"}
# the game's tables of 2.6: the heading's first words -> the key in the data
GAME = [("Item quality", "quality"), ("Class", "class"), ("Unit reaction", "reaction"),
        ("Quest difficulty", "difficulty"), ("Chat channel", "channel"), ("Money", "money"),
        ("Item and spell lines", "line"), ("MelloUI's own states", "state")]


def fail(msg):
    sys.stderr.write("make_design_standard: " + msg + "\n")
    sys.exit(1)


def read_doc():
    with open(DOC, encoding="utf-8") as f:
        return f.read().split("\n")


def cells(line):
    return [c.strip() for c in line.strip().strip("|").split("|")]


def is_heading(line):
    return re.match(r"^#{1,6} ", line) is not None


def heading_at(lines, text, start=0):
    for i in range(start, len(lines)):
        if is_heading(lines[i]) and lines[i].lstrip("# ").startswith(text):
            return i
    fail("no heading '%s' in the document" % text)


def tables(lines, a, b):
    """Every table between two lines: (header cells, rows)."""
    out = []
    i = a
    while i < b:
        if lines[i].startswith("|") and i + 1 < b and lines[i + 1].startswith("|---"):
            header = cells(lines[i])
            rows = []
            j = i + 2
            while j < b and lines[j].startswith("|"):
                rows.append(cells(lines[j]))
                j += 1
            out.append((header, rows))
            i = j
        else:
            i += 1
    return out


def section(lines, text, level_stop=None):
    """(first line, last line) of the heading starting with `text`: up to the next heading of its level or higher."""
    a = heading_at(lines, text)
    depth = len(lines[a]) - len(lines[a].lstrip("#"))
    b = len(lines)
    for i in range(a + 1, len(lines)):
        if is_heading(lines[i]) and (len(lines[i]) - len(lines[i].lstrip("#"))) <= depth:
            b = i
            break
    return a, b


def table_in(lines, text, first):
    """The table under the heading starting with `text` whose first header cell is `first`."""
    a, b = section(lines, text)
    for header, rows in tables(lines, a, b):
        if header[0] == first:
            return header, rows
    fail("no table '%s' under '%s'" % (first, text))


def hexof(cell):
    m = HEX.search(cell)
    if not m:
        fail("no colour in '%s'" % cell)
    return m.group(1).upper()


def percent(cell):
    m = re.search(r"(\d+)\s*%", cell)
    if not m:
        fail("no percentage in '%s'" % cell)
    return int(m.group(1))


def offset(cell):
    m = re.match(r"^\s*(-?−?\d+)\s*/\s*(-?−?\d+)\s*$", cell)
    if not m:
        fail("no offset in '%s'" % cell)
    return tuple(int(x.replace("−", "-")) for x in m.groups())


def parse(lines):
    d = {}

    # 1.2 the files
    header, rows = table_in(lines, "1.2 The files", "Id")
    d["faces"] = []
    for r in rows:
        path = r[2].strip("`")
        if not path.startswith("Media/Fonts/"):
            fail("a font outside Media/Fonts: " + path)
        if not os.path.exists(os.path.join(ROOT, path)):
            fail("the font file is not in the addon: " + path)
        d["faces"].append((r[0], path[len("Media/Fonts/"):].replace("/", "\\\\")))
    known = {f[0] for f in d["faces"]}

    # 1.4 the roles
    a, b = section(lines, "1.4 Roles")
    d["roles"] = []
    seen = set()
    for header, rows in tables(lines, a, b):
        if header != ["Role", "Font", "Size", "Case", "Gap", "Align"]:
            fail("a role table with other columns: " + " | ".join(header))
        for r in rows:
            name, face, size, case, gap, align = r
            if not re.match(r"^[A-Za-z][A-Za-z0-9]*$", name):
                fail("a role's name is not a plain word: " + name)
            if name in seen:
                fail("a role twice: " + name)
            seen.add(name)
            if face not in known:
                fail("role %s asks for the unknown font %s" % (name, face))
            if case not in CASES or not re.match(r"^[LCR]/[TMB]$", align):
                fail("role %s: case or alignment unreadable" % name)
            d["roles"].append((name, face, int(size), CASES[case], int(gap), align[0], align[2]))

    # 1.6 the face a face without Cyrillic letters hands such a text to
    header, rows = table_in(lines, "1.6 Other alphabets", "Face")
    d["standin"] = []
    for r in rows:
        if r[0] not in known or r[1] not in known:
            fail("1.6 names an unknown font: %s -> %s" % (r[0], r[1]))
        d["standin"].append((r[0], r[1]))

    # 2.2 the colour roles on each material
    header, rows = table_in(lines, "2.2 Roles on each material", "Role")
    mats = header[1:]
    d["ink"] = {m: [] for m in mats}
    for r in rows:
        for m, cell in zip(mats, r[1:]):
            d["ink"][m].append((r[0], hexof(cell)))
    header, rows = table_in(lines, "Names on the map", "Name")
    d["mapInk"] = [(r[0], hexof(r[1])) for r in rows]

    # 2.3 shadow and outline
    header, rows = table_in(lines, "2.3 Shadow and outline", "Material")
    d["shadow"] = []
    for r in rows:
        flag = "" if r[1] == "None" else r[1]
        x, y = offset(r[4])
        d["shadow"].append((r[0], flag, hexof(r[2]), percent(r[3]), x, y))
    header, rows = table_in(lines, "2.3 Shadow and outline", "Text")
    d["over"] = []
    for r in rows:
        if r[2] == "None":
            continue   # (the parchment cases: the material's own rule already)
        x, y = offset(r[4])
        d["over"].append((r[0], "" if r[1] == "None" else r[1], hexof(r[2]), percent(r[3]), x, y))
    header, rows = table_in(lines, "2.3 Shadow and outline", "On")
    d["engraved"] = []
    for r in rows:
        x, y = offset(r[4])
        d["engraved"].append((r[0], hexof(r[1]), hexof(r[2]), percent(r[3]), x, y))

    # 2.4 control states and list rows
    header, rows = table_in(lines, "2.4 Control states", "State")
    if header[:4] == ["State", "Fill", "Border", "Text role"]:
        d["states"] = [(r[0], hexof(r[1]), hexof(r[2]), r[3]) for r in rows]
    else:
        fail("2.4's first table is not the control states")
    a, b = section(lines, "2.4 Control states")
    d["rows"] = None
    for header, rows in tables(lines, a, b):
        if header[:2] == ["State", "Highlight"]:
            d["rows"] = [(r[0], hexof(r[1]), percent(r[3])) for r in rows]
    if d["rows"] is None:
        fail("2.4 has no table of list rows")

    # 2.6 the game's colours
    d["game"] = []
    for text, key in GAME:
        a, b = section(lines, text)
        found = tables(lines, a, b)
        if not found:
            fail("no table under '%s'" % text)
        header, rows = found[0]
        cols = header[1:]
        for c in cols:
            if c not in ("Original", "Light", "Deep", "Dark", "Bright"):
                fail("'%s' has the unknown palette column %s" % (text, c))
        d["game"].append((key, cols, [(r[0], [hexof(x) for x in r[1:]]) for r in rows]))

    # 2.7 bars; 4.4 dividers; 4.7 the cast bar's fills
    header, rows = table_in(lines, "2.7 Bars", "Bar")
    d["bars"] = [(r[0], hexof(r[1])) for r in rows]
    header, rows = table_in(lines, "4.4 Plates, section bars and dividers", "Divider")
    d["dividers"] = [(r[0], hexof(r[1]), percent(r[3])) for r in rows if HEX.search(r[1])]
    a, b = section(lines, "4.7 Controls")
    d["cast"] = None
    for header, rows in tables(lines, a, b):
        if header == ["State", "Fill"]:
            d["cast"] = [(r[0], hexof(r[1])) for r in rows]
    if d["cast"] is None:
        fail("4.7 has no table of the cast bar's fills")
    # 4.7 the crimson button's states (its Focus row names no colour of its own); 4.5 the scroll bar's parts
    d["cloth"] = None
    for header, rows in tables(lines, a, b):
        if header == ["State", "Cloth", "Rim"]:
            d["cloth"] = [(r[0], hexof(r[1]), hexof(r[2])) for r in rows if HEX.search(r[1])]
    if not d["cloth"]:
        fail("4.7 has no table of the crimson button's states")
    header, rows = table_in(lines, "4.5 Scrollbars", "Part")
    if header != ["Part", "On parchment", "On a dark material"]:
        fail("4.5's table of parts is not the one expected")
    d["scroll"] = [(r[0], hexof(r[1]), hexof(r[2])) for r in rows]
    # 4.8 what the review of the controls ruled: a table by the bold title over it; its rows' colours in order
    a, b = section(lines, "4.8 What the review")
    d["ruled"] = []
    title, i = None, a
    while i < b:
        line = lines[i].strip()
        m = re.match(r"^\*\*(.+)\*\*$", line)
        if m:
            title = m.group(1)
        if line.startswith("|") and i + 1 < b and re.match(r"^\|[-| ]+\|$", lines[i + 1].strip()):
            header, rows, i = cells(line), [], i + 2
            while i < b and lines[i].strip().startswith("|"):
                rows.append(cells(lines[i]))
                i += 1
            if title is None:
                fail("4.8 has a table with no title over it")
            d["ruled"].append((title, header, [(r[0], [hexof(c) for c in r[1:]]) for r in rows]))
            title = None
            continue
        i += 1
    for need in ("The metal of a rim", "The iron face behind a label", "The tick box", "A disabled slider",
                 "An input", "The round close button", "A slot", "An open dropdown"):
        if need not in [t for t, _, _ in d["ruled"]]:
            fail("4.8 has no table '%s'" % need)

    # 2.9 what every colour is measured against, and how much it needs
    header, rows = table_in(lines, "What every colour is measured against", "On")
    d["grounds"] = {}
    for r in rows:
        d["grounds"][(r[0], None if r[1].startswith("every") else r[1])] = hexof(r[2])
    header, rows = table_in(lines, "What every colour is measured against", "Colour")
    d["needs"] = {}
    for r in rows:
        m = re.match(r"^([0-9.]+):1$", r[1])
        if not m:
            fail("2.9: no contrast in '%s'" % r[1])
        d["needs"][None if r[0].startswith("every") else r[0]] = float(m.group(1))
    if None not in d["needs"]:
        fail("2.9 does not say what every other colour needs")
    return d


def luminance(hx):
    out = []
    for i in (0, 2, 4):
        v = int(hx[i:i + 2], 16) / 255.0
        out.append(v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4)
    return 0.2126 * out[0] + 0.7152 * out[1] + 0.0722 * out[2]


def ruled_row(title, row, d=None):
    """a row of one of 4.8's tables by its title: its colours in the table's order (an art tool's targets)"""
    d = d or parse(read_doc())
    for t, _, rows in d["ruled"]:
        if t == title:
            for name, colours in rows:
                if name == row:
                    return colours
    fail("4.8 has no row '%s' in '%s'" % (row, title))


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    if la < lb:
        la, lb = lb, la
    return (la + 0.05) / (lb + 0.05)


def measure(d):
    """Every colour on its worst ground: [(on, name, colour, ground, ratio, needs)]. A material without a ground
    (over the world: its outline carries the text) is left out, and so are the game's own colours (Original)."""
    out = []
    grounds, needs = d["grounds"], d["needs"]
    for m, roles in d["ink"].items():
        if (m, None) not in grounds:
            continue
        for role, hx in roles:
            ground = grounds.get((m, role), grounds[(m, None)])
            out.append((m, role, hx, ground, contrast(hx, ground), needs.get(role, needs[None])))
    for kind, cols, rows in d["game"]:
        for name, values in rows:
            for c, hx in zip(cols, values):
                if (c, None) in grounds:
                    ground = grounds[(c, None)]
                    out.append((c, "%s: %s" % (kind, name), hx, ground, contrast(hx, ground),
                                needs.get(name, needs[None])))
    return out


def report(d):
    """The contrast report as Markdown, and the rows that stand under their number."""
    rows = measure(d)
    weak = [r for r in rows if r[4] < r[5]]
    o = []
    w = o.append
    w("# Design Standard: contrast report")
    w("")
    w("Made by `python Tools/make_design_standard.py --contrast` from docs/DESIGN-STANDARD.md: every colour of 2.2")
    w("(the ink of each material) and of 2.6 (the game's colours in each palette) against the worst ground a text")
    w("may stand on there (2.9), by the WCAG 2 contrast ratio.")
    w("")
    w("- colours measured: %d" % len(rows))
    w("- under their number: %d" % len(weak))
    w("- the closest to their number: %s" % ", ".join(
        "%s %s %.2f:1 of %.1f:1" % (r[0], r[1], r[4], r[5]) for r in sorted(rows, key=lambda r: r[4] / r[5])[:6]))
    w("")
    w("Not measured: OW and MC (no ground of their own: an outline, judged on real scenery) and Original (the")
    w("game's own colours, shown only on the game's own surfaces).")
    w("")
    order = []
    for r in rows:
        if r[0] not in order:
            order.append(r[0])
    for on in order:
        w("## %s" % on)
        w("")
        w("| Colour | Value | On | Contrast | Needs | |")
        w("|---|---|---|---|---|---|")
        for _, name, hx, ground, ratio, need in (r for r in rows if r[0] == on):
            w("| %s | #%s | #%s | %.2f:1 | %.1f:1 | %s |" % (name, hx, ground, ratio, need,
                                                              "ok" if ratio >= need else "TOO WEAK"))
        w("")
    return "\n".join(o) + "\n", weak


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def key(s):
    return s if re.match(r"^[A-Za-z_][A-Za-z0-9_]*$", s) else "[" + q(s) + "]"


def render(d):
    o = []
    w = o.append
    w("-" * 80)
    w("-- MelloUI Oldschool - the Design Standard as data (2.1.117). Made by Tools/make_design_standard.py from")
    w("-- docs/DESIGN-STANDARD.md: do not edit by hand, change the document's table and run the tool again")
    w("-- (`--check` in the suite).")
    w("--   fonts               the folder of the faces")
    w("--   faces[id]           a face's file under it (C = Cinzel, A = Alegreya, N = Noto Sans; weight; I = italic)")
    w("--   standin[id]         the face a text takes in its place when it holds letters the face lacks (Cyrillic)")
    w("--   roles[role]         { face id, size in px, case (o original, t title, s sentence, u upper),")
    w("--                         extra line spacing in px, align across (L C R), align down (T M B) }")
    w("--   ink[material][role] a text colour, \"RRGGBB\" (LP light parchment, DP dark parchment, BP brass plate,")
    w("--                       DS dark stone, CC crimson cloth, BI blackened iron, DI dark input, OW over the world)")
    w("--   mapInk[name]        the names on MelloUI's map (MC)")
    w("--   shadow[material]    { font flag, shadow \"RRGGBB\", its alpha in %, offset x, y }")
    w("--   over[text]          the same for a text over a changing fill or icon")
    w("--   engraved[ground]    { text, shadow, alpha in %, x, y }: inscriptions")
    w("--   states[state]       a control: { fill, border, the text's colour role }")
    w("--   cloth[state]        a crimson button: { cloth, rim }")
    w("--   scroll[part]        a scroll bar's part: { on parchment, on a dark material }")
    w("--   ruled[title][row]   what a review ruled for the controls' art (4.8): a row's colours in its table's order")
    w("--                       (the metal of a rim: shadow, rim, highlight; the iron face: face, darkest, lightest;")
    w("--                       the round close button: face, rim, cross; the others one colour a part)")
    w("--   rows[state]         a list row on parchment: { wash, alpha in % }")
    w("--   palette[material]   which set of the game's colours a material takes")
    w("--   game[kind][name]    { Original = , Light = , Deep = , Dark = , Bright = }: the game's colours per set")
    w("--   bars, cast          fills;  dividers[name] = { colour, alpha in % }")
    w("-- Handed to MelloUI.Design (Core/Design.lua), which every text of this look asks by role, material and meaning.")
    w("-" * 80)
    w("local _, ns = ...")
    w("local MelloUI = (ns and ns.MelloUI) or _G.MelloUI")
    w("local Design = MelloUI and MelloUI.Design")
    w("if not (Design and Design.Register) or (MelloUI.Oldschool and MelloUI.Oldschool.refused) then")
    w("\treturn")
    w("end")
    w("Design.Register({")
    w('\tfonts = "Interface\\\\AddOns\\\\MelloUI\\\\Media\\\\Fonts\\\\",')
    w("\tfaces = {")
    for fid, path in d["faces"]:
        w('\t\t%s = "%s",' % (fid, path))
    w("\t},")
    w("\tstandin = {")
    for fid, other in d["standin"]:
        w('\t\t%s = "%s",' % (fid, other))
    w("\t},")
    w("\troles = {")
    for name, face, size, case, gap, h, v in sorted(d["roles"]):
        w('\t\t%s = { "%s", %d, "%s", %d, "%s", "%s" },' % (name, face, size, case, gap, h, v))
    w("\t},")
    w("\tink = {")
    for m in d["ink"]:
        w("\t\t%s = {" % m)
        for role, hx in d["ink"][m]:
            w('\t\t\t%s = "%s",' % (role, hx))
        w("\t\t},")
    w("\t},")
    w("\tmapInk = {")
    for name, hx in d["mapInk"]:
        w('\t\t%s = "%s",' % (key(name), hx))
    w("\t},")
    w("\tshadow = {")
    for m, flag, hx, alpha, x, y in d["shadow"]:
        w('\t\t%s = { "%s", "%s", %d, %d, %d },' % (m, flag, hx, alpha, x, y))
    w("\t},")
    w("\tover = {")
    for name, flag, hx, alpha, x, y in d["over"]:
        w('\t\t%s = { "%s", "%s", %d, %d, %d },' % (key(name), flag, hx, alpha, x, y))
    w("\t},")
    w("\tengraved = {")
    for name, text, shadow, alpha, x, y in d["engraved"]:
        w('\t\t%s = { "%s", "%s", %d, %d, %d },' % (key(name), text, shadow, alpha, x, y))
    w("\t},")
    w("\tstates = {")
    for name, fill, border, role in d["states"]:
        w('\t\t%s = { "%s", "%s", "%s" },' % (key(name), fill, border, role))
    w("\t},")
    w("\trows = {")
    for name, hx, alpha in d["rows"]:
        w('\t\t%s = { "%s", %d },' % (key(name), hx, alpha))
    w("\t},")
    w("\tpalette = {")
    for m in sorted(PALETTE_OF):
        w('\t\t%s = "%s",' % (m, PALETTE_OF[m]))
    w("\t},")
    w("\tgame = {")
    for kind, cols, rows in d["game"]:
        w("\t\t%s = {" % kind)
        for name, values in rows:
            w("\t\t\t%s = { %s }," % (key(name), ", ".join('%s = "%s"' % (c, v) for c, v in zip(cols, values))))
        w("\t\t},")
    w("\t},")
    w("\tbars = {")
    for name, hx in d["bars"]:
        w('\t\t%s = "%s",' % (key(name), hx))
    w("\t},")
    w("\tcast = {")
    for name, hx in d["cast"]:
        w('\t\t%s = "%s",' % (key(name), hx))
    w("\t},")
    w("\tcloth = {")
    for name, cloth, rim in d["cloth"]:
        w('\t\t%s = { "%s", "%s" },' % (key(name), cloth, rim))
    w("\t},")
    w("\tscroll = {")
    for name, light, dark in d["scroll"]:
        w('\t\t%s = { "%s", "%s" },' % (key(name), light, dark))
    w("\t},")
    w("\truled = {")
    for title, header, rows in d["ruled"]:
        w("\t\t%s = {" % key(title))
        for name, values in rows:
            if len(values) == 1:
                w('\t\t\t%s = "%s",' % (key(name), values[0]))
            else:
                w("\t\t\t%s = { %s }," % (key(name), ", ".join('"%s"' % v for v in values)))
        w("\t\t},")
    w("\t},")
    w("\tdividers = {")
    for name, hx, alpha in d["dividers"]:
        w('\t\t%s = { "%s", %d },' % (key(name), hx, alpha))
    w("\t},")
    w("})")
    return "\n".join(o) + "\n"


def main():
    d = parse(read_doc())
    text = render(d)
    if "--contrast" in sys.argv:
        body, weak = report(d)
        i = sys.argv.index("--contrast")
        if i + 1 < len(sys.argv) and not sys.argv[i + 1].startswith("--"):
            with open(sys.argv[i + 1], "w", encoding="utf-8", newline="\n") as f:
                f.write(body)
            print("wrote", sys.argv[i + 1], "- under their number:", len(weak))
        else:
            sys.stdout.write(body)
        return
    if "--check" in sys.argv:
        have = ""
        if os.path.exists(OUT):
            with open(OUT, encoding="utf-8") as f:
                have = f.read()
        if have != text:
            fail("MelloUI_Oldschool/Media/DesignStandard.lua is not what docs/DESIGN-STANDARD.md says: "
                 "run python Tools/make_design_standard.py")
        weak = [r for r in measure(d) if r[4] < r[5]]
        if weak:
            fail("under their contrast (2.9): " + "; ".join(
                "%s %s #%s %.2f:1 of %.1f:1" % (r[0], r[1], r[2], r[4], r[5]) for r in weak[:12]))
        print("design standard: the data matches the document, every colour stands on its material")
        return
    with open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("wrote", os.path.relpath(OUT, ROOT), len(text))


if __name__ == "__main__":
    main()
