## Levels 1–10: the hand-made "Starter Orbit". Tuned for the starting cannon (no upgrades
## needed) and proven winnable by the clumsy Novice bot. Levels 1–3 can't be lost.
class_name StarterLevels
extends RefCounted

# item: [size, hp, spawn, side_or_x, y, color, type]
const DATA := {
	1: {"name": "Hello Gloob", "guardian": true, "tutorial": "move",
		"waves": [[1.2, 0, [[1, 8, "side", -1, 520, 0]]], [2.0, 0, [[1, 8, "side", 1, 560, 1]]]]},
	2: {"name": "Split!", "guardian": true, "tutorial": "split",
		"waves": [[1.0, 0, [[2, 10, "sky", 540, 0, 2]]], [2.0, 1, [[1, 8, "side", 1, 520, 0]]]]},
	3: {"name": "Coin Rain", "guardian": true, "tutorial": "coins", "coin_per_leaf": 4,
		"waves": [[1.0, 0, [[1, 10, "side", -1, 520, 3], [1, 10, "side", 1, 600, 4]]], [2.0, 2, [[2, 12, "sky", 540, 0, 0]]]]},
	4: {"name": "Two at Once", "hearts_bonus": 1, "tutorial": "hearts",
		"waves": [[1.0, 0, [[2, 12, "side", -1, 520, 1]]], [4.0, 3, [[1, 10, "side", 1, 560, 5]]], [6.0, 2, [[2, 12, "sky", 700, 0, 6]]]]},
	5: {"name": "Power Up", "hearts_bonus": 1, "tutorial": "powerup", "forced_drop": "rapid",
		"waves": [[1.0, 0, [[2, 13, "side", -1, 520, 2]]], [4.0, 3, [[2, 13, "side", 1, 540, 7]]], [7.0, 3, [[3, 11, "sky", 540, 0, 0]]]]},
	6: {"name": "Dash!", "hearts_bonus": 1, "tutorial": "dash",
		"waves": [[1.0, 0, [[1, 10, "side", -1, 560, 4], [1, 10, "side", 1, 560, 4]]], [4.0, 2, [[1, 10, "sky", 300, 0, 1], [1, 10, "sky", 780, 0, 3]]], [7.0, 4, [[2, 13, "side", -1, 520, 0]]]]},
	7: {"name": "Big One", "hearts_bonus": 1, "tutorial": "big",
		"waves": [[1.0, 0, [[3, 20, "sky", 540, 0, 6]]], [6.0, 6, [[1, 11, "side", -1, 540, 2], [1, 11, "side", 1, 540, 5]]]]},
	8: {"name": "Color Chain", "hearts_bonus": 1, "tutorial": "chain",
		"waves": [[1.0, 0, [[2, 12, "side", -1, 520, 1]]], [3.0, 2, [[2, 12, "side", 1, 560, 1]]], [5.0, 2, [[2, 12, "sky", 540, 0, 1]]], [8.0, 3, [[1, 10, "side", -1, 560, 0]]]]},
	9: {"name": "Fever", "hearts_bonus": 1, "tutorial": "fever", "fever_start": 0.6,
		"waves": [[1.0, 0, [[1, 10, "side", -1, 520, 3], [1, 10, "side", 1, 560, 4]]], [3.0, 2, [[1, 10, "sky", 540, 0, 5]]], [6.0, 3, [[2, 13, "side", -1, 520, 0]]], [8.0, 3, [[2, 13, "side", 1, 540, 1]]], [10.0, 3, [[1, 10, "sky", 320, 0, 2], [1, 10, "sky", 760, 0, 6]]]]},
	10: {"name": "Baby King Gloop", "hearts_bonus": 1, "tutorial": "boss",
		"boss": {"kind": 0, "tier": 0, "hp": 105.0, "r": 170.0, "first_attack": 14.0, "color": 0},
		"waves": [[18.0, 99, [[1, 9, "side", -1, 520, 1]]]]},
}

static func build(level: int) -> Dictionary:
	var src: Dictionary = DATA[level]
	var waves := []
	var leaves := 0
	var total := 0.0
	for w in src["waves"]:
		var items := []
		for it in w[2]:
			var size: int = it[0]
			var item := {"size": size, "hp": float(it[1]), "spawn": it[2], "color": it[5], "type": "gloob"}
			if it[2] == "side":
				item["side"] = it[3]
				item["y"] = it[4]
			else:
				item["x"] = it[3]
			items.append(item)
			leaves += BattleSim.LEAVES[size]
			total += float(it[1]) * (size + 1)
		waves.append({"at": w[0], "gate": w[1], "items": items})
	var boss: Dictionary = src.get("boss", {})
	if not boss.is_empty():
		total += float(boss["hp"])
		leaves += 8
	var dv := Difficulty.d(level)
	var income := Econ.income_for(total, dv)
	var cpl: int = src.get("coin_per_leaf", max(1, int(round(income * 0.7 / max(leaves, 1)))))
	return {
		"level": level, "name": src["name"], "planet": 0, "tod": 0, "mode": "classic", "mods": {},
		"waves": waves, "boss": boss, "total_hp": total, "leaves": leaves,
		"coin_per_leaf": cpl, "win_coins": max(5, income - cpl * leaves),
		"drop_chance": 0.12 if level >= 5 else 0.0, "drops": Difficulty.unlocked_drops(level),
		"forced_drop": src.get("forced_drop", ""), "fever_start": src.get("fever_start", 0.0),
		"guardian": src.get("guardian", false), "hearts_bonus": src.get("hearts_bonus", 0),
		"revives": 0 if src.get("guardian", false) else 1,
		"tutorial": src.get("tutorial", ""), "speed": 0.78, "par": 40.0 + level * 2.0,
		"seed": 1000 + level, "d": dv, "starter": true,
	}

static func total_hp(level: int) -> float:
	var src: Dictionary = DATA[level]
	var total := 0.0
	for w in src["waves"]:
		for it in w[2]:
			total += float(it[1]) * (int(it[0]) + 1)
	var boss: Dictionary = src.get("boss", {})
	if not boss.is_empty():
		total += float(boss["hp"])
	return total
