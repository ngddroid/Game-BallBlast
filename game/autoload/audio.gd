## Music (crossfading players + a Fever layer) and sound effects (voice pool with per-sound
## rate limits and pitch variance). Missing files are skipped silently.
extends Node

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const VOICES := 18

# Per-sound minimum spacing (seconds) and default pitch jitter.
const LIMITS := {
	"shot_blaster": 0.05, "shot_spread": 0.06, "hit_soft": 0.035, "hit_shell": 0.05, "hit_metal": 0.05,
	"shot_gatling": 0.07, "shot_tesla": 0.08, "shot_plasma": 0.1, "shot_frost": 0.07, "shot_ricochet": 0.07,
	"shot_rocket": 0.08,
	"coin": 0.03, "countup": 0.03, "pop_small": 0.03, "split": 0.04, "combo": 0.05, "ui_tap": 0.04,
}
const JITTER := {
	"shot_blaster": 0.06, "shot_spread": 0.06, "hit_soft": 0.12, "pop_small": 0.12, "pop_big": 0.06,
	"shot_gatling": 0.1, "shot_tesla": 0.08, "shot_plasma": 0.05, "shot_frost": 0.08,
	"split": 0.1, "coin": 0.0, "hit_shell": 0.08, "hit_metal": 0.08, "boss_hit": 0.06,
}

var _sfx: Dictionary = {}
var _last_play: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _fever: AudioStreamPlayer
var _current_music := ""
var _music_tween: Tween
var _fever_tween: Tween
var _laser: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music_a = _make_music_player()
	_music_b = _make_music_player()
	_fever = _make_music_player()
	_laser = AudioStreamPlayer.new()
	_laser.bus = "SFX"
	add_child(_laser)
	_load_all()
	apply_volumes()
	Save.changed.connect(func(k): if k == "settings": apply_volumes())

func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p

func _ensure_buses() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.5
		AudioServer.add_bus_effect(master, lim)

var _pending := {}

## Sounds load on background threads at startup so the first frame is not delayed.
func _load_all() -> void:
	var dir := DirAccess.open(SFX_DIR)
	if dir == null:
		return
	for f in dir.get_files():
		var name := f.trim_suffix(".import").trim_suffix(".remap")
		if name.ends_with(".wav") or name.ends_with(".ogg"):
			var key := name.get_basename()
			if not _sfx.has(key) and not _pending.has(key):
				var path := SFX_DIR + name
				if ResourceLoader.load_threaded_request(path) == OK:
					_pending[key] = path

func _get_sfx(name: String):
	if _sfx.has(name):
		return _sfx[name]
	if _pending.has(name):
		var path: String = _pending[name]
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_sfx[name] = ResourceLoader.load_threaded_get(path)
			_pending.erase(name)
			return _sfx[name]
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			_pending.erase(name)
	return null

func apply_volumes() -> void:
	var m: float = Save.setting("music", 0.8)
	var s: float = Save.setting("sfx", 0.9)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(max(m, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), m <= 0.001)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(max(s, 0.0001)))
	AudioServer.set_bus_mute(AudioServer.get_bus_index("SFX"), s <= 0.001)

## Plays a sound effect. `pitch` multiplies the base pitch; `vol_db` offsets volume.
func play(name: String, pitch: float = 1.0, vol_db: float = 0.0) -> void:
	var s = _get_sfx(name)
	if s == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var lim: float = LIMITS.get(name, 0.0)
	if lim > 0.0 and now - float(_last_play.get(name, -1.0)) < lim:
		return
	_last_play[name] = now
	var p := _pool[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	p.stream = s
	var j: float = JITTER.get(name, 0.03)
	p.pitch_scale = clampf(pitch * (1.0 + randf_range(-j, j)), 0.25, 4.0)
	p.volume_db = vol_db
	p.play()

func laser(on: bool) -> void:
	if on and not _laser.playing and _get_sfx("laser_loop") != null:
		_laser.stream = _sfx["laser_loop"]
		_laser.volume_db = -6.0
		_laser.play()
	elif not on and _laser.playing:
		_laser.stop()

## Crossfades to a music track by name (e.g. "music_menu"); "" fades music out.
func music(name: String, fade: float = 0.8) -> void:
	if name == _current_music:
		return
	_current_music = name
	var stream = null
	if name != "":
		var path := MUSIC_DIR + name + ".wav"
		if ResourceLoader.exists(path):
			stream = load(path)
	var incoming := _music_b if _music_a.playing and _music_a.volume_db > -40.0 else _music_a
	var outgoing := _music_a if incoming == _music_b else _music_b
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	if stream:
		incoming.stream = stream
		incoming.volume_db = -40.0
		incoming.play()
		_music_tween.tween_property(incoming, "volume_db", 0.0, fade)
	_music_tween.tween_property(outgoing, "volume_db", -80.0, fade)
	_music_tween.chain().tween_callback(func(): if outgoing.volume_db <= -79.0: outgoing.stop())

## Fever layer: fades the hype loop in over the ducked battle track.
func fever(on: bool) -> void:
	if _fever_tween:
		_fever_tween.kill()
	_fever_tween = create_tween().set_parallel(true)
	var active := _music_a if _music_a.volume_db > _music_b.volume_db else _music_b
	if on:
		var path := MUSIC_DIR + "music_fever.wav"
		if ResourceLoader.exists(path):
			_fever.stream = load(path)
			_fever.volume_db = -30.0
			_fever.play()
			_fever_tween.tween_property(_fever, "volume_db", -2.0, 0.4)
		_fever_tween.tween_property(active, "volume_db", -12.0, 0.4)
	else:
		_fever_tween.tween_property(_fever, "volume_db", -80.0, 0.8)
		_fever_tween.tween_property(active, "volume_db", 0.0, 0.8)

## Briefly lowers the music (win jingles, boss roar).
func duck(seconds: float, db: float = -14.0) -> void:
	var active := _music_a if _music_a.volume_db > _music_b.volume_db else _music_b
	var t := create_tween()
	t.tween_property(active, "volume_db", db, 0.15)
	t.tween_interval(seconds)
	t.tween_property(active, "volume_db", 0.0, 0.6)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)
