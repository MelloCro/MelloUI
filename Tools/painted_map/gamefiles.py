"""Readers for the painted map (build.py; docs/plans/painted-map.md): a continent's tiles (its WDT's MAID), the ground's
texture layers (tex0 ADTs: MDID, MCLY, MCAL), the placed models (obj0 ADTs: MDDF, MODF), the models' sizes (their M2
header's bounding box) and file names from the simulator's listfile. The client's files stay local (WoWExport).
"""
import os
import re
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
from paths import WORKSPACE as WS  # noqa: E402
EXPORT = os.path.join(WS, "GameData", "WoWExport")
LISTFILES = [os.path.join(WS, "Software", "wowsim", "assets", "blizzard", "_forever-1.60.1.70425", "_work", n)
             for n in ("listfile-forever.csv", "listfile-wago.csv")]
WDT = os.path.join(EXPORT, "terrain_raw", "782779.wdt")
TILE = 1600.0 / 3.0
ZERO = 32.0 * TILE


def chunks(data, start=0, end=None):
    end = len(data) if end is None else end
    pos = start
    while pos + 8 <= end:
        tag = data[pos:pos + 4][::-1]
        size = struct.unpack_from("<I", data, pos + 4)[0]
        yield tag, pos + 8, size
        pos += 8 + size


WDTS = {1: WDT, 0: os.path.join(EXPORT, "terrain_raw", "775971.wdt"),
        2991: os.path.join(EXPORT, "terrain_raw", "7198644.wdt")}   # (Zephras Isle, its own world map)


def maid(wmap=1):
    """{(tx, ty): (root, obj0, tex0)} of a continent (1 Kalimdor, 0 the Eastern Kingdoms)"""
    data = open(WDTS[wmap], "rb").read()
    out = {}
    for tag, off, size in chunks(data):
        if tag == b"MAID":
            for i in range(size // 32):
                v = struct.unpack_from("<8I", data, off + i * 32)
                if v[0]:
                    ty, tx = divmod(i, 64)
                    out[(tx, ty)] = (v[0], v[1], v[3])
    return out


def names(ids):
    """{fdid: path} for the wanted ids"""
    want = set(ids)
    out = {}
    for lf in LISTFILES:
        if not os.path.exists(lf):
            continue
        with open(lf, encoding="utf-8", errors="replace") as f:
            for line in f:
                i = line.find(";")
                if i < 0:
                    continue
                try:
                    k = int(line[:i])
                except ValueError:
                    continue
                if k in want and k not in out:
                    out[k] = line[i + 1:].strip().lower()
        if len(out) == len(want):
            break
    return out


def _alpha(data, off, compressed, big):
    if compressed:
        out = bytearray()
        p = off
        while len(out) < 4096:
            b = data[p]
            p += 1
            n = b & 0x7F
            if b & 0x80:
                out += bytes([data[p]]) * n
                p += 1
            else:
                out += data[p:p + n]
                p += n
        return np.frombuffer(bytes(out[:4096]), np.uint8).reshape(64, 64), p - off
    if big:
        return np.frombuffer(data[off:off + 4096], np.uint8).reshape(64, 64), 4096
    raw = np.frombuffer(data[off:off + 2048], np.uint8)
    a = np.empty(4096, np.uint8)
    a[0::2] = (raw & 0x0F) * 17
    a[1::2] = (raw >> 4) * 17
    return a.reshape(64, 64), 2048


def tex0(fdid, big=True):
    """the tile's ground: (texture fdids, weights) with weights a (n, 1024, 1024) float32 array, row = south,
    column = east from the tile's north-west corner (each chunk's 64 x 64 alpha map in place)"""
    path = os.path.join(EXPORT, "tex0_raw", "%d.adt" % fdid)
    if not os.path.exists(path):
        return [], None
    data = open(path, "rb").read()
    texids = []
    mcnks = []
    for tag, off, size in chunks(data):
        if tag == b"MDID":
            texids = list(struct.unpack_from("<%dI" % (size // 4), data, off))
        elif tag == b"MCNK":
            mcnks.append((off, size))
    n = len(texids)
    W = np.zeros((n, 1024, 1024), np.float32)
    for ci, (off, size) in enumerate(mcnks[:256]):
        cy, cx = divmod(ci, 16)
        layers, mcal = [], None
        for tag, o, s in chunks(data, off, off + size):
            if tag == b"MCLY":
                for k in range(s // 16):
                    layers.append(struct.unpack_from("<IIIi", data, o + k * 16))
            elif tag == b"MCAL":
                mcal = (o, s)
        if not layers:
            continue
        rest = np.ones((64, 64), np.float32)
        ws = []
        for li in range(len(layers) - 1, 0, -1):          # the top layer covers the ones under it
            tid, flags, aoff, _ = layers[li]
            a, _ = _alpha(data, mcal[0] + aoff, flags & 0x200, big) if (mcal and flags & 0x100) else \
                (np.zeros((64, 64), np.uint8), 0)
            af = a.astype(np.float32) / 255.0
            ws.append((tid, af * rest))
            rest = rest * (1 - af)
        ws.append((layers[0][0], rest))
        ys, xs = cy * 64, cx * 64
        for tid, w in ws:
            if tid < n:
                W[tid, ys:ys + 64, xs:xs + 64] += w
    return texids, W


KINDS = [("tree", re.compile(r"tree|palm|pine|oak|willow|canopy|ashenvaletree|azsharatree|barrenstree")),
         ("bush", re.compile(r"bush|shrub|fern|cactus|thorn|plant|flower|grass|weed|brush")),
         ("rock", re.compile(r"rock|boulder|stone|cliff|spire|crag|pebble")),
         ]


SKIP = re.compile(r"bone|skull|spine|rib|critter|fish|bird|torch|light|barrel|crate|fence|seaweed|kelp|coral")


def kind_of(path):
    base = path.rsplit("/", 1)[-1]
    if SKIP.search(path):
        return "other"
    folder = path
    for k, rx in KINDS:
        if rx.search(base):
            return k
    for k, rx in KINDS:
        if rx.search(folder):
            return k
    return "other"


def obj0(fdid):
    """placed models: (doodads [(model, east_yd_from_zero, south_yd_from_zero, height, scale)], wmos [(model,
    (minE, minS, maxE, maxS))]) -- E/S are the placement axes: world y = ZERO - E, world x = ZERO - S"""
    data = open(os.path.join(EXPORT, "obj0_raw", "%d.adt" % fdid), "rb").read()
    mmdx, mmid, mwmo, mwid = b"", [], b"", []
    dd, wm = [], []
    for tag, off, size in chunks(data):
        if tag == b"MMDX":
            mmdx = data[off:off + size]
        elif tag == b"MMID":
            mmid = list(struct.unpack_from("<%dI" % (size // 4), data, off))
        elif tag == b"MWMO":
            mwmo = data[off:off + size]
        elif tag == b"MWID":
            mwid = list(struct.unpack_from("<%dI" % (size // 4), data, off))
        elif tag == b"MDDF":
            for k in range(size // 36):
                nid, uid, px, py, pz, rx, ry, rz, sc, fl = struct.unpack_from("<II3f3fHH", data, off + k * 36)
                if fl & 0x40:
                    model = nid
                else:
                    try:
                        s = mmid[nid]
                        model = mmdx[s:mmdx.index(b"\0", s)].decode("latin-1").lower()
                    except (IndexError, ValueError):
                        model = None
                dd.append((model, px, pz, py, sc / 1024.0))
        elif tag == b"MODF":
            for k in range(size // 64):
                v = struct.unpack_from("<II3f3f3f3fHHHH", data, off + k * 64)
                nid, fl = v[0], v[14]
                if fl & 0x8:
                    model = nid
                else:
                    try:
                        s = mwid[nid]
                        model = mwmo[s:mwmo.index(b"\0", s)].decode("latin-1").lower()
                    except (IndexError, ValueError):
                        model = None
                mn, mx = v[8:11], v[11:14]
                wm.append((model, (mn[0], mn[2], mx[0], mx[2])))
    return dd, wm



def liquids(root_fdid):
    """(2.1.98; the user: "Felwood water is normally green colour, make sure that the water colours are accurate,
    ungoro crater has lava etc.") a root ADT's liquids: a 16 x 16 array of the client's LiquidType IDs, each chunk's
    top layer (MH2O: 256 headers -- instances' offset, layer count, attributes' offset -- each instance its liquid
    type first, then its min and max height); 0 where none"""
    out = np.zeros((16, 16), np.int32)
    path = os.path.join(EXPORT, "terrain_raw", "%d.adt" % root_fdid)
    if not os.path.exists(path):
        return out
    data = open(path, "rb").read()
    for tag, off, size in chunks(data):
        if tag != b"MH2O":
            continue
        for i in range(256):
            o_inst, n_layers, _ = struct.unpack_from("<III", data, off + i * 12)
            if not (n_layers and o_inst):
                continue
            top, kind = -1e9, 0
            for k in range(n_layers):
                try:
                    lt, _lvf, _mn, mx = struct.unpack_from("<HHff", data, off + o_inst + k * 24)
                except struct.error:
                    break
                if mx > top:
                    top, kind = mx, lt
            out[i // 16, i % 16] = kind
    return out


def m2_box(fdid):
    """a model's bounding box (min x, y, z, max x, y, z; z up) from its header, or None"""
    path = os.path.join(EXPORT, "m2_raw", "%d.m2" % fdid)
    if not os.path.exists(path):
        return None
    data = open(path, "rb").read()
    off = 0
    if data[:4] == b"MD21":
        off = 8
    if data[off:off + 4] != b"MD20":
        return None
    return struct.unpack_from("<6f", data, off + 160)


def m2_tris(fdid):
    """(2.1.104) a model's rendered triangles in its own space ((m, 3, 3): x, y, z up), from its vertices and its first
    skin file (m2_skin_raw, by the model's SFID), or None (no skin exported, no geometry)"""
    path = os.path.join(EXPORT, "m2_raw", "%d.m2" % fdid)
    if not os.path.exists(path):
        return None
    data = open(path, "rb").read()
    if data[:4] != b"MD21":
        return None
    sfid = None
    for tag, off, size in chunks(data):   # (a model's chunk tags stand as read, an ADT's reversed: chunks turns them)
        if tag == b"DIFS" and size >= 4:
            sfid = struct.unpack_from("<I", data, off)[0]
    skin_path = os.path.join(EXPORT, "m2_skin_raw", "%d.skin" % (sfid or 0))
    if not sfid or not os.path.exists(skin_path):
        return None
    md = 8
    nvert, overt = struct.unpack_from("<II", data, md + 0x3C)
    if not nvert:
        return None
    verts = np.frombuffer(data, np.uint8, nvert * 48, md + overt).reshape(nvert, 48)[:, :12].copy()
    verts = verts.view(np.float32).reshape(nvert, 3).astype(np.float64)
    skin = open(skin_path, "rb").read()
    if skin[:4] != b"SKIN":
        return None
    nlook, olook, nidx, oidx = struct.unpack_from("<IIII", skin, 4)
    if not nidx:
        return None
    look = np.frombuffer(skin, np.uint16, nlook, olook).astype(int)
    idx = np.frombuffer(skin, np.uint16, nidx - nidx % 3, oidx).astype(int)
    tri = look[np.clip(idx, 0, nlook - 1)]
    return verts[np.clip(tri, 0, nvert - 1)].reshape(-1, 3, 3)
