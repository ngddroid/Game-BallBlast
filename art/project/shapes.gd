## 2D icon shapes (contours, Y up) and small composite emblems built from puffs.
extends RefCounted

const K = preload("res://kit.gd")

static func sparkle(r: float) -> PackedVector2Array:
	return K.fillet(K.star_pts(4, r, r * 0.28), r * 0.05, 3)

static func shield() -> PackedVector2Array:
	return K.fillet(PackedVector2Array([Vector2(-0.82, 0.86), Vector2(0.0, 1.0), Vector2(0.82, 0.86), Vector2(0.8, 0.05), Vector2(0.5, -0.58), Vector2(0.0, -1.0), Vector2(-0.5, -0.58), Vector2(-0.8, 0.05)]), 0.14, 8)

static func plus(s: float, t: float) -> PackedVector2Array:
	return K.fillet(PackedVector2Array([Vector2(-t, s), Vector2(t, s), Vector2(t, t), Vector2(s, t), Vector2(s, -t), Vector2(t, -t), Vector2(t, -s), Vector2(-t, -s), Vector2(-t, -t), Vector2(-s, -t), Vector2(-s, t), Vector2(-t, t)]), t * 0.45, 5)

static func cross(s: float, t: float) -> PackedVector2Array:
	return K.xform(plus(s, t), Vector2.ONE, 45.0)

static func bolt() -> PackedVector2Array:
	return K.fillet(PackedVector2Array([Vector2(-0.05, 1.0), Vector2(0.58, 1.0), Vector2(0.17, 0.22), Vector2(0.62, 0.22), Vector2(-0.38, -1.0), Vector2(-0.12, -0.12), Vector2(-0.58, -0.12)]), 0.06, 4)

static func arrow_left() -> PackedVector2Array:
	return K.fillet(PackedVector2Array([Vector2(-0.95, 0.0), Vector2(-0.1, 0.8), Vector2(-0.1, 0.32), Vector2(0.9, 0.32), Vector2(0.9, -0.32), Vector2(-0.1, -0.32), Vector2(-0.1, -0.8)]), 0.12, 6)

static func play() -> PackedVector2Array:
	return K.fillet(PackedVector2Array([Vector2(-0.62, 0.9), Vector2(0.95, 0.0), Vector2(-0.62, -0.9)]), 0.26, 10)

static func flame() -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 64:
		var t := TAU * i / 64.0
		var x := sin(t) * 0.62
		var y := -cos(t) * 0.62
		# pull the top into a flickering tip
		var k := clampf((y + 0.1) / 0.7, 0.0, 1.0)
		x *= 1.0 - k * 0.75
		y += k * k * 0.75
		x += sin(k * 3.0) * k * 0.12
		p.append(Vector2(x, y - 0.1))
	return p

static func check() -> PackedVector2Array:
	return K.stroke_pts(PackedVector2Array([Vector2(-0.68, 0.02), Vector2(-0.2, -0.46), Vector2(0.72, 0.56)]), 0.36, 10)

static func snowflake(into: Node3D, m: Material, size: float, w: float) -> void:
	for k in 3:
		var a := deg_to_rad(90.0 + k * 60.0)
		var d := Vector2.from_angle(a) * size
		K.puff(into, m, [K.stroke_pts(PackedVector2Array([-d, d]), w)], Vector3.ZERO, Vector3.ZERO, w * 0.4, 0.0, 0.0, 90)
		for sgn in [-1.0, 1.0]:
			var tip: Vector2 = d * sgn * 0.62
			var dd: Vector2 = d.normalized() * sgn
			for side in [-1.0, 1.0]:
				var br := tip + dd.rotated(side * deg_to_rad(50.0)) * size * 0.32
				K.puff(into, m, [K.stroke_pts(PackedVector2Array([tip, br]), w * 0.8)], Vector3(0, 0, 0.01), Vector3.ZERO, w * 0.35, 0.0, 0.0, 60)
	K.puff(into, m, [K.circle_pts(size * 0.22, 6, Vector2.ZERO, PI / 6.0)], Vector3(0, 0, 0.02), Vector3.ZERO, w * 0.4, 0.0, 0.0, 60)

## Horseshoe magnet: U opening up (or down for a hat), body + silver tips.
static func magnet(into: Node3D, body: Material, tips: Material, size: float, hat := false) -> void:
	var g := K.group(into, Vector3.ZERO, Vector3(0, 0, 180.0 if hat else 0.0), Vector3.ONE * size)
	var line := PackedVector2Array([Vector2(-0.5, 0.42)])
	for i in 21:
		var a := PI + PI * i / 20.0
		line.append(Vector2(cos(a), sin(a)) * 0.5)
	line.append(Vector2(0.5, 0.42))
	K.puff(g, body, [K.stroke_pts(line, 0.42, 12)], Vector3.ZERO, Vector3.ZERO, 0.1, 0.16, 0.0, 120)
	for sx in [-1.0, 1.0]:
		K.puff(g, tips, [K.fillet(K.rect_pts(0.42, 0.3, Vector2(sx * 0.5, 0.6)), 0.08, 4)], Vector3.ZERO, Vector3.ZERO, 0.1, 0.16, 0.0, 80)
