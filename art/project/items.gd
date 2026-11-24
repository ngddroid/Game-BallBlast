## Blobfall items: pickups (coin, spinning coin strip, gem, heart, power-up capsules),
## Gloob gear (ref radius 128 px) and boss accessories (ref radius 256 px).
## Gear/boss are modelled around a reference Gloob sphere of radius 1 centred at the origin (not rendered);
## anchors: center (Gloob centre), attach (point on the outline).
extends RefCounted

const K = preload("res://kit.gd")
const S = preload("res://shapes.gd")

const CAPS := ["pu_rapid", "pu_spread", "pu_freeze", "pu_shield", "pu_magnet", "pu_bomb"]
const GEAR := ["crown_small", "fuse", "coil", "horseshoe_hat", "plus_badge", "fins", "ice_cap", "shield_plate"]
const BOSS := ["king_crown", "magma_horns", "frost_crown", "mecha_helmet", "twin_band_a", "twin_band_b", "hive_tiara", "hive_wings", "void_horns", "nebula_halo"]

static func run_pickups(lens, filt: String) -> void:
	if filt == "" or filt == "coin":
		await lens.shoot(coin(0.0), "pickups/coin", {"px": 400, "margin": 0.03})
		for i in 8:
			await lens.shoot(coin(i * 22.5), "pickups/coin_f%d" % i, {"span": Vector2(1.16, 1.16), "focus": Vector3.ZERO, "ppu": 300.0})
	if filt == "" or filt == "gem":
		await lens.shoot(gem(), "pickups/gem", {"px": 400, "pitch": 24.0, "margin": 0.03})
	if filt == "" or filt == "heart":
		await lens.shoot(heart(), "pickups/heart", {"px": 400, "margin": 0.03})
	for c in CAPS:
		if filt == "" or filt == c or filt == "pu":
			await lens.shoot(capsule(c), "pickups/" + c, {"px": 460, "pitch": 6.0, "margin": 0.03})

static func run_gear(lens, filt: String) -> void:
	for g in GEAR:
		if filt == "" or filt == g:
			await lens.shoot(gear(g), "gear/" + g, {"ppu": 256.0, "pitch": 6.0, "margin": 0.03})

static func run_boss(lens, filt: String) -> void:
	for b in BOSS:
		if filt == "" or filt == b:
			await lens.shoot(boss(b), "boss/" + b, {"ppu": 512.0, "pitch": 6.0, "margin": 0.03})

# ------------------------------------------------------------------ pickups
static func coin(yaw: float) -> Node3D:
	var root := Node3D.new()
	var c := K.group(root, Vector3.ZERO, Vector3(0, yaw, 0))
	var g := K.metal(Color(1.0, 0.78, 0.25), 0.2)
	var prof := PackedVector2Array([Vector2(0, -0.04), Vector2(0.38, -0.04), Vector2(0.41, -0.065), Vector2(0.46, -0.075), Vector2(0.5, -0.045), Vector2(0.5, 0.045), Vector2(0.46, 0.075), Vector2(0.41, 0.065), Vector2(0.38, 0.04), Vector2(0, 0.04)])
	K.lathe(c, g, prof, Vector3.ZERO, Vector3(90, 0, 0), 96)
	var star := [K.fillet(K.star_pts(5, 0.28, 0.13), 0.035, 4)]
	K.puff(c, K.metal(Color(1.0, 0.86, 0.38), 0.16), star, Vector3(0, 0.01, 0.04), Vector3.ZERO, 0.045, 0.0, 0.01, 90)
	K.puff(c, K.metal(Color(1.0, 0.86, 0.38), 0.16), star, Vector3(0, 0.01, -0.04), Vector3(0, 180, 0), 0.045, 0.0, 0.01, 90)
	K.torus(c, K.metal(Color(1.0, 0.86, 0.4), 0.2), Vector3(0, 0, 0.045), 0.355, 0.375, Vector3(90, 0, 0), 64, 8)
	K.torus(c, K.metal(Color(1.0, 0.86, 0.4), 0.2), Vector3(0, 0, -0.045), 0.355, 0.375, Vector3(90, 0, 0), 64, 8)
	K.mark(root, "center", Vector3.ZERO)
	return root

static func gem() -> Node3D:
	var r := Node3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("FF2E9A")
	m.roughness = 0.04
	m.metallic_specular = 1.0
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.emission_enabled = true
	m.emission = Color("E0157F")
	m.emission_energy_multiplier = 0.35
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.3
	K.put(r, K.gem_mesh(8, 0.56, 0.24, 0.6), m, Vector3.ZERO, Vector3(0, 11, 0), Vector3.ONE * 1.0)
	return r

static func heart() -> Node3D:
	var r := Node3D.new()
	K.puff(r, K.candy(Color("FF3B5C"), 0.2, 1.0), [K.heart_pts(140)], Vector3.ZERO, Vector3(0, 0, 0), 0.32, 0.0, 0.1, 120)
	K.ball(r, K.glow(Color(1, 1, 1), 0.8), Vector3(-0.42, 0.32, 0.38), Vector3(0.16, 0.1, 0.05), Vector3(0, 0, 35), 16)
	return r

## Glass power-up capsule: coloured end caps, clear middle, glowing icon inside.
static func capsule(id: String) -> Node3D:
	var r := Node3D.new()
	var col: Color = {"pu_rapid": K.GOLD, "pu_spread": K.MAGENTA, "pu_freeze": K.CYAN, "pu_shield": K.MINT, "pu_magnet": K.CORAL, "pu_bomb": K.VIOLET2}[id]
	var cap := K.anod(col, 0.25)
	var L := 0.62
	for sx in [-1.0, 1.0]:
		var g := K.group(r, Vector3(sx * L, 0, 0), Vector3(0, 0, -90 * sx))
		var q := PackedVector2Array([Vector2(0, -0.12), Vector2(0.5, -0.12)])
		for i in 13:
			var a := PI * 0.5 * i / 12.0
			q.append(Vector2(cos(a) * 0.5, sin(a) * 0.5))
		K.lathe(g, cap, q, Vector3.ZERO, Vector3.ZERO, 64)
		K.torus(r, K.chrome(), Vector3(sx * (L - 0.12), 0, 0), 0.48, 0.54, Vector3(0, 0, 90), 64, 12)
	K.cyl(r, K.glass(col.lerp(Color.WHITE, 0.55), 0.07, 0.5), Vector3.ZERO, 0.49, 0.49, L * 2.0 - 0.2, Vector3(0, 0, 90), 64)
	# inner glow core
	K.ball(r, K.candy(col.darkened(0.5), 0.3, 0.6), Vector3(0, 0, -0.3), Vector3(0.74, 0.74, 0.05), Vector3.ZERO, 32)
	var ic := K.group(r, Vector3(0, 0, 0.02), Vector3.ZERO, Vector3.ONE * 0.41)
	var bright := K.glow(col.lerp(Color.WHITE, 0.55), 1.3, Color.WHITE)
	match id:
		"pu_rapid":
			for dy in [-0.3, 0.32]:
				K.puff(ic, bright, [K.stroke_pts(PackedVector2Array([Vector2(-0.62, -0.3 + dy), Vector2(0.0, 0.28 + dy), Vector2(0.62, -0.3 + dy)]), 0.3)], Vector3.ZERO, Vector3.ZERO, 0.1, 0.0, 0.0, 80)
		"pu_spread":
			for a in [-34.0, 0.0, 34.0]:
				var d := Vector2.from_angle(deg_to_rad(90.0 + a))
				var o := Vector2(0, -0.95)
				K.puff(ic, bright, [K.stroke_pts(PackedVector2Array([o + d * 0.55, o + d * 1.45]), 0.24)], Vector3.ZERO, Vector3.ZERO, 0.08, 0.0, 0.0, 80)
				K.ball(ic, bright, Vector3(o.x + d.x * 1.68, o.y + d.y * 1.68, 0), Vector3.ONE * 0.4, Vector3.ZERO, 16)
		"pu_freeze":
			S.snowflake(ic, bright, 0.95, 0.16)
		"pu_shield":
			K.puff(ic, bright, [S.shield()], Vector3.ZERO, Vector3.ZERO, 0.16, 0.0, 0.06, 90)
			K.puff(ic, K.anod(col, 0.3), [K.fillet(K.star_pts(5, 0.36, 0.16), 0.04, 3)], Vector3(0, 0.05, 0.2), Vector3.ZERO, 0.05, 0.0, 0.0, 60)
		"pu_magnet":
			S.magnet(ic, K.candy(Color("FF2E4D"), 0.2, 1.0), K.glow(Color(1, 1, 1), 1.0), 1.15)
		_:
			K.ball(ic, K.candy(K.NIGHT, 0.2, 1.0), Vector3(0, -0.15, 0), Vector3.ONE * 1.35, Vector3.ZERO, 40)
			K.cyl(ic, K.silver(), Vector3(0.3, 0.55, 0), 0.16, 0.2, 0.22, Vector3(0, 0, -30), 24)
			K.tube(ic, K.candy(Color("C9A27A"), 0.6), K.spline([Vector3(0.4, 0.66, 0), Vector3(0.55, 0.9, 0.05), Vector3(0.75, 0.95, 0.1)], 6), 0.05, 8)
			K.puff(ic, K.glow(K.GOLD, 3.0), [K.star_pts(8, 0.26, 0.1)], Vector3(0.8, 0.98, 0.12), Vector3.ZERO, 0.03, 0.0, 0.0, 50)
			K.ball(ic, K.glow(Color(1, 1, 1), 1.0), Vector3(-0.3, 0.15, 0.55), Vector3(0.24, 0.16, 0.08), Vector3(0, 0, 30), 16)
	return r

# ------------------------------------------------------------------ Gloob gear (ref sphere radius 1 = 128 px)
static func _ref(r: Node3D, angle_deg: float, attach: Vector3) -> void:
	K.mark(r, "center", Vector3.ZERO)
	K.mark(r, "attach", attach)
	r.set_meta("angle", angle_deg)

static func gear(id: String) -> Node3D:
	var r := Node3D.new()
	match id:
		"crown_small":
			var c := K.group(r, Vector3(0, 0.9, 0), Vector3(-8, 0, -6))
			_crown(c, 0.38, 0.22, 5, 0.28, K.gold(), [K.MAGENTA, K.CYAN, K.MINT])
			_ref(r, 90.0, Vector3(0, 0.93, 0))
		"fuse":
			var c := K.group(r, Vector3(0, 0.96, 0))
			K.lathe(c, K.candy(K.NIGHT, 0.25, 1.0), K.pill_profile(0.24, 0.24, 0.07), Vector3(0, 0.06, 0), Vector3.ZERO, 48)
			K.torus(c, K.gold(), Vector3(0, 0.17, 0), 0.2, 0.27, Vector3.ZERO, 48, 10)
			K.tube(c, K.candy(Color("D9A066"), 0.6), K.spline([Vector3(0, 0.15, 0), Vector3(0.04, 0.38, 0), Vector3(0.2, 0.56, 0.02), Vector3(0.36, 0.6, 0.04)], 8), 0.05, 10)
			K.puff(c, K.glow(K.GOLD, 3.0), [K.star_pts(8, 0.2, 0.07)], Vector3(0.4, 0.62, 0.06), Vector3.ZERO, 0.02, 0.0, 0.0, 60)
			K.ball(c, K.glow(Color(1, 0.95, 0.7), 3.0), Vector3(0.4, 0.62, 0.08), Vector3.ONE * 0.11, Vector3.ZERO, 16)
			for q in [Vector3(0.56, 0.74, 0.05), Vector3(0.6, 0.5, 0.05), Vector3(0.3, 0.8, 0.05)]:
				K.ball(c, K.glow(K.CORAL, 3.0), q, Vector3.ONE * 0.05, Vector3.ZERO, 12)
			_ref(r, 90.0, Vector3(0, 0.97, 0))
		"coil":
			var c := K.group(r, Vector3(0, 0.95, 0))
			K.lathe(c, K.silver(), K.pill_profile(0.16, 0.12, 0.04), Vector3(0, 0.04, 0), Vector3.ZERO, 32)
			K.tube(c, K.gold(), K.helix_path(0.1, 0.62, 6.0, 140, Vector3(0, 0.08, 0)), 0.035, 10, false)
			K.ball(c, K.glow(K.MAGENTA, 2.4), Vector3(0, 0.82, 0), Vector3.ONE * 0.26, Vector3.ZERO, 32)
			K.ball(c, K.glow(Color(1, 1, 1), 1.2), Vector3(-0.05, 0.87, 0.1), Vector3.ONE * 0.07, Vector3.ZERO, 12)
			_ref(r, 90.0, Vector3(0, 0.97, 0))
		"horseshoe_hat":
			var c := K.group(r, Vector3(0, 0.88, 0), Vector3(0, 0, -4))
			S.magnet(c, K.candy(Color("FF3B4F"), 0.22, 1.0), K.chrome(), 0.62, true)
			_ref(r, 90.0, Vector3(0, 0.96, 0))
		"plus_badge":
			var at := Vector3(cos(deg_to_rad(52.0)), sin(deg_to_rad(52.0)), 0.0) * 0.98
			var c := K.group(r, at + Vector3(0, 0, 0.2), Vector3(0, 0, -20))
			K.lathe(c, K.gold(), K.pill_profile(0.34, 0.1, 0.04), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.lathe(c, K.candy(K.WHITE, 0.25), K.pill_profile(0.29, 0.12, 0.05), Vector3(0, 0, 0.02), Vector3(90, 0, 0), 64)
			K.puff(c, K.candy(Color("2FD47A"), 0.25), [S.plus(0.2, 0.075)], Vector3(0, 0, 0.08), Vector3.ZERO, 0.05, 0.0, 0.0, 80)
			_ref(r, 52.0, at)
		"fins":
			var fin := K.fillet(PackedVector2Array([Vector2(0, -0.32), Vector2(0, 0.32), Vector2(0.38, 0.5), Vector2(0.72, 0.62), Vector2(0.56, 0.12), Vector2(0.62, -0.3), Vector2(0.3, -0.36)]), 0.1, 6)
			for sx in [-1.0, 1.0]:
				var g := K.group(r, Vector3(sx * 0.86, 0.0, -0.1), Vector3(0, 0, 0), Vector3(sx, 1, 1) * 0.85)
				K.puff(g, K.candy(K.CYAN, 0.25), [fin], Vector3.ZERO, Vector3.ZERO, 0.08, 0.04, 0.0, 80)
				K.puff(g, K.candy(Color("1FB5E0"), 0.25), [K.stroke_pts(PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.45, 0.25)]), 0.06)], Vector3(0, 0, 0.1), Vector3.ZERO, 0.02, 0.0, 0.0, 60)
			_ref(r, 0.0, Vector3(0.98, 0.05, 0))
		"ice_cap":
			var c := K.group(r, Vector3(0, 0.0, 0))
			var ice := K.ice()
			K.lathe(c, ice, PackedVector2Array([Vector2(0.0, 1.12), Vector2(0.3, 1.1), Vector2(0.56, 1.0), Vector2(0.74, 0.84), Vector2(0.8, 0.72), Vector2(0.74, 0.66), Vector2(0.0, 0.66)]), Vector3.ZERO, Vector3.ZERO, 64)
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			for i in 9:
				var a := deg_to_rad(-60.0 + i * 15.0) - PI * 0.5
				var p := Vector3(cos(a + PI * 0.5) * 0.74 * 1.0, 0.7, 0.0)
				var x := -0.66 + i * 0.165
				var len := rng.randf_range(0.14, 0.3) * (1.0 - absf(x) * 0.4)
				K.lathe(c, ice, PackedVector2Array([Vector2(0.0, -len), Vector2(0.05, -len * 0.6), Vector2(0.06, 0.0), Vector2(0.0, 0.02)]), Vector3(x, 0.74 - absf(x) * 0.12, sqrt(maxf(0.0, 0.62 - x * x)) * 0.9), Vector3.ZERO, 16)
			K.ball(c, K.glow(Color(1, 1, 1), 1.0), Vector3(-0.3, 1.02, 0.3), Vector3(0.16, 0.08, 0.06), Vector3(0, 0, 25), 16)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
		_:
			# one curved armour plate hugging the top of the outline (rotate around gloob_center to place more)
			var c := K.group(r)
			var steel := K.anod(Color(0.62, 0.66, 0.8), 0.25)
			var arc := PackedVector2Array()
			var inner := PackedVector2Array()
			for i in 25:
				var a := deg_to_rad(62.0 + 56.0 * i / 24.0)
				arc.append(Vector2(cos(a), sin(a)) * 1.12)
				inner.append(Vector2(cos(a), sin(a)) * 0.9)
			inner.reverse()
			var plate := PackedVector2Array()
			plate.append_array(arc)
			plate.append_array(inner)
			K.puff(c, steel, [K.fillet(plate, 0.06, 4)], Vector3(0, 0, 0.1), Vector3.ZERO, 0.07, 0.06, 0.02, 120)
			for a in [72.0, 90.0, 108.0]:
				var d := Vector2.from_angle(deg_to_rad(a)) * 1.01
				K.ball(c, K.gold(), Vector3(d.x, d.y, 0.2), Vector3(0.07, 0.07, 0.05), Vector3.ZERO, 16)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
	return r

## Crown: band of radius rad, height h, n points of height ph.
static func _crown(c: Node3D, rad: float, h: float, n: int, ph: float, gold: Material, gems: Array) -> void:
	K.lathe(c, gold, PackedVector2Array([Vector2(rad * 0.94, 0.0), Vector2(rad, 0.0), Vector2(rad * 1.04, h * 0.2), Vector2(rad * 1.04, h * 0.8), Vector2(rad * 1.08, h), Vector2(rad * 1.08, h), Vector2(rad * 0.94, h), Vector2(rad * 0.94, 0.0)]), Vector3.ZERO, Vector3.ZERO, 64)
	for i in n:
		var a := PI * 0.5 + TAU * i / n
		var d := Vector3(cos(a), 0, sin(a))
		var pt := K.fillet(PackedVector2Array([Vector2(-ph * 0.42, 0), Vector2(ph * 0.42, 0), Vector2(0, ph)]), ph * 0.08, 4)
		var g := K.group(c, d * rad * 1.02 + Vector3(0, h * 0.85, 0))
		g.basis = Basis.looking_at(-d, Vector3.UP)
		K.puff(g, gold, [pt], Vector3.ZERO, Vector3.ZERO, ph * 0.08, ph * 0.06, 0.0, 60)
		K.ball(g, gold, Vector3(0, ph * 1.02, 0), Vector3.ONE * ph * 0.3, Vector3.ZERO, 16)
		var gm: Color = gems[i % gems.size()]
		var g2 := K.group(c, d * rad * 1.07 + Vector3(0, h * 0.5, 0))
		g2.basis = Basis.looking_at(-d, Vector3.UP)
		K.put(g2, K.gem_mesh(6, 0.5, 0.25, 0.3), K.candy(gm, 0.05, 1.0), Vector3.ZERO, Vector3(-90, 0, 0), Vector3.ONE * h * 0.55)

# ------------------------------------------------------------------ boss accessories (ref radius 1 = 256 px)
static func boss(id: String) -> Node3D:
	var r := Node3D.new()
	match id:
		"king_crown":
			var c := K.group(r, Vector3(0, 0.82, 0), Vector3(-10, 0, 0))
			K.ball(c, K.candy(Color("C2185B"), 0.5, 0.3), Vector3(0, 0.22, 0), Vector3(0.95, 0.62, 0.95), Vector3.ZERO, 48)
			_crown(c, 0.52, 0.28, 5, 0.34, K.gold(), [Color("FF2E4D"), K.CYAN, K.MINT, K.MAGENTA, K.GOLD])
			K.lathe(c, K.candy(Color(0.98, 0.97, 1.0), 0.6, 0.2), K.pill_profile(0.6, 0.12, 0.06), Vector3(0, 0.0, 0), Vector3.ZERO, 64)
			for i in 10:
				var a := TAU * i / 10.0
				K.ball(c, K.candy(Color(0.1, 0.06, 0.15), 0.4), Vector3(cos(a) * 0.6, 0.0, sin(a) * 0.6), Vector3(0.05, 0.07, 0.04), Vector3.ZERO, 8)
			K.ball(c, K.gold(), Vector3(0, 0.6, 0), Vector3.ONE * 0.16, Vector3.ZERO, 24)
			K.puff(c, K.gold(), [S.plus(0.22, 0.07)], Vector3(0, 0.74, 0), Vector3.ZERO, 0.03, 0.04, 0.0, 60)
			_ref(r, 90.0, Vector3(0, 0.88, 0))
		"magma_horns":
			var m := K.lava()
			for sx in [-1.0, 1.0]:
				var base := Vector3(sx * 0.4, 0.88, 0.1)
				var pts := [base, base + Vector3(sx * 0.18, 0.14, 0.0), base + Vector3(sx * 0.26, 0.4, 0.0), base + Vector3(sx * 0.18, 0.64, 0.0), base + Vector3(sx * 0.04, 0.76, 0.0)]
				var path := K.spline(pts, 10)
				var radii := PackedFloat32Array()
				for i in path.size():
					radii.append(lerpf(0.17, 0.02, pow(float(i) / (path.size() - 1), 0.9)))
				K.tube(r, m, path, radii, 24)
				K.lathe(r, K.candy(Color(0.15, 0.08, 0.2), 0.3), K.pill_profile(0.2, 0.1, 0.04), base + Vector3(0, -0.02, 0), Vector3(0, 0, -sx * 24), 32)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
		"frost_crown":
			var c := K.group(r, Vector3(0, 0.84, 0), Vector3(-10, 0, 0))
			var ice := K.ice()
			K.lathe(c, K.metal(Color(0.85, 0.92, 1.0), 0.2), PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.54, 0.02), Vector2(0.55, 0.12), Vector2(0.52, 0.15), Vector2(0.5, 0.15)]), Vector3.ZERO, Vector3.ZERO, 64)
			for i in 11:
				var a := PI * 0.5 + TAU * i / 11.0
				var hgt: float = [0.62, 0.3, 0.45, 0.28, 0.4, 0.26, 0.4, 0.28, 0.45, 0.3, 0.5][i]
				var d := Vector3(cos(a), 0, sin(a))
				K.lathe(c, ice, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.08, hgt * 0.4), Vector2(0.0, hgt)]), d * 0.5 + Vector3(0, 0.12, 0), Vector3(-d.z * 8, 0, d.x * 8), 6)
			K.put(c, K.gem_mesh(6, 0.5, 0.3, 0.4), K.candy(K.CYAN, 0.05, 1.0), Vector3(0, 0.1, 0.55), Vector3(-90, 0, 0), Vector3.ONE * 0.16)
			_ref(r, 90.0, Vector3(0, 0.9, 0))
		"mecha_helmet":
			var c := K.group(r)
			var steel := K.metal(Color(0.8, 0.82, 0.92), 0.22)
			var paint := K.candy(K.VIOLET2, 0.25)
			var lat0 := 50.0
			var prof := PackedVector2Array()
			for i in 17:
				var a := deg_to_rad(lat0 + (90.0 - lat0) * i / 16.0)
				prof.append(Vector2(cos(a), sin(a)) * 1.07)
			K.lathe(c, paint, prof, Vector3.ZERO, Vector3.ZERO, 72)
			var ry := sin(deg_to_rad(lat0)) * 1.07
			var rr := cos(deg_to_rad(lat0)) * 1.07
			K.torus(c, steel, Vector3(0, ry, 0), rr - 0.06, rr + 0.05, Vector3.ZERO, 72, 14)
			# visor band with a glowing slit
			var v := PackedVector3Array()
			var v2 := PackedVector3Array()
			for i in 21:
				var a := deg_to_rad(-60.0 + 120.0 * i / 20.0)
				v.append(Vector3(sin(a) * rr * 1.02, ry + 0.1, cos(a) * rr * 1.02))
				if i > 2 and i < 18:
					v2.append(Vector3(sin(a) * rr * 1.1, ry + 0.1, cos(a) * rr * 1.1))
			K.tube(c, K.candy(K.NIGHT, 0.1, 1.0), v, 0.085, 16)
			K.tube(c, K.glow(Color(1.0, 0.3, 0.45), 2.6), v2, 0.03, 10)
			# crest fin, antenna and ear bolts
			var fin := K.fillet(PackedVector2Array([Vector2(-0.32, 0), Vector2(0.32, 0), Vector2(0.1, 0.3), Vector2(-0.18, 0.28)]), 0.08, 4)
			K.puff(c, steel, [fin], Vector3(0, 1.02, 0), Vector3(0, 90, 0), 0.05, 0.03, 0.0, 60)
			K.tube(c, steel, PackedVector3Array([Vector3(0.42, 0.95, 0.1), Vector3(0.52, 1.35, 0.1)]), 0.025, 10)
			K.ball(c, K.glow(K.CYAN, 2.4), Vector3(0.52, 1.38, 0.1), Vector3.ONE * 0.1, Vector3.ZERO, 16)
			for sx in [-1.0, 1.0]:
				var e := K.group(c, Vector3(sx * rr * 0.9, ry + 0.1, 0.0), Vector3(0, 0, 90 - sx * 40))
				K.lathe(e, K.gold(), K.pill_profile(0.13, 0.1, 0.035), Vector3.ZERO, Vector3.ZERO, 32)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
		"twin_band_a", "twin_band_b":
			var col := K.MAGENTA if id == "twin_band_a" else K.CYAN
			var m := K.candy(col, 0.3)
			var lat := 0.76
			var rad := sqrt(1.0 - lat * lat) * 1.04
			var path := PackedVector3Array()
			for i in 41:
				var a := deg_to_rad(-100.0 + 200.0 * i / 40.0)
				path.append(Vector3(sin(a) * rad, lat - cos(a) * 0.08, cos(a) * rad))
			K.tube(r, m, path, 0.075, 18, false)
			K.tube(r, K.candy(K.WHITE, 0.3), path, 0.03, 10, false)
			# bow on top-right
			var b := K.group(r, Vector3(0.42 if id == "twin_band_a" else -0.42, lat + 0.22, 0.48), Vector3(0, 0, -20 if id == "twin_band_a" else 20))
			for sx in [-1.0, 1.0]:
				K.puff(b, m, [K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(sx * 0.3, 0.17), Vector2(sx * 0.3, -0.17)]), 0.06, 5)], Vector3.ZERO, Vector3.ZERO, 0.05, 0.03, 0.0, 70)
			K.ball(b, m, Vector3(0, 0, 0.04), Vector3.ONE * 0.13, Vector3.ZERO, 16)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
		"hive_tiara":
			var c := K.group(r, Vector3(0, 0.8, 0.05), Vector3(-12, 0, 0))
			var gold := K.gold()
			var hex := K.circle_pts(0.13, 6, Vector2.ZERO, PI / 6.0)
			var outline := PackedVector2Array([Vector2(-0.55, 0.0), Vector2(0.55, 0.0), Vector2(0.5, 0.12), Vector2(0.25, 0.22), Vector2(0.0, 0.42), Vector2(-0.25, 0.22), Vector2(-0.5, 0.12)])
			K.puff(c, gold, [K.fillet(outline, 0.05, 4)], Vector3(0, 0, 0.3), Vector3.ZERO, 0.03, 0.04, 0.0, 120)
			for q in [Vector2(-0.3, 0.1), Vector2(0.3, 0.1), Vector2(0.0, 0.17)]:
				K.puff(c, K.candy(Color("FFB300"), 0.2), [K.xform(hex, Vector2.ONE * (1.0 if q.x == 0.0 else 0.8))], Vector3(q.x, q.y, 0.34), Vector3.ZERO, 0.02, 0.01, 0.0, 50)
			K.put(c, K.gem_mesh(8, 0.5, 0.25, 0.4), K.candy(Color("FF9A1F"), 0.05, 1.0), Vector3(0, 0.33, 0.36), Vector3(-90, 0, 0), Vector3.ONE * 0.2)
			K.tube(c, gold, K.arc_path(Vector3(0, -0.25, 0), 0.6, 18.0, 162.0, 30, "xy"), 0.04, 10)
			_ref(r, 90.0, Vector3(0, 0.95, 0))
		"hive_wings":
			var wing := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.7, 0.35), Vector2(0.95, 0.75), Vector2(0.7, 0.95), Vector2(0.25, 0.6)]), 0.2, 8)
			var small := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.6, 0.05), Vector2(0.75, 0.3), Vector2(0.45, 0.4)]), 0.14, 8)
			for sx in [-1.0, 1.0]:
				var g := K.group(r, Vector3(sx * 0.32, 0.78, -0.4), Vector3(0, 0, sx * 14.0), Vector3(sx * 0.56, 0.66, 0.66))
				K.puff(g, K.glass(Color(1.0, 0.8, 0.35), 0.4, 0.95, 1.2), [wing], Vector3.ZERO, Vector3.ZERO, 0.03, 0.0, 0.0, 90)
				K.puff(g, K.glass(Color(1.0, 0.8, 0.35), 0.4, 0.95, 1.2), [small], Vector3(0.05, -0.12, -0.05), Vector3(0, 0, -25), 0.03, 0.0, 0.0, 80)
				K.tube(g, K.gold(), K.spline([Vector3(0.05, 0.05, 0.03), Vector3(0.45, 0.4, 0.03), Vector3(0.8, 0.8, 0.03)], 8), 0.022, 8)
				K.tube(g, K.gold(), K.spline([Vector3(0.35, 0.3, 0.03), Vector3(0.55, 0.62, 0.03), Vector3(0.6, 0.85, 0.03)], 8), 0.016, 8)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
			r.set_meta("layer", "back")
		"void_horns":
			var m := StandardMaterial3D.new()
			m.albedo_color = Color("2A0F4A")
			m.roughness = 0.08
			m.metallic_specular = 1.0
			m.clearcoat_enabled = true
			m.emission_enabled = true
			m.emission = Color("B04BFF")
			m.emission_energy_multiplier = 0.45
			m.rim_enabled = true
			m.rim = 0.8
			m.rim_tint = 0.2
			for spec in [[-0.52, 0.78, 22.0, 0.75], [0.52, 0.78, -22.0, 0.75], [-0.18, 0.95, 8.0, 0.42], [0.2, 0.95, -10.0, 0.36]]:
				K.put(r, K.gem_mesh(6, 0.4, 0.3, 1.6), m, Vector3(spec[0], spec[1] + spec[3] * 0.4, 0.15), Vector3(180, 20, spec[2]), Vector3(0.28, spec[3], 0.28) * 1.0)
				K.ball(r, K.glow(Color("FF3FA4"), 2.4), Vector3(spec[0], spec[1] + 0.04, 0.3), Vector3.ONE * 0.06, Vector3.ZERO, 12)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
		_:
			# nebula halo floating above the head
			var c := K.group(r, Vector3(0, 1.28, 0), Vector3(-72, 0, 0))
			K.torus(c, K.nebula(), Vector3.ZERO, 0.44, 0.56, Vector3.ZERO, 96, 24)
			var rng := RandomNumberGenerator.new()
			rng.seed = 9
			for i in 7:
				var a := TAU * i / 7.0 + 0.3
				K.puff(c, K.glow([K.GOLD, K.CYAN, Color(1, 1, 1), K.MAGENTA][i % 4], 2.6), [K.fillet(K.star_pts(4, 0.09, 0.035), 0.01, 2)], Vector3(cos(a) * 0.66, 0.0, sin(a) * 0.66), Vector3(72, 0, 0), 0.015, 0.0, 0.0, 40)
			_ref(r, 90.0, Vector3(0, 1.0, 0))
	return r
