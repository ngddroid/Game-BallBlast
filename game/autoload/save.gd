## Player progress and settings. JSON in user:// with a checksum, written atomically
## (temp file + rename) and mirrored to a backup copy.
extends Node

signal changed(key: String)

const MAX_LEVEL := 10000
const FILE := "user://blobfall_save.json"
const BACKUP := "user://blobfall_save.bak"
const VERSION := 1

# Per-level byte: bit0 completed, bit1 unlocked, bit2..4 stars (clear, flawless, speedy).
const B_DONE := 1
const B_OPEN := 2
const B_STAR_CLEAR := 4
const B_STAR_FLAWLESS := 8
const B_STAR_SPEEDY := 16

var data: Dictionary = {}
var levels := PackedByteArray()
## On Android the native app owns the save file in menus. Godot only writes it while a battle runs
## (between Bridge command "start" and the battle's end); otherwise its copy is read-only.
var writer := true
var _dirty := false
var _save_timer := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if Engine.has_singleton("BlastBridge"):
		writer = false
	_load()

## Re-reads the file written by the native app (called when a battle starts).
func reload() -> void:
	_load()
	_dirty = false

func defaults() -> Dictionary:
	return {
		"version": VERSION,
		"coins": 0, "gems": 0, "xp": 0,
		"current_level": 1,
		"upgrades": {"power": 0, "rate": 0, "armor": 0, "magnet": 0, "crit": 0, "coin": 0},
		"owned": {
			"cannons": {"blaster": 1}, "rovers": ["classic_zip"], "pets": [], "supers": ["mega_beam"], "sides": [],
			"themes": [], "ui_themes": ["sky"], "trails": ["classic"], "avatars": [1],
		},
		"equipped": {
			"cannon": "blaster", "rover": "classic_zip", "pet": "", "super": "mega_beam", "side": "",
			"theme": "", "ui_theme": "sky", "trail": "classic", "avatar": 1,
		},
		"settings": {
			"music": 0.8, "sfx": 0.9, "vibration": 1, "quality": "auto", "fps": 60,
			"focus": false, "dmg_numbers": true, "reduced_motion": false, "language": "en",
		},
		"flags": {"onboarding_done": false, "garage_tip": false, "quality_benchmarked": false},
		"intro_seen": {},
		"starter_losses": {},
		"daily": {
			"login_day": -1, "login_streak": 0, "login_claimed": -1,
			"mission_day": -1, "missions": [],
			"chest_ready_at": 0, "deals_day": -1, "deals": [], "deals_bought": [],
			"challenge_day": -1,
		},
		"factory": {"last_claim": 0, "level": 1},
		"stats": {
			"pops": 0, "bosses": 0, "levels_won": 0, "play_seconds": 0, "shots": 0, "hits": 0,
			"coins_earned": 0, "dashes": 0, "fevers": 0, "supers": 0, "perfect": 0, "deaths": 0,
		},
		"achievements": {},
		"best": {"endless_wave": 0, "boss_rush": 0},
		"chests_opened": 0,
		"star_chests_claimed": 0,
	}

# ---------------------------------------------------------------- load / save

func _load() -> void:
	data = defaults()
	levels = PackedByteArray()
	levels.resize(MAX_LEVEL + 1)
	var loaded := _read(FILE)
	if loaded.is_empty():
		loaded = _read(BACKUP)
	if not loaded.is_empty():
		_merge(data, loaded)
		var raw := Marshalls.base64_to_raw(str(loaded.get("levels_b64", "")))
		if raw.size() == MAX_LEVEL + 1:
			levels = raw
	levels[1] = levels[1] | B_OPEN
	# saves from before the Daylight redesign: switch to the new default menu theme once
	if not data["flags"].get("v2_theme", false):
		data["flags"]["v2_theme"] = true
		if not "sky" in data["owned"]["ui_themes"]:
			data["owned"]["ui_themes"].append("sky")
		if data["equipped"].get("ui_theme", "") == "galaxy":
			data["equipped"]["ui_theme"] = "sky"

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	# The checksum covers the exact stored body text (numbers re-serialize differently).
	var text := str(parsed.get("body", ""))
	if str(parsed.get("sum", "")) != text.sha256_text().substr(0, 16):
		push_warning("save checksum mismatch: " + path)
		return {}
	var body = JSON.parse_string(text)
	return body if typeof(body) == TYPE_DICTIONARY else {}

func _merge(into: Dictionary, src: Dictionary) -> void:
	for k in src:
		if into.has(k) and typeof(into[k]) == TYPE_DICTIONARY and typeof(src[k]) == TYPE_DICTIONARY:
			_merge(into[k], src[k])
		else:
			into[k] = src[k]

func flush() -> void:
	if not writer:
		_dirty = false
		return
	data["levels_b64"] = Marshalls.raw_to_base64(levels)
	var text := JSON.stringify(data)
	var doc := {"sum": text.sha256_text().substr(0, 16), "body": text}
	var tmp := FILE + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("save failed: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(doc))
	f.close()
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(FILE):
		dir.copy(FILE, BACKUP)
	dir.rename(tmp, FILE)
	_dirty = false

func mark_dirty() -> void:
	_dirty = true
	_save_timer = 1.5

func _process(delta: float) -> void:
	if _dirty:
		_save_timer -= delta
		if _save_timer <= 0.0:
			flush()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _dirty:
			flush()

func reset_all() -> void:
	data = defaults()
	levels = PackedByteArray()
	levels.resize(MAX_LEVEL + 1)
	levels[1] = B_OPEN
	flush()
	changed.emit("all")

# ---------------------------------------------------------------- accessors

func setting(key: String, fallback = null):
	return data["settings"].get(key, fallback)

func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	mark_dirty()
	changed.emit("settings")

func flag(key: String) -> bool:
	return bool(data["flags"].get(key, false))

func set_flag(key: String, value: bool = true) -> void:
	data["flags"][key] = value
	mark_dirty()

func coins() -> int:
	return int(data["coins"])

func gems() -> int:
	return int(data["gems"])

func add_coins(n: int) -> void:
	data["coins"] = max(0, coins() + n)
	if n > 0:
		data["stats"]["coins_earned"] = int(data["stats"]["coins_earned"]) + n
	mark_dirty()
	changed.emit("coins")

func add_gems(n: int) -> void:
	data["gems"] = max(0, gems() + n)
	mark_dirty()
	changed.emit("gems")

func spend(currency: String, n: int) -> bool:
	var have := coins() if currency == "coins" else gems()
	if have < n:
		return false
	if currency == "coins":
		add_coins(-n)
	else:
		add_gems(-n)
	return true

func stat_add(key: String, n: int = 1) -> void:
	data["stats"][key] = int(data["stats"].get(key, 0)) + n
	mark_dirty()

func stat(key: String) -> int:
	return int(data["stats"].get(key, 0))

func upgrade(key: String) -> int:
	return int(data["upgrades"].get(key, 0))

func set_upgrade(key: String, v: int) -> void:
	data["upgrades"][key] = v
	mark_dirty()
	changed.emit("upgrades")

# ---------------------------------------------------------------- levels

func is_done(level: int) -> bool:
	return level >= 1 and level <= MAX_LEVEL and (levels[level] & B_DONE) != 0

func is_open(level: int) -> bool:
	return level >= 1 and level <= MAX_LEVEL and (levels[level] & (B_OPEN | B_DONE)) != 0

func unlock(level: int) -> void:
	if level >= 1 and level <= MAX_LEVEL:
		levels[level] = levels[level] | B_OPEN
		mark_dirty()
		changed.emit("levels")

func stars_mask(level: int) -> int:
	return (levels[level] >> 2) & 7

func star_count(level: int) -> int:
	var m := stars_mask(level)
	return (m & 1) + ((m >> 1) & 1) + ((m >> 2) & 1)

## Records a win; returns the stars that are new this time (bitmask).
func complete(level: int, stars: int) -> int:
	var before := stars_mask(level)
	var merged := before | (stars & 7)
	levels[level] = (levels[level] & 3) | B_DONE | B_OPEN | (merged << 2)
	if level < MAX_LEVEL:
		levels[level + 1] = levels[level + 1] | B_OPEN
	data["current_level"] = clampi(_next_open(level), 1, MAX_LEVEL)
	mark_dirty()
	changed.emit("levels")
	return merged & ~before

func _next_open(level: int) -> int:
	# The next level to play: the first not-yet-completed level after the one just won.
	var l := level + 1
	while l <= MAX_LEVEL and is_done(l):
		l += 1
	return min(l, MAX_LEVEL)

func current_level() -> int:
	return int(data["current_level"])

func highest_done() -> int:
	var h := 0
	for l in range(1, MAX_LEVEL + 1):
		if levels[l] & B_DONE:
			h = l
	return h

func total_stars() -> int:
	var t := 0
	for l in range(1, MAX_LEVEL + 1):
		var m := (levels[l] >> 2) & 7
		if m:
			t += (m & 1) + ((m >> 1) & 1) + ((m >> 2) & 1)
	return t
