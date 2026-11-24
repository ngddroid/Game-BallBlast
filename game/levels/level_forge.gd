## Deterministic level generator for levels 11–10,000. A level is rebuilt from its number
## (plus the validated seed attempt stored in level_table.bin) in about a millisecond.
## GENERATOR_VERSION must change only together with a full re-validation.
class_name LevelForge
extends RefCounted

const GENERATOR_VERSION := 1
const TABLE := "res://levels/level_table.bin"
const SALT := "blobfall-v1"
const COLORS := 8

static var _attempts := PackedByteArray()

static func attempt_for(level: int) -> int:
	if _attempts.is_empty():
		if FileAccess.file_exists(TABLE):
			_attempts = FileAccess.get_file_as_bytes(TABLE)
		if _attempts.size() < Difficulty.MAX_LEVEL + 1:
			_attempts.resize(Difficulty.MAX_LEVEL + 1)
	return int(_attempts[level])

static func build(level: int, attempt: int = -1) -> Dictionary:
	level = clampi(level, 1, Difficulty.MAX_LEVEL)
	if level <= 10:
		return StarterLevels.build(level)
	if attempt < 0:
		attempt = attempt_for(level)
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%d:%s" % [level, attempt, SALT]).hash()
	var dv := Difficulty.d(level)
	var dc := clampf(dv, 0.0, 1.0)
	var p := Econ.expected_dps(level)
	var tsec := Difficulty.target_seconds(dv)
	var budget := Difficulty.pressure(dv) * p * tsec
	var lvl := {
		"level": level, "planet": Difficulty.planet(level), "tod": Difficulty.tod(level),
		"mods": {}, "boss": {}, "d": dv, "attempt": attempt,
		"speed": Difficulty.speed(dv), "guardian": false, "hearts_bonus": 0,
		"drops": Difficulty.unlocked_drops(level), "drop_chance": 0.05 + 0.03 * dc,
		"seed": rng.randi(),
	}
	var mode := _pick_mode(level, dv, rng)
	lvl["mode"] = mode
	match mode:
		"lowgrav":
			lvl["mods"]["gravity"] = 0.62
		"wind":
			lvl["mods"]["wind"] = (140.0 + 160.0 * dc) * (1.0 if rng.randf() < 0.5 else -1.0)
		"ice":
			lvl["mods"]["ice"] = true
		"wrap":
			lvl["mods"]["wrap"] = true
		"night":
			lvl["mods"]["night"] = true
	if Difficulty.tod(level) == 2 and mode == "classic" and rng.randf() < 0.3:
		lvl["mods"]["night"] = true

	var pool := budget
	var waves := []
	var leaves_total := 0
	var total := 0.0
	var is_boss := Difficulty.is_boss(level)
	var start_at := 0.8
	if is_boss:
		var tier := Difficulty.boss_tier(level)
		var bhp := budget * 0.62
		pool = budget - bhp
		lvl["boss"] = {
			"kind": Difficulty.boss_kind(level), "tier": tier, "hp": bhp,
			"r": 175.0 + min(tier, 6) * 5.0, "first_attack": 4.0 if tier == 0 else 3.0,
			"color": Difficulty.boss_kind(level) % COLORS,
		}
		total += bhp
		leaves_total += 8
		start_at = 14.0

	# ---- roots
	var target_leaves := int(round((10.0 + 46.0 * dc) * (0.45 if is_boss else 1.0)))
	var roots := []
	var leaves := 0
	var types := Difficulty.unlocked_types(level)
	var intro := Difficulty.intro_at(level)
	var special_share: float = min(0.5, 0.6 * dc)
	if not types.is_empty():
		special_share = max(special_share, 0.15)
	var forced_type := ""
	var forced_left := 0
	if intro.get("kind", "") == "type":
		forced_type = intro["id"]
		forced_left = 2
	while leaves < target_leaves:
		var size := _pick_size(dc, rng)
		var type := "gloob"
		if forced_left > 0:
			type = forced_type
			forced_left -= 1
			size = max(size, 2) if forced_type in ["guardo", "magno", "chromo", "shell"] else size
		elif not types.is_empty() and rng.randf() < special_share:
			type = _pick_type(types, level, rng)
		if type in ["guardo", "magno", "chromo"] and size < 2:
			size = 2
		roots.append({"size": size, "type": type})
		leaves += BattleSim.LEAVES[size]
		if type == "twinlink":
			roots.append({"size": size, "type": "twinlink", "link_prev": true})
			leaves += BattleSim.LEAVES[size]

	# ---- comets (comet shower mode): small one-hit fallers, part of the budget
	var comet_hp := 0.0
	var comet_waves := 0
	if mode == "comet":
		comet_waves = 2 + int(2.0 * dc)
		comet_hp = max(1.0, p * 0.06)

	# ---- distribute HP over trees (leaves^0.85 weighting)
	var wsum := 0.0
	for r in roots:
		wsum += pow(BattleSim.LEAVES[r["size"]], 0.85)
	var comet_count := comet_waves * (4 + int(4.0 * dc))
	var tree_pool: float = max(pool - comet_hp * comet_count, pool * 0.6)
	for r in roots:
		var share := tree_pool * pow(BattleSim.LEAVES[r["size"]], 0.85) / wsum
		r["hp"] = max(1.0, share / float(r["size"] + 1))
		total += float(r["hp"]) * (r["size"] + 1)
	leaves_total += leaves

	# ---- waves
	var per_wave := 1 + int(2.0 * dc) + (1 if mode == "rift" else 0)
	var gate := clampi(int(round(2.0 + 14.0 * dc)), 2, 18) + (6 if mode == "rift" else 0)
	var at := start_at
	var i := 0
	var stack_id := 0
	var tower_done := false
	while i < roots.size():
		var n := rng.randi_range(1, per_wave)
		var items := []
		var make_tower: bool = mode == "tower" and not tower_done and i > 0
		if make_tower:
			tower_done = true
			var count := 4 + int(3.0 * dc) + rng.randi_range(0, 1)
			var tsize := 1 if dc < 0.5 else 2
			var thp: float = max(1.0, budget * 0.035 / float(tsize + 1))
			var tx := rng.randf_range(260.0, 820.0)
			for s in count:
				items.append({"size": tsize, "hp": thp, "type": "gloob", "color": rng.randi() % COLORS,
					"spawn": "stack", "stack": stack_id, "slot": s, "x": tx, "stack_speed": 40.0 + 50.0 * dc})
				total += thp * (tsize + 1)
				leaves_total += BattleSim.LEAVES[tsize]
			stack_id += 1
			waves.append({"at": at, "gate": 99, "items": items})
			at += rng.randf_range(2.0, 4.0)
			continue
		for k in n:
			if i >= roots.size():
				break
			var r: Dictionary = roots[i]
			i += 1
			var item := {"size": r["size"], "hp": r["hp"], "type": r["type"], "color": rng.randi() % COLORS}
			var roll := rng.randf()
			if mode == "chute" and roll < 0.45 and r["type"] != "twinlink":
				item["spawn"] = "chute"
				item["x"] = rng.randf_range(160.0, 920.0)
			elif roll < 0.58:
				item["spawn"] = "side"
				item["side"] = -1 if rng.randf() < 0.5 else 1
				item["y"] = rng.randf_range(380.0, 760.0)
			else:
				item["spawn"] = "sky"
				item["x"] = rng.randf_range(160.0, 920.0)
			items.append(item)
			# twinlink partner spawns right after its twin, in the same wave
			if i < roots.size() and roots[i].get("link_prev", false):
				var twin: Dictionary = roots[i]
				i += 1
				var t2 := item.duplicate()
				t2["hp"] = twin["hp"]
				t2["link_prev"] = true
				if t2["spawn"] == "side":
					t2["side"] = -int(item["side"])
				else:
					t2["x"] = clampf(1080.0 - float(item.get("x", 540.0)), 160.0, 920.0)
				items.append(t2)
		waves.append({"at": at, "gate": gate, "items": items})
		at += rng.randf_range(2.0, 5.0) * (1.1 - 0.5 * dc)
		if mode == "comet" and comet_waves > 0 and rng.randf() < 0.6:
			waves.append(_comet_wave(at, comet_hp, dc, rng))
			total += comet_hp * waves.back()["items"].size()
			comet_waves -= 1
	while comet_waves > 0:
		waves.append(_comet_wave(at, comet_hp, dc, rng))
		total += comet_hp * waves.back()["items"].size()
		comet_waves -= 1
		at += 3.0
	if mode == "rift" and not waves.is_empty():
		waves[0]["mode"] = "rift"

	var income := Econ.level_income(level)
	var cpl: int = max(1, int(round(income * 0.7 / max(leaves_total, 1))))
	lvl["waves"] = waves
	lvl["total_hp"] = total
	lvl["leaves"] = leaves_total
	lvl["coin_per_leaf"] = cpl
	lvl["win_coins"] = max(5, income - cpl * leaves_total)
	lvl["par"] = tsec * 1.15 + (8.0 if is_boss else 0.0)
	lvl["intro"] = intro
	return lvl

static func _comet_wave(at: float, hp: float, dc: float, rng: RandomNumberGenerator) -> Dictionary:
	var items := []
	var n := 4 + int(4.0 * dc)
	for k in n:
		items.append({"size": 0, "hp": hp, "type": "gloob", "color": 3, "spawn": "comet", "x": rng.randf_range(80.0, 1000.0)})
	return {"at": at, "gate": 99, "items": items, "mode": "comet"}

static func _pick_size(dc: float, rng: RandomNumberGenerator) -> int:
	var w := [0.4, 3.0 - 2.0 * dc, 4.0, 1.0 + 4.0 * dc, max(0.0, 6.0 * dc - 1.2)]
	var sum := 0.0
	for x in w:
		sum += x
	var r := rng.randf() * sum
	for s in 5:
		r -= w[s]
		if r <= 0.0:
			return s
	return 2

static func _pick_type(types: Array, level: int, rng: RandomNumberGenerator) -> String:
	var weights := []
	var sum := 0.0
	for t in types:
		var since: int = level - int(Difficulty.TYPE_INTRO[t])
		var w := 1.0 + (2.0 if since < 120 else 0.0)
		if t == "crowny":
			w *= 0.5
		weights.append(w)
		sum += w
	var r := rng.randf() * sum
	for k in types.size():
		r -= weights[k]
		if r <= 0.0:
			return types[k]
	return types.back()

const MODE_AFFINITY := {
	0: ["tower", "chute"], 1: ["chute", "wrap"], 2: ["comet", "rift"], 3: ["ice", "tower"],
	4: ["night", "rift"], 5: ["tower", "wind"], 6: ["wind", "comet"], 7: ["lowgrav", "wrap"],
}

static func _pick_mode(level: int, dv: float, rng: RandomNumberGenerator) -> String:
	for m in Difficulty.MODE_INTRO:
		if Difficulty.MODE_INTRO[m] == level:
			return m
	if Difficulty.is_boss(level):
		return "classic"
	var unlocked := []
	for m in Difficulty.MODE_INTRO:
		if level > Difficulty.MODE_INTRO[m]:
			unlocked.append(m)
	if unlocked.is_empty() or rng.randf() > 0.25 + 0.2 * clampf(dv, 0.0, 1.0):
		return "classic"
	var aff: Array = MODE_AFFINITY[Difficulty.planet(level)]
	var pool := []
	for m in unlocked:
		pool.append(m)
		if m in aff:
			pool.append(m)
			pool.append(m)
	return pool[rng.randi() % pool.size()]
