## 40 achievements (bronze/silver/gold tiers over 14 stats) with gem rewards.
class_name Achievements
extends RefCounted

## [id, name, stat key, tier goals, icon]
const DEFS := [
	["pops", "Goo Getter", "pops", [100, 2000, 25000], "target"],
	["levels", "Star Traveller", "levels_won", [10, 100, 1000], "route"],
	["bosses", "Boss Buster", "bosses", [1, 10, 100], "crown"],
	["perfect", "Perfectionist", "perfect", [5, 50, 300], "star"],
	["coins", "Coin Collector", "coins_earned", [5000, 100000, 2000000], "coin"],
	["fever", "Fever Pitch", "fevers", [5, 50, 400], "flame"],
	["dash", "Dash Master", "dashes", [20, 200, 1500], "rocket"],
	["supers", "Super Star", "supers", [5, 60, 500], "lightning"],
	["time", "Dedicated", "play_seconds", [1800, 18000, 180000], "clock"],
	["shots", "Trigger Happy", "shots", [5000, 100000, 1000000], "target"],
	["chests", "Treasure Hunter", "chests", [3, 25, 150], "chest_gold"],
	["upgrades", "Tinkerer", "upgrades", [10, 100, 600], "garage"],
	["planets", "Explorer", "planets", [2, 5, 8], "route"],
	["stars", "Starlight", "stars", [30, 300, 3000], "star"],
]
const REWARD := [3, 8, 20]

static func value(stat: String) -> int:
	match stat:
		"chests":
			return int(Save.data.get("chests_opened", 0))
		"upgrades":
			var u: Dictionary = Save.data["upgrades"]
			var t := 0
			for k in u:
				t += int(u[k])
			return t
		"planets":
			return min(8, Save.highest_done() / 50 + 1)
		"stars":
			return Save.total_stars()
	return Save.stat(stat)

## Highest tier reached (0..3) for a definition.
static func tier(def: Array) -> int:
	var v := value(def[2])
	var t := 0
	for g in def[3]:
		if v >= int(g):
			t += 1
	return t

static func claimed(def: Array) -> int:
	return int(Save.data["achievements"].get(def[0], 0))

static func claimable_count() -> int:
	var c := 0
	for d in DEFS:
		if tier(d) > claimed(d):
			c += 1
	return c

static func claim(def: Array) -> int:
	var t := tier(def)
	var c := claimed(def)
	var gems := 0
	while c < t:
		gems += REWARD[c]
		c += 1
	Save.data["achievements"][def[0]] = c
	if gems > 0:
		Save.add_gems(gems)
	return gems

## Shows a toast for tiers reached since the last check.
static func check() -> void:
	var seen: Dictionary = Save.data.get("ach_seen", {})
	for d in DEFS:
		var t := tier(d)
		if t > int(seen.get(d[0], 0)):
			seen[d[0]] = t
			Game.toast("Achievement: %s %s" % [d[1], ["", "Bronze", "Silver", "Gold"][t]], "trophy")
	Save.data["ach_seen"] = seen
