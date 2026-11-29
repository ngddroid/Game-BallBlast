## Battle effects: one batched particle system (MultiMesh, two blend modes), shockwave
## rings, goo decals on the ground and floating combo text. No per-particle nodes.
class_name Fx
extends Node2D

const GROUND := 1590.0
const DISC := preload("res://assets/tex/disc.png")
const GLOW := preload("res://assets/tex/glow.png")
const SPARKLE := preload("res://assets/tex/sparkle.png")
const SPLAT := preload("res://assets/tex/splat.png")
const BURST := preload("res://assets/tex/burst.png")

var normal: FxParticles
var additive: FxParticles
var flashes: FxParticles
var _rings := []
var _decals: Array[Sprite2D] = []
var _decal_i := 0
var _texts: Array[Label] = []
var _text_i := 0
var quality_low := false

func _ready() -> void:
	normal = _make_layer(DISC, false, 320)
	additive = _make_layer(GLOW, true, 260)
	flashes = _make_layer(BURST, true, 40)
	for i in 18:
		var s := Sprite2D.new()
		s.texture = SPLAT
		s.visible = false
		s.z_index = -1
		add_child(s)
		_decals.append(s)
	for i in 14:
		var l := Label.new()
		l.visible = false
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(400, 90)
		l.pivot_offset = Vector2(200, 45)
		l.z_index = 20
		add_child(l)
		_texts.append(l)

func _make_layer(tex: Texture2D, add: bool, max_n: int) -> FxParticles:
	var L := FxParticles.new()
	L.setup(tex, add, max_n)
	L.floor_hit = not add
	add_child(L)
	return L

func _spawn(L: FxParticles, x: float, y: float, vxv: float, vyv: float, lf: float, sz: float, c: Color, g: float, dr: float = 0.0, sp: float = 0.0, st: float = 0.0) -> void:
	L.spawn(x, y, vxv, vyv, lf, sz, c, g, dr, sp, st)

# ---------------------------------------------------------------- public API

func goo(x: float, y: float, c: Color, count: int, power: float = 1.0) -> void:
	if quality_low:
		count = max(3, count / 2)
	for k in count:
		var a := randf_range(-PI, 0.0) if randf() < 0.8 else randf_range(0.0, PI)
		var s := randf_range(260.0, 820.0) * power
		_spawn(normal, x, y, cos(a) * s, sin(a) * s - 120.0, randf_range(0.45, 0.9), randf_range(12.0, 28.0) * clampf(power, 0.7, 1.6), c, 1800.0, 0.4, 0.0, 0.002)

func sparks(x: float, y: float, c: Color, count: int, speed: float = 600.0) -> void:
	if quality_low:
		count = max(2, count / 2)
	for k in count:
		var a := randf() * TAU
		var s := randf_range(0.3, 1.0) * speed
		_spawn(additive, x, y, cos(a) * s, sin(a) * s, randf_range(0.15, 0.35), randf_range(18.0, 34.0), c, 600.0, 3.0, 0.0, 0.0025)

## Star-shaped flash that pops and fades (explosions).
func flash(x: float, y: float, c: Color, size: float, life: float = 0.22) -> void:
	_spawn(flashes, x, y, 0.0, 0.0, life, size, c, 0.0, 0.0, randf_range(-2.0, 2.0))

## Glossy jelly glints: small bright droplets that fly out, stretch along their path and fall.
func glints(x: float, y: float, c: Color, count: int) -> void:
	if quality_low:
		count = max(2, count / 2)
	for k in count:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var sp := randf_range(380.0, 1100.0)
		_spawn(additive, x, y, cos(a) * sp, sin(a) * sp, randf_range(0.35, 0.6), randf_range(16.0, 26.0), Color(c.r, c.g, c.b, 0.95), 1600.0, 0.8, 0.0, 0.0018)

func glow(x: float, y: float, c: Color, size: float, life: float = 0.25) -> void:
	_spawn(additive, x, y, 0.0, 0.0, life, size, c, 0.0)

func confetti(x: float, y: float, count: int, spread: float = 900.0) -> void:
	var cols := [Color("#FF3FA4"), Color("#3FE0FF"), Color("#FFC93C"), Color("#7CFF8A"), Color("#B58CFF"), Color("#FFFFFF")]
	for k in count:
		var a := randf_range(-PI * 0.95, -PI * 0.05)
		var s := randf_range(0.4, 1.0) * spread
		_spawn(normal, x, y, cos(a) * s, sin(a) * s, randf_range(1.4, 2.4), randf_range(14.0, 22.0), cols[k % cols.size()], 700.0, 1.6, randf_range(-12.0, 12.0), -1.0)

func smoke(x: float, y: float, count: int, c: Color = Color(1, 1, 1, 0.5)) -> void:
	for k in count:
		_spawn(normal, x + randf_range(-30, 30), y + randf_range(-10, 10), randf_range(-60, 60), randf_range(-160, -40), randf_range(0.5, 0.9), randf_range(40.0, 80.0), c, -50.0, 1.5)

func twinkle(x: float, y: float, c: Color, count: int) -> void:
	for k in count:
		_spawn(additive, x + randf_range(-40, 40), y + randf_range(-40, 40), randf_range(-80, 80), randf_range(-200, -40), randf_range(0.4, 0.8), randf_range(20.0, 40.0), c, 200.0, 1.0)

func ring(x: float, y: float, c: Color, radius: float, width: float = 14.0, life: float = 0.4) -> void:
	_rings.append([x, y, c, radius, width, life, life, 1.0])

## Flattened ring spreading over the ground where a Gloob lands.
func ripple(x: float, c: Color, radius: float, life: float = 0.45) -> void:
	_rings.append([x, GROUND + 4.0, c, radius, 9.0, life, life, 0.22])

func decal(x: float, c: Color, w: float) -> void:
	var s := _decals[_decal_i]
	_decal_i = (_decal_i + 1) % _decals.size()
	s.visible = true
	s.position = Vector2(x, GROUND + 6)
	var k := w / 256.0
	s.scale = Vector2(k, k * randf_range(0.8, 1.1))
	s.modulate = Color(c.r, c.g, c.b, 0.9)
	s.set_meta("life", 3.2)

func text(x: float, y: float, s: String, c: Color, size: int = 54) -> void:
	var l := _texts[_text_i]
	_text_i = (_text_i + 1) % _texts.size()
	l.visible = true
	l.text = s
	l.label_settings = UIKit.lsettings(size, c, -1, Color("#1A0F3C"))
	l.position = Vector2(x - 200, y - 45)
	l.scale = Vector2(0.3, 0.3)
	l.modulate.a = 1.0
	l.set_meta("life", 1.0)
	var t := l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func clear() -> void:
	normal.clear()
	additive.clear()
	flashes.clear()
	_rings.clear()

# ---------------------------------------------------------------- update

func _process(delta: float) -> void:
	_update_layer(normal, delta)
	_update_layer(additive, delta)
	_update_layer(flashes, delta)
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i][5] -= delta
		if _rings[i][5] <= 0.0:
			_rings.remove_at(i)
	for s in _decals:
		if s.visible:
			var lf: float = s.get_meta("life", 0.0) - delta
			s.set_meta("life", lf)
			s.modulate.a = clampf(lf / 1.2, 0.0, 0.9)
			if lf <= 0.0:
				s.visible = false
	for l in _texts:
		if l.visible:
			var lf: float = l.get_meta("life", 0.0) - delta
			l.set_meta("life", lf)
			l.position.y -= 70.0 * delta
			l.modulate.a = clampf(lf / 0.35, 0.0, 1.0)
			if lf <= 0.0:
				l.visible = false
	queue_redraw()

func _update_layer(L: FxParticles, dt: float) -> void:
	L.step(dt)

func _draw() -> void:
	for r in _rings:
		var t: float = 1.0 - r[5] / r[6]
		var rad: float = r[3] * (0.25 + 0.75 * (1.0 - pow(1.0 - t, 3.0)))
		var c: Color = r[2]
		c.a *= 1.0 - t
		var flat: float = r[7] if r.size() > 7 else 1.0
		if flat < 0.99:
			draw_set_transform(Vector2(r[0], r[1]), 0.0, Vector2(1.0, flat))
			draw_arc(Vector2.ZERO, rad, 0, TAU, 48, c, r[4] * (1.0 - t * 0.7) / flat, true)
			draw_set_transform(Vector2.ZERO)
		else:
			draw_arc(Vector2(r[0], r[1]), rad, 0, TAU, 48, c, r[4] * (1.0 - t * 0.7), true)
