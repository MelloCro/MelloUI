#!/usr/bin/env python3
"""
Build Media/QuestListData.lua for the MelloUI Quest List module: every quest
in WoW: Forever with its level, faction and class requirements, the zone it
belongs to, and where it is picked up (quest giver name, zone and map
coordinates).

Sources:
  the game client's quest cache  which quests Forever's server has, their titles, levels and zones: the
                            MelloUIDataScan dev addon asks for every quest, Tools/read_questcache.py
                            snapshots the cache (load_quests; docs/plans/quest-scan.md)
  Wowhead Forever listing (cached by import_wowhead_quests.py)   under it: holidays, zones, sides, classes
  cmangos classic-db        vanilla quest givers (creature/gameobject relations) and spawn points
  wago.tools DB2 (1.15.9)   UiMapAssignment bounds (world -> map coordinates), AreaTable names
  Wowhead quest/NPC pages   Forever quest givers and turn-ins: zone, and map coordinates
                            where Wowhead has them (its NPC pages carry them since 2026-09)
  MelloUI-BuildData/cache/voice_lines.json   positions the Voice Over collector recorded in game

Usage:
  python Tools/build_quest_list.py [--fetch-npcs] [--refresh-npcs] [--out Media/QuestListData.lua]

A quest no NPC gives is placed at what begins it: an item (classic-db's
startquest and loot, or the Wowhead item page) or an object (the Forever
quest page's Start).

The services list (the Services module's "nearest ...") also carries the
vendors of restock goods (food, drink, ammunition, class reagents; classic-db
and the cached Wowhead NPC pages' "sells") with the families they sell, and
Forever's own innkeepers, repairers, trainers and vendors from the cached
Wowhead NPC pages, placed by their Wowhead map on any open-world map
(Zephras Isle included). restockItems lists each family's goods and
trainerLevels the levels at which each class has new spells.

--fetch-npcs downloads the Wowhead NPC pages of Forever quest givers and
turn-ins not yet cached, one every 2.5 s, to learn their zone and place,
and the item / NPC / object pages that place the items and objects
quests begin from.
--refresh-npcs also re-downloads cached NPC pages that have no coordinates
(pages cached before Wowhead added them).
"""

import argparse
import glob
import gzip
import html
import json
import math
import os
import re
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from extract_npc_voices import parse_sql_values, load_creature_template, fetch as fetch_file, CMANGOS_SQL  # noqa: E402
from import_wowhead_quests import listing_data, parse_quest, fetch as fetch_page, BASE  # noqa: E402
from paths import CACHE, GPL_NOTICE

WOWHEAD = os.path.join(CACHE, "wowhead")
BUILD = "1.15.9.69722"          # Classic Era, from wago.tools (comma separated, vectors as Pos_0..)
FOREVER = "1.60.1.70338"        # Forever, exported with wow.export (2026-10-13: comma separated, vectors as Loc_0..;
# (2026-11-05) a table exported from a newer client than FOREVER's: the area table, so a zone the client added since has
# its name (The Drowned City, 16550, was listed by its number)
NEWER = {"AreaTable": "1.60.1.70790"}
                                # 69913 before: semicolons, vectors as "x,y,z" -- db2() reads both)
VECTOR_COLUMNS = {"Loc", "Pos", "Corpse", "Region", "GeoBox", "MapOffset", "FlightMapOffset"}



# The transports the data has no path for (kind 3 portal, 4 tram): (kind, one end's name, (world map continent,
# world x, world y), the other end's name, its place) -- the ends the road recorder marked (2026-10-03)
EXTRA_TRANSPORTS = [
    (3, "Darnassus", (1, 9946.7, 2617.9), "Rut'theran Village", (1, 8785.6, 966.9)),
    (4, "Stormwind", (0, -8372.8, 545.7), "Ironforge", (0, -4839.5, -1317.8)),
]

def db2(name):
    """Rows of a client table: the Forever export when it exists in the cache,
    else the Classic Era one. Both CSV dialects are normalised to wago's."""
    import csv
    for build in (NEWER.get(name), FOREVER, BUILD):
        path = os.path.join(CACHE, f"{name}_{build}.csv")
        if not os.path.exists(path):
            continue
        with open(path, encoding="utf-8") as fh:
            head = fh.readline()
            fh.seek(0)
            delim = ";" if head.count(";") > head.count(",") else ","
            rows = []
            for r in csv.DictReader(fh, delimiter=delim):
                out = {}
                for k, v in r.items():
                    if k in VECTOR_COLUMNS and v is not None and "," in v:
                        for i, part in enumerate(v.split(",")):
                            out[f"{k}_{i}"] = part
                    else:
                        out[k] = v
                rows.append(out)
        db2.used[name] = build
        return rows
    raise FileNotFoundError(f"{name}: no {FOREVER} or {BUILD} export in {CACHE}")


db2.used = {}
# Wowhead category -> holiday / world event name. Category2 9 holds the
# holidays, 7 the world events (minus the legendary chains), -22 is Wowhead's
# "special" bucket that only has Winter Veil quests in it.
EVENTS = {
    -1001: "Feast of Winter Veil", -22: "Feast of Winter Veil", -1002: "Children's Week", -1003: "Hallow's End",
    -1004: "Love is in the Air", -1005: "Harvest Festival", -1006: "New Year", -364: "Darkmoon Faire",
    -366: "Lunar Festival", -369: "Midsummer Fire Festival", -365: "Ahn'Qiraj War Effort",
    -367: "Scourge Invasion", -368: "Scourge Invasion", -641: "Nightmare Incursions", -644: "Grand Tournament of Gnomeregan",
}
CLASSES = {1: "WARRIOR", 2: "PALADIN", 4: "HUNTER", 8: "ROGUE", 16: "PRIEST", 64: "SHAMAN", 128: "MAGE", 256: "WARLOCK", 1024: "DRUID"}
JUNK = re.compile(r"^\s*[<\[]|UNUSED|\bTEST\b|\bNYI\b|DEPRECATED|\bDND\b|\bTXT\b|^zz|\(123\)|REUSE|Never used", re.I)
# Quests' own: "TEST" only as the developers write it (in capitals) or in their test-quest names. A plain
# "Test" is a real word in real quests (Test of Faith, Test of Lore, The Test of Skulls, The Gordok Taste Test,
# Toxic Test, The Final Test): JUNK's case-blind TEST dropped 19 of them until 0.15.0.
QUEST_JUNK = re.compile(r"^\s*[<\[]|UNUSED|\bNYI\b|DEPRECATED|\bDND\b|\bTXT\b|^zz|\(123\)|REUSE|Never used", re.I)
QUEST_JUNK_TEST = re.compile(r"\bTEST\b|\b[Tt]est [Qq]uest|\bTest Kill Quest\b")


def log(msg):
    print(msg, file=sys.stderr, flush=True)


# ---------------------------------------------------------------------------
# cmangos
# ---------------------------------------------------------------------------

def sql_rows(path, table):
    """Yield dict rows of one table from the cmangos dump."""
    columns = None
    with gzip.open(path, "rt", encoding="utf-8", errors="replace") as fh:
        in_create = False
        for line in fh:
            if line.startswith(f"CREATE TABLE `{table}`"):
                in_create, columns = True, []
                continue
            if in_create:
                m = re.match(r"\s*`(\w+)`", line)
                if m:
                    columns.append(m.group(1))
                elif line.startswith(")"):
                    in_create = False
                continue
            if line.startswith(f"INSERT INTO `{table}`"):
                for row in parse_sql_values(line[line.index("VALUES") + 6:]):
                    yield dict(zip(columns, row))


def load_vanilla(sql):
    log("reading cmangos quest givers and spawns")
    givers = defaultdict(list)   # quest -> [("npc"|"object", entry)]
    for r in sql_rows(sql, "creature_questrelation"):
        givers[int(r["quest"])].append(("npc", int(r["id"])))
    for r in sql_rows(sql, "gameobject_questrelation"):
        givers[int(r["quest"])].append(("object", int(r["id"])))
    enders = defaultdict(list)   # quest -> [("npc"|"object", entry)] that take it back
    for r in sql_rows(sql, "creature_involvedrelation"):
        enders[int(r["quest"])].append(("npc", int(r["id"])))
    for r in sql_rows(sql, "gameobject_involvedrelation"):
        enders[int(r["quest"])].append(("object", int(r["id"])))
    spawns = defaultdict(list)   # ("npc"|"object", entry) -> [(map, x, y)]
    for r in sql_rows(sql, "creature"):
        spawns[("npc", int(r["id"]))].append((int(r["map"]), float(r["position_x"]), float(r["position_y"])))
    for r in sql_rows(sql, "gameobject"):
        spawns[("object", int(r["id"]))].append((int(r["map"]), float(r["position_x"]), float(r["position_y"])))
    names = {("npc", e): n["name"] for e, n in load_creature_template(sql).items()}
    for r in sql_rows(sql, "gameobject_template"):
        names[("object", int(r["entry"]))] = r["name"]
    log(f"  {len(givers)} quests with givers, {len(enders)} with turn-ins, {len(spawns)} spawned entries")
    return givers, spawns, names, enders


# ---------------------------------------------------------------------------
# Map geometry
# ---------------------------------------------------------------------------

# Forever's new dungeons, where Wowhead's list has no levels: {instance: (min, max)} (foreverdb; Icy Veins and Method
# agree on the Excavation Site, 2026-10-20). The City of Dalaran under both its area ids. Krol'dok Stronghold
# (2.1.40): Blizzard's corrected 40-45 (Icy Veins, Warcraft Tavern; the client's own ContentTuning 6326 says 40).
FOREVER_LEVELS = {16919: (13, 20), 16611: (15, 22), 16732: (26, 33), 16544: (28, 35), 16560: (28, 35),
                  16842: (40, 45)}


def load_wowhead_zones():
    """Wowhead's Forever zone list: {id: (name, instance)} with instance 0 zone,
    2 dungeon, 3 raid, 4 battleground. Knows Forever's new dungeons, which the
    Classic Era area table does not."""
    page = fetch_page(f"{BASE}/zones", os.path.join(WOWHEAD, "zones.html"))
    i = page.find('"template":"zone","data":[')
    if i < 0:
        log("  zones: listing not found on the Wowhead page")
        return {}
    start = page.index("[", i + len('"template":"zone","data":') - 1)
    depth = 0
    for k in range(start, len(page)):
        if page[k] == "[":
            depth += 1
        elif page[k] == "]":
            depth -= 1
            if depth == 0:
                rows = json.loads(page[start:k + 1])
                break
    # category 0 = Eastern Kingdoms, 1 = Kalimdor, -1 = elsewhere
    zones = {r["id"]: (r["name"], r.get("instance") or 0, r.get("category", -1)) for r in rows if "Test" not in r["name"]}
    load_wowhead_zones.levels = {r["id"]: (r.get("minlevel") or r.get("reqlevel") or 0, r.get("maxlevel") or 0) for r in rows}
    for did, lv in FOREVER_LEVELS.items():
        if not load_wowhead_zones.levels.get(did, (0, 0))[0]:
            load_wowhead_zones.levels[did] = lv
    log(f"  {len(zones)} Wowhead zones, {sum(1 for _, t, _ in zones.values() if t in (2, 3))} dungeons and raids")
    return zones


# Quests that grant access to an instance; their whole chain is flagged.
ATTUNEMENT_TITLES = {
    "attunement to the core", "blackhand's command", "the dread citadel - naxxramas", "drakefire amulet",
    "seal of ascension", "the key to scholomance", "the scarlet enclave",
}


def load_zone_maps():
    import csv
    areas = {int(r["ID"]): r["AreaName_lang"] for r in db2("AreaTable")}
    uimaps = {int(r["ID"]): r for r in db2("UiMap")}
    zones = []
    for r in db2("UiMapAssignment"):
        ui = uimaps.get(int(r["UiMapID"]))
        # zones and cities / dungeons only, not continents; and the orphans: patch 1.60.1.70338 made Alterac
        # Valley, Warsong Gulch, Arathi Basin and Darkspear Islands type 6 (3 before), and AV's 29 quests lost the
        # zone they are picked up in
        if not ui or ui["Type"] not in ("3", "4", "6"):
            continue
        x0, y0, x1, y1 = float(r["Region_0"]), float(r["Region_1"]), float(r["Region_3"]), float(r["Region_4"])
        zones.append({
            "uiMapID": int(r["UiMapID"]), "name": ui["Name_lang"], "areaID": int(r["AreaID"] or 0), "mapID": int(r["MapID"]),
            "x0": x0, "y0": y0, "x1": x1, "y1": y1, "area": abs((x1 - x0) * (y1 - y0)),
        })
    log(f"  {len(zones)} zone maps with bounds, {len(areas)} areas")
    return zones, areas


def locate(zones, map_id, wx, wy):
    """Zone containing a world point, smallest first (cities inside their zone), with map percent coords."""
    best = None
    for z in zones:
        if z["mapID"] != map_id:
            continue
        if z["x0"] <= wx <= z["x1"] and z["y0"] <= wy <= z["y1"]:
            if best is None or z["area"] < best["area"]:
                best = z
    if not best:
        return None
    px = (best["y1"] - wy) / (best["y1"] - best["y0"]) * 100
    py = (best["x1"] - wx) / (best["x1"] - best["x0"]) * 100
    return best, round(px, 1), round(py, 1)


# ---------------------------------------------------------------------------
# Wowhead
# ---------------------------------------------------------------------------

# Wowhead's Forever listing of 2026-09-27, kept: on 2026-10-03 Wowhead dropped 848 quests from its Forever
# database (Season of Discovery's runes and their quests, IDs 77000-90999, and 6 others; their pages answer 404),
# and Forever has that content (the user, 2026-10-03: "keep them"). Its rows are read first, today's listing over
# them, so a quest still listed takes Wowhead's current data.
KEPT_LISTINGS = os.path.join(CACHE, "wowhead_listing_2026-09-27")


def load_listing():
    quests = {}
    kept = 0
    for folder in (KEPT_LISTINGS, WOWHEAD):
        for f in glob.glob(os.path.join(folder, "listing_*.html")):
            for row in listing_data(open(f, encoding="utf-8").read()):
                if folder == KEPT_LISTINGS:
                    kept += 1
                    row["kept"] = True   # (load_quests: the quest list built on 2026-10-06 knew it better)
                quests[row["id"]] = row
    log(f"  {len(quests)} quests in the Wowhead listing ({kept} rows from the kept listing of 2026-09-27)")
    return quests


# The quest list as built on 2026-10-06 (0.19.5 to 0.21.x), kept: built on Wowhead's listing of 2026-10-03 (5,281
# quests) over the kept one of 2026-09-27, and that listing was lost on 2026-10-13 (Wowhead answered a
# --refresh-listing with its bot check, written over it). Its rows hold what the newer listing said: about 100
# quests more, and the side of 236 Forever quests the older listing had as 0. Read under today's listing, over the
# kept one (load_quests).
KEPT_BUILT = os.path.join(CACHE, "questlist_shipped_2026-10-06.lua")
BUILT_ROW = re.compile(r'^\t\t\{(\d+),"((?:[^"\\]|\\.)*)",(-?\d+),(-?\d+),(-?\d+),(-?\d+),(-?\d+),-?\d+,'
                       r'"(?:[^"\\]|\\.)*",-?[\d.]+,-?[\d.]+,-?\d+,(-?\d+),', re.M)


def load_kept_built():
    """The kept quest list's rows as listing rows ({questID: row}): its quest zone, or its event's category"""
    if not os.path.exists(KEPT_BUILT):
        return {}
    text = open(KEPT_BUILT, encoding="utf-8").read()
    out = {}
    for m in BUILT_ROW.finditer(text, text.find("\tquests = {")):
        qid, title, level, req, side, cls, zone, event = m.groups()
        out[int(qid)] = {"id": int(qid), "name": title.replace('\\"', '"').replace("\\\\", "\\"), "level": int(level),
                         "reqlevel": int(req), "side": int(side), "reqclass": int(cls),
                         "category": int(event) or int(zone), "built": True}
    return out


# ---------------------------------------------------------------------------
# The game client's own quest data (docs/plans/quest-scan.md)
# ---------------------------------------------------------------------------

# The client's quest sorts of the class quests (QuestSort, as a negative category) -> class mask (CLASSES)
CLASS_SORTS = {-61: 256, -81: 1, -82: 64, -141: 2, -161: 128, -162: 8, -261: 4, -262: 16, -263: 1024}
SEASONAL = -22   # the client's sort of every holiday's quests: which holiday it is not, Wowhead's category is
# The races a quest takes, as the client's 64-bit mask: every Alliance race, every Horde race (read off the cache)
ALLIANCE_MASK = 0x55155555b1354c4d
HORDE_MASK = 0xaa2aaaaa4e0ab3b2


# the server's own dead and test quests: it answers for them too (the scan of 2026-10-13: 82 such titles)
DEAD = re.compile(r"\[never used\]|<nyi>|<txt>|<unused>|\bunused\b|<test>|\btest (kill )?quest|do not use"
                  r"|deprecated|\bzzold|placeholder|\[dnt\]|<dnt>|\(\d+\)aa|^reuse( me)?$", re.I)   # (never "Test of Lore")


def load_quests(sql):
    """Every quest Forever has (the user, 2026-10-13: "There has to be a way to get the actual quest data"): the
    game server's own answers, read from the client's quest cache after the MelloUIDataScan addon asked for every
    quest of the client's QuestV2 table (Tools/read_questcache.py writes the snapshot). Wowhead's listing stays
    under it, for what the server does not say: today's listing, else the kept quest list of 2026-10-06
    (KEPT_BUILT), else the kept listing of 2026-09-27.
      exists     the server answered for it (not a dead or test quest: DEAD, or one with no level), or Wowhead lists
                 it; a quest the server refuses stays (the beta refuses what is not open yet: the scan of
                 2026-10-13 had 77% refused at levels 40-44, 99% at 50-59)
      title, level, required level   the server's
      category   Wowhead's (its holidays and its zone of each quest); else the server's sort, a zone's sub-area
                 raised to its zone (105 of 106 cached quests agree with Wowhead so), a negative sort as it is; a
                 holiday's quest Wowhead does not list is left out (its sort says only "Seasonal")
      side       Wowhead's; else classic-db's races; else the server's races when they are one faction's (0: both)
      class      the class of a class quest's sort; else Wowhead's (classic-db's are added after: build_needs)
    Without a snapshot: Wowhead's listing as before. -> {questID: row as load_listing's}"""
    listing = load_listing()
    built = load_kept_built()
    over = 0
    for qid, row in built.items():
        old = listing.get(qid)
        if old is None or old.get("kept"):
            if old and old["category"] < 0 and not row["category"]:
                row["category"] = old["category"]   # (a class or profession sort the built row has as zone 0)
            listing[qid] = row
            over += 1
    log(f"  {len(built)} quests in the kept quest list of 2026-10-06, {over} of them over the kept listing")
    # (Wowhead's listing has the dead and test quests too -- "<UNUSED>", "Test Kill Quest": 130 rows on 2026-10-13,
    # none in the shipped list -- left out here, so the objectives never read them either)
    dead = [q for q, row in listing.items() if DEAD.search(row.get("name") or "")]
    for qid in dead:
        del listing[qid]
    log(f"  {len(dead)} dead or test quests in the listing left out")
    from read_questcache import snapshot
    build, client, scan = snapshot()
    if not client:
        log("  no quest cache snapshot (Tools/read_questcache.py): the Wowhead listing alone")
        return listing
    parent = {int(r["ID"]): int(r.get("ParentAreaID") or 0) for r in db2("AreaTable")}

    def zone_of(sort):
        for _ in range(10):
            if not parent.get(sort):
                break
            sort = parent[sort]
        return sort

    races = {}
    for r in sql_rows(sql, "quest_template"):
        races[int(r["entry"])] = int(r.get("RequiredRaces") or 0)
    stats = defaultdict(int)
    whole = bool(scan and scan["done"])
    if whole:
        # (a refusal is no proof the quest is gone: never left out for it)
        stats["Wowhead's, refused by the server (not open yet?): kept"] = sum(
            1 for q in listing if q in scan["failed"] and q not in client)
    for qid, c in client.items():
        row = listing.get(qid)
        if row is None:
            answer = (scan or {}).get("quests", {}).get(qid) or {}
            level = c["level"] if c["level"] > 0 else (answer.get("level") or 0)
            if DEAD.search(c["title"] or "") or level <= 0:
                stats["the server's, a dead or test quest (its title, or no level): left out"] += 1
                continue
            sort = c["sort"]
            if sort == SEASONAL:
                stats["the server's, a holiday's Wowhead does not list: left out"] += 1
                continue
            mask = c["races"] & 0xffffffffffffffff
            if qid in races and races[qid] & (ALLIANCE_RACES | HORDE_RACES):
                r = races[qid]
                side = 1 if not r & HORDE_RACES else 2 if not r & ALLIANCE_RACES else 3
            elif mask and not mask & ~ALLIANCE_MASK:
                side = 1
            elif mask and not mask & ~HORDE_MASK:
                side = 2
            else:
                side = 0
            row = {"id": qid, "name": c["title"], "level": max(c["level"], 0), "reqlevel": max(c["minLevel"], 0),
                   "side": side, "reqclass": CLASS_SORTS.get(sort, 0), "category": zone_of(sort) if sort > 0 else sort}
            listing[qid] = row
            stats["the server's, not Wowhead's: added"] += 1
            continue
        stats["Wowhead's and the server's"] += 1
        for key, value in (("name", c["title"]), ("level", c["level"]), ("reqlevel", c["minLevel"])):
            known = bool(value) if key == "name" else value > 0   # (a level of 0 or less: the server does not say)
            if known and row.get(key) != value:
                stats[f"{key} the server's, not Wowhead's"] += 1
                row[key] = value
        # (2.1.0; the user, 2026-11-03: "i dont want to see other class quest while im playing a specific class") a
        # class sort is the game's own word for whose quest it is: Forever's class quests Wowhead lists without a class
        # (Zephras Isle's first ones, Taming the Beast, Call of Fire ...)
        cls = CLASS_SORTS.get(c["sort"], 0)
        if cls and row.get("reqclass") != cls:
            stats["class the server's sort, not Wowhead's" + (" (Wowhead had another)" if row.get("reqclass") else "")] += 1
            row["reqclass"] = cls
    if whole:
        stats["Wowhead's, not asked (not in the client's QuestV2)"] = sum(
            1 for q in listing if q not in client and q not in scan["failed"] and q not in scan["quests"])
    log(f"  the client's quest cache (build {build}): {len(client)} quests; scan "
        + ("whole" if whole else "not whole (nothing left out)" if scan else "none"))
    if scan and scan.get("earlier"):
        log(f"    of them from an earlier scan (no answer in this one, kept): {len(scan['earlier'])}")
    for k, v in sorted(stats.items()):
        log(f"    {k}: {v}")
    return listing


MAPPER = re.compile(r"g_mapperData\s*=\s*(\{.*?\});", re.S)


def npc_places(page):
    """Where Wowhead's map puts an NPC: [(areaID, uiMapID, x, y)] in map
    percent, first point of each zone it stands in."""
    m = MAPPER.search(page)
    if not m:
        return []
    try:
        data = json.loads(m.group(1))
    except ValueError:
        return []
    out = []
    for area, spots in data.items():
        for spot in spots if isinstance(spots, list) else []:
            coords = spot.get("coords") or []
            if coords and spot.get("uiMapId"):
                out.append((int(area), int(spot["uiMapId"]), float(coords[0][0]), float(coords[0][1])))
                break
    return out


def forever_givers(quest_ids, fetch_npcs, refresh_npcs=False):
    """Start / end NPC (id, name) for Forever quests from cached pages, with
    each NPC's zone (areaID) and Wowhead map places."""
    givers = {}
    enders = {}
    npc_zone = {}
    npc_pos = {}
    for qid in quest_ids:
        path = os.path.join(WOWHEAD, f"quest_{qid}.html")
        if not os.path.exists(path):
            continue
        info = parse_quest(open(path, encoding="utf-8").read(), qid)
        if info["start"]:
            givers[qid] = info["start"]
        if info.get("end"):
            enders[qid] = info["end"]
    npc_ids = sorted({g["npcID"] for g in givers.values()} | {e["npcID"] for e in enders.values()})
    def cached(n):
        return os.path.join(WOWHEAD, f"npc_{n}.html")
    missing = [n for n in npc_ids if not os.path.exists(cached(n))]
    if refresh_npcs:
        stale = [n for n in npc_ids if os.path.exists(cached(n)) and not npc_places(open(cached(n), encoding="utf-8").read())]
        log(f"  {len(stale)} cached NPC pages without coordinates, fetched again")
        for n in stale:
            os.replace(cached(n), cached(n) + ".old")
        missing += stale
    if fetch_npcs and missing:
        log(f"fetching {len(missing)} NPC pages from Wowhead for their zone")
        for n, npc_id in enumerate(missing, 1):
            try:
                fetch_page(f"{BASE}/npc={npc_id}", os.path.join(WOWHEAD, f"npc_{npc_id}.html"))
            except Exception as exc:  # noqa: BLE001
                log(f"   npc {npc_id}: {exc}")
            if n % 25 == 0:
                log(f"   {n}/{len(missing)}")
    for npc_id in npc_ids:
        path = os.path.join(WOWHEAD, f"npc_{npc_id}.html")
        if os.path.exists(path):
            page = open(path, encoding="utf-8").read()
            m = re.search(r'"location":\[(\d+)', page)
            if m:
                npc_zone[npc_id] = int(m.group(1))
            places = npc_places(page)
            if places:
                npc_pos[npc_id] = places
        elif os.path.exists(path + ".old"):
            os.replace(path + ".old", path)   # the re-fetch failed: keep the old page
    log(f"  {len(givers)} Forever quest givers, {len(enders)} turn-ins, zone known for {len(npc_zone)} NPCs, "
        f"placed on the map for {len(npc_pos)}")
    return givers, npc_zone, enders, npc_pos


def place_on_map(zones, places, prefer_area=0):
    """A Wowhead map place -> (areaID, map x %, map y %, continent, world x, world y):
    the inverse of locate(), on the zone map's full bounds. The place in the
    quest's own zone when the NPC stands in several."""
    if not places:
        return None
    pick = next((p for p in places if prefer_area and p[0] == prefer_area), places[0])
    area, ui_map, px, py = pick
    bounds = [z for z in zones if z["uiMapID"] == ui_map]
    if not bounds:
        return None
    z = max(bounds, key=lambda b: b["area"])
    wy = z["y1"] - px / 100 * (z["y1"] - z["y0"])
    wx = z["x1"] - py / 100 * (z["x1"] - z["x0"])
    return area, round(px, 1), round(py, 1), z["mapID"], round(wx, 1), round(wy, 1)


AGREE = 30   # yards: a Wowhead point read this near a classic-db spawn of the same NPC is that spawn
SAME_BOUNDS = 5   # yards: a zone map Classic Era's client draws within this of Forever's is the same map


def era_zone_maps(zones):
    """The zone maps Classic Era's client draws with other bounds than Forever's (Stormwind City, Eastern Plaguelands,
    Mulgore and Redridge Mountains, as of 1.60.1.70338: read from both clients' UiMapAssignment, never listed), as
    Classic Era has them: [zone dicts as load_zone_maps']. Wowhead's Forever pages tell a Classic NPC's place on such
    a map in either client's percent, under the one uiMapId (Nixxen, 2026-11-09: Sprite Jumpsprocket at 54.6, 8.0 --
    the Dwarven District on Classic Era's smaller Stormwind -- read on Forever's, the hills above the city)."""
    path = os.path.join(CACHE, f"UiMapAssignment_{BUILD}.csv")
    if not os.path.exists(path):
        log(f"  no {os.path.basename(path)}: Wowhead's points read on Forever's maps only")
        return []
    import csv
    forever = defaultdict(list)
    for z in zones:
        forever[z["uiMapID"]].append(z)
    out = []
    with open(path, encoding="utf-8") as fh:
        for r in csv.DictReader(fh):
            ui = int(r["UiMapID"])
            if ui not in forever:
                continue
            x0, y0, x1, y1 = float(r["Region_0"]), float(r["Region_1"]), float(r["Region_3"]), float(r["Region_4"])
            if any(max(abs(x0 - z["x0"]), abs(y0 - z["y0"]), abs(x1 - z["x1"]), abs(y1 - z["y1"])) <= SAME_BOUNDS
                   for z in forever[ui]):
                continue
            f = max(forever[ui], key=lambda z: z["area"])
            out.append(dict(f, x0=x0, y0=y0, x1=x1, y1=y1, area=abs((x1 - x0) * (y1 - y0))))
    log(f"  {len({z['uiMapID'] for z in out})} zone maps drawn otherwise in Classic Era: "
        + ", ".join(sorted({z["name"] for z in out})))
    return out


def forever_npc_place(zones, era_zones, spawns, npc_id, places, quest_zone):
    """Where a Forever quest's NPC stands: (areaID, map x %, map y %, continent, world x, world y), or None.
    Wowhead's map, its first point (in the quest's zone when it has one there: place_on_map), read on Forever's map --
    unless that map is one Classic Era's client draws otherwise (era_zone_maps), where Wowhead's points may be in
    either client's percent: then every point of the NPC on it is read on both maps, in Wowhead's order --
      a Classic NPC (classic-db spawns it): the first reading that lies on one of its spawns -> that spawn;
      a Forever NPC: a point whose Classic Era reading is another point's Forever reading is that place told twice,
        skipped -- the first point left, read on Forever's map.
    Nothing settles it (a Classic NPC no reading puts on a spawn: moved in Forever; one point only): the first point,
    read on Forever's map, as before."""
    first = place_on_map(zones, places, quest_zone)
    if not (first and era_zones):
        return first
    pick = next((p for p in places if quest_zone and p[0] == quest_zone), places[0])
    if not any(z["uiMapID"] == pick[1] for z in era_zones):
        return first   # (a map both clients draw alike)
    pts = [p for p in wh_places(read_cached("npc", npc_id)) if p[1] == pick[1]] or [pick]
    read = [(place_on_map(zones, [p]), place_on_map(era_zones, [p])) for p in pts]
    cm = spawns.get(("npc", npc_id)) or []
    if cm:
        def on_spawn(at):
            return [(m, x, y) for m, x, y in cm if m == at[3] and math.hypot(x - at[4], y - at[5]) <= AGREE]
        if on_spawn(first):
            return first
        for both in read:
            for at in both:
                for m, x, y in (on_spawn(at) if at else ()):
                    loc = locate(zones, m, x, y)
                    if loc:
                        (z, px, py) = loc
                        return z["areaID"], px, py, m, round(x, 1), round(y, 1)
        return first

    def twice(i):
        e = read[i][1]
        return e is not None and any(j != i and f is not None and f[3] == e[3] and
                                     math.hypot(f[4] - e[4], f[5] - e[5]) <= AGREE for j, (f, _) in enumerate(read))
    for i, (f, _) in enumerate(read):
        if f and not twice(i):
            return f
    return first


# ---------------------------------------------------------------------------
# Quests begun by an item or an object (no NPC gives them)
# ---------------------------------------------------------------------------

MIN_DROP = 0.5       # percent: a rarer drop is no place to find the item


def wh_places(page):
    """Every point of a Wowhead page's map: [(areaID, uiMapID, x %, y %)]."""
    m = MAPPER.search(page or "")
    if not m:
        return []
    try:
        data = json.loads(m.group(1))
    except ValueError:
        return []
    out = []
    for area, spots in data.items():
        for spot in spots if isinstance(spots, list) else []:
            for c in spot.get("coords") or []:
                if spot.get("uiMapId") and len(c) >= 2:
                    out.append((int(area), int(spot["uiMapId"]), float(c[0]), float(c[1])))
    return out


def wh_listview(page, lv_id):
    """The data of one Listview of a Wowhead page (dropped-by, contained-in-object ...)."""
    i = (page or "").find(f"id: '{lv_id}'")
    j = page.find("data:", i) if i >= 0 else -1
    end = page.find("new Listview(", i + 10) if i >= 0 else -1
    if j < 0 or (0 <= end < j):
        return []
    seg = page[j + 5:].lstrip()
    depth = 0
    for n, ch in enumerate(seg):
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
            if depth == 0:
                try:
                    return json.loads(seg[:n + 1])
                except ValueError:
                    return []
    return []


def read_cached(kind, i):
    path = os.path.join(WOWHEAD, f"{kind}_{i}.html")
    if os.path.exists(path):
        with open(path, encoding="utf-8") as fh:
            return fh.read()
    return None


def load_starters(sql, spawns, zones, quest_ids, fetch=False):
    """Quests begun by an item or an object rather than an NPC (user,
    2026-09-23: "quest giver unknown" on Furlbrow's Deed, which starts from
    the Westfall Deed drop).

    Items: classic-db's item_template.startquest, and the Wowhead item pages
    cached for Forever ("This Item Begins a Quest"); where they come from is
    classic-db's creature / chest loot for a Classic item, else the item
    page's "dropped by" and "contained in" lists. Objects: the Start of a
    Forever quest page, placed by classic-db's spawns or the object's Wowhead
    map. Returns quest -> (kind 2 object, 3 item dropped by creatures, 4 item
    picked up from an object, name, [(map, x, y)])."""
    wanted = set(quest_ids)
    out = {}
    items = {}                                     # item -> (name, [quests])
    for r in sql_rows(sql, "item_template"):
        q = int(r.get("startquest") or 0)
        if q in wanted:
            items.setdefault(int(r["entry"]), (r["name"], []))[1].append(q)
    classic_items = set(items)
    for f in glob.glob(os.path.join(WOWHEAD, "item_*.html")):
        page = open(f, encoding="utf-8").read()
        m = re.search(r'/quest=(\d+)[^"]*" class="q1">This Item Begins a Quest', page)
        if not m or int(m.group(1)) not in wanted:
            continue
        iid = int(os.path.basename(f)[5:-5])
        if iid in items:
            continue
        n = re.search(r"<title>(.*?) - Item", page)
        items[iid] = (html.unescape(n.group(1)) if n else "", [int(m.group(1))])
    # Forever quest pages naming an object (or an item) as their start
    objects = {}
    for qid in quest_ids:
        page = read_cached("quest", qid)
        if not page:
            continue
        m = re.search(r"Start: (?:\[span[^\]]*\])?\[url=/forever/(object|item)=(\d+)/[^\]]*\]([^\[]*)\[/url\]",
                      page.replace("\\/", "/"))
        if m and m.group(1) == "object":
            objects[qid] = (int(m.group(2)), html.unescape(m.group(3)))
        elif m and int(m.group(2)) not in items:
            items[int(m.group(2))] = (html.unescape(m.group(3)), [qid])

    # classic-db loot of the Classic items
    need = {i for i in items if i in classic_items}
    loot_c, loot_o = defaultdict(list), defaultdict(list)
    for r in sql_rows(sql, "creature_template"):
        if int(r["LootId"] or 0):
            loot_c[int(r["LootId"])].append(int(r["Entry"]))
    for r in sql_rows(sql, "gameobject_template"):
        if int(r["type"]) in (3, 25) and int(r["data1"] or 0):
            loot_o[int(r["data1"])].append(int(r["entry"]))
    # one step back: the container an item comes out of (a crate, a clam),
    # and the shared loot tables ("references") a boss's loot points to
    container_of = defaultdict(list)
    for r in sql_rows(sql, "item_loot_template"):
        if int(r["item"]) in need:
            container_of[int(r["item"])].append(int(r["entry"]))
    targets = need | {c for cs in container_of.values() for c in cs}
    refs_of = defaultdict(list)
    for r in sql_rows(sql, "reference_loot_template"):
        if int(r["item"]) in targets:
            refs_of[int(r["item"])].append(int(r["entry"]))
    wanted_refs = {ref for rs in refs_of.values() for ref in rs}
    direct = defaultdict(list)                     # item -> [("npc"|"object"|"vendor", entry)]
    rare = defaultdict(list)                       # the same, from drops rarer than MIN_DROP
    ref_users = defaultdict(list)                  # reference -> owners whose loot uses it
    for table, owners, kind in (("creature_loot_template", loot_c, "npc"), ("gameobject_loot_template", loot_o, "object")):
        for r in sql_rows(sql, table):
            item, ref = int(r["item"]), int(r["mincountOrRef"] or 0)
            if ref < 0:
                if -ref in wanted_refs:
                    ref_users[-ref] += [(kind, o) for o in owners.get(int(r["entry"]), ())]
                continue
            if item not in targets:
                continue
            chance = abs(float(r["ChanceOrQuestChance"] or 0))
            for owner in owners.get(int(r["entry"]), ()):
                (rare if chance and chance < MIN_DROP else direct)[item].append((kind, owner))

    def found(item):
        """Where an item comes from: its drops, else its rare drops (still the
        only way to get it), else a boss's shared loot table (not a world drop
        table used by many), else the creatures and objects of its container."""
        if direct.get(item):
            return direct[item]
        if rare.get(item):
            return rare[item]
        users = [u for ref in refs_of.get(item, ()) for u in ref_users.get(ref, ()) if len(ref_users[ref]) <= 20]
        if users:
            return users
        return [s for c in container_of.get(item, ()) for s in (direct.get(c) or rare.get(c) or [])]

    sources = defaultdict(list)
    for iid in need:
        sources[iid] = found(iid)
    vendor_of = defaultdict(list)                  # vendor template -> creature entries
    for r in sql_rows(sql, "creature_template"):
        if int(r.get("VendorTemplateId") or 0):
            vendor_of[int(r["VendorTemplateId"])].append(int(r["Entry"]))
    sold = defaultdict(list)
    for r in sql_rows(sql, "npc_vendor"):
        sold[int(r["item"])].append(("vendor", int(r["entry"])))
    for r in sql_rows(sql, "npc_vendor_template"):
        sold[int(r["item"])] += [("vendor", e) for e in vendor_of.get(int(r["entry"]), ())]
    for iid in items:
        if iid not in classic_items:
            page = read_cached("item", iid)
            sources[iid] += [("npc", int(d["id"])) for d in wh_listview(page, "dropped-by") if d.get("id")]
            sources[iid] += [("object", int(d["id"])) for d in wh_listview(page, "contained-in-object") if d.get("id")]
            if not sources[iid]:
                sources[iid] = [("vendor", int(d["id"])) for d in wh_listview(page, "sold-by") if d.get("id")]
        elif not sources.get(iid):
            sources[iid] = sold.get(iid, [])

    def missing():
        miss = {("object", oid) for oid, _ in objects.values() if ("object", oid) not in spawns}
        for iid in items:
            if iid not in classic_items and read_cached("item", iid) is None:
                miss.add(("item", iid))
            for kind, e in sources.get(iid, ()):
                kind = "npc" if kind == "vendor" else kind
                if (kind, e) not in spawns:
                    miss.add((kind, e))
        return sorted(m for m in miss if read_cached(*m) is None)

    if fetch:
        todo = missing()
        if todo:
            log(f"fetching {len(todo)} Wowhead pages for quests begun by an item or object")
        for n, (kind, i) in enumerate(todo, 1):
            try:
                fetch_page(f"{BASE}/{kind}={i}", os.path.join(WOWHEAD, f"{kind}_{i}.html"))
            except Exception as exc:  # noqa: BLE001
                log(f"   {kind} {i}: {exc}")
            if n % 25 == 0:
                log(f"   {n}/{len(todo)}")

    def points(kind, e):
        kind = "npc" if kind == "vendor" else kind
        pts = spawns.get((kind, e))
        if pts:
            return pts
        out_pts = []
        for place in wh_places(read_cached(kind, e)):
            p = place_on_map(zones, [place])
            if p:
                out_pts.append((p[3], p[4], p[5]))
        return out_pts

    for iid, (name, quests) in items.items():
        dropped, picked = [], []
        for kind, e in sources.get(iid, ()):
            (dropped if kind == "npc" else picked).extend(points(kind, e))
        # dropped by creatures (3) or picked up from an object or bought (4), by where most of it comes from
        kind = 4 if len(picked) > len(dropped) else 3
        for q in quests:
            out.setdefault(q, (kind, name, dropped + picked))
    for qid, (oid, name) in objects.items():
        out.setdefault(qid, (2, name, points("object", oid)))
    log(f"  {sum(1 for v in out.values() if v[0] == 3)} quests begun by a dropped item, "
        f"{sum(1 for v in out.values() if v[0] == 4)} by an item picked up, "
        f"{sum(1 for v in out.values() if v[0] == 2)} by an object")
    return out


CLUSTER = 150        # yards: the neighbourhood counted when looking for the densest spot
QUEST_ZONE_SHARE = 0.25   # the quest's own zone wins when at least this share of the sources lie there


def starter_place(zones, pts, quest_zone, map_area=None):
    """Where a quest-starting item or object is found: (areaID, x %, y %, world).
    The zone most sources lie in (the quest's own zone when a fair share do),
    and in it the densest spot (user, 2026-09-23: the area where the mobs are,
    not just the zone): the source with the most others within CLUSTER yards,
    moved to the source nearest the middle of that group."""
    located = []
    for m, x, y in pts:
        loc = locate(zones, m, x, y)
        if loc:
            located.append((loc, m, x, y))
    if not located:
        # found only inside an instance: no spot on the world map, but the
        # instance as its zone (the quest is then filed under that dungeon)
        maps = defaultdict(int)
        for m, _, _ in pts:
            maps[m] += 1
        area = (map_area or {}).get(max(maps, key=maps.get), 0) if maps else 0
        return area, 0, 0, (-1, 0, 0)
    count = defaultdict(int)
    for p in located:
        count[p[0][0]["areaID"]] += 1
    zone = max(count, key=count.get)
    if quest_zone and count.get(quest_zone, 0) >= QUEST_ZONE_SHARE * len(located):
        zone = quest_zone
    pool = [p for p in located if p[0][0]["areaID"] == zone]
    pool = list({(p[1], round(p[2]), round(p[3])): p for p in pool}.values())   # one per spawn spot

    def near(a):
        return [b for b in pool if b[1] == a[1] and math.hypot(b[2] - a[2], b[3] - a[3]) <= CLUSTER]
    group = max((near(a) for a in pool), key=len)
    cx = sum(p[2] for p in group) / len(group)
    cy = sum(p[3] for p in group) / len(group)
    best = min(group, key=lambda p: math.hypot(p[2] - cx, p[3] - cy))
    (z, px, py), m0, x0, y0 = best
    return zone, px, py, (m0, round(x0, 1), round(y0, 1))


# ---------------------------------------------------------------------------
# Quest chains
# ---------------------------------------------------------------------------

def build_chains(sql, listing):
    """Group quests into chains: cmangos previous / next links for vanilla,
    Wowhead series tables for Forever. Returns {questID: chainID}, {chainID: name}."""
    parent = {}

    def find(a):
        while parent.get(a, a) != a:
            parent[a] = parent.get(parent[a], parent[a])
            a = parent[a]
        return a

    def union(a, b):
        ra, rb = find(a), find(b)
        if ra != rb:
            parent[rb] = ra

    prev_of = {}
    # Only hard prerequisites link vanilla quests: PrevQuestId means the
    # quest cannot be taken before the other one is done. NextQuestId is just
    # the follow-up offered afterwards and would merge whole zones into one.
    for r in sql_rows(sql, "quest_template"):
        qid = int(r["entry"])
        other = abs(int(r.get("PrevQuestId") or 0))
        if other and other != qid and other in listing and qid in listing:
            union(qid, other)
            prev_of[qid] = other
    for f in glob.glob(os.path.join(WOWHEAD, "quest_*.html")):
        page = open(f, encoding="utf-8").read()
        m = re.search(r'<table class="series">(.*?)</table>', page, re.S)
        if not m:
            continue
        ids = [int(x) for x in re.findall(r"quest=(\d+)", m.group(1))]
        ids = [i for i in ids if i in listing]
        for a, b in zip(ids, ids[1:]):
            union(a, b)
            prev_of.setdefault(b, a)
    groups = defaultdict(list)
    for qid in list(parent) + [q for q in prev_of]:
        groups[find(qid)].append(qid)
    chain_of, names = {}, {}
    next_id = 1
    for root, members in groups.items():
        members = sorted(set(members))
        if len(members) < 2:
            continue
        starts = [q for q in members if q not in prev_of or prev_of[q] not in members]
        first = min(starts or members, key=lambda q: ((listing[q].get("level") or 0), q))
        names[next_id] = listing[first]["name"]
        for q in members:
            chain_of[q] = next_id
        next_id += 1
    log(f"  {len(names)} quest chains covering {len(chain_of)} quests")
    # Previous quest inside the chain, for step numbers and "next step" hints.
    prev_in_chain = {q: p for q, p in prev_of.items() if chain_of.get(q) and chain_of.get(p) == chain_of[q]}
    return chain_of, names, prev_in_chain, prev_of


# ---------------------------------------------------------------------------
# What the game asks before it offers a quest
# ---------------------------------------------------------------------------

ALLIANCE_RACES = 1 | 4 | 8 | 64      # Human, Dwarf, Night Elf, Gnome (RequiredRaces bits)
HORDE_RACES = 2 | 16 | 32 | 128      # Orc, Undead, Tauren, Troll
ALL_CLASSES = sum(CLASSES)           # every class's RequiredClasses bit (warrior .. druid)


def build_needs(sql, listing, series_prev, classic_ids):
    """The checks the server makes before a quest giver offers a quest (cmangos' Player::CanTakeQuest),
    for the Quest List to mark only what can be picked up now (user, 2026-10-05: "the quest list is
    showing me quests on the map that i can pick up, but when i go there there are no quests").
    A Classic quest: classic-db's quest_template. A quest of Forever's own: the quest before it in
    Wowhead's series. Only quests the listing has are named (a quest Forever dropped can never be done,
    so it never holds another back)."""
    qt = {int(r["entry"]): r for r in sql_rows(sql, "quest_template")}
    conditions = {int(r["condition_entry"]): r for r in sql_rows(sql, "conditions")}

    def num(r, key):
        return int(r.get(key) or 0)

    groups = defaultdict(list)          # exclusive group -> its quests
    for qid, r in qt.items():
        if num(r, "ExclusiveGroup"):
            groups[num(r, "ExclusiveGroup")].append(qid)
    # The quests before a quest, as cmangos lists them (ObjectMgr::LoadQuests): its PrevQuestId, and every
    # quest whose NextQuestId names it; negative: that quest in the log rather than done.
    prevs = defaultdict(list)
    for qid, r in qt.items():
        if num(r, "PrevQuestId"):
            prevs[qid].append(num(r, "PrevQuestId"))
    for qid, r in qt.items():
        n = num(r, "NextQuestId")
        if n and abs(n) in qt:
            prevs[abs(n)].append(-qid if n < 0 else qid)
    after, races, skills, reps, max_level, breadcrumbs, exclusive = {}, {}, {}, {}, {}, {}, []
    classes, next_chain, crumbs_to, cond = {}, {}, {}, {}
    for qid in sorted(listing):
        r = qt.get(qid) if qid in classic_ids else None
        if r is None:
            p = series_prev.get(qid)
            if p and p in listing:
                after[qid] = [p]
            continue
        # Any one of these lets the quest be offered (Player::SatisfyQuestPreviousQuest): a quest done (in the log
        # when negative), or, when that quest is in a negative exclusive group, every quest of the group.
        alts = []
        for p in prevs.get(qid, []):
            sign, pid = (-1 if p < 0 else 1), abs(p)
            g = num(qt[pid], "ExclusiveGroup") if pid in qt else 0
            if g < 0:
                alt = sorted(sign * m for m in groups[g] if m in listing)
                if len(alt) == 1:
                    alt = alt[0]
                elif not alt:
                    continue
            elif pid in listing:
                alt = sign * pid
            else:
                continue
            if alt not in alts:
                alts.append(alt)
        if alts:
            after[qid] = alts
        mask = num(r, "RequiredRaces")
        if mask and (mask & ALLIANCE_RACES) != ALLIANCE_RACES and (mask & HORDE_RACES) != HORDE_RACES:
            races[qid] = mask
        if num(r, "RequiredSkill"):
            skills[qid] = (num(r, "RequiredSkill"), num(r, "RequiredSkillValue"))
        if num(r, "RequiredMinRepFaction") or num(r, "RequiredMaxRepFaction"):
            reps[qid] = (num(r, "RequiredMinRepFaction"), num(r, "RequiredMinRepValue"),
                         num(r, "RequiredMaxRepFaction"), num(r, "RequiredMaxRepValue"))
        if 0 < num(r, "MaxLevel") < 255:
            max_level[qid] = num(r, "MaxLevel")
        b = num(r, "BreadcrumbForQuestId")
        if b and b in listing:
            breadcrumbs[qid] = b
            # (0.19.5) the quest it leads to is not offered while it is in the log
            crumbs_to.setdefault(b, []).append(qid)
        # (0.19.5; user, 2026-10-06: "only the ones i can pick up") the class (Wowhead's listing leaves it out for the
        # class books and many trainer quests), the next quest of the chain taken or done (Player::SatisfyQuestNextChain)
        # and the quest's RequiredCondition (the conditions table)
        mask = num(r, "RequiredClasses") & ALL_CLASSES
        if mask and mask != ALL_CLASSES:
            classes[qid] = mask
        n = num(r, "NextQuestInChain")
        if n and n != qid and n in listing:
            next_chain[qid] = n
        if num(r, "RequiredCondition"):
            t = condition_tree(conditions, num(r, "RequiredCondition"))
            if t != [0]:
                cond[qid] = t
    # One of these taken or done, the rest are no longer offered (Player::SatisfyQuestExclusiveGroup)
    for g, members in sorted(groups.items()):
        members = sorted(m for m in members if m in listing)
        if g > 0 and len(members) > 1:
            exclusive.append(members)
    log(f"  needs: {len(after)} after another quest, {len(races)} race, {len(skills)} skill, {len(reps)} reputation, "
        f"{len(max_level)} max level, {len(breadcrumbs)} breadcrumbs, {len(exclusive)} exclusive groups, "
        f"{len(classes)} class, {len(next_chain)} next in chain, {len(crumbs_to)} led to by breadcrumbs, "
        f"{len(cond)} conditions")
    return {"after": after, "races": races, "skills": skills, "reps": reps, "maxLevel": max_level,
            "breadcrumbs": breadcrumbs, "exclusive": exclusive, "classes": classes, "nextChain": next_chain,
            "crumbsTo": crumbs_to, "cond": cond}


# A quest's RequiredCondition as a tree (0.19.5), the server's own conditions (cmangos ConditionMgr; classic-db's
# `conditions`: type, value1-4, flags bit 1 = reversed): {"and", ...} / {"or", ...} / {"not", x}, and the leaves the
# client can check: {8, quest, rev} rewarded, {9, quest, rev} taken, {19, quest} available, {23, item, count, rev} items
# (the bank too: rev = fewer than), {1, spell, rev} the player's aura. {0}: cannot tell (a place the giver stands in, an
# instance script, the war effort's supplies): never hides a quest.
def condition_tree(conditions, cid, depth=0):
    c = conditions.get(cid)
    if c is None or depth > 8:
        return [0]

    def num(key):
        return int(c.get(key) or 0)
    t, rev = num("type"), num("flags") & 1
    if t in (-1, -2):
        parts = [condition_tree(conditions, num(k), depth + 1) for k in ("value1", "value2", "value3", "value4") if num(k)]
        node = ["and" if t == -1 else "or"] + parts
        if all(p == [0] for p in parts):
            node = [0]
    elif t == -3:
        inner = condition_tree(conditions, num("value1"), depth + 1)
        node = [0] if inner == [0] else ["not", inner]
    elif t in (8, 9, 1):
        node = [t, num("value1"), rev]
    elif t == 19:
        node = [19, num("value1")]
    elif t == 23:
        node = [23, num("value1"), num("value2"), rev]
    else:
        node = [0]
    if rev and t in (-1, -2) and node != [0]:
        node = ["not", node]
    return node


def lua_tree(t):
    if t[0] in ("and", "or", "not"):
        return '{"' + t[0] + '",' + ",".join(lua_tree(x) for x in t[1:]) + "}"
    return "{" + ",".join(str(x) for x in t) + "}"


def lua_after(alts):
    """An `after` entry: a lone quest as its number, else the list of alternatives (a list in it: all of them)."""
    def one(a):
        return "{" + ",".join(str(x) for x in a) + "}" if isinstance(a, list) else str(a)
    if len(alts) == 1 and not isinstance(alts[0], list):
        return str(alts[0])
    return "{" + ",".join(one(a) for a in alts) + "}"


# ---------------------------------------------------------------------------
# Output
# ---------------------------------------------------------------------------
# ---------------------------------------------------------------------------
# Instance entrances and transports (map pins)
# ---------------------------------------------------------------------------

# areatrigger_teleport rows whose target is the outside world are the exits of
# an instance: their target position IS the entrance. Skip the odd ones.
SKIP_ENTRANCE = ("back door", "after ", "fall", "instance end")

# Forever's new instances: classic-db has no trigger for their doors. Each is the instance portal the client's own
# world files place (in the terrain, or in a building's doodads: the tiles WoWSim 0.9's ground build keeps,
# 2026-10-20), but the Hall of Thanes, whose door has no portal in the files (Warcraft Tavern's 43.5, 52.0 on
# Ironforge's map), and the Excavation Site, whose portal is the server's (where a player stood at it). A door only
# one side uses names it (1 Alliance, 2 Horde); 0 both.
#   (instance map, its name when the client has no map row for it, continent, world x, world y, side)
FOREVER_ENTRANCES = [
    (2959, None, 0, 376.9, 524.8, 2),  # City of Dalaran: the Horde's gate outside the north-west wall
    (2959, None, 0, 224.2, 176.4, 1),  # City of Dalaran: the Alliance's way in through the sewers
    # Excavation Site: Wetlands: its portal is the server's, at the dwarves' dig camp east of Whelgar's Excavation
    # Site (2.1.23; players, 2026-11-08: "excavation site entrance is at the wrong location" -- where one stood at the
    # portal, read off their map against the camp's tents and wagons). The instance portal model the world files
    # place at -4169.8, -1400.8 (up in the mountains towards Dun Morogh) is an old one that leads nowhere.
    (2998, None, 0, -3701.8, -2385.6, 0),
    (2999, None, 0, 1804.2, 175.0, 0),  # Ruins of Lordaeron, in the ruins above Undercity
    # The Hall of Thanes (2.1.54; the user, 2026-11-15, its door learned by walking in at Ironforge 27.9, 47.8 -- "Where I
    # walked in" -- not Warcraft Tavern's 43.5, 52.0 by the throne room: the client places no portal for it)
    (3065, None, 0, -4821.4, -934.3, 0),
    (0, "The Drowned City", 0, -12354.2, 852.7, 0),  # under the Vile Reef by Gillijim's Isle (no map row yet)
    # the portal at the titan overlook in the Shaper's Terrace's own area, north of Un'Goro (no map row yet; a green
    # portal stands 350 yd north-west of it, an older one under Marshal's Refuge)
    (0, "The Shaper's Terrace", 1, -5924.0, -970.1, 0),
    # Krol'dok Stronghold (2.1.40; a player, 2026-11-10: "Krol'Dok Stronghold Dungeon location is here", an arrow on
    # their map): the cave at the foot of the stream west of the fortress's gate, in the Riverglades. The cave
    # tunnel building placed there (md_cavetunnel01, at -7691.1, -3706.7, turned 356) carries an instance portal in
    # its doodad set "set_Instance", which the placement does not show; this is that portal (its building's turn by
    # the same convention, which puts Scarlet Monastery's two building portals within 4 yd of their doors), 10 yd
    # from the player's arrow. The newer client's map row (3039) is past this tool's Map table: its name is given.
    (3039, "Krol'dok Stronghold", 0, -7647.2, -3711.4, 0),
]

# Zeppelin towers stand outside the city bounds; name them by hand.
DOCK_LABELS = [(1, 1340.0, -4645.0, "Orgrimmar", 250.0), (0, 2062.0, 260.0, "Undercity", 250.0),
               (1, 8533.7, 1025.1, "Rut'theran Village", 300.0), (1, -4347.8, 2444.4, "the Forgotten Coast", 300.0),
               # Forever's routes (positions from the 1.60 path table)
               (0, -1103.0, -555.0, "Southshore", 300.0), (1, -6933.0, -4951.0, "Steamwheedle Port", 300.0),
               (0, -8232.0, -5801.0, "Powderfuse Port", 300.0), (2991, 1848.0, 569.0, "Zephras Isle", 400.0),
               (2991, 1953.0, 1019.0, "Zephras Isle", 400.0)]
ZEPPELIN_TOWERS = {"Orgrimmar", "Undercity", "Grom'gol Base Camp"}
# (2.1.0, qu-03; the user, 2026-10-31: Zephras Isle's "boats" relabelled as airships) a transport whose path flies --
# its nodes' middle height above this many yards; a boat's path lies on the sea (0), a zeppelin's flies (72 to 150
# yards), Zephras Isle's from the Dalaran skydock and Mulgore (640 to 710) -- is an aircraft: a zeppelin where it docks
# at a zeppelin tower, else an airship (kind 5, both factions)
FLY_Z = 20.0
TRANSPORT_WORD = {1: "Boat", 2: "Zeppelin", 5: "Airship"}


def transport_flies(path_nodes):
    """whether a transport's path flies: the middle height of its nodes over FLY_Z yards"""
    zs = sorted(float(n["Loc_2"]) for n in path_nodes)
    return bool(zs) and zs[len(zs) // 2] > FLY_Z


TRANSPORT_DOCK = 100.0   # yards: stops of a transport path this near are one dock (a path's wrap splits one's wait)


def transport_cycles(sql):
    """the transports cmangos has: {taxi path id: seconds a cycle} (transports.period, gameobject_template's data0)"""
    period = {int(r["entry"]): int(r["period"]) / 1000.0 for r in sql_rows(sql, "transports")}
    return {int(r["data0"]): period[int(r["entry"])] for r in sql_rows(sql, "gameobject_template")
            if str(r.get("type")) == "15" and int(r["entry"]) in period}


def transport_docks(path_nodes):
    """a transport path's docks in its order: [(cont, x, y, seconds stopped there)] (the stops this near one another
    one dock), and the yards it moves from each dock to the next (within one map, no jump: a teleport node)"""
    ns = sorted(path_nodes, key=lambda n: int(n["NodeIndex"]))
    pts = [(int(n["ContinentID"]), float(n["Loc_0"]), float(n["Loc_1"]), int(n["Flags"] or 0), int(n["Delay"] or 0))
           for n in ns]
    docks = []

    def dock_of(p):
        for i, d in enumerate(docks):
            if d[0] == p[0] and math.hypot(d[1] - p[1], d[2] - p[2]) < TRANSPORT_DOCK:
                return i
        return None
    for p in pts:
        if p[4] > 0:
            i = dock_of(p)
            if i is None:
                docks.append([p[0], p[1], p[2], p[4]])
            else:
                docks[i][3] += p[4]
    n = len(pts)
    first = next((k for k, p in enumerate(pts) if p[4] > 0), None)
    legs = [0.0] * len(docks)
    if first is None:
        return [tuple(d) for d in docks], legs
    cur, acc = dock_of(pts[first]), 0.0
    for step in range(n):
        a, b = pts[(first + step) % n], pts[(first + step + 1) % n]
        if a[0] == b[0] and not (b[3] & 1):
            acc += math.hypot(b[1] - a[1], b[2] - a[2])
        if b[4] > 0:
            d = dock_of(b)
            if d != cur:
                legs[cur] += acc
                cur, acc = d, 0.0
    legs[cur] += acc
    return [tuple(d) for d in docks], legs


def transport_seconds(path_nodes, cycle, pace):
    """seconds from walking up to each dock at any moment to stepping off at the next one, the wait included:
    [seconds a dock] -- a cycle of `cycle` seconds (cmangos'; else the docks' waits and the path's yards at `pace`),
    the ship in the dock for its wait once a cycle, the ride the cycle's moving time by the leg's share of its yards"""
    docks, legs = transport_docks(path_nodes)
    waits = sum(d[3] for d in docks)
    moving_yards = sum(legs)
    cycle = cycle or waits + moving_yards / pace
    moving = max(0.0, cycle - waits)
    out = []
    for d, leg in zip(docks, legs):
        stop = d[3]
        ride = moving * leg / max(1.0, moving_yards)
        p = stop / cycle
        out.append(round(p * stop / 2 + (1 - p) * ((cycle - stop) / 2 + stop) + ride))
    return out


def transport_pace(nodes, cycles):
    """the known transports' moving pace, yards a second (the median: a path whose jumps carry no teleport flag runs
    far off it)"""
    paces = []
    for pid, cycle in cycles.items():
        docks, legs = transport_docks(nodes.get(pid, []))
        moving = cycle - sum(d[3] for d in docks)
        if len(docks) >= 2 and moving > 0:
            paces.append(sum(legs) / moving)
    paces.sort()
    return paces[len(paces) // 2] if paces else 23.0


# (2.1.0, qu-01: the map's trails, MelloUI_Map/MapTrails.lua -- the user's pick of BuildData/output/qu01_map_sketch)
# each boat's and zeppelin's course to its next dock, and where it has none on one map the side its arc over the sea
# bends to
COURSE_JUMP = 2000.0   # yards: two nodes of a path this far apart are a jump (the transport is carried there unseen)
ARC_BULGE = 0.12       # the map's arc from dock to dock: its middle this share of its length aside (MapTrails' BULGE)
ARC_POINTS = 64        # ... drawn in this many stretches; the land under it counted past ARC_END of them at each end
ARC_END = 6
LAND_LEVEL = 110       # a continent's outline mask (MelloUI_Map/Media/Outlines) over this is land
OUTLINES = os.path.join(HERE, "..", "MelloUI_Map", "Media", "Outlines")
MAP_DATA = os.path.join(HERE, "..", "MelloUI_Map", "MapData.lua")   # (qu-03) MapData.isles, Tools/build_map_data.py
WORLD_UI, WORLD_W, WORLD_H = 947, 1002, 668   # Azeroth's world map and its art's size (the map's world units)


def transport_course(path_nodes, here, there):
    """the way a transport goes from its dock `here` (cont, x, y) toward its next dock `there`: its path's nodes from
    the last one it waits at in this dock, in the path's order, while they stay on this dock's map with no jump (a
    teleport node, or a step past COURSE_JUMP yards), up to the first one it waits at in the next dock. Returns
    ([x, y, ...] world yards of this dock's map, whether it reaches the next dock): the whole way, else the way out of
    the harbour; ([], False) when the path never waits here"""
    ns = sorted(path_nodes, key=lambda n: int(n["NodeIndex"]))
    pts = [(int(n["ContinentID"]), float(n["Loc_0"]), float(n["Loc_1"]), int(n["Flags"] or 0), int(n["Delay"] or 0))
           for n in ns]
    n = len(pts)

    def waits_at(p, d):
        return p[4] > 0 and p[0] == d[0] and math.hypot(p[1] - d[1], p[2] - d[2]) < TRANSPORT_DOCK
    # (the dock's last waiting node: a path's wrap may split one wait in two -- the one the next node leaves)
    start = next((i for i in range(n) if waits_at(pts[i], here) and not waits_at(pts[(i + 1) % n], here)), None)
    if start is None:
        return [], False
    out = [round(pts[start][1], 1), round(pts[start][2], 1)]
    prev = pts[start]
    for step in range(1, n):
        p = pts[(start + step) % n]
        if p[0] != here[0] or p[3] & 1 or math.hypot(p[1] - prev[1], p[2] - prev[2]) > COURSE_JUMP:
            return out, False
        out += [round(p[1], 1), round(p[2], 1)]
        if waits_at(p, there):
            return out, True
        prev = p
    return out, False


_land = {}


def world_land():
    """(the land test) both continents' land on Azeroth's world map, as MelloUI's map draws it: each continent's outline
    mask (MelloUI_Map/Media/Outlines/<uiMapID>.tga, Tools/build_map_data.py) laid where the client places the
    continent on 947 (carried through one of its zones when the tables give the continent no place there: the map's
    own ViaChild); and the world yards -> 947 placing of each world map"""
    if _land:
        return _land
    from PIL import Image, ImageChops
    assign = defaultdict(list)
    for r in db2("UiMapAssignment"):
        assign[int(r["UiMapID"])].append(r)
    uimaps = {int(r["ID"]): r for r in db2("UiMap")}

    def region(a):
        return float(a["Region_0"]), float(a["Region_1"]), float(a["Region_3"]), float(a["Region_4"])

    def to_ui(a, wx, wy):
        x0, y0, x1, y1 = region(a)
        u0, v0, u1, v1 = float(a["UiMin_0"]), float(a["UiMin_1"]), float(a["UiMax_0"]), float(a["UiMax_1"])
        return u0 + (y1 - wy) / (y1 - y0) * (u1 - u0), v0 + (x1 - wx) / (x1 - x0) * (v1 - v0)

    def rect_on(child, top):
        own = [a for a in assign.get(child, []) if a["OrderIndex"] == "0"] or assign.get(child, [])
        if not own:
            return None
        a = own[0]
        x0, y0, x1, y1 = region(a)
        for t in assign.get(top, []):
            if t["MapID"] == a["MapID"]:
                tx0, ty0, tx1, ty1 = region(t)
                if tx0 <= x0 and x1 <= tx1 and ty0 <= y0 and y1 <= ty1:
                    ua, va = to_ui(t, x1, y1)
                    ub, vb = to_ui(t, x0, y0)
                    return min(ua, ub), max(ua, ub), min(va, vb), max(va, vb)
        return None

    def placed(cont_ui):
        r = rect_on(cont_ui, WORLD_UI)
        if r:
            return r
        for zid in sorted(i for i, u in uimaps.items() if u["ParentUiMapID"] == str(cont_ui) and u["Type"] == "3"):
            a, w = rect_on(zid, cont_ui), rect_on(zid, WORLD_UI)
            if a and w:
                sx, sy = (w[1] - w[0]) / (a[1] - a[0]), (w[3] - w[2]) / (a[3] - a[2])
                x0, y0 = w[0] - a[0] * sx, w[2] - a[2] * sy
                return x0, x0 + sx, y0, y0 + sy
        return None
    land = Image.new("L", (WORLD_W, WORLD_H), 0)
    for name in sorted(os.listdir(OUTLINES)):
        cont_ui = int(name[:-4]) if name[:-4].isdigit() else None
        if cont_ui is None or uimaps.get(cont_ui, {}).get("Type") != "2":
            continue
        r = placed(cont_ui)
        if not r:
            continue
        m = Image.open(os.path.join(OUTLINES, name)).getchannel("A")
        w, h = int(round((r[1] - r[0]) * WORLD_W)), int(round((r[3] - r[2]) * WORLD_H))
        tmp = Image.new("L", (WORLD_W, WORLD_H), 0)
        tmp.paste(m.resize((w, h), Image.BILINEAR), (int(round(r[0] * WORLD_W)), int(round(r[2] * WORLD_H))))
        land = ImageChops.lighter(land, tmp)
    _land["img"] = land
    _land["on947"] = {a["MapID"]: a for a in assign.get(WORLD_UI, [])}
    # (2.1.0, qu-03: Zephras Isle on the map) a zone the client places on no continent of the world lies where
    # MelloUI's map lays it (MapData.isles: x0, x1, y0, y1 on 947): its own assignment, its world map's yards, carried
    # onto that rectangle -- so its docks have a place and its ways an arc's side like every other
    text = open(MAP_DATA, encoding="utf-8").read() if os.path.isfile(MAP_DATA) else ""
    block = re.search(r"\n\tisles = \{\n(.*?)\n\t\},", text, re.S)
    for m in re.finditer(r"\[(\d+)\] = \{ ([-0-9.]+), ([-0-9.]+), ([-0-9.]+), ([-0-9.]+)", block.group(1) if block else ""):
        own = [a for a in assign.get(int(m.group(1)), []) if a["OrderIndex"] == "0"]
        if own and own[0]["MapID"] not in _land["on947"]:
            row = dict(own[0])
            row.update(UiMin_0=m.group(2), UiMax_0=m.group(3), UiMin_1=m.group(4), UiMax_1=m.group(5))
            _land["on947"][row["MapID"]] = row
    _land["to_ui"] = to_ui
    return _land


def arc_side(here, there):
    """the side (1 or -1: the arc's middle at + or - the left normal of here -> there, y down) of the map's arc over
    the sea from dock to dock, the one with less land under it (1 when even)"""
    L = world_land()
    pa, pb = L["on947"].get(str(here[0])), L["on947"].get(str(there[0]))
    if not (pa and pb):
        return 0   # (a dock on a map the world map does not show: no arc)
    ax, ay = L["to_ui"](pa, here[1], here[2])
    bx, by = L["to_ui"](pb, there[1], there[2])
    ax, ay, bx, by = ax * WORLD_W, ay * WORLD_H, bx * WORLD_W, by * WORLD_H
    dx, dy = bx - ax, by - ay
    d = math.hypot(dx, dy)
    if d <= 0:
        return 1
    nx, ny = -dy / d, dx / d
    img = L["img"]
    best = None
    for s in (1, -1):
        cx, cy = (ax + bx) / 2 + s * nx * d * ARC_BULGE, (ay + by) / 2 + s * ny * d * ARC_BULGE
        land = 0
        for i in range(ARC_END, ARC_POINTS + 1 - ARC_END):
            t = i / ARC_POINTS
            x = (1 - t) ** 2 * ax + 2 * (1 - t) * t * cx + t * t * bx
            y = (1 - t) ** 2 * ay + 2 * (1 - t) * t * cy + t * t * by
            px, py = int(x), int(y)
            if 0 <= px < WORLD_W and 0 <= py < WORLD_H and img.getpixel((px, py)) > LAND_LEVEL:
                land += 1
        if best is None or land < best[0]:
            best = (land, s)
    return best[1]


def add_entrance(entrances, zones, used_dungeons, area_of_map, dungeon_by_name, inst, name, cont, wx, wy, kind, side,
                 own_area=None):
    """One door: its dungeon (the map's area, else its name), a build-time zone guess, its side (0 both).
    (2.1.40) An instance Wowhead's cached list lacks (Krol'dok Stronghold, newer than the page) becomes a dungeon
    by its door, under the client's own area for the instance map, when that area bears the door's name."""
    did = area_of_map.get(inst, 0)
    if did not in used_dungeons:
        key = re.sub(r"^the ", "", name.lower())
        did = dungeon_by_name.get(key, 0)
        area = (own_area or {}).get(inst)
        if not did and area and re.sub(r"^the ", "", area[1].lower()) == key:
            did = area[0]
            used_dungeons[did] = area[1]
            dungeon_by_name[key] = did
    loc = locate(zones, cont, wx, wy)
    entrances.append((did, name, cont, round(wx, 1), round(wy, 1),
                      loc[0]["areaID"] if loc else 0, loc[1] if loc else 0, loc[2] if loc else 0, kind, side))


def build_map_points(sql, zones, used_dungeons, raids):
    """Entrances of dungeons / raids and boat / zeppelin docks, with world
    coordinates (resolved on the client) and a build-time zone guess."""
    import csv
    maps = {int(r["ID"]): r for r in db2("Map")}
    trig = {int(r["ID"]): r for r in db2("AreaTrigger")}
    area_of_map = {}
    for mid, m in maps.items():
        if int(m.get("AreaTableID") or 0):
            area_of_map[mid] = int(m["AreaTableID"])
    # (the area table may be newer than the map table: each map's first top-level area, for a door's dungeon)
    own_area = {}
    for r in db2("AreaTable"):
        cont, parent = int(r.get("ContinentID") or -1), int(r.get("ParentAreaID") or 0)
        if cont in maps and parent == 0 and cont not in area_of_map:
            area_of_map[cont] = int(r["ID"])
        if parent == 0:
            own_area.setdefault(cont, (int(r["ID"]), r["AreaName_lang"]))
    dungeon_by_name = {re.sub(r"^the ", "", name.lower()): did for did, name in used_dungeons.items()}

    entrances, seen = [], set()
    for r in sql_rows(sql, "areatrigger_teleport"):
        t = trig.get(int(r["id"]))
        if not t:
            continue
        low = r["name"].lower()
        if any(k in low for k in SKIP_ENTRANCE):
            continue
        if r["target_map"] in ("0", "1"):
            # An exit: its target stands outside, at the entrance.
            inst = int(t["ContinentID"])
            cont, wx, wy = int(r["target_map"]), float(r["target_position_x"]), float(r["target_position_y"])
        elif t["ContinentID"] in ("0", "1"):
            # An entering trigger: the trigger itself stands outside.
            inst = int(r["target_map"])
            cont, wx, wy = int(t["ContinentID"]), float(t["Pos_0"]), float(t["Pos_1"])
        else:
            continue
        m = maps.get(inst)
        if not m or m["InstanceType"] not in ("1", "2") or m["MapName_lang"].startswith("<"):
            continue
        key = (inst, round(wx / 60), round(wy / 60))
        if key in seen:
            continue
        seen.add(key)
        add_entrance(entrances, zones, used_dungeons, area_of_map, dungeon_by_name, inst, m["MapName_lang"],
                     cont, wx, wy, 2 if m["InstanceType"] == "2" else 1, 0)
    for inst, name, cont, wx, wy, side in FOREVER_ENTRANCES:
        m = maps.get(inst)
        add_entrance(entrances, zones, used_dungeons, area_of_map, dungeon_by_name, inst, name or m["MapName_lang"],
                     cont, wx, wy, 2 if m and m["InstanceType"] == "2" else 1, side, own_area)
    entrances.sort(key=lambda e: (e[1], e[2], e[3]))
    log(f"  {len(entrances)} instance entrances ({sum(1 for e in entrances if e[0] == 0)} without a Wowhead instance id)")

    nodes = defaultdict(list)
    for r in db2("TaxiPathNode"):
        nodes[int(r["PathID"])].append(r)
    pois = []
    for r in db2("AreaPOI"):
        # (a town, never a marker of Forever's own with no flags: a crafting shop in Dalaran named the Zephras Isle
        # boat's dock "First to Your Aid", 2026-10-13)
        if r["ContinentID"] in ("0", "1") and int(r.get("Flags") or 0):
            pois.append((r["Name_lang"], int(r["ContinentID"]), float(r["Pos_0"]), float(r["Pos_1"])))

    def dock_name(cont, x, y, loc):
        for c, px, py, name, radius in DOCK_LABELS:
            if c == cont and math.hypot(px - x, py - y) < radius:
                return name
        best, bd = None, 900.0
        for name, c, px, py in pois:
            if c == cont:
                d = math.hypot(px - x, py - y)
                if d < bd:
                    best, bd = name, d
        return best or (loc[0]["name"] if loc else "the other shore")

    def stops_of(path_id):
        """Docks of a transport path: its nodes with a wait, in order, merged when repeated."""
        out = []
        for n in sorted(nodes.get(path_id, []), key=lambda n: int(n["NodeIndex"])):
            if int(n["Delay"]) <= 0:
                continue
            cont, x, y = int(n["ContinentID"]), float(n["Loc_0"]), float(n["Loc_1"])
            if any(d[0] == cont and math.hypot(d[1] - x, d[2] - y) < 100 for d in out):
                continue
            out.append((cont, x, y))
        return out

    # Stop sequences, with a hint whether the vehicle is a zeppelin.
    routes = []
    forever_paths = db2.used.get("TaxiPathNode") == FOREVER
    if forever_paths:
        node_names = {int(r["ID"]): r["Name_lang"] for r in db2("TaxiNodes")}
        for r in db2("TaxiPath"):
            stops = stops_of(int(r["ID"]))
            if len(stops) >= 2:
                hint = (node_names.get(int(r["FromTaxiNode"]), "") + " " + node_names.get(int(r["ToTaxiNode"]), "")).lower()
                routes.append((stops, "zepp" in hint, int(r["ID"])))
    else:
        for r in sql_rows(sql, "gameobject_template"):
            if str(r.get("type")) != "15" or "naxx" in r["name"].lower():
                continue
            stops = stops_of(int(r["data0"]))
            if len(stops) != 2:
                log(f"  transport {r['name']}: {len(stops)} docks, skipped")
                continue
            routes.append((stops, "zeppelin" in r["name"].lower(), int(r["data0"])))

    def same_dock(a, b):
        return a[0] == b[0] and math.hypot(a[1] - b[1], a[2] - b[2]) < 100

    longer = [stops for stops, _, _ in routes if len(stops) >= 3]
    routes = [(stops, hint, pid) for stops, hint, pid in routes
              if not (len(stops) == 2 and any(all(any(same_dock(st, d) for d in big) for st in stops) for big in longer))]

    # (2026-10-20, the route bench) each dock's expected seconds to the next: Route priced every boat and zeppelin at
    # 90 s, the wait and the ride; they are 150 to 320 (a cycle of 5 to 6 minutes, a minute in each dock)
    cycles = transport_cycles(sql)
    pace = transport_pace(nodes, cycles)
    log(f"  transports: {len(cycles)} cycles from cmangos, the rest at {pace:.1f} yd/s")
    transports = []
    pair_side = {}   # (2.1.0) (here, there) -> the arc's side: a dock pair's two rows bend one way
    for stops, zeppelin_hint, pid in routes:
        secs = transport_seconds(nodes.get(pid, []), cycles.get(pid), pace)
        docks, _ = transport_docks(nodes.get(pid, []))
        labels = []
        for cont, x, y in stops:
            loc = locate(zones, cont, x, y)
            labels.append((dock_name(cont, x, y, loc), loc))
        if any(l[0] in ZEPPELIN_TOWERS for l in labels):
            kind = 2
        else:
            kind = 5 if transport_flies(nodes.get(pid, [])) else 1   # (qu-03) a path that flies: an airship
        if kind == 2:
            faction = 2
        elif forever_paths or any(l[0] in ("Booty Bay", "Ratchet") for l in labels):
            faction = 0   # Forever opened the boats to both factions
        else:
            faction = 1
        count = len(stops)
        for i, (cont, x, y) in enumerate(stops):
            # A boat on a loop goes on to the next stop; with three stops say so.
            if count == 2:
                nxt = 1 - i
            else:
                nxt = (i + 1) % count
            here, loc = labels[i]
            dest = labels[nxt][0]
            label = TRANSPORT_WORD[kind] + " to " + dest
            if count >= 3:
                label += ", then " + labels[(nxt + 1) % count][0]
            other = stops[nxt]
            # (its dock in the path's own order: transport_docks merges as stops_of does)
            k = next((j for j, d in enumerate(docks) if d[0] == cont and math.hypot(d[1] - x, d[2] - y) < TRANSPORT_DOCK), None)
            # (2.1.0) its course to the next dock (or its way out of the harbour) and, with no whole course, the side
            # its arc over the sea bends to: the other row of the pair the same arc
            course, whole = transport_course(nodes.get(pid, []), (cont, x, y), other)
            side = 0
            if not whole:
                key = ((cont, round(x, 1), round(y, 1)), (other[0], round(other[1], 1), round(other[2], 1)))
                if key[::-1] in pair_side:
                    side = -pair_side[key[::-1]]
                else:
                    side = arc_side((cont, round(x, 1), round(y, 1)), (other[0], round(other[1], 1), round(other[2], 1)))
                pair_side[key] = side
            transports.append((kind, faction, label, here,
                               cont, round(x, 1), round(y, 1),
                               loc[0]["areaID"] if loc else 0, loc[1] if loc else 0, loc[2] if loc else 0,
                               other[0], round(other[1], 1), round(other[2], 1), secs[k] if k is not None else 0,
                               course, side))
    log(f"  {len(transports)} boat / zeppelin docks")
    # (2026-10-03) the portal between Darnassus and Rut'theran Village and the Deeprun Tram between Stormwind and
    # Ironforge: no transport path in the data. Their ends where the road recorder marked them in game (the user's
    # recordings, Tools/roads/recorded.json), both ways, for the Alliance
    for kind, a_name, a, b_name, b in EXTRA_TRANSPORTS:
        for here, (cont, x, y), there, other in ((a_name, a, b_name, b), (b_name, b, a_name, a)):
            loc = locate(zones, cont, x, y)
            label = ("Portal to " if kind == 3 else "Deeprun Tram to ") + there
            transports.append((kind, 1, label, here, cont, x, y,
                               loc[0]["areaID"] if loc else 0, loc[1] if loc else 0, loc[2] if loc else 0,
                               other[0], other[1], other[2], 0))
    log(f"  {len(EXTRA_TRANSPORTS) * 2} portal / tram ends")
    return entrances, transports


def build_taxi():
    """Vanilla flight network: {id: (name, continent, x, y, faction)} and
    [(from, to, seconds)] with the flight time from the path geometry."""
    import csv
    FLIGHT_SPEED = 32.0   # yards per second on a vanilla gryphon
    nodes = {}
    all_names = {}   # every node the node table knows, whatever its flags (Forever re-enabled some)
    for r in db2("TaxiNodes"):
        if r["ContinentID"] in ("0", "1"):
            all_names[int(r["ID"])] = r["Name_lang"]
        flags = int(r["Flags"] or 0) & 3
        if r["ContinentID"] in ("0", "1") and flags:
            faction = 0 if flags == 3 else flags   # 1 Alliance, 2 Horde, 0 both
            nodes[int(r["ID"])] = (r["Name_lang"], int(r["ContinentID"]), round(float(r["Pos_0"]), 1), round(float(r["Pos_1"]), 1), faction)
    lengths = defaultdict(float)
    last = {}
    path_nodes = defaultdict(list)
    for r in sorted(db2("TaxiPathNode"),
                    key=lambda n: (int(n["PathID"]), int(n["NodeIndex"]))):
        pid = int(r["PathID"])
        path_nodes[pid].append(r)
        x, y = float(r["Loc_0"]), float(r["Loc_1"])
        if pid in last and last[pid][0] == r["ContinentID"]:
            lengths[pid] += math.hypot(x - last[pid][1], y - last[pid][2])
        last[pid] = (r["ContinentID"], x, y)
    # Flight points the node table does not know (Forever's new ones when only
    # the path tables were exported): their position is the path's first or
    # last node; the name comes from a known point within 60 yards, else a
    # placeholder. The client matches them by id anyway.
    ends = {}
    for pid, ns in path_nodes.items():
        ns = sorted(ns, key=lambda n: int(n["NodeIndex"]))
        ends[pid] = (ns[0], ns[-1])
    synthesized = 0
    for r in db2("TaxiPath"):
        pid, a, b = int(r["ID"]), int(r["FromTaxiNode"]), int(r["ToTaxiNode"])
        if pid not in ends:
            continue
        for nid, node in ((a, ends[pid][0]), (b, ends[pid][1])):
            if nid == 0 or nid in nodes or node["ContinentID"] not in ("0", "1"):
                continue
            hint = (all_names.get(nid) or "").lower()
            if "transport" in hint or "generic" in hint or "ferry" in hint or "naxxramas" in hint:
                continue
            cont, x, y = int(node["ContinentID"]), float(node["Loc_0"]), float(node["Loc_1"])
            name = all_names.get(nid)
            for known in nodes.values():
                if name is None and known[1] == cont and math.hypot(known[2] - x, known[3] - y) < 60:
                    name = known[0]
                    break
            nodes[nid] = (name or f"Flight point {nid}", cont, round(x, 1), round(y, 1), 0)
            synthesized += 1
    if synthesized:
        log(f"  {synthesized} flight points placed from path geometry (no TaxiNodes export for {FOREVER})")
    paths, used = [], set()
    for r in db2("TaxiPath"):
        a, b = int(r["FromTaxiNode"]), int(r["ToTaxiNode"])
        stops = sum(1 for n in path_nodes.get(int(r["ID"]), []) if int(n["Delay"]) > 0)
        if a != b and stops < 2 and a in nodes and b in nodes and lengths.get(int(r["ID"]), 0) > 0:
            paths.append((a, b, int(lengths[int(r["ID"])] / FLIGHT_SPEED) + 5))
            used.add(a)
            used.add(b)
    nodes = {i: n for i, n in nodes.items() if i in used}
    log(f"  {len(nodes)} flight points, {len(paths)} flight links")
    return nodes, paths


# ---------------------------------------------------------------------------
# Service NPCs and mailboxes (the Services module's "nearest ..." routing)
# ---------------------------------------------------------------------------

# Vanilla NpcFlags bits.
NPC_FLAGS = {"innkeeper": 128, "banker": 256, "auction": 4096, "repair": 16384, "trainer": 16,
             "stable": 8192}   # (2.1.50, TribalInstincts' request: the stable masters, Services' button for hunters)
DEMON_TRAINER = "demon trainer"   # a vendor by its flags (it sells grimoires): a trainer row by its subname, for warlocks


def build_services(sql, spawns):
    """[(kind, name, subname, side, continent, world x, world y)] for every
    spawned repairer, innkeeper, auctioneer, banker and trainer, plus every
    mailbox. side: 0 both factions, 1 Alliance only, 2 Horde only."""
    import csv
    side_of = faction_sides()
    rows, stats = [], defaultdict(int)
    for r in sql_rows(sql, "creature_template"):
        flags = int(r.get("NpcFlags") or 0)
        kinds = [k for k, bit in NPC_FLAGS.items() if flags & bit]
        if (r.get("SubName") or "").strip().lower() == DEMON_TRAINER and "trainer" not in kinds:
            kinds.append("trainer")
        if not kinds or JUNK.search(r["Name"] or ""):
            continue
        side = side_of.get(int(r.get("Faction") or 0), 0)
        placed = []
        for map_id, wx, wy in spawns.get(("npc", int(r["Entry"])), []):
            if map_id not in (0, 1) or any(p[0] == map_id and math.hypot(p[1] - wx, p[2] - wy) < 50 for p in placed):
                continue
            placed.append((map_id, wx, wy))
            for kind in kinds:
                sub = r.get("SubName") or ""
                if sub.upper() == "NULL":
                    sub = ""
                rows.append((kind, r["Name"], sub, side, map_id, round(wx, 1), round(wy, 1)))
                stats[kind] += 1
    mailboxes = {int(r["entry"]) for r in sql_rows(sql, "gameobject_template") if str(r.get("type")) == "19"}
    for entry in mailboxes:
        for map_id, wx, wy in spawns.get(("object", entry), []):
            if map_id in (0, 1):
                rows.append(("mailbox", "Mailbox", "", 0, map_id, round(wx, 1), round(wy, 1)))
                stats["mailbox"] += 1
    log("  services: " + ", ".join(f"{k} {v}" for k, v in sorted(stats.items())))
    return rows


# The crafting stations: a spell focus object (type 8) by its focus (data0). (kind, yards apart at least)
STATIONS = {1: ("anvil", 40), 3: ("forge", 40), 4: ("cookfire", 80), 883: ("moonwell", 40)}
STATION_NEAR = 40        # yards round a station whose creatures say whose it is
BEAST_OR_CRITTER = (1, 8)


def build_stations(sql, side_of, hostile):
    """[(kind, name, "", side, continent, world x, world y)] for every anvil,
    forge, cooking fire and moonwell of the open world that a player can stand
    at: whose it is by the creatures round it (side as build_services'), one in
    a camp of creatures hostile to both sides left out, and so is one only an
    event puts there. side_of: faction_sides(); hostile: faction_hostile()."""
    grid = defaultdict(list)
    template = {int(r["Entry"]): (int(r["Faction"] or 0), int(r["CreatureType"] or 0))
                for r in sql_rows(sql, "creature_template")}
    for r in sql_rows(sql, "creature"):
        faction, kind = template.get(int(r["id"]), (0, 0))
        if kind in BEAST_OR_CRITTER or int(r["map"]) not in (0, 1):
            continue
        x, y = float(r["position_x"]), float(r["position_y"])
        who = "hostile" if faction in hostile else side_of.get(faction, 0)
        grid[int(r["map"]), int(x // STATION_NEAR), int(y // STATION_NEAR)].append((x, y, who))
    events = {int(r["guid"]) for r in sql_rows(sql, "game_event_gameobject") if int(r["event"]) > 0}
    objects = {int(r["entry"]): (STATIONS[int(r["data0"])], r["name"] or "Cooking Fire") for r in sql_rows(sql, "gameobject_template")
               if str(r.get("type")) == "8" and int(r["data0"] or 0) in STATIONS}
    rows, stats, placed = [], defaultdict(int), defaultdict(list)
    for r in sql_rows(sql, "gameobject"):
        found, map_id = objects.get(int(r["id"])), int(r["map"])
        if not found or map_id not in (0, 1) or int(r["guid"]) in events:
            continue
        (kind, apart), name = found
        x, y = float(r["position_x"]), float(r["position_y"])
        near = defaultdict(int)
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                for cx, cy, who in grid.get((map_id, int(x // STATION_NEAR) + i, int(y // STATION_NEAR) + j), ()):
                    if math.hypot(cx - x, cy - y) <= STATION_NEAR:
                        near[who] += 1
        if near["hostile"] > max(near[0], near[1], near[2]):
            stats[kind + " in a hostile camp"] += 1
            continue
        side = 1 if near[1] > near[2] else 2
        if near[0] >= near[1] + near[2]:
            side = 0
        if any(p[0] == side and math.hypot(p[1] - x, p[2] - y) < apart for p in placed[kind, map_id]):
            continue
        placed[kind, map_id].append((side, x, y))
        rows.append((kind, name, "", side, map_id, round(x, 1), round(y, 1)))
        stats[kind] += 1
    log("  crafting stations: " + ", ".join(f"{k} {v}" for k, v in sorted(stats.items())))
    return rows


# ---------------------------------------------------------------------------
# Restock goods, Forever's own service NPCs, class trainer levels (0.14.0)
# ---------------------------------------------------------------------------
#
# A vendor row is ("vendor", name, subname, side, continent, world x, world y,
# letters): the restock families it sells, in FAMILIES order ("df" food and
# drink, "ab" ammunition, "r" class reagents). Only vendors that sell one of
# them get a row; event vendors (Winter Veil, Darkmoon Faire ...) are left
# out and goods that need a reputation give no letter. restockItems lists
# every item of each family (the sold ones with their bundle, the rest with
# bundle 0: the player's stock that counts); trainerLevels the levels at which
# each class has new spells.

FAMILIES = "dfabr"          # drink, food, arrows, bullets, reagents: the vendor rows' letters (Services reads these)
LEVELLED = "dfab"           # (2.1.51) the families whose best level a vendor row carries (Restock: no downgrades)
# (2.1.18; the user, 2026-11-08: "pick and choose each consumable", a catalogue by kind) restockItems' kinds: the
# families, then p potions and bandages, e elixirs and flasks, o rogue poisons and their recipes' reagents, s scrolls
# (their own kind: the user, 2026-11-08, "You have categorized Scrolls under Elixirs?")
KINDS = "dfabrpeos"
FAMILY_STACK = {"d": 20, "f": 20, "a": 200, "b": 200, "r": 20, "p": 5, "e": 5, "o": 20, "s": 5}   # stack size when no table says
POISONS_SKILL = 40          # SkillLine: Poisons (the rogue's recipes)
ROGUE = 8                   # CLASSES' rogue bit
DIETS = range(1, 7)         # item_template.FoodType: 1 meat, 2 fish, 3 cheese, 4 bread, 5 fungus, 6 fruit
# Class reagents, by item: the classes that use them (CLASSES masks).
REAGENTS = {
    5140: 8,        # Flash Powder: rogue (Vanish)
    5565: 256,      # Infernal Stone: warlock (Inferno)
    16583: 256,     # Demonic Figurine: warlock (Ritual of Doom)
    17020: 128,     # Arcane Powder: mage (Arcane Brilliance)
    17021: 1024,    # Wild Berries: druid (Gift of the Wild)
    17026: 1024,    # Wild Thornroot: druid (Gift of the Wild)
    17028: 16,      # Holy Candle: priest (Prayer of Fortitude)
    17029: 16,      # Sacred Candle: priest (the prayers)
    17030: 64,      # Ankh: shaman (Reincarnation)
    17031: 128,     # Rune of Teleportation: mage
    17032: 128,     # Rune of Portals: mage
    17033: 2,       # Symbol of Divinity: paladin (Divine Intervention)
    17034: 1024,    # Maple Seed: druid (Rebirth)
    17035: 1024,    # Stranglethorn Seed
    17036: 1024,    # Ashwood Seed
    17037: 1024,    # Hornbeam Seed
    17038: 1024,    # Ironwood Seed
    17056: 144,     # Light Feather: priest (Levitate), mage (Slow Fall)
    17057: 64,      # Shiny Fish Scales: shaman (Water Breathing)
    17058: 64,      # Fish Oil: shaman (Water Walking)
    21177: 2,       # Symbol of Kings: paladin (the greater blessings)
}
EVENT_SHARE = 0.5           # a vendor subname this share of whose vendors stand only at an event is an event's
REPAIR_SHARE = 0.8          # a subname this share of whose Classic NPCs repair marks a Forever NPC as a repairer
# ... and the smiths, whatever their count: in classic-db the plain "Blacksmith", "Armorer" and "Weaponsmith"
# repair (1/1, 8/8, 23/24), the ranked trainers ("Journeyman Blacksmith" 0/10) do not, hence whole subnames.
# Selling flux is no sign: 19 of the 101 Classic NPCs that sell it repair (Mining Supplier 0/6).
SMITH_SUBS = ("blacksmith", "armorer", "armorsmith", "weaponsmith")
TRAINER_CLASSES = {1: "WARRIOR", 2: "PALADIN", 3: "HUNTER", 4: "ROGUE", 5: "PRIEST", 7: "SHAMAN", 8: "MAGE",
                   9: "WARLOCK", 11: "DRUID"}
# A profession trainer whose subname does not say "Trainer" ("Cook", "Tailor",
# Zephras Isle's "Medic"), recognised as the Services module does.
PROFESSION_STEMS = ("alchem", "blacksmith", "armorsmith", "weaponsmith", "enchant", "engineer", "herbal",
                    "leather", "mining", "miner", "skinn", "tailor", "cook", "butcher", "fish", "first aid",
                    "physician", "trauma surgeon", "medic")
NOT_GOODS = re.compile(r"^(Depricated|Monster - )|DEBUG", re.I)   # item-table leftovers JUNK does not catch
FOREVER_PATCH = "1.60"      # Wowhead's "Added in patch" of Forever's own NPCs
CLASSIC_PATCH = "1.13"      # ... and of the Classic ones


def sql_tables(path, tables):
    """Rows of several tables of the cmangos dump in one pass: {table: [dict rows]}."""
    want = set(tables)
    out = {t: [] for t in tables}
    columns, cur = {}, None
    with gzip.open(path, "rt", encoding="utf-8", errors="replace") as fh:
        for line in fh:
            if line.startswith("CREATE TABLE `"):
                name = line[len("CREATE TABLE `"):line.index("`", len("CREATE TABLE `"))]
                cur = name if name in want else None
                if cur:
                    columns[cur] = []
                continue
            if cur:
                m = re.match(r"\s*`(\w+)`", line)
                if m:
                    columns[cur].append(m.group(1))
                elif line.startswith(")"):
                    cur = None
                continue
            if line.startswith("INSERT INTO `"):
                name = line[len("INSERT INTO `"):line.index("`", len("INSERT INTO `"))]
                if name in want:
                    for row in parse_sql_values(line[line.index("VALUES") + 6:]):
                        out[name].append(dict(zip(columns[name], row)))
    return out


_poison_reagents = None


def poison_reagents():
    """The items the rogue's poison recipes take (Forever's SkillLineAbility of Poisons, its SpellReagents)."""
    global _poison_reagents
    if _poison_reagents is None:
        spells = {int(r["Spell"]) for r in db2("SkillLineAbility") if int(r.get("SkillLine") or 0) == POISONS_SKILL}
        _poison_reagents = set()
        for r in db2("SpellReagents"):
            if int(r.get("SpellID") or 0) in spells:
                for k in range(8):
                    iid = int(r.get(f"Reagent_{k}") or 0)
                    if iid > 0:
                        _poison_reagents.add(iid)
    return _poison_reagents


def item_family(it):
    """A cmangos item row -> its restock kind letter (KINDS), or None."""
    entry = int(it["entry"])
    if entry in REAGENTS:
        return "r"
    cls, sub, cat = it["class"], it["subclass"], it["spellcategory_1"]
    stacks = int(it.get("stackable") or 0) > 1
    if cls == "0" and cat in ("59", "11") and stacks:
        # food and drink stack; a single one is a quest's (Special Chicken Feed)
        return "d" if cat == "59" else "f"
    if cls == "6" and sub == "2":
        return "a"
    if cls == "6" and sub == "3":
        return "b"
    if cls == "0" and ((sub == "3" and cat == "4") or (sub == "5" and cat == "150")):
        return "p"      # potions (the potion cooldown), bandages (First Aid's)
    if cls == "0" and sub == "3" and cat == "79":
        return "e"      # elixirs and flasks
    if cls == "0" and sub == "4":
        return "s"      # scrolls
    if cls == "0" and it.get("AllowableClass") == str(ROGUE) and int(it.get("RequiredLevel") or 0) > 0 and stacks:
        return "o"      # the rogue's poisons
    if entry in poison_reagents():
        return "o"      # their vials and reagents
    return None


def kind_classes(it, fam):
    """The class mask a kind's item is for (CLASSES' bits; 0 any): a reagent's REAGENTS, a rogue's poison kind the
    rogue, else the item's own AllowableClass when it names some classes only."""
    entry = int(it["entry"])
    if entry in REAGENTS:
        return REAGENTS[entry]
    if fam == "o":
        return ROGUE
    every = sum(CLASSES)
    mask = int(it.get("AllowableClass") or -1)
    return 0 if mask <= 0 or (mask & every) == every else mask & every


def faction_sides():
    """FactionTemplate -> 0 both factions, 1 Alliance only, 2 Horde only."""
    side_of = {}
    for r in db2("FactionTemplate"):
        enemies = int(r["EnemyGroup"] or 0)
        side_of[int(r["ID"])] = 1 if enemies & 4 else (2 if enemies & 2 else 0)
    return side_of


def faction_hostile():
    """The FactionTemplates whose creatures attack both sides' players."""
    return {int(r["ID"]) for r in db2("FactionTemplate")
            if int(r["EnemyGroup"] or 0) & 1 or int(r["EnemyGroup"] or 0) & 6 == 6}


GATHERER_ITEMS = re.compile(r"WH\.Gatherer\.addData\(3, \d+, ")


def npc_page_facts(page):
    """What a cached Wowhead NPC page says: name, tag (subname), react,
    patch ("1.60", "1.13", ...), places, repair, listviews, sells, taught
    abilities, and the page's item data (jsonequip by item id)."""
    m = re.search(r"\$\.extend\(g_npcs\[\d+\], (\{.*?\})\);", page)
    if not m:
        return None
    try:
        info = json.loads(m.group(1))
    except ValueError:
        return None
    patch = re.search(r'Added in patch \[acronym=\\"(\d+\.\d+)', page)
    lvs = re.findall(r"new Listview\(\{template: '\w+', id: '([\w-]+)'", page)
    items = {}
    for g in GATHERER_ITEMS.finditer(page):
        try:
            data, _ = json.JSONDecoder().raw_decode(page, g.end())
        except ValueError:
            continue
        for iid, d in data.items():
            if iid.isdigit() and isinstance(d, dict):
                items.setdefault(int(iid), d.get("jsonequip") or {})
    return {
        "id": int(info.get("id") or 0), "name": info.get("name") or "", "tag": (info.get("tag") or "").strip(),
        "react": info.get("react"), "patch": patch.group(1) if patch else "",
        "places": npc_places(page), "repair": "[li]Can repair[\\/li]" in page, "listviews": lvs,
        "sells": wh_listview(page, "sells") if "sells" in lvs else [],
        "abilities": wh_listview(page, "teaches-ability") if "teaches-ability" in lvs else [],
        "items": items,
    }


def load_npc_pages():
    """Facts of every cached Wowhead NPC page, by NPC id."""
    pages = {}
    for f in glob.glob(os.path.join(WOWHEAD, "npc_*.html")):
        m = re.match(r"npc_(\d+)\.html$", os.path.basename(f))
        if not m:
            continue
        with open(f, encoding="utf-8") as fh:
            facts = npc_page_facts(fh.read())
        if facts:
            pages[int(m.group(1))] = facts
    return dict(sorted(pages.items()))


def react_side(react):
    """Wowhead's react [Alliance, Horde] (1 friendly, 0 neutral, -1 hostile,
    None unknown) -> side 0 / 1 / 2, or None when no side may use the NPC."""
    if not isinstance(react, list) or len(react) < 2:
        return 0
    a, h = react[0], react[1]
    if a is None and h is None:
        return 0
    ok_a, ok_h = a is not None and a >= 0, h is not None and h >= 0
    if ok_a and ok_h:
        return 0
    return 1 if ok_a else (2 if ok_h else None)


def wowhead_family(d, jsonequip):
    """A Wowhead 'sells' row of an item classic-db does not know -> family letter or None."""
    iid, cls, sub = int(d.get("id") or 0), d.get("classs"), d.get("subclass")
    if iid in REAGENTS:
        return "r"
    if cls == 0 and sub == 5:
        return "d" if (jsonequip or {}).get("manargn") else "f"
    if cls == 6 and sub == 2:
        return "a"
    if cls == 6 and sub == 3:
        return "b"
    return None


def build_restock(sql, zones, pages):
    """Vendor rows, Forever's own service rows (from the Wowhead pages), the
    restock goods and the class trainers' levels.
    Returns (vendor rows, forever rows, {family: [(id, level, stack, bundle, classes)]}, {class: [levels]})."""
    t = sql_tables(sql, ("item_template", "npc_vendor", "npc_vendor_template", "creature_template", "creature",
                         "game_event_creature", "npc_trainer", "npc_trainer_template"))
    items = {int(r["entry"]): r for r in t["item_template"]}
    templates = {int(r["Entry"]): r for r in t["creature_template"]}
    side_of = faction_sides()
    event_guids = {int(r["guid"]) for r in t["game_event_creature"]}
    spawns = defaultdict(list)                         # entry -> [(guid, map, x, y)]
    for r in t["creature"]:
        spawns[int(r["id"])].append((int(r["guid"]), int(r["map"]), float(r["position_x"]), float(r["position_y"])))
    on_world = {e for e, sp in spawns.items() if any(m in (0, 1) for _, m, _, _ in sp)}

    # What each creature sells: its own list and its vendor template's.
    by_template = defaultdict(list)
    for e, r in templates.items():
        if int(r.get("VendorTemplateId") or 0):
            by_template[int(r["VendorTemplateId"])].append(e)
    sells = defaultdict(set)
    for r in t["npc_vendor"]:
        sells[int(r["entry"])].add(int(r["item"]))
    for r in t["npc_vendor_template"]:
        for e in by_template.get(int(r["entry"]), ()):
            sells[e].add(int(r["item"]))

    def buyable(iid):
        it = items.get(iid)
        return it is not None and not int(it.get("RequiredReputationFaction") or 0)

    # Forever's inventories from the cached pages (Classic and Forever NPCs
    # alike): the goods classic-db does not know, and what each NPC sells.
    wh_sells = defaultdict(set)
    wh_goods = {}                                      # item -> (family, level, bundle) from Wowhead
    for nid, p in pages.items():
        if p["patch"] not in (FOREVER_PATCH, CLASSIC_PATCH):
            continue
        for d in p["sells"]:
            iid = int(d.get("id") or 0)
            if not iid:
                continue
            if iid in items:
                fam = item_family(items[iid]) if buyable(iid) else None
            else:
                fam = wowhead_family(d, p["items"].get(iid))
            if not fam:
                continue
            wh_sells[nid].add(iid)
            if iid not in wh_goods:
                eq = p["items"].get(iid) or {}
                stack = d.get("stack") if isinstance(d.get("stack"), list) and d.get("stack") else [0]
                wh_goods[iid] = (fam, eq.get("reqlevel"), int(stack[0] or 0))

    def letters_of(iids):
        fams = set()
        for iid in iids:
            if iid in items:
                if buyable(iid):
                    fams.add(item_family(items[iid]))
            elif iid in wh_goods:
                fams.add(wh_goods[iid][0])
        return "".join(f for f in FAMILIES if f in fams)

    # (2.1.51; Nixxen: the route "selects the nearest 'general supplies' vendor ... Kreg only has the level 0 drink";
    # the user: "All four") a vendor row's levels after its letters: of drink, food, arrows and bullets, the best
    # RequiredLevel it sells ("d45f35b10"), so Restock's route passes by a shop with only worse goods than you carry
    def levels_of(iids):
        best = {}
        for iid in iids:
            if iid in items:
                if not buyable(iid):
                    continue
                fam, level = item_family(items[iid]), int(items[iid].get("RequiredLevel") or 0)
            elif iid in wh_goods:
                fam, level = wh_goods[iid][0], int(wh_goods[iid][1] or 0)
            else:
                continue
            if fam and fam in LEVELLED and level > best.get(fam, -1):
                best[fam] = level
        return "".join(f"{f}{best[f]}" for f in LEVELLED if f in best)

    # Event vendors: spawns tied to a game event, and every vendor sharing a
    # subname mostly made of those (the Winter Veil vendors that stand all year in classic-db).
    event_only, per_sub = set(), defaultdict(lambda: [0, 0])
    for e, iids in sells.items():
        sp = [s for s in spawns.get(e, ()) if s[1] in (0, 1)]
        if not sp or not letters_of(iids):
            continue
        only = all(g in event_guids for g, _, _, _ in sp)
        if only:
            event_only.add(e)
        sub = (templates.get(e, {}).get("SubName") or "").strip()
        per_sub[sub][0] += only
        per_sub[sub][1] += 1
    event_subs = {s for s, (n, total) in per_sub.items() if s and n and n >= EVENT_SHARE * total}

    stats = defaultdict(int)
    vendor_rows = []
    for e in sorted(set(sells) | {n for n in wh_sells if n in templates}):
        r = templates.get(e)
        if not r or JUNK.search(r["Name"] or ""):
            continue
        letters = letters_of(sells.get(e, set()) | wh_sells.get(e, set()))
        if not letters:
            continue
        sub = (r.get("SubName") or "").strip()
        if sub.upper() == "NULL":
            sub = ""
        if e in event_only or sub in event_subs:
            stats["event vendors left out"] += 1
            continue
        side = side_of.get(int(r.get("Faction") or 0), 0)
        placed = []
        for guid, map_id, wx, wy in spawns.get(e, ()):
            if map_id not in (0, 1) or guid in event_guids or \
                    any(p[0] == map_id and math.hypot(p[1] - wx, p[2] - wy) < 50 for p in placed):
                continue
            placed.append((map_id, wx, wy))
            levels = levels_of(sells.get(e, set()) | wh_sells.get(e, set()))
            vendor_rows.append(("vendor", r["Name"], sub, side, map_id, round(wx, 1), round(wy, 1), letters)
                               + ((levels,) if levels else ()))
            for f in letters:
                stats[f"vendor rows selling {f}"] += 1
        if not placed:
            stats["vendors with no spawn in the open world"] += 1
    stats["vendor rows"] = len(vendor_rows)

    # Forever's own service NPCs, placed by their Wowhead map (Zephras Isle
    # and the new trainers in the old zones), which classic-db cannot know.
    tot, rep = defaultdict(int), defaultdict(int)
    for e in on_world:
        r = templates.get(e)
        sub = (r.get("SubName") or "").strip() if r else ""
        if not sub or sub.upper() == "NULL":
            continue
        tot[sub] += 1
        if int(r.get("NpcFlags") or 0) & NPC_FLAGS["repair"]:
            rep[sub] += 1
    repair_subs = {s.lower() for s in tot if tot[s] >= 2 and rep[s] >= REPAIR_SHARE * tot[s]} | set(SMITH_SUBS)
    open_world = {int(r["ID"]) for r in db2("Map") if (r.get("InstanceType") or "0") == "0"}
    forever_rows = []
    for nid, p in pages.items():
        if p["patch"] != FOREVER_PATCH or nid in on_world or JUNK.search(p["name"]):
            continue
        tag, low = p["tag"], p["tag"].lower()
        kinds = []
        if low == "innkeeper":
            kinds.append("innkeeper")
        if p["repair"] or low in repair_subs:
            kinds.append("repair")
        if low.endswith("trainer") or ("teaches-recipe" in p["listviews"] and any(s in low for s in PROFESSION_STEMS)):
            kinds.append("trainer")
        letters = letters_of(wh_sells.get(nid, ()))
        if letters:
            kinds.append("vendor")
        side = react_side(p["react"])
        if not kinds or side is None:
            continue
        done = []
        for place in p["places"]:
            at = place_on_map(zones, [place])
            # the open world only: a dungeon's own map would make a continent of an instance
            if not at or at[3] not in open_world or any(d[0] == at[3] and math.hypot(d[1] - at[4], d[2] - at[5]) < 50 for d in done):
                continue
            done.append((at[3], at[4], at[5]))
            for kind in kinds:
                row = (kind, p["name"], tag, side, at[3], at[4], at[5])
                if kind == "vendor":
                    levels = levels_of(wh_sells.get(nid, ()))
                    row = row + (letters,) + ((levels,) if levels else ())
                forever_rows.append(row)
                stats[f"Forever {kind} rows"] += 1
                if at[3] not in (0, 1):
                    stats[f"Forever rows on map {at[3]}"] += 1

    # The goods of each family: every item of it the item table knows, and
    # Forever's own from its vendors' pages. A vendor's goods carry their
    # bundle; the rest (crafted, conjured, quest rewards) carry bundle 0: the
    # player's stock that counts, never bought. A bundle only says that some
    # vendor sells it, an event's, a reputation's or one in an instance
    # included: what to buy comes from the open merchant's own list.
    goods = defaultdict(list)
    sold = {i for e, iids in sells.items() if spawns.get(e) for i in iids} | set(wh_goods)   # by a vendor that stands somewhere
    family = {iid for iid, it in items.items() if item_family(it) and not JUNK.search(it["name"] or "")
              and not NOT_GOODS.search(it["name"] or "")}
    for iid in sorted(family | set(wh_goods)):
        it = items.get(iid)
        if it is not None:
            fam = item_family(it)
            level = int(it.get("RequiredLevel") or 0)
            stack = int(it.get("stackable") or 0) or FAMILY_STACK[fam]
            bundle = (int(it.get("BuyCount") or 0) or 1) if iid in sold else 0
            if iid in wh_goods and wh_goods[iid][2] and wh_goods[iid][2] != bundle:
                stats[f"bundle from Forever's vendors, not classic-db: {it['name']} {wh_goods[iid][2]} (was {bundle})"] += 1
                bundle = wh_goods[iid][2]
        else:
            fam, level, bundle = wh_goods[iid]
            level = int(level or 0)
            stack = FAMILY_STACK[fam]
            bundle = bundle or 1
        classes = kind_classes(it, fam) if it is not None else REAGENTS.get(iid, 0)
        goods[fam].append((iid, level, stack, bundle, classes))
    for fam in goods:
        goods[fam].sort(key=lambda g: (g[1], g[0]))
        stats[f"restock goods {fam}"] = len(goods[fam])
        stats[f"restock goods {fam} sold"] = sum(1 for g in goods[fam] if g[3])
    # (2.1.18) pet food by diet: every item a pet eats (FoodType 1-6), any class's, raw meat and fish too:
    # { item, diet, item level, stack, bundle }, by diet then item level
    diet = []
    for iid, it in items.items():
        ft = int(it.get("FoodType") or 0)
        if ft in DIETS and not JUNK.search(it["name"] or "") and not NOT_GOODS.search(it["name"] or ""):
            bundle = (int(it.get("BuyCount") or 0) or 1) if iid in sold else 0
            diet.append((iid, ft, int(it.get("ItemLevel") or 0), int(it.get("stackable") or 0) or 20, bundle))
    diet.sort(key=lambda g: (g[1], g[2], g[0]))
    goods["diet"] = diet
    stats["restock pet food"] = len(diet)

    # Class trainers: the levels at which each class has new spells, from
    # classic-db's trainers and the cached Wowhead trainer pages (Forever's included).
    by_trainer = defaultdict(list)
    for r in t["npc_trainer"]:
        by_trainer[("npc", int(r["entry"]))].append(int(r["reqlevel"] or 0))
    for r in t["npc_trainer_template"]:
        by_trainer[("template", int(r["entry"]))].append(int(r["reqlevel"] or 0))
    levels = defaultdict(set)
    for e, r in templates.items():
        cls = TRAINER_CLASSES.get(int(r.get("TrainerClass") or 0))
        if not cls or r.get("TrainerType") != "0" or not int(r.get("NpcFlags") or 0) & NPC_FLAGS["trainer"] \
                or e not in on_world:
            continue
        for lv in by_trainer.get(("npc", e), []) + by_trainer.get(("template", int(r.get("TrainerTemplateId") or 0)), []):
            levels[cls].add(max(1, lv))
    names = {v.lower(): v for v in TRAINER_CLASSES.values()}
    for p in pages.values():
        m = re.match(r"^(\w+) Trainer$", p["tag"])
        cls = names.get(m.group(1).lower()) if m else None
        if cls and p["patch"] in (FOREVER_PATCH, CLASSIC_PATCH):
            for d in p["abilities"]:
                if isinstance(d.get("level"), int) and d["level"] > 0:
                    levels[cls].add(d["level"])
    trainer_levels = {cls: sorted(v) for cls, v in sorted(levels.items())}

    log("  restock: " + ", ".join(f"{k} {v}" for k, v in sorted(stats.items())))
    return vendor_rows, forever_rows, dict(goods), trainer_levels


def transport_row(t):
    kind, faction, label, here, cont, wx, wy, zone, px, py, dcont, dx, dy, secs = t[:14]
    # (2.1.0) a boat's or a zeppelin's course to its next dock and its arc's side (the map's trails); none for a portal
    # or the tram
    more = ""
    if len(t) > 14 and t[14]:
        more = ",{%s},%d" % (",".join(str(v) for v in t[14]), t[15])
    return (f"\t\t{{{kind},{faction},{lua_str(label)},{lua_str(here)},{cont},{wx},{wy},{zone},{px},{py},{dcont},{dx},{dy},"
            f"{secs}{more}}},\n")


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def restock_block(restock_items):
    """The data file's restockItems part: its comment, the kinds' goods and the pet food by diet."""
    out = ["\t-- restock goods by kind (d drink, f food, a arrows, b bullets, r class reagents; p potions and bandages,\n",
           "\t-- e elixirs and flasks, o rogue poisons and their reagents, s scrolls):\n",
           "\t-- { item id, required level (0 none), stack size, bundle (items per purchase; 0 when no vendor sells it:\n",
           "\t-- stock that counts, never bought), classes (class mask as in classes, 0 any) }, by required level;\n",
           "\t-- a bundle only says some vendor sells it (maybe an event's or a reputation's): buy from the merchant's list.\n",
           "\t-- diet: pet food, { item id, diet (1 meat, 2 fish, 3 cheese, 4 bread, 5 fungus, 6 fruit), item level,\n",
           "\t-- stack size, bundle }, by diet and item level\n",
           "\trestockItems = {\n"]
    for fam in KINDS:
        out.append(f"\t\t{fam} = {{\n")
        for iid, level, stack, bundle, classes in restock_items.get(fam, []):
            out.append(f"\t\t\t{{{iid},{level},{stack},{bundle},{classes}}},\n")
        out.append("\t\t},\n")
    out.append("\t\tdiet = {\n")
    for iid, ft, ilevel, stack, bundle in restock_items.get("diet", []):
        out.append(f"\t\t\t{{{iid},{ft},{ilevel},{stack},{bundle}}},\n")
    out.append("\t\t},\n\t},\n")
    return "".join(out)


RESTOCK_PART = re.compile(r"\t-- restock goods by (?:family|kind).*?\n\trestockItems = \{\n.*?\n\t\},\n(?=\t-- class trainers)", re.S)


def restock_only(out_path):
    """Rewrite only the data file's restockItems part (2.1.18): the rest of the file stays as the last full build
    left it."""
    sql = fetch_file(CMANGOS_SQL, os.path.join(CACHE, "ClassicDB.sql.gz"))
    zones, _ = load_zone_maps()
    _, _, restock_items, _ = build_restock(sql, zones, load_npc_pages())
    path = os.path.abspath(out_path)
    text = open(path, encoding="utf-8", newline="").read()
    if not RESTOCK_PART.search(text):
        raise SystemExit("restockItems not found in " + path)
    text = RESTOCK_PART.sub(lambda m: restock_block(restock_items), text, count=1)
    with open(path, "w", encoding="utf-8", newline="") as fh:
        fh.write(text)
    log(f"wrote {path}: restockItems only ({', '.join(f'{k} {len(v)}' for k, v in sorted(restock_items.items()))})")


def drop_quest_parts(path):
    """(2.1.52, docs/plans/questie-data.md stage 2) MelloUI ships no quest rows of its own: the quests are the
    player's Questie's, made at run time (Core/QuestSource.lua). The file as main() wrote it keeps every other part
    byte for byte; `chains`, `needs` and `quests` are left empty (the keys stay: every reader finds a table) and the
    head's quest fields comment moves to `quests`. --with-quests keeps the full file (the tools that read quest rows:
    write it outside the addon with --out)."""
    lines = open(path, encoding="utf-8", newline="").read().split("\n")

    def block(key):
        start = lines.index("\t%s = {" % key)
        end = start + 1
        while lines[end] != "\t},":
            end += 1
        return start, end

    qs, qe = block("quests")
    rows = qe - qs - 1
    lines[qs:qe + 1] = [
        "\t-- (2.1.52) MelloUI ships no quests of its own: the rows are made from the player's QuestieDB when Questie is",
        "\t-- installed (Core/QuestSource.lua), in the row form the list reads -- id, title, level, required level, side,",
        "\t-- class mask, quest zone, pick-up zone, giver, x, y, giver kind, event, chain, dungeon, attunement (0), previous",
        "\t-- quest, giver continent, world x, world y, giver NPC, turn-in, its NPC, its zone, its continent, world x, world y,",
        "\t-- origin. Without Questie the list stays empty.",
        "\tquests = {",
        "\t},",
    ]
    ns, ne = block("needs")
    cs = ns
    while lines[cs - 1].startswith("\t-- "):
        cs -= 1
    lines[cs:ne + 1] = [
        "\t-- (2.1.52) what the game asks before it offers a quest: made from QuestieDB with the rows (Core/QuestSource.lua)",
        "\tneeds = {",
        "\t},",
    ]
    hs, he = block("chains")
    lines[hs:he + 1] = [
        "\t-- (2.1.52) the chains' names: made from QuestieDB with the rows (a chain is named by its first quest)",
        "\tchains = {",
        "\t},",
    ]
    top = lines.index("MelloUI_QuestListData = {")
    end_c = top + 1
    while lines[end_c].startswith("\t-- "):
        end_c += 1
    del lines[top + 1:end_c]
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(lines))
    log(f"quest parts left empty in {path}: {rows} rows built, none shipped (the quests are Questie's)")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--out", default=os.path.join(HERE, "..", "Media", "QuestListData.lua"))
    ap.add_argument("--with-quests", action="store_true",
                    help="keep the quest rows, chains and needs in --out (not for the shipped file: 2.1.52 ships none)")
    ap.add_argument("--restock-only", action="store_true",
                    help="rewrite only the restockItems part of --out (the rest as the last full build left it)")
    ap.add_argument("--fetch-npcs", action="store_true")
    ap.add_argument("--refresh-npcs", action="store_true")
    ap.add_argument("--store", default=os.path.join(CACHE, "voice_lines.json"))
    args = ap.parse_args()
    if args.restock_only:
        restock_only(args.out)
        return

    sql = fetch_file(CMANGOS_SQL, os.path.join(CACHE, "ClassicDB.sql.gz"))
    zones, areas = load_zone_maps()
    era_zones = era_zone_maps(zones)
    area_by_name = {name.lower(): aid for aid, name in areas.items()}
    listing = load_quests(sql)
    givers, spawns, names, venders = load_vanilla(sql)
    # a quest classic-db has is Classic; the rest are Forever's own (user,
    # 2026-09-23: "Classic" / "Forever" on each quest, to tell new from old)
    classic_ids = {int(r["entry"]) for r in sql_rows(sql, "quest_template")}
    store = json.load(open(args.store, encoding="utf-8")) if os.path.exists(args.store) else {}
    learned = {int(k): v for k, v in store.get("npcs", {}).items() if v.get("x") is not None}
    forever_ids = [q for q in listing if q >= 60000]
    fgivers, npc_zone, fenders, npc_pos = forever_givers(forever_ids, args.fetch_npcs or args.refresh_npcs, args.refresh_npcs)

    # Quests met in game that neither the server's answers nor Wowhead have: title and giver from the
    # collector, level unknown (0), zone and position from where you stood. A quest they have takes the
    # collector's giver when nothing else names one (the quests the server answered for carry no giver).
    for qid, kinds in store.get("quests", {}).items():
        if not qid.isdigit():
            continue
        rec = kinds.get("accept") or kinds.get("progress") or kinds.get("complete")
        if not isinstance(rec, dict):
            continue
        q = int(qid)
        if q not in listing:
            npc = learned.get(rec.get("npcID") or -1, {})
            listing[q] = {"id": q, "name": rec.get("title") or "", "level": kinds.get("_level") or 0, "reqlevel": 0,
                          "side": 0, "reqclass": 0, "category": area_by_name.get((npc.get("mapName") or "").lower(), 0)}
        elif q in fgivers or q in givers or not isinstance(kinds.get("accept"), dict):
            continue   # (only the NPC it was taken from: the one it is handed in to is no giver)
        else:
            rec = kinds["accept"]
        if rec.get("npcID"):
            fgivers[q] = {"npcID": rec["npcID"], "name": rec.get("npc") or ""}

    starters = load_starters(sql, spawns, zones, list(listing), args.fetch_npcs)

    chain_of, chain_names, prev_of, series_prev = build_chains(sql, listing)
    needs = build_needs(sql, listing, series_prev, classic_ids)
    # (0.19.5) classic-db's class where Wowhead's listing has none (the class books, many trainer quests): the quest
    # row's class mask, as the list's class filter and the map read it
    for qid, mask in needs["classes"].items():
        if not listing[qid].get("reqclass"):
            listing[qid]["reqclass"] = mask
    wh_zones = load_wowhead_zones()
    for zid, (name, _, _) in wh_zones.items():
        areas.setdefault(zid, name)   # Forever's new zones and instances
    instances = {zid for zid, (_, kind, _) in wh_zones.items() if kind in (2, 3)}
    raids = {zid for zid, (_, kind, _) in wh_zones.items() if kind == 3}
    # Instance map -> the instance's zone, for items found only inside one.
    # Wowhead files some instances under another ID than the client's area
    # (Blackrock Spire: the dungeon is 17804, 1583 the zone), matched by name;
    # one it lists only as a zone (Onyxia's Lair) is an instance by the client's
    # own map type.
    instance_by_name = {wh_zones[z][0].lower(): z for z in instances}
    map_area, unlisted = {}, {}                    # unlisted: area -> (name, raid), added when a starter is there
    for r in db2("Map"):
        itype, area = int(r.get("InstanceType") or 0), int(r.get("AreaTableID") or 0)
        if itype not in (1, 2) or not area:
            continue
        if area not in instances:
            area = instance_by_name.get((r.get("MapName_lang") or "").lower(), area)
        if area not in instances:
            unlisted[area] = (r.get("MapName_lang") or str(area), itype == 2)
        map_area[int(r["ID"])] = area
    # Wowhead's instance pages list only quests already filed under the
    # instance, and Forever's new instances have no quest data there at all,
    # so there is nothing extra to learn from them; quests picked up inside an
    # instance are caught through the giver zone below.
    instance_quests = {}
    import csv as _csv
    continent_of = {int(r["ID"]): int(r["ContinentID"] or 0) for r in db2("AreaTable")}
    # A zone on an open-world map of its own (Forever's Zephras Isle, map 2991,
    # with no continent above it) keeps that map as its continent, named by
    # the Map table, so the Quest List's Continent filter finds it there.
    world_maps = {int(r["ID"]): r["MapName_lang"] for r in db2("Map") if (r.get("InstanceType") or "0") == "0"}
    continent_names = {0: "Eastern Kingdoms", 1: "Kalimdor"}
    quest_zones = {q.get("category") for q in listing.values()}
    for zid, (_, _, cat) in wh_zones.items():
        if continent_of.get(zid) not in (0, 1):
            own = continent_of.get(zid)
            if cat not in (0, 1) and own in world_maps and zid in quest_zones:
                continent_names[own] = world_maps[own]
            else:
                continent_of[zid] = cat if cat in (0, 1) else -1
    # Attunement chains: any chain holding an attunement quest, plus lone ones.
    attune_chains = set()
    attune_quests = set()
    for qid, q in listing.items():
        title = (q.get("name") or "").lower()
        if title in ATTUNEMENT_TITLES or "attune" in title:
            attune_quests.add(qid)
            if chain_of.get(qid):
                attune_chains.add(chain_of[qid])

    rows = []
    used_zones = set()
    used_dungeons = {}
    stats = defaultdict(int)
    for qid, q in sorted(listing.items()):
        name = q.get("name") or ""
        if QUEST_JUNK.search(name) or QUEST_JUNK_TEST.search(name):
            continue
        quest_zone =q["category"] if q["category"] > 0 else 0
        giver_name, giver_zone, gx, gy, kind = "", 0, 0, 0, 0
        world = (-1, 0, 0)   # continent, world x, world y of a vanilla spawn (placed by the client)
        giver_id = 0         # creature entry of an NPC giver, for the Voice Over race / gender lookup
        candidates = givers.get(qid, [])
        placed = None
        # Vanilla giver with spawn: prefer a spawn inside the quest's own zone.
        for gkind, entry in candidates:
            for map_id, wx, wy in spawns.get((gkind, entry), []):
                loc = locate(zones, map_id, wx, wy)
                if loc and (placed is None or (quest_zone and loc[0]["areaID"] == quest_zone and placed[0][0]["areaID"] != quest_zone)):
                    placed = (loc, gkind, entry, map_id, wx, wy)
        if placed:
            (z, px, py), gkind, entry, map_id, wx, wy = placed
            giver_name, giver_zone, gx, gy = names.get((gkind, entry), ""), z["areaID"], px, py
            world = (map_id, round(wx, 1), round(wy, 1))
            giver_id = entry if gkind == "npc" else 0
            kind = 1 if gkind == "npc" else 2
            stats["vanilla giver placed"] += 1
        elif candidates:
            gkind, entry = candidates[0]
            giver_name, kind = names.get((gkind, entry), ""), 1 if gkind == "npc" else 2
            giver_id = entry if gkind == "npc" else 0
            stats["vanilla giver without spawn"] += 1
        elif qid in fgivers:
            g = fgivers[qid]
            giver_name, kind = g["name"], 1
            giver_id = int(g.get("npcID") or 0)
            npc = learned.get(g["npcID"])
            wh = forever_npc_place(zones, era_zones, spawns, int(g["npcID"]), npc_pos.get(g["npcID"]), quest_zone)
            if npc and npc.get("mapName"):
                giver_zone = area_by_name.get(npc["mapName"].lower(), 0)
                gx, gy = npc["x"], npc["y"]
                stats["forever giver placed from in-game position"] += 1
            elif wh:
                giver_zone, gx, gy = wh[0], wh[1], wh[2]
                world = (wh[3], wh[4], wh[5])
                stats["forever giver placed from Wowhead"] += 1
            else:
                giver_zone = npc_zone.get(g["npcID"], 0)
                stats["forever giver, zone only" if giver_zone else "forever giver, no zone"] += 1
        elif qid in starters:
            kind, giver_name, pts = starters[qid]
            giver_zone, gx, gy, world = starter_place(zones, pts, quest_zone, map_area)
            if giver_zone in unlisted and world[0] < 0:
                name, is_raid = unlisted.pop(giver_zone)
                instances.add(giver_zone)
                areas.setdefault(giver_zone, name)
                if is_raid:
                    raids.add(giver_zone)
            what = {2: "an object", 3: "a dropped item", 4: "an item picked up"}[kind]
            stats[f"begun by {what}, " + ("placed" if world[0] >= 0 else "in an instance" if giver_zone else "no place")] += 1
        else:
            stats["no giver known"] += 1
        # Who takes the quest back, placed like the giver.
        ender_name, ender_zone, ender_id, ender_world = "", 0, 0, (-1, 0, 0)
        ecands = venders.get(qid, [])
        eplaced = None
        for gkind, entry in ecands:
            for map_id, wx, wy in spawns.get((gkind, entry), []):
                loc = locate(zones, map_id, wx, wy)
                if loc and (eplaced is None or (quest_zone and loc[0]["areaID"] == quest_zone and eplaced[0][0]["areaID"] != quest_zone)):
                    eplaced = (loc, gkind, entry, map_id, wx, wy)
        if eplaced:
            (z, _, _), gkind, entry, map_id, wx, wy = eplaced
            ender_name, ender_zone = names.get((gkind, entry), ""), z["areaID"]
            ender_world = (map_id, round(wx, 1), round(wy, 1))
            ender_id = entry if gkind == "npc" else 0
            stats["turn-in placed"] += 1
        elif ecands:
            gkind, entry = ecands[0]
            ender_name = names.get((gkind, entry), "")
            ender_id = entry if gkind == "npc" else 0
            stats["turn-in without spawn"] += 1
        elif qid in fenders:
            e = fenders[qid]
            ender_name, ender_id = e["name"], int(e.get("npcID") or 0)
            wh = forever_npc_place(zones, era_zones, spawns, ender_id, npc_pos.get(ender_id), quest_zone)
            if wh:
                ender_zone = wh[0]
                ender_world = (wh[3], wh[4], wh[5])
                stats["forever turn-in placed from Wowhead"] += 1
            else:
                ender_zone = npc_zone.get(ender_id, 0)
                stats["forever turn-in (zone %s)" % ("known" if ender_zone else "unknown")] += 1
        for aid in (quest_zone, giver_zone, ender_zone):
            if aid:
                used_zones.add(aid)
        event = q["category"] if q["category"] in EVENTS else 0
        if event:
            stats["event / holiday quests"] += 1
        # Dungeon and raid quests: filed under an instance in Wowhead's zone
        # list, listed on the instance's Wowhead page, or picked up inside one
        # (the collector records the instance map as the giver's zone).
        dungeon = 0
        if q["category"] in instances:
            dungeon = q["category"]
        elif qid in instance_quests:
            dungeon = instance_quests[qid]
        elif giver_zone in instances:
            dungeon = giver_zone
        if dungeon:
            used_dungeons[dungeon] = areas.get(dungeon, str(dungeon))
            stats["dungeon / raid quests"] += 1
        attunement = 1 if (qid in attune_quests or chain_of.get(qid, 0) in attune_chains) else 0
        if attunement:
            stats["attunement quests"] += 1
        rows.append((qid, q["name"], q.get("level") or 0, q.get("reqlevel") or 0, q.get("side") or 0, q.get("reqclass") or 0,
                     quest_zone, giver_zone, giver_name, gx, gy, kind, event, chain_of.get(qid, 0), dungeon, attunement,
                     prev_of.get(qid, 0), world[0], world[1], world[2], giver_id,
                     ender_name, ender_id, ender_zone, ender_world[0], ender_world[1], ender_world[2],
                     1 if qid in classic_ids else 2))

    # Every instance Wowhead lists, so the panel can show the ones without quests too.
    for zid in instances:
        used_dungeons.setdefault(zid, areas.get(zid, str(zid)))
    entrances, transports = build_map_points(sql, zones, used_dungeons, raids)
    taxi_nodes, taxi_paths = build_taxi()
    services = build_services(sql, spawns)
    services += build_stations(sql, faction_sides(), faction_hostile())
    vendor_rows, forever_rows, restock_items, trainer_levels = build_restock(sql, zones, load_npc_pages())
    services += vendor_rows + forever_rows

    with open(os.path.abspath(args.out), "w", encoding="utf-8", newline="\n") as fh:
        fh.write("-- Generated by Tools/build_quest_list.py. Do not edit by hand.\n")
        fh.write("-- Sources: the game client's quest cache, Wowhead Forever listing, cmangos classic-db, wago.tools DB2 exports, in-game positions.\n")
        fh.write(GPL_NOTICE + "\n\n")   # (1.2.2: the classic-db is GPL-3.0; LICENSE)
        fh.write("MelloUI_QuestListData = {\n")
        fh.write("\t-- quest fields: id, title, level, required level, side (1 Alliance, 2 Horde, 3 both), class mask,\n")
        fh.write("\t-- quest zone (area id), pick-up zone (area id), giver name, giver x, giver y,\n")
        fh.write("\t-- giver kind (1 NPC, 2 object, 3 item dropped by creatures, 4 item picked up; 3 and 4 at their densest spot),\n")
        fh.write("\t-- event (key into events, 0 for none), chain (key into chains, 0 for none), dungeon (key into dungeons, 0 for none),\n")
        fh.write("\t-- attunement (1 when the quest or its chain grants access to an instance),\n")
        fh.write("\t-- previous quest in the chain, giver continent, giver world x, giver world y, giver NPC entry,\n")
        fh.write("\t-- turn-in name, turn-in NPC entry, turn-in zone (area id), turn-in continent, turn-in world x, turn-in world y,\n")
        fh.write("\t-- origin (1 Classic: in classic-db, 2 Forever: Forever's own)\n")
        fh.write("\tzones = {\n")
        for aid in sorted(used_zones):
            fh.write(f"\t\t[{aid}] = {lua_str(areas.get(aid, str(aid)))},\n")
        fh.write("\t},\n\t-- zone -> continent: 0 Eastern Kingdoms, 1 Kalimdor, an open-world map of its own\n")
        fh.write("\t-- (2991 Zephras Isle, named in continentNames), -1 elsewhere\n\tzoneContinent = {\n")
        for aid in sorted(used_zones):
            # (a map with no name here -- The Drowned City's 2970 since the newer area table -- is elsewhere: the
            # Continent filter lists only the named ones)
            cont = continent_of.get(aid, -1)
            fh.write(f"\t\t[{aid}] = {cont if cont in continent_names else -1},\n")
        fh.write("\t},\n\tcontinentNames = { " + ", ".join(f"[{c}] = {lua_str(n)}" for c, n in sorted(continent_names.items())) + " },\n")
        fh.write("\t-- instance -> { min level, max level } from Wowhead's zone list, for sorting dungeons by their level\n\tdungeonLevel = {\n")
        for did in sorted(used_dungeons):
            lo, hi = load_wowhead_zones.levels.get(did, (0, 0))
            fh.write(f"\t\t[{did}] = {{ {lo}, {hi} }},\n")
        fh.write("\t},\n\traids = {\n")
        for did in sorted(used_dungeons):
            if did in raids:
                fh.write(f"\t\t[{did}] = true,\n")
        fh.write("\t},\n\tevents = {\n")
        for cat in sorted(set(EVENTS)):
            fh.write(f"\t\t[{cat}] = {lua_str(EVENTS[cat])},\n")
        fh.write("\t},\n\tdungeons = {\n")
        for did in sorted(used_dungeons):
            fh.write(f"\t\t[{did}] = {lua_str(used_dungeons[did])},\n")
        fh.write("\t},\n")
        fh.write("\t-- instance entrances: dungeon (key into dungeons, 0 unknown), name, continent, world x, world y,\n")
        fh.write("\t-- zone (area id, build-time guess), map x, map y, kind (1 dungeon, 2 raid),\n")
        fh.write("\t-- side (only on a door one faction uses: 1 Alliance, 2 Horde)\n\tentrances = {\n")
        for e in entrances:
            did, name, cont, wx, wy, zone, px, py, kind, side = e
            side = f",{side}" if side else ""
            fh.write(f"\t\t{{{did},{lua_str(name)},{cont},{wx},{wy},{zone},{px},{py},{kind}{side}}},\n")
        fh.write("\t},\n")
        fh.write("\t-- transports: kind (1 boat, 2 zeppelin, 3 portal, 4 tram, 5 airship), faction (0 neutral, 1 Alliance, 2 Horde),\n")
        fh.write("\t-- label, dock name,\n")
        fh.write("\t-- continent, world x, world y, zone (build-time guess), map x, map y, destination continent, world x, world y,\n")
        fh.write("\t-- expected seconds to the next dock, the wait included (0: not known -- a portal, the tram);\n")
        fh.write("\t-- (a boat, a zeppelin, an airship) its course { x, y, ... }: the path's world yards from this dock while it stays on\n")
        fh.write("\t-- this map with no jump, to the next dock or out of the harbour; the side its arc over the sea bends\n")
        fh.write("\t-- to without a whole course (1, -1: the left normal of the way to the next dock, y down; 0 none)\n")
        fh.write("\ttransports = {\n")
        for t in transports:
            fh.write(transport_row(t))
        fh.write("\t},\n")
        fh.write("\t-- flight points: [id] = { name, continent, world x, world y, faction (0 both, 1 Alliance, 2 Horde) }\n\ttaxiNodes = {\n")
        for nid in sorted(taxi_nodes):
            name, cont, wx, wy, faction = taxi_nodes[nid]
            fh.write(f"\t\t[{nid}] = {{{lua_str(name)},{cont},{wx},{wy},{faction}}},\n")
        fh.write("\t},\n\t-- services: kind (repair, mailbox, innkeeper, auction, banker, trainer, vendor, stable,\n")
        fh.write("\t-- and the crafting stations: anvil, forge, cookfire, moonwell), name, subname,\n")
        fh.write("\t-- side (0 both, 1 Alliance, 2 Horde), continent (world map id), world x, world y;\n")
        fh.write("\t-- a vendor row adds the restock families it sells (d drink, f food, a arrows, b bullets, r class reagents)\n")
        fh.write("\t-- and the best required level it sells of each of d, f, a, b (\"d45f35\"; none: no field)\n")
        fh.write("\tservices = {\n")
        # (2.1.50) the stable masters, the newest kind, after every older row (in their own order), so the rows of the
        # files before it stay as they were, a new kind added at the end (v140/data A5); the demon trainers after them, then the crafting stations
        stations = {kind for kind, _ in STATIONS.values()}

        def newer(r):
            return 3 if r[0] in stations else 2 if r[2].lower() == DEMON_TRAINER else 1 if r[0] == "stable" else 0
        for row in sorted(services, key=newer):
            kind, name, sub, side, cont, wx, wy = row[:7]
            extra = "".join("," + lua_str(v) for v in row[7:])
            fh.write(f"\t\t{{{lua_str(kind)},{lua_str(name)},{lua_str(sub)},{side},{cont},{wx},{wy}{extra}}},\n")
        fh.write("\t},\n")
        fh.write(restock_block(restock_items))
        fh.write("\t-- class trainers: [class] = { the levels at which a class trainer has new spells }\n\ttrainerLevels = {\n")
        for cls, lvls in trainer_levels.items():
            fh.write(f"\t\t{cls} = {{ {','.join(str(v) for v in lvls)} }},\n")
        fh.write("\t},\n\t-- flight links: from id, to id, seconds in the air\n\ttaxiPaths = {\n")
        for a, b, secs in taxi_paths:
            fh.write(f"\t\t{{{a},{b},{secs}}},\n")
        fh.write("\t},\n\tchains = {\n")
        for cid in sorted(chain_names):
            fh.write(f"\t\t[{cid}] = {lua_str(chain_names[cid])},\n")
        fh.write("\t},\n")
        fh.write("\t-- what the game asks before it offers a quest (classic-db's quest_template; a quest of Forever's own:\n")
        fh.write("\t-- the quest before it in Wowhead's series). after: [quest] = the quest to do first, or a list of which\n")
        fh.write("\t-- any one will do (a negative id: that quest in the log instead; a list inside: all of those);\n")
        fh.write("\t-- races: [quest] = race mask, when narrower than a faction (1 Human, 2 Orc, 4 Dwarf, 8 Night Elf,\n")
        fh.write("\t-- 16 Undead, 32 Tauren, 64 Gnome, 128 Troll); skills: [quest] = { skill line, skill }; reps: [quest] =\n")
        fh.write("\t-- { faction, at least, faction, below } (0 for none); maxLevel: [quest] = level above which it is\n")
        fh.write("\t-- no longer offered; breadcrumbs: [quest] = the quest it leads to (gone once that one is taken or done);\n")
        fh.write("\t-- exclusive: quests of which only one can be done (one taken or done, the rest are gone);\n")
        fh.write("\t-- nextChain: [quest] = the next quest of its chain (gone once that one is taken or done); crumbsTo:\n")
        fh.write("\t-- [quest] = the breadcrumbs leading to it (not offered while one is in the log); cond: [quest] = the\n")
        fh.write("\t-- server's condition as a tree: {\"and\", ...} {\"or\", ...} {\"not\", x}, leaves {8, quest, rev} rewarded,\n")
        fh.write("\t-- {9, quest, rev} taken, {19, quest} available, {23, item, count, rev} items (bank too; rev: fewer than),\n")
        fh.write("\t-- {1, spell, rev} the player's aura, {0} cannot tell (never hides a quest)\n")
        fh.write("\tneeds = {\n\t\tafter = {\n")
        for qid, alts in sorted(needs["after"].items()):
            fh.write(f"\t\t\t[{qid}] = {lua_after(alts)},\n")
        fh.write("\t\t},\n\t\traces = {\n")
        for qid, mask in sorted(needs["races"].items()):
            fh.write(f"\t\t\t[{qid}] = {mask},\n")
        fh.write("\t\t},\n\t\tskills = {\n")
        for qid, (skill, value) in sorted(needs["skills"].items()):
            fh.write(f"\t\t\t[{qid}] = {{{skill},{value}}},\n")
        fh.write("\t\t},\n\t\treps = {\n")
        for qid, rep in sorted(needs["reps"].items()):
            fh.write(f"\t\t\t[{qid}] = {{{','.join(str(v) for v in rep)}}},\n")
        fh.write("\t\t},\n\t\tmaxLevel = {\n")
        for qid, lvl in sorted(needs["maxLevel"].items()):
            fh.write(f"\t\t\t[{qid}] = {lvl},\n")
        fh.write("\t\t},\n\t\tbreadcrumbs = {\n")
        for qid, target in sorted(needs["breadcrumbs"].items()):
            fh.write(f"\t\t\t[{qid}] = {target},\n")
        fh.write("\t\t},\n\t\texclusive = {\n")
        for members in needs["exclusive"]:
            fh.write(f"\t\t\t{{{','.join(str(m) for m in members)}}},\n")
        fh.write("\t\t},\n\t\tnextChain = {\n")
        for qid, nxt in sorted(needs["nextChain"].items()):
            fh.write(f"\t\t\t[{qid}] = {nxt},\n")
        fh.write("\t\t},\n\t\tcrumbsTo = {\n")
        for qid, crumbs in sorted(needs["crumbsTo"].items()):
            fh.write(f"\t\t\t[{qid}] = {{{','.join(str(c) for c in sorted(crumbs))}}},\n")
        fh.write("\t\t},\n\t\tcond = {\n")
        for qid, tree in sorted(needs["cond"].items()):
            fh.write(f"\t\t\t[{qid}] = {lua_tree(tree)},\n")
        fh.write("\t\t},\n\t},\n\tclasses = {\n")
        for mask, cls in sorted(CLASSES.items()):
            fh.write(f"\t\t[{mask}] = {lua_str(cls)},\n")
        fh.write("\t},\n\tquests = {\n")
        for r in rows:
            qid, title, level, req, side, cls, qz, gz, gname, gx, gy, kind, event, chain, dungeon, attunement, prev, wc, wx, wy, npc, ename, enpc, ezone, ec, ex, ey, origin = r
            fh.write(f"\t\t{{{qid},{lua_str(title)},{level},{req},{side},{cls},{qz},{gz},{lua_str(gname)},{gx},{gy},{kind},{event},{chain},{dungeon},{attunement},{prev},{wc},{wx},{wy},{npc},{lua_str(ename)},{enpc},{ezone},{ec},{ex},{ey},{origin}}},\n")
        fh.write("\t},\n}\n")
    if not args.with_quests:
        drop_quest_parts(os.path.abspath(args.out))
    log("client tables: " + ", ".join(f"{name} {build}" for name, build in sorted(db2.used.items())))
    log(f"wrote {args.out}: {len(rows)} quests, {len(used_zones)} zones")
    for k, v in sorted(stats.items()):
        log(f"  {k}: {v}")


if __name__ == "__main__":
    main()
