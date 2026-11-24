## Headless quick check: plays levels with a bot and prints results + timing.
##   Godot --headless --path game --script res://tools/run_level.gd -- <from> <to> [skill] [power_mul] [runs]
extends SceneTree

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 0 else 1
	var to := int(a[1]) if a.size() > 1 else from
	var skill: String = a[2] if a.size() > 2 else "standard"
	var mul := float(a[3]) if a.size() > 3 else 1.0
	var runs := int(a[4]) if a.size() > 4 else 1
	var t0 := Time.get_ticks_msec()
	var sim_seconds := 0.0
	var wins := 0
	var total := 0
	for lvl in range(from, to + 1):
		var level := LevelForge.build(lvl)
		var lo := Econ.expected_loadout(lvl, mul) if lvl > 10 else {"dmg": 1.0 * mul, "rate": 5.0, "streams": 1, "hearts": 2, "weapon": "blaster", "magnet": 170.0, "super": "mega_beam", "pet": ""}
		for r in runs:
			var res := Bot.play(level, lo, skill, 1 + r)
			sim_seconds += res["time"]
			total += 1
			if res["won"]:
				wins += 1
			print("L%d run%d %s t=%.1fs hits=%d prog=%.2f mode=%s hp=%s d=%.3f" % [lvl, r, "WIN " if res["won"] else ("LOSE" if res["lost"] else "TIME"), res["time"], res["hits"], res["progress"], level.get("mode", ""), str(int(level["total_hp"])), float(level.get("d", 0.0))])
	var ms := Time.get_ticks_msec() - t0
	print("wins %d/%d  real %.1fs  sim %.0fs  speedup x%.0f" % [wins, total, ms / 1000.0, sim_seconds, sim_seconds / max(ms / 1000.0, 0.001)])
	quit()
