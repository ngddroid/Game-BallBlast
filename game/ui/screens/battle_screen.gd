## Battle screen: HUD, touch controls (drag to move, hold to blast, double-tap to dash),
## tutorials for the Starter Orbit, banners, boss bar, pause and the win/lose flow.
extends Control

var sim: BattleSim:
	get:
		return view.sim if view else null
var view: BattleView
var level_no := 1
var mode := "level"            # level, daily, endless, bossrush
var lvl: Dictionary
var loadout: Dictionary
var glow_level := 0.0
var _touch_id := -1
var _drag_from := 0.0
var _rover_from := 540.0
var _last_tap := -1.0
var _last_tap_x := 0.0
var _top: Control
var _progress: ProgressPill
var _coins_lbl: Label
var _hearts: HBoxContainer
var _boss_bar: BossBar
var _super_btn: SuperButton
var _fever: FeverMeter
var _banner: Label
var _hold_hint: Label
var _tutorial: TutorialHand
var _paused := false
var _revived := false
var _endless_wave := 0
var _bossrush_i := 0
var _bossrush_levels: Array = []
var _result_shown := false
var _started_at := 0.0
## Embedded (Android): no Godot HUD or dialogs; the native overlay draws them from battle_state/battle_event.
var _native := false
var _state_t := 0.0
var _touched := false
## The next touch landed on the native power button: it steers, but never counts towards a double-tap dash.
var _skip_dash_tap := false

func setup(params: Dictionary) -> void:
	_native = Game.embedded()
	# Steering near the screen edges must never trigger Android's back-swipe (200 dp is the system maximum).
	Bridge.set_gesture_exclusion(int(200.0 * maxf(DisplayServer.screen_get_dpi(), 160.0) / 160.0))
	mode = params.get("mode", "level")
	level_no = int(params.get("level", Save.current_level()))
	Audio.music("music_battle_a" if level_no % 2 == 1 else "music_battle_b")
	match mode:
		"daily":
			lvl = Daily.challenge_level()
		"endless":
			lvl = Endless.start_level()
		"bossrush":
			_bossrush_levels = BossRush.levels()
			lvl = LevelForge.build(_bossrush_levels[0])
		_:
			lvl = LevelForge.build(level_no)
			Progress.apply_starter_help(lvl)
	loadout = Player.loadout(Game.trial)
	# QA: try any cannon without owning it (desktop / debug launch args: --cannon tesla_coil)
	if Game.args.has("cannon") and OS.is_debug_build():
		loadout["weapon"] = Game.arg("cannon")
	if Game.args.has("side") and OS.is_debug_build():
		loadout["side"] = Game.arg("side")
	if Game.args.has("rover") and OS.is_debug_build():
		loadout["rover"] = Game.arg("rover")
	_build()
	_start_view()

func _start_view() -> void:
	if view:
		view.queue_free()
	view = BattleView.new()
	Game.stage.add_child(view)
	view.set_base(Vector2.ZERO)
	if Game.args.has("autoplay"):
		view.bot = Bot.new("standard", 5)
	view.start(lvl, loadout)
	glow_level = view.glow_level
	view.finished.connect(_on_finished)
	if not _native:
		view.coins_changed.connect(func(c): _coins_lbl.text = UIKit.commas(c))
	view.banner.connect(_show_banner)
	view.boss_started.connect(_on_boss)
	view.hurt.connect(_on_hurt)
	_refresh_hearts()
	_started_at = Time.get_ticks_msec() / 1000.0
	if mode == "endless":
		view.sim.waves = view.sim.waves.duplicate()
	var title := "LEVEL %d" % level_no
	match mode:
		"daily":
			title = "DAILY CHALLENGE"
		"endless":
			title = "ENDLESS STORM"
		"bossrush":
			title = "BOSS RUSH"
	_intro_banner(title, Difficulty.PLANETS[int(lvl.get("planet", 0))] if mode == "level" else "")
	if not Game.trial.is_empty():
		var tname := _gear_name(str(Game.trial.values()[0]))
		get_tree().create_timer(1.9).timeout.connect(func():
			if view and not _result_shown:
				_show_banner("TRYING: " + tname.to_upper(), Color("#7CC8FF")))

func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _native:
		return
	var vs := Game.view_size()
	var top := Game.safe_top() + 18.0
	# top bar
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.position = Vector2(0, top)
	_top.size = Vector2(vs.x, 200)
	add_child(_top)
	var pause := UIKit.button("", "dark", Vector2(112, 112), "pause")
	pause.position = Vector2(28, 0)
	pause.pressed.connect(open_pause)
	_top.add_child(pause)
	_progress = ProgressPill.new()
	_progress.position = Vector2(170, 6)
	_progress.size = Vector2(vs.x - 170 - 300, 100)
	_top.add_child(_progress)
	var coin_pill := UIKit.panel("dark", 40, 6)
	coin_pill.position = Vector2(vs.x - 270, 10)
	coin_pill.size = Vector2(244, 92)
	coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(UIKit.icon("coin", 60))
	_coins_lbl = UIKit.label("0", 44)
	row.add_child(_coins_lbl)
	coin_pill.add_content(row, Vector2(12, 6))
	_top.add_child(coin_pill)
	_hearts = HBoxContainer.new()
	_hearts.position = Vector2(36, 128)
	_hearts.add_theme_constant_override("separation", 6)
	_hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_hearts)
	_fever = FeverMeter.new()
	_fever.position = Vector2(vs.x - 300, 132)
	_fever.size = Vector2(270, 46)
	_top.add_child(_fever)
	_boss_bar = BossBar.new()
	_boss_bar.position = Vector2(60, 200)
	_boss_bar.size = Vector2(vs.x - 120, 90)
	_boss_bar.visible = false
	_top.add_child(_boss_bar)
	# super button
	_super_btn = SuperButton.new()
	_super_btn.size = Vector2(124, 124)
	_super_btn.position = Vector2(vs.x - 124 - 64, vs.y - 124 - 64 - Game.safe_bottom())
	_super_btn.pressed.connect(func(): if view: view.input["super"] = true)
	_super_btn.visible = mode != "level" or level_no >= 8
	add_child(_super_btn)
	# banner
	_banner = UIKit.label("", 96)
	_banner.size = Vector2(vs.x, 160)
	_banner.position = Vector2(0, vs.y * 0.32)
	_banner.pivot_offset = _banner.size * 0.5
	_banner.modulate.a = 0.0
	add_child(_banner)
	_hold_hint = UIKit.label("HOLD TO BLAST", 58, Color("#FFF6E0"))
	_hold_hint.size = Vector2(vs.x, 90)
	_hold_hint.position = Vector2(0, vs.y - 260 - Game.safe_bottom())
	_hold_hint.pivot_offset = _hold_hint.size * 0.5
	add_child(_hold_hint)
	UIKit.pulse(_hold_hint, 0.06, 1.0)

## Display name of a cannon, vehicle or side weapon id.
func _gear_name(id: String) -> String:
	for list in [Catalog.CANNONS, Catalog.ROVERS, Catalog.SIDES]:
		for it in list:
			if it["id"] == id:
				return str(it["name"])
	return id

func _intro_banner(title: String, sub: String) -> void:
	if _native:
		Audio.play("level_start")
		Bridge.battle_event("started", {"title": title, "sub": sub, "mode": mode, "level": level_no, "super": _super_visible()})
		var tut0: String = lvl.get("tutorial", "")
		if tut0 != "":
			Bridge.battle_event("tutorial", {"kind": tut0})
		var intro0: Dictionary = lvl.get("intro", {})
		if not intro0.is_empty() and not Save.data["intro_seen"].get(intro0["id"], false):
			Save.data["intro_seen"][intro0["id"]] = true
			Save.mark_dirty()
			get_tree().create_timer(0.4).timeout.connect(func():
				if view and not _result_shown:
					view.paused = true
					_paused = true
					var info := Intros.info(intro0)
					Bridge.battle_event("intro", {"id": intro0.get("id", ""), "kind": intro0.get("kind", ""), "name": info["name"], "desc": info["desc"]}))
		return
	var t := UIKit.label(title, 110, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "display", 18, Color("#3B3466"))
	var vs := Game.view_size()
	t.size = Vector2(vs.x, 140)
	t.position = Vector2(0, vs.y * 0.3)
	t.pivot_offset = t.size * 0.5
	add_child(t)
	var s := UIKit.label(sub, 54, Color("#FFC23D"))
	s.size = Vector2(vs.x, 80)
	s.position = Vector2(0, vs.y * 0.3 + 130)
	add_child(s)
	UIKit.pop_in(t, 0.05, 0.4)
	UIKit.pop_in(s, 0.2, 0.6)
	Audio.play("level_start")
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(t, "modulate:a", 0.0, 0.3)
	tw.parallel().tween_property(s, "modulate:a", 0.0, 0.3)
	tw.tween_callback(func():
		t.queue_free()
		s.queue_free())
	var tut: String = lvl.get("tutorial", "")
	if tut != "":
		_show_tutorial(tut)
	var intro: Dictionary = lvl.get("intro", {})
	if not intro.is_empty() and not Save.data["intro_seen"].get(intro["id"], false):
		Save.data["intro_seen"][intro["id"]] = true
		Save.mark_dirty()
		get_tree().create_timer(0.4).timeout.connect(func(): Dialogs.intro_card(intro))

func _show_tutorial(kind: String) -> void:
	_tutorial = TutorialHand.new()
	_tutorial.kind = kind
	_tutorial.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tutorial)

func _super_visible() -> bool:
	return mode != "level" or level_no >= 8

func _send_state() -> void:
	var s := view.sim
	var boss := {}
	if s.boss_hp_frac() > 0.0 and s.boss_kind >= 0:
		boss = {"name": BattleSim.BOSS_NAMES[s.boss_kind], "hp": s.boss_hp_frac(), "shield": s.boss_shield}
	Bridge.battle_state({
		"progress": s.progress(), "hearts": s.hearts, "max_hearts": s.max_hearts, "coins": view.coins_run,
		"fever": 1.0 if s.fever_t > 0.0 else s.fever, "fever_on": s.fever_t > 0.0,
		"super": s.super_charge, "super_on": s.super_t > 0.0, "super_visible": _super_visible(),
		"boss": boss, "wave": _endless_wave, "mode": mode, "level": level_no,
		"hint": not view.finger_down and not s.won and not s.lost and not _paused and view.bot == null,
	})

func _process(delta: float) -> void:
	if view == null or view.sim == null:
		return
	# QA (debug builds): --super-refill keeps the Super charged so the power button can be tested repeatedly
	if Game.args.has("super-refill") and OS.is_debug_build() and view.sim.super_t <= 0.0 and view.sim.super_charge < 1.0:
		view.sim.super_charge = 1.0
	if _native:
		_state_t -= delta
		if _state_t <= 0.0:
			_state_t = 0.08
			_send_state()
		if mode == "endless":
			Endless.feed(view.sim, self)
		return
	var s := view.sim
	_progress.set_value(s.progress(), level_no, mode, _endless_wave)
	_fever.value = 1.0 if s.fever_t > 0.0 else s.fever
	_fever.active = s.fever_t > 0.0
	_super_btn.charge = s.super_charge
	_super_btn.active = s.super_t > 0.0
	if _boss_bar.visible:
		_boss_bar.value = s.boss_hp_frac()
		_boss_bar.shield = s.boss_shield
	var show_hint := not view.finger_down and not s.won and not s.lost and not _paused and view.bot == null
	_hold_hint.visible = show_hint
	if mode == "endless":
		Endless.feed(view.sim, self)

# ---------------------------------------------------------------- input

func _gui_input(event: InputEvent) -> void:
	if view == null or _paused:
		return
	if event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		var idx: int = event.index if event is InputEventScreenTouch else 0
		if event.pressed:
			# the Super button never swallows a touch: it fires and the same finger keeps steering
			if _super_btn and _super_btn.visible and event.position.distance_to(_super_btn.global_position + _super_btn.size * 0.5) < _super_btn.size.x * 0.75:
				_skip_dash_tap = true
				_super_btn.try_press(event.position)
			if _touch_id == -1:
				_touch_id = idx
				_drag_from = event.position.x
				_rover_from = view.sim.rx
				view.set_finger(true)
				var now := Time.get_ticks_msec() / 1000.0
				if _skip_dash_tap:
					_skip_dash_tap = false
					_last_tap = -1.0
				else:
					if now - _last_tap < 0.28 and absf(event.position.x - _last_tap_x) < 260.0 and Progress.dash_unlocked():
						view.input["dash"] = -1 if event.position.x < view.rover.position.x else 1
					_last_tap = now
					_last_tap_x = event.position.x
				if _tutorial and _tutorial.kind == "move":
					_tutorial.dismiss_soon()
				if _native and not _touched:
					_touched = true
					Bridge.battle_event("touch")
		elif idx == _touch_id:
			_touch_id = -1
			view.set_finger(false)
		accept_event()
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		var idx: int = event.index if event is InputEventScreenDrag else 0
		if idx == _touch_id:
			var dx: float = event.position.x - _drag_from
			view.input["x"] = clampf(_rover_from + dx * 1.3, BattleSim.ROVER_MIN_X, BattleSim.ROVER_MAX_X)
		accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if view and not _result_shown and not _paused and not Game.args.has("snap"):
			open_pause()

func on_back() -> bool:
	if _result_shown:
		return false
	if not _paused:
		open_pause()
	return true

# ---------------------------------------------------------------- HUD updates

func _refresh_hearts() -> void:
	if _native:
		return
	for c in _hearts.get_children():
		c.queue_free()
	var s := view.sim
	for i in s.max_hearts:
		var h := UIKit.icon("heart", 64)
		if i >= s.hearts:
			h.modulate = Color(0.3, 0.25, 0.45, 0.8)
		_hearts.add_child(h)

func _on_hurt(_h: int) -> void:
	if _native:
		Bridge.battle_event("hurt", {"hearts": view.sim.hearts})
		return
	_refresh_hearts()
	var flash := ColorRect.new()
	flash.color = Color(1, 0.1, 0.2, 0.35)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.45)
	t.tween_callback(flash.queue_free)

func _on_boss(kind: int) -> void:
	if _native:
		Bridge.battle_event("boss", {"name": BattleSim.BOSS_NAMES[kind]})
		_show_banner(BattleSim.BOSS_NAMES[kind].to_upper(), Color("#F27BAA"))
		return
	_boss_bar.visible = true
	_boss_bar.title = BattleSim.BOSS_NAMES[kind]
	UIKit.pop_in(_boss_bar)
	_show_banner(BattleSim.BOSS_NAMES[kind].to_upper(), Color("#F27BAA"))

func _show_banner(text: String, color: Color) -> void:
	if _native:
		Bridge.battle_event("banner", {"text": text, "color": color.to_html(false)})
		return
	_banner.text = text
	_banner.label_settings = UIKit.lsettings(92, color, 16, Color("#2B2340"))
	_banner.scale = Vector2(0.4, 0.4)
	_banner.modulate.a = 1.0
	var t := create_tween()
	t.tween_property(_banner, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.8)
	t.tween_property(_banner, "modulate:a", 0.0, 0.3)

# ---------------------------------------------------------------- pause / end

func open_pause() -> void:
	if _paused or _result_shown:
		return
	_paused = true
	view.paused = true
	view.set_finger(false)
	_touch_id = -1
	if _native:
		Bridge.battle_event("paused")
		return
	Dialogs.pause_menu(self)

func resume() -> void:
	_paused = false
	view.paused = false

func restart() -> void:
	_paused = false
	Game.goto("battle", {"level": level_no, "mode": mode})

func next_boss_or_end(won: bool) -> bool:
	if mode != "bossrush" or not won:
		return false
	_bossrush_i += 1
	if _bossrush_i >= _bossrush_levels.size():
		return false
	lvl = LevelForge.build(_bossrush_levels[_bossrush_i])
	_show_banner("BOSS %d!" % (_bossrush_i + 1), Color("#FFC23D"))
	_start_view()
	return true

func _on_finished(won: bool) -> void:
	if _result_shown:
		return
	if next_boss_or_end(won):
		return
	if not won and not _revived and mode == "level":
		_result_shown = true
		view.paused = true
		if _native:
			Bridge.battle_event("revive_offer", {"progress": view.sim.progress(), "gems": Save.gems(), "cost": Progress.REVIVE_GEMS, "ads": Bridge.ads_available()})
			return
		Dialogs.revive_offer(self)
		return
	_finish(won)

func revive() -> void:
	_result_shown = false
	view.paused = false
	_revived = true
	view.sim.lost = false
	view.sim.alive = true
	view.sim.hearts = view.sim.max_hearts
	view.sim.invuln = 3.0
	view._ended = false
	view._end_timer = -1.0
	_refresh_hearts()
	_show_banner("REVIVED!", Color("#4FB477"))

func _finish(won: bool) -> void:
	_result_shown = true
	view.paused = true
	var seconds: float = view.sim.time
	var result := Progress.finish(mode, level_no, lvl, view.sim, won, view.coins_run, seconds, self)
	if Game.args.has("autoplay"):
		print("QA_RESULT mode=%s level=%d won=%s t=%.1f coins=%d stars=%d hits=%d" % [mode, level_no, won, seconds, result["coins"], result.get("stars", 0), view.sim.hits_taken])
	if won:
		Audio.music("")
		Audio.play("win_fanfare")
		Bridge.haptic("win")
	else:
		Audio.play("lose_sting")
	if _native:
		# hand the save file back to the native app, then let it show the result panel
		Save.flush()
		Save.writer = false
		result["seconds"] = seconds
		result["hits_taken"] = view.sim.hits_taken
		Bridge.battle_event("finished", result)
		return
	if won:
		Dialogs.win_panel(self, result)
	else:
		Dialogs.lose_panel(self, result)

func on_exit() -> void:
	Bridge.set_gesture_exclusion(0)
	Audio.laser(false)
	Audio.fever(false)
	if view:
		view.queue_free()
		view = null

# ---------------------------------------------------------------- native commands (embedded mode)

func on_command(name: String, p: Dictionary) -> void:
	match name:
		"pause":
			open_pause()
		"resume":
			if not _result_shown:
				resume()
		"restart":
			restart()
		"quit":
			_quit()
		"revive":
			var cost := int(p.get("cost_gems", 0))
			if cost <= 0 or Save.spend("gems", cost):
				revive()
				Bridge.battle_event("revived")
			else:
				Bridge.battle_event("revive_failed")
		"decline_revive":
			_finish(false)
		"super":
			if view and not _paused:
				view.input["super"] = true
		"button_touch":
			_skip_dash_tap = true
		"settings":
			for k in p:
				Save.set_setting(k, p[k])
			Audio.apply_volumes()

## HOME from pause or from the result panel: hand the save back and go idle.
func _quit() -> void:
	if Save.writer:
		Save.flush()
	Save.writer = false
	Game.goto("idle", {}, false)
	Bridge.battle_event("closed")

