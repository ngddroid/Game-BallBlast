## Animated splash: jelly logo letters drop in, Zippy drives in, a goo loading bar fills
## while data is prepared and every shader/effect is pre-warmed (no first-use stutter).
extends Control

var _bar: GooBar
var _planet: Planet
var _rover: RoverNode
var _t := 0.0
var _steps := []
var _done := false

func setup(_p: Dictionary) -> void:
	var vs := Game.view_size()
	_planet = Planet.new()
	_planet.view_top = 1920.0 - vs.y
	Game.stage.add_child(_planet)
	_planet.build(0, 0)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.15, 0.35, 0.12)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_logo(vs)
	_rover = RoverNode.new()
	_rover.setup("classic_zip", "blaster")
	_rover.position = Vector2(-200, BattleSim.GROUND)
	Game.stage.add_child(_rover)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_rover, "position:x", 540.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		_rover.shot()
		Audio.play("shot_blaster"))
	_bar = GooBar.new()
	_bar.size = Vector2(700, 64)
	_bar.position = Vector2((vs.x - 700) * 0.5, vs.y * 0.66)
	add_child(_bar)
	var ver := UIKit.body("v" + Bridge.app_version(), 26, Color(1, 1, 1, 0.6))
	ver.size = Vector2(vs.x, 40)
	ver.position = Vector2(0, vs.y - 70 - Game.safe_bottom())
	add_child(ver)
	_steps = [
		func(): Econ.expected(1),
		func(): LevelForge.attempt_for(1),
		func(): _prewarm(),
		func(): Missions.refresh(),
		func(): UIKit.font("display"); UIKit.font("body", 800),
	]
	Audio.music("music_menu")

func _logo(vs: Vector2) -> void:
	var path := "res://assets/sprites/logo/logo.png"
	var y := vs.y * 0.2
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(vs.x - 80, 320)
		tr.position = Vector2(40, y)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tr)
		UIKit.pop_in(tr, 0.2, 0.3)
		Audio.play("splash_logo")
	else:
		var word := "BLOBFALL"
		var cols := ["#F27BAA", "#2FC4FF", "#FFC23D", "#7FD83A", "#9A5CFF", "#FF9030", "#20D8AE", "#F0525D"]
		var fs := 150
		var f := UIKit.font("display")
		var total := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var x := (vs.x - total) * 0.5
		for i in word.length():
			var ch := word.substr(i, 1)
			var w := f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var l := UIKit.label(ch, fs, Color(cols[i]), HORIZONTAL_ALIGNMENT_CENTER, "display", 22, Color("#2B2340"))
			l.size = Vector2(w + 10, fs * 1.3)
			l.position = Vector2(x - 5, y - 600)
			l.pivot_offset = Vector2(w * 0.5, fs * 1.1)
			l.rotation = randf_range(-0.12, 0.12)
			add_child(l)
			var t := l.create_tween()
			t.tween_interval(0.12 * i)
			t.tween_property(l, "position:y", y, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(l, "scale", Vector2(1.15, 0.85), 0.1).set_delay(0.38)
			t.tween_property(l, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			x += w
		get_tree().create_timer(0.2).timeout.connect(func(): Audio.play("splash_logo"))
	var sub := UIKit.label("ROVER BLASTER", 64, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "display", 14, Color("#5E3D8C"))
	sub.size = Vector2(vs.x, 90)
	sub.position = Vector2(0, y + 230)
	add_child(sub)
	UIKit.pop_in(sub, 1.1, 0.5)

## Draws every heavy shader/effect once off-screen so the first battle never stutters.
func _prewarm() -> void:
	var holder := Node2D.new()
	holder.position = Vector2(-4000, -4000)
	Game.stage.add_child(holder)
	var b := BattleSim.Blob.new()
	b.r = 60.0
	b.hp = 10
	b.hp_max = 10
	var g := GloobNode.new()
	g.setup(b)
	holder.add_child(g)
	var fx := Fx.new()
	holder.add_child(fx)
	fx.goo(0, 0, Color.WHITE, 4)
	fx.sparks(0, 0, Color.WHITE, 4)
	get_tree().create_timer(0.3).timeout.connect(holder.queue_free)

func _process(delta: float) -> void:
	_t += delta
	if not _steps.is_empty() and _t > 0.15:
		var f: Callable = _steps.pop_front()
		f.call()
	_bar.value = clampf(_t / 1.5, 0.0, 1.0)
	if _t > 1.7 and not _done:
		_done = true
		if Save.flag("onboarding_done"):
			Game.goto("home")
		else:
			Game.goto("onboarding")

func on_back() -> bool:
	return true


## Goo-filled loading bar with a wobbly surface.
class GooBar extends Control:
	var value := 0.0
	var _t := 0.0
	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
	func _draw() -> void:
		# paper loading strip: cream card track with a lip, coral paper fill with a wavy cut edge
		var r := Rect2(Vector2.ZERO, size)
		UIKit.paper_chip(self, Rect2(r.position - Vector2(8, 8), r.size + Vector2(16, 14)), "white", size.y * 0.5 + 8.0)
		var w := maxf(size.x * value, size.y)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(int(size.y * 0.5))
		sb.anti_aliasing = true
		sb.bg_color = Color("#C94A3E")
		draw_style_box(sb, Rect2(0, 4, w, size.y - 4))
		sb.bg_color = Color("#FF6B5B")
		draw_style_box(sb, Rect2(0, 0, w, size.y - 6))
		var pts := PackedVector2Array()
		var steps := 24
		for i in steps + 1:
			var x := clampf(w * float(i) / steps, size.y * 0.3, maxf(w - size.y * 0.3, size.y * 0.3))
			pts.append(Vector2(x, size.y * 0.3 + sin(x * 0.05 + _t * 6.0) * 3.0))
		draw_polyline(pts, Color("#FFC1B9"), 3.0, true)
		var f := UIKit.font("display")
		var txt := "LOADING %d%%" % int(value * 100.0)
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		draw_string_outline(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 8, Color("#FFF8EC"))
		draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + 10), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color("#2B2340"))
