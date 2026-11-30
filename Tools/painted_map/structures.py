"""The painted map's structures (2.1.98; the user, 2026-11-28: "there is a lot of points of interest missing on the
map, like the dock in booty bay, some cave entrances, stormwind is looking a bit mushy etc, i want to have a more
detailed map", "bridges aswell"; their yes to the sketch claude.ai/artifact/MjE2mAFFs6FJg9Fzuy5CdP;
docs/plans/painted-map-detail.md): every placed building model's (WMO's) real footprint seen from above, and every
structure doodad's (M2's: bridges, docks, walls, tents, huts ... structural()) -- its own triangles from above
(2.1.104; its box when its skin is not exported), on the terrain grid at the client's minimap's own sharpness
(TP: 512 px a terrain tile, 1.04 yards a pixel). The map lets the client's minimap picture through exactly there at
runtime (by file ID: no Blizzard pixels ship, only these masks).

A building: its parts' rendered triangles (group files, the root's GFID; collision-only triangles left out), placed by
the game's convention (CONV: every part box lands on its placement's own box, median error 0.00 yd). The ground
decides what shows from above, never the indoor flag (Stormwind lights 280 of its 289 parts as an inside): a part
wholly more than UNDER yards under the ground beneath it is underground (cave rooms, cellars); a part's triangles more
than DEEP yards under it go too (a cave's tunnel), its canal beds and mouths stay.

    footprints(wmap, tiles, cache_dir) -> {(tx, ty): its mask file}   (uint8 PNG, TP x TP; computed once, kept)
"""
import math
import os
import re
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.dirname(HERE))
import gamefiles as G  # noqa: E402

ROOTS = os.path.join(G.EXPORT, "wmo_root_raw")
GROUPS = os.path.join(G.EXPORT, "wmo_group_raw")
TP = 512
CONV = (0, 1, 270, 1)
DEEP = 8.0
UNDER = 2.0
# the doodads that are structures of a kind a player walks on or by: by their file's name
DOODADS = re.compile(r"bridge|dock|pier|boardwalk|walkway|plank|gangplank|jetty|wharf")
# (2.1.104; the user's screenshot of Powderfuse Port in Riverglades, where the boat docks: "normaly that settlement has
# walls around it which are not drawn on our map") walls, fences and gates -- the goblin walls round the port,
# Theramore's and Gilneas' stone walls, palisades, field fences -- are small models of their own, in no building: by
# their name too ("wall" not Dustwallow's; never a wall's decorations: torches, banners ...). 188 models, ~21000 placed
WALLS = re.compile(r"wall(?!ow)|palisade|fence|rampart|barricade|stockade|gate")
WALL_NOT = re.compile(r"torch|sconce|lamp|shelf|banner|map|hang|sign|plaque|mount|candle|lantern|painting|tapestry|"
                      r"shield|weapon|rack|scroll|flag|light|clock|mirror|trophy|vine|ivy|moss|web|crack|decal")
# (2.1.104; the user: "check the whole map for missing structures, walkable paths and everything that we are missing,
# we dont want to confuse people") every placed model the masks left out, ranked by its footprint: the camps and small
# buildings are models too, in no building -- tents, huts, the ogres' mound huts, tauren windbreaks, windmills,
# farmhouses, sheds, stables, towers, Ironforge's fortress and battlement pieces, ruins, shrines, gazebos, market
# stalls, crypts, roosts (the flight masters'), shipwrecks, stairs and ladders, hives and insect mounds, pylons,
# statues, fountains, stake barricades (outposts), the giant thorn vines round Razorfen and in Mulgore (walls of
# thorn a player walks round or under; not Stranglethorn, not a thorn bush). By their name, never their effects
# (smoke, beams, auras, swarms), and only with a footprint of MIN_AREA square yards or more (no bricks, bottles, dirt
# heaps). Carts, wagons, totems,
# bones, crops and rocks stay painted. (Forever's own models have no names: its towns' buildings are buildings (WMOs),
# taken already; its nameless doodads are its trees and their spikes and trims.)
BUILDINGS = re.compile(r"tent(?!acle)|(?<![st])hut(?!ter)|pavil+ion|windbreak|windmill|farmhouse|lighthouse|"
                       r"outhouse|shack|(?<!extingui)(?<!cra)shed|barn(?!acle)|(?<!s)hovel|lodge|cabin|tower|"
                       r"fortress|battlement|outpost|ogrepost|ruin|shrine|temple|gaze+bo|gazibo|stable|silo|"
                       r"scaffold|stair|ladder|archway|lean-?to|crypt|mausoleum|marketstall|marketshade|moundrock|"
                       r"insectmound|termitemound|roost|shipwreck|destroyerwreck|pylon|smallhive|fountain|statue|"
                       r"woodspikes|(?<!strangle)thorn\d")
BUILD_NOT = re.compile(r"smoke|beam|aura|particle|swarm|hanging|steam|machinery|bottle|brick|fx|spell|glow|sparkle|"
                       r"fire|ember|mist|fog|bubble|grave|torch|banner|sign|rack|lamp|lantern|flag|candle|painting|"
                       r"catapult|ballista|bladethrower|cannon|wagon|cart")
MIN_AREA = 12.0
# (2.1.104; the user's screenshots of Steamwheedle Port in Tanaris and Powderfuse Port in Riverglades: "the Ship
# Location in Tanaris does not have its dock drawn on the map aswell as its destination location in riverglades")
# Forever's own docks are models with no name in the client's files, so no rule by name finds them: its dock
# platforms (three sizes), its plank walkways (two), its pilings and its gangplank -- by file ID, each seen from above
# (Steamwheedle Port, Powderfuse Port and the Riverglades coast: 31 platforms). Not its rowboat (7960268).
# (then the user: "check buildings") every nameless model of 12 square yards or more (173) drawn from above and the
# side, the unsure ones in place over the minimap: its wall line of slabs and posts (Kalimdor), the hex-tower town's
# curved bridge, walkway and ring platform (Riverglades), its tents and canopies, a small watchtower. Its trees,
# rocks, waterfalls, rubble, decals, poles, siege engines and boats stay out
FOREVER_IDS = {7539394, 7539395, 7539396, 7539397, 7539398, 7539399, 7960231,
               7708293, 7708304, 7708305, 7708306, 7708307,
               7765531, 7765532, 7765533,
               7571010, 7571011, 7571012, 7571080, 7571081,
               7960269}
VERSION = 7   # (a cached mask from another version is made again; 3: the walls; 4: the camps and small buildings;
#             5: the thorn vines; 6: Forever's own docks; 7: its other nameless structures)


def structural(name, area=None):
    """a doodad that is a structure: walked on or by (a bridge, a dock ...), a wall, fence or gate, or a camp's or
    town's small building (a tent, a hut, a windmill ...) of at least MIN_AREA square yards (its placed box; None:
    by its name alone)"""
    if DOODADS.search(name) or (WALLS.search(name) and not WALL_NOT.search(name)):
        return True
    return bool(BUILDINGS.search(name) and not BUILD_NOT.search(name) and (area is None or area >= MIN_AREA))


def chunks(data, start=0, end=None):
    return G.chunks(data, start, end)


_modf = {}


def placements(o0):
    """an obj0's buildings [(wmo id, uid, pos (E, H, S), rot)] and doodads [(model, uid, pos (E, H, S), rot, scale)]"""
    if o0 in _modf:
        return _modf[o0]
    data = open(os.path.join(G.EXPORT, "obj0_raw", "%d.adt" % o0), "rb").read()
    wmos, dds = [], []
    for tag, off, size in chunks(data):
        if tag == b"MODF":
            for k in range(size // 64):
                v = struct.unpack_from("<II3f3f3f3fHHHH", data, off + k * 64)
                if v[14] & 0x8:
                    wmos.append((v[0], v[1], v[2:5], v[5:8], (v[17] or 1024) / 1024.0))
        elif tag == b"MDDF":
            for k in range(size // 36):
                nid, uid, px, py, pz, rx, ry, rz, sc, fl = struct.unpack_from("<II3f3fHH", data, off + k * 36)
                if fl & 0x40:
                    dds.append((nid, uid, (px, py, pz), (rx, ry, rz), sc / 1024.0))
    _modf[o0] = (wmos, dds)
    return _modf[o0]


def root(fdid):
    """a root's parts: [(flags, group file id)]"""
    data = open(os.path.join(ROOTS, "%d.wmo" % fdid), "rb").read()
    mogi, gfid = [], []
    for tag, off, size in chunks(data):
        if tag == b"MOGI":
            mogi = [struct.unpack_from("<I", data, off + k * 32)[0] for k in range(size // 32)]
        elif tag == b"GFID":
            gfid = list(struct.unpack_from("<%dI" % (size // 4), data, off))
    return [(fl, gfid[i] if i < len(gfid) else 0) for i, fl in enumerate(mogi)]


def group_tris(gfid):
    """a part's rendered triangles in the building's own space: (m, 3, 3), or None"""
    path = os.path.join(GROUPS, "%d.wmo" % gfid)
    if not os.path.exists(path):
        return None
    data = open(path, "rb").read()
    for tag, off, size in chunks(data):
        if tag == b"MOGP":
            mopy = movi = movt = None
            for t2, o2, s2 in chunks(data, off + 68, off + size):
                if t2 == b"MOPY":
                    mopy = np.frombuffer(data, np.uint8, s2, o2).reshape(-1, 2)
                elif t2 == b"MOVI":
                    movi = np.frombuffer(data, np.uint16, s2 // 2, o2).reshape(-1, 3)
                elif t2 == b"MOVT":
                    movt = np.frombuffer(data, np.float32, s2 // 4, o2).reshape(-1, 3).astype(np.float64)
            if movi is None or movt is None or not len(movi):
                return None
            keep = np.ones(len(movi), bool) if mopy is None or len(mopy) != len(movi) else mopy[:, 1] != 0xFF
            return movt[movi[keep].astype(int)]
    return None


_parts = {}


def wmo_parts(wid):
    if wid not in _parts:
        out = []
        if os.path.exists(os.path.join(ROOTS, "%d.wmo" % wid)):
            for _fl, g in root(wid):
                t = group_tris(g) if g else None
                if t is not None and len(t):
                    out.append(t)
        _parts[wid] = out
    return _parts[wid]


def place(local, pos, rot, scale):
    """local points (n, 3: x, y, z up) -> placement space (E, H, S)"""
    ax, sy, yaw_off, ysign = CONV
    yaw = ysign * math.radians(rot[1]) + math.radians(yaw_off)
    x, y, z = local[:, 0] * scale, local[:, 1] * scale, local[:, 2] * scale
    if ax:
        x, y = y, x
    y = sy * y
    c, s = math.cos(yaw), math.sin(yaw)
    return np.stack([pos[0] + c * x - s * y, pos[1] + z, pos[2] - (s * x + c * y)], axis=1)


class Ground:
    """the terrain's height at placement points (E, S), from trace_terrain's continent grid"""
    def __init__(self, wmap):
        import trace_terrain as TT
        hg, _wg, self.gx0, self.gy0 = TT.continent_heights(wmap)
        self.h = np.where(np.isfinite(hg), hg, -1e9).astype(np.float32)

    def at(self, e, s):
        c = np.clip(np.round((e / G.TILE - self.gx0) * 128).astype(int), 0, self.h.shape[1] - 1)
        r = np.clip(np.round((s / G.TILE - self.gy0) * 128).astype(int), 0, self.h.shape[0] - 1)
        return self.h[r, c]


def shapes(wmap, tiles):
    """every structure's triangles in placement space (E, S), each building's and doodad's once: {(tx, ty): [(m, 3,
    2) arrays]} by the tiles their triangles touch, only for `tiles`"""
    want = set(tiles)
    maid = G.maid(wmap)
    ground = Ground(wmap)
    out = {}
    seen = set()
    names = None
    m2box = {}

    def add(tri2):
        # each triangle to every tile its box touches (a bridge across a tile line in both)
        tx0 = np.floor(tri2[:, :, 0].min(axis=1) / G.TILE).astype(int)
        tx1 = np.floor(tri2[:, :, 0].max(axis=1) / G.TILE).astype(int)
        ty0 = np.floor(tri2[:, :, 1].min(axis=1) / G.TILE).astype(int)
        ty1 = np.floor(tri2[:, :, 1].max(axis=1) / G.TILE).astype(int)
        for a in range(tx0.min(), tx1.max() + 1):
            for b in range(ty0.min(), ty1.max() + 1):
                if (a, b) not in want:
                    continue
                sel = (tx0 <= a) & (tx1 >= a) & (ty0 <= b) & (ty1 >= b)
                if sel.any():
                    out.setdefault((a, b), []).append(tri2[sel])

    near = {(tx + dx, ty + dy) for tx, ty in want for dx in (-1, 0, 1) for dy in (-1, 0, 1)}
    for t in sorted(near):
        if t not in maid:
            continue
        try:
            wmos, dds = placements(maid[t][1])
        except FileNotFoundError:
            continue
        for wid, uid, pos, rot, sc in wmos:
            if ("w", uid) in seen:
                continue
            seen.add(("w", uid))
            for tris in wmo_parts(wid):
                p = place(tris.reshape(-1, 3), pos, rot, sc).reshape(-1, 3, 3)
                mid = p.mean(axis=1)
                under = ground.at(mid[:, 0], mid[:, 2])
                if p[:, :, 1].max() < np.median(under) - UNDER:
                    continue
                keep = mid[:, 1] >= under - DEEP
                if keep.any():
                    add(p[keep][:, :, [0, 2]])
        if dds:
            if names is None:
                names = {}
            ids = [d[0] for d in dds if d[0] not in names]
            if ids:
                got = G.names(ids)
                for i in ids:
                    names[i] = got.get(i, "").rsplit("/", 1)[-1]
            for mid_, uid, pos, rot, sc in dds:
                ours = mid_ in FOREVER_IDS
                if ("d", uid) in seen or not (ours or structural(names.get(mid_, ""))):
                    continue
                seen.add(("d", uid))
                if mid_ not in m2box:
                    m2box[mid_] = (G.m2_box(mid_), G.m2_tris(mid_))
                b, tris = m2box[mid_]
                area = abs(b[3] - b[0]) * abs(b[4] - b[1]) * sc * sc if b else 0
                if not b or not (ours or structural(names.get(mid_, ""), area)):
                    continue
                if tris is not None and len(tris):
                    # (2.1.104) its own triangles seen from above: a tent, a windmill, a curved wall as drawn, never
                    # the ground round it in its box
                    add(place(tris.reshape(-1, 3), pos, rot, sc).reshape(-1, 3, 3)[:, :, [0, 2]])
                    continue
                corners = np.array([[b[0], b[1], 0], [b[3], b[1], 0], [b[3], b[4], 0], [b[0], b[4], 0]], float)
                p = place(corners, pos, rot, sc)[:, [0, 2]]
                add(np.stack([p[[0, 1, 2]], p[[0, 2, 3]]]))
    return out


def footprints(wmap, tiles, cache_dir):
    """the structure masks of `tiles` (terrain tiles (tx, ty)) that have any: {(tx, ty): PNG path}; kept in
    cache_dir (made again for another VERSION)"""
    import cv2
    from PIL import Image
    os.makedirs(cache_dir, exist_ok=True)
    stamp = os.path.join(cache_dir, "version.txt")
    fresh = os.path.exists(stamp) and open(stamp).read().strip() == str(VERSION)
    done = os.path.join(cache_dir, "tiles.txt")
    if fresh and os.path.exists(done):
        out = {}
        for line in open(done):
            tx, ty = [int(v) for v in line.split()]
            out[(tx, ty)] = os.path.join(cache_dir, "s_%d_%d.png" % (tx, ty))
        return out
    out = {}
    for (tx, ty), parts in shapes(wmap, tiles).items():
        mask = np.zeros((TP, TP), np.uint8)
        for tri in parts:
            px = (tri[:, :, 0] / G.TILE - tx) * TP
            py = (tri[:, :, 1] / G.TILE - ty) * TP
            poly = np.round(np.stack([px, py], axis=2) * 4).astype(np.int32)
            cv2.fillPoly(mask, list(poly), 255, lineType=cv2.LINE_8, shift=2)
        if mask.max() == 0:
            continue
        path = os.path.join(cache_dir, "s_%d_%d.png" % (tx, ty))
        Image.fromarray(mask).save(path)
        out[(tx, ty)] = path
    open(done, "w").write("".join("%d %d\n" % t for t in sorted(out)))
    open(stamp, "w").write(str(VERSION))
    return out
