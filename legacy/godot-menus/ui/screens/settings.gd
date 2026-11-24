## Settings: audio, haptics, graphics, gameplay comfort options, legal pages, reset and
## (debug builds only) developer tools.
extends Control

var _list: VBoxContainer

func setup(_p: Dictionary) -> void:
	var vs := Game.view_size()
	add_child(UIKit.backdrop())
	var top := Game.safe_top() + 20.0
	var back := UIKit.button("", "purple", Vector2(112, 112), "back_arrow")
	back.position = Vector2(28, top)
	back.sound = "ui_back"
	back.pressed.connect(func(): Game.goto("home"))
	add_child(back)
	var rib := Ribbon.new()
	rib.text = "SETTINGS"
	rib.style = "purple"
	rib.size = Vector2(620, 130)
	rib.position = Vector2((vs.x - 620) * 0.5 + 40, top - 6)
	add_child(rib)
	var lw: float = min(vs.x, 1200.0)
	_list = TabKit.scroll(self, Rect2((vs.x - lw) * 0.5, top + 150, lw, vs.y - top - 150))
	_build()

## System back / predictive-back gesture returns to Home (same as the on-screen arrow).
func on_back() -> bool:
	Game.goto("home")
	return true

func _build() -> void:
	for c in _list.get_children():
		c.queue_free()
	var w: float = min(Game.view_size().x, 1200.0)
	_list.add_child(_slider_card("MUSIC", "music", "music", w))
	_list.add_child(_slider_card("SOUND FX", "sound", "sfx", w))
	_list.add_child(_choice_card("VIBRATION", "vibration", "vibration", [[0, "OFF"], [1, "LIGHT"], [2, "STRONG"]], w))
	_list.add_child(_choice_card("GRAPHICS", "palette", "quality", [["auto", "AUTO"], ["high", "HIGH"], ["low", "LOW"]], w))
	_list.add_child(_choice_card("FRAME RATE", "clock", "fps", [[60, "60"], [90, "90"]], w))
	_list.add_child(_toggle_card("FOCUS SLOW-MO", "lightning", "focus", "Lift your finger to slow time instead of pausing", w))
	_list.add_child(_toggle_card("DAMAGE NUMBERS", "target", "dmg_numbers", "Show floating damage on hits", w))
	_list.add_child(_toggle_card("REDUCED MOTION", "info", "reduced_motion", "No screen shake or flashes", w))
	var lang := TabKit.card(w, "route", "LANGUAGE", "English", 150.0)
	_list.add_child(lang["root"])
	var legal := HBoxContainer.new()
	legal.alignment = BoxContainer.ALIGNMENT_CENTER
	legal.add_theme_constant_override("separation", 24)
	var terms := UIKit.button("TERMS OF USE", "blue", Vector2(440, 130), "", 38)
	terms.pressed.connect(func(): Bridge.open_legal("terms"))
	var priv := UIKit.button("PRIVACY POLICY", "blue", Vector2(440, 130), "", 38)
	priv.pressed.connect(func(): Bridge.open_legal("privacy"))
	legal.add_child(terms)
	legal.add_child(priv)
	_list.add_child(legal)
	var credits := UIKit.button("CREDITS", "purple", Vector2(440, 120), "info", 38)
	credits.pressed.connect(func(): Dialogs.info("CREDITS", "Blobfall: Rover Blaster\nGame design, art, sound and code made for this game.\n\nBuilt with Godot Engine (MIT license).\nFonts: Lilita One and Nunito (SIL Open Font License).", "trophy"))
	var reset := UIKit.button("RESET PROGRESS", "red", Vector2(440, 120), "", 34)
	reset.pressed.connect(_reset)
	_list.add_child(DialogBase.row([credits, reset]))
	var ver := UIKit.body("Version %s%s" % [Bridge.app_version(), "  ·  DEBUG BUILD" if Bridge.is_debug() else ""], 30, Color("#2B2340"))
	_list.add_child(ver)
	if Bridge.is_debug():
		_debug_tools(w)
	TabKit.end_pad(_list, 80)

func _slider_card(title: String, icon_name: String, key: String, w: float) -> Control:
	var cd := TabKit.card(w, icon_name, title, "", 160.0)
	var s := CandySlider.new()
	s.value = float(Save.setting(key, 0.8))
	s.size = Vector2(w - 520, 70)
	s.position = Vector2(400, 46)
	s.changed.connect(func(v):
		Save.set_setting(key, v)
		if key == "sfx":
			Audio.play("coin", 1.0 + v * 0.4))
	cd["root"].add_child(s)
	return cd["root"]

func _choice_card(title: String, icon_name: String, key: String, options: Array, w: float) -> Control:
	var cd := TabKit.card(w, icon_name, title, "", 160.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(w - 90 - options.size() * 152, 30)
	var cur = Save.setting(key)
	for o in options:
		var same: bool = (float(cur) == float(o[0])) if typeof(o[0]) != TYPE_STRING else (str(cur) == str(o[0]))
		var b := UIKit.button(o[1], "gold" if same else "dark", Vector2(140, 96), "", 30)
		var val = o[0]
		b.pressed.connect(func():
			Save.set_setting(key, val)
			if key == "fps":
				Engine.max_fps = int(val)
			if key == "vibration":
				Bridge.haptic("big")
			_build())
		row.add_child(b)
	cd["root"].add_child(row)
	return cd["root"]

func _toggle_card(title: String, icon_name: String, key: String, sub: String, w: float) -> Control:
	var cd := TabKit.card(w, icon_name, title, sub, 170.0)
	var on: bool = bool(Save.setting(key, false))
	var b := UIKit.button("ON" if on else "OFF", "green" if on else "grey", Vector2(200, 100))
	b.position = Vector2(w - 260, 30)
	b.pressed.connect(func():
		Save.set_setting(key, not bool(Save.setting(key, false)))
		_build())
	cd["root"].add_child(b)
	return cd["root"]

func _reset() -> void:
	Dialogs.confirm("RESET?", "This erases ALL progress: levels, coins, gems and unlocks. This cannot be undone.", "RESET", func():
		Dialogs.confirm("ARE YOU SURE?", "Last chance! Your whole journey will start again from Level 1.", "ERASE", func():
			Save.reset_all()
			Game.goto("splash")))

func _debug_tools(w: float) -> void:
	_list.add_child(TabKit.header("DEBUG TOOLS", w * 0.8, "red"))
	var r1 := HBoxContainer.new()
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	r1.add_theme_constant_override("separation", 16)
	var c := UIKit.button("+50K COINS", "gold", Vector2(300, 110), "", 30)
	c.pressed.connect(func(): Save.add_coins(50000); Game.toast("+50,000 coins", "coin"))
	var g := UIKit.button("+100 GEMS", "pink", Vector2(300, 110), "", 30)
	g.pressed.connect(func(): Save.add_gems(100); Game.toast("+100 gems", "gem"))
	var a := UIKit.button("AUTOPLAY", "blue", Vector2(300, 110), "", 30)
	a.pressed.connect(func():
		Game.args["autoplay"] = "1"
		Game.toast("Bot autoplay ON for battles", "rocket"))
	r1.add_child(c)
	r1.add_child(g)
	r1.add_child(a)
	_list.add_child(r1)
	_list.add_child(UIKit.body("Debug: tap any locked level on the Route map to test the Watch-Ad unlock.", 30, Color("#2B2340")))


## Candy slider (0..1) with a draggable knob.
class CandySlider extends Control:
	signal changed(v: float)
	var value := 0.8
	var _drag := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_drag = e.pressed
			if e.pressed:
				_set_from_x(e.position.x)
			else:
				changed.emit(value)
			accept_event()
		elif e is InputEventMouseMotion and _drag:
			_set_from_x(e.position.x)
			accept_event()
	func _set_from_x(x: float) -> void:
		value = clampf((x - 30.0) / (size.x - 60.0), 0.0, 1.0)
		queue_redraw()
	func _draw() -> void:
		var y := size.y * 0.5
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(16)
		sb.bg_color = Color("#2B2340")
		draw_style_box(sb, Rect2(20, y - 18, size.x - 40, 36))
		sb.bg_color = Color("#5BB4F5")
		var fx := 30.0 + (size.x - 60.0) * value
		draw_style_box(sb, Rect2(24, y - 14, fx - 24, 28))
		draw_circle(Vector2(fx, y), 34, Color("#2B2340"))
		draw_circle(Vector2(fx, y), 28, Color("#FFC23D"))
		draw_circle(Vector2(fx - 8, y - 8), 9, Color(1, 1, 1, 0.6))
