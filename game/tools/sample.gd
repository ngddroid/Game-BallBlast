## Samples levels across the range: prints win rate, avg time, hits per bucket.
extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var skill: String = a[0] if a.size() > 0 else "standard"
	var mul := float(a[1]) if a.size() > 1 else 1.0
	var runs := int(a[2]) if a.size() > 2 else 2
	var picks := [11,15,20,25,30,40,50,80,95,100,151,200,260,320,401,500,503,750,751,1000,1003,1500,1507,2000,2004,3000,3006,4000,4001,5000,5009,6000,6002,7500,7504,9000,9008,9990,9999,10000]
	var t0 := Time.get_ticks_msec()
	for lvl in picks:
		var level := LevelForge.build(lvl)
		var lo := Econ.expected_loadout(lvl, mul)
		var w := 0
		var tt := 0.0
		var hits := 0
		var prog := 0.0
		for r in runs:
			var res := Bot.play(level, lo, skill, 11 + r)
			if res["won"]: w += 1
			tt += res["time"]
			hits += res["hits"]
			prog += res["progress"]
		print("L%-5d d=%.2f mode=%-7s boss=%s hp=%-9d dps=%-8.0f win %d/%d  t=%.0fs (target %.0f)  hits=%.1f prog=%.2f" % [lvl, level["d"], level["mode"], "Y" if not level["boss"].is_empty() else "-", int(level["total_hp"]), Econ.expected_dps(lvl), w, runs, tt / runs, Difficulty.target_seconds(level["d"]), float(hits) / runs, prog / runs])
	print("elapsed %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit()
