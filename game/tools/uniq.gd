## Full uniqueness check: every level's complete layout (sizes, types, spawns, sides, positions,
## timing, gates, mode, modifiers, boss) must differ from every other level.
extends SceneTree
func _initialize() -> void:
	var seen := {}
	var dups := []
	for lvl in range(1, Difficulty.MAX_LEVEL + 1):
		var l := LevelForge.build(lvl)
		var parts := [l.get("mode", ""), JSON.stringify(l.get("mods", {})), JSON.stringify(l.get("boss", {}).get("kind", -1)), str(l.get("boss", {}).get("tier", -1))]
		for w in l["waves"]:
			parts.append("w%.1f/%d" % [float(w["at"]), int(w.get("gate", 0))])
			for it in w["items"]:
				parts.append("%d%s%s%d|%d|%d" % [it["size"], str(it.get("type", "g")), str(it.get("spawn", "s")), int(it.get("side", 0)), int(float(it.get("x", 0)) / 10.0), int(float(it.get("y", 0)) / 10.0)])
		var sig := "|".join(parts).md5_text()
		if seen.has(sig):
			dups.append([seen[sig], lvl])
		else:
			seen[sig] = lvl
	print("UNIQ levels=%d unique=%d duplicates=%d %s" % [Difficulty.MAX_LEVEL, seen.size(), dups.size(), str(dups.slice(0, 10))])
	quit()
