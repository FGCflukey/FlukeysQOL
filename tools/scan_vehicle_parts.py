"""
Lists vehicle part items that no CarPartRepair kit can fix yet.

Run after subscribing to a new vehicle mod:
    python tools/scan_vehicle_parts.py

It reads every vehicle script (vanilla + subscribed Workshop mods), collects
the items that can be installed as car parts, and checks each one against
  - the keyword rules in CarPartRepair_Util.lua (Door, Hood, Tire, ...)
  - the exact list in CarPartRepair_PartList.lua
Parts are printed grouped by mod, in two lists:
  - removable parts no kit covers  -> copy into CarPartRepair_PartList.lua
  - parts that can't be removed from the vehicle (trunks, some tanks) and
    have no fixing recipe anywhere -> add to Vehicle_InPlace_Fixes.txt
    (the kits only repair parts in your inventory)

Windows, seats, lights, batteries, radios, glove boxes, bags and similar are
hidden by default (they have their own fixes). Use --all to show everything.

It also warns about names in CarPartRepair_PartList.lua that match no item at
all (typos, or a mod that is no longer subscribed).

Paths: edit GAME / WORKSHOP below if Steam lives somewhere else.
"""
import os, re, sys, collections

GAME = r"C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid\media\scripts"
WORKSHOP = r"C:\Program Files (x86)\Steam\steamapps\workshop\content\108600"
HERE = os.path.dirname(os.path.abspath(__file__))
OURS = os.path.join(HERE, "..", "FlukeysQOL", "42", "media", "scripts")
PARTLIST = os.path.join(HERE, "..", "FlukeysQOL", "42", "media", "lua", "shared", "CarPartRepair", "CarPartRepair_PartList.lua")

# Must match the keyword rules in CarPartRepair_Util.lua.
KEYWORDS = {
    "Suspension": ["Suspension"], "Brakes": ["Brake"], "Muffler": ["Muffler"],
    "GasTank": ["GasTank"], "BodyParts": ["Hood", "Door", "TrunkLid", "EngineDoor"], "Tire": ["Tire"],
}
EXCLUDES = {"Tire": ["Pump", "Kit", "Piece"]}

HIDDEN = re.compile(r"Window|Windshield|WindShield|Seat|Battery|Light|Lamp|Bulb|fogs|GloveBox|Radio|Engine|"
                    r"Bag_|Transport|Drawer|Mattress|Tv|Jack|Hammer|GasCan|WaterCan|Tarp|SoftTop|SoftCover|"
                    r"Awning|Stakes|Cooler|PropaneTank|ATA2TuningPart|ProtectionWheels|ATA2ItemContainer|"
                    r"Vinyl|CamperBed|SleepingBag|Tent|Generator")


def block_end(text, start):
    depth, i = 1, start
    while i < len(text) and depth:
        if text[i] == "{": depth += 1
        elif text[i] == "}": depth -= 1
        i += 1
    return i


def mod_label(path):
    m = re.search(r"108600\\(\d+)\\mods\\([^\\]+)", path)
    if m: return f"{m.group(2)} (Workshop {m.group(1)})"
    return "FlukeysQOL" if "FlukeysQOL" in path else "vanilla"


def script_files():
    for root in (GAME, WORKSHOP, OURS):
        for dp, _, fn in os.walk(root):
            if root == WORKSHOP and "scripts" not in dp.lower():
                continue
            for f in fn:
                if f.lower().endswith(".txt"):
                    yield os.path.join(dp, f)


def main():
    show_all = "--all" in sys.argv
    items, refs = {}, collections.defaultdict(set)
    uninstall_slots = set()   # part slots some vehicle lets you uninstall
    fixed = set()             # items some fixing recipe (vanilla, mod or ours) repairs in place

    for path in script_files():
        try:
            text = open(path, encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
        modules = [(m.start(), m.group(1)) for m in re.finditer(r"\bmodule\s+(\w+)", text)]

        def module_at(pos):
            cur = "Base"
            for p, name in modules:
                if p >= pos: break
                cur = name
            return cur

        for m in re.finditer(r"\bitem\s+(\w+)\s*\{", text):
            body = text[m.end():block_end(text, m.end())]
            name = re.search(r"\bDisplayName\s*=\s*([^,\n]+)", body)
            items.setdefault(module_at(m.start()) + "." + m.group(1),
                             (mod_label(path), name.group(1).strip() if name else ""))

        for m in re.finditer(r"\bfixing\s+[^{]*\{", text):
            body = text[m.end():block_end(text, m.end())]
            for req in re.finditer(r"\bRequire\s*=\s*([^,\n]+)", body):
                for r in req.group(1).split(";"):
                    r = r.strip()
                    if r: fixed.add(r if "." in r else "Base." + r)

        for m in re.finditer(r"\bpart\s+([\w\*]+)\s*\{", text):
            body = text[m.end():block_end(text, m.end())]
            if re.search(r"\btable\s+uninstall", body):
                uninstall_slots.add(m.group(1))
            for it in re.finditer(r"\bitemType\s*=\s*([^,\n]+)", body):
                for ref in it.group(1).split(";"):
                    if ref.strip():
                        refs[ref.strip()].add(m.group(1))

    # itemType "Base.NormalTire" means NormalTire1/2/3... (the game appends a digit)
    parts = collections.defaultdict(set)
    for ref, slots in refs.items():
        full = ref if "." in ref else "Base." + ref
        hits = [ft for ft in items if ft == full or re.fullmatch(re.escape(full) + r"\d", ft)]
        for ft in hits:
            parts[ft] |= slots

    listed = {}
    text = open(PARTLIST, encoding="utf-8").read()
    for g in re.finditer(r'add\("(\w+)",\s*\{(.*?)\}\)', text, flags=re.S):
        for ft in re.findall(r'"([^"]+)"', g.group(2)):
            listed[ft] = g.group(1)

    def covered(ft):
        if ft in listed: return listed[ft]
        for group, words in KEYWORDS.items():
            if any(re.search(re.escape(w) + r"(?![a-z])", ft) for w in words) and \
               not any(re.search(re.escape(e) + r"(?![a-z])", ft) for e in EXCLUDES.get(group, [])):
                return group
        return None

    def removable(slots):
        # "Tire*" style wildcard slots carry the uninstall table for TireFrontLeft etc.
        for s in slots:
            for u in uninstall_slots:
                if s == u or (u.endswith("*") and s.startswith(u[:-1])):
                    return True
        return False

    kit_list = collections.defaultdict(list)    # removable, no kit yet -> CarPartRepair_PartList.lua
    in_place = collections.defaultdict(list)    # not removable, no fixing -> Vehicle_InPlace_Fixes.txt
    for ft, slots in sorted(parts.items()):
        if not show_all and HIDDEN.search(ft + " " + " ".join(slots)): continue
        mod, name = items[ft]
        row = (ft, name, ", ".join(sorted(slots)))
        if removable(slots):
            if not covered(ft) and ft not in fixed: kit_list[mod].append(row)   # a fixing counts too
        elif ft not in fixed:
            in_place[mod].append(row)

    def report(title, groups):
        total = sum(len(v) for v in groups.values())
        print(f"\n{total} {title}")
        for mod in sorted(groups):
            print(f"\n-- {mod}")
            for ft, name, slots in groups[mod]:
                print(f'    "{ft}",   -- {name or "?"}  [slot: {slots}]')

    if not show_all:
        print("(windows, seats, lights, etc. hidden; use --all to include them)")
    report("removable part(s) no repair kit covers -> add to CarPartRepair_PartList.lua", kit_list)
    report("part(s) that can't be removed and have no in-place fixing -> add to Vehicle_InPlace_Fixes.txt", in_place)

    stuck = [ft for ft in listed if ft in parts and not removable(parts[ft])]
    if stuck:
        print(f"\n{len(stuck)} name(s) in CarPartRepair_PartList.lua can't be taken off their vehicle, "
              "so no kit can ever reach them (move them to Vehicle_InPlace_Fixes.txt):")
        for ft in stuck:
            print("    " + ft)

    unknown = [ft for ft in listed if ft not in items]
    if unknown:
        print(f"\n{len(unknown)} name(s) in CarPartRepair_PartList.lua match no installed item "
              "(typo, or that mod isn't subscribed):")
        for ft in unknown:
            print("    " + ft)


if __name__ == "__main__":
    main()
