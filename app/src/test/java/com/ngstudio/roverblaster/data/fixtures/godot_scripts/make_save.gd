extends Node
## Builds a save through the real GDScript API, flushes twice (so the .bak exists) and dumps
## what Godot reads back after reload().

func _ready() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0]
	Save.reset_all()
	Save.reload()
	Save.add_coins(20000)
	Save.add_gems(67)
	Save.spend("coins", 345)
	for l in range(1, 24):
		var mask := 1 | (2 if l % 2 == 0 else 0) | (4 if l % 3 == 0 else 0)
		Save.complete(l, mask)
	Save.unlock(30)
	Missions.refresh()
	for i in 3:
		Upgrades.buy("power")
	Upgrades.buy("rate")
	Upgrades.buy("rate")
	Missions.track("pops", 40)
	Catalog.buy("trails", Catalog.TRAILS[1])
	Save.data["equipped"]["trail"] = "rose"
	Catalog.buy("cannons", Catalog.CANNONS[1])
	Save.data["owned"]["cannons"]["twin_spread"] = 2
	Save.data["equipped"]["cannon"] = "twin_spread"
	Save.set_setting("music", 0.35)
	Save.set_setting("vibration", 2)
	Save.set_setting("quality", "low")
	Save.set_setting("fps", 90)
	Save.set_setting("focus", true)
	Save.set_flag("onboarding_done")
	Save.data["xp"] = 230
	Rewards.open_free_chest()
	Rewards.factory_amount()
	Missions.claim_login()
	Save.data["best"]["endless_wave"] = 7
	Save.stat_add("pops", 1234)
	Save.stat_add("levels_won", 23)
	Save.data["intro_seen"]["shell"] = true
	Save.data["starter_losses"]["4"] = 2
	Save.data["ach_seen"] = {"pops": 1}
	Save.data["equipped"]["avatar"] = 3
	Save.flush()
	Save.add_coins(5)
	Save.flush()
	Save.reload()
	var exp := {}
	exp["coins"] = Save.coins()
	exp["gems"] = Save.gems()
	exp["current_level"] = Save.current_level()
	exp["highest_done"] = Save.highest_done()
	exp["total_stars"] = Save.total_stars()
	var lv := []
	for l in range(1, 32):
		lv.append([l, Save.is_done(l), Save.is_open(l), Save.stars_mask(l), Save.star_count(l)])
	exp["levels"] = lv
	exp["data"] = Save.data
	exp["user_dir"] = OS.get_user_data_dir()
	exp["missions_claimable"] = Missions.claimable()
	exp["login_index"] = Missions.login_index()
	exp["free_chest_ready"] = Rewards.free_chest_ready()
	exp["factory_amount"] = Rewards.factory_amount()
	exp["player_level"] = (1 + int(sqrt(int(Save.data["xp"]) / 40.0)))  # ProfileDialog.player_level() (ui/profile_dialog.gd, removed)
	exp["loadout"] = Player.loadout()
	FileAccess.open(out_path, FileAccess.WRITE).store_string(JSON.stringify(exp, "", true, true))
	print("SAVE dir ", OS.get_user_data_dir())
	get_tree().quit()
