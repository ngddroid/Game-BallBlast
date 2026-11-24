## Player-facing helpers that read the save (game only; not used by headless tools).
class_name Player
extends RefCounted

## Loadout from the player's save (actual upgrades and equipment).
static func loadout() -> Dictionary:
	var u: Dictionary = Save.data["upgrades"]
	var eq: Dictionary = Save.data["equipped"]
	var n: int = u.get("power", 0)
	var m: int = u.get("rate", 0)
	var cannon: String = eq.get("cannon", "blaster")
	var stars: int = int(Save.data["owned"]["cannons"].get(cannon, 1))
	var rover: String = eq.get("rover", "classic_zip")
	var hearts := 2 + int(u.get("armor", 0)) + (1 if rover == "monster_wheels" else 0)
	var mag := Econ.magnet_radius(int(u.get("magnet", 0))) * (1.35 if rover == "star_shuttle" else 1.0)
	return {
		"dmg": Econ.dmg_at(n) * (1.0 + 0.06 * (stars - 1)),
		"rate": Econ.rate_at(m),
		"streams": min(5, Econ.streams_at(m) + (1 if stars >= 5 else 0)),
		"crit": Econ.crit_chance(int(u.get("crit", 0))),
		"hearts": hearts,
		"weapon": cannon,
		"magnet": mag,
		"super": eq.get("super", "mega_beam"),
		"pet": eq.get("pet", ""),
		"rover": rover,
		"dash_cd": 1.6 if rover == "hover_tank" else 2.5,
		"super_mul": 1.15 if rover == "steam_crawler" else 1.0,
	}
