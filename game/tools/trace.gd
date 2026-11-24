extends SceneTree
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var lvl := int(a[0])
	var skill: String = a[1]
	var seed_v := int(a[2]) if a.size() > 2 else 1
	var level := LevelForge.build(lvl)
	var lo := {"dmg": 1.0, "rate": 5.0, "streams": 1, "hearts": 2, "weapon": "blaster", "magnet": 170.0, "super": "mega_beam", "pet": ""}
	if lvl > 10:
		lo = Econ.expected_loadout(lvl)
	var sim := BattleSim.new()
	sim.setup(level, lo, seed_v)
	var bot := Bot.new(skill, seed_v * 31 + 7)
	var hist := []
	for i in 60 * 120:
		var inp := bot.decide(sim)
		sim.step(inp)
		var snap := "t=%.2f rx=%.0f tgt=%.0f |" % [sim.time, sim.rx, inp["x"]]
		for b in sim.blobs:
			if b.alive:
				snap += " [s%d x%.0f y%.0f vx%.0f vy%.0f]" % [b.size, b.x, b.y, b.vx, b.vy]
		hist.append(snap)
		for e in sim.events:
			if e[0] == "rover_hit" or e[0] == "guardian":
				print("HIT at ", "%.2f" % sim.time)
				for k in range(max(0, hist.size() - 40), hist.size(), 4):
					print("   ", hist[k])
		sim.events.clear()
		if sim.won or sim.lost:
			break
	print("end won=", sim.won)
	quit()
