## Daily Challenge: one fixed level per day (built from a validated level near the player's
## progress, with a twist), rewards gems once per day.
class_name Daily
extends RefCounted

const TWISTS := ["lowgrav", "wind", "ice", "night", "wrap"]

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

static func done_today() -> bool:
	return int(Save.data["daily"].get("challenge_day", -1)) == today()

static func mark_done() -> void:
	Save.data["daily"]["challenge_day"] = today()
	Save.mark_dirty()

static func unlocked() -> bool:
	return Save.highest_done() >= 12

static func challenge_level() -> Dictionary:
	var d := today()
	var base_level := clampi(Save.highest_done() + 3 + d % 7, 11, Difficulty.MAX_LEVEL)
	if Difficulty.is_boss(base_level):
		base_level -= 1
	var lvl := LevelForge.build(base_level)
	var twist: String = TWISTS[d % TWISTS.size()]
	lvl["mods"] = lvl["mods"].duplicate()
	match twist:
		"lowgrav":
			lvl["mods"]["gravity"] = 0.62
		"wind":
			lvl["mods"]["wind"] = 180.0
		"ice":
			lvl["mods"]["ice"] = true
		"night":
			lvl["mods"]["night"] = true
		"wrap":
			lvl["mods"]["wrap"] = true
	lvl["planet"] = d % 8
	lvl["daily"] = true
	lvl["seed"] = d
	return lvl
