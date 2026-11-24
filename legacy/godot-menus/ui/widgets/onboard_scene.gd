## Live mini-scenes for the onboarding pages (drawn inside a rounded window).
## Page 1: Gloobs bounce out of a rift. Page 2: interactive rover (drag + hold to fire).
## Page 3: a big Gloob splits and pops into coins. Page 4: collection montage.
class_name OnboardScene
extends Control

var page := 0
var _t := 0.0
var _blobs := []        # [node, x, y, vx, vy, r]
var _rover: RoverNode
var _world: Node2D
var _bolts := []
var _rx := 0.0
var _target_x := 0.0
var _firing := false
var _hp := 40.0
var _target: GloobNode
var _target_blob
var _coins := []
var _icons := []

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP if page == 1 else Control.MOUSE_FILTER_IGNORE
	_world = Node2D.new()
	add_child(_world)
	var ground_y := size.y - 70.0
	match page:
		0:
			for i in 4:
				_add_blob(size.x * (0.2 + 0.2 * i), -120.0 - i * 200.0, (1 if i % 2 == 0 else -1) * 170.0, 0.0, [112.0, 84.0, 96.0, 72.0][i], i, [48, 12, 25, 8][i])
		1:
			_rover = RoverNode.new()
			_rover.setup("classic_zip", "blaster")
			_rover.scale = Vector2(0.75, 0.75)
			_rx = size.x * 0.5
			_target_x = _rx
			_rover.position = Vector2(_rx, ground_y + 6)
			_world.add_child(_rover)
			_spawn_target()
		2:
			_add_blob(size.x * 0.5, 160.0, 0.0, 0.0, 150.0, 4, 64)
		3:
			var z := ZippyDrawn.new()
			var zp := "res://assets/sprites/zippy/zippy_cheer.png"
			if ResourceLoader.exists(zp):
				var tr := TextureRect.new()
				tr.texture = load(zp)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.size = Vector2(340, 340)
				tr.position = Vector2(size.x * 0.5 - 170, size.y * 0.5 - 230)
				add_child(tr)
			else:
				z.size = Vector2(340, 340)
				z.position = Vector2(size.x * 0.5 - 170, size.y * 0.5 - 230)
				add_child(z)
			var names := ["garage", "paw", "palette", "route", "crown", "rocket"]
			for i in names.size():
				var ic := UIKit.icon(names[i], 120)
				add_child(ic)
				_icons.append(ic)

func _add_blob(x: float, y: float, vx: float, vy: float, r: float, color: int, hp: int = 30) -> void:
	var b := BattleSim.Blob.new()
	b.id = _blobs.size() + 1
	b.r = r
	b.size = 2
	b.color = color
	b.hp = hp
	b.hp_max = hp
	var n := GloobNode.new()
	n.setup(b)
	n.scale = Vector2.ONE
	_world.add_child(n)
	_blobs.append([n, x, y, vx, vy, r, b])

func _spawn_target() -> void:
	var b := BattleSim.Blob.new()
	b.id = 99
	b.r = 70.0
	b.size = 2
	b.color = randi() % 8
	b.hp = 40.0
	b.hp_max = 40.0
	_hp = 40.0
	_target_blob = b
	_target = GloobNode.new()
	_target.setup(b)
	_world.add_child(_target)

func _gui_input(event: InputEvent) -> void:
	if page != 1:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		_firing = event.pressed
		_target_x = clampf(event.position.x, 60.0, size.x - 60.0)
		accept_event()
	elif event is InputEventMouseMotion or event is InputEventScreenDrag:
		_target_x = clampf(event.position.x, 60.0, size.x - 60.0)
		accept_event()

func _process(delta: float) -> void:
	_t += delta
	var ground := size.y - 70.0
	var g := 1500.0
	for bl in _blobs:
		var n: GloobNode = bl[0]
		bl[4] += g * delta
		bl[1] += bl[3] * delta
		bl[2] += bl[4] * delta
		var r: float = bl[5]
		if bl[2] + r > ground:
			bl[2] = ground - r
			bl[4] = -sqrt(2.0 * g * (size.y * 0.55))
			n.on_bounce(2)
		if bl[1] - r < 0.0:
			bl[3] = absf(bl[3])
		elif bl[1] + r > size.x:
			bl[3] = -absf(bl[3])
		n.step_to(bl[1], bl[2])
		n.step_to(bl[1], bl[2])
		n.sync(1.0, delta, false)
	if page == 1:
		_update_rover(delta, ground)
	elif page == 2:
		_update_split(delta)
	elif page == 3:
		for i in _icons.size():
			var a := _t * 0.6 + i * TAU / _icons.size()
			_icons[i].position = Vector2(size.x * 0.5 + cos(a) * 330.0 - 60.0, size.y * 0.42 + sin(a) * 150.0 - 60.0)
	queue_redraw()

func _update_rover(delta: float, ground: float) -> void:
	var demo := _t < 1.2
	if demo:
		_target_x = size.x * 0.5 + sin(_t * 3.0) * 160.0
		_firing = true
	_rx = move_toward(_rx, _target_x, 1800.0 * delta)
	_rover.position.x = _rx
	_rover.vel = (_target_x - _rx) * 6.0
	if _firing and fmod(_t, 0.12) < delta:
		_bolts.append(Vector2(_rx, ground - 140.0))
		_rover.shot()
		Audio.play("shot_blaster", 1.0, -8.0)
	var tx := size.x * 0.5 + sin(_t * 0.9) * (size.x * 0.32)
	var ty := 150.0 + absf(sin(_t * 1.8)) * 80.0
	_target.step_to(tx, ty)
	_target.step_to(tx, ty)
	_target.sync(1.0, delta, false)
	for i in range(_bolts.size() - 1, -1, -1):
		_bolts[i].y -= 1800.0 * delta
		if _bolts[i].distance_to(Vector2(tx, ty)) < 80.0:
			_bolts.remove_at(i)
			_hp -= 1.0
			_target_blob.hp = _hp
			_target.on_hit()
			Audio.play("hit_soft")
			if _hp <= 0.0:
				Audio.play("pop_big")
				_coins.append([Vector2(tx, ty), 0.0])
				_target.queue_free()
				_spawn_target()
		elif _bolts[i].y < -40.0:
			_bolts.remove_at(i)

func _update_split(delta: float) -> void:
	var cyc := fmod(_t, 4.0)
	if _blobs.size() == 1 and cyc > 1.6:
		var p: Array = _blobs[0]
		var x: float = p[1]
		var y: float = p[2]
		p[0].queue_free()
		_blobs.clear()
		Audio.play("split")
		_add_blob(x - 60, y, -220, -800, 100, 0, 32)
		_add_blob(x + 60, y, 220, -800, 100, 0, 32)
	elif _blobs.size() == 2 and cyc > 3.0:
		for p in _blobs:
			_coins.append([Vector2(p[1], p[2]), 0.0])
			p[0].queue_free()
		_blobs.clear()
		Audio.play("pop_small")
		Audio.play("coin_burst")
	elif _blobs.is_empty() and cyc < 0.3:
		_add_blob(size.x * 0.5, 140.0, 0.0, 0.0, 150.0, 4, 64)
	for c in _coins:
		c[1] += delta

func _draw() -> void:
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(50)
	sb.bg_color = Color(1, 1, 1, 0.22)
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(6)
	sb.shadow_color = Color(0.05, 0.1, 0.3, 0.25)
	sb.shadow_size = 18
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var ground := size.y - 70.0
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color("#62D6A0")
	gsb.corner_radius_bottom_left = 50
	gsb.corner_radius_bottom_right = 50
	draw_style_box(gsb, Rect2(0, ground, size.x, 70))
	draw_rect(Rect2(0, ground, size.x, 8), Color(1, 1, 1, 0.35))
	if page == 0:
		var g := 0.6 + 0.4 * sin(_t * 4.0)
		draw_set_transform(Vector2(size.x * 0.5, 40), _t, Vector2(1, 0.4))
		draw_texture_rect(BattleView.GLOW, Rect2(-220, -220, 440, 440), false, Color(0.7, 0.4, 1.0, 0.8 * g))
		for k in 3:
			draw_arc(Vector2.ZERO, 70.0 + k * 40.0, k, k + 4.0, 20, Color(1, 1, 1, 0.6), 6, true)
		draw_set_transform(Vector2.ZERO)
	for b in _bolts:
		draw_texture_rect(BattleView.BOLT, Rect2(b - Vector2(14, 34), Vector2(28, 68)), false, Color(0.4, 0.95, 1.0))
	for c in _coins:
		var t: float = c[1]
		if t < 1.2:
			for k in 5:
				var a := -PI * 0.5 + (k - 2) * 0.4
				var p: Vector2 = c[0] + Vector2(cos(a), sin(a)) * 300.0 * t + Vector2(0, 600.0 * t * t)
				VectorIcons.draw_icon(self, "coin", Rect2(p - Vector2(28, 28), Vector2(56, 56)))
	if page == 1 and _t > 1.2 and not _firing:
		var f := UIKit.font("display")
		var txt := "DRAG & HOLD!"
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 50).x
		var a := 0.6 + 0.4 * sin(_t * 5.0)
		draw_string_outline(f, Vector2((size.x - tw) * 0.5, size.y * 0.62), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, 10, Color(0.1, 0.05, 0.25, a))
		draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.62), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 50, Color(1, 1, 1, a))
