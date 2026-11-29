## Compares cannons with the standard bot at the expected upgrades: win rate and average clear time.
##   Godot --headless --path game --script res://tools/weapon_balance.gd -- <from> <to> [runs] [sides | id,id,...]
## With "sides" as the 4th argument it compares side weapons (blaster as the cannon) instead of cannons.
extends SceneTree

const CLASSIC := ["blaster", "twin_spread", "gatling", "pulse_laser", "tesla_coil", "ricochet", "plasma_orb", "rocket_pod", "frost_shard"]
const SIDES := ["", "wing_blasters", "seeker_missiles", "arc_drone", "side_lasers"]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 0 else 30
	var to := int(a[1]) if a.size() > 1 else from + 30
	var runs := int(a[2]) if a.size() > 2 else 2
	var sides := a.size() > 3 and a[3] == "sides"
	var weapons: Array = CLASSIC + Weapons.SPECS.keys()
	if a.size() > 3 and a[3] != "sides":
		weapons = Array(a[3].split(","))
	for w in (SIDES if sides else weapons):
		var wins := 0
		var total := 0
		var t_win := 0.0
		for lvl in range(from, to + 1):
			var level := LevelForge.build(lvl)
			var lo := Econ.expected_loadout(lvl, 1.0)
			if sides:
				lo["side"] = w
			else:
				lo["weapon"] = w
			for r in runs:
				var res := Bot.play(level, lo, "standard", 1 + r)
				total += 1
				if res["won"]:
					wins += 1
					t_win += float(res["time"])
		print("BALANCE %-15s wins %3d/%3d  avg clear %.1fs" % [w, wins, total, t_win / max(wins, 1)])
	quit()
