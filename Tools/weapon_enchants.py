"""The items that put a timed enchant back on a weapon (a poison, an oil, a sharpening stone or a weightstone), from
the Forever client's own tables, as the Lua table Modules/Widgets.lua keeps (WEAPON_ITEMS: [enchant id] = { item id,
... }). IDs only: the names are read from the game at run time.

The tables come from wow.export (see the wow-export notes; they stay local, nothing extracted ships):
SpellEffect (effect 54 "enchant item temporary", and 360, this client's poisons), SpellItemEnchantment (its
Duration: a timed one), ItemEffect + ItemXItemEffect (the item whose use casts the spell) and ItemSparse (only items
this client has). Left out: fishing lures, a recipe's imbue, the runecarving test items and a shield's coating.

    python Tools/weapon_enchants.py [--db2 F:/Download-Backup/Project Web/MelloUI/Workspace/GameData/WoWExport/db2]   prints the Lua table
"""
import argparse
import collections
import csv
import os

SKIP_ENCHANT = ("Fishing Lure",)
SKIP_ITEM = ("Formula:", "Runecarving Test", "Conductive Shield Coating")


def rows(d, name):
    with open(os.path.join(d, name + ".csv"), encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def table(d):
    enchant_of_spell = {int(r["SpellID"]): int(r["EffectMiscValue_0"])
                        for r in rows(d, "SpellEffect") if r["Effect"] in ("54", "360")}
    enchants = {int(r["ID"]): r for r in rows(d, "SpellItemEnchantment")}
    effect_spell = {int(r["ID"]): int(r["SpellID"]) for r in rows(d, "ItemEffect")}
    names = {int(r["ID"]): r["Display_lang"] for r in rows(d, "ItemSparse")}
    out = collections.defaultdict(set)
    for r in rows(d, "ItemXItemEffect"):
        item = int(r["ItemID"])
        enchant = enchant_of_spell.get(effect_spell.get(int(r["ItemEffectID"]), -1))
        info = enchants.get(enchant or -1)
        if not info or int(info["Duration"] or 0) <= 1 or item not in names:
            continue
        if info["Name_lang"].startswith(SKIP_ENCHANT) or names[item].startswith(SKIP_ITEM):
            continue
        out[enchant].add(item)
    return {e: sorted(v) for e, v in out.items()}, names


def spells(d):
    """(2.1.105) The class spells that put a timed enchant on a weapon themselves -- a shaman's imbues (Rockbiter,
    Flametongue, Frostbrand, Windfury Weapon, every rank) -- as Modules/Widgets.lua's BUFF.SPELLS: [enchant id] = { spell
    id, ... }. The same effects (54, 360) cast by no item and learned by a class (SkillLineAbility's ClassMask)."""
    enchant_of_spell = {int(r["SpellID"]): int(r["EffectMiscValue_0"])
                        for r in rows(d, "SpellEffect") if r["Effect"] in ("54", "360")}
    enchants = {int(r["ID"]): r for r in rows(d, "SpellItemEnchantment")}
    by_item = {int(r["SpellID"]) for r in rows(d, "ItemEffect")}
    learned = {int(r["Spell"]) for r in rows(d, "SkillLineAbility") if int(r["ClassMask"] or 0) != 0}
    names = {int(r["ID"]): r["Name_lang"] for r in rows(d, "SpellName")}
    out = collections.defaultdict(set)
    for spell, enchant in enchant_of_spell.items():
        info = enchants.get(enchant)
        if spell in by_item or spell not in learned or not info or int(info["Duration"] or 0) <= 1:
            continue
        out[enchant].add(spell)
    return {e: sorted(v) for e, v in out.items()}, names


# (2.1.105) an item's inventory type -> the gear slots it goes in; a weapon subclass -> the slots (one hand: both hands,
# two hands: the main hand, ranged: the ranged slot); an armor subclass 6 (a shield): the off hand
INV_SLOTS = {1: [1], 2: [2], 3: [3], 4: [4], 5: [5], 6: [6], 7: [7], 8: [8], 9: [9], 10: [10], 11: [11, 12],
             12: [13, 14], 13: [16, 17], 14: [17], 15: [18], 16: [15], 17: [16], 20: [5], 21: [16], 22: [17],
             23: [17], 25: [18], 26: [18]}
ONE_HAND, TWO_HAND, RANGED = {0, 4, 7, 13, 15}, {1, 5, 6, 8, 10}, {2, 3, 16, 18, 19}
SKIP_GEAR = ("QAEnchant", "Test ", "[PH]")


def bits(mask):
    return [b for b in range(32) if mask >> b & 1]


def gear(d):
    """(2.1.105; the user: "where people can select a gear slot and set a enchant that they want to have on that slot")
    The permanent enchants a player can put on gear, as Modules/Widgets.lua's GEAR.ENCHANTS: [enchant id] = { source,
    slot, ... } -- the source an Enchanting spell's ID (its name read in game) or minus the item's ID that puts it on (an
    arcanum, a kit, a scope, a signet: the item's name), `t` the enchant's own text for an item's (told apart where two
    share one item name). Forever's own only: spell IDs under 30000 (memory forever-has-sod-content), an Enchanting
    spell (skill line 333) or one a real item casts; no QA, test or placeholder ones, no fishing line. Needs
    SpellEquippedItems (fetched from wago.tools by build: Workspace/GameData/WoWExport/forever_71139/db2)."""
    names = {int(r["ID"]): r["Name_lang"] for r in rows(d, "SpellName")}
    enchants = {int(r["ID"]): r for r in rows(d, "SpellItemEnchantment")}
    equipped = {int(r["SpellID"]): r for r in rows(d, "SpellEquippedItems")}
    effect_spell = {int(r["ID"]): int(r["SpellID"]) for r in rows(d, "ItemEffect")}
    items = {int(r["ID"]): r["Display_lang"] for r in rows(d, "ItemSparse")}
    item_of = collections.defaultdict(list)
    for r in rows(d, "ItemXItemEffect"):
        spell = effect_spell.get(int(r["ItemEffectID"]))
        item = int(r["ItemID"])
        if spell and item in items and not items[item].startswith(SKIP_GEAR):
            item_of[spell].append(item)
    enchanting = {int(r["Spell"]) for r in rows(d, "SkillLineAbility") if r["SkillLine"] == "333"}
    out = {}
    for r in rows(d, "SpellEffect"):
        if r["Effect"] != "53":
            continue
        spell, enchant = int(r["SpellID"]), int(r["EffectMiscValue_0"])
        info, eq, name = enchants.get(enchant), equipped.get(spell), names.get(spell, "")
        if spell >= 30000 or not info or int(info["Duration"] or 0) != 0 or not eq:
            continue
        if name.startswith(SKIP_GEAR) or "Fishing" in name or "Fishing" in info["Name_lang"]:
            continue
        if spell in enchanting:
            source, text = spell, None
        elif item_of.get(spell):
            source, text = -min(item_of[spell]), info["Name_lang"]
        else:
            continue
        cls, inv, sub = int(eq["EquippedItemClass"]), int(eq["EquippedItemInvTypes"]), int(eq["EquippedItemSubclass"])
        slots = set()
        for t in bits(inv):
            slots.update(INV_SLOTS.get(t, []))
        if not inv and cls == 2:
            subs = set(bits(sub))
            if subs & ONE_HAND:
                slots.update([16, 17])
            if subs & TWO_HAND:
                slots.add(16)
            if subs & RANGED:
                slots.add(18)
        if not inv and cls == 4 and 6 in bits(sub):
            slots.add(17)
        if not slots or "$" in (text or ""):
            text = None if text and "$" in text else text
        if slots and enchant not in out:
            out[enchant] = (source, sorted(slots), text)
    return out, names, items


def gear_lua(t, names, items):
    lines = []
    for e in sorted(t):
        source, slots, text = t[e]
        who = names.get(source) if source > 0 else items.get(-source)
        extra = (', t = "%s"' % text.replace('"', '\\"')) if text else ""
        lines.append("\t\t[%d] = { %d, %s%s },   -- %s" % (e, source, ", ".join(str(s) for s in slots), extra, who))
    return "\n".join(lines)


def leads(d):
    """(2.1.106) What an item's use leaves on you when that is not the use's own spell -- food: the use is "Nutritious
    Food", the buff that stays "Well Fed" -- as Modules/Widgets.lua's BUFF.LEADS: [the use's spell] = the spell of the
    buff that stays. A use (ItemEffect's trigger type 0, an item this client has) with a periodic trigger aura (23,
    227) whose triggered spell puts an aura on (effect 6); left out where both carry one name. Every other item's
    buff is its use's own spell, read from the game."""
    periodic = ("23", "227")
    items = {int(r["ID"]): r["Display_lang"] for r in rows(d, "ItemSparse")}
    use = {int(r["ID"]): r for r in rows(d, "ItemEffect")}
    names = {int(r["ID"]): r["Name_lang"] for r in rows(d, "SpellName")}
    effects = collections.defaultdict(list)
    for r in rows(d, "SpellEffect"):
        effects[int(r["SpellID"])].append(r)
    out, of = {}, {}
    for r in rows(d, "ItemXItemEffect"):
        item, e = int(r["ItemID"]), use.get(int(r["ItemEffectID"]))
        if not e or item not in items or e["TriggerType"] != "0":
            continue
        spell = int(e["SpellID"])
        for fx in effects.get(spell, []):
            to = int(fx["EffectTriggerSpell"] or 0)
            if fx["Effect"] == "6" and fx["EffectAura"] in periodic and to and names.get(to) != names.get(spell) \
                    and any(g["Effect"] == "6" and g["EffectAura"] not in periodic for g in effects.get(to, [])):
                out[spell] = to
                of.setdefault(spell, items[item])
    return out, names, of


def stats(d):
    """(2.1.106; the user: "Scroll of Intellect and Arcane Intellect cant be on together, neither does elixir of wisdom,
    those 3 collide with eachother") The plain single-stat buffs a player casts or uses -- a scroll's, an elixir's, a
    class's (Arcane Intellect, Power Word: Fortitude, Divine Spirit) -- by the stat they raise, as Modules/Widgets.lua's
    BUFF.STATS: [stat] = { spell, ... } (0 strength, 1 agility, 2 stamina, 3 intellect, 4 spirit). This client keeps one
    of a stat on at a time. A spell with exactly one effect, an aura raising one stat (effect 6, aura 29, a positive
    amount), learned by a class (SkillLineAbility's ClassMask) or cast by an item's use; a buff with any other effect
    beside it (Mark of the Wild, a familiar) or left by food is not among them."""
    names = {int(r["ID"]): r["Name_lang"] for r in rows(d, "SpellName")}
    items = {int(r["ID"]) for r in rows(d, "ItemSparse")}
    use = {int(r["ID"]): r for r in rows(d, "ItemEffect")}
    by_item = set()
    for r in rows(d, "ItemXItemEffect"):
        e = use.get(int(r["ItemEffectID"]))
        if e and e["TriggerType"] == "0" and int(r["ItemID"]) in items:
            by_item.add(int(e["SpellID"]))
    learned = {int(r["Spell"]) for r in rows(d, "SkillLineAbility") if int(r["ClassMask"] or 0) != 0}
    effects = collections.defaultdict(list)
    for r in rows(d, "SpellEffect"):
        effects[int(r["SpellID"])].append(r)
    out = collections.defaultdict(list)
    for spell, fx in effects.items():
        if len(fx) != 1 or fx[0]["Effect"] != "6" or fx[0]["EffectAura"] != "29":
            continue
        stat = int(fx[0]["EffectMiscValue_0"])
        if 0 <= stat <= 4 and float(fx[0]["EffectBasePointsF"] or 0) > 0 and (spell in learned or spell in by_item):
            out[stat].append(spell)
    return {s: sorted(v) for s, v in out.items()}, names


def stats_lua(t, names):
    out = []
    for stat in sorted(t):
        line = "\t\t--"
        for name in sorted({names.get(s, "?") for s in t[stat]}):
            if len(line) + len(name) + 2 > 112:
                out.append(line)
                line = "\t\t--"
            line += " %s," % name
        out.append(line.rstrip(","))
        line = "\t\t[%d] = {" % stat
        for spell in t[stat]:
            if len(line) + len(str(spell)) + 2 > 112:
                out.append(line)
                line = "\t\t\t"
            line += " %d," % spell if not line.endswith("\t") else "%d," % spell
        out.append(line + " },")
    return "\n".join(out)


def leads_lua(t, names, of):
    out = []
    for spell in sorted(t):
        out.append("\t\t[%d] = %d,   -- %s -> %s (%s)" % (spell, t[spell], names.get(spell, "?"),
                                                         names.get(t[spell], "?"), of[spell]))
    return "\n".join(out)


def lua(t, names):
    lines = []
    for e in sorted(t):
        lines.append("\t[%d] = { %s },   -- %s" % (e, ", ".join(str(i) for i in t[e]),
                                                 ", ".join(names[i] for i in t[e])))
    return "\n".join(lines)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--db2", default=r"F:/Download-Backup/Project Web/MelloUI/Workspace/GameData/WoWExport/db2")
    ap.add_argument("--spells", action="store_true", help="the class spells' table (BUFF.SPELLS) instead of the items'")
    ap.add_argument("--gear", action="store_true", help="the permanent gear enchants' table (GEAR.ENCHANTS); needs "
                    "SpellEquippedItems: --db2 F:/Download-Backup/Project Web/MelloUI/Workspace/GameData/WoWExport/forever_71139/db2")
    ap.add_argument("--leads", action="store_true", help="the buff an item's use leaves when not its own spell "
                    "(BUFF.LEADS: food's Well Fed)")
    ap.add_argument("--stats", action="store_true", help="the plain single-stat buffs by their stat (BUFF.STATS)")
    a = ap.parse_args()
    if a.stats:
        t, names = stats(a.db2)
        print(stats_lua(t, names))
        print("-- %d spells" % sum(len(v) for v in t.values()))
        return
    if a.leads:
        t, names, of = leads(a.db2)
        print(leads_lua(t, names, of))
        print("-- %d uses" % len(t))
        return
    if a.gear:
        t, names, items = gear(a.db2)
        print(gear_lua(t, names, items))
        print("-- %d enchants" % len(t))
        return
    if a.spells:
        t, names = spells(a.db2)
        print(lua(t, names))
        print("-- %d enchants, %d spells" % (len(t), sum(len(v) for v in t.values())))
        return
    t, names = table(a.db2)
    print(lua(t, names))
    print("-- %d enchants, %d items" % (len(t), sum(len(v) for v in t.values())))


if __name__ == "__main__":
    main()
