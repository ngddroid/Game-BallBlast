## Blobfall vehicles 11-30: twenty more archetypes that read clearly in side view. Same conventions as rovers.gd
## (front = -X, ground at y = 0, near side = +Z; anchors wheel<i>, wheel<i>_top, mount, ground). rovers.gd calls
## body() and wheel() for these ids.
extends RefCounted

const K = preload("res://kit.gd")
const R1 = preload("res://rovers.gd")

static func body(id: String) -> Node3D:
	match id:
		"police_cruiser":
			return _police()
		"ambulance":
			return _ambulance()
		"f1_racer":
			return _f1()
		"tractor":
			return _tractor()
		"ice_cream_van":
			return _icecream()
		"school_bus":
			return _bus()
		"bulldozer":
			return _dozer()
		"mars_rover":
			return _mars()
		"snowmobile":
			return _snowmobile()
		"ufo_saucer":
			return _ufo()
		"garbage_truck":
			return _garbage()
		"cement_mixer":
			return _mixer()
		"taxi_cab":
			return _taxi()
		"hot_rod":
			return _hotrod()
		"pirate_cart":
			return _pirate()
		"dragon_wagon":
			return _dragon()
		"lunar_lander":
			return _lander()
		"mech_walker":
			return _mech()
		"pumpkin_coach":
			return _pumpkin()
		_:
			return _tuktuk()

## Marks wheel anchors with their own radii (wheels of different sizes on one vehicle).
static func marks(r: Node3D, xs: Array, radii: Array, z: float, cy := []) -> void:
	for i in xs.size():
		var R: float = radii[i]
		var y: float = cy[i] if i < cy.size() else R
		K.mark(r, "wheel%d" % i, Vector3(xs[i], y, z))
		K.mark(r, "wheel%d_top" % i, Vector3(xs[i], y + R, z))
	K.mark(r, "ground", Vector3(0, 0, z))

# ------------------------------------------------------------------ wheels, skis, feet, thrusters
static func wheel(id: String) -> Node3D:
	match id:
		"police_cruiser":
			return std_wheel(0.6, Color("2B2150"), K.chrome(), K.candy(K.NIGHT, 0.4), "hubcap")
		"ambulance":
			return std_wheel(0.56, Color("2B2150"), K.candy(K.WHITE, 0.24), K.candy(Color("E83B3B"), 0.25), "hubcap")
		"f1_racer":
			return std_wheel(0.72, Color("221A40"), K.candy(Color("1F4FD6"), 0.25), K.gold(), "racing")
		"tractor":
			return std_wheel(0.95, Color("2F2546"), K.candy(Color("FFC93C"), 0.28), K.candy(Color("3FA34D"), 0.3), "tractor")
		"ice_cream_van":
			return std_wheel(0.55, Color("3A2E5C"), K.candy(Color("FF8CCB"), 0.24), K.candy(K.WHITE, 0.25), "star")
		"school_bus":
			return std_wheel(0.6, Color("2B2150"), K.candy(Color("F2F4FF"), 0.24), K.candy(K.NIGHT, 0.4), "hubcap")
		"bulldozer":
			return std_wheel(0.34, Color("2C2348"), K.candy(Color("FFB020"), 0.28), K.chrome(), "road")
		"mars_rover":
			return std_wheel(0.48, Color("8A7A6A"), K.silver(), K.gold(), "spokes")
		"snowmobile":
			return _ski()
		"ufo_saucer":
			return R1.thruster(Color("7CFF8A"))
		"garbage_truck":
			return std_wheel(0.58, Color("2B2150"), K.candy(Color("3FA34D"), 0.26), K.chrome(), "hubcap")
		"cement_mixer":
			return std_wheel(0.58, Color("2B2150"), K.candy(Color("FF8A2B"), 0.26), K.chrome(), "hubcap")
		"taxi_cab":
			return std_wheel(0.58, Color("2B2150"), K.chrome(), K.candy(K.GOLD, 0.25), "hubcap")
		"hot_rod":
			return std_wheel(0.74, Color("221A40"), K.chrome(), K.candy(K.MAGENTA, 0.25), "spokes")
		"pirate_cart":
			return std_wheel(0.62, Color("6E4426"), K.candy(Color("A8703F"), 0.45, 0.3), K.gold(), "wood")
		"dragon_wagon":
			return std_wheel(0.6, Color("2F2546"), K.gold(), K.candy(Color("E83B3B"), 0.26), "spokes")
		"lunar_lander":
			return R1.thruster(K.GOLD)
		"mech_walker":
			return _foot()
		"pumpkin_coach":
			return std_wheel(0.66, Color("C9962E"), K.gold(), K.candy(Color("3FA34D"), 0.3), "curl")
		_:
			return std_wheel(0.48, Color("2B2150"), K.candy(Color("FFC93C"), 0.26), K.chrome(), "hubcap")

## A wheel built from a style: hubcap (smooth cap), spokes, star, racing (thin rim), tractor (deep lugs),
## road (small track wheel), wood (wooden spokes), curl (golden carriage wheel).
static func std_wheel(R: float, tire: Color, rim: Material, hub: Material, style: String) -> Node3D:
	var w := Node3D.new()
	var rub := K.rubber(tire)
	match style:
		"tractor":
			R1._tire(w, R, R * 0.62, 0.7, rub, 12, Vector3(0.2, 0.2, 0.7))
			for i in 12:
				var a := TAU * (i + 0.5) / 12
				K.box(w, rub, Vector3(cos(a), sin(a), 0) * (R - 0.04) + Vector3(0, 0, 0.0), Vector3(0.16, 0.24, 0.72), 0.04, Vector3(0, 0, rad_to_deg(a) + 30.0))
		"wood", "curl":
			K.torus(w, rub, Vector3.ZERO, R - 0.12, R, Vector3(90, 0, 0), 96, 20)
		"road":
			K.lathe(w, rub, PackedVector2Array([Vector2(R - 0.12, -0.1), Vector2(R - 0.02, -0.1), Vector2(R, -0.06), Vector2(R, 0.06), Vector2(R - 0.02, 0.1), Vector2(R - 0.12, 0.1)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
		_:
			R1._tire(w, R, R * 0.6, 0.46, rub, 18, Vector3(0.08, 0.11, 0.44))
	var rr := R * (0.58 if style != "wood" and style != "curl" else 0.88)
	match style:
		"hubcap":
			K.lathe(w, rim, PackedVector2Array([Vector2(rr, 0.0), Vector2(rr, 0.1), Vector2(rr * 0.92, 0.15), Vector2(0.0, 0.18)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.lathe(w, hub, PackedVector2Array([Vector2(rr * 0.42, 0.0), Vector2(rr * 0.42, 0.2), Vector2(rr * 0.3, 0.26), Vector2(0.0, 0.28)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			R1.bolt_ring(w, K.chrome(), Vector3(0, 0, 0.2), rr * 0.66, 5, 0.06)
		"spokes", "wood", "curl":
			K.torus(w, rim, Vector3(0, 0, 0.04), rr - 0.06, rr, Vector3(90, 0, 0), 64, 12)
			var n := 10 if style == "spokes" else 8
			for i in n:
				var a := TAU * i / float(n)
				K.box(w, rim, Vector3(cos(a), sin(a), 0) * rr * 0.5 + Vector3(0, 0, 0.06), Vector3(rr, 0.05 if style == "spokes" else 0.08, 0.05), 0.02, Vector3(0, 0, rad_to_deg(a)))
			if style == "curl":
				for i in 4:
					var a := TAU * i / 4.0 + 0.4
					K.tube(w, K.gold(), K.arc_path(Vector3(cos(a), sin(a), 0) * rr * 0.55 + Vector3(0, 0, 0.08), rr * 0.18, 0.0, 300.0, 20), 0.025, 8, false)
			K.lathe(w, hub, PackedVector2Array([Vector2(rr * 0.3, 0.0), Vector2(rr * 0.3, 0.16), Vector2(rr * 0.2, 0.22), Vector2(0.0, 0.24)]), Vector3.ZERO, Vector3(90, 0, 0), 40)
		"star":
			K.lathe(w, rim, PackedVector2Array([Vector2(rr, 0.0), Vector2(rr, 0.1), Vector2(rr * 0.92, 0.15), Vector2(0.0, 0.17)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.puff(w, hub, [K.fillet(K.star_pts(5, rr * 0.55, rr * 0.25), 0.02, 3)], Vector3(0, 0, 0.2), Vector3.ZERO, 0.025, 0.0, 0.0, 60)
		"racing":
			K.lathe(w, rim, PackedVector2Array([Vector2(rr, 0.0), Vector2(rr, 0.08), Vector2(rr * 0.95, 0.1), Vector2(rr * 0.9, 0.1), Vector2(rr * 0.9, 0.02), Vector2(0.0, 0.02)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			for i in 5:
				var a := TAU * i / 5.0
				K.box(w, rim, Vector3(cos(a), sin(a), 0) * rr * 0.5 + Vector3(0, 0, 0.06), Vector3(rr * 0.9, 0.09, 0.05), 0.03, Vector3(0, 0, rad_to_deg(a)))
			K.lathe(w, hub, PackedVector2Array([Vector2(rr * 0.25, 0.0), Vector2(rr * 0.25, 0.18), Vector2(0.0, 0.2)]), Vector3.ZERO, Vector3(90, 0, 0), 32)
		"tractor":
			K.lathe(w, rim, PackedVector2Array([Vector2(rr, 0.0), Vector2(rr, 0.16), Vector2(rr * 0.9, 0.2), Vector2(0.0, 0.22)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.lathe(w, hub, PackedVector2Array([Vector2(rr * 0.35, 0.0), Vector2(rr * 0.35, 0.28), Vector2(0.0, 0.32)]), Vector3.ZERO, Vector3(90, 0, 0), 40)
			R1.bolt_ring(w, K.chrome(), Vector3(0, 0, 0.24), rr * 0.6, 8, 0.07)
		"road":
			K.lathe(w, rim, PackedVector2Array([Vector2(R - 0.1, 0.0), Vector2(R - 0.1, 0.1), Vector2(R * 0.6, 0.14), Vector2(0.0, 0.15)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			R1.bolt_ring(w, hub, Vector3(0, 0, 0.14), R * 0.4, 5, 0.06)
	K.mark(w, "center", Vector3.ZERO)
	K.mark(w, "rim", Vector3(R, 0, 0))
	return w

## Snowmobile ski: a long curled-tip ski on a short strut (drawn without spinning).
static func _ski() -> Node3D:
	var w := Node3D.new()
	K.box(w, K.candy(Color("E83B3B"), 0.25), Vector3(0.0, -0.28, 0), Vector3(1.4, 0.1, 0.3), 0.05)
	K.tube(w, K.candy(Color("E83B3B"), 0.25), K.spline([Vector3(-0.7, -0.28, 0), Vector3(-0.85, -0.2, 0), Vector3(-0.9, -0.02, 0)], 8), 0.05, 10)
	K.box(w, K.chrome(), Vector3(0.05, 0.0, 0), Vector3(0.12, 0.5, 0.12), 0.04)
	K.ball(w, K.candy(K.NIGHT, 0.4), Vector3(0.05, 0.25, 0), Vector3.ONE * 0.18, Vector3.ZERO, 20)
	K.mark(w, "center", Vector3.ZERO)
	K.mark(w, "rim", Vector3(0.45, 0, 0))
	return w

## Mech foot: a chunky boot with a knee piston (drawn without spinning; it steps while walking).
static func _foot() -> Node3D:
	var w := Node3D.new()
	K.box(w, K.candy(Color("8A93B5"), 0.3), Vector3(-0.05, -0.32, 0), Vector3(0.9, 0.24, 0.5), 0.1)
	K.box(w, K.candy(Color("E83B3B"), 0.28), Vector3(-0.38, -0.32, 0.0), Vector3(0.22, 0.2, 0.52), 0.08)
	K.cyl(w, K.chrome(), Vector3(0.0, 0.05, 0), 0.11, 0.13, 0.55, Vector3.ZERO, 20)
	K.ball(w, K.candy(K.NIGHT, 0.4), Vector3(0.0, 0.34, 0), Vector3.ONE * 0.26, Vector3.ZERO, 20)
	K.mark(w, "center", Vector3.ZERO)
	K.mark(w, "rim", Vector3(0.45, 0, 0))
	return w

# ------------------------------------------------------------------ 11. Police Cruiser
static func _police() -> Node3D:
	var r := Node3D.new()
	var R := 0.6
	var wx := [-1.3, 1.3]
	var paint := K.pattern(2, K.WHITE, Color("1E2340"), {"dir": Vector3(0, -1, 0), "offset": -0.06, "rough": 0.22})
	K.box(r, paint, Vector3(0, 1.22, 0), Vector3(3.9, 0.92, 1.72), 0.36, Vector3.ZERO, Vector2(0.94, 0.92))
	K.box(r, K.candy(Color("1E2340"), 0.3), Vector3(0.35, 1.82, 0), Vector3(1.9, 0.5, 1.5), 0.2, Vector3.ZERO, Vector2(0.86, 0.9))
	for x in wx:
		R1.well(r, Vector3(x, R, 0.9), R + 0.08, 0.78, K.chrome(), 0.06)
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.24, 0.11), 0.03, 4)], Vector3(0.1, 1.25, 0.88), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	K.box(r, K.chrome(), Vector3(-2.02, 1.0, 0), Vector3(0.22, 0.5, 1.4), 0.08)
	K.box(r, K.glow(Color("FF3B3B"), 2.4), Vector3(-0.35, 2.12, -0.32), Vector3(0.32, 0.14, 0.42), 0.06)
	K.box(r, K.glow(Color("3B8BFF"), 2.4), Vector3(-0.35, 2.12, 0.32), Vector3(0.32, 0.14, 0.42), 0.06)
	R1.lamp(r, Vector3(-1.9, 1.3, 0.58), Vector3(-0.75, 0.1, 0.65), 0.14, Color(0.9, 0.97, 1.0), K.chrome())
	R1.lamp(r, Vector3(1.94, 1.3, 0.58), Vector3(0.75, 0.1, 0.65), 0.11, Color("FF3B3B"), K.chrome())
	R1.cockpit(r, Vector3(-0.95, 1.7, 0.0), 0.6, K.chrome())
	R1.socket(r, Vector3(0.72, 2.06, 0.0), K.candy(Color("1E2340"), 0.3), K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 12. Ambulance
static func _ambulance() -> Node3D:
	var r := Node3D.new()
	var R := 0.56
	var wx := [-1.45, 1.35]
	var white := K.candy(K.WHITE, 0.22)
	var red := K.candy(Color("E83B3B"), 0.24)
	K.box(r, white, Vector3(0.55, 1.5, 0), Vector3(2.8, 1.5, 1.76), 0.28)
	K.box(r, white, Vector3(-1.45, 1.25, 0), Vector3(1.4, 1.0, 1.7), 0.34, Vector3.ZERO, Vector2(0.84, 0.9))
	K.box(r, red, Vector3(0.0, 1.2, 0), Vector3(4.2, 0.18, 1.82), 0.06)
	var cross := K.fillet(PackedVector2Array([Vector2(-0.1, -0.3), Vector2(0.1, -0.3), Vector2(0.1, -0.1), Vector2(0.3, -0.1), Vector2(0.3, 0.1), Vector2(0.1, 0.1), Vector2(0.1, 0.3), Vector2(-0.1, 0.3), Vector2(-0.1, 0.1), Vector2(-0.3, 0.1), Vector2(-0.3, -0.1), Vector2(-0.1, -0.1)]), 0.03, 3)
	K.puff(r, red, [cross], Vector3(0.6, 1.62, 0.89), Vector3.ZERO, 0.04, 0.0, 0.0, 70)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.9), R + 0.08, 0.8, red, 0.06)
	K.box(r, K.glow(Color("FF3B3B"), 2.4), Vector3(-1.5, 1.86, -0.3), Vector3(0.3, 0.14, 0.34), 0.06)
	K.box(r, K.glow(Color("3B8BFF"), 2.4), Vector3(-1.5, 1.86, 0.3), Vector3(0.3, 0.14, 0.34), 0.06)
	R1.lamp(r, Vector3(-2.08, 1.2, 0.56), Vector3(-0.8, 0.1, 0.6), 0.13, Color(0.9, 0.97, 1.0), K.chrome())
	R1.cockpit(r, Vector3(-1.2, 1.92, 0.0), 0.5, K.chrome())
	R1.socket(r, Vector3(0.65, 2.28, 0.0), red, K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 13. F1 Racer
static func _f1() -> Node3D:
	var r := Node3D.new()
	var blue := K.candy(Color("1F4FD6"), 0.22)
	var fus := K.group(r, Vector3(0.0, 0.62, 0), Vector3(0, 0, -90))
	K.lathe(fus, blue, PackedVector2Array([Vector2(0, -2.3), Vector2(0.12, -2.2), Vector2(0.24, -1.7), Vector2(0.36, -0.8), Vector2(0.5, 0.0), Vector2(0.52, 1.1), Vector2(0.4, 1.7), Vector2(0, 1.75)]), Vector3.ZERO, Vector3.ZERO, 64, Vector3(1.0, 1.0, 1.4))
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0.1, 0.7, 0.0), Vector3(1.8, 0.4, 1.5), 0.16)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(-2.15, 0.3, 0), Vector3(0.5, 0.08, 1.8), 0.03)
	K.box(r, blue, Vector3(1.9, 1.55, 0), Vector3(0.6, 0.1, 1.7), 0.03)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(1.9, 1.42, 0), Vector3(0.62, 0.06, 1.72), 0.02)
	for z in [-0.7, 0.7]:
		K.box(r, K.candy(K.NIGHT, 0.4), Vector3(1.9, 1.15, z), Vector3(0.08, 0.6, 0.08), 0.02)
	K.puff(r, K.candy(K.WHITE, 0.3), [K.fillet(K.circle_pts(0.2, 24), 0.0, 1)], Vector3(-0.8, 0.7, 0.62), Vector3.ZERO, 0.02, 0.0, 0.0, 40)
	R1.cockpit(r, Vector3(-0.45, 1.05, 0.0), 0.46, K.gold())
	R1.socket(r, Vector3(0.75, 1.1, 0.0), blue, K.gold(), 0.4)
	marks(r, [-1.65, 1.35], [0.5, 0.72], 0.95)
	return r

# ------------------------------------------------------------------ 14. Tractor
static func _tractor() -> Node3D:
	var r := Node3D.new()
	var green := K.candy(Color("3FA34D"), 0.26)
	var yellow := K.candy(Color("FFC93C"), 0.26)
	K.box(r, green, Vector3(-0.85, 1.25, 0), Vector3(2.0, 0.9, 1.3), 0.26, Vector3.ZERO, Vector2(0.9, 0.9))
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(-1.86, 1.15, 0), Vector3(0.12, 0.7, 1.1), 0.04)
	for i in 4:
		K.box(r, K.chrome(), Vector3(-1.9, 0.92 + i * 0.15, 0.0), Vector3(0.06, 0.05, 1.0), 0.02)
	K.box(r, green, Vector3(0.75, 1.5, 0), Vector3(1.4, 1.4, 1.6), 0.24)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.75, 1.7, 0.81), Vector3(0.9, 0.7, 0.04), 0.1)
	K.box(r, yellow, Vector3(0.75, 2.27, 0), Vector3(1.7, 0.14, 1.8), 0.05)
	K.cyl(r, K.chrome(), Vector3(-1.2, 2.0, -0.35), 0.07, 0.07, 0.8, Vector3.ZERO, 16)
	K.lathe(r, K.candy(K.NIGHT, 0.4, 0.5), PackedVector2Array([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.14, 0.12), Vector2(0, 0.12)]), Vector3(-1.2, 2.4, -0.35), Vector3.ZERO, 20)
	K.box(r, yellow, Vector3(0.0, 0.85, 0), Vector3(3.6, 0.2, 1.0), 0.06)
	R1.lamp(r, Vector3(-1.86, 1.6, 0.5), Vector3(-0.8, 0.1, 0.6), 0.12, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(0.75, 2.5, 0.0), 0.5, K.gold())
	R1.socket(r, Vector3(-0.75, 1.72, 0.0), green, K.gold())
	marks(r, [-1.45, 1.05], [0.55, 0.95], 1.0)
	return r

# ------------------------------------------------------------------ 15. Ice Cream Van
static func _icecream() -> Node3D:
	var r := Node3D.new()
	var R := 0.55
	var wx := [-1.35, 1.35]
	var mint := K.candy(Color("8FF0D0"), 0.24)
	var pink := K.candy(Color("FF8CCB"), 0.24)
	K.box(r, mint, Vector3(0.2, 1.45, 0), Vector3(3.9, 1.5, 1.74), 0.4, Vector3.ZERO, Vector2(0.95, 0.94))
	K.box(r, pink, Vector3(0.2, 2.25, 0), Vector3(4.0, 0.18, 1.84), 0.07)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.6, 1.6, 0.88), Vector3(1.5, 0.6, 0.04), 0.08)
	var awn := K.pattern(0, Color("FF5F9E"), K.WHITE, {"dir": Vector3(1, 0, 0), "freq": 6.0, "duty": 0.5, "rough": 0.25})
	K.box(r, awn, Vector3(0.6, 2.0, 1.0), Vector3(1.7, 0.1, 0.34), 0.04, Vector3(-18, 0, 0))
	for x in wx:
		R1.well(r, Vector3(x, R, 0.92), R + 0.08, 0.72, pink, 0.06)
	# giant cone on the roof
	K.lathe(r, K.candy(Color("E0A85A"), 0.4, 0.3), PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0.62), Vector2(0.27, 0.7), Vector2(0, 0.72)]), Vector3(-1.15, 2.3, 0), Vector3.ZERO, 32)
	K.ball(r, pink, Vector3(-1.15, 3.12, 0), Vector3.ONE * 0.56, Vector3.ZERO, 32)
	K.ball(r, K.candy(K.WHITE, 0.3), Vector3(-1.15, 3.42, 0), Vector3.ONE * 0.38, Vector3.ZERO, 32)
	K.ball(r, K.candy(Color("E83B3B"), 0.25), Vector3(-1.15, 3.66, 0), Vector3.ONE * 0.14, Vector3.ZERO, 16)
	R1.lamp(r, Vector3(-1.92, 1.3, 0.56), Vector3(-0.8, 0.1, 0.6), 0.13, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-1.35, 1.6, 0.25), 0.5, K.candy(Color("FF8CCB"), 0.25))
	R1.socket(r, Vector3(0.85, 2.36, 0.0), pink, K.candy(K.WHITE, 0.25))
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 16. School Bus
static func _bus() -> Node3D:
	var r := Node3D.new()
	var R := 0.6
	var wx := [-1.5, 1.5]
	var yellow := K.candy(Color("FFC226"), 0.24)
	K.box(r, yellow, Vector3(0.15, 1.6, 0), Vector3(4.5, 1.7, 1.78), 0.34)
	K.box(r, yellow, Vector3(-2.2, 1.15, 0), Vector3(0.7, 0.8, 1.6), 0.24)
	for y in [1.1, 1.3]:
		K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.15, y, 0.9), Vector3(4.4, 0.06, 0.03), 0.02)
	for i in 5:
		K.box(r, K.candy(Color("2B3A66"), 0.15, 0.9), Vector3(-1.35 + i * 0.72, 1.95, 0.9), Vector3(0.56, 0.5, 0.04), 0.08)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.15, 0.82, 0), Vector3(4.6, 0.2, 1.84), 0.08)
	var stop := K.fillet(K.circle_pts(0.2, 8), 0.02, 2)
	K.puff(r, K.candy(Color("E83B3B"), 0.25), [stop], Vector3(-1.75, 1.45, 0.94), Vector3.ZERO, 0.03, 0.0, 0.0, 40)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.92), R + 0.08, 0.82, K.candy(K.NIGHT, 0.4), 0.06)
	R1.lamp(r, Vector3(-2.52, 1.2, 0.5), Vector3(-0.8, 0.1, 0.6), 0.13, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-1.55, 2.38, 0.0), 0.5, K.chrome())
	R1.socket(r, Vector3(0.8, 2.45, 0.0), yellow, K.candy(K.NIGHT, 0.4))
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 17. Bulldozer
static func _dozer() -> Node3D:
	var r := Node3D.new()
	var R := 0.34
	var cy := 0.48
	var wx := [-1.1, -0.36, 0.36, 1.1]
	var yel := K.candy(Color("FFB020"), 0.26)
	var rub := K.rubber(Color("2C2348"))
	for z in [0.78, -0.78]:
		K.puff(r, rub, [R1._stadium(1.4, 0.48, 40), K.reverse(R1._stadium(1.4, 0.37, 40))], Vector3(0.1, cy, z), Vector3.ZERO, 0.05, 0.0, 0.0, 110)
	for i in 12:
		var x := -1.3 + i * (2.8 / 11.0)
		for yy in [cy + 0.48, cy - 0.48]:
			K.box(r, rub, Vector3(x + 0.1, yy, 0.78), Vector3(0.1, 0.09, 0.34), 0.03)
	K.box(r, yel, Vector3(0.25, 1.25, 0), Vector3(2.8, 0.7, 1.7), 0.2)
	K.box(r, yel, Vector3(0.75, 1.95, 0), Vector3(1.3, 0.8, 1.4), 0.2)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.75, 2.0, 0.71), Vector3(0.8, 0.5, 0.04), 0.08)
	# blade with hydraulic arms
	var blade := K.group(r, Vector3(-2.0, 0.7, 0))
	K.box(blade, K.candy(Color("8A93B5"), 0.3), Vector3(0, 0.2, 0), Vector3(0.22, 1.2, 2.0), 0.06, Vector3(0, 0, -12))
	K.box(blade, K.candy(Color("6E7699"), 0.3), Vector3(-0.06, -0.38, 0), Vector3(0.3, 0.12, 2.04), 0.04)
	for z in [-0.6, 0.6]:
		K.tube(r, K.chrome(), PackedVector3Array([Vector3(-1.85, 0.95, z), Vector3(-0.9, 1.3, z)]), 0.07, 10)
	K.cyl(r, K.candy(K.NIGHT, 0.4, 0.5), Vector3(-0.3, 1.85, -0.4), 0.07, 0.07, 0.7, Vector3.ZERO, 16)
	R1.cockpit(r, Vector3(0.75, 2.55, 0.0), 0.46, K.gold())
	R1.socket(r, Vector3(-0.45, 1.62, 0.0), yel, K.gold())
	marks(r, wx, [R, R, R, R], 0.98, [cy, cy, cy, cy])
	return r

# ------------------------------------------------------------------ 18. Mars Rover
static func _mars() -> Node3D:
	var r := Node3D.new()
	var R := 0.48
	var wx := [-1.45, 0.0, 1.45]
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 1.45, 0), Vector3(3.2, 0.5, 1.5), 0.14)
	K.box(r, K.gold(), Vector3(0, 1.17, 0), Vector3(2.9, 0.12, 1.4), 0.04)
	# rocker-bogie legs down to the wheels
	for z in [0.62]:
		K.tube(r, K.silver(), PackedVector3Array([Vector3(-0.4, 1.2, z), Vector3(-1.45, R, z)]), 0.06, 10)
		K.tube(r, K.silver(), PackedVector3Array([Vector3(-0.4, 1.2, z), Vector3(0.0, R, z)]), 0.06, 10)
		K.tube(r, K.silver(), PackedVector3Array([Vector3(0.6, 1.2, z), Vector3(1.45, R, z)]), 0.06, 10)
	# solar panel deck
	K.box(r, K.candy(Color("1F3A8A"), 0.12, 0.9), Vector3(0.1, 1.76, 0), Vector3(3.4, 0.08, 1.9), 0.02)
	for i in 6:
		K.box(r, K.silver(), Vector3(-1.45 + i * 0.6, 1.81, 0), Vector3(0.03, 0.02, 1.9), 0.005)
	# camera mast
	K.cyl(r, K.silver(), Vector3(-1.3, 2.2, -0.4), 0.05, 0.05, 0.9, Vector3.ZERO, 16)
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(-1.3, 2.7, -0.4), Vector3(0.44, 0.26, 0.3), 0.06)
	for sx in [-0.1, 0.1]:
		K.ball(r, K.glow(K.CYAN, 2.0), Vector3(-1.52, 2.72, -0.4 + sx), Vector3(0.08, 0.08, 0.08), Vector3.ZERO, 12)
	R1.cockpit(r, Vector3(-0.55, 2.2, 0.0), 0.48, K.gold())
	R1.socket(r, Vector3(0.75, 1.85, 0.0), K.candy(K.WHITE, 0.24), K.gold())
	R1.wheel_marks(r, wx, R, 0.9)
	return r

# ------------------------------------------------------------------ 19. Snowmobile
static func _snowmobile() -> Node3D:
	var r := Node3D.new()
	var red := K.candy(Color("E83B3B"), 0.24)
	var white := K.candy(K.WHITE, 0.24)
	K.box(r, red, Vector3(-0.3, 1.1, 0), Vector3(3.0, 0.7, 1.3), 0.32, Vector3.ZERO, Vector2(0.8, 0.9))
	K.box(r, white, Vector3(0.9, 0.95, 0), Vector3(1.7, 0.5, 1.2), 0.2)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(0.9, 1.25, 0), Vector3(1.6, 0.16, 1.0), 0.06)
	var shield := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0.2, 0.6), Vector2(-0.1, 0.55)]), 0.06, 5)
	K.puff(r, K.glass(Color(0.75, 0.92, 1.0), 0.06, 0.5), [shield], Vector3(-1.2, 1.4, 0), Vector3.ZERO, 0.03, 0.0, 0.0, 60)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(-0.3, 0.9, 0.66), Vector3(2.2, 0.08, 0.03), 0.02)
	R1.lamp(r, Vector3(-1.75, 1.15, 0.4), Vector3(-0.8, 0.1, 0.6), 0.13, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-0.35, 1.7, 0.0), 0.5, K.gold())
	R1.socket(r, Vector3(0.95, 1.55, 0.0), red, K.gold(), 0.4)
	marks(r, [-1.15, 1.05], [0.3, 0.3], 0.62, [0.42, 0.42])
	return r

# ------------------------------------------------------------------ 20. UFO Saucer
static func _ufo() -> Node3D:
	var r := Node3D.new()
	K.lathe(r, K.silver(), PackedVector2Array([Vector2(0, 0.7), Vector2(1.2, 0.78), Vector2(2.05, 1.0), Vector2(2.1, 1.08), Vector2(1.8, 1.25), Vector2(1.0, 1.45), Vector2(0, 1.5)]), Vector3.ZERO, Vector3.ZERO, 96)
	K.torus(r, K.candy(K.VIOLET2, 0.3), Vector3(0, 1.05, 0), 1.95, 2.12, Vector3.ZERO, 96, 16)
	for i in 10:
		var a := TAU * i / 10.0
		K.ball(r, K.glow([K.CYAN, K.MAGENTA, K.GOLD, Color("7CFF8A")][i % 4], 2.4), Vector3(cos(a) * 2.04, 1.05, sin(a) * 2.04), Vector3.ONE * 0.14, Vector3.ZERO, 12)
	K.lathe(r, K.candy(K.VIOLET2, 0.3), PackedVector2Array([Vector2(0, 0.5), Vector2(0.9, 0.55), Vector2(1.0, 0.72), Vector2(0, 0.74)]), Vector3.ZERO, Vector3.ZERO, 64)
	R1.cockpit(r, Vector3(-0.5, 1.5, 0.0), 0.6, K.gold())
	R1.socket(r, Vector3(0.85, 1.42, 0.0), K.candy(K.VIOLET2, 0.3), K.gold())
	for i in 3:
		var x: float = [-1.1, 0.0, 1.1][i]
		K.mark(r, "wheel%d" % i, Vector3(x, 0.45, 0.4))
		K.mark(r, "wheel%d_top" % i, Vector3(x, 0.75, 0.4))
	K.mark(r, "ground", Vector3(0, -0.05, 0.4))
	return r

# ------------------------------------------------------------------ 21. Garbage Truck
static func _garbage() -> Node3D:
	var r := Node3D.new()
	var R := 0.58
	var wx := [-1.55, 0.7, 1.6]
	var green := K.candy(Color("3FA34D"), 0.26)
	K.box(r, K.candy(K.NIGHT, 0.45, 0.4), Vector3(0.05, 0.82, 0), Vector3(4.3, 0.3, 1.5), 0.12)
	K.box(r, green, Vector3(0.7, 1.65, 0), Vector3(2.8, 1.5, 1.8), 0.3, Vector3.ZERO, Vector2(0.92, 0.96))
	for i in 5:
		K.box(r, K.candy(Color("2E7D3A"), 0.28), Vector3(-0.35 + i * 0.52, 1.65, 0.92), Vector3(0.12, 1.3, 0.05), 0.04)
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(-1.5, 1.35, 0), Vector3(1.3, 1.1, 1.7), 0.32, Vector3.ZERO, Vector2(0.85, 0.9))
	K.puff(r, K.candy(K.WHITE, 0.28), [K.fillet(K.star_pts(3, 0.26, 0.14, 90.0), 0.05, 4)], Vector3(0.7, 1.7, 0.95), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	K.box(r, K.candy(Color("FFC93C"), 0.25), Vector3(2.2, 2.0, 0), Vector3(0.5, 0.7, 1.0), 0.1)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.92), R + 0.08, 0.86, K.candy(K.NIGHT, 0.4), 0.06)
	K.box(r, K.glow(Color("FFB020"), 2.2), Vector3(-1.4, 1.95, 0), Vector3(0.5, 0.1, 0.3), 0.04)
	R1.lamp(r, Vector3(-2.12, 1.25, 0.55), Vector3(-0.8, 0.1, 0.6), 0.13, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-1.25, 2.05, 0.0), 0.48, K.chrome())
	R1.socket(r, Vector3(0.55, 2.45, 0.0), green, K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 22. Cement Mixer
static func _mixer() -> Node3D:
	var r := Node3D.new()
	var R := 0.58
	var wx := [-1.55, 0.6, 1.55]
	var orange := K.candy(Color("FF8A2B"), 0.26)
	K.box(r, K.candy(K.NIGHT, 0.45, 0.4), Vector3(0.05, 0.82, 0), Vector3(4.3, 0.3, 1.5), 0.12)
	K.box(r, orange, Vector3(-1.5, 1.35, 0), Vector3(1.3, 1.1, 1.7), 0.32, Vector3.ZERO, Vector2(0.85, 0.9))
	var drum := K.group(r, Vector3(0.75, 1.75, 0), Vector3(0, 0, 100))
	var swirl := K.pattern(1, K.WHITE, Color("FF5F3D"), {"freq": 3.0, "twist": 8.0, "rough": 0.25})
	K.lathe(drum, swirl, PackedVector2Array([Vector2(0, -1.3), Vector2(0.35, -1.25), Vector2(0.78, -0.6), Vector2(0.82, 0.1), Vector2(0.62, 0.9), Vector2(0.3, 1.25), Vector2(0, 1.3)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.box(r, K.silver(), Vector3(0.75, 1.0, 0), Vector3(2.2, 0.16, 1.2), 0.05)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.92), R + 0.08, 0.86, K.candy(K.NIGHT, 0.4), 0.06)
	R1.lamp(r, Vector3(-2.12, 1.25, 0.55), Vector3(-0.8, 0.1, 0.6), 0.13, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-1.25, 2.05, 0.0), 0.48, K.chrome())
	R1.socket(r, Vector3(0.3, 2.45, 0.0), orange, K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 23. Taxi
static func _taxi() -> Node3D:
	var r := Node3D.new()
	var R := 0.58
	var wx := [-1.3, 1.3]
	var yellow := K.candy(Color("FFC226"), 0.22)
	K.box(r, yellow, Vector3(0, 1.2, 0), Vector3(3.9, 0.9, 1.72), 0.36, Vector3.ZERO, Vector2(0.94, 0.92))
	K.box(r, yellow, Vector3(0.3, 1.8, 0), Vector3(2.0, 0.5, 1.5), 0.2, Vector3.ZERO, Vector2(0.86, 0.9))
	var check := K.pattern(0, K.NIGHT, K.WHITE, {"dir": Vector3(1, 0, 0), "freq": 10.0, "duty": 0.5, "rough": 0.3})
	K.box(r, check, Vector3(0, 1.22, 0.88), Vector3(3.6, 0.16, 0.03), 0.02)
	K.box(r, K.glow(Color(1.0, 0.95, 0.75), 1.4, Color("FFE08A")), Vector3(-0.4, 2.12, 0), Vector3(0.7, 0.2, 0.36), 0.06)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.9), R + 0.08, 0.76, K.chrome(), 0.06)
	R1.lamp(r, Vector3(-1.9, 1.28, 0.58), Vector3(-0.75, 0.1, 0.65), 0.14, Color(1.0, 0.95, 0.7), K.chrome())
	R1.lamp(r, Vector3(1.94, 1.28, 0.58), Vector3(0.75, 0.1, 0.65), 0.11, Color("FF3B3B"), K.chrome())
	R1.cockpit(r, Vector3(-1.05, 1.68, 0.0), 0.55, K.chrome())
	R1.socket(r, Vector3(0.75, 2.05, 0.0), yellow, K.candy(K.NIGHT, 0.4))
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 24. Hot Rod
static func _hotrod() -> Node3D:
	var r := Node3D.new()
	var purple := K.candy(Color("7A3FE0"), 0.2)
	K.box(r, purple, Vector3(0.3, 1.1, 0), Vector3(3.4, 0.7, 1.5), 0.3, Vector3.ZERO, Vector2(0.9, 0.9))
	K.box(r, K.chrome(), Vector3(-1.75, 1.15, 0), Vector3(0.6, 0.6, 1.0), 0.12)
	for i in 4:
		K.cyl(r, K.chrome(), Vector3(-1.55 + i * 0.16, 1.62, 0.3), 0.06, 0.07, 0.3, Vector3.ZERO, 12)
	var flame := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(1.3, 0.08), Vector2(0.9, 0.2), Vector2(1.5, 0.3), Vector2(0.8, 0.38), Vector2(1.1, 0.5), Vector2(0.0, 0.42)]), 0.04, 3)
	K.puff(r, K.candy(Color("FF8A2B"), 0.25), [flame], Vector3(-1.35, 0.95, 0.76), Vector3.ZERO, 0.03, 0.0, 0.0, 70)
	for z in [-0.7, 0.7]:
		K.tube(r, K.chrome(), K.spline([Vector3(-0.9, 0.85, z), Vector3(0.6, 0.62, z), Vector3(1.9, 0.62, z)], 8), 0.06, 10)
	R1.cockpit(r, Vector3(0.0, 1.62, 0.0), 0.52, K.gold())
	R1.socket(r, Vector3(1.2, 1.5, 0.0), purple, K.gold(), 0.42)
	marks(r, [-1.55, 1.35], [0.5, 0.74], 0.9)
	return r

# ------------------------------------------------------------------ 25. Pirate Cart
static func _pirate() -> Node3D:
	var r := Node3D.new()
	var R := 0.62
	var wx := [-1.3, 1.3]
	var wood := K.pattern(0, Color("A8703F"), Color("8C5A30"), {"dir": Vector3(0, 1, 0), "freq": 6.0, "duty": 0.5, "rough": 0.5})
	K.box(r, wood, Vector3(0, 1.3, 0), Vector3(4.2, 1.0, 1.7), 0.4, Vector3.ZERO, Vector2(1.08, 0.94))
	K.box(r, K.gold(), Vector3(0, 1.82, 0), Vector3(4.3, 0.1, 1.76), 0.04)
	for x in [-0.9, 0.0, 0.9]:
		K.torus(r, K.gold(), Vector3(x, 1.35, 0.88), 0.1, 0.15, Vector3(90, 0, 0), 24, 8)
		K.cyl(r, K.candy(K.NIGHT, 0.4), Vector3(x, 1.35, 0.86), 0.1, 0.1, 0.04, Vector3(90, 0, 0), 20)
	K.cyl(r, K.candy(Color("6E4426"), 0.5, 0.2), Vector3(-0.6, 2.9, -0.5), 0.07, 0.08, 2.2, Vector3.ZERO, 16)
	var sail := K.fillet(PackedVector2Array([Vector2(-0.6, 0), Vector2(0.6, 0), Vector2(0.5, 1.3), Vector2(-0.5, 1.3)]), 0.08, 5)
	K.puff(r, K.candy(Color(0.98, 0.96, 0.9), 0.5, 0.2), [sail], Vector3(-0.6, 2.2, -0.42), Vector3.ZERO, 0.05, 0.0, 0.08, 80)
	K.puff(r, K.candy(K.NIGHT, 0.4), [K.fillet(K.star_pts(5, 0.24, 0.1), 0.03, 4)], Vector3(-0.6, 2.85, -0.33), Vector3.ZERO, 0.03, 0.0, 0.0, 60)
	K.puff(r, K.candy(Color("E83B3B"), 0.25), [PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0.12), Vector2(0, 0.24)])], Vector3(-0.6, 3.95, -0.5), Vector3.ZERO, 0.02, 0.0, 0.0, 40)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.92), R + 0.08, 0.84, K.gold(), 0.06)
	R1.cockpit(r, Vector3(-1.45, 1.95, 0.25), 0.48, K.gold())
	R1.socket(r, Vector3(0.95, 1.95, 0.0), K.candy(Color("6E4426"), 0.4), K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 26. Dragon Wagon
static func _dragon() -> Node3D:
	var r := Node3D.new()
	var R := 0.6
	var wx := [-1.2, 1.3]
	var scales := K.pattern(4, Color("3FB984"), Color("2E8F67"), {"col_c": K.GOLD, "ec": Vector2(0.0, 0.0), "er": 0.22, "zmin": 0.6, "rough": 0.28, "dir": Vector3(0, 0.0, 0.0)})
	K.box(r, scales, Vector3(0.2, 1.3, 0), Vector3(3.4, 1.0, 1.6), 0.45, Vector3.ZERO, Vector2(0.94, 0.9))
	# head with horns and eyes
	K.ball(r, K.candy(Color("3FB984"), 0.26), Vector3(-1.85, 1.7, 0), Vector3(1.0, 0.8, 0.9), Vector3.ZERO, 40)
	K.ball(r, K.candy(Color("3FB984"), 0.26), Vector3(-2.3, 1.55, 0), Vector3(0.7, 0.5, 0.7), Vector3.ZERO, 32)
	for z in [-0.25, 0.25]:
		K.tube(r, K.candy(K.GOLD, 0.25), K.spline([Vector3(-1.75, 2.0, z), Vector3(-1.55, 2.35, z * 1.4), Vector3(-1.35, 2.45, z * 1.6)], 8), 0.06, 10)
	K.ball(r, K.candy(K.WHITE, 0.2), Vector3(-2.0, 1.85, 0.38), Vector3(0.24, 0.26, 0.12), Vector3.ZERO, 20)
	K.ball(r, K.candy(K.NIGHT, 0.3), Vector3(-2.05, 1.86, 0.44), Vector3(0.12, 0.14, 0.06), Vector3.ZERO, 16)
	K.ball(r, K.glow(Color("FF8A2B"), 2.0), Vector3(-2.62, 1.5, 0), Vector3(0.14, 0.1, 0.2), Vector3.ZERO, 12)
	# wings and tail
	var wing := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.9, 0.2), Vector2(1.3, 0.9), Vector2(0.7, 0.6), Vector2(0.4, 0.75)]), 0.06, 4)
	K.puff(r, K.candy(Color("FF7A59"), 0.26), [wing], Vector3(-0.3, 1.75, -0.4), Vector3(0, 0, 10), 0.04, 0.0, 0.0, 60)
	K.tube(r, K.candy(Color("3FB984"), 0.26), K.spline([Vector3(1.85, 1.3, 0), Vector3(2.3, 1.5, 0), Vector3(2.55, 1.95, 0), Vector3(2.4, 2.2, 0)], 10), 0.12, 14)
	K.puff(r, K.candy(K.GOLD, 0.25), [K.fillet(PackedVector2Array([Vector2(0, -0.15), Vector2(0.25, 0), Vector2(0, 0.15), Vector2(-0.1, 0)]), 0.03, 3)], Vector3(2.4, 2.3, 0), Vector3.ZERO, 0.03, 0.0, 0.0, 40)
	for i in 4:
		K.puff(r, K.candy(K.GOLD, 0.25), [PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0, 0.22)])], Vector3(-0.5 + i * 0.55, 1.8, 0.0), Vector3.ZERO, 0.03, 0.0, 0.0, 30)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.9), R + 0.08, 0.86, K.gold(), 0.06)
	R1.cockpit(r, Vector3(-0.65, 2.05, 0.0), 0.5, K.gold())
	R1.socket(r, Vector3(0.95, 1.85, 0.0), K.candy(Color("2E8F67"), 0.3), K.gold())
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 27. Lunar Lander
static func _lander() -> Node3D:
	var r := Node3D.new()
	var foil := K.metal(Color(1.0, 0.78, 0.3), 0.35)
	K.box(r, foil, Vector3(0, 1.45, 0), Vector3(2.6, 0.9, 1.7), 0.2, Vector3.ZERO, Vector2(0.9, 0.9))
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 2.1, 0), Vector3(2.0, 0.5, 1.4), 0.18)
	for sx in [-1.0, 1.0]:
		K.tube(r, K.silver(), PackedVector3Array([Vector3(sx * 1.0, 1.15, 0.6), Vector3(sx * 1.75, 0.15, 0.8)]), 0.06, 10)
		K.lathe(r, K.silver(), PackedVector2Array([Vector2(0, 0), Vector2(0.24, 0), Vector2(0.2, 0.08), Vector2(0, 0.1)]), Vector3(sx * 1.75, 0.06, 0.8), Vector3.ZERO, 24)
	K.cyl(r, K.silver(), Vector3(0.8, 2.55, -0.4), 0.03, 0.03, 0.6, Vector3.ZERO, 12)
	var dish := K.group(r, Vector3(0.8, 2.9, -0.4), Vector3(0, 0, -30))
	K.lathe(dish, K.candy(K.WHITE, 0.25), PackedVector2Array([Vector2(0, 0), Vector2(0.3, 0.06), Vector2(0.36, 0.14), Vector2(0.32, 0.15), Vector2(0, 0.06)]), Vector3.ZERO, Vector3.ZERO, 40)
	R1.cockpit(r, Vector3(-0.55, 2.4, 0.0), 0.5, K.gold())
	R1.socket(r, Vector3(0.55, 2.4, 0.0), K.candy(K.WHITE, 0.24), K.gold(), 0.4)
	for i in 2:
		var x: float = [-0.75, 0.75][i]
		K.mark(r, "wheel%d" % i, Vector3(x, 0.55, 0.4))
		K.mark(r, "wheel%d_top" % i, Vector3(x, 0.85, 0.4))
	K.mark(r, "ground", Vector3(0, -0.05, 0.4))
	return r

# ------------------------------------------------------------------ 28. Mech Walker
static func _mech() -> Node3D:
	var r := Node3D.new()
	var steel := K.candy(Color("8A93B5"), 0.3)
	var red := K.candy(Color("E83B3B"), 0.26)
	K.box(r, steel, Vector3(0, 1.75, 0), Vector3(2.6, 1.1, 1.6), 0.3)
	K.box(r, red, Vector3(0, 1.75, 0.82), Vector3(2.2, 0.3, 0.04), 0.06)
	for sx in [-1.0, 1.0]:
		K.ball(r, K.candy(K.NIGHT, 0.4), Vector3(sx * 0.9, 1.25, 0.5), Vector3.ONE * 0.36, Vector3.ZERO, 24)
		K.box(r, steel, Vector3(sx * 0.9, 0.95, 0.5), Vector3(0.32, 0.5, 0.32), 0.08)
	for sx in [-1.0, 1.0]:
		K.box(r, red, Vector3(sx * 1.45, 2.0, 0), Vector3(0.3, 0.6, 0.9), 0.1)
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 4)], Vector3(0.0, 1.55, 0.82), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	R1.lamp(r, Vector3(-1.3, 1.9, 0.6), Vector3(-0.8, 0.1, 0.6), 0.12, Color(0.75, 0.97, 1.0), K.chrome())
	R1.cockpit(r, Vector3(-0.55, 2.45, 0.0), 0.5, K.chrome())
	R1.socket(r, Vector3(0.65, 2.32, 0.0), steel, K.gold())
	for i in 2:
		var x: float = [-0.9, 0.9][i]
		K.mark(r, "wheel%d" % i, Vector3(x, 0.45, 0.55))
		K.mark(r, "wheel%d_top" % i, Vector3(x, 0.9, 0.55))
	K.mark(r, "ground", Vector3(0, 0.0, 0.55))
	return r

# ------------------------------------------------------------------ 29. Pumpkin Coach
static func _pumpkin() -> Node3D:
	var r := Node3D.new()
	var R := 0.66
	var wx := [-1.3, 1.3]
	var orange := K.candy(Color("FF8A2B"), 0.3)
	K.ball(r, orange, Vector3(0, 1.75, 0), Vector3(3.2, 1.9, 1.9), Vector3.ZERO, 64)
	for i in 5:
		var a := -60.0 + i * 30.0
		K.torus(r, K.candy(Color("E0701A"), 0.35), Vector3(0, 1.75, 0), 0.93, 0.98, Vector3(90, a, 0), 64, 8)
	K.box(r, K.gold(), Vector3(0, 0.95, 0), Vector3(3.0, 0.14, 1.2), 0.05)
	for x in [-1.2, 1.2]:
		K.tube(r, K.gold(), K.arc_path(Vector3(x, 1.0, 0.9), 0.3, 0.0, 270.0, 20), 0.04, 8, false)
	K.box(r, K.candy(Color("2B3A66"), 0.15, 0.9), Vector3(-0.4, 1.95, 0.92), Vector3(0.6, 0.6, 0.04), 0.2)
	K.cyl(r, K.candy(Color("3FA34D"), 0.3), Vector3(0.4, 2.75, -0.3), 0.1, 0.13, 0.4, Vector3(0, 0, 15), 16)
	K.puff(r, K.candy(Color("3FA34D"), 0.3), [K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.4, 0.15), Vector2(0.5, 0.4), Vector2(0.1, 0.3)]), 0.05, 4)], Vector3(0.55, 2.85, -0.2), Vector3.ZERO, 0.03, 0.0, 0.0, 40)
	for x in wx:
		R1.well(r, Vector3(x, R, 0.82), R + 0.08, 0.95, K.gold(), 0.06)
	R1.cockpit(r, Vector3(-0.75, 2.45, 0.0), 0.48, K.gold())
	R1.socket(r, Vector3(0.75, 2.55, 0.0), K.gold(), K.candy(Color("3FA34D"), 0.3))
	R1.wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 30. Tuk-Tuk
static func _tuktuk() -> Node3D:
	var r := Node3D.new()
	var R := 0.48
	var wx := [-1.4, 1.05]
	var yellow := K.candy(Color("FFC226"), 0.24)
	var green := K.candy(Color("2EAD6B"), 0.24)
	K.box(r, green, Vector3(0.3, 1.05, 0), Vector3(2.6, 0.7, 1.6), 0.3)
	K.box(r, yellow, Vector3(-1.2, 1.15, 0), Vector3(0.7, 0.9, 0.8), 0.2, Vector3.ZERO, Vector2(0.7, 0.8))
	var canopy := K.pattern(0, Color("2EAD6B"), K.WHITE, {"dir": Vector3(1, 0, 0), "freq": 5.0, "duty": 0.5, "rough": 0.3})
	K.box(r, canopy, Vector3(0.1, 2.3, 0), Vector3(2.6, 0.18, 1.7), 0.08, Vector3.ZERO, Vector2(1.0, 1.0))
	for x in [-0.95, 1.2]:
		for z in [-0.7, 0.7]:
			K.cyl(r, K.chrome(), Vector3(x, 1.85, z), 0.04, 0.04, 0.85, Vector3.ZERO, 12)
	K.tube(r, K.chrome(), PackedVector3Array([Vector3(-1.4, R, 0.5), Vector3(-1.2, 1.4, 0.5)]), 0.05, 10)
	R1.lamp(r, Vector3(-1.5, 1.3, 0.35), Vector3(-0.8, 0.1, 0.6), 0.12, Color(1.0, 0.95, 0.7), K.chrome())
	R1.cockpit(r, Vector3(-0.45, 1.7, 0.0), 0.48, K.gold())
	R1.socket(r, Vector3(0.75, 1.45, 0.0), green, K.gold(), 0.42)
	R1.wheel_marks(r, wx, R, 0.9)
	return r
