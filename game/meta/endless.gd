## Endless Storm: waves keep coming and get harder until the rover runs out of hearts.
## Wave HP follows the player's own firepower, so every loadout gets a real challenge.
class_name Endless
extends RefCounted

static func unlocked() -> bool:
	return Save.highest_done() >= 15

static func start_level() -> Dictionary:
	var lvl := LevelForge.build(11)
	lvl["waves"] = []
	lvl["boss"] = {}
	lvl["planet"] = randi() % 8
	lvl["mode"] = "classic"
	lvl["mods"] = {}
	lvl["total_hp"] = 1.0e12
	lvl["endless"] = true
	lvl["drop_chance"] = 0.08
	lvl["drops"] = Difficulty.unlocked_drops(max(Save.highest_done(), 22))
	lvl["coin_per_leaf"] = 2
	return lvl

## Called every frame by the battle screen: keeps one wave queued ahead.
static func feed(sim: BattleSim, screen) -> void:
	if sim.won or sim.lost:
		return
	if sim.wave_i < sim.waves.size():
		return
	screen._endless_wave += 1
	var w: int = screen._endless_wave
	var dv: float = min(1.0, 0.12 + 0.035 * w)
	var dps: float = sim.dps()
	var rng := RandomNumberGenerator.new()
	rng.seed = w * 7919 + int(Time.get_ticks_msec())
	var budget: float = dps * (10.0 + 4.0 * dv) * (0.7 + 0.5 * dv)
	var n := 1 + int(2.0 * dv) + rng.randi_range(0, 1)
	var items := []
	var types := Difficulty.unlocked_types(max(Save.highest_done(), 11))
	for k in n:
		var size := clampi(int(rng.randf_range(1.0, 2.5 + 2.0 * dv)), 1, 4)
		var t := "gloob"
		if not types.is_empty() and rng.randf() < 0.3 * dv:
			t = types[rng.randi() % types.size()]
			if t == "twinlink":
				t = "gloob"
		var hp: float = max(1.0, budget / float(n) / float(size + 1))
		var it := {"size": size, "hp": hp, "type": t, "color": rng.randi() % 8}
		if rng.randf() < 0.55:
			it["spawn"] = "side"
			it["side"] = -1 if rng.randf() < 0.5 else 1
			it["y"] = rng.randf_range(380.0, 760.0)
		else:
			it["spawn"] = "sky"
			it["x"] = rng.randf_range(160.0, 920.0)
		items.append(it)
	sim.speed_mul = Difficulty.speed(dv)
	sim.waves.append({"at": sim.time + (1.0 if w > 1 else 0.6), "gate": int(2 + 10 * dv), "items": items})
	if w > 1:
		screen._show_banner("WAVE %d" % w, Color("#7FE8FF"))
