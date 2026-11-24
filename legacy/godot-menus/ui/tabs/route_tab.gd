## ROUTE tab: the Star Route map of all 10,000 levels. A winding path through space, every
## 10th level a boss planet, a planet banner every 50 levels. Only visible nodes are drawn.
extends Control

var home
var _map: RouteMap

func build() -> void:
	clip_contents = true
	_map = RouteMap.new()
	_map.position = Vector2.ZERO
	_map.size = size
	add_child(_map)
	var jump := UIKit.button("", "gold", Vector2(120, 120), "play")
	jump.position = Vector2(size.x - 150, size.y - 160)
	jump.pressed.connect(func(): _map.focus(Save.current_level(), true))
	add_child(jump)
	var title := Ribbon.new()
	title.text = "STAR ROUTE"
	title.style = "purple"
	title.size = Vector2(620, 120)
	title.position = Vector2((size.x - 620) * 0.5, 0)
	add_child(title)


class RouteMap extends Control:
	const SPACING := 190.0
	var scroll := 0.0          # world y of the screen top
	var _vel := 0.0
	var _dragging := false
	var _drag_y := 0.0
	var _press_pos := Vector2.ZERO
	var _moved := false
	var _t := 0.0
	var _current := 1
	var _animating := false
	var _target := 0.0
	var _last_scroll := 1.0e12
	var _pulse: Pulse

	var _tex := {}

	func _icon(name: String, r: Rect2) -> void:
		if not _tex.has(name):
			_tex[name] = GameIcon.texture(name)
		var t: Texture2D = _tex[name]
		if t:
			draw_texture_rect(t, r, false)
		else:
			VectorIcons.draw_icon(self, name, r)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_current = Save.current_level()
		_pulse = Pulse.new()
		_pulse.map = self
		_pulse.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_pulse)
		focus(_current, false)

	func level_pos(l: int) -> Vector2:
		# level 1 at the bottom; y grows upward (negative)
		var y := -float(l) * SPACING
		var x := size.x * 0.5 + sin(float(l) * 0.62) * size.x * 0.28 + sin(float(l) * 0.17) * 40.0
		return Vector2(x, y)

	func focus(l: int, animate: bool) -> void:
		var want := level_pos(l).y - size.y * 0.62
		if animate:
			_target = want
			_animating = true
		else:
			scroll = want

	func _clamp_scroll() -> void:
		var top := level_pos(Difficulty.MAX_LEVEL).y - 300.0
		var bottom := level_pos(1).y - size.y + 260.0
		scroll = clampf(scroll, top, bottom)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_dragging = true
				_drag_y = e.position.y
				_press_pos = e.position
				_moved = false
				_vel = 0.0
				_animating = false
			else:
				_dragging = false
				if not _moved:
					_tap(e.position)
		elif e is InputEventMouseMotion and _dragging:
			var dy: float = e.position.y - _drag_y
			_drag_y = e.position.y
			scroll -= dy
			_vel = -dy / max(get_process_delta_time(), 0.001)
			if e.position.distance_to(_press_pos) > 20.0:
				_moved = true
			_clamp_scroll()

	func _tap(p: Vector2) -> void:
		var world := p + Vector2(0, scroll)
		var l0 := int(-(world.y) / SPACING)
		for l in range(max(1, l0 - 2), min(Difficulty.MAX_LEVEL, l0 + 2) + 1):
			var lp := level_pos(l)
			var r := 70.0 if Difficulty.is_boss(l) else 52.0
			if world.distance_to(lp) < r + 20.0:
				Audio.play("ui_tap")
				Bridge.haptic("tap")
				if Save.is_open(l):
					Game.goto("battle", {"level": l})
				else:
					Progress.unlock_request(l)
				return

	func _process(delta: float) -> void:
		_t += delta
		if _animating:
			scroll = lerpf(scroll, _target, clampf(delta * 6.0, 0.0, 1.0))
			if absf(scroll - _target) < 1.0:
				_animating = false
		elif not _dragging and absf(_vel) > 5.0:
			scroll += _vel * delta
			_vel *= pow(0.04, delta)
			_clamp_scroll()
		# redraw the big map only when it moved; the pulse layer animates on its own
		if absf(scroll - _last_scroll) > 0.25:
			_last_scroll = scroll
			queue_redraw()
		_pulse.size = size
		_pulse.queue_redraw()

	func _draw() -> void:
		var top_l := int(-(scroll) / SPACING) + 2
		var bot_l := int(-(scroll + size.y) / SPACING) - 2
		var from_l: int = clampi(bot_l, 1, Difficulty.MAX_LEVEL)
		var to_l: int = clampi(top_l, 1, Difficulty.MAX_LEVEL)
		var off := Vector2(0, -scroll)
		# space background accents (planet banners every 50 levels)
		var first_band := int((from_l - 1) / 50)
		var last_band := int((to_l - 1) / 50)
		for band in range(first_band, last_band + 1):
			var l := band * 50 + 1
			var p := level_pos(l) + off
			var pi_idx := band % 8
			var cols := [Color("#FF8FCB"), Color("#2FA8F5"), Color("#FF9F43"), Color("#A9D3FF"), Color("#F27BAA"), Color("#3FAF6A"), Color("#F2B36A"), Color("#7F6BFF")]
			var cx := size.x * (0.16 if band % 2 == 0 else 0.84)
			var cy := p.y - 60.0
			draw_circle(Vector2(cx, cy), 120, Color(cols[pi_idx].r, cols[pi_idx].g, cols[pi_idx].b, 0.18))
			draw_circle(Vector2(cx, cy), 80, cols[pi_idx].darkened(0.2))
			draw_circle(Vector2(cx - 18, cy - 20), 50, cols[pi_idx])
			draw_circle(Vector2(cx - 34, cy - 36), 16, Color(1, 1, 1, 0.3))
			var f := UIKit.font("display")
			var name: String = Difficulty.PLANETS[pi_idx]
			var tw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			var tp := Vector2(clampf(cx - tw * 0.5, 10.0, size.x - tw - 10.0), cy + 130)
			draw_string_outline(f, tp, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, 8, Color("#2B2340"))
			draw_string(f, tp, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
		# path
		for l in range(from_l, to_l):
			var a := level_pos(l) + off
			var b := level_pos(l + 1) + off
			var done := Save.is_done(l)
			for k in 6:
				var t := (k + 0.5) / 6.0
				draw_circle(a.lerp(b, t), 7.0, Color("#FFC23D") if done else Color(1, 1, 1, 0.25))
		# nodes
		var f2 := UIKit.font("display")
		for l in range(from_l, to_l + 1):
			var p := level_pos(l) + off
			var boss := Difficulty.is_boss(l)
			var r := 66.0 if boss else 50.0
			var done := Save.is_done(l)
			var open := Save.is_open(l)
			var cur := l == _current
			draw_circle(p + Vector2(0, 8), r + 6, Color(0, 0, 0, 0.25))
			draw_circle(p, r + 7, Color("#2B2340"))
			var col := Color("#8A84AE")
			if done:
				col = Color("#F27BAA") if boss else Color("#5BB4F5")
			elif open:
				col = Color("#FFC23D")
			draw_circle(p, r, col)
			draw_circle(p + Vector2(0, r * 0.25), r * 0.75, col.darkened(0.12))
			draw_circle(p + Vector2(-r * 0.35, -r * 0.4), r * 0.25, Color(1, 1, 1, 0.4))
			if boss:
				_icon("crown", Rect2(p + Vector2(-42, -r - 62), Vector2(84, 84)))
			if open or done:
				var txt := str(l)
				var fs := 40 if l < 1000 else 32
				var tw := f2.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string_outline(f2, p + Vector2(-tw * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("#2B2340"))
				draw_string(f2, p + Vector2(-tw * 0.5, fs * 0.36), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
			else:
				_icon("lock", Rect2(p - Vector2(32, 32), Vector2(64, 64)))
			if done:
				var n := Save.star_count(l)
				for k in 3:
					var sp := p + Vector2((k - 1) * 34.0, r + 18.0 - (6.0 if k == 1 else 0.0))
					_icon("star" if k < n else "star_empty", Rect2(sp - Vector2(22, 22), Vector2(44, 44)))


## Animated marker for the current level (glow ring + Zippy's head), redrawn every frame.
class Pulse extends Control:
	var map
	var _t := 0.0
	var _head: Texture2D
	func _ready() -> void:
		var p := "res://assets/sprites/avatars/avatar_%d.png" % int(Save.data["equipped"].get("avatar", 1))
		if ResourceLoader.exists(p):
			_head = load(p)
	func _draw() -> void:
		_t += get_process_delta_time()
		var l: int = map._current
		var p: Vector2 = map.level_pos(l) + Vector2(0, -map.scroll)
		if p.y < -200.0 or p.y > size.y + 200.0:
			return
		var r := 66.0 if Difficulty.is_boss(l) else 50.0
		var g := 0.6 + 0.4 * sin(_t * 4.0)
		draw_arc(p, r + 18.0 + g * 8.0, 0, TAU, 40, Color(1, 0.85, 0.3, 0.8 * g), 8, true)
		var bob := sin(_t * 5.0) * 8.0
		var zp := p + Vector2(0, -r - 78 + bob)
		if _head:
			draw_texture_rect(_head, Rect2(zp - Vector2(48, 48), Vector2(96, 96)), false)
		else:
			draw_circle(zp, 40, Color("#2B2340"))
			draw_circle(zp, 35, Color("#EFE4CF"))
