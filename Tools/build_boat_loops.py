"""The boats' and zeppelins' loops for MelloUI_Map's estimates (2.1.98; the user, 2026-11-28: "We are still missing the
realtime tracking of boats and zepelins on the map" -- the client tells addons nothing of them, /mellomap vehicles
gave 0 even on board -- then the pick "C" of worldmap_sketch/boats: the boat moving and the times at the docks).

Each transport runs a fixed loop: it waits in each dock, then sails to the next at its pace, round and round. Its
docks and their waits are the client's own (TaxiPathNode: the nodes with a Delay, Tools/build_quest_list.py's
transport_docks), the yards of each leg too; the loop's length is cmangos' (transports.period) where cmangos has the
path, else the waits and the legs at the known transports' pace. The same paths the Quest List's docks come from
(build_quest_list.py's routes), so a loop's docks are the map's docks.

The lengths players measured (2.1.99; the user, 2026-11-29: "how do we ensure that our users have the most accurate
data, is it going to improve over time?"): MapBoats keeps each loop's length and crossing times for good in the Map's
settings (boatLoops), measured from sightings of one moment some loops apart -- the player's own and every other
MelloUI player's they heard. --learned reads them from the game's saved files (MelloUIDB.modules.Map.boatLoops) into
Tools/boat_loops_learned.json (numbers only, the surer kept), and every loop measured surely enough ships with that
length (data = true, ce its doubt) and its crossings (rides). Tools/release.py runs it, so each release starts closer.
The client has no timetable of its own: its TransportAnimation table times only the elevators and the Deeprun Tram.

    python Tools/build_boat_loops.py                      writes MelloUI_Map/MapLoops.lua
    python Tools/build_boat_loops.py --check              exit 1 unless it is up to date
    python Tools/build_boat_loops.py --learned            the saved lengths folded in first, then written
    python Tools/build_boat_loops.py --learned --dry-run  what they would change, nothing written
"""
import glob
import json
import os
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_quest_list as B  # noqa: E402
from paths import CACHE, GPL_NOTICE  # noqa: E402

OUT = os.path.join(HERE, "..", "MelloUI_Map", "MapLoops.lua")
LEARNED = os.path.join(HERE, "boat_loops_learned.json")
DEFAULT_WTF = r"F:\World of Warcraft\_forever_\WTF"
FOLD_CE = 0.5      # seconds a measured length may be off a loop to ship (MapBoats' T.DATA_CE: as sure as the data)
FOLD_RIDES = 2     # a crossing timed this many times ships


def loops():
    nodes = defaultdict(list)
    for r in B.db2("TaxiPathNode"):
        nodes[int(r["PathID"])].append(r)

    def stops_of(pid):
        out = []
        for n in sorted(nodes.get(pid, []), key=lambda n: int(n["NodeIndex"])):
            if int(n["Delay"]) <= 0:
                continue
            cont, x, y = int(n["ContinentID"]), float(n["Loc_0"]), float(n["Loc_1"])
            if any(d[0] == cont and abs(d[1] - x) < 100 and abs(d[2] - y) < 100 for d in out):
                continue
            out.append((cont, x, y))
        return out

    routes = []
    for r in B.db2("TaxiPath"):
        pid = int(r["ID"])
        stops = stops_of(pid)
        if len(stops) >= 2:
            routes.append((pid, stops))

    def same(a, b):
        return a[0] == b[0] and abs(a[1] - b[1]) < 100 and abs(a[2] - b[2]) < 100
    longer = [stops for _, stops in routes if len(stops) >= 3]
    routes = [(pid, stops) for pid, stops in routes
              if not (len(stops) == 2 and any(all(any(same(st, d) for d in big) for st in stops) for big in longer))]

    sql = os.path.join(CACHE, "ClassicDB.sql.gz")
    cycles = B.transport_cycles(sql)
    pace = B.transport_pace(nodes, cycles)
    out = []
    for pid, _ in sorted(routes):
        docks, legs = B.transport_docks(nodes.get(pid, []))
        if len(docks) < 2 or sum(legs) <= 0:
            continue
        waits = sum(d[3] for d in docks)
        cycle = cycles.get(pid)
        out.append({"id": pid, "cycle": cycle or waits + sum(legs) / pace, "data": cycle is not None,
                    "docks": docks, "legs": legs})
    return out, pace


def read_learned(path=LEARNED):
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def apply_learned(rows, learned):
    """the lengths measured surely enough on the rows: data = true, ce its doubt; the crossings timed often enough"""
    for r in rows:
        m = learned.get(str(r["id"]))
        if not m:
            continue
        if isinstance(m.get("ce"), (int, float)) and m["ce"] < FOLD_CE and isinstance(m.get("cycle"), (int, float)):
            r["cycle"], r["ce"], r["data"] = float(m["cycle"]), float(m["ce"]), True
        rides = m.get("rides") or []
        ns = m.get("rides_n") or []
        shipped = [float(v) if isinstance(v, (int, float)) and i < len(ns) and ns[i] >= FOLD_RIDES else 0.0
                   for i, v in enumerate(rides[:len(r["docks"])])]
        if any(shipped):
            r["rides"] = shipped + [0.0] * (len(r["docks"]) - len(shipped))
    return rows


def saved_loops(path):
    """{loop id: {cycle, ce, by, rides, rides_n}} of a saved MelloUI.lua (MelloUIDB.modules.Map.boatLoops)"""
    import lupa
    rt = lupa.LuaRuntime()
    with open(path, encoding="utf-8", errors="replace") as fh:
        rt.execute(fh.read())
    db = rt.globals().MelloUIDB
    try:
        loops_ = db["modules"]["Map"]["boatLoops"]
    except (TypeError, KeyError):
        return {}
    if lupa.lua_type(loops_) != "table":
        return {}
    out = {}
    for key, L in loops_.items():
        if lupa.lua_type(L) != "table" or not isinstance(key, (int, float)):
            continue
        legs, ln = L["legs"], L["ln"]
        rides, rides_n = [], []
        if lupa.lua_type(legs) == "table":
            n = max([int(k) for k in legs.keys() if isinstance(k, (int, float))] or [0])
            for j in range(1, n + 1):
                v = legs[j]
                c = ln[j] if lupa.lua_type(ln) == "table" else None
                rides.append(float(v) if isinstance(v, (int, float)) else 0.0)
                rides_n.append(int(c) if isinstance(c, (int, float)) else 0)
        cycle, ce, by = L["c"], L["ce"], L["by"]
        out[int(key)] = {"cycle": float(cycle) if isinstance(cycle, (int, float)) else None,
                         "ce": float(ce) if isinstance(ce, (int, float)) else None,
                         "by": by if isinstance(by, str) else None,
                         "rides": rides, "rides_n": rides_n}
    return out


def fold(found, learned):
    """the saved lengths into the learned ones (a length measured surer, a crossing timed more often): (learned, lines)"""
    lines = []
    for lid, m in sorted(found.items()):
        key = str(lid)
        have = dict(learned.get(key) or {})
        said = []
        if m["by"] in ("measured", "shared") and m["cycle"] and m["ce"] and m["ce"] > 0 \
                and (not isinstance(have.get("ce"), (int, float)) or m["ce"] < have["ce"]):
            have["cycle"], have["ce"] = round(m["cycle"], 3), round(m["ce"], 3)
            said.append("loop %.2f s give or take %.2f (%s)" % (m["cycle"], m["ce"], m["by"]))
        rides, ns = list(have.get("rides") or []), list(have.get("rides_n") or [])
        for j, (v, n) in enumerate(zip(m["rides"], m["rides_n"])):
            while len(rides) <= j:
                rides.append(0.0)
                ns.append(0)
            if v > 0 and n > ns[j]:
                rides[j], ns[j] = round(v, 2), n
                said.append("crossing %d %.1f s (%d timed)" % (j + 1, v, n))
        if said:
            have["rides"], have["rides_n"] = rides, ns
            learned[key] = have
            lines.append("%d: %s" % (lid, ", ".join(said)))
    return learned, lines


def lua(rows, pace):
    lines = [GPL_NOTICE, "",
             "-- Generated by Tools/build_boat_loops.py: the boats' and zeppelins' loops (MapBoats.lua). Do not edit by hand.",
             "--   { id = the client's travel path, cycle = seconds a loop (data = true: cmangos', or measured by players,",
             "--     give or take ce; else the waits and the legs at %.1f yards a second), docks = { { continent, x, y," % pace,
             "--     seconds waiting } ... } in the loop's order, legs = { yards from each dock to the next },",
             "--     rides = { seconds each crossing, timed by players (0: not) } }",
             "local _, ns = ...",
             "ns.MapLoops = {"]
    for r in rows:
        docks = ", ".join("{ %d, %.1f, %.1f, %d }" % (d[0], d[1], d[2], d[3]) for d in r["docks"])
        legs = ", ".join("%d" % round(l) for l in r["legs"])
        extra = ""
        if r.get("ce") is not None:
            extra += ", ce = %.3f" % r["ce"]
        if r.get("rides"):
            extra += ", rides = { %s }" % ", ".join("%.1f" % v for v in r["rides"])
        cycle = ("%.3f" if r.get("ce") is not None else "%.1f") % r["cycle"]
        lines.append("\t{ id = %d, cycle = %s, data = %s%s, docks = { %s }, legs = { %s } },"
                     % (r["id"], cycle, "true" if r["data"] else "false", extra, docks, legs))
    lines.append("}")
    return "\n".join(lines) + "\n"


def learn_from_saved(learned, wtf):
    """--learned: every saved MelloUI.lua under `wtf` folded in; (learned, lines said)"""
    files = glob.glob(os.path.join(wtf, "Account", "*", "SavedVariables", "MelloUI.lua"))
    if not files:
        return learned, ["no saved MelloUI.lua under %s -- the lengths stay as they are" % wtf], False
    said, changed = [], False
    for path in files:
        try:
            learned, lines = fold(saved_loops(path), learned)
        except Exception as exc:   # (a saved file mid-write, lupa missing: the lengths stay as they are)
            said.append("a saved file not read (%s)" % exc)
            continue
        said += lines
        changed = changed or bool(lines)
    return learned, said or ["nothing measured surer than what ships"], changed


def main():
    learned = read_learned()
    if "--learned" in sys.argv:
        wtf = sys.argv[sys.argv.index("--wtf") + 1] if "--wtf" in sys.argv else DEFAULT_WTF
        learned, said, changed = learn_from_saved(learned, wtf)
        for line in said:
            print("boat lengths: " + line)
        if "--dry-run" in sys.argv:
            return
        if changed:
            with open(LEARNED, "w", encoding="utf-8", newline="\n") as fh:
                json.dump(learned, fh, indent=1, sort_keys=True)
                fh.write("\n")
    rows, pace = loops()
    rows = apply_learned(rows, learned)
    text = lua(rows, pace)
    if "--check" in sys.argv:
        have = open(OUT, encoding="utf-8").read() if os.path.exists(OUT) else ""
        if have != text:
            print("MapLoops.lua: out of date (python Tools/build_boat_loops.py)")
            sys.exit(1)
        print("MapLoops.lua: up to date")
        return
    with open(OUT, "w", encoding="utf-8", newline="\n") as fh:
        fh.write(text)
    print("wrote %s: %d loops (%d with cmangos' cycle)" % (os.path.relpath(OUT), len(rows), sum(1 for r in rows if r["data"])))


if __name__ == "__main__":
    main()
