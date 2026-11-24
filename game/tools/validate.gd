## Level validator (one shard). For each level it re-rolls the seed attempt until the level
## passes every fairness check, then writes one CSV line.
##   Godot --headless --path game --script res://tools/validate.gd -- <from> <to> <out.csv> [max_attempts]
## Checks (docs/GAME_PLAN.md §8.5):
##   - structure: only introduced Gloob types/modes, boss on every 10th level, intro levels show their new thing
##   - Standard bot with the expected upgrades wins >= 4/5 runs (bosses >= 3/5)
##   - with +25% power it wins (upgrading always helps)
##   - also records a Novice run (human-like difficulty measure) and the level signature (duplicates)
extends SceneTree

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0])
	var to := int(a[1])
	var out_path: String = a[2]
	var max_attempts := int(a[3]) if a.size() > 3 else 24
	var f := FileAccess.open(out_path, FileAccess.WRITE)
	f.store_line("level,attempt,pass,d,mode,boss,wins,runs,power_win,avg_t,avg_hits,avg_prog,novice_win,novice_prog,hp,leaves,sig")
	for lvl in range(from, to + 1):
		var best := ""
		var best_score := -1.0
		var passed := false
		for attempt in max_attempts:
			var r := _check(lvl, attempt)
			if r["pass"]:
				f.store_line(r["line"])
				passed = true
				break
			if r["score"] > best_score:
				best_score = r["score"]
				best = r["line"]
		if not passed:
			f.store_line(best)
		if lvl % 100 == 0:
			f.flush()
			print("shard %d-%d at %d" % [from, to, lvl])
	f.close()
	quit()

func _check(lvl: int, attempt: int) -> Dictionary:
	var level := LevelForge.build(lvl, attempt)
	var ok_struct := _structure_ok(lvl, level)
	var boss: bool = not level["boss"].is_empty()
	var runs := 5
	var need := 3 if boss else 4
	var wins := 0
	var tt := 0.0
	var hits := 0
	var prog := 0.0
	var lo := Econ.expected_loadout(lvl, 1.0)
	var done := 0
	if ok_struct:
		for r in runs:
			var res := Bot.play(level, lo, "standard", 101 + r * 13 + attempt * 7)
			done += 1
			if res["won"]:
				wins += 1
			tt += res["time"]
			hits += res["hits"]
			prog += res["progress"]
			if wins + (runs - done) < need:
				break
	var power_win := false
	var nov := {"won": false, "progress": 0.0}
	if ok_struct and wins >= need:
		power_win = Bot.play(level, Econ.expected_loadout(lvl, 1.25), "standard", 977 + attempt)["won"]
		nov = Bot.play(level, lo, "novice", 555 + attempt)
	var passed: bool = ok_struct and wins >= need and power_win
	var n: int = max(done, 1)
	var line := "%d,%d,%d,%.4f,%s,%d,%d,%d,%d,%.1f,%.2f,%.3f,%d,%.3f,%d,%d,%s" % [
		lvl, attempt, 1 if passed else 0, float(level["d"]), level["mode"], 1 if boss else 0, wins, done,
		1 if power_win else 0, tt / n, float(hits) / n, prog / n, 1 if nov["won"] else 0, float(nov["progress"]),
		int(level["total_hp"]), int(level.get("leaves", 0)), _signature(level)]
	return {"pass": passed, "line": line, "score": float(wins) + (0.5 if power_win else 0.0) + (prog / n)}

func _structure_ok(lvl: int, level: Dictionary) -> bool:
	var unlocked := Difficulty.unlocked_types(lvl)
	if level["waves"].is_empty() and level["boss"].is_empty():
		return false
	if Difficulty.is_boss(lvl) != (not level["boss"].is_empty()):
		return false
	if float(level["total_hp"]) <= 0.0:
		return false
	var intro: Dictionary = Difficulty.intro_at(lvl)
	var seen_intro := intro.is_empty()
	for w in level["waves"]:
		for it in w["items"]:
			var t: String = it.get("type", "gloob")
			if t != "gloob" and not t in unlocked:
				return false
			if intro.get("kind", "") == "type" and t == intro["id"]:
				seen_intro = true
	if intro.get("kind", "") == "mode" and level["mode"] == intro["id"]:
		seen_intro = true
	return seen_intro

func _signature(level: Dictionary) -> String:
	var parts := []
	for w in level["waves"]:
		for it in w["items"]:
			parts.append("%d%s%s" % [it["size"], str(it.get("type", "g")).substr(0, 2), str(it.get("spawn", "s")).substr(0, 1)])
	parts.append(level["mode"])
	return ("|".join(parts)).md5_text().substr(0, 10)
