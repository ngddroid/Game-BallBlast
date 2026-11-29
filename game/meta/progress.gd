## Level results, rewards, stars, unlock rules and the Starter Orbit safety net.
class_name Progress
extends RefCounted

const REVIVE_GEMS := 10

static func dash_unlocked() -> bool:
	return Save.is_done(5) or Save.current_level() >= 6

## Starter levels get easier after each loss (−15% HP per loss, at most −40%).
static func apply_starter_help(lvl: Dictionary) -> void:
	var l: int = lvl.get("level", 1)
	if l > 10:
		return
	var losses: int = int(Save.data["starter_losses"].get(str(l), 0))
	if losses <= 0:
		return
	var k: float = 1.0 - min(0.4, 0.15 * losses)
	for w in lvl["waves"]:
		for it in w["items"]:
			it["hp"] = max(1.0, float(it["hp"]) * k)
	if not lvl["boss"].is_empty():
		lvl["boss"]["hp"] = float(lvl["boss"]["hp"]) * k
	lvl["total_hp"] = float(lvl["total_hp"]) * k

static func coin_multiplier() -> float:
	var m := 1.0 + Econ.coin_bonus(Save.upgrade("coin"))
	m += float(Catalog.perks(str(Save.data["equipped"].get("rover", ""))).get("coins", 0.0))
	return m

## Applies the outcome of a battle to the save and returns what the result panel shows.
static func finish(mode: String, level_no: int, lvl: Dictionary, sim: BattleSim, won: bool, coins_run: int, seconds: float, _screen) -> Dictionary:
	var res := {"won": won, "mode": mode, "level": level_no, "progress": sim.progress(), "gems": 0, "stars": 0, "new_stars": 0, "boss": not lvl.get("boss", {}).is_empty()}
	var bonus := 0
	Save.stat_add("play_seconds", int(seconds))
	Save.stat_add("shots", sim.shots)
	Save.stat_add("hits", sim.hits)
	if not won:
		Save.stat_add("deaths")
		if mode == "level" and level_no <= 10:
			var k := str(level_no)
			Save.data["starter_losses"][k] = int(Save.data["starter_losses"].get(k, 0)) + 1
	match mode:
		"level":
			if won:
				var mask := 1
				if sim.hits_taken == 0:
					mask |= 2
				if seconds <= float(lvl.get("par", 60.0)):
					mask |= 4
				var first := not Save.is_done(level_no)
				res["new_stars"] = Save.complete(level_no, mask)
				res["stars"] = mask
				bonus = int(lvl.get("win_coins", 10))
				if not first:
					bonus = bonus / 2
				if res["boss"] and first:
					res["gems"] = 3 + min(Difficulty.boss_tier(level_no), 7)
					bonus += Econ.level_income(level_no)
					res["chest"] = "chest_boss"
				Save.stat_add("levels_won")
				if mask == 7:
					Save.stat_add("perfect")
				Save.data["xp"] = int(Save.data["xp"]) + 10 + level_no / 10
				Save.data["starter_losses"].erase(str(level_no))
				Missions.track("levels", 1)
				if res["boss"]:
					Missions.track("boss", 1)
				if mask & 2:
					Missions.track("flawless", 1)
				res["next_level"] = Save.current_level()
		"daily":
			if won and not Daily.done_today():
				Daily.mark_done()
				res["gems"] = 5
				bonus = Econ.level_income(max(11, Save.highest_done())) * 2
		"endless":
			var wave: int = _screen._endless_wave if _screen else 0
			res["wave"] = wave
			if wave > int(Save.data["best"]["endless_wave"]):
				Save.data["best"]["endless_wave"] = wave
				res["best"] = true
			bonus = wave * 15
		"bossrush":
			var beaten: int = _screen._bossrush_i + (1 if won else 0) if _screen else 0
			res["beaten"] = beaten
			if beaten > int(Save.data["best"]["boss_rush"]):
				Save.data["best"]["boss_rush"] = beaten
				res["best"] = true
			res["gems"] = beaten
	Missions.track("pops", sim.pops)
	var total := int(round(float(coins_run + bonus) * coin_multiplier()))
	res["coins"] = total
	res["coins_run"] = coins_run
	res["bonus"] = bonus
	Save.add_coins(total)
	Missions.track("coins", total)
	if res["gems"] > 0:
		Save.add_gems(res["gems"])
	Save.flush()
	Achievements.check()
	return res

## What happens when a locked level is tapped on the Route map.
static func unlock_request(level: int) -> void:
	Dialogs.unlock_level(level)
