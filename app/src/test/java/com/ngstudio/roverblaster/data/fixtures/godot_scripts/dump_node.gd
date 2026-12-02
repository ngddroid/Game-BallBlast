extends Node
## Dumps reference values from the real GDScript meta code for the Kotlin port tests.

var out := {}

func _set_highest(h: int) -> void:
	var sv = get_tree().root.get_node("Save")
	sv.levels = PackedByteArray()
	sv.levels.resize(10001)
	sv.levels[1] = 2
	if h > 0:
		sv.levels[h] = 3

func _ready() -> void:
	var sv = get_tree().root.get_node("Save")
	var path: String = OS.get_cmdline_user_args()[0]
	sv.reload()
	out["today"] = Missions.today()
	out["now"] = Rewards.now()
	# ---------------- RNG
	var seeds := [0, 1, 7, 42, 12345, -1, -987654321, 9223372036854775807, -9223372036854775807 - 1, 4294967296, 20414 * 31 + 7, 20414 * 977, int(out["today"]) * 31 + 7, int(out["today"]) * 977]
	var rng_out := []
	for s in seeds:
		var e := {"seed": s}
		var r := RandomNumberGenerator.new()
		r.seed = s
		e["state0"] = r.state
		var a := []
		for i in 24:
			a.append(r.randi())
		e["randi"] = a
		r.seed = s
		var f := []
		for i in 24:
			f.append(r.randf())
		e["randf"] = f
		r.seed = s
		var ri := []
		for pr in [[0, 1], [0, 10], [-5, 5], [10, 0], [3, 3], [-100, -50], [0, 2147483647], [-2147483648, 2147483647], [1, 6], [0, 0], [7, 2]]:
			for i in 6:
				ri.append(r.randi_range(pr[0], pr[1]))
		e["randi_range"] = ri
		r.seed = s
		var rf := []
		for pr in [[0.0, 1.0], [1.0, 2.5], [380.0, 760.0], [160.0, 920.0], [-3.0, 3.0], [5.0, 1.0], [1.0, 4.62]]:
			for i in 6:
				rf.append(r.randf_range(pr[0], pr[1]))
		e["randf_range"] = rf
		e["state_end"] = r.state
		rng_out.append(e)
	out["rng"] = rng_out
	# ---------------- Econ table
	var tab_d := PackedFloat64Array()
	var ints := ""
	var samples := []
	for l in range(1, 10001):
		var e: Array = Econ.expected(l)
		tab_d.append(float(e[0]))
		tab_d.append(float(e[3]))
		tab_d.append(Difficulty.d(l))
		ints += "%d,%d,%d;" % [int(e[1]), int(e[2]), int(e[4])]
		if l <= 30 or l % 97 == 0 or l == 10000:
			samples.append([l, e[0], e[1], e[2], e[3], e[4], Difficulty.d(l)])
	out["econ_doubles_sha256"] = tab_d.to_byte_array().get_string_from_ascii().sha256_text() if false else _sha(tab_d.to_byte_array())
	out["econ_ints_sha256"] = ints.sha256_text()
	out["econ_samples"] = samples
	var costs := {}
	for k in ["power", "rate", "magnet", "crit", "coinbonus", "armor"]:
		var arr := []
		var top := 3001 if k == "power" else 50
		for n in top:
			match k:
				"power": arr.append(Econ.cost_power(n))
				"rate": arr.append(Econ.cost_rate(n))
				"magnet": arr.append(Econ.cost_magnet(n))
				"crit": arr.append(Econ.cost_crit(n))
				"coinbonus": arr.append(Econ.cost_coinbonus(n))
				"armor": arr.append(Econ.cost_armor(min(n, 1)))
		costs[k] = arr
	out["costs"] = costs
	var vals := []
	for n in [0, 1, 2, 5, 10, 11, 12, 13, 24, 36, 42, 43, 44, 50, 100, 200, 500, 1000, 3000]:
		vals.append([n, Econ.dmg_at(n), Econ.rate_at(n), Econ.streams_at(n), Econ.magnet_radius(n), Econ.crit_chance(n), Econ.coin_bonus(n)])
	out["econ_vals"] = vals
	var incomes := []
	for pr in [[1.0, 0.0], [32.0, 0.02], [123.5, 0.5], [1.0e9, 1.03], [0.2, 0.1]]:
		incomes.append([pr[0], pr[1], Econ.income_for(pr[0], pr[1])])
	out["income_for"] = incomes
	# ---------------- Upgrades
	var vt := []
	for key in ["power", "rate", "armor", "magnet", "crit", "coin"]:
		for l in [0, 1, 2, 5, 10, 12, 24, 36, 42, 43, 80, 81, 82, 100, 200, 500, 1000, 3000]:
			sv.data["upgrades"][key] = l
			vt.append([key, l, Upgrades.value_text(key, l), Upgrades.cost(key), Upgrades.maxed(key)])
		sv.data["upgrades"][key] = 0
	out["value_text"] = vt
	var tips := []
	for nm in [[0, 0], [1, 0], [0, 1], [5, 3], [10, 2], [3, 10], [40, 20], [100, 43], [7, 7], [20, 11], [20, 12]]:
		sv.data["upgrades"]["power"] = nm[0]
		sv.data["upgrades"]["rate"] = nm[1]
		tips.append([nm[0], nm[1], Upgrades.best_tip()["key"]])
	sv.data["upgrades"]["power"] = 0
	sv.data["upgrades"]["rate"] = 0
	out["best_tip"] = tips
	# ---------------- formatting
	var nums := []
	for v in [0.0, -5.0, 0.3, 0.5, 1.0, 9.99, 10.0001, 999.0, 999.9999, 1000.0, 1049.0, 1050.0, 1250.0, 1350.0, 12400.0, 99949.0, 99950.0, 99999.0, 100000.0, 999999.0, 1000000.0, 1250000.0, 3.1e6, 45.0e9, 1.0e15, 1.0e18, 1.0e21, 1.0e24, -1500.0, 123456789.0, 2500.0 * 0.7, 167.5, 1.612]:
		nums.append([v, UIKit.num(v)])
	out["num"] = nums
	var com := []
	for v in [0, 5, 999, 1000, 12345, 1234567, -1234567, -12, 1000000000]:
		com.append([v, UIKit.commas(v)])
	out["commas"] = com
	# ---------------- catalog
	var csc := []
	for s in 7:
		csc.append(Catalog.cannon_star_cost(s))
	out["cannon_star_cost"] = csc
	out["planet_themes"] = Catalog.planet_themes()
	out["ui_themes"] = Catalog.ui_themes()
	# ---------------- per highest_done
	var per := []
	for h in [0, 1, 5, 9, 10, 11, 12, 14, 15, 29, 30, 39, 40, 41, 49, 50, 99, 100, 101, 299, 300, 301, 1000, 5000, 9999, 10000]:
		_set_highest(h)
		var e := {"h": h, "highest": sv.highest_done()}
		sv.data["daily"]["mission_day"] = -1
		sv.data["daily"]["missions"] = []
		Missions.refresh()
		e["missions"] = sv.data["daily"]["missions"].duplicate(true)
		var dl := []
		for dd in Deals.today():
			dl.append([dd["group"], dd["item"]["id"], int(dd["item"]["price"] * 0.7)])
		e["deals"] = dl
		e["chest_wood"] = Rewards.chest_contents("chest_wood")
		e["chest_gold"] = Rewards.chest_contents("chest_gold")
		e["chest_boss"] = Rewards.chest_contents("chest_boss")
		var fr := []
		for fl in [1, 2, 5]:
			sv.data["factory"]["level"] = fl
			fr.append(Rewards.factory_rate())
			fr.append(Rewards.factory_upgrade_cost())
		sv.data["factory"]["level"] = 1
		e["factory"] = fr
		e["daily_unlocked"] = Daily.unlocked()
		e["endless_unlocked"] = Endless.unlocked()
		e["bossrush_unlocked"] = BossRush.unlocked()
		e["bossrush_levels_single"] = BossRush.levels()
		e["planets_value"] = Achievements.value("planets")
		e["exchange"] = maxi(500, Econ.level_income(maxi(1, sv.highest_done())) * 6)
		per.append(e)
	out["per_highest"] = per
	# missions/deals for other days: verbatim copy of the logic with an explicit day
	var other := []
	for t in [0, 1, 2, 3, 100, 20000, 20413, 20414, 20415, 20500, 21000, 30000]:
		for h in [0, 10, 45, 350]:
			_set_highest(h)
			other.append({"t": t, "h": h, "missions": _missions_for(t), "deals": _deals_for(t)})
	out["missions_other_days"] = other
	# ---------------- login track
	var t0 := Missions.today()
	var lg := []
	for st in [[-1, 0, -1], [t0 - 1, 3, t0 - 1], [t0 - 2, 3, t0 - 2], [t0, 4, t0], [t0 - 1, 7, t0 - 1], [t0 - 1, 6, t0 - 1], [t0 - 1, 13, t0 - 1], [t0 + 5, 2, -1]]:
		sv.data["daily"]["login_day"] = st[0]
		sv.data["daily"]["login_streak"] = st[1]
		sv.data["daily"]["login_claimed"] = st[2]
		var idx := Missions.login_index()
		_set_highest(20)
		sv.data["coins"] = 0
		sv.data["gems"] = 0
		var got := Missions.claim_login()
		lg.append({"state": st, "index": idx, "got": got, "coins": sv.coins(), "gems": sv.gems(), "after": [sv.data["daily"]["login_day"], sv.data["daily"]["login_streak"], sv.data["daily"]["login_claimed"]], "index_after": Missions.login_index()})
	out["login"] = lg
	# ---------------- boss rush levels
	var brs := []
	for spec in [[35, [10, 20, 30]], [77, [10, 30, 50, 60, 70]], [125, [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120]], [125, [10, 120]], [9, []], [41, [20, 40]]]:
		_set_highest(0)
		for l in spec[1]:
			sv.levels[l] = 3
		sv.levels[spec[0]] = 3
		brs.append([spec[0], spec[1], BossRush.levels(), sv.highest_done()])
	out["bossrush"] = brs
	# ---------------- player loadout / level
	var lds := []
	for spec in [["blaster", 1, "classic_zip", 0, 0, 0, 0, 0], ["twin_spread", 3, "monster_wheels", 10, 12, 1, 4, 3], ["rocket_pod", 5, "star_shuttle", 100, 43, 1, 20, 20], ["pulse_laser", 2, "hover_tank", 3, 25, 0, 2, 5], ["ricochet", 4, "steam_crawler", 0, 0, 0, 0, 0], ["blaster", 1, "candy_cart", 0, 0, 0, 0, 0], ["gatling", 2, "moon_buggy", 5, 10, 0, 1, 2, "wing_blasters"], ["tesla_coil", 1, "tread_tank", 20, 15, 2, 3, 1, "seeker_missiles"], ["plasma_orb", 3, "blaze_rig", 40, 30, 1, 5, 4, "arc_drone"], ["frost_shard", 5, "jet_bike", 80, 40, 3, 8, 6, "side_lasers"], ["rail_gun", 2, "ambulance", 30, 20, 1, 2, 3, ""], ["meteor_gun", 4, "lunar_lander", 60, 35, 2, 6, 5, "arc_drone"], ["inferno", 3, "pumpkin_coach", 90, 44, 4, 9, 8, "wing_blasters"], ["scatter_gun", 1, "f1_racer", 7, 9, 0, 1, 1, ""], ["sun_lance", 5, "mech_walker", 120, 48, 5, 12, 10, "seeker_missiles"]]:
		sv.data["equipped"]["cannon"] = spec[0]
		sv.data["owned"]["cannons"][spec[0]] = spec[1]
		sv.data["equipped"]["rover"] = spec[2]
		sv.data["equipped"]["side"] = spec[8] if spec.size() > 8 else ""
		sv.data["upgrades"]["power"] = spec[3]
		sv.data["upgrades"]["rate"] = spec[4]
		sv.data["upgrades"]["armor"] = spec[5]
		sv.data["upgrades"]["magnet"] = spec[6]
		sv.data["upgrades"]["crit"] = spec[7]
		sv.data["upgrades"]["coin"] = spec[7]
		var lo := Player.loadout()
		lds.append({"spec": spec, "loadout": lo, "firepower": UIKit.num(lo["dmg"] * lo["rate"] * lo["streams"]), "coin_mul": Progress.coin_multiplier()})
	out["loadouts"] = lds
	var pl := []
	for xp in [0, 39, 40, 159, 160, 161, 360, 1000, 12345, 1000000]:
		sv.data["xp"] = xp
		# ProfileDialog.player_level() (ui/profile_dialog.gd was removed after the port)
		pl.append([xp, 1 + int(sqrt(int(sv.data["xp"]) / 40.0))])
	out["player_level"] = pl
	# ---------------- difficulty helpers
	var dif := []
	for l in [1, 9, 10, 11, 50, 51, 100, 399, 400, 401, 800, 801, 1200, 1201, 4999, 5000, 9999, 10000]:
		dif.append([l, Difficulty.row(l), Difficulty.pos(l), Difficulty.is_boss(l), Difficulty.planet(l), Difficulty.tod(l), Difficulty.boss_kind(l), Difficulty.boss_tier(l), Difficulty.planet_name(l), Difficulty.d(l), Difficulty.unlocked_types(l), Difficulty.unlocked_drops(l), Difficulty.intro_at(l)])
	out["difficulty"] = dif
	out["boss_names"] = BattleSim.BOSS_NAMES
	# ---------------- achievements
	sv.reset_all()
	_set_highest(120)
	for l in range(1, 121):
		sv.levels[l] = 3 | (7 << 2) if l % 3 == 0 else 3 | (1 << 2)
	sv.data["stats"]["pops"] = 2500
	sv.data["stats"]["bosses"] = 12
	sv.data["stats"]["levels_won"] = 99
	sv.data["stats"]["perfect"] = 5
	sv.data["stats"]["coins_earned"] = 2000000
	sv.data["stats"]["play_seconds"] = 18000
	sv.data["chests_opened"] = 26
	sv.data["upgrades"]["power"] = 60
	sv.data["upgrades"]["rate"] = 40
	sv.data["achievements"]["pops"] = 1
	var ach := []
	for d in Achievements.DEFS:
		ach.append([d[0], Achievements.value(d[2]), Achievements.tier(d), Achievements.claimed(d)])
	out["ach_before"] = ach
	out["ach_claimable"] = Achievements.claimable_count()
	var gems_got := []
	for d in Achievements.DEFS:
		gems_got.append(Achievements.claim(d))
	out["ach_claim_gems"] = gems_got
	out["ach_gems_after"] = sv.gems()
	out["total_stars"] = sv.total_stars()
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(out, "", true, true))
	print("DUMP written ", path)
	get_tree().quit()

func _sha(b: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(b)
	return ctx.finish().hex_encode()

func _missions_for(t: int) -> Array:
	var sv = get_tree().root.get_node("Save")
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 31 + 7
	var pool := Missions.TEMPLATES.duplicate()
	if sv.highest_done() < 10:
		pool = pool.filter(func(x): return x["kind"] != "boss" and x["kind"] != "flawless")
	var tier := 0 if sv.highest_done() < 40 else (1 if sv.highest_done() < 300 else 2)
	var list := []
	for i in 3:
		var k := rng.randi() % pool.size()
		var tpl: Dictionary = pool[k]
		pool.remove_at(k)
		var goal: int = tpl["goals"][tier]
		var rw: Array = tpl["reward"]
		var amount: int
		if rw[0] == "coins":
			amount = int(round(max(150.0, Econ.level_income(max(1, sv.highest_done())) * 3.0) * float(rw[1]) / 10.0) * 10)
		else:
			amount = int(rw[1])
		list.append({"kind": tpl["kind"], "text": tpl["text"] % goal, "goal": goal, "progress": 0, "reward": [rw[0], amount], "claimed": false})
	return list

func _deals_for(d: int) -> Array:
	var sv = get_tree().root.get_node("Save")
	var pool := []
	var reach: int = sv.highest_done() + 1
	for g in [["cannons", Catalog.CANNONS], ["rovers", Catalog.ROVERS], ["pets", Catalog.PETS], ["supers", Catalog.SUPERS], ["trails", Catalog.TRAILS]]:
		for it in g[1]:
			if int(it.get("price", 0)) <= 0:
				continue
			if reach < int(it.get("level", 1)):
				continue
			pool.append({"group": g[0], "item": it})
	if pool.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = d * 977
	var out2 := []
	var tries := 0
	while out2.size() < min(3, pool.size()) and tries < 50:
		tries += 1
		var p: Dictionary = pool[rng.randi() % pool.size()]
		if not out2.has(p):
			out2.append(p)
	var res := []
	for p in out2:
		res.append([p["group"], p["item"]["id"], int(p["item"]["price"] * 0.7)])
	return res
