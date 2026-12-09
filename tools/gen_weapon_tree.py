"""Sinh cây vũ khí: 5 lớp x (T4 1 + T3 3 + T2 9 + T1 18) = 155 vũ khí.
T3 = đổi bộ chiêu (moveset), T2 = thêm nguyên tố (cơ chế trạng thái riêng), T1 = chiêu huyền thoại.
Ra: docs/weapon_tree.md (đọc) + assets/data/weapon_tree.json (game đọc sau).
"""
import json, os

ELEMENTS = {
    "Fire":  {"status": "Burn stacks; 5 = Ignite: explodes, spreads Burn",
              "sig": [("Inferno", "every 4th hit erupts a fire pillar"),
                      ("Phoenix", "kills leave a flame that revives you once per run")]},
    "Frost": {"status": "Chill stacks; 4 = Freeze; hit a frozen enemy = Shatter, shards chain",
              "sig": [("Glacier", "shatters freeze everything around them"),
                      ("Winter", "frozen enemies take x2 from your next move")]},
    "Storm": {"status": "Shock jumps to 2 nearby enemies; wet enemies x2",
              "sig": [("Thunder", "every 3rd move calls a lightning strike"),
                      ("Tempest", "dashing leaves a trail of static that zaps")]},
    "Venom": {"status": "Poison stacks forever; dying enemies burst into a poison cloud",
              "sig": [("Plague", "poison clouds chain-burst on kill"),
                      ("Viper", "hits on poisoned enemies are guaranteed crits")]},
    "Blood": {"status": "Bleed stacks; moving enemies bleed faster; you heal 1% of bleed",
              "sig": [("Crimson", "bleed kills grant a brief frenzy (+30% speed)"),
                      ("Vampire", "crits on bleeding enemies heal you")]},
    "Gale":  {"status": "Knockback + pull; enemies slammed into walls are stunned",
              "sig": [("Cyclone", "moves leave a whirlwind that drags enemies"),
                      ("Skyfall", "launched enemies crash down for AoE damage")]},
}

CLASSES = [
    {"cls": "Slayer", "menu": "Blazing Wok", "base": ("Hoanh Dao", "cleaver"),
     "t3": [("Katana", "beat strikes: LMB on the 0.5s beat = PERFECT x2.2; Shift = iaido draw slash",
             ["Frost", "Storm", "Blood"]),
            ("Twin Dao", "5-hit dual combo, every hit applies status; Shift = spinning cuts",
             ["Blood", "Venom", "Fire"]),
            ("Nodachi", "long reach, slower: hold = charged arc that hits twice; Shift = sweeping step",
             ["Fire", "Gale", "Frost"])]},
    {"cls": "Guardian", "menu": "Hearty Stewpot", "base": ("Greatsword", "pan"),
     "t3": [("Bulwark Blade", "free guard, perfect guard stuns + taunts; Slam pulls enemies",
             ["Frost", "Storm", "Gale"]),
            ("Berserker Blade", "no guard; Shift = wild spin; hits below half HP deal +40%",
             ["Fire", "Blood", "Storm"]),
            ("Tower Cleaver", "huge slow swings, every swing knocks back; Slam leaves a shockwave wall",
             ["Gale", "Venom", "Fire"])]},
    {"cls": "Breaker", "menu": "Hunter's Grill", "base": ("Spear", "spear"),
     "t3": [("Harpoon", "throw pulls the beast / Prime Cut toward you; returns on its own",
             ["Storm", "Frost", "Venom"]),
            ("Lance", "thrust charges into a dash-pierce; breaks cuts faster up close",
             ["Fire", "Gale", "Blood"]),
            ("Glaive", "wide sweeping thrusts, hits all cuts in an arc; Shift = vault slam",
             ["Gale", "Storm", "Fire"])]},
    {"cls": "Hexer", "menu": "Tea House", "base": ("Throwing Knives", "pepper_mill"),
     "t3": [("Serpent Knives", "knives curve to the nearest target; 5 stacks = Mark (+25% team damage)",
             ["Venom", "Blood", "Storm"]),
            ("Frost Kunai", "knives stick and stack Chill; recall them for a second hit",
             ["Frost", "Gale", "Venom"]),
            ("Chakram", "one ring bounces between 4 enemies; hold = it orbits you",
             ["Storm", "Fire", "Blood"])]},
    {"cls": "Controller", "menu": "Sweet Bakery", "base": ("Alchemist Flasks", "shaker"),
     "t3": [("Apothecary", "bigger heal pools; a pool revives a downed ally",
             ["Frost", "Venom", "Gale"]),
            ("Catalyst", "reactions x1.5; single flasks react with enemy statuses",
             ["Fire", "Storm", "Venom"]),
            ("Bombardier", "flasks become bombs: arc farther, stun on impact, pools are smaller",
             ["Fire", "Gale", "Blood"])]},
]

T2_NAME = {"Fire": "Ember", "Frost": "Frost", "Storm": "Storm", "Venom": "Venom", "Blood": "Blood", "Gale": "Gale"}


def build():
    out, n = [], 0
    for c in CLASSES:
        tree = {"class": c["cls"], "menu": c["menu"], "id": c["base"][1],
                "t4": {"name": c["base"][0], "tier": 4}, "t3": []}
        n += 1
        for (bname, moves, elems) in c["t3"]:
            b = {"name": bname, "tier": 3, "moves": moves, "t2": []}
            n += 1
            for e in elems:
                t2 = {"name": f"{T2_NAME[e]} {bname}", "tier": 2, "element": e,
                      "status": ELEMENTS[e]["status"], "t1": []}
                n += 1
                for (pre, sig) in ELEMENTS[e]["sig"]:
                    t2["t1"].append({"name": f"{pre} {bname}", "tier": 1, "signature": sig})
                    n += 1
                b["t2"].append(t2)
            tree["t3"].append(b)
        out.append(tree)
    return out, n


def write_md(trees, n):
    L = [f"# Weapon tree ({n} weapons)", "",
         "Generated by tools/gen_weapon_tree.py. T3 changes the moveset, T2 adds an element",
         "(its own status mechanic), T1 adds a legendary signature. Keys stay LMB / hold / Shift.", "",
         "## Elements", "", "| Element | Status |", "|---|---|"]
    for e, d in ELEMENTS.items():
        L.append(f"| {e} | {d['status']} |")
    for t in trees:
        L += ["", f"## {t['class']}: {t['t4']['name']} ({t['menu']})", ""]
        for b in t["t3"]:
            L.append(f"### T3 {b['name']}: {b['moves']}")
            for t2 in b["t2"]:
                L.append(f"- **T2 {t2['name']}** ({t2['element']})")
                for t1 in t2["t1"]:
                    L.append(f"  - T1 {t1['name']}: {t1['signature']}")
            L.append("")
    open("docs/weapon_tree.md", "w", encoding="utf-8").write("\n".join(L) + "\n")


if __name__ == "__main__":
    trees, n = build()
    os.makedirs("assets/data", exist_ok=True)
    json.dump(trees, open("assets/data/weapon_tree.json", "w", encoding="utf-8"), indent=1)
    write_md(trees, n)
    print(n, "weapons")
