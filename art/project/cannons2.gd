## Blobfall cannons 10-30 (the data-driven cannons of game/core/weapons.gd). Same conventions as cannons.gd:
## pointing up (+Y), pivot = bottom centre, muzzle = top centre. cannons.gd calls build() for these ids.
extends RefCounted

const K = preload("res://kit.gd")
const C1 = preload("res://cannons.gd")

static func build(id: String) -> Node3D:
	var r := Node3D.new()
	match id:
		"scatter_gun":
			_scatter(r)
		"burst_rifle":
			_burst(r)
		"wave_gun":
			_wave(r)
		"flame_jet":
			_flame(r)
		"boomerang":
			_boomerang(r)
		"star_thrower":
			_stars(r)
		"acid_spitter":
			_acid(r)
		"bubble_mortar":
			_mortar(r)
		"spiral_blaster":
			_spiral(r)
		"star_sniper":
			_sniper(r)
		"rail_gun":
			_rail(r)
		"swarm_launcher":
			_swarm(r)
		"prism_beam":
			_prism(r)
		"thunder_cannon":
			_thunder(r)
		"shrapnel_cannon":
			_shrapnel(r)
		"cryo_storm":
			_cryo(r)
		"inferno":
			_inferno(r)
		"void_launcher":
			_void(r)
		"sun_lance":
			_sun(r)
		"meteor_gun":
			_meteor(r)
		_:
			_rainbow(r)
	return r

## Rounded housing on the collar: a squat dome in `mat` with an accent band.
static func dome(r: Node3D, mat: Material, accent: Material, top := 1.0) -> void:
	K.lathe(r, mat, PackedVector2Array([Vector2(0.0, 0.26), Vector2(0.56, 0.26), Vector2(0.65, 0.38), Vector2(0.67, 0.6), Vector2(0.58, top - 0.16), Vector2(0.4, top - 0.04), Vector2(0.0, top)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, accent, Vector3(0, 0.56, 0), 0.62, 0.69, Vector3.ZERO, 64, 12)

static func crystal(c: Color, emit := 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.05
	m.metallic_specular = 1.0
	m.clearcoat_enabled = true
	m.clearcoat = 1.0
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = emit
	m.rim_enabled = true
	m.rim = 0.5
	return m

# ------------------------------------------------------------------ Scatter Gun: brass blunderbuss with a flared mouth
static func _scatter(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(Color("A8703F"), 0.4, 0.4), K.brass())
	K.lathe(r, K.brass(), PackedVector2Array([Vector2(0.0, 0.85), Vector2(0.24, 0.85), Vector2(0.22, 1.6), Vector2(0.3, 1.9), Vector2(0.48, 2.2), Vector2(0.52, 2.28), Vector2(0.44, 2.3), Vector2(0.3, 2.12), Vector2(0.0, 2.05)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.cyl(r, K.hole(), Vector3(0, 2.2, 0), 0.38, 0.38, 0.04, Vector3.ZERO, 40)
	for y in [1.15, 1.45]:
		K.torus(r, K.candy(Color("6E4426"), 0.4), Vector3(0, y, 0), 0.22, 0.29, Vector3.ZERO, 40, 10)
	K.mark(r, "muzzle", Vector3(0, 2.3, 0))

# ------------------------------------------------------------------ Burst Rifle: squared barrel with three charge cells and a side magazine
static func _burst(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 0.7, 0), Vector3(1.05, 0.8, 0.85), 0.28)
	K.box(r, K.candy(Color("1F4FD6"), 0.24), Vector3(0.55, 0.6, 0), Vector3(0.3, 0.7, 0.5), 0.1)
	K.box(r, K.anod(Color("1F4FD6")), Vector3(0, 1.75, 0), Vector3(0.42, 1.6, 0.42), 0.12)
	for i in 3:
		K.box(r, K.glow(K.CYAN, 2.6), Vector3(0, 1.3 + i * 0.32, 0.18), Vector3(0.32, 0.12, 0.1), 0.04)
	K.box(r, K.chrome(), Vector3(0, 2.6, 0), Vector3(0.5, 0.16, 0.5), 0.06)
	K.cyl(r, K.hole(), Vector3(0, 2.69, 0), 0.12, 0.12, 0.02, Vector3.ZERO, 20)
	K.mark(r, "muzzle", Vector3(0, 2.72, 0))

# ------------------------------------------------------------------ Wave Gun: barrel wrapped in a glowing sine coil
static func _wave(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.WHITE, 0.24), K.candy(Color("7CFF8A"), 0.26))
	K.lathe(r, K.anod(Color("2E8F67")), C1.barrel_prof(0.3, 0.26, 0.85, 2.5, 0.08, 0.17), Vector3.ZERO, Vector3.ZERO, 48)
	var pts := PackedVector3Array()
	for i in 121:
		var t := float(i) / 120.0
		var y := 1.0 + t * 1.35
		pts.append(Vector3(sin(t * TAU * 3.0) * 0.34, y, cos(t * TAU * 3.0) * 0.34))
	K.tube(r, K.glow(Color("7CFF8A"), 2.4), pts, 0.045, 10)
	K.ball(r, K.glow(Color("B6FF6A"), 3.0), Vector3(0, 2.52, 0), Vector3(0.3, 0.08, 0.3), Vector3.ZERO, 24)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))

# ------------------------------------------------------------------ Flame Jet: fuel tank and a nozzle with a pilot flame
static func _flame(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.ball(r, K.candy(Color("FF6A1F"), 0.26), Vector3(0, 0.85, 0), Vector3(1.2, 1.15, 1.0), Vector3.ZERO, 48)
	K.torus(r, K.chrome(), Vector3(0, 0.85, 0), 0.56, 0.62, Vector3.ZERO, 64, 10)
	K.puff(r, K.candy(K.GOLD, 0.25), [K.fillet(PackedVector2Array([Vector2(0, -0.2), Vector2(0.14, 0.05), Vector2(0.05, 0.05), Vector2(0.1, 0.25), Vector2(-0.12, -0.02), Vector2(-0.02, -0.02)]), 0.02, 2)], Vector3(0, 0.85, 0.5), Vector3.ZERO, 0.03, 0.0, 0.0, 40)
	K.cyl(r, K.chrome(), Vector3(0, 1.75, 0), 0.16, 0.2, 0.9, Vector3.ZERO, 32)
	K.lathe(r, K.candy(K.NIGHT, 0.4, 0.5), PackedVector2Array([Vector2(0.18, 2.15), Vector2(0.3, 2.3), Vector2(0.32, 2.4), Vector2(0.2, 2.4), Vector2(0.14, 2.25)]), Vector3.ZERO, Vector3.ZERO, 32)
	K.ball(r, K.glow(Color("FFB347"), 3.0), Vector3(0, 2.52, 0), Vector3(0.24, 0.36, 0.24), Vector3.ZERO, 24)
	K.mark(r, "muzzle", Vector3(0, 2.55, 0))

# ------------------------------------------------------------------ Boomerang: launcher arm holding a big orange boomerang
static func _boomerang(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.WHITE, 0.24), K.candy(K.CORAL, 0.26), 1.05)
	K.cyl(r, K.anod(K.VIOLET2), Vector3(0, 1.35, 0), 0.14, 0.18, 0.7, Vector3.ZERO, 24)
	var v := K.fillet(PackedVector2Array([Vector2(-0.8, 0.25), Vector2(-0.55, 0.35), Vector2(0.0, 0.0), Vector2(0.55, 0.35), Vector2(0.8, 0.25), Vector2(0.0, -0.25)]), 0.08, 5)
	K.puff(r, K.candy(Color("FF8A2B"), 0.24), [v], Vector3(0, 1.95, 0), Vector3.ZERO, 0.08, 0.04, 0.02, 90)
	K.puff(r, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.12, 0.05), 0.02, 3)], Vector3(0, 1.95, 0.12), Vector3.ZERO, 0.02, 0.0, 0.0, 40)
	K.mark(r, "muzzle", Vector3(0, 2.3, 0))

# ------------------------------------------------------------------ Star Thrower: slotted launcher with a golden star ready to fly
static func _stars(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, K.candy(Color("FFC226"), 0.26), Vector3(0, 1.0, 0), Vector3(1.15, 1.45, 0.86), 0.38, Vector3.ZERO, Vector2(0.9, 1.0))
	K.box(r, K.hole(), Vector3(0, 1.76, 0), Vector3(0.95, 0.1, 0.32), 0.04)
	var star := K.group(r, Vector3(0, 2.0, 0))
	K.puff(star, K.gold(), [K.fillet(K.star_pts(5, 0.58, 0.26), 0.05, 4)], Vector3.ZERO, Vector3.ZERO, 0.06, 0.04, 0.03, 90)
	K.ball(star, K.glow(Color("FFF27A"), 2.6), Vector3(0, 0, 0.08), Vector3(0.2, 0.2, 0.06), Vector3.ZERO, 16)
	for sx in [-1.0, 1.0]:
		K.ball(r, K.candy(K.MAGENTA, 0.26), Vector3(sx * 0.6, 1.0, 0.0), Vector3(0.22, 0.5, 0.4), Vector3.ZERO, 24)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))

# ------------------------------------------------------------------ Acid Spitter: glass tank of green goo feeding a short nozzle
static func _acid(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.cyl(r, K.chrome(), Vector3(0, 0.38, 0), 0.5, 0.5, 0.12, Vector3.ZERO, 40)
	K.ball(r, K.glow(Color("7CFF5A"), 1.4, Color("5ED11F")), Vector3(0, 0.98, 0), Vector3(0.82, 0.82, 0.82), Vector3.ZERO, 40)
	K.ball(r, K.glass(Color(0.75, 1.0, 0.8), 0.06, 0.5), Vector3(0, 1.0, 0), Vector3(1.02, 1.12, 1.02), Vector3.ZERO, 48)
	for i in 3:
		K.ball(r, K.glow(Color("D8FFB0"), 2.0), Vector3(-0.15 + i * 0.15, 0.85 + i * 0.12, 0.3), Vector3.ONE * 0.08, Vector3.ZERO, 12)
	K.cyl(r, K.chrome(), Vector3(0, 1.6, 0), 0.24, 0.24, 0.1, Vector3.ZERO, 32)
	K.lathe(r, K.anod(Color("2E8F67")), C1.barrel_prof(0.18, 0.15, 1.6, 2.3, 0.07, 0.1), Vector3.ZERO, Vector3.ZERO, 40)
	K.ball(r, K.glow(Color("9CF56A"), 3.0), Vector3(0, 2.3, 0), Vector3(0.22, 0.08, 0.22), Vector3.ZERO, 16)
	K.mark(r, "muzzle", Vector3(0, 2.36, 0))

# ------------------------------------------------------------------ Bubble Mortar: fat pink mortar tube blowing bubbles
static func _mortar(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.WHITE, 0.24), K.candy(K.MAGENTA, 0.26), 0.9)
	K.lathe(r, K.candy(Color("FF8CCB"), 0.24), PackedVector2Array([Vector2(0.0, 0.8), Vector2(0.42, 0.8), Vector2(0.5, 1.0), Vector2(0.52, 1.75), Vector2(0.6, 1.82), Vector2(0.6, 1.95), Vector2(0.44, 1.95), Vector2(0.44, 1.6), Vector2(0.0, 1.6)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, K.gold(), Vector3(0, 1.3, 0), 0.5, 0.56, Vector3.ZERO, 64, 10)
	for p in [Vector3(0.12, 2.2, 0.1), Vector3(-0.2, 2.45, 0.0), Vector3(0.18, 2.7, -0.1)]:
		K.ball(r, K.glass(Color(1.0, 0.85, 0.95), 0.05, 0.6), p, Vector3.ONE * (0.42 - (p.y - 2.2) * 0.35), Vector3.ZERO, 32)
	K.mark(r, "muzzle", Vector3(0, 1.98, 0))

# ------------------------------------------------------------------ Spiral Blaster: candy-swirl barrel on a magenta dome
static func _spiral(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.MAGENTA, 0.24), K.candy(K.WHITE, 0.25))
	var swirl := K.pattern(1, K.WHITE, Color("FF5FD8"), {"freq": 4.0, "twist": 10.0, "rough": 0.22})
	K.lathe(r, swirl, C1.barrel_prof(0.34, 0.28, 0.85, 2.55, 0.09, 0.18), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, K.glow(Color("FF5FD8"), 2.4), Vector3(0, 2.4, 0), 0.3, 0.36, Vector3.ZERO, 48, 10)
	K.mark(r, "muzzle", Vector3(0, 2.66, 0))

# ------------------------------------------------------------------ Star Sniper: long thin barrel with a scope
static func _sniper(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 0.75, 0), Vector3(0.9, 0.9, 0.8), 0.3)
	K.lathe(r, K.anod(K.VIOLET2), C1.barrel_prof(0.16, 0.13, 1.1, 3.05, 0.05, 0.08), Vector3.ZERO, Vector3.ZERO, 40)
	K.cyl(r, K.gold(), Vector3(0, 2.95, 0), 0.17, 0.17, 0.12, Vector3.ZERO, 24)
	var scope := K.group(r, Vector3(0.36, 1.5, 0))
	K.cyl(scope, K.candy(K.NIGHT, 0.3, 0.6), Vector3.ZERO, 0.11, 0.11, 0.8, Vector3.ZERO, 24)
	K.ball(scope, K.glow(Color("FF3B5C"), 2.4), Vector3(0, 0.42, 0), Vector3(0.18, 0.06, 0.18), Vector3.ZERO, 16)
	K.box(r, K.chrome(), Vector3(0.22, 1.5, 0), Vector3(0.2, 0.1, 0.1), 0.03)
	K.puff(r, K.gold(), [K.fillet(K.star_pts(5, 0.16, 0.07), 0.02, 3)], Vector3(0, 0.78, 0.42), Vector3.ZERO, 0.03, 0.0, 0.0, 50)
	K.mark(r, "muzzle", Vector3(0, 3.04, 0))

# ------------------------------------------------------------------ Rail Gun: twin rails with an energy channel between them
static func _rail(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, K.candy(K.NIGHT, 0.3, 0.6), Vector3(0, 0.7, 0), Vector3(1.1, 0.8, 0.86), 0.26)
	for sx in [-1.0, 1.0]:
		K.box(r, K.anod(K.VIOLET2), Vector3(sx * 0.24, 1.8, 0), Vector3(0.16, 2.0, 0.42), 0.06)
		for i in 4:
			K.box(r, K.chrome(), Vector3(sx * 0.33, 1.1 + i * 0.45, 0), Vector3(0.06, 0.16, 0.46), 0.02)
	K.box(r, K.glow(Color("8FF0FF"), 3.0), Vector3(0, 1.8, 0), Vector3(0.16, 1.9, 0.12), 0.05)
	K.mark(r, "muzzle", Vector3(0, 2.82, 0))

# ------------------------------------------------------------------ Swarm Launcher: honeycomb of tiny missile tubes
static func _swarm(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.cyl(r, K.chrome(), Vector3(0, 0.42, 0), 0.24, 0.3, 0.3, Vector3.ZERO, 32)
	K.box(r, K.candy(Color("FF8A2B"), 0.26), Vector3(0, 1.12, 0), Vector3(1.4, 1.36, 1.0), 0.32)
	var nose := K.pattern(2, K.WHITE, Color("FF2E4D"), {"dir": Vector3(0, -1, 0), "offset": -0.06, "rough": 0.22})
	for ix in 3:
		for iz in 2:
			var c := Vector3(-0.42 + ix * 0.42, 0, -0.18 + iz * 0.36)
			K.cyl(r, K.anod(K.VIOLET2), c + Vector3(0, 1.88, 0), 0.15, 0.15, 0.2, Vector3.ZERO, 24)
			K.lathe(r, nose, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.09, 0.12), Vector2(0.05, 0.2), Vector2(0.0, 0.24)]), c + Vector3(0, 1.95 + (0.06 if iz == 0 else 0.0), 0), Vector3.ZERO, 20)
	K.puff(r, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.18, 0.08), 0.02, 3)], Vector3(0, 1.05, 0.51), Vector3.ZERO, 0.03, 0.0, 0.0, 50)
	K.mark(r, "muzzle", Vector3(0, 2.28, 0))

# ------------------------------------------------------------------ Prism Beam: triangular crystal prism held over a glowing ring
static func _prism(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.silver())
	dome(r, K.candy(K.WHITE, 0.22), K.glow(Color("9FF0FF"), 2.2))
	K.cyl(r, K.anod(K.VIOLET2), Vector3(0, 1.2, 0), 0.2, 0.26, 0.5, Vector3.ZERO, 24)
	K.put(r, K.gem_mesh(3, 0.5, 0.5, 0.9), crystal(Color(0.85, 0.95, 1.0), 0.6), Vector3(0, 1.95, 0), Vector3(0, 0, 0), Vector3(0.6, 1.2, 0.6))
	for i in 3:
		var a := TAU * i / 3.0
		K.ball(r, K.glow([Color("9FF0FF"), Color("FF9AD0"), Color("FFE45C")][i], 2.6), Vector3(cos(a) * 0.4, 1.5, sin(a) * 0.4), Vector3.ONE * 0.12, Vector3.ZERO, 12)
	K.mark(r, "muzzle", Vector3(0, 2.75, 0))

# ------------------------------------------------------------------ Thunder Cannon: chunky barrel with a lightning emblem and a storm orb
static func _thunder(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(Color("2B3A8A"), 0.26), K.gold())
	K.lathe(r, K.anod(Color("2A6FE0")), C1.barrel_prof(0.42, 0.38, 0.85, 2.2, 0.1, 0.26), Vector3.ZERO, Vector3.ZERO, 48)
	var bolt := K.fillet(PackedVector2Array([Vector2(0.05, 0.4), Vector2(-0.18, 0.0), Vector2(0.0, 0.0), Vector2(-0.08, -0.4), Vector2(0.2, 0.06), Vector2(0.02, 0.06)]), 0.02, 2)
	K.puff(r, K.candy(K.GOLD, 0.25), [bolt], Vector3(0, 1.45, 0.4), Vector3.ZERO, 0.04, 0.0, 0.0, 50)
	K.ball(r, K.glow(Color("9FE8FF"), 3.0), Vector3(0, 2.38, 0), Vector3.ONE * 0.5, Vector3.ZERO, 32)
	K.torus(r, K.glow(K.CYAN, 2.4), Vector3(0, 2.38, 0), 0.32, 0.36, Vector3(70, 0, 25), 48, 8)
	K.mark(r, "muzzle", Vector3(0, 2.65, 0))

# ------------------------------------------------------------------ Shrapnel Cannon: heavy barrel loaded with a spiky shell
static func _shrapnel(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, K.candy(Color("8A93B5"), 0.3), Vector3(0, 0.75, 0), Vector3(1.15, 0.9, 0.9), 0.3)
	K.lathe(r, K.anod(K.NIGHT, 0.4), C1.barrel_prof(0.4, 0.36, 0.95, 2.15, 0.1, 0.26), Vector3.ZERO, Vector3.ZERO, 48)
	K.ball(r, K.candy(K.GOLD, 0.25), Vector3(0, 2.32, 0), Vector3.ONE * 0.5, Vector3.ZERO, 32)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0.6, sin(a)).normalized()
		K.cyl(r, K.candy(K.GOLD, 0.25), Vector3(0, 2.32, 0) + d * 0.3, 0.0, 0.08, 0.2, Vector3(rad_to_deg(asin(d.z)), 0, -rad_to_deg(atan2(d.x, d.y))), 12)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))

# ------------------------------------------------------------------ Cryo Storm: snowflake of ice crystals on a frosted dome
static func _cryo(r: Node3D) -> void:
	C1.collar(r, K.anod(Color("2A6FE0")), K.silver())
	dome(r, K.candy(Color("DFF6FF"), 0.22), K.glow(Color(0.7, 0.97, 1.0), 2.4))
	var ice := crystal(Color(0.72, 0.94, 1.0), 0.5)
	K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), ice, Vector3(0, 1.85, 0), Vector3(0, 30, 0), Vector3(0.36, 1.1, 0.36))
	for i in 4:
		var a := -50.0 + i * 33.3
		K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), ice, Vector3(sin(deg_to_rad(a)) * 0.5, 1.35, 0.0), Vector3(0, 0, -a), Vector3(0.2, 0.6, 0.2))
	K.ball(r, K.glow(Color(0.9, 1.0, 1.0), 3.0), Vector3(0, 1.9, 0.12), Vector3(0.12, 0.3, 0.06), Vector3.ZERO, 16)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))

# ------------------------------------------------------------------ Inferno: furnace with glowing vents and a wide fire barrel
static func _inferno(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	K.ball(r, K.candy(Color("3A2230"), 0.4, 0.5), Vector3(0, 0.95, 0), Vector3(1.3, 1.2, 1.1), Vector3.ZERO, 48)
	for i in 3:
		K.box(r, K.glow(Color("FF6A1F"), 2.8), Vector3(-0.25 + i * 0.25, 0.95, 0.52), Vector3(0.1, 0.42, 0.06), 0.03)
	K.lathe(r, K.copper(), PackedVector2Array([Vector2(0.0, 1.4), Vector2(0.3, 1.4), Vector2(0.34, 1.9), Vector2(0.46, 2.25), Vector2(0.5, 2.35), Vector2(0.42, 2.36), Vector2(0.36, 2.2), Vector2(0.0, 2.1)]), Vector3.ZERO, Vector3.ZERO, 48)
	K.ball(r, K.glow(Color("FF8A2B"), 3.0), Vector3(0, 2.3, 0), Vector3(0.6, 0.2, 0.6), Vector3.ZERO, 24)
	K.ball(r, K.glow(Color("FFE08A"), 3.0), Vector3(0, 2.42, 0), Vector3(0.3, 0.3, 0.3), Vector3.ZERO, 16)
	K.mark(r, "muzzle", Vector3(0, 2.45, 0))

# ------------------------------------------------------------------ Void Launcher: dark orb circled by violet rings
static func _void(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.silver())
	K.cyl(r, K.anod(K.VIOLET2), Vector3(0, 0.7, 0), 0.3, 0.45, 0.8, Vector3.ZERO, 40)
	K.ball(r, K.candy(Color("120826"), 0.2, 0.9), Vector3(0, 1.75, 0), Vector3.ONE * 1.1, Vector3.ZERO, 48)
	K.ball(r, K.glow(Color("B58CFF"), 2.4), Vector3(-0.15, 1.92, 0.42), Vector3.ONE * 0.16, Vector3.ZERO, 16)
	for i in 3:
		K.torus(r, K.glow([Color("B58CFF"), Color("7A3DFF"), Color("FF5FD8")][i], 2.2), Vector3(0, 1.75, 0), 0.7 + i * 0.06, 0.75 + i * 0.06, Vector3(70 - i * 30, i * 50, 20 + i * 25), 64, 8)
	K.mark(r, "muzzle", Vector3(0, 2.4, 0))

# ------------------------------------------------------------------ Sun Lance: golden lance in front of a sun disc
static func _sun(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.WHITE, 0.22), K.gold(), 0.95)
	K.puff(r, K.glow(Color("FFD24D"), 1.2, Color("FFC226")), [K.fillet(K.star_pts(12, 0.72, 0.5), 0.03, 3)], Vector3(0, 1.75, -0.1), Vector3.ZERO, 0.05, 0.0, 0.0, 120)
	K.lathe(r, K.gold(), PackedVector2Array([Vector2(0.0, 0.85), Vector2(0.22, 0.85), Vector2(0.18, 1.6), Vector2(0.1, 2.6), Vector2(0.0, 2.95)]), Vector3.ZERO, Vector3.ZERO, 40)
	K.torus(r, K.glow(Color("FFF2A0"), 2.6), Vector3(0, 1.75, 0), 0.2, 0.26, Vector3.ZERO, 40, 8)
	K.mark(r, "muzzle", Vector3(0, 2.95, 0))

# ------------------------------------------------------------------ Meteor Gun: targeting dish that calls meteors from the sky
static func _meteor(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(Color("3A2230"), 0.4, 0.5), K.candy(Color("FF8A2B"), 0.26))
	K.cyl(r, K.silver(), Vector3(0, 1.3, 0), 0.08, 0.1, 0.7, Vector3.ZERO, 16)
	var dish := K.group(r, Vector3(0, 1.65, 0), Vector3(0, 0, 0))
	K.lathe(dish, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0, 0), Vector2(0.4, 0.06), Vector2(0.7, 0.24), Vector2(0.76, 0.34), Vector2(0.68, 0.34), Vector2(0.38, 0.14), Vector2(0, 0.1)]), Vector3.ZERO, Vector3.ZERO, 48)
	K.cyl(dish, K.silver(), Vector3(0, 0.45, 0), 0.03, 0.03, 0.7, Vector3.ZERO, 12)
	K.ball(dish, K.glow(Color("FF8A3D"), 3.0), Vector3(0, 0.82, 0), Vector3.ONE * 0.24, Vector3.ZERO, 20)
	K.mark(r, "muzzle", Vector3(0, 2.5, 0))

# ------------------------------------------------------------------ Rainbow Ray: fan of five coloured gems on a white dome
static func _rainbow(r: Node3D) -> void:
	C1.collar(r, K.anod(K.VIOLET2), K.gold())
	dome(r, K.candy(K.WHITE, 0.22), K.gold())
	var cols := [Color("FF5F6D"), Color("FFB347"), Color("FFE45C"), Color("7CFF8A"), Color("7CC8FF")]
	for i in 5:
		var a := -36.0 + i * 18.0
		var p := Vector3(sin(deg_to_rad(a)) * 0.55, 1.0 + cos(deg_to_rad(a)) * 0.6, 0.0)
		K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), crystal(cols[i], 0.7), p, Vector3(0, 30, -a), Vector3(0.22, 0.7, 0.22))
	K.ball(r, K.glow(Color(1, 1, 1), 2.6), Vector3(0, 1.2, 0.2), Vector3.ONE * 0.22, Vector3.ZERO, 20)
	K.mark(r, "muzzle", Vector3(0, 2.4, 0))
