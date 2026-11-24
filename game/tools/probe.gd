extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var lvl := int(a[0]) if a.size() > 0 else 1
	var level := LevelForge.build(lvl)
	var lo := {"dmg": 1.0, "rate": 5.0, "streams": 1, "hearts": 2, "weapon": "blaster", "magnet": 170.0, "super": "mega_beam", "pet": ""}
	if lvl > 10:
		lo = Econ.expected_loadout(lvl)
	var sim := BattleSim.new()
	sim.record_events = false
	sim.setup(level, lo, 1)
	var bot := Bot.new("standard", 3)
	var t0 := Time.get_ticks_usec()
	for i in 60 * 60:
		sim.step(bot.decide(sim))
		if i % 120 == 0:
			print("t=%.1f wave=%d/%d blobs=%d bullets=%d leaves=%d dealt=%.0f/%.0f rx=%.0f hearts=%d" % [sim.time, sim.wave_i, sim.waves.size(), sim.blobs.size(), sim.bullets.size(), sim.leaf_units(), sim.dealt, sim.total_hp, sim.rx, sim.hearts])
		if sim.won or sim.lost:
			break
	print("done won=%s lost=%s t=%.1f  usec/step=%.0f" % [sim.won, sim.lost, sim.time, float(Time.get_ticks_usec() - t0) / max(1.0, sim.time * 60.0)])
	quit()
