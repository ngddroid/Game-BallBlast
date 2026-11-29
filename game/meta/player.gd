## Player-facing helpers that read the save (game only; not used by headless tools).
class_name Player
extends RefCounted

## Loadout from the player's save (actual upgrades and equipment). `over` swaps equipped gear for one battle
## ("cannon", "rover", "side"): the Garage's TRY lets a player test an item they do not own yet.
static func loadout(over := {}) -> Dictionary:
	var u: Dictionary = Save.data["upgrades"]
	var eq: Dictionary = Save.data["equipped"]
	var n: int = u.get("power", 0)
	var m: int = u.get("rate", 0)
	var cannon: String = str(over.get("cannon", eq.get("cannon", "blaster")))
	var stars: int = int(Save.data["owned"]["cannons"].get(cannon, 1))
	var rover: String = str(over.get("rover", eq.get("rover", "classic_zip")))
	var pk: Dictionary = Catalog.perks(rover)
	var hearts := 2 + int(u.get("armor", 0)) + int(pk.get("hearts", 0))
	var mag := Econ.magnet_radius(int(u.get("magnet", 0))) * float(pk.get("magnet", 1.0))
	return {
		"dmg": Econ.dmg_at(n) * (1.0 + 0.06 * (stars - 1)) * (1.0 + float(pk.get("dmg", 0.0))),
		"rate": Econ.rate_at(m) * (1.0 + float(pk.get("rate", 0.0))),
		"streams": min(5, Econ.streams_at(m) + (1 if stars >= 5 else 0)),
		"crit": Econ.crit_chance(int(u.get("crit", 0))) + float(pk.get("crit", 0.0)),
		"hearts": hearts,
		"weapon": cannon,
		"magnet": mag,
		"super": eq.get("super", "mega_beam"),
		"pet": eq.get("pet", ""),
		"rover": rover,
		"dash_cd": float(pk.get("dash_cd", 2.5)),
		"super_mul": 1.0 + float(pk.get("super", 0.0)),
		"side": str(over.get("side", eq.get("side", ""))),
		"start_shield": bool(pk.get("shield", false)),
		"shield_every": float(pk.get("shield_every", 0.0)),
		"revive": int(pk.get("revive", 0)),
	}
