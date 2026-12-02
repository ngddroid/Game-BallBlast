#!/usr/bin/env python3
"""Single source for the gear catalog (cannons, vehicles, side weapons): writes the GDScript and Kotlin tables so
both sides always agree (the Kotlin parity tests check the rest). Run after editing the tables below:

  python3 tools/gen_catalog.py

Rarity tiers follow the colour ladder players know from other games: common (grey), uncommon (green), rare (blue),
epic (purple), legendary (gold), mythic (red). Vehicle perks: hearts, dmg (+frac), rate (+frac), crit (+abs),
dash_cd (s), super (+frac), magnet (x), coins (+frac), shield (starts shielded), shield_every (s), revive (+n).
"""
import os, re

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")

# id, name, description, rarity, unlock level, price, currency
CANNONS = [
    ("blaster", "Blaster", "Straight glowing bolts. Extra streams as Fire Rate grows.", "common", 1, 0, "coins"),
    ("scatter_gun", "Scatter Gun", "A blast of five pellets for close-range chaos.", "common", 6, 800, "coins"),
    ("burst_rifle", "Burst Rifle", "Rapid three-shot bursts that stack damage fast.", "common", 12, 1500, "coins"),
    ("wave_gun", "Wave Gun", "Bolts that snake left and right as they climb.", "uncommon", 16, 2000, "coins"),
    ("twin_spread", "Twin Spread", "A fan of bolts that covers more sky.", "common", 20, 2500, "coins"),
    ("spiral_blaster", "Spiral Blaster", "Sweeps its fire back and forth across the sky.", "uncommon", 25, 3500, "coins"),
    ("gatling", "Gatling Buzz", "A whirring six-barrel stream of hot tracers.", "uncommon", 30, 5000, "coins"),
    ("acid_spitter", "Acid Spitter", "Gooey globs that splash and keep burning.", "uncommon", 35, 6500, "coins"),
    ("pulse_laser", "Pulse Laser", "A continuous beam that never misses what it touches.", "uncommon", 40, 8000, "coins"),
    ("star_thrower", "Star Thrower", "Spinning stars that bounce off the walls.", "rare", 45, 10000, "coins"),
    ("flame_jet", "Flame Jet", "A short-range jet of fire that sets Gloobs ablaze.", "rare", 50, 12000, "coins"),
    ("tesla_coil", "Tesla Coil", "Lightning locks onto the nearest Gloob and arcs to two more.", "rare", 55, 14000, "coins"),
    ("boomerang", "Boomerang", "A spinning blade that cuts through and flies back.", "rare", 62, 17000, "coins"),
    ("ricochet", "Ricochet Discs", "Heavy discs bounce off the walls and pierce.", "rare", 70, 20000, "coins"),
    ("bubble_mortar", "Bubble Mortar", "Lobbed shells that burst right at Gloob height.", "rare", 78, 24000, "coins"),
    ("star_sniper", "Star Sniper", "Slow, piercing shots that hit very hard.", "epic", 85, 28000, "coins"),
    ("plasma_orb", "Plasma Orb", "Big slow orbs that punch through three Gloobs.", "epic", 90, 32000, "coins"),
    ("swarm_launcher", "Swarm Launcher", "Four homing micro-missiles in every salvo.", "epic", 100, 38000, "coins"),
    ("thunder_cannon", "Thunder Cannon", "Storm shells that chain lightning to three more.", "epic", 110, 45000, "coins"),
    ("rocket_pod", "Rocket Pod", "Homing rockets with a splash.", "epic", 120, 55000, "coins"),
    ("shrapnel_cannon", "Shrapnel Cannon", "Heavy shells that burst into six shards.", "epic", 135, 62000, "coins"),
    ("rail_gun", "Rail Gun", "An instant line that hits every Gloob above you.", "legendary", 145, 72000, "coins"),
    ("frost_shard", "Frost Shard", "Ice bolts that chill Gloobs and slow them down.", "legendary", 160, 90000, "coins"),
    ("prism_beam", "Prism Beam", "One beam split into three that burn all they cross.", "legendary", 175, 100000, "coins"),
    ("cryo_storm", "Cryo Storm", "A blizzard fan of piercing, chilling shards.", "legendary", 200, 130000, "coins"),
    ("inferno", "Inferno", "Fireballs that explode and leave Gloobs burning.", "legendary", 230, 160000, "coins"),
    ("void_launcher", "Void Launcher", "Slow dark orbs with a huge implosion.", "mythic", 270, 200000, "coins"),
    ("sun_lance", "Sun Lance", "A wide golden beam that scorches the whole column.", "mythic", 300, 150, "gems"),
    ("meteor_gun", "Meteor Gun", "Calls meteors from the sky onto the nearest Gloob.", "mythic", 340, 200, "gems"),
    ("rainbow_ray", "Rainbow Ray", "Five rainbow beams sweep the sky at once.", "mythic", 400, 260, "gems"),
]

# id, name, perk text, rarity, level, price, currency, perks
VEHICLES = [
    ("classic_zip", "Classic Zip", "Zippy's trusty ride", "common", 1, 0, "coins", {}),
    ("taxi_cab", "Taxi", "+5% coins, +3% fire rate", "common", 5, 600, "coins", {"coins": 0.05, "rate": 0.03}),
    ("tuk_tuk", "Tuk-Tuk", "Quicker dash (2 s)", "common", 9, 1100, "coins", {"dash_cd": 2.0}),
    ("monster_wheels", "Monster Wheels", "+1 heart", "uncommon", 15, 3000, "coins", {"hearts": 1}),
    ("police_cruiser", "Police Cruiser", "+5% crit", "common", 18, 2600, "coins", {"crit": 0.05}),
    ("ice_cream_van", "Ice Cream Van", "+15% coins", "uncommon", 24, 4000, "coins", {"coins": 0.15}),
    ("hover_tank", "Hover Tank", "Faster dash recharge", "uncommon", 30, 9000, "coins", {"dash_cd": 1.6}),
    ("school_bus", "School Bus", "+2 hearts", "uncommon", 34, 7500, "coins", {"hearts": 2}),
    ("moon_buggy", "Moon Buggy", "+10% fire rate", "rare", 40, 11000, "coins", {"rate": 0.1}),
    ("ambulance", "Ambulance", "One free revive every level", "rare", 44, 10500, "coins", {"revive": 1}),
    ("candy_cart", "Candy Cart", "+10% coins", "rare", 50, 14000, "coins", {"coins": 0.1}),
    ("tractor", "Tractor", "+1 heart, +6% damage", "rare", 56, 15000, "coins", {"hearts": 1, "dmg": 0.06}),
    ("tread_tank", "Tread Tank", "Starts every level with a shield", "rare", 65, 20000, "coins", {"shield": True}),
    ("hot_rod", "Hot Rod", "+12% fire rate", "rare", 70, 21000, "coins", {"rate": 0.12}),
    ("steam_crawler", "Steam Crawler", "+15% Super charge", "epic", 80, 26000, "coins", {"super": 0.15}),
    ("f1_racer", "F1 Racer", "Quick dash (1.4 s), +6% fire rate", "epic", 88, 30000, "coins", {"dash_cd": 1.4, "rate": 0.06}),
    ("bulldozer", "Bulldozer", "Starts with a shield, +1 heart", "epic", 95, 34000, "coins", {"shield": True, "hearts": 1}),
    ("star_shuttle", "Star Shuttle", "Bigger magnet", "epic", 100, 60, "gems", {"magnet": 1.35}),
    ("garbage_truck", "Garbage Truck", "+20% coins", "epic", 110, 38000, "coins", {"coins": 0.2}),
    ("blaze_rig", "Blaze Rig", "+10% damage", "epic", 120, 40000, "coins", {"dmg": 0.1}),
    ("cement_mixer", "Cement Mixer", "+8% damage, +1 heart", "epic", 130, 50000, "coins", {"dmg": 0.08, "hearts": 1}),
    ("mars_rover", "Mars Rover", "+25% Super charge", "legendary", 140, 56000, "coins", {"super": 0.25}),
    ("jet_bike", "Jet Bike", "Quick dash (1.2 s) + 5% crit", "legendary", 150, 90, "gems", {"dash_cd": 1.2, "crit": 0.05}),
    ("snowmobile", "Snowmobile", "Quick dash (1.5 s), bigger magnet", "legendary", 165, 70000, "coins", {"dash_cd": 1.5, "magnet": 1.25}),
    ("pirate_cart", "Pirate Cart", "+12% coins, +6% crit", "legendary", 190, 90000, "coins", {"coins": 0.12, "crit": 0.06}),
    ("ufo_saucer", "UFO Saucer", "Huge magnet, +10% Super charge", "legendary", 220, 120, "gems", {"magnet": 1.6, "super": 0.1}),
    ("mech_walker", "Mech Walker", "+1 heart, +8% crit, +6% damage", "mythic", 260, 150000, "coins", {"hearts": 1, "crit": 0.08, "dmg": 0.06}),
    ("dragon_wagon", "Dragon Wagon", "+15% damage", "mythic", 300, 180000, "coins", {"dmg": 0.15}),
    ("lunar_lander", "Lunar Lander", "A new shield every 20 s, +10% Super", "mythic", 350, 200, "gems", {"shield_every": 20.0, "super": 0.1}),
    ("pumpkin_coach", "Pumpkin Coach", "Free revive, +15% coins, +15% Super", "mythic", 420, 260, "gems", {"revive": 1, "coins": 0.15, "super": 0.15}),
]

SIDES = [
    ("wing_blasters", "Wing Blasters", "Two pods fire quick bolts beside you.", "uncommon", 12, 1500, "coins"),
    ("seeker_missiles", "Seeker Missiles", "Homing mini-missiles with a small blast.", "rare", 35, 8000, "coins"),
    ("arc_drone", "Arc Drone", "A helper drone zaps the nearest Gloob.", "epic", 60, 18000, "coins"),
    ("side_lasers", "Side Lasers", "Two angled beams burn all they cross.", "legendary", 100, 45000, "coins"),
]

RARITIES = [("common", "Common", "#9AA3B5"), ("uncommon", "Uncommon", "#4FB477"), ("rare", "Rare", "#3E8EDE"),
            ("epic", "Epic", "#9B5DE5"), ("legendary", "Legendary", "#F5B82E"), ("mythic", "Mythic", "#EF4B5B")]


def gd_str(s):
    return '"' + s.replace('"', '\\"') + '"'


def gd_val(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(v)
    return gd_str(v)


def gd_item(fields, extra=None):
    parts = ['"%s": %s' % (k, gd_val(v)) for k, v in fields]
    if extra:
        parts.append(extra)
    return "\t{" + ", ".join(parts) + "},"


def kt_num(v):
    return repr(float(v)) if isinstance(v, float) else str(v)


def main():
    # ---------------- GDScript
    gd = ["## GENERATED by tools/gen_catalog.py: edit the tables there, then run it.", ""]
    gd.append("const CANNONS := [")
    for cid, name, desc, rar, lvl, price, cur in CANNONS:
        f = [("id", cid), ("name", name), ("desc", desc), ("rarity", rar), ("level", lvl), ("price", price)]
        if cur != "coins":
            f.append(("currency", cur))
        gd.append(gd_item(f))
    gd.append("]")
    gd.append("const ROVERS := [")
    for vid, name, perk, rar, lvl, price, cur, perks in VEHICLES:
        f = [("id", vid), ("name", name), ("perk", perk), ("rarity", rar), ("level", lvl), ("price", price)]
        if cur != "coins":
            f.append(("currency", cur))
        pk = '"perks": {' + ", ".join('"%s": %s' % (k, gd_val(v)) for k, v in perks.items()) + "}"
        gd.append(gd_item(f, pk))
    gd.append("]")
    gd.append("## Side weapons: pods beside the rover that fire with the cannon (a share of its damage per second).")
    gd.append("const SIDES := [")
    for sid, name, desc, rar, lvl, price, cur in SIDES:
        gd.append(gd_item([("id", sid), ("name", name), ("desc", desc), ("rarity", rar), ("level", lvl), ("price", price)]))
    gd.append("]")
    gd.append("## Rarity tiers: [id, name, colour], weakest first.")
    gd.append("const RARITIES := [" + ", ".join('["%s", "%s", "%s"]' % r for r in RARITIES) + "]")
    block = "\n".join(gd)
    p = os.path.join(ROOT, "game", "meta", "catalog.gd")
    s = open(p).read()
    start = s.index("const CANNONS := [") if "## GENERATED" not in s else s.index("## GENERATED")
    end = s.index("const PETS := [")
    s = s[:start] + block + "\n" + s[end:]
    open(p, "w").write(s)

    # ---------------- Kotlin
    kt = ["        // GENERATED by tools/gen_catalog.py: edit the tables there, then run it."]
    kt.append("        val CANNONS = listOf(")
    for cid, name, desc, rar, lvl, price, cur in CANNONS:
        kt.append('            CatalogItem("%s", "%s", "%s", %d, %d, "%s", rarity = "%s"),' % (cid, name, desc, lvl, price, cur, rar))
    kt.append("        )")
    kt.append("        val ROVERS = listOf(")
    for vid, name, perk, rar, lvl, price, cur, perks in VEHICLES:
        kt.append('            CatalogItem("%s", "%s", "%s", %d, %d, "%s", rarity = "%s"),' % (vid, name, perk, lvl, price, cur, rar))
    kt.append("        )")
    kt.append("        /** Vehicle perks (same keys and numbers as catalog.gd ROVERS[\"perks\"]). */")
    kt.append("        val PERKS: Map<String, Perks> = mapOf(")
    for vid, name, perk, rar, lvl, price, cur, perks in VEHICLES:
        args = []
        for k, v in perks.items():
            kk = {"dash_cd": "dashCd", "super": "superAdd", "shield_every": "shieldEvery"}.get(k, k)
            args.append("%s = %s" % (kk, ("true" if v is True else kt_num(v))))
        kt.append('            "%s" to Perks(%s),' % (vid, ", ".join(args)))
    kt.append("        )")
    kt.append("        /** Side weapons (catalog.gd SIDES): pods beside the rover that fire with the cannon. */")
    kt.append("        val SIDES = listOf(")
    for sid, name, desc, rar, lvl, price, cur in SIDES:
        kt.append('            CatalogItem("%s", "%s", "%s", %d, %d, "%s", rarity = "%s"),' % (sid, name, desc, lvl, price, cur, rar))
    kt.append("        )")
    kt.append("        /** Rarity tiers: id to (name, colour), weakest first. */")
    kt.append("        val RARITIES = listOf(" + ", ".join('Triple("%s", "%s", "%s")' % r for r in RARITIES) + ")")
    kt.append("        // END GENERATED")
    block = "\n".join(kt)
    p = os.path.join(ROOT, "app", "src", "main", "java", "com", "ngstudio", "roverblaster", "data", "Catalog.kt")
    s = open(p).read()
    if "// GENERATED by tools/gen_catalog.py" in s:
        start = s.index("        // GENERATED by tools/gen_catalog.py")
        end = s.index("        // END GENERATED") + len("        // END GENERATED")
    else:
        start = s.index("        val CANNONS = listOf(")
        end = s.index("        val PETS = listOf(")
        # keep NO_SIDE (it lives after SIDES in the old file): re-add below
    s = s[:start] + block + ("\n" if not s[end:].startswith("\n") else "") + s[end:]
    if "val NO_SIDE" not in s:
        s = s.replace("        val SUPERS = listOf(", '        /** The garage\'s "No side weapon" card (id ""). */\n        val NO_SIDE = CatalogItem("", "No side weapon", "Just the cannon.", 1, 0)\n        val SUPERS = listOf(', 1)
    open(p, "w").write(s)
    print("catalog: %d cannons, %d vehicles, %d side weapons" % (len(CANNONS), len(VEHICLES), len(SIDES)))


if __name__ == "__main__":
    main()
