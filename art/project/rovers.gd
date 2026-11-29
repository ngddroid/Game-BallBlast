## Blobfall rovers: ten chassis (no wheels) plus their wheel / thruster sprites.
## Conventions: front = -X (screen left), ground at y = 0, near side = +Z (towards the camera).
## Anchors: wheel<i> (centre of the near wheel face), wheel<i>_top (centre + R up), mount (cannon socket top), ground.
extends RefCounted

const K = preload("res://kit.gd")
const F = preload("res://face.gd")

const IDS := ["classic_zip", "monster_wheels", "hover_tank", "candy_cart", "steam_crawler", "star_shuttle", "moon_buggy", "tread_tank", "blaze_rig", "jet_bike", "police_cruiser", "ambulance", "f1_racer", "tractor", "ice_cream_van", "school_bus", "bulldozer", "mars_rover", "snowmobile", "ufo_saucer", "garbage_truck", "cement_mixer", "taxi_cab", "hot_rod", "pirate_cart", "dragon_wagon", "lunar_lander", "mech_walker", "pumpkin_coach", "tuk_tuk"]
## Vehicles 11-30 are modelled in rovers2.gd.
const IDS2 := ["police_cruiser", "ambulance", "f1_racer", "tractor", "ice_cream_van", "school_bus", "bulldozer", "mars_rover", "snowmobile", "ufo_saucer", "garbage_truck", "cement_mixer", "taxi_cab", "hot_rod", "pirate_cart", "dragon_wagon", "lunar_lander", "mech_walker", "pumpkin_coach", "tuk_tuk"]
## Vehicles that float on thrusters instead of rolling on wheels.
const HOVER := ["hover_tank", "jet_bike", "ufo_saucer", "lunar_lander"]
## Vehicles on skis or feet (side-view sprites that do not spin).
const FOOT := ["snowmobile", "mech_walker"]
const YAW := -16.0
const PITCH := 9.0
const BODY_PPU := 250.0
## Oblique (cabinet) projection: receding depth slides up-left, so the top and the front (left) face show while
## every wheel face stays a perfect circle and the ground line stays horizontal (what a 2D game needs).
const SHEAR := Vector2(0.27, -0.17)
const WHEEL_PPU := 330.0

static func run(lens, filt: String) -> void:
	for id in IDS:
		if filt != "" and not id.begins_with(filt):
			continue
		await lens.shoot(oblique(body(id)), "rovers/%s_body" % id, {"ppu": BODY_PPU, "margin": 0.03})
		if id in HOVER:
			var tm: Node3D = thruster(K.MAGENTA if id == "jet_bike" else K.CYAN) if id in ["hover_tank", "jet_bike"] else wheel(id)
			await lens.shoot(oblique(tm), "rovers/%s_thruster" % id, {"ppu": WHEEL_PPU, "margin": 0.04})
		elif id in FOOT:
			await lens.shoot(oblique(wheel(id)), "rovers/%s_foot" % id, {"ppu": WHEEL_PPU, "margin": 0.04})
		else:
			await lens.shoot(wheel(id), "rovers/%s_wheel" % id, {"rig": "wheel", "ppu": WHEEL_PPU, "margin": 0.04})

static func oblique(n: Node3D) -> Node3D:
	var root := Node3D.new()
	var holder := Node3D.new()
	holder.transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(SHEAR.x, SHEAR.y, 1)), Vector3.ZERO)
	holder.add_child(n)
	root.add_child(holder)
	return root

static func body(id: String) -> Node3D:
	if id in IDS2:
		return load("res://rovers2.gd").body(id)
	match id:
		"classic_zip":
			return _classic()
		"monster_wheels":
			return _monster()
		"hover_tank":
			return _hover()
		"candy_cart":
			return _candy()
		"steam_crawler":
			return _steam()
		"moon_buggy":
			return _buggy()
		"tread_tank":
			return _tank()
		"blaze_rig":
			return _rig()
		"jet_bike":
			return _bike()
		_:
			return _shuttle()

# ------------------------------------------------------------------ shared parts
## Glass cockpit with Zippy at the controls.
static func cockpit(r: Node3D, at: Vector3, rad: float, ring: Material, face := F.PILOT) -> void:
	K.torus(r, ring, at + Vector3(0, 0.02, 0), rad - 0.07, rad + 0.07, Vector3.ZERO, 64, 20)
	K.cyl(r, K.candy(K.VIOLET, 0.5, 0.3), at + Vector3(0, 0.03, 0), rad * 0.92, rad * 0.92, 0.04, Vector3.ZERO, 48)
	F.head(r, at + Vector3(0.0, rad * 0.5, rad * 0.06), rad * 0.6, {"face": face, "rot": Vector3(0, -8.0, 0), "visor": {"eye_dx": 0.5}})
	K.ball(r, K.glass(Color(0.75, 0.92, 1.0), 0.03, 0.5), at, Vector3(rad * 2.0, rad * 2.5, rad * 2.0), Vector3.ZERO, 64)

## Socket ring the cannon sits on.
static func socket(r: Node3D, at: Vector3, base: Material, ring: Material, rad := 0.46) -> void:
	K.lathe(r, base, K.pill_profile(rad + 0.06, 0.22, 0.08), at + Vector3(0, 0.02, 0), Vector3.ZERO, 64)
	K.torus(r, ring, at + Vector3(0, 0.13, 0), rad - 0.1, rad + 0.02, Vector3.ZERO, 64, 16)
	K.cyl(r, K.hole(), at + Vector3(0, 0.12, 0), rad - 0.1, rad - 0.1, 0.04, Vector3.ZERO, 48)
	K.mark(r, "mount", at + Vector3(0, 0.15, 0))

## Dark wheel well on the near side (flat-bottomed so it never shows below the body) + a trim arch.
static func well(r: Node3D, c: Vector3, rw: float, y_cut: float, arch: Material, arch_w := 0.08) -> void:
	var pts := PackedVector2Array()
	for i in 72:
		var a := TAU * i / 72.0
		var p := Vector2(cos(a), sin(a)) * rw
		p.y = maxf(p.y, y_cut - c.y)
		pts.append(p)
	K.puff(r, K.hole(Color(0.07, 0.04, 0.14)), [pts], c, Vector3.ZERO, 0.03, 0.02, 0.0, 70)
	var a0 := rad_to_deg(asin(clampf((y_cut - c.y) / (rw + arch_w), -1.0, 1.0)))
	K.tube(r, arch, K.arc_path(c + Vector3(0, 0, 0.02), rw + arch_w * 0.6, a0 + 4.0, 180.0 - a0 - 4.0, 40), arch_w, 14)

static func wheel_marks(r: Node3D, xs: Array, R: float, z: float) -> void:
	for i in xs.size():
		K.mark(r, "wheel%d" % i, Vector3(xs[i], R, z))
		K.mark(r, "wheel%d_top" % i, Vector3(xs[i], 2.0 * R, z))
	K.mark(r, "ground", Vector3(0, 0, z))

## Round lamp facing direction `dir` (in XZ), with a chrome bezel.
static func lamp(r: Node3D, at: Vector3, dir: Vector3, rad: float, c: Color, bezel: Material) -> void:
	var g := K.group(r, at)
	g.basis = Basis.looking_at(-dir.normalized(), Vector3.UP)
	K.torus(g, bezel, Vector3.ZERO, rad * 0.85, rad * 1.25, Vector3(90, 0, 0), 48, 16)
	K.ball(g, K.glow(c, 2.4, c.lightened(0.5)), Vector3(0, 0, 0.0), Vector3(rad * 1.8, rad * 1.8, rad * 0.9), Vector3.ZERO, 32)
	K.ball(g, K.glow(Color(1, 1, 1), 1.6), Vector3(-rad * 0.3, rad * 0.3, rad * 0.4), Vector3.ONE * rad * 0.45, Vector3.ZERO, 16)

static func bolt_ring(r: Node3D, m: Material, c: Vector3, rad: float, n: int, size: float, a0 := 90.0) -> void:
	for i in n:
		var a := deg_to_rad(a0) + TAU * i / n
		K.ball(r, m, c + Vector3(cos(a), sin(a), 0) * rad, Vector3(size, size, size * 0.6), Vector3.ZERO, 20)

# ------------------------------------------------------------------ 1. Classic Zip: magenta bubble car
static func _classic() -> Node3D:
	var r := Node3D.new()
	var R := 0.66
	var wx := [-1.18, 1.18]
	var paint := K.pattern(4, K.MAGENTA, K.WHITE, {"col_c": K.GOLD, "ec": Vector2(0.02, -0.08), "er": 0.27, "zmin": 0.6, "dir": Vector3(0, 0.32, 0.06), "rough": 0.26})
	var skirt := K.candy(K.VIOLET2, 0.3)
	var trim := K.candy(K.WHITE, 0.25)
	K.box(r, paint, Vector3(0, 1.38, 0), Vector3(3.6, 1.24, 1.78), 0.56, Vector3.ZERO, Vector2(0.9, 0.88))
	K.box(r, skirt, Vector3(0, 0.88, 0), Vector3(3.5, 0.42, 1.86), 0.2)
	K.box(r, K.candy(K.VIOLET, 0.5, 0.2), Vector3(0, 0.66, 0), Vector3(2.0, 0.3, 1.2), 0.12)
	for x in wx:
		well(r, Vector3(x, R, 0.94), R + 0.08, 0.68, trim, 0.06)
	# bumpers
	for sx in [-1.0, 1.0]:
		K.capsule(r, K.chrome(), Vector3(sx * 1.8, 0.86, 0), 0.15, 1.7, Vector3(90, 0, 0))
	lamp(r, Vector3(-1.62, 1.44, 0.62), Vector3(-0.75, 0.1, 0.65), 0.16, Color(0.75, 0.97, 1.0), K.chrome())
	lamp(r, Vector3(1.64, 1.44, 0.6), Vector3(0.75, 0.1, 0.65), 0.12, K.MAGENTA, K.chrome())
	# exhaust
	K.cyl(r, K.chrome(), Vector3(1.82, 0.74, -0.45), 0.08, 0.1, 0.4, Vector3(0, 0, 90), 24)
	# rear antenna with a gold bulb
	K.tube(r, K.silver(), K.spline([Vector3(1.5, 1.85, -0.55), Vector3(1.62, 2.25, -0.55), Vector3(1.8, 2.6, -0.55)], 8), 0.035, 10)
	K.ball(r, K.glow(K.GOLD, 1.8), Vector3(1.8, 2.63, -0.55), Vector3.ONE * 0.2)
	cockpit(r, Vector3(-0.78, 2.0, 0.0), 0.68, K.gold())
	socket(r, Vector3(0.62, 2.0, 0.0), K.candy(K.VIOLET2, 0.3), K.gold())
	wheel_marks(r, wx, R, 1.04)
	return r

# ------------------------------------------------------------------ 2. Monster Wheels: lifted mint truck with coral flares
static func _monster() -> Node3D:
	var r := Node3D.new()
	var R := 0.84
	var wx := [-1.5, 1.5]
	var paint := K.pattern(4, K.MINT, K.CORAL, {"col_c": K.WHITE, "star_metal": 0.0, "ec": Vector2(0.0, 0.0), "er": 0.26, "zmin": 0.6, "rough": 0.28, "dir": Vector3(0, 0.0, 0.0)})
	var frame := K.candy(K.VIOLET, 0.45, 0.4)
	var coral := K.candy(K.CORAL, 0.3)
	# frame + suspension
	K.box(r, frame, Vector3(0, 1.1, 0), Vector3(3.7, 0.34, 1.1), 0.14)
	for x in [-0.86, 0.86]:
		K.tube(r, K.gold(), K.helix_path(0.17, 0.5, 4.5, 90, Vector3(x, 1.2, 0.55)), 0.045, 10, false)
		K.cyl(r, K.chrome(), Vector3(x, 1.45, 0.55), 0.06, 0.06, 0.55, Vector3.ZERO, 16)
	K.box(r, paint, Vector3(0, 2.0, 0), Vector3(3.9, 1.0, 1.8), 0.44, Vector3.ZERO, Vector2(0.92, 0.9))
	K.box(r, coral, Vector3(0, 1.56, 0), Vector3(4.0, 0.3, 1.88), 0.14)
	for x in wx:
		well(r, Vector3(x, R, 0.96), R + 0.08, 1.42, coral, 0.1)
	# bull bar + lights
	K.tube(r, K.chrome(), K.spline([Vector3(-2.1, 1.2, -0.75), Vector3(-2.2, 1.55, -0.6), Vector3(-2.2, 1.6, 0.0), Vector3(-2.2, 1.55, 0.6), Vector3(-2.1, 1.2, 0.75)], 8), 0.07, 12)
	K.capsule(r, K.chrome(), Vector3(-2.06, 1.25, 0), 0.12, 1.7, Vector3(90, 0, 0))
	K.capsule(r, K.chrome(), Vector3(2.0, 1.4, 0), 0.12, 1.7, Vector3(90, 0, 0))
	lamp(r, Vector3(-1.82, 2.08, 0.6), Vector3(-0.75, 0.1, 0.65), 0.15, Color(1.0, 0.95, 0.7), K.chrome())
	lamp(r, Vector3(1.8, 2.06, 0.6), Vector3(0.75, 0.1, 0.65), 0.12, K.MAGENTA, K.chrome())
	# exhaust stacks
	for z in [-0.55, -0.1]:
		K.lathe(r, K.candy(K.NIGHT, 0.3), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.09, 0.0), Vector2(0.09, 0.9), Vector2(0.12, 1.0), Vector2(0.12, 1.0), Vector2(0.08, 1.0)]), Vector3(1.62, 2.2, z), Vector3(0, 0, -8), 24)
		K.torus(r, K.gold(), Vector3(1.62 + 0.13, 3.12, z), 0.1, 0.14, Vector3(0, 0, -8), 24, 8)
		K.cyl(r, K.hole(), Vector3(1.62 + 0.14, 3.2, z), 0.075, 0.075, 0.02, Vector3(0, 0, -8), 20)
	cockpit(r, Vector3(-0.95, 2.48, 0.0), 0.64, K.anod(K.CORAL))
	socket(r, Vector3(0.45, 2.48, 0.0), frame, K.gold())
	wheel_marks(r, wx, R, 1.06)
	return r

# ------------------------------------------------------------------ 3. Hover Tank: armoured cyan hull, no wheels
static func _hover() -> Node3D:
	var r := Node3D.new()
	var hull := K.pattern(4, Color("29C8F2"), K.VIOLET2, {"col_c": K.GOLD, "ec": Vector2(0.55, -0.08), "er": 0.25, "zmin": 0.6, "rough": 0.28, "dir": Vector3(0, 0.0, 0.0)})
	var armor := K.candy(K.VIOLET2, 0.32)
	var dark := K.candy(K.NIGHT, 0.4, 0.5)
	K.box(r, hull, Vector3(0, 1.42, 0), Vector3(4.1, 0.95, 1.8), 0.44, Vector3.ZERO, Vector2(0.9, 0.88))
	K.box(r, armor, Vector3(0, 0.92, 0), Vector3(3.9, 0.5, 1.7), 0.22, Vector3.ZERO, Vector2(1.1, 1.12))
	# side armour plates with rivets
	for i in 3:
		var x := -1.2 + i * 1.2
		K.box(r, K.candy(Color("7A3FE0"), 0.3), Vector3(x, 0.95, 0.92), Vector3(1.02, 0.34, 0.16), 0.08)
		for sx in [-0.4, 0.4]:
			K.ball(r, K.gold(), Vector3(x + sx, 0.95, 1.0), Vector3(0.08, 0.08, 0.05), Vector3.ZERO, 16)
	# pad sockets under the hull
	for x in [-1.35, 1.35]:
		K.cyl(r, dark, Vector3(x, 0.62, 0.35), 0.36, 0.42, 0.14, Vector3.ZERO, 40)
	# nose visor strip + vents
	K.box(r, K.glow(K.CYAN, 2.0), Vector3(-0.2, 1.66, 0.8), Vector3(2.4, 0.05, 0.1), 0.025)
	for i in 3:
		K.box(r, K.glow(K.CYAN, 1.8), Vector3(1.05 + i * 0.22, 1.72, 0.7), Vector3(0.08, 0.05, 0.3), 0.025)
	# rear fins
	var fin := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.75, 0), Vector2(0.95, 0.75), Vector2(0.55, 0.8)]), 0.12, 6)
	for z in [-0.62, 0.62]:
		K.puff(r, K.candy(K.MAGENTA, 0.3), [fin], Vector3(1.15, 1.8, z), Vector3(0, 0, 0), 0.07, 0.02, 0.0, 70)
	lamp(r, Vector3(-1.86, 1.5, 0.6), Vector3(-0.75, 0.1, 0.65), 0.13, Color(0.75, 0.97, 1.0), K.chrome())
	cockpit(r, Vector3(-0.92, 1.87, 0.0), 0.64, K.gold())
	socket(r, Vector3(0.38, 1.87, 0.0), armor, K.gold())
	var R := 0.3
	for i in 2:
		var x: float = [-1.35, 1.35][i]
		K.mark(r, "wheel%d" % i, Vector3(x, 0.5, 0.35))
		K.mark(r, "wheel%d_top" % i, Vector3(x, 0.5 + R, 0.35))
	K.mark(r, "ground", Vector3(0, -0.05, 0.35))
	return r

# ------------------------------------------------------------------ 4. Candy Cart: striped sweet shop on wheels
static func _candy() -> Node3D:
	var r := Node3D.new()
	var R := 0.6
	var wx := [-1.3, 1.3]
	var stripes := K.pattern(0, Color("FF8CCB"), K.WHITE, {"dir": Vector3(1, 0, 0), "freq": 2.2, "duty": 0.55, "rough": 0.25})
	var choc := K.candy(Color("7A3B22"), 0.35, 0.6)
	K.box(r, stripes, Vector3(0, 1.32, 0), Vector3(4.0, 1.02, 1.72), 0.42, Vector3.ZERO, Vector2(0.94, 0.92))
	# chocolate bar base made of tiles
	K.box(r, choc, Vector3(0, 0.82, 0), Vector3(4.18, 0.36, 1.84), 0.14)
	for i in 7:
		K.box(r, K.candy(Color("8C4A2B"), 0.3, 0.7), Vector3(-1.8 + i * 0.6, 0.83, 0.88), Vector3(0.52, 0.26, 0.14), 0.06)
	for x in wx:
		well(r, Vector3(x, R, 0.95), R + 0.09, 0.66, K.candy(K.MINT, 0.3), 0.08)
	# whipped cream rim on the top edge
	var cream := K.candy(Color(1.0, 0.98, 0.95), 0.5, 0.3)
	for i in 15:
		var x := -1.75 + i * 0.25
		for z in [-0.72, 0.72]:
			K.ball(r, cream, Vector3(x, 1.8, z), Vector3(0.3, 0.24, 0.3), Vector3(0, i * 37, 0), 20)
	# sprinkles on the cream
	var sp_cols := [K.CYAN, K.GOLD, K.MINT, K.MAGENTA, K.CORAL]
	for i in 14:
		var x := -1.7 + i * 0.26
		K.capsule(r, K.candy(sp_cols[i % 5], 0.3), Vector3(x + 0.05, 1.93, 0.74 + (i % 2) * 0.04), 0.025, 0.12, Vector3(90, 0, 30 + i * 53))
	# candy-cane bumper front, gumdrop lamps
	var cane := K.pattern(0, K.WHITE, Color("FF2E4D"), {"dir": Vector3(0.6, 0.0, 0.8).normalized(), "freq": 5.0, "rough": 0.2})
	K.capsule(r, cane, Vector3(-2.12, 0.86, 0), 0.13, 1.9, Vector3(90, 0, 0))
	K.capsule(r, cane, Vector3(2.12, 0.86, 0), 0.13, 1.9, Vector3(90, 0, 0))
	lamp(r, Vector3(-1.84, 1.36, 0.6), Vector3(-0.75, 0.1, 0.65), 0.15, Color(1.0, 0.9, 0.4), K.candy(K.MINT, 0.3))
	lamp(r, Vector3(1.86, 1.36, 0.58), Vector3(0.75, 0.1, 0.65), 0.12, Color(1.0, 0.25, 0.4), K.candy(K.MINT, 0.3))
	# lollipop antenna
	K.tube(r, K.candy(K.WHITE, 0.3), PackedVector3Array([Vector3(1.55, 1.8, -0.45), Vector3(1.6, 2.6, -0.45)]), 0.04, 10)
	var pop := K.group(r, Vector3(1.6, 2.86, -0.45), Vector3(0, 0, 0))
	K.lathe(pop, K.pattern(1, Color("FF3FA4"), K.WHITE, {"freq": 4.0, "twist": 6.0, "rough": 0.2}), K.pill_profile(0.3, 0.12, 0.05), Vector3.ZERO, Vector3(90, 0, 0), 48)
	cockpit(r, Vector3(-0.95, 1.83, 0.0), 0.64, K.candy(K.MINT, 0.25))
	socket(r, Vector3(0.42, 1.83, 0.0), K.candy(K.MINT, 0.3), K.candy(K.WHITE, 0.25))
	wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 5. Steam Crawler: brass boiler on three cog wheels
static func _steam() -> Node3D:
	var r := Node3D.new()
	var R := 0.5
	var wx := [-1.45, 0.0, 1.45]
	var teal := K.candy(Color("1FA7A3"), 0.3)
	var red := K.candy(Color("E5484D"), 0.3)
	var brass := K.brass()
	var copper := K.copper()
	# chassis beam
	K.box(r, red, Vector3(0, 0.72, 0), Vector3(4.1, 0.34, 1.6), 0.14)
	# boiler (lathe along X)
	var boiler := K.group(r, Vector3(-0.6, 1.42, 0), Vector3(0, 0, -90))
	K.lathe(boiler, copper, PackedVector2Array([Vector2(0, -1.45), Vector2(0.5, -1.45), Vector2(0.6, -1.4), Vector2(0.66, -1.3), Vector2(0.66, 1.2), Vector2(0.66, 1.2), Vector2(0.4, 1.2), Vector2(0, 1.2)]), Vector3.ZERO, Vector3.ZERO, 64)
	for y in [-1.0, -0.3, 0.4]:
		K.torus(boiler, brass, Vector3(0, y, 0), 0.63, 0.72, Vector3.ZERO, 64, 12)
	# smokebox front with a friendly brass plate
	K.lathe(boiler, K.candy(K.NIGHT, 0.4, 0.6), K.pill_profile(0.56, 0.16, 0.06), Vector3(0, -1.45, 0), Vector3.ZERO, 48)
	K.torus(boiler, brass, Vector3(0, -1.52, 0), 0.3, 0.38, Vector3.ZERO, 48, 12)
	# cab
	K.box(r, teal, Vector3(1.32, 1.55, 0), Vector3(1.45, 1.35, 1.7), 0.3)
	K.box(r, red, Vector3(1.32, 2.28, 0), Vector3(1.7, 0.18, 1.9), 0.08)
	K.box(r, K.candy(K.NIGHT, 0.4, 0.4), Vector3(1.3, 1.75, 0.84), Vector3(0.72, 0.52, 0.06), 0.12)
	K.box(r, K.candy(Color("2B1766"), 0.1, 1.0), Vector3(1.3, 1.75, 0.86), Vector3(0.62, 0.42, 0.04), 0.1)
	K.box(r, K.glow(K.GOLD, 0.8, Color(0.3, 0.2, 0.1)), Vector3(1.3, 1.62, 0.875), Vector3(0.5, 0.06, 0.02), 0.01)
	# gauge on cab
	var g := K.group(r, Vector3(1.32, 1.18, 0.86))
	K.lathe(g, brass, K.pill_profile(0.2, 0.08, 0.03), Vector3.ZERO, Vector3(90, 0, 0), 40)
	K.cyl(g, K.candy(Color(1, 0.98, 0.92), 0.4, 0.5), Vector3(0, 0, 0.04), 0.16, 0.16, 0.02, Vector3(90, 0, 0), 40)
	K.box(g, red, Vector3(0.04, 0.04, 0.06), Vector3(0.14, 0.025, 0.02), 0.01, Vector3(0, 0, 40))
	# chimney with a steam puff, on the cab roof
	K.lathe(r, K.candy(K.NIGHT, 0.35, 0.6), PackedVector2Array([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.14, 0.62), Vector2(0.26, 0.82), Vector2(0.26, 0.92), Vector2(0.26, 0.92), Vector2(0.18, 0.92), Vector2(0.18, 0.92), Vector2(0.18, 0.8), Vector2(0.0, 0.8)]), Vector3(1.6, 2.3, -0.3), Vector3.ZERO, 32)
	K.torus(r, brass, Vector3(1.6, 3.2, -0.3), 0.2, 0.3, Vector3.ZERO, 32, 10)
	var steam := K.matte(Color(0.98, 0.97, 1.0), 0.8)
	for p in [Vector3(1.62, 3.42, -0.3), Vector3(1.85, 3.62, -0.3), Vector3(1.45, 3.62, -0.2), Vector3(1.7, 3.85, -0.25), Vector3(2.05, 3.85, -0.3)]:
		K.ball(r, steam, p, Vector3.ONE * (0.42 - (p.y - 3.4) * 0.35), Vector3.ZERO, 32)
	# side pipes
	K.tube(r, brass, K.spline([Vector3(-1.8, 1.0, 0.62), Vector3(-1.0, 0.98, 0.7), Vector3(0.3, 0.98, 0.7), Vector3(0.62, 1.2, 0.78)], 10), 0.05, 12)
	# cowcatcher
	for i in 5:
		var z := -0.6 + i * 0.3
		K.tube(r, red, PackedVector3Array([Vector3(-2.08, 0.82, z), Vector3(-2.4, 0.28, z * 0.6)]), 0.05, 10)
	K.tube(r, red, PackedVector3Array([Vector3(-2.4, 0.28, -0.4), Vector3(-2.4, 0.28, 0.4)]), 0.06, 10)
	lamp(r, Vector3(-2.0, 1.98, 0.0), Vector3(-0.85, 0.05, 0.5), 0.15, Color(1.0, 0.85, 0.45), brass)
	for x in wx:
		K.cyl(r, K.candy(K.NIGHT, 0.5, 0.3), Vector3(x, R, 0.82), 0.16, 0.16, 0.12, Vector3(90, 0, 0), 24)
	cockpit(r, Vector3(-0.98, 2.04, 0.0), 0.62, brass)
	K.box(r, brass, Vector3(0.38, 2.0, 0), Vector3(0.95, 0.24, 1.0), 0.1)
	socket(r, Vector3(0.38, 2.1, 0.0), red, brass)
	wheel_marks(r, wx, R, 0.95)
	return r

# ------------------------------------------------------------------ 6. Star Shuttle: white space shuttle with a violet belly
static func _shuttle() -> Node3D:
	var r := Node3D.new()
	var R := 0.5
	var wx := [-1.3, 1.3]
	var skin := K.pattern(2, K.WHITE, K.VIOLET2, {"dir": Vector3(-1, 0, 0), "offset": 0.42, "rough": 0.22})
	var fus := K.group(r, Vector3(0.05, 1.42, 0), Vector3(0, 0, -90))
	K.lathe(fus, skin, PackedVector2Array([Vector2(0, -2.35), Vector2(0.3, -2.25), Vector2(0.55, -2.0), Vector2(0.74, -1.55), Vector2(0.84, -0.9), Vector2(0.86, -0.2), Vector2(0.86, 1.3), Vector2(0.8, 1.75), Vector2(0.7, 2.0), Vector2(0.7, 2.0), Vector2(0.0, 2.0)]), Vector3.ZERO, Vector3.ZERO, 72, Vector3(1.0, 1.0, 1.0))
	# gold trim ring + nose tip
	K.torus(fus, K.gold(), Vector3(0, -0.2, 0), 0.84, 0.9, Vector3.ZERO, 72, 12)
	K.torus(fus, K.gold(), Vector3(0, 1.3, 0), 0.84, 0.9, Vector3.ZERO, 72, 12)
	# engine nozzle + flame
	K.lathe(r, K.chrome(), PackedVector2Array([Vector2(0.5, 0.0), Vector2(0.56, 0.0), Vector2(0.66, 0.45), Vector2(0.66, 0.45), Vector2(0.56, 0.45), Vector2(0.45, 0.05)]), Vector3(2.05, 1.42, 0), Vector3(0, 0, -90), 48)
	K.cyl(r, K.glow(K.CYAN, 2.6), Vector3(2.2, 1.42, 0), 0.5, 0.5, 0.05, Vector3(0, 0, 90), 40)
	K.ball(r, K.glow(K.MAGENTA, 2.2), Vector3(2.55, 1.42, 0), Vector3(0.7, 0.62, 0.62), Vector3.ZERO, 32)
	K.ball(r, K.glow(Color(1, 0.85, 0.95), 2.0), Vector3(2.4, 1.42, 0), Vector3(0.4, 0.4, 0.4), Vector3.ZERO, 24)
	# portholes
	for x in [0.2, 0.75]:
		var p := K.group(r, Vector3(x, 1.52, 0.83), Vector3(0, 0, 0))
		K.torus(p, K.chrome(), Vector3.ZERO, 0.13, 0.19, Vector3(90, 0, 0), 32, 10)
		K.ball(p, K.glow(K.CYAN, 1.2, Color(0.3, 0.7, 0.9)), Vector3.ZERO, Vector3(0.27, 0.27, 0.1), Vector3.ZERO, 24)
	# tail fin with a star
	var tail := K.fillet(PackedVector2Array([Vector2(-0.55, 0), Vector2(0.45, 0), Vector2(0.62, 1.05), Vector2(0.2, 1.05)]), 0.16, 6)
	K.puff(r, K.candy(K.VIOLET2, 0.28), [tail], Vector3(1.45, 2.05, 0.0), Vector3.ZERO, 0.08, 0.04, 0.0, 80)
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.22, 0.1), 0.03, 4)], Vector3(1.56, 2.55, 0.08), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	# side stars
	for p in [Vector3(-0.6, 1.25, 0.84)]:
		K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 4)], p, Vector3(0, -6, 0), 0.04, 0.0, 0.0, 60)
	# landing gear struts down to the wheels
	for x in wx:
		K.box(r, K.silver(), Vector3(x, 0.78, 0.55), Vector3(0.14, 0.6, 0.12), 0.05)
		K.cyl(r, K.candy(K.NIGHT, 0.5, 0.3), Vector3(x, R, 0.66), 0.15, 0.15, 0.16, Vector3(90, 0, 0), 24)
	lamp(r, Vector3(-1.95, 1.38, 0.42), Vector3(-0.8, 0.0, 0.6), 0.11, Color(0.75, 0.97, 1.0), K.chrome())
	cockpit(r, Vector3(-0.95, 2.1, 0.0), 0.62, K.gold())
	socket(r, Vector3(0.45, 2.15, 0.0), K.candy(K.VIOLET2, 0.3), K.gold())
	wheel_marks(r, wx, R, 0.82)
	return r

# ------------------------------------------------------------------ wheels (face-on, axis = Z, centred at the origin)
static func _tire(w: Node3D, R: float, rim: float, width: float, rub: Material, blocks: int, block: Vector3) -> void:
	var hw := width * 0.5
	var prof := PackedVector2Array([Vector2(rim, -hw * 0.85), Vector2(rim + (R - rim) * 0.4, -hw), Vector2(R - 0.06, -hw * 0.95), Vector2(R - 0.015, -hw * 0.7), Vector2(R, -hw * 0.3), Vector2(R, hw * 0.3), Vector2(R - 0.015, hw * 0.7), Vector2(R - 0.06, hw * 0.95), Vector2(rim + (R - rim) * 0.4, hw), Vector2(rim, hw * 0.85)])
	K.lathe(w, rub, prof, Vector3.ZERO, Vector3(90, 0, 0), 96)
	for i in blocks:
		var a := TAU * i / blocks
		K.box(w, rub, Vector3(cos(a), sin(a), 0) * (R - block.x * 0.25), block, minf(block.x, block.y) * 0.4, Vector3(0, 0, rad_to_deg(a)))

static func wheel(id: String) -> Node3D:
	if id in IDS2:
		return load("res://rovers2.gd").wheel(id)
	var w := Node3D.new()
	match id:
		"classic_zip":
			var R := 0.62
			_tire(w, R, 0.36, 0.46, K.rubber(Color("33285A")), 18, Vector3(0.09, 0.13, 0.44))
			K.lathe(w, K.candy(K.MAGENTA, 0.25), PackedVector2Array([Vector2(0.38, 0.0), Vector2(0.38, 0.12), Vector2(0.36, 0.17), Vector2(0.3, 0.2), Vector2(0.0, 0.22)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.torus(w, K.candy(K.WHITE, 0.25), Vector3(0, 0, 0.2), 0.24, 0.31, Vector3(90, 0, 0), 64, 14)
			K.lathe(w, K.gold(), PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.15, 0.24), Vector2(0.12, 0.3), Vector2(0.0, 0.32)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			K.puff(w, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.09, 0.042), 0.012, 3)], Vector3(0, 0, 0.32), Vector3.ZERO, 0.012, 0.0, 0.0, 50)
			bolt_ring(w, K.chrome(), Vector3(0, 0, 0.2), 0.2, 5, 0.06)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"monster_wheels":
			var R := 0.84
			_tire(w, R, 0.42, 0.62, K.rubber(Color("2C2348")), 14, Vector3(0.17, 0.22, 0.62))
			# chevron knobs on the sidewall
			for i in 14:
				var a := TAU * (i + 0.5) / 14
				K.box(w, K.rubber(Color("2C2348")), Vector3(cos(a), sin(a), 0) * 0.66 + Vector3(0, 0, 0.28), Vector3(0.14, 0.08, 0.06), 0.03, Vector3(0, 0, rad_to_deg(a)))
			K.lathe(w, K.candy(K.CORAL, 0.28), PackedVector2Array([Vector2(0.44, 0.0), Vector2(0.44, 0.2), Vector2(0.42, 0.26), Vector2(0.36, 0.26), Vector2(0.36, 0.26), Vector2(0.3, 0.16), Vector2(0.0, 0.16)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.lathe(w, K.chrome(), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.17, 0.26), Vector2(0.14, 0.32), Vector2(0.0, 0.34)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			bolt_ring(w, K.gold(), Vector3(0, 0, 0.2), 0.24, 6, 0.08)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"candy_cart":
			var R := 0.6
			# donut tyre with pink frosting and sprinkles
			K.torus(w, K.candy(Color("D9914E"), 0.45, 0.3), Vector3.ZERO, 0.24, R, Vector3(90, 0, 0), 96, 32)
			var icing := PackedVector2Array()
			for i in 96:
				var a := TAU * i / 96.0
				icing.append(Vector2(cos(a), sin(a)) * (R - 0.06 + 0.03 * sin(a * 9.0)))
			var inner := K.reverse(K.circle_pts(0.3, 64))
			K.puff(w, K.candy(Color("FF7FC4"), 0.22), [icing, inner], Vector3(0, 0, 0.1), Vector3.ZERO, 0.05, 0.02, 0.03, 120)
			var cols := [K.CYAN, K.GOLD, K.MINT, K.WHITE, K.VIOLET2]
			var rng := RandomNumberGenerator.new()
			rng.seed = 7
			for i in 22:
				var a := TAU * i / 22.0 + rng.randf_range(-0.1, 0.1)
				var rr := rng.randf_range(0.36, 0.5)
				K.capsule(w, K.candy(cols[i % 5], 0.3), Vector3(cos(a) * rr, sin(a) * rr, 0.2), 0.022, 0.1, Vector3(0, 0, rng.randf_range(0, 180)))
			# mint gumdrop hub
			K.lathe(w, K.candy(K.MINT, 0.25), PackedVector2Array([Vector2(0.27, 0.0), Vector2(0.27, 0.12), Vector2(0.2, 0.22), Vector2(0.0, 0.26)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			K.puff(w, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.11, 0.05), 0.015, 3)], Vector3(0, 0, 0.26), Vector3.ZERO, 0.015, 0.0, 0.0, 50)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"steam_crawler":
			var R := 0.5
			var outer := K.gear_pts(12, R, R - 0.1, 0.5)
			var holes: Array = [outer]
			for i in 5:
				var a := TAU * i / 5.0 + PI * 0.5
				holes.append(K.reverse(K.circle_pts(0.075, 32, Vector2(cos(a), sin(a)) * 0.24)))
			K.puff(w, K.brass(), holes, Vector3(0, 0, 0), Vector3.ZERO, 0.04, 0.16, 0.0, 130)
			K.cyl(w, K.candy(K.NIGHT, 0.5, 0.2), Vector3(0, 0, -0.02), 0.36, 0.36, 0.1, Vector3(90, 0, 0), 48)
			K.torus(w, K.copper(), Vector3(0, 0, 0.1), 0.33, 0.39, Vector3(90, 0, 0), 64, 12)
			K.lathe(w, K.copper(), PackedVector2Array([Vector2(0.13, 0.0), Vector2(0.13, 0.16), Vector2(0.1, 0.22), Vector2(0.0, 0.24)]), Vector3.ZERO, Vector3(90, 0, 0), 40)
			K.ball(w, K.candy(Color("E5484D"), 0.3), Vector3(0, 0, 0.2), Vector3(0.12, 0.12, 0.1), Vector3.ZERO, 24)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"moon_buggy":
			# big spoked moon wheel: chunky tyre, chrome spokes, gold hub
			var R := 0.72
			_tire(w, R, 0.5, 0.5, K.rubber(Color("34295C")), 16, Vector3(0.14, 0.12, 0.5))
			K.torus(w, K.candy(Color("FF8A2B"), 0.26), Vector3(0, 0, 0.08), 0.44, 0.52, Vector3(90, 0, 0), 64, 14)
			for i in 8:
				var a := TAU * i / 8.0
				K.box(w, K.chrome(), Vector3(cos(a), sin(a), 0) * 0.26 + Vector3(0, 0, 0.1), Vector3(0.44, 0.05, 0.05), 0.02, Vector3(0, 0, rad_to_deg(a)))
			K.lathe(w, K.gold(), PackedVector2Array([Vector2(0.14, 0.0), Vector2(0.14, 0.2), Vector2(0.11, 0.26), Vector2(0.0, 0.28)]), Vector3.ZERO, Vector3(90, 0, 0), 40)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"tread_tank":
			# small road wheel that sits inside the track
			var R := 0.36
			K.lathe(w, K.rubber(Color("2C2348")), PackedVector2Array([Vector2(0.24, -0.1), Vector2(0.34, -0.1), Vector2(0.36, -0.06), Vector2(0.36, 0.06), Vector2(0.34, 0.1), Vector2(0.24, 0.1)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.lathe(w, K.candy(Color("2E8F67"), 0.28), PackedVector2Array([Vector2(0.26, 0.0), Vector2(0.26, 0.1), Vector2(0.22, 0.14), Vector2(0.0, 0.15)]), Vector3.ZERO, Vector3(90, 0, 0), 48)
			bolt_ring(w, K.gold(), Vector3(0, 0, 0.14), 0.15, 5, 0.06)
			K.ball(w, K.chrome(), Vector3(0, 0, 0.15), Vector3(0.12, 0.12, 0.08), Vector3.ZERO, 24)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		"blaze_rig":
			var R := 0.56
			_tire(w, R, 0.32, 0.44, K.rubber(Color("2B2150")), 18, Vector3(0.08, 0.11, 0.42))
			K.lathe(w, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0.34, 0.0), Vector2(0.34, 0.1), Vector2(0.31, 0.15), Vector2(0.0, 0.17)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.cyl(w, K.candy(Color("E83B3B"), 0.25), Vector3(0, 0, 0.16), 0.2, 0.2, 0.04, Vector3(90, 0, 0), 48)
			bolt_ring(w, K.chrome(), Vector3(0, 0, 0.18), 0.13, 6, 0.05)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
		_:
			var R := 0.5
			_tire(w, R, 0.3, 0.36, K.rubber(Color("2B2150")), 20, Vector3(0.06, 0.08, 0.34))
			K.lathe(w, K.candy(K.WHITE, 0.22), PackedVector2Array([Vector2(0.32, 0.0), Vector2(0.32, 0.1), Vector2(0.3, 0.15), Vector2(0.0, 0.17)]), Vector3.ZERO, Vector3(90, 0, 0), 64)
			K.torus(w, K.glow(K.CYAN, 2.2), Vector3(0, 0, 0.16), 0.22, 0.27, Vector3(90, 0, 0), 64, 12)
			K.cyl(w, K.candy(K.VIOLET2, 0.3), Vector3(0, 0, 0.17), 0.17, 0.17, 0.04, Vector3(90, 0, 0), 48)
			K.puff(w, K.gold(), [K.fillet(K.star_pts(5, 0.14, 0.065), 0.02, 3)], Vector3(0, 0, 0.2), Vector3.ZERO, 0.025, 0.0, 0.0, 60)
			K.mark(w, "center", Vector3.ZERO)
			K.mark(w, "rim", Vector3(R, 0, 0))
	return w

## Hover pad: a chunky puck with a glowing underside and a soft beam (cyan for the Hover Tank, pink for the Jet Bike).
static func thruster(c := K.CYAN) -> Node3D:
	var t := Node3D.new()
	K.lathe(t, K.anod(K.VIOLET2), K.pill_profile(0.36, 0.26, 0.1), Vector3(0, 0.0, 0), Vector3.ZERO, 64)
	K.torus(t, K.chrome(), Vector3(0, -0.02, 0), 0.34, 0.42, Vector3.ZERO, 64, 12)
	K.cyl(t, K.glow(c, 2.8), Vector3(0, -0.13, 0), 0.26, 0.3, 0.04, Vector3.ZERO, 48)
	K.ball(t, K.glow(c.lerp(Color.WHITE, 0.75), 2.0), Vector3(0, -0.14, 0), Vector3(0.36, 0.1, 0.36), Vector3.ZERO, 32)
	K.cyl(t, K.beam(c, 1.5, 0.5, -0.5), Vector3(0, -0.3, 0), 0.27, 0.33, 0.32, Vector3.ZERO, 48)
	K.ball(t, K.gold(), Vector3(0, 0.14, 0), Vector3(0.14, 0.08, 0.14), Vector3.ZERO, 24)
	K.mark(t, "center", Vector3(0, 0.0, 0))
	K.mark(t, "rim", Vector3(0.3, 0.0, 0))
	return t

# ------------------------------------------------------------------ 7. Moon Buggy: open space buggy with a roll cage and a dish
static func _buggy() -> Node3D:
	var r := Node3D.new()
	var R := 0.72
	var wx := [-1.4, 1.4]
	var shell := K.candy(Color("F2F4FF"), 0.24)
	var orange := K.candy(Color("FF8A2B"), 0.26)
	K.box(r, shell, Vector3(0, 1.1, 0), Vector3(3.5, 0.62, 1.7), 0.26, Vector3.ZERO, Vector2(0.92, 0.95))
	K.box(r, orange, Vector3(0, 0.84, 0), Vector3(3.3, 0.22, 1.76), 0.1)
	K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(0, 1.42, 0), Vector3(3.2, 0.12, 1.74), 0.05)
	for x in wx:
		well(r, Vector3(x, R, 0.9), R + 0.08, 0.92, orange, 0.07)
	# roll cage arching over the seat
	for z in [-0.62, 0.62]:
		K.tube(r, K.chrome(), K.spline([Vector3(-1.5, 1.4, z), Vector3(-1.3, 2.4, z), Vector3(-0.55, 2.62, z), Vector3(0.0, 2.35, z), Vector3(0.1, 1.45, z)], 12), 0.06, 12)
	K.tube(r, K.chrome(), PackedVector3Array([Vector3(-0.55, 2.62, -0.62), Vector3(-0.55, 2.62, 0.62)]), 0.06, 12)
	# dish antenna on a mast at the back
	K.cyl(r, K.silver(), Vector3(1.5, 1.95, -0.5), 0.04, 0.05, 1.1, Vector3.ZERO, 16)
	var dish := K.group(r, Vector3(1.5, 2.55, -0.5), Vector3(0, 0, 32))
	K.lathe(dish, K.candy(K.WHITE, 0.25), PackedVector2Array([Vector2(0, 0), Vector2(0.2, 0.02), Vector2(0.4, 0.1), Vector2(0.48, 0.18), Vector2(0.44, 0.19), Vector2(0.18, 0.08), Vector2(0, 0.06)]), Vector3.ZERO, Vector3.ZERO, 48)
	K.cyl(dish, K.silver(), Vector3(0, 0.16, 0), 0.02, 0.02, 0.3, Vector3.ZERO, 12)
	K.ball(dish, K.glow(K.CYAN, 2.2), Vector3(0, 0.32, 0), Vector3.ONE * 0.11, Vector3.ZERO, 16)
	# side stripes, bumper and lamps
	K.box(r, K.candy(K.CYAN, 0.25), Vector3(0.0, 1.12, 0.86), Vector3(2.2, 0.1, 0.04), 0.03)
	K.capsule(r, K.chrome(), Vector3(-1.84, 0.98, 0), 0.1, 1.6, Vector3(90, 0, 0))
	lamp(r, Vector3(-1.74, 1.22, 0.6), Vector3(-0.75, 0.1, 0.65), 0.14, Color(0.75, 0.97, 1.0), K.chrome())
	lamp(r, Vector3(1.75, 1.2, 0.6), Vector3(0.75, 0.1, 0.65), 0.1, K.CORAL, K.chrome())
	cockpit(r, Vector3(-0.78, 1.55, 0.0), 0.62, K.gold())
	socket(r, Vector3(0.75, 1.5, 0.0), K.candy(K.VIOLET2, 0.3), K.gold())
	wheel_marks(r, wx, R, 1.02)
	return r

## Stadium outline (two half circles joined by straight runs), counter-clockwise.
static func _stadium(half: float, rad: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := -PI * 0.5 + PI * float(i) / float(n - 1)
		pts.append(Vector2(half + cos(a) * rad, sin(a) * rad))
	for i in n:
		var a := PI * 0.5 + PI * float(i) / float(n - 1)
		pts.append(Vector2(-half + cos(a) * rad, sin(a) * rad))
	return pts

# ------------------------------------------------------------------ 8. Tread Tank: armoured tank on a rubber track
static func _tank() -> Node3D:
	var r := Node3D.new()
	var R := 0.36
	var cy := 0.5
	var wx := [-1.26, -0.42, 0.42, 1.26]
	var hull := K.pattern(4, Color("3FB984"), K.VIOLET2, {"col_c": K.GOLD, "ec": Vector2(0.55, -0.08), "er": 0.25, "zmin": 0.6, "rough": 0.28, "dir": Vector3(0, 0.0, 0.0)})
	var armor := K.candy(Color("2E8F67"), 0.3)
	var rub := K.rubber(Color("2C2348"))
	# track belts (near and far side) with lugs on the near one
	for z in [0.8, -0.8]:
		K.puff(r, rub, [_stadium(1.62, 0.5, 48), K.reverse(_stadium(1.62, 0.39, 48))], Vector3(0, cy, z), Vector3.ZERO, 0.05, 0.0, 0.0, 120)
	for i in 14:
		var x := -1.6 + i * (3.2 / 13.0)
		for yy in [cy + 0.5, cy - 0.5]:
			K.box(r, rub, Vector3(x, yy, 0.8), Vector3(0.1, 0.09, 0.34), 0.03)
	# sprockets at both ends of the track
	for sx in [-1.0, 1.0]:
		K.puff(r, K.gold(), [K.gear_pts(9, 0.3, 0.22, 0.5)], Vector3(sx * 1.62, cy, 0.84), Vector3.ZERO, 0.03, 0.06, 0.0, 90)
	# hull: fender plate over the tracks, armoured body, turret ring
	K.box(r, armor, Vector3(0, 1.12, 0), Vector3(3.95, 0.3, 1.95), 0.12)
	K.box(r, hull, Vector3(0, 1.55, 0), Vector3(3.5, 0.62, 1.62), 0.26, Vector3.ZERO, Vector2(0.88, 0.9))
	K.lathe(r, armor, PackedVector2Array([Vector2(0, 0), Vector2(0.74, 0), Vector2(0.78, 0.1), Vector2(0.7, 0.34), Vector2(0.52, 0.46), Vector2(0, 0.48)]), Vector3(0.45, 1.82, 0), Vector3.ZERO, 64)
	for i in 4:
		K.ball(r, K.gold(), Vector3(-1.2 + i * 0.8, 1.12, 0.98), Vector3(0.1, 0.1, 0.06), Vector3.ZERO, 16)
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 4)], Vector3(-0.35, 1.55, 0.82), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	lamp(r, Vector3(-1.78, 1.5, 0.58), Vector3(-0.75, 0.1, 0.65), 0.13, Color(0.75, 0.97, 1.0), K.chrome())
	cockpit(r, Vector3(-1.02, 2.02, 0.0), 0.6, K.gold())
	socket(r, Vector3(0.45, 2.3, 0.0), armor, K.gold())
	for i in wx.size():
		K.mark(r, "wheel%d" % i, Vector3(wx[i], cy, 0.98))
		K.mark(r, "wheel%d_top" % i, Vector3(wx[i], cy + R, 0.98))
	K.mark(r, "ground", Vector3(0, 0, 0.98))
	return r

# ------------------------------------------------------------------ 9. Blaze Rig: red fire-rescue truck with a ladder and siren
static func _rig() -> Node3D:
	var r := Node3D.new()
	var R := 0.56
	var wx := [-1.45, 0.62, 1.55]
	var red := K.candy(Color("E83B3B"), 0.24)
	var white := K.candy(K.WHITE, 0.24)
	K.box(r, K.candy(K.NIGHT, 0.45, 0.4), Vector3(0.05, 0.8, 0), Vector3(4.3, 0.3, 1.5), 0.12)
	K.box(r, red, Vector3(0.62, 1.45, 0), Vector3(2.95, 1.22, 1.75), 0.3, Vector3.ZERO, Vector2(0.96, 0.95))
	K.box(r, red, Vector3(-1.45, 1.36, 0), Vector3(1.4, 1.08, 1.7), 0.36, Vector3.ZERO, Vector2(0.84, 0.9))
	K.box(r, white, Vector3(0.6, 1.2, 0.0), Vector3(3.0, 0.16, 1.8), 0.06)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(0.6, 1.95, 0.0), Vector3(3.0, 0.1, 1.8), 0.04)
	for i in 3:
		K.box(r, K.chrome(), Vector3(-0.2 + i * 0.75, 1.5, 0.87), Vector3(0.6, 0.5, 0.05), 0.08)
	for x in wx:
		well(r, Vector3(x, R, 0.9), R + 0.08, 0.95, white, 0.06)
	# ladder on the roof behind the hose socket
	for z in [-0.4, 0.4]:
		K.tube(r, K.chrome(), PackedVector3Array([Vector3(1.0, 2.12, z), Vector3(2.15, 2.4, z)]), 0.05, 10)
	for i in 5:
		var t := float(i) / 4.0
		var p := Vector3(1.0, 2.12, 0).lerp(Vector3(2.15, 2.4, 0), t)
		K.tube(r, K.chrome(), PackedVector3Array([p + Vector3(0, 0, -0.4), p + Vector3(0, 0, 0.4)]), 0.032, 8)
	# siren lights on the cab roof
	K.box(r, K.glow(Color("FF3B3B"), 2.4), Vector3(-1.85, 1.98, 0.32), Vector3(0.3, 0.16, 0.3), 0.06)
	K.box(r, K.glow(Color("3B8BFF"), 2.4), Vector3(-1.85, 1.98, -0.32), Vector3(0.3, 0.16, 0.3), 0.06)
	K.capsule(r, K.chrome(), Vector3(-2.18, 0.98, 0), 0.11, 1.5, Vector3(90, 0, 0))
	lamp(r, Vector3(-2.08, 1.3, 0.55), Vector3(-0.8, 0.1, 0.6), 0.14, Color(1.0, 0.95, 0.75), K.chrome())
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 4)], Vector3(-1.45, 1.35, 0.86), Vector3.ZERO, 0.04, 0.0, 0.0, 60)
	cockpit(r, Vector3(-1.15, 2.05, 0.0), 0.56, K.gold())
	socket(r, Vector3(0.35, 2.02, 0.0), red, K.gold())
	wheel_marks(r, wx, R, 1.0)
	return r

# ------------------------------------------------------------------ 10. Jet Bike: sleek hover bike on two pink thrusters
static func _bike() -> Node3D:
	var r := Node3D.new()
	var skin := K.pattern(2, K.MAGENTA, K.WHITE, {"dir": Vector3(0, -1, 0), "offset": -0.1, "rough": 0.22})
	var fus := K.group(r, Vector3(0.0, 1.22, 0), Vector3(0, 0, -90))
	K.lathe(fus, skin, PackedVector2Array([Vector2(0, -2.0), Vector2(0.24, -1.92), Vector2(0.44, -1.65), Vector2(0.57, -1.05), Vector2(0.62, 0.0), Vector2(0.6, 1.2), Vector2(0.5, 1.68), Vector2(0.4, 1.85), Vector2(0, 1.85)]), Vector3.ZERO, Vector3.ZERO, 72, Vector3(1.0, 1.0, 0.85))
	K.torus(fus, K.gold(), Vector3(0, 0.55, 0), 0.58, 0.65, Vector3.ZERO, 72, 12)
	# underside wing plate that holds the thrusters
	K.box(r, K.candy(K.VIOLET2, 0.3), Vector3(0.0, 0.78, 0.2), Vector3(3.0, 0.18, 1.3), 0.09)
	# exhaust nozzle + glow
	K.lathe(r, K.chrome(), PackedVector2Array([Vector2(0.32, 0.0), Vector2(0.38, 0.0), Vector2(0.48, 0.35), Vector2(0.48, 0.35), Vector2(0.4, 0.35), Vector2(0.3, 0.05)]), Vector3(1.82, 1.22, 0), Vector3(0, 0, -90), 48)
	K.ball(r, K.glow(K.MAGENTA, 2.4), Vector3(2.25, 1.22, 0), Vector3(0.55, 0.48, 0.48), Vector3.ZERO, 32)
	K.ball(r, K.glow(Color(1, 0.85, 0.95), 2.0), Vector3(2.1, 1.22, 0), Vector3(0.32, 0.32, 0.32), Vector3.ZERO, 24)
	# tail fin + speed stripes
	var fin := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.72, 0), Vector2(0.92, 0.62), Vector2(0.46, 0.66)]), 0.1, 6)
	K.puff(r, K.candy(K.VIOLET2, 0.28), [fin], Vector3(1.0, 1.7, 0.0), Vector3.ZERO, 0.06, 0.02, 0.0, 70)
	K.box(r, K.glow(K.CYAN, 1.8), Vector3(-0.3, 1.0, 0.56), Vector3(1.8, 0.05, 0.05), 0.02)
	lamp(r, Vector3(-1.84, 1.24, 0.32), Vector3(-0.85, 0.0, 0.5), 0.12, Color(0.75, 0.97, 1.0), K.chrome())
	cockpit(r, Vector3(-0.6, 1.78, 0.0), 0.6, K.gold())
	socket(r, Vector3(0.62, 1.78, 0.0), K.candy(K.VIOLET2, 0.3), K.gold(), 0.42)
	var R := 0.3
	for i in 2:
		var x: float = [-1.12, 1.12][i]
		K.mark(r, "wheel%d" % i, Vector3(x, 0.48, 0.35))
		K.mark(r, "wheel%d_top" % i, Vector3(x, 0.48 + R, 0.35))
	K.mark(r, "ground", Vector3(0, -0.05, 0.35))
	return r
