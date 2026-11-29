## Data-driven cannons. Every cannon added after the first nine is a spec in SPECS: a mix of a few shared
## mechanics (fan, burst, wave, sweep, short range, lob, boomerang, homing, wall bounce, burn, shrapnel, chain,
## splash, chill, beams, rail, sky strike). BattleSim reads the spec; BattleView reads LOOKS for the projectile art.
##
## Damage model: `dmg` is the damage of one projectile as a multiple of the loadout damage. Streams (from Fire
## Rate upgrades and 5 cannon stars) either add projectiles (`per_stream` = "count", the default) or multiply the
## damage of the projectile ("dmg", for single heavy shots). Values were tuned with game/tools/weapon_balance.gd so
## every cannon clears levels at roughly the Blaster's pace; each one is strong in its own situation.
class_name Weapons
extends RefCounted

const DEFAULTS := {
	"rate": 1.0, "dmg": 1.0, "count": 1, "spread": 0.0, "gap": 22.0, "speed": 2700.0, "r": 12.0,
	"look": "bolt", "life": 0.0, "pierce": 0, "bounces": 0, "homing": 0.0, "splash": 0.0, "splash_frac": 0.5,
	"chill": false, "burn": 0.0, "split": 0, "chain": 0, "lob": false, "wave": 0.0, "wave_f": 8.0,
	"boomerang": 0.0, "burst": 1, "burst_gap": 0.07, "sweep": 0.0, "sweep_f": 2.2, "jitter": 0.0, "crit": 0.0,
	"beam": [], "beam_w": 16.0, "rail": false, "sky": false, "per_stream": "count",
}

const SPECS := {
	# ---- common
	"scatter_gun": {"rate": 0.85, "dmg": 0.36, "count": 5, "spread": 34.0, "speed": 2300.0, "life": 0.45, "look": "pellet"},
	"burst_rifle": {"rate": 0.5, "dmg": 0.74, "burst": 3, "burst_gap": 0.06, "speed": 3100.0, "look": "burst"},
	"wave_gun": {"rate": 1.0, "dmg": 1.0, "wave": 85.0, "wave_f": 9.0, "speed": 2300.0, "look": "wave"},
	# ---- rare
	"flame_jet": {"rate": 3.2, "dmg": 0.36, "count": 2, "spread": 14.0, "jitter": 6.0, "speed": 1500.0, "life": 0.52, "pierce": 99, "burn": 0.6, "r": 26.0, "look": "flame"},
	"boomerang": {"rate": 0.55, "dmg": 1.25, "speed": 2100.0, "boomerang": 0.45, "pierce": 99, "r": 30.0, "per_stream": "dmg", "look": "boomerang"},
	"star_thrower": {"rate": 0.6, "dmg": 0.95, "count": 3, "spread": 30.0, "speed": 1900.0, "bounces": 3, "pierce": 1, "r": 22.0, "look": "star"},
	"acid_spitter": {"rate": 0.9, "dmg": 0.75, "speed": 1900.0, "burn": 0.7, "splash": 70.0, "splash_frac": 0.35, "r": 18.0, "look": "acid"},
	"bubble_mortar": {"rate": 0.5, "dmg": 1.6, "lob": true, "splash": 160.0, "splash_frac": 0.7, "r": 30.0, "per_stream": "dmg", "look": "shell"},
	"spiral_blaster": {"rate": 1.15, "dmg": 1.1, "sweep": 13.0, "sweep_f": 3.0, "speed": 2700.0, "look": "spiral"},
	"star_sniper": {"rate": 0.32, "dmg": 3.4, "speed": 4400.0, "pierce": 1, "crit": 0.2, "per_stream": "dmg", "r": 14.0, "look": "sniper"},
	# ---- epic
	"rail_gun": {"rate": 0.42, "dmg": 2.3, "rail": true, "r": 26.0, "per_stream": "dmg", "look": "rail"},
	"swarm_launcher": {"rate": 0.5, "dmg": 0.6, "count": 4, "spread": 50.0, "speed": 1300.0, "homing": 4.0, "splash": 60.0, "splash_frac": 0.3, "look": "micro"},
	"prism_beam": {"dmg": 1.12, "beam": [-11.0, 0.0, 11.0], "beam_w": 14.0, "look": "prism"},
	"thunder_cannon": {"rate": 0.45, "dmg": 1.7, "speed": 1800.0, "chain": 3, "r": 26.0, "per_stream": "dmg", "look": "thunder"},
	"shrapnel_cannon": {"rate": 0.5, "dmg": 1.55, "speed": 2000.0, "split": 6, "r": 22.0, "per_stream": "dmg", "look": "shrapnel"},
	# ---- legendary
	"cryo_storm": {"rate": 0.8, "dmg": 0.55, "count": 4, "spread": 24.0, "speed": 2400.0, "chill": true, "pierce": 1, "look": "cryo"},
	"inferno": {"rate": 0.55, "dmg": 1.75, "speed": 1700.0, "burn": 0.8, "splash": 120.0, "splash_frac": 0.5, "r": 30.0, "per_stream": "dmg", "look": "inferno"},
	"void_launcher": {"rate": 0.35, "dmg": 2.85, "speed": 1100.0, "splash": 230.0, "splash_frac": 0.7, "pierce": 1, "r": 40.0, "per_stream": "dmg", "look": "void"},
	"sun_lance": {"dmg": 0.95, "beam": [0.0], "beam_w": 64.0, "look": "sun"},
	# ---- mythic
	"meteor_gun": {"rate": 0.7, "dmg": 1.7, "sky": true, "speed": 2400.0, "splash": 110.0, "splash_frac": 0.5, "r": 34.0, "per_stream": "dmg", "look": "meteor"},
	"rainbow_ray": {"dmg": 1.65, "beam": [-20.0, -10.0, 0.0, 10.0, 20.0], "beam_w": 12.0, "look": "rainbow"},
}

static func has(id: String) -> bool:
	return SPECS.has(id)

## The full spec of a data-driven cannon (defaults filled in).
static func spec(id: String) -> Dictionary:
	var s := DEFAULTS.duplicate()
	s.merge(SPECS.get(id, {}), true)
	return s

static func is_beam(id: String) -> bool:
	return SPECS.has(id) and not (SPECS[id].get("beam", []) as Array).is_empty()
