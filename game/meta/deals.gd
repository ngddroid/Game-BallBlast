## Daily deals: three not-yet-owned items at 30% off, rotating every day.
class_name Deals
extends RefCounted

static func today() -> Array:
	var d := Missions.today()
	var pool := []
	var reach := Save.highest_done() + 1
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
	var out := []
	var tries := 0
	while out.size() < min(3, pool.size()) and tries < 50:
		tries += 1
		var p: Dictionary = pool[rng.randi() % pool.size()]
		if not out.has(p):
			out.append(p)
	return out
