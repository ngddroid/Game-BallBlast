## Headless stress test for balls leaving the arena. The rover parks at an edge (where side spawns land on it)
## while firing in bursts, and every ball is watched: a ball fully outside the arena for more than 3 s is "lost".
##   Godot --headless --path game --script res://tools/edge_test.gd -- <from> <to> [weapon]
extends SceneTree

const LOST_AFTER := 3.0
const MAX_TIME := 240.0

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[0]) if a.size() > 0 else 11
	var to := int(a[1]) if a.size() > 1 else from + 40
	var weapon: String = a[2] if a.size() > 2 else "blaster"
	var lost_levels := 0
	var lost_balls := 0
	var warps := 0
	var played := 0
	var ended := 0
	for lvl in range(from, to + 1):
		var level := LevelForge.build(lvl)
		var lo := Econ.expected_loadout(lvl, 1.0)
		lo["weapon"] = weapon
		lo["hearts"] = 99
		for side in [-1, 1]:
			var sim := BattleSim.new()
			sim.setup(level, lo, 7 + lvl * 3 + side)
			var out := {}
			var lost := {}
			var park := BattleSim.ROVER_MIN_X if side < 0 else BattleSim.ROVER_MAX_X
			while sim.time < MAX_TIME and not sim.won and not sim.lost:
				# fire in bursts so balls survive long enough to roll onto the parked rover
				var fire := fmod(sim.time, 4.0) < 2.2
				sim.step({"fire": fire, "x": park, "dash": 0, "super": false})
				for e in sim.events:
					if e[0] == "warp":
						warps += 1
				sim.events.clear()
				for b in sim.blobs:
					if not b.alive or b.is_boss or b.stack_id >= 0:
						continue
					var outside: bool = b.x + b.r < 0.0 or b.x - b.r > BattleSim.W or b.y + b.r < -700.0
					if outside:
						out[b.id] = float(out.get(b.id, 0.0)) + BattleSim.DT
						if out[b.id] > LOST_AFTER and not lost.has(b.id):
							lost[b.id] = true
							print("  lost id=%d x=%.0f y=%.0f vx=%.0f vy=%.0f r=%.0f type=%s entering=%s comet=%s" % [b.id, b.x, b.y, b.vx, b.vy, b.r, b.type, b.entering, b.comet])
					else:
						out.erase(b.id)
			played += 1
			if sim.won or sim.lost:
				ended += 1
			if not lost.is_empty():
				lost_levels += 1
				lost_balls += lost.size()
				print("L%d side=%d LOST %d ball(s) t=%.0f won=%s" % [lvl, side, lost.size(), sim.time, sim.won])
	print("EDGE_TEST levels %d-%d weapon=%s runs=%d ended=%d lost_runs=%d lost_balls=%d warps=%d" % [from, to, weapon, played, ended, lost_levels, lost_balls, warps])
	quit()
