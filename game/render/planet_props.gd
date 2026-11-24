## Swaying decorative props standing on the mid hills (lollipop trees, palms, volcanoes,
## pines, temples, cacti, crystals...). Drawn with canvas primitives.
class_name PlanetProps
extends Node2D

const GROUND := 1590.0
var planet := 0
var seed_value := 1
var animate := true
var t := 0.0
var _items := []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var xs := [70.0, 210.0, 870.0, 1010.0, 330.0, 760.0]
	for i in xs.size():
		var x: float = xs[i] + rng.randf_range(-30, 30)
		var s := rng.randf_range(0.75, 1.15) * (0.8 if i >= 4 else 1.0)
		_items.append([x, s, rng.randi() % 3, rng.randf() * TAU])

func _process(delta: float) -> void:
	if not animate:
		set_process(false)
		return
	t += delta
	queue_redraw()

func _draw() -> void:
	match planet:
		2:
			_volcano(Vector2(780, GROUND - 230), 1.0)
	for idx in _items.size():
		var it: Array = _items[idx]
		var x: float = it[0]
		var s: float = it[1]
		var v: int = it[2]
		var ph: float = it[3]
		var base := Vector2(x, GROUND - 150.0 - (36.0 if idx >= 4 else 0.0))
		var sway := sin(t * 1.2 + ph) * 0.05
		match planet:
			0:
				if v == 2:
					_cane(base, s)
				else:
					_lollipop(base, s, sway, v)
			1:
				if v != 2:
					_palm(base, s, sway)
				else:
					_coral(base, s)
			2:
				_spike(base, s)
			3:
				if v != 2:
					_pine(base, s)
				else:
					_crystal(base, s, Color("#BFF0FF"))
			4:
				_lamp(base, s)
			5:
				if v != 2:
					_jungle_tree(base, s, sway)
				else:
					_temple(base, s)
			6:
				if v != 2:
					_cactus(base, s)
				else:
					_arch(base, s)
			7:
				_crystal(base, s, Color("#7F6BFF") if v == 0 else Color("#3FE0FF"))

# ---------------------------------------------------------------- props

func _shadow(p: Vector2, w: float) -> void:
	draw_set_transform(p, 0, Vector2(1, 0.22))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2.ZERO)

func _lollipop(p: Vector2, s: float, sway: float, v: int) -> void:
	var top := p + Vector2(sway * 300 * s, -230 * s)
	draw_line(p, top, Color("#FFF3E6"), 14 * s, true)
	draw_line(p + Vector2(4, 0), top + Vector2(4, 0), Color("#E8D5C2"), 4 * s, true)
	var r := 70.0 * s
	var cols: Array = [[Color("#FF5FAE"), Color("#FFFFFF")], [Color("#3FE0FF"), Color("#FFFFFF")], [Color("#FFD84D"), Color("#FF7A59")]][v]
	draw_circle(top, r + 6, Color("#1A0F3C"))
	draw_circle(top, r, cols[0])
	for k in 3:
		var pts := PackedVector2Array()
		for i in 40:
			var a := float(i) / 39.0 * TAU * 1.5 + k * TAU / 3.0 + t * 0.6
			var rr := r * float(i) / 39.0
			pts.append(top + Vector2(cos(a), sin(a)) * rr)
		draw_polyline(pts, cols[1], 7 * s, true)
	draw_circle(top + Vector2(-r * 0.35, -r * 0.35), r * 0.22, Color(1, 1, 1, 0.5))

func _cane(p: Vector2, s: float) -> void:
	var h := 200.0 * s
	var pts := PackedVector2Array()
	for i in 20:
		pts.append(p + Vector2(0, -h * float(i) / 19.0))
	for i in 16:
		var a := PI - float(i) / 15.0 * PI
		pts.append(p + Vector2(32 * s + cos(a) * 32 * s, -h - sin(a) * 32 * s))
	draw_polyline(pts, Color("#1A0F3C"), 26 * s, true)
	draw_polyline(pts, Color("#FFFFFF"), 18 * s, true)
	for i in range(0, pts.size() - 1, 3):
		draw_line(pts[i], pts[min(i + 1, pts.size() - 1)], Color("#FF3B5E"), 18 * s, true)

func _palm(p: Vector2, s: float, sway: float) -> void:
	var top := p + Vector2(40 * s + sway * 200, -260 * s)
	var trunk := PackedVector2Array()
	for i in 12:
		var f := float(i) / 11.0
		trunk.append(p.lerp(top, f) + Vector2(sin(f * 2.2) * 24 * s, 0))
	draw_polyline(trunk, Color("#1A0F3C"), 26 * s, true)
	draw_polyline(trunk, Color("#B07A48"), 18 * s, true)
	for i in range(1, 11, 2):
		draw_circle(trunk[i], 7 * s, Color("#8E5E34"))
	for k in 6:
		var a := -PI * 0.5 + (float(k) - 2.5) * 0.55 + sway * 2.0
		var leaf := PackedVector2Array()
		for i in 12:
			var f := float(i) / 11.0
			var dir := Vector2(cos(a), sin(a))
			leaf.append(top + dir * 130 * s * f + Vector2(0, 60 * s * f * f))
		draw_polyline(leaf, Color("#1A0F3C"), 24 * s, true)
		draw_polyline(leaf, Color("#3FBF5A"), 16 * s, true)
	draw_circle(top + Vector2(-8, 10) * s, 12 * s, Color("#8E5E34"))
	draw_circle(top + Vector2(10, 14) * s, 12 * s, Color("#8E5E34"))

func _coral(p: Vector2, s: float) -> void:
	var c := Color("#FF7A9E")
	for k in 5:
		var a := -PI * 0.5 + (float(k) - 2.0) * 0.35
		var e := p + Vector2(cos(a), sin(a)) * 120 * s
		draw_line(p, e, Color("#1A0F3C"), 26 * s, true)
		draw_line(p, e, c, 18 * s, true)
		draw_circle(e, 14 * s, c.lightened(0.2))

func _volcano(p: Vector2, s: float) -> void:
	var pts := PackedVector2Array([p + Vector2(-330, 240), p + Vector2(-70, -120), p + Vector2(70, -120), p + Vector2(330, 240)])
	draw_colored_polygon(pts, Color("#3A1424"))
	var glow := 0.6 + 0.4 * sin(t * 2.0)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-70, -120), p + Vector2(70, -120), p + Vector2(40, -95), p + Vector2(-40, -95)]), Color(1.0, 0.45, 0.1, glow))
	var flow := PackedVector2Array()
	for i in 14:
		var f := float(i) / 13.0
		flow.append(p + Vector2(-20 + sin(f * 6.0) * 18 + f * 60, -110 + f * 340))
	draw_polyline(flow, Color(1.0, 0.5, 0.12, 0.9), 14, true)
	draw_polyline(flow, Color(1.0, 0.85, 0.4, 0.8), 5, true)
	for k in 6:
		var y := fmod(t * 60.0 + k * 50.0, 300.0)
		draw_circle(p + Vector2(sin(k * 1.7 + t) * 30, -140 - y), 18 + y * 0.12, Color(0.35, 0.18, 0.2, 0.35 * (1.0 - y / 300.0)))

func _spike(p: Vector2, s: float) -> void:
	var pts := PackedVector2Array([p + Vector2(-50 * s, 10), p + Vector2(-10 * s, -200 * s), p + Vector2(20 * s, -150 * s), p + Vector2(55 * s, 10)])
	draw_colored_polygon(pts, Color("#24101A"))
	draw_line(p + Vector2(-10 * s, -200 * s), p + Vector2(-25 * s, 0), Color(1.0, 0.45, 0.15, 0.5 + 0.3 * sin(t * 3.0)), 4, true)

func _pine(p: Vector2, s: float) -> void:
	draw_rect(Rect2(p + Vector2(-10 * s, -40 * s), Vector2(20 * s, 50 * s)), Color("#6A4A3A"))
	for k in 3:
		var y := -40.0 * s - k * 55.0 * s
		var w := (90.0 - k * 22.0) * s
		var tri := PackedVector2Array([p + Vector2(-w, y), p + Vector2(0, y - 110 * s), p + Vector2(w, y)])
		draw_colored_polygon(tri, Color("#2E7A6A"))
		var snow := PackedVector2Array([p + Vector2(-w * 0.55, y - 50 * s), p + Vector2(0, y - 110 * s), p + Vector2(w * 0.55, y - 50 * s), p + Vector2(0, y - 40 * s)])
		draw_colored_polygon(snow, Color("#F4FBFF"))

func _crystal(p: Vector2, s: float, c: Color) -> void:
	for k in 3:
		var off := (float(k) - 1.0) * 38.0 * s
		var h := (170.0 - absf(off) * 1.2) * s
		var pts := PackedVector2Array([p + Vector2(off - 24 * s, 0), p + Vector2(off - 20 * s, -h * 0.8), p + Vector2(off, -h), p + Vector2(off + 20 * s, -h * 0.8), p + Vector2(off + 24 * s, 0)])
		draw_colored_polygon(pts, c.darkened(0.15))
		draw_colored_polygon(PackedVector2Array([pts[1], pts[2], p + Vector2(off, 0), pts[0]]), c.lightened(0.25))
		var g := 0.25 + 0.2 * sin(t * 2.0 + k)
		draw_circle(p + Vector2(off, -h * 0.6), 40 * s, Color(c.r, c.g, c.b, g * 0.4))

func _lamp(p: Vector2, s: float) -> void:
	draw_line(p, p + Vector2(0, -220 * s), Color("#3A2A60"), 10 * s, true)
	draw_line(p + Vector2(0, -220 * s), p + Vector2(40 * s, -220 * s), Color("#3A2A60"), 8 * s, true)
	var g := 0.8 + 0.2 * sin(t * 5.0 + p.x)
	draw_circle(p + Vector2(40 * s, -210 * s), 60 * s, Color(1.0, 0.5, 0.85, 0.15 * g))
	draw_circle(p + Vector2(40 * s, -212 * s), 12 * s, Color(1.0, 0.85, 0.95, g))

func _jungle_tree(p: Vector2, s: float, sway: float) -> void:
	var top := p + Vector2(sway * 150, -230 * s)
	draw_line(p, top, Color("#1A0F3C"), 30 * s, true)
	draw_line(p, top, Color("#7A5232"), 22 * s, true)
	var leaf := Color("#2FA35A")
	for k in 5:
		var off := Vector2(cos(k * 1.3) * 70, sin(k * 1.9) * 30 - 20) * s
		draw_circle(top + off, 72 * s, Color("#1A0F3C"))
	for k in 5:
		var off := Vector2(cos(k * 1.3) * 70, sin(k * 1.9) * 30 - 20) * s
		draw_circle(top + off, 66 * s, leaf if k % 2 == 0 else leaf.lightened(0.12))
	draw_circle(top + Vector2(-40, -50) * s, 26 * s, Color(1, 1, 1, 0.15))

func _temple(p: Vector2, s: float) -> void:
	for k in 4:
		var w := (190.0 - k * 40.0) * s
		var h := 44.0 * s
		var y := -k * h
		draw_rect(Rect2(p + Vector2(-w * 0.5, y - h), Vector2(w, h)), Color("#8F8A6A").darkened(k * 0.05))
		draw_rect(Rect2(p + Vector2(-w * 0.5, y - h), Vector2(w, 6 * s)), Color("#B8B48E"))
	draw_rect(Rect2(p + Vector2(-16 * s, -50 * s), Vector2(32 * s, 50 * s)), Color("#2E2A22"))
	draw_line(p + Vector2(-60 * s, -120 * s), p + Vector2(-40 * s, -10 * s), Color("#3FAF6A"), 6 * s, true)

func _cactus(p: Vector2, s: float) -> void:
	var g := Color("#4E9A48")
	var o := Color("#1A0F3C")
	for pass_i in 2:
		var c := o if pass_i == 0 else g
		var w := (34.0 if pass_i == 0 else 26.0) * s
		draw_line(p, p + Vector2(0, -190 * s), c, w, true)
		draw_line(p + Vector2(0, -90 * s), p + Vector2(-50 * s, -90 * s), c, w, true)
		draw_line(p + Vector2(-50 * s, -90 * s), p + Vector2(-50 * s, -150 * s), c, w, true)
		draw_line(p + Vector2(0, -120 * s), p + Vector2(45 * s, -120 * s), c, w, true)
		draw_line(p + Vector2(45 * s, -120 * s), p + Vector2(45 * s, -165 * s), c, w, true)
	draw_circle(p + Vector2(0, -200 * s), 10 * s, Color("#FF6A9E"))

func _arch(p: Vector2, s: float) -> void:
	var c := Color("#C8683E")
	var pts := PackedVector2Array()
	for i in 21:
		var a := PI - float(i) / 20.0 * PI
		pts.append(p + Vector2(cos(a) * 110 * s, -sin(a) * 150 * s - 20))
	draw_polyline(pts, Color("#1A0F3C"), 56 * s, true)
	draw_polyline(pts, c, 46 * s, true)
	draw_polyline(pts, c.lightened(0.2), 10 * s, true)
