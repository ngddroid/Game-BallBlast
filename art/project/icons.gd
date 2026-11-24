## Blobfall UI icons: glossy 3D, one consistent camera (slight turn + look-down) and the studio light.
extends RefCounted

const K = preload("res://kit.gd")
const S = preload("res://shapes.gd")
const IT = preload("res://items.gd")

const IDS := ["coin", "gem", "star", "star_empty", "heart", "chest_wood", "chest_wood_open", "chest_gold", "chest_gold_open",
	"chest_boss", "chest_boss_open", "gear", "lock", "trophy", "shop", "garage", "play", "route", "quests", "gift", "factory",
	"calendar", "lightning", "clock", "palette", "paw", "rocket", "music", "sound", "vibration", "info", "check", "close",
	"back_arrow", "plus", "trail", "target", "crown", "flame"]

static func run(lens, filt: String) -> void:
	for id in IDS:
		if filt != "" and id != filt and not (filt.ends_with("*") and id.begins_with(filt.trim_suffix("*"))):
			continue
		var n := build(id)
		await lens.shoot(n, "icons/" + id, {"yaw": -12.0, "pitch": 10.0, "px": 560, "margin": 0.03})

static func _pf(into: Node3D, m: Material, contours: Array, at := Vector3.ZERO, bevel := 0.14, wall := 0.12, dome := 0.04, scl := 1.0, rot := Vector3.ZERO) -> MeshInstance3D:
	return K.puff(into, m, contours, at, rot, bevel, wall, dome, 120, Vector3.ONE * scl)

static func _chest(r: Node3D, kind: String, open: bool) -> void:
	var body_m: Material
	var band_m: Material
	var lid_m: Material
	var glow_c := K.GOLD
	match kind:
		"wood":
			body_m = K.pattern(0, Color("B8743F"), Color("9A5A2C"), {"dir": Vector3(0, 1, 0), "freq": 3.2, "duty": 0.88, "rough": 0.45, "coat": 0.4})
			lid_m = K.pattern(0, Color("C27C45"), Color("9A5A2C"), {"dir": Vector3(1, 0, 0), "freq": 2.6, "duty": 0.9, "rough": 0.45, "coat": 0.4})
			band_m = K.metal(Color(0.72, 0.74, 0.82), 0.3)
		"gold":
			body_m = K.metal(Color(1.0, 0.76, 0.28), 0.22)
			lid_m = body_m
			band_m = K.candy(K.MAGENTA, 0.25)
		_:
			body_m = K.candy(Color("3A1C78"), 0.25)
			lid_m = body_m
			band_m = K.gold()
			glow_c = K.MAGENTA
	var w := 1.7
	var d := 1.15
	K.box(r, body_m, Vector3(0, 0.5, 0), Vector3(w, 1.0, d), 0.14)
	for x in [-0.55, 0.55]:
		K.box(r, band_m, Vector3(x, 0.5, 0), Vector3(0.18, 1.04, d + 0.04), 0.06)
	K.box(r, band_m, Vector3(0, 0.06, 0), Vector3(w + 0.04, 0.12, d + 0.04), 0.05)
	if kind == "boss":
		for x in [-0.28, 0.28]:
			K.box(r, K.glow(K.MAGENTA, 2.2), Vector3(x, 0.42, d * 0.5 + 0.01), Vector3(0.05, 0.42, 0.02), 0.02)
	var hinge := Vector3(0, 1.0, -d * 0.5)
	var lid := K.group(r, hinge, Vector3(-112 if open else 0, 0, 0))
	K.put(lid, K.rbox_mesh(Vector3(w, 0.5, d), 0.22, Vector2(1.0, 0.86)), lid_m, Vector3(0, 0.25, d * 0.5))
	for x in [-0.55, 0.55]:
		K.box(lid, band_m, Vector3(x, 0.25, d * 0.5), Vector3(0.18, 0.54, d + 0.04), 0.08, Vector3.ZERO, Vector2(1.0, 0.86))
	if kind == "boss":
		K.puff(lid, K.gold(), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 3)], Vector3(0, 0.3, d + 0.03), Vector3.ZERO, 0.03, 0.02, 0.0, 60)
	# lock plate
	var lk := K.group(r, Vector3(0, 0.86, d * 0.5 + 0.03))
	var plate_m: Material = K.gold() if kind != "gold" else K.candy(K.WHITE, 0.25)
	K.box(lk, plate_m, Vector3.ZERO, Vector3(0.36, 0.42, 0.1), 0.08)
	if kind == "gold":
		K.put(lk, K.gem_mesh(6, 0.5, 0.25, 0.3), K.candy(K.MAGENTA, 0.05, 1.0), Vector3(0, 0.0, 0.07), Vector3(-90, 0, 0), Vector3.ONE * 0.22)
	else:
		K.ball(lk, K.hole(), Vector3(0, 0.04, 0.05), Vector3(0.09, 0.09, 0.03), Vector3.ZERO, 12)
		K.box(lk, K.hole(), Vector3(0, -0.06, 0.05), Vector3(0.04, 0.12, 0.02), 0.015)
	if open:
		K.box(r, K.glow(glow_c, 1.6, glow_c.lightened(0.4)), Vector3(0, 0.98, 0), Vector3(w - 0.2, 0.04, d - 0.2), 0.02)
		K.cyl(r, K.beam(glow_c.lightened(0.3), 1.4, 0.5, -0.5), Vector3(0, 1.45, 0), 0.62, 0.85, 0.9, Vector3(180, 0, 0), 48)
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 6:
			var p := Vector3(rng.randf_range(-0.55, 0.55), 1.05 + rng.randf_range(0.0, 0.12), rng.randf_range(-0.25, 0.3))
			var c := K.group(r, p, Vector3(70 + rng.randf_range(-20, 20), rng.randf_range(0, 90), 0), Vector3.ONE * 0.42)
			c.add_child(IT.coin(0.0))
		if kind != "wood":
			K.put(r, K.gem_mesh(), K.candy(K.CYAN if kind == "gold" else K.MAGENTA, 0.05, 1.0), Vector3(0.1, 1.22, 0.2), Vector3(10, 20, 0), Vector3.ONE * 0.42)
		for i in 4:
			var a := TAU * i / 4.0 + 0.4
			K.puff(r, K.glow(Color(1, 1, 1), 2.0), [S.sparkle(0.12)], Vector3(cos(a) * 0.8, 1.7 + sin(a) * 0.3, 0.4), Vector3.ZERO, 0.01, 0.0, 0.0, 40)

static func build(id: String) -> Node3D:
	var r := Node3D.new()
	match id:
		"coin":
			var c := IT.coin(0.0)
			c.rotation_degrees = Vector3(0, 22, 0)
			r.add_child(c)
		"gem":
			r.add_child(IT.gem())
		"star":
			_pf(r, K.metal(Color(1.0, 0.78, 0.25), 0.18), [K.fillet(K.star_pts(5, 1.0, 0.5), 0.12, 6)], Vector3.ZERO, 0.22, 0.1, 0.1)
		"star_empty":
			_pf(r, K.candy(Color(0.56, 0.55, 0.66), 0.38, 0.6), [K.fillet(K.star_pts(5, 1.0, 0.5), 0.12, 6)], Vector3.ZERO, 0.22, 0.1, 0.1)
		"heart":
			r.add_child(IT.heart())
		"chest_wood":
			_chest(r, "wood", false)
		"chest_wood_open":
			_chest(r, "wood", true)
		"chest_gold":
			_chest(r, "gold", false)
		"chest_gold_open":
			_chest(r, "gold", true)
		"chest_boss":
			_chest(r, "boss", false)
		"chest_boss_open":
			_chest(r, "boss", true)
		"gear":
			_pf(r, K.anod(Color(0.72, 0.74, 0.86), 0.25), [K.gear_pts(8, 1.0, 0.74, 0.5, 6), K.reverse(K.circle_pts(0.3, 48))], Vector3.ZERO, 0.1, 0.3, 0.0)
			K.torus(r, K.anod(K.VIOLET2), Vector3(0, 0, 0.18), 0.32, 0.5, Vector3(90, 0, 0), 64, 16)
		"lock":
			K.box(r, K.gold(), Vector3(0, -0.3, 0), Vector3(1.4, 1.15, 0.6), 0.24)
			K.tube(r, K.chrome(), K.arc_path(Vector3(0, 0.28, 0), 0.44, 0.0, 180.0, 32), 0.13, 20, false)
			for sx in [-1.0, 1.0]:
				K.cyl(r, K.chrome(), Vector3(sx * 0.44, 0.2, 0), 0.13, 0.13, 0.2, Vector3.ZERO, 24)
			K.ball(r, K.hole(), Vector3(0, -0.2, 0.3), Vector3(0.2, 0.2, 0.06), Vector3.ZERO, 16)
			K.box(r, K.hole(), Vector3(0, -0.42, 0.3), Vector3(0.1, 0.3, 0.05), 0.04)
		"trophy":
			var g := K.gold()
			K.lathe(r, g, PackedVector2Array([Vector2(0.0, 0.2), Vector2(0.18, 0.2), Vector2(0.14, 0.5), Vector2(0.3, 0.75), Vector2(0.58, 1.05), Vector2(0.68, 1.55), Vector2(0.68, 1.55), Vector2(0.6, 1.55), Vector2(0.6, 1.55), Vector2(0.55, 1.1), Vector2(0.0, 0.9)]), Vector3.ZERO, Vector3.ZERO, 64)
			for sx in [-1.0, 1.0]:
				K.tube(r, g, K.spline([Vector3(sx * 0.62, 1.38, 0), Vector3(sx * 0.95, 1.35, 0), Vector3(sx * 0.9, 1.05, 0), Vector3(sx * 0.5, 0.9, 0)], 8), 0.07, 12)
			K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(0, 0.05, 0), Vector3(1.0, 0.32, 0.7), 0.1)
			K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(0, 0.27, 0), Vector3(0.6, 0.18, 0.45), 0.07)
			K.puff(r, K.candy(K.MAGENTA, 0.25), [K.fillet(K.star_pts(5, 0.24, 0.11), 0.03, 3)], Vector3(0, 1.25, 0.62), Vector3(0, 0, 0), 0.05, 0.02, 0.0, 60)
		"shop":
			var awn := K.pattern(0, K.MAGENTA, K.WHITE, {"dir": Vector3(1, 0, 0), "freq": 2.6, "rough": 0.3})
			K.box(r, K.candy(Color("FFE7C2"), 0.4), Vector3(0, 0.45, 0), Vector3(1.9, 0.9, 0.9), 0.12)
			K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(0, 0.95, 0.05), Vector3(2.0, 0.12, 1.0), 0.05)
			for sx in [-1.0, 1.0]:
				K.cyl(r, K.candy(K.WHITE, 0.3), Vector3(sx * 0.85, 1.45, -0.3), 0.06, 0.06, 1.0, Vector3.ZERO, 16)
			K.box(r, awn, Vector3(0, 2.0, 0.05), Vector3(2.2, 0.36, 1.1), 0.12, Vector3(18, 0, 0))
			for i in 8:
				K.ball(r, K.candy(K.MAGENTA if i % 2 == 0 else K.WHITE, 0.3), Vector3(-0.96 + i * 0.275, 1.78, 0.62), Vector3(0.28, 0.22, 0.12), Vector3.ZERO, 16)
			var c := K.group(r, Vector3(-0.45, 1.12, 0.1), Vector3(70, 0, 0), Vector3.ONE * 0.5)
			c.add_child(IT.coin(0.0))
			K.put(r, K.gem_mesh(), K.candy(K.CYAN, 0.05, 1.0), Vector3(0.1, 1.2, 0.1), Vector3(10, 20, 0), Vector3.ONE * 0.36)
			K.ball(r, K.candy(K.GOLD, 0.25), Vector3(0.55, 1.15, 0.1), Vector3.ONE * 0.3, Vector3.ZERO, 24)
		"garage":
			var wr := K.group(r, Vector3.ZERO, Vector3(0, 0, 45))
			_pf(wr, K.anod(Color(0.74, 0.77, 0.9), 0.25), [K.fillet(K.rect_pts(0.34, 2.0), 0.12, 5)], Vector3(0, -0.2, 0), 0.08, 0.16, 0.0)
			var jaw := PackedVector2Array()
			for i in 40:
				var a := deg_to_rad(-50.0 + 280.0 * i / 39.0)
				jaw.append(Vector2(cos(a + PI * 0.5), sin(a + PI * 0.5)) * 0.48)
			var outer := K.circle_pts(0.48, 64)
			var notch := K.fillet(PackedVector2Array([Vector2(-0.17, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.6), Vector2(-0.17, 0.6)]), 0.05, 3)
			_pf(wr, K.anod(Color(0.74, 0.77, 0.9), 0.25), [outer, K.reverse(K.circle_pts(0.18, 32))], Vector3(0, 0.95, 0), 0.08, 0.16, 0.0)
			K.box(wr, K.hole(Color(0.05, 0.03, 0.1)), Vector3(0, 1.28, 0), Vector3(0.3, 0.5, 0.5), 0.05)
			var bt := K.group(r, Vector3.ZERO, Vector3(0, 0, -45))
			K.cyl(bt, K.gold(), Vector3(0, -0.2, 0), 0.17, 0.17, 1.6, Vector3.ZERO, 24)
			for i in 9:
				K.torus(bt, K.gold(), Vector3(0, -0.9 + i * 0.13, 0), 0.15, 0.21, Vector3.ZERO, 24, 8)
			K.cyl(bt, K.gold(), Vector3(0, 0.72, 0), 0.42, 0.42, 0.3, Vector3.ZERO, 6)
			K.cyl(bt, K.gold(), Vector3(0, 0.58, 0), 0.46, 0.46, 0.06, Vector3.ZERO, 32)
		"play":
			_pf(r, K.candy(Color("2FD47A"), 0.22), [S.play()], Vector3.ZERO, 0.24, 0.12, 0.08)
		"route":
			K.ball(r, K.pattern(0, Color("8B5CF6"), Color("A78BFA"), {"dir": Vector3(0.2, 1, 0).normalized(), "freq": 3.0, "duty": 0.6, "rough": 0.3}), Vector3(0.5, 0.45, 0), Vector3.ONE * 1.3, Vector3.ZERO, 48)
			K.torus(r, K.candy(K.GOLD, 0.25), Vector3(0.5, 0.45, 0), 0.8, 0.98, Vector3(18, 0, -20), 64, 12)
			var path := [Vector3(-1.1, -0.9, 0.3), Vector3(-0.6, -0.5, 0.4), Vector3(-0.6, 0.1, 0.4), Vector3(-0.9, 0.6, 0.3)]
			var sp := K.spline(path, 6)
			for i in range(0, sp.size(), 2):
				K.ball(r, K.candy(K.WHITE, 0.3), sp[i], Vector3.ONE * 0.13, Vector3.ZERO, 12)
			K.tube(r, K.silver(), PackedVector3Array([Vector3(-0.9, 0.6, 0.3), Vector3(-0.9, 1.25, 0.3)]), 0.035, 10)
			_pf(r, K.candy(K.MAGENTA, 0.3), [K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.45, -0.14), Vector2(0, -0.3)]), 0.04, 3)], Vector3(-0.88, 1.24, 0.3), 0.03, 0.02, 0.0)
		"quests":
			var paper := K.candy(Color("FFF2D6"), 0.45, 0.4)
			K.box(r, paper, Vector3(0, 0, 0), Vector3(1.4, 1.8, 0.08), 0.04)
			for sy in [-1.0, 1.0]:
				K.capsule(r, K.candy(Color("E8C48E"), 0.4, 0.4), Vector3(0, sy * 0.95, 0.05), 0.16, 1.7, Vector3(0, 0, 90))
				for sx in [-1.0, 1.0]:
					K.ball(r, K.candy(K.CORAL, 0.3), Vector3(sx * 0.86, sy * 0.95, 0.05), Vector3.ONE * 0.2, Vector3.ZERO, 16)
			for i in 3:
				K.box(r, K.candy(Color("C9B08A"), 0.5, 0.2), Vector3(-0.15, 0.45 - i * 0.3, 0.06), Vector3(0.8, 0.07, 0.02), 0.03)
			_pf(r, K.candy(Color("2FD47A"), 0.22), [S.check()], Vector3(0.35, -0.42, 0.12), 0.08, 0.06, 0.02, 0.65)
		"gift":
			var box := K.candy(K.MAGENTA, 0.25)
			var rib := K.candy(K.GOLD, 0.25)
			K.box(r, box, Vector3(0, 0, 0), Vector3(1.6, 1.2, 1.2), 0.12)
			K.box(r, box, Vector3(0, 0.7, 0), Vector3(1.75, 0.34, 1.32), 0.1)
			K.box(r, rib, Vector3(0, 0.15, 0), Vector3(0.3, 1.56, 1.34), 0.06)
			K.box(r, rib, Vector3(0, 0.15, 0), Vector3(1.78, 1.56, 0.3), 0.06)
			for sx in [-1.0, 1.0]:
				K.torus(r, rib, Vector3(sx * 0.3, 1.05, 0.05), 0.1, 0.24, Vector3(90, 0, sx * 30), 32, 12)
			K.ball(r, rib, Vector3(0, 0.95, 0.05), Vector3.ONE * 0.26, Vector3.ZERO, 16)
		"factory":
			var wall := K.candy(Color("FFD7A8"), 0.4)
			K.box(r, wall, Vector3(0, 0.0, 0), Vector3(2.0, 1.1, 1.0), 0.1)
			for i in 3:
				var g := K.group(r, Vector3(-0.66 + i * 0.66, 0.55, 0))
				_pf(g, K.candy(K.CORAL, 0.3), [K.fillet(PackedVector2Array([Vector2(-0.33, 0), Vector2(0.33, 0), Vector2(0.33, 0.4)]), 0.05, 3)], Vector3(0, 0, 0), 0.03, 0.96, 0.0)
			K.cyl(r, K.candy(K.VIOLET2, 0.3), Vector3(0.75, 1.0, -0.2), 0.16, 0.18, 1.0, Vector3.ZERO, 24)
			for p in [Vector3(0.78, 1.65, -0.2), Vector3(0.95, 1.85, -0.2), Vector3(0.65, 1.9, -0.2)]:
				K.ball(r, K.matte(Color(0.97, 0.96, 1.0), 0.8), p, Vector3.ONE * 0.3, Vector3.ZERO, 24)
			K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(-0.55, -0.22, 0.5), Vector3(0.4, 0.62, 0.06), 0.05)
			var c := K.group(r, Vector3(0.3, 0.02, 0.55), Vector3.ZERO, Vector3.ONE * 0.62)
			c.add_child(IT.coin(0.0))
		"calendar":
			K.box(r, K.candy(K.WHITE, 0.3), Vector3(0, -0.1, 0), Vector3(1.7, 1.6, 0.3), 0.14)
			K.box(r, K.candy(Color("FF4D6A"), 0.25), Vector3(0, 0.72, 0), Vector3(1.74, 0.42, 0.34), 0.12)
			for sx in [-1.0, 1.0]:
				K.capsule(r, K.chrome(), Vector3(sx * 0.45, 0.95, 0.05), 0.07, 0.5)
			for iy in 3:
				for ix in 4:
					if iy == 1 and ix == 2:
						continue
					K.box(r, K.candy(Color(0.82, 0.8, 0.92), 0.4), Vector3(-0.54 + ix * 0.36, 0.25 - iy * 0.33, 0.17), Vector3(0.22, 0.2, 0.04), 0.05)
			K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.24, 0.11), 0.03, 3)], Vector3(0.18, -0.08, 0.2), Vector3.ZERO, 0.04, 0.02, 0.0, 60)
		"lightning":
			_pf(r, K.candy(K.GOLD, 0.2), [S.bolt()], Vector3.ZERO, 0.14, 0.12, 0.04)
		"clock":
			K.lathe(r, K.candy(K.CORAL, 0.25), K.pill_profile(0.95, 0.4, 0.14), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.cyl(r, K.candy(K.WHITE, 0.3), Vector3(0, 0, 0.2), 0.76, 0.76, 0.04, Vector3(90, 0, 0), 64)
			for i in 12:
				var a := TAU * i / 12.0
				K.ball(r, K.candy(K.VIOLET2, 0.3), Vector3(cos(a) * 0.62, sin(a) * 0.62, 0.23), Vector3.ONE * (0.09 if i % 3 == 0 else 0.05), Vector3.ZERO, 12)
			K.box(r, K.candy(K.NIGHT, 0.3), Vector3(0, 0.2, 0.25), Vector3(0.09, 0.45, 0.04), 0.03)
			K.box(r, K.candy(K.NIGHT, 0.3), Vector3(0.15, 0.0, 0.26), Vector3(0.36, 0.08, 0.04), 0.03, Vector3(0, 0, 0))
			K.ball(r, K.gold(), Vector3(0, 0, 0.28), Vector3.ONE * 0.12, Vector3.ZERO, 16)
			for sx in [-1.0, 1.0]:
				K.ball(r, K.gold(), Vector3(sx * 0.55, 0.92, -0.05), Vector3(0.45, 0.32, 0.3), Vector3(0, 0, -sx * 35), 32)
				K.capsule(r, K.candy(K.VIOLET2, 0.3), Vector3(sx * 0.5, -0.92, 0), 0.08, 0.3, Vector3(0, 0, sx * 30))
		"palette":
			var pal := PackedVector2Array()
			for i in 80:
				var a := TAU * i / 80.0
				var rr := 1.0 + 0.12 * sin(a * 2.0 + 0.6)
				pal.append(Vector2(cos(a) * rr * 1.1, sin(a) * rr * 0.85))
			_pf(r, K.candy(Color("F3D2A2"), 0.4), [pal, K.reverse(K.ellipse_pts(0.18, 0.15, 32, Vector2(0.55, -0.35)))], Vector3.ZERO, 0.08, 0.1, 0.0)
			var cols := [K.MAGENTA, K.CYAN, K.GOLD, K.MINT, K.CORAL]
			for i in 5:
				var a := deg_to_rad(150.0 - i * 48.0)
				K.ball(r, K.candy(cols[i], 0.15, 1.0), Vector3(cos(a) * 0.62 - 0.1, sin(a) * 0.45 + 0.05, 0.12), Vector3(0.36, 0.3, 0.16), Vector3.ZERO, 24)
			K.capsule(r, K.candy(K.VIOLET2, 0.3), Vector3(0.35, 0.2, 0.25), 0.07, 1.3, Vector3(0, 0, -50))
			K.ball(r, K.candy(K.MAGENTA, 0.3), Vector3(-0.12, -0.2, 0.28), Vector3(0.14, 0.24, 0.14), Vector3(0, 0, -50), 16)
		"paw":
			var pink := K.candy(K.PINK, 0.25)
			_pf(r, pink, [K.fillet(K.ellipse_pts(0.62, 0.52, 48, Vector2(0, -0.35)), 0.02, 2)], Vector3.ZERO, 0.16, 0.08, 0.06)
			for i in 4:
				var a := deg_to_rad(155.0 - i * 43.3)
				_pf(r, pink, [K.ellipse_pts(0.22, 0.27, 40, Vector2(cos(a) * 0.82, sin(a) * 0.72 + 0.05))], Vector3.ZERO, 0.1, 0.06, 0.04)
		"rocket":
			var g := K.group(r, Vector3.ZERO, Vector3(0, 0, -35))
			K.lathe(g, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0.0, -0.75), Vector2(0.32, -0.75), Vector2(0.42, -0.4), Vector2(0.45, 0.2), Vector2(0.36, 0.62), Vector2(0.2, 0.88), Vector2(0.0, 0.98)]), Vector3.ZERO, Vector3.ZERO, 64)
			K.lathe(g, K.candy(Color("FF4D6A"), 0.24), PackedVector2Array([Vector2(0.0, 0.55), Vector2(0.39, 0.55), Vector2(0.36, 0.62), Vector2(0.2, 0.88), Vector2(0.0, 0.98)]), Vector3(0, 0.005, 0), Vector3.ZERO, 64, Vector3(1.03, 1.0, 1.03))
			K.torus(g, K.chrome(), Vector3(0, 0.15, 0.4), 0.13, 0.19, Vector3(90, 0, 0), 32, 10)
			K.ball(g, K.glow(K.CYAN, 1.0, Color(0.2, 0.6, 0.8)), Vector3(0, 0.15, 0.4), Vector3(0.26, 0.26, 0.08), Vector3.ZERO, 24)
			var fin := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.42, -0.35), Vector2(0.42, 0.0), Vector2(0.0, 0.45)]), 0.08, 4)
			for i in 3:
				var a := TAU * i / 3.0 + PI * 0.5
				var f := K.group(g, Vector3(cos(a) * 0.36, -0.45, sin(a) * 0.36), Vector3(0, -rad_to_deg(a), 0))
				K.puff(f, K.candy(Color("FF4D6A"), 0.25), [fin], Vector3.ZERO, Vector3.ZERO, 0.04, 0.04, 0.0, 60)
			K.ball(g, K.glow(K.GOLD, 2.6), Vector3(0, -0.95, 0), Vector3(0.42, 0.6, 0.42), Vector3.ZERO, 24)
			K.ball(g, K.glow(Color(1, 0.95, 0.8), 2.6), Vector3(0, -0.88, 0), Vector3(0.22, 0.32, 0.22), Vector3.ZERO, 16)
		"music":
			var m := K.candy(K.MAGENTA, 0.24)
			for sx in [-1.0, 1.0]:
				_pf(r, m, [K.ellipse_pts(0.32, 0.24, 40)], Vector3(sx * 0.5 - 0.15, -0.72 + (0.2 if sx > 0 else 0.0), 0), 0.1, 0.08, 0.04, 1.0, Vector3(0, 0, 22))
				K.box(r, m, Vector3(sx * 0.5 + 0.12, 0.12 + (0.1 if sx > 0 else 0.0), 0), Vector3(0.12, 1.55, 0.18), 0.05)
			K.box(r, m, Vector3(0.12, 0.98, 0), Vector3(1.12, 0.28, 0.2), 0.08, Vector3(0, 0, 10))
		"sound":
			var spk := K.fillet(PackedVector2Array([Vector2(-0.95, -0.32), Vector2(-0.5, -0.32), Vector2(0.05, -0.8), Vector2(0.05, 0.8), Vector2(-0.5, 0.32), Vector2(-0.95, 0.32)]), 0.08, 4)
			_pf(r, K.candy(K.VIOLET2, 0.25), [spk], Vector3(-0.15, 0, 0), 0.12, 0.14, 0.0)
			for i in 2:
				_pf(r, K.candy(K.CYAN, 0.25), [K.stroke_pts(K.arc_line(Vector2(0.0, 0.0), 0.42 + i * 0.36, -45.0, 45.0, 20), 0.17)], Vector3(0.05, 0, 0), 0.07, 0.06, 0.0)
		"vibration":
			K.box(r, K.candy(K.VIOLET2, 0.25), Vector3(0, 0, 0), Vector3(0.95, 1.7, 0.18), 0.16)
			K.box(r, K.glow(K.CYAN, 0.9, Color(0.2, 0.55, 0.75)), Vector3(0, 0.05, 0.09), Vector3(0.75, 1.3, 0.04), 0.08)
			K.ball(r, K.candy(K.WHITE, 0.3), Vector3(0, -0.72, 0.1), Vector3(0.12, 0.12, 0.04), Vector3.ZERO, 12)
			for sx in [-1.0, 1.0]:
				for i in 2:
					var zig := PackedVector2Array()
					for k in 5:
						zig.append(Vector2(sx * (0.72 + i * 0.28) + (0.06 if k % 2 == 0 else -0.06), -0.5 + k * 0.25))
					_pf(r, K.candy(K.MAGENTA, 0.25), [K.stroke_pts(zig, 0.1)], Vector3.ZERO, 0.04, 0.04, 0.0)
		"info":
			K.lathe(r, K.candy(Color("2F8CFF"), 0.25), K.pill_profile(1.0, 0.32, 0.14), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.ball(r, K.candy(K.WHITE, 0.25), Vector3(0, 0.45, 0.17), Vector3(0.3, 0.3, 0.14), Vector3.ZERO, 24)
			K.box(r, K.candy(K.WHITE, 0.25), Vector3(0, -0.2, 0.17), Vector3(0.26, 0.78, 0.14), 0.07)
		"check":
			_pf(r, K.candy(Color("2FD47A"), 0.22), [S.check()], Vector3.ZERO, 0.15, 0.12, 0.03)
		"close":
			_pf(r, K.candy(Color("FF4D6A"), 0.22), [S.cross(0.95, 0.24)], Vector3.ZERO, 0.15, 0.12, 0.03)
		"back_arrow":
			_pf(r, K.candy(K.CYAN, 0.22), [S.arrow_left()], Vector3.ZERO, 0.15, 0.12, 0.03)
		"plus":
			_pf(r, K.candy(Color("2FD47A"), 0.22), [S.plus(0.95, 0.27)], Vector3.ZERO, 0.15, 0.12, 0.03)
		"trail":
			var path := K.spline([Vector3(0.55, 0.55, 0), Vector3(0.0, 0.1, 0), Vector3(-0.55, -0.25, 0), Vector3(-1.05, -0.45, 0)], 10)
			var radii := PackedFloat32Array()
			for i in path.size():
				radii.append(lerpf(0.34, 0.03, float(i) / (path.size() - 1)))
			K.tube(r, K.glow(K.CYAN, 1.8, Color(0.4, 0.9, 1.0)), path, radii, 20)
			var radii2 := PackedFloat32Array()
			for i in path.size():
				radii2.append(lerpf(0.2, 0.0, float(i) / (path.size() - 1)))
			K.tube(r, K.glow(Color(1, 1, 1), 2.0), path, radii2, 16)
			K.ball(r, K.glow(Color(0.85, 1.0, 1.0), 2.4), Vector3(0.6, 0.6, 0.05), Vector3.ONE * 0.74, Vector3.ZERO, 40)
			for p in [Vector3(-0.3, 0.35, 0.1), Vector3(0.2, -0.3, 0.1), Vector3(-0.8, 0.0, 0.1)]:
				K.puff(r, K.glow(K.GOLD, 2.2), [S.sparkle(0.12)], p, Vector3.ZERO, 0.01, 0.0, 0.0, 40)
		"target":
			var cols := [Color("FF4D6A"), K.WHITE, Color("FF4D6A"), K.WHITE, Color("FF4D6A")]
			for i in 5:
				var rad := 1.0 - i * 0.2
				K.lathe(r, K.candy(cols[i], 0.25), K.pill_profile(rad, 0.2 + i * 0.04, 0.06), Vector3(0, 0, i * 0.02), Vector3(90, 0, 0), 64)
			var dart := K.group(r, Vector3(0.05, 0.05, 0.3), Vector3(-30, 35, 0))
			K.cyl(dart, K.candy(K.VIOLET2, 0.3), Vector3(0, 0, 0.5), 0.05, 0.05, 1.0, Vector3(90, 0, 0), 16)
			K.lathe(dart, K.chrome(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.08, 0.1), Vector2(0.06, 0.25), Vector2(0.0, 0.25)]), Vector3(0, 0, 0), Vector3(-90, 0, 0), 16)
			for k in 3:
				var f := K.group(dart, Vector3(0, 0, 0.95), Vector3(0, 0, k * 120.0))
				K.puff(f, K.candy(K.GOLD, 0.3), [K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.22, 0.12), Vector2(0.22, -0.2), Vector2(0, -0.3)]), 0.04, 3)], Vector3.ZERO, Vector3(0, 90, 0), 0.02, 0.02, 0.0, 40)
		"crown":
			var gold := K.gold()
			var shape := K.fillet(PackedVector2Array([Vector2(-0.82, -0.55), Vector2(0.82, -0.55), Vector2(0.98, 0.48), Vector2(0.46, 0.0), Vector2(0.0, 0.7), Vector2(-0.46, 0.0), Vector2(-0.98, 0.48)]), 0.07, 5)
			K.ball(r, K.candy(Color("C2185B"), 0.45, 0.4), Vector3(0, 0.0, -0.22), Vector3(1.5, 1.0, 0.4), Vector3.ZERO, 48)
			_pf(r, gold, [shape], Vector3.ZERO, 0.1, 0.22, 0.03)
			K.box(r, K.metal(Color(1.0, 0.86, 0.45), 0.2), Vector3(0, -0.42, 0.14), Vector3(1.68, 0.24, 0.2), 0.09)
			for q in [Vector2(-0.93, 0.45), Vector2(0.0, 0.66), Vector2(0.93, 0.45)]:
				K.ball(r, gold, Vector3(q.x, q.y, 0.08), Vector3.ONE * 0.26, Vector3.ZERO, 24)
			var gcols := [K.CYAN, Color("FF2E4D"), K.MINT]
			for i in 3:
				K.put(r, K.gem_mesh(6, 0.5, 0.25, 0.3), K.candy(gcols[i], 0.05, 1.0), Vector3(-0.5 + i * 0.5, -0.12 + (0.06 if i == 1 else 0.0), 0.2), Vector3(-90, 0, 0), Vector3.ONE * (0.3 if i == 1 else 0.24))
		"flame":
			for sx in [-1.0, 1.0]:
				_pf(r, K.glow(Color("FF4A2E"), 0.45, Color("FF5A2A")), [K.xform(S.flame(), Vector2(0.55, 0.62), sx * -24.0)], Vector3(sx * 0.42, -0.32, -0.12), 0.12, 0.06, 0.04)
			_pf(r, K.glow(Color("FF7A1F"), 0.5, Color("FF7020")), [S.flame()], Vector3.ZERO, 0.2, 0.1, 0.06)
			_pf(r, K.glow(Color("FFC93C"), 0.9, Color("FFC234")), [K.xform(S.flame(), Vector2(0.6, 0.62))], Vector3(0.02, -0.2, 0.14), 0.12, 0.06, 0.04)
			_pf(r, K.glow(Color(1, 1, 0.85), 1.6, Color(1, 1, 0.9)), [K.xform(S.flame(), Vector2(0.28, 0.3))], Vector3(0.03, -0.38, 0.24), 0.06, 0.04, 0.02)
	return r
