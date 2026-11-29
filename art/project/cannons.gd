## Blobfall cannons: thirty weapons pointing straight up (+Y). Pivot = bottom centre (y = 0), muzzle = top centre.
## Anchors: pivot, muzzle, muzzle_l / muzzle_r (twin spread side barrels).
extends RefCounted

const K = preload("res://kit.gd")

const IDS := ["blaster", "twin_spread", "pulse_laser", "ricochet", "rocket_pod", "gatling", "tesla_coil", "plasma_orb", "frost_shard", "scatter_gun", "burst_rifle", "wave_gun", "flame_jet", "boomerang", "star_thrower", "acid_spitter", "bubble_mortar", "spiral_blaster", "star_sniper", "rail_gun", "swarm_launcher", "prism_beam", "thunder_cannon", "shrapnel_cannon", "cryo_storm", "inferno", "void_launcher", "sun_lance", "meteor_gun", "rainbow_ray"]
## Cannons 10-30 are modelled in cannons2.gd.
const IDS2 := ["scatter_gun", "burst_rifle", "wave_gun", "flame_jet", "boomerang", "star_thrower", "acid_spitter", "bubble_mortar", "spiral_blaster", "star_sniper", "rail_gun", "swarm_launcher", "prism_beam", "thunder_cannon", "shrapnel_cannon", "cryo_storm", "inferno", "void_launcher", "sun_lance", "meteor_gun", "rainbow_ray"]
const PITCH := 12.0

static func run(lens, filt: String) -> void:
	for id in IDS:
		if filt != "" and not id.begins_with(filt):
			continue
		await lens.shoot(build(id), "cannons/" + id, {"pitch": PITCH, "px": 800, "margin": 0.03})

static func build(id: String) -> Node3D:
	if id in IDS2:
		return load("res://cannons2.gd").build(id)
	match id:
		"blaster":
			return _blaster()
		"twin_spread":
			return _twin()
		"pulse_laser":
			return _laser()
		"ricochet":
			return _ricochet()
		"gatling":
			return _gatling()
		"tesla_coil":
			return _tesla()
		"plasma_orb":
			return _plasma()
		"frost_shard":
			return _frost()
		_:
			return _rockets()

## Mount collar shared by every cannon (sits on the rover socket ring).
static func collar(r: Node3D, body: Material, ring: Material) -> void:
	K.lathe(r, body, PackedVector2Array([Vector2(0, 0.0), Vector2(0.4, 0.0), Vector2(0.46, 0.03), Vector2(0.5, 0.1), Vector2(0.5, 0.18), Vector2(0.46, 0.25), Vector2(0.36, 0.3), Vector2(0.0, 0.3)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, ring, Vector3(0, 0.15, 0), 0.47, 0.55, Vector3.ZERO, 64, 14)
	K.mark(r, "pivot", Vector3.ZERO)

static func barrel_prof(r0: float, r1: float, y0: float, y1: float, lip: float, inner: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0.0, y0), Vector2(r0, y0), Vector2(r0, y0 + 0.02), Vector2(r1, y1 - lip * 1.6), Vector2(r1 + lip, y1 - lip), Vector2(r1 + lip * 1.1, y1 - lip * 0.4), Vector2(r1 + lip * 0.8, y1), Vector2(inner, y1), Vector2(inner, y1), Vector2(inner, y1 - 0.25), Vector2(0.0, y1 - 0.25)])

# ------------------------------------------------------------------ Blaster: chunky barrel with cyan energy rings
static func _blaster() -> Node3D:
	var r := Node3D.new()
	var violet := K.anod(K.VIOLET2, 0.28)
	collar(r, violet, K.gold())
	# housing: a squat rounded dome with cheek pods
	K.lathe(r, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0.0, 0.26), Vector2(0.56, 0.26), Vector2(0.66, 0.38), Vector2(0.68, 0.6), Vector2(0.6, 0.84), Vector2(0.42, 0.98), Vector2(0.0, 1.04)]), Vector3.ZERO, Vector3.ZERO, 64)
	for sx in [-1.0, 1.0]:
		K.ball(r, K.candy(K.MAGENTA, 0.26), Vector3(sx * 0.66, 0.58, 0.05), Vector3(0.3, 0.42, 0.36), Vector3.ZERO, 32)
		K.ball(r, K.glow(K.CYAN, 2.2), Vector3(sx * 0.7, 0.6, 0.2), Vector3(0.1, 0.14, 0.08), Vector3.ZERO, 16)
	# barrel
	K.lathe(r, violet, barrel_prof(0.38, 0.34, 0.85, 2.62, 0.1, 0.24), Vector3.ZERO, Vector3.ZERO, 64)
	K.lathe(r, K.chrome(), PackedVector2Array([Vector2(0.37, 2.3), Vector2(0.46, 2.34), Vector2(0.5, 2.46), Vector2(0.5, 2.62), Vector2(0.45, 2.7), Vector2(0.27, 2.7), Vector2(0.27, 2.7), Vector2(0.27, 2.5)]), Vector3.ZERO, Vector3.ZERO, 64)
	for y in [1.28, 1.62, 1.96]:
		K.torus(r, K.glow(K.CYAN, 2.8), Vector3(0, y, 0), 0.33, 0.45, Vector3.ZERO, 64, 14)
		for dy in [-0.1, 0.1]:
			K.torus(r, K.silver(), Vector3(0, y + dy, 0), 0.34, 0.4, Vector3.ZERO, 64, 10)
	K.cyl(r, K.hole(), Vector3(0, 2.62, 0), 0.24, 0.24, 0.18, Vector3.ZERO, 40)
	K.ball(r, K.glow(K.CYAN, 3.0), Vector3(0, 2.64, 0), Vector3(0.34, 0.08, 0.34), Vector3.ZERO, 32)
	K.mark(r, "muzzle", Vector3(0, 2.7, 0))
	return r
# ------------------------------------------------------------------ Twin Spread: three splayed barrels on a hub
static func _twin() -> Node3D:
	var r := Node3D.new()
	var pink := K.candy(K.MAGENTA, 0.26)
	collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, pink, Vector3(0, 0.66, 0), Vector3(1.4, 0.8, 0.9), 0.36, Vector3.ZERO, Vector2(0.82, 0.9))
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 0.66, 0.36), Vector3(1.0, 0.18, 0.3), 0.09)
	for sx in [-1.0, 1.0]:
		K.ball(r, K.gold(), Vector3(sx * 0.38, 0.66, 0.52), Vector3(0.12, 0.12, 0.06), Vector3.ZERO, 16)
	var white := K.candy(K.WHITE, 0.24)
	for i in 3:
		var a: float = [-24.0, 0.0, 24.0][i]
		var len: float = 1.75 if i == 1 else 1.45
		var g := K.group(r, Vector3(0, 0.9, 0), Vector3(0, 0, -a))
		K.lathe(g, white, barrel_prof(0.23, 0.2, 0.0, len, 0.07, 0.13), Vector3.ZERO, Vector3.ZERO, 48)
		K.torus(g, K.anod(K.MAGENTA), Vector3(0, len * 0.45, 0), 0.17, 0.24, Vector3.ZERO, 48, 10)
		K.lathe(g, K.gold(), PackedVector2Array([Vector2(0.18, len - 0.2), Vector2(0.25, len - 0.16), Vector2(0.26, len - 0.04), Vector2(0.22, len + 0.02), Vector2(0.12, len + 0.02), Vector2(0.12, len + 0.02), Vector2(0.12, len - 0.1)]), Vector3.ZERO, Vector3.ZERO, 48)
		K.ball(g, K.glow(K.MAGENTA, 3.0), Vector3(0, len - 0.02, 0), Vector3(0.18, 0.06, 0.18), Vector3.ZERO, 24)
		K.mark(g, ["muzzle_l", "muzzle", "muzzle_r"][i], Vector3(0, len + 0.02, 0))
	K.ball(r, K.candy(K.GOLD, 0.25), Vector3(0, 0.92, 0), Vector3(0.5, 0.36, 0.5), Vector3.ZERO, 32)
	return r

# ------------------------------------------------------------------ Pulse Laser: crystal emitter held by three prongs
static func _laser() -> Node3D:
	var r := Node3D.new()
	var white := K.candy(K.WHITE, 0.22)
	collar(r, K.anod(Color("1FA7A3")), K.silver())
	K.lathe(r, white, PackedVector2Array([Vector2(0, 0.26), Vector2(0.5, 0.26), Vector2(0.58, 0.36), Vector2(0.5, 0.86), Vector2(0.38, 1.02), Vector2(0.38, 1.02), Vector2(0.0, 1.02)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, K.glow(K.MINT, 2.4), Vector3(0, 0.62, 0), 0.5, 0.56, Vector3.ZERO, 64, 10)
	K.lathe(r, K.anod(Color("1FA7A3")), K.pill_profile(0.42, 0.16, 0.06), Vector3(0, 1.02, 0), Vector3.ZERO, 48)
	# prongs
	for i in 3:
		var a := TAU * i / 3.0 + PI * 0.5
		var d := Vector3(cos(a), 0, sin(a))
		K.tube(r, K.chrome(), K.spline([d * 0.32 + Vector3(0, 1.0, 0), d * 0.52 + Vector3(0, 1.45, 0), d * 0.42 + Vector3(0, 2.0, 0), d * 0.22 + Vector3(0, 2.3, 0)], 10), 0.065, 12)
		K.ball(r, K.anod(Color("1FA7A3")), d * 0.22 + Vector3(0, 2.32, 0), Vector3.ONE * 0.16, Vector3.ZERO, 16)
	# crystal
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.45, 1.0, 0.85)
	cm.roughness = 0.05
	cm.metallic_specular = 1.0
	cm.clearcoat_enabled = true
	cm.clearcoat = 1.0
	cm.emission_enabled = true
	cm.emission = K.MINT
	cm.emission_energy_multiplier = 0.55
	cm.rim_enabled = true
	cm.rim = 0.5
	K.put(r, K.gem_mesh(6, 0.4, 0.8, 0.5), cm, Vector3(0, 1.32, 0), Vector3(180, 0, 0), Vector3(0.72, 1.25, 0.72))
	K.ball(r, K.glow(Color(0.85, 1.0, 0.95), 3.0), Vector3(0, 1.8, 0.12), Vector3(0.18, 0.4, 0.1), Vector3.ZERO, 24)
	K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), cm, Vector3(0, 2.05, 0), Vector3(0, 30, 0), Vector3(0.5, 0.85, 0.5))
	K.mark(r, "muzzle", Vector3(0, 2.82, 0))
	return r

# ------------------------------------------------------------------ Ricochet: disc launcher with a rounded saw-disc in its slot
static func _ricochet() -> Node3D:
	var r := Node3D.new()
	var coral := K.candy(K.CORAL, 0.26)
	collar(r, K.anod(K.VIOLET2), K.gold())
	K.box(r, coral, Vector3(0, 1.05, 0), Vector3(1.16, 1.6, 0.86), 0.4, Vector3.ZERO, Vector2(0.92, 1.0))
	K.box(r, K.candy(K.WHITE, 0.24), Vector3(0, 0.62, 0.33), Vector3(0.8, 0.26, 0.3), 0.12)
	for sx in [-1.0, 1.0]:
		K.capsule(r, K.candy(K.GOLD, 0.25), Vector3(sx * 0.6, 1.1, 0.0), 0.11, 1.2)
	# slot
	K.box(r, K.hole(), Vector3(0, 1.84, 0), Vector3(1.0, 0.12, 0.34), 0.05)
	# disc: gear with rounded teeth, upright, facing the camera
	var disc := K.group(r, Vector3(0, 2.05, 0))
	K.puff(disc, K.anod(K.GOLD, 0.25), [K.gear_pts(10, 0.62, 0.5, 0.45, 5), K.reverse(K.circle_pts(0.14, 32))], Vector3.ZERO, Vector3.ZERO, 0.04, 0.1, 0.0, 120)
	K.torus(disc, K.glow(K.CYAN, 2.4), Vector3.ZERO, 0.4, 0.46, Vector3(90, 0, 0), 64, 10)
	K.lathe(disc, K.candy(K.VIOLET2, 0.25), K.pill_profile(0.3, 0.16, 0.05), Vector3.ZERO, Vector3(90, 0, 0), 48)
	K.puff(disc, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.18, 0.08), 0.025, 3)], Vector3(0, 0, 0.08), Vector3.ZERO, 0.02, 0.0, 0.0, 60)
	K.mark(r, "muzzle", Vector3(0, 2.67, 0))
	return r

# ------------------------------------------------------------------ Rocket Pod: 2x2 tubes with candy rockets peeking out
static func _rockets() -> Node3D:
	var r := Node3D.new()
	var teal := K.candy(Color("2CCB9A"), 0.26)
	collar(r, K.anod(K.VIOLET2), K.gold())
	K.cyl(r, K.chrome(), Vector3(0, 0.45, 0), 0.22, 0.28, 0.4, Vector3.ZERO, 32)
	K.box(r, teal, Vector3(0, 1.35, 0), Vector3(1.5, 1.45, 1.1), 0.34)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(0, 0.82, 0), Vector3(1.56, 0.16, 1.16), 0.07)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(0, 1.86, 0), Vector3(1.56, 0.12, 1.16), 0.05)
	K.puff(r, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.2, 0.09), 0.03, 3)], Vector3(0, 1.32, 0.56), Vector3.ZERO, 0.03, 0.0, 0.0, 60)
	var nose := K.pattern(2, K.WHITE, Color("FF2E4D"), {"dir": Vector3(0, -1, 0), "offset": -0.12, "rough": 0.22})
	for ix in 2:
		for iz in 2:
			var c := Vector3(-0.36 + ix * 0.72, 0, -0.24 + iz * 0.48)
			K.cyl(r, K.anod(K.VIOLET2), c + Vector3(0, 2.0, 0), 0.25, 0.25, 0.28, Vector3.ZERO, 40)
			K.cyl(r, K.hole(), c + Vector3(0, 2.13, 0), 0.19, 0.19, 0.03, Vector3.ZERO, 32)
			var lift := 0.08 if iz == 0 else 0.0
			K.lathe(r, nose, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.12), Vector2(0.15, 0.24), Vector2(0.1, 0.36), Vector2(0.0, 0.44)]), c + Vector3(0, 2.1 + lift, 0), Vector3.ZERO, 32)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))
	return r

# ------------------------------------------------------------------ Gatling Buzz: six-barrel rotary gun on a motor drum
static func _gatling() -> Node3D:
	var r := Node3D.new()
	var orange := K.candy(Color("FF8A2B"), 0.26)
	collar(r, K.anod(K.VIOLET2), K.gold())
	# motor drum with an orange band and two ammo boxes
	K.lathe(r, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0, 0.26), Vector2(0.5, 0.26), Vector2(0.6, 0.36), Vector2(0.62, 0.8), Vector2(0.52, 0.94), Vector2(0.0, 0.98)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, orange, Vector3(0, 0.6, 0), 0.58, 0.66, Vector3.ZERO, 64, 12)
	for sx in [-1.0, 1.0]:
		K.box(r, orange, Vector3(sx * 0.68, 0.58, 0.0), Vector3(0.28, 0.5, 0.52), 0.1)
		K.ball(r, K.gold(), Vector3(sx * 0.68, 0.58, 0.27), Vector3(0.12, 0.12, 0.05), Vector3.ZERO, 16)
	# spindle and three clamps
	K.cyl(r, K.chrome(), Vector3(0, 1.72, 0), 0.1, 0.1, 1.6, Vector3.ZERO, 32)
	K.lathe(r, orange, K.pill_profile(0.42, 0.16, 0.05), Vector3(0, 1.0, 0), Vector3.ZERO, 48)
	K.lathe(r, K.anod(K.VIOLET2), K.pill_profile(0.38, 0.12, 0.04), Vector3(0, 1.66, 0), Vector3.ZERO, 48)
	K.lathe(r, K.gold(), K.pill_profile(0.4, 0.12, 0.04), Vector3(0, 2.26, 0), Vector3.ZERO, 48)
	# six barrels around the spindle
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.26
		var p := Vector3(cos(a) * 0.25, 0.0, sin(a) * 0.25)
		K.cyl(r, K.silver(), p + Vector3(0, 1.8, 0), 0.085, 0.085, 1.5, Vector3.ZERO, 24)
		K.cyl(r, K.chrome(), p + Vector3(0, 2.5, 0), 0.105, 0.105, 0.1, Vector3.ZERO, 24)
		K.cyl(r, K.hole(), p + Vector3(0, 2.555, 0), 0.06, 0.06, 0.02, Vector3.ZERO, 16)
	K.torus(r, K.glow(Color("FFB347"), 2.6), Vector3(0, 2.4, 0), 0.31, 0.36, Vector3.ZERO, 48, 10)
	K.mark(r, "muzzle", Vector3(0, 2.58, 0))
	return r

# ------------------------------------------------------------------ Tesla Coil: copper coil tower with a glowing orb and sparks
static func _tesla() -> Node3D:
	var r := Node3D.new()
	var blue := K.anod(Color("2A6FE0"))
	collar(r, K.anod(K.VIOLET2), K.gold())
	K.lathe(r, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0, 0.26), Vector2(0.56, 0.26), Vector2(0.62, 0.34), Vector2(0.58, 0.58), Vector2(0.38, 0.72), Vector2(0.28, 0.78), Vector2(0.0, 0.8)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, K.glow(K.CYAN, 2.4), Vector3(0, 0.5, 0), 0.56, 0.61, Vector3.ZERO, 64, 10)
	# core column wrapped in a copper coil, white insulator rings at both ends
	K.cyl(r, blue, Vector3(0, 1.38, 0), 0.2, 0.24, 1.2, Vector3.ZERO, 40)
	K.tube(r, K.copper(), K.helix_path(0.27, 0.95, 7.0, 240, Vector3(0, 0.88, 0)), 0.045, 10, false)
	for y in [0.84, 1.9]:
		K.lathe(r, K.candy(K.WHITE, 0.22), K.pill_profile(0.34, 0.1, 0.04), Vector3(0, y, 0), Vector3.ZERO, 48)
	# capacitor ring and orb
	K.torus(r, K.chrome(), Vector3(0, 2.12, 0), 0.22, 0.5, Vector3.ZERO, 64, 20)
	K.ball(r, K.glow(Color(0.55, 0.92, 1.0), 2.8), Vector3(0, 2.44, 0), Vector3.ONE * 0.46, Vector3.ZERO, 40)
	K.ball(r, K.glow(Color(0.92, 1.0, 1.0), 3.4), Vector3(-0.06, 2.5, 0.12), Vector3.ONE * 0.2, Vector3.ZERO, 24)
	# frozen sparks around the orb
	var spark := K.glow(Color(0.7, 0.97, 1.0), 3.0)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.5
		var d := Vector3(cos(a), 0, sin(a))
		var pts := [d * 0.24 + Vector3(0, 2.46, 0), d * 0.4 + Vector3(0, 2.6, 0), d * 0.36 + Vector3(0, 2.72, 0), d * 0.52 + Vector3(0, 2.86, 0)]
		K.tube(r, spark, PackedVector3Array(pts), 0.025, 8)
	K.mark(r, "muzzle", Vector3(0, 2.72, 0))
	return r

# ------------------------------------------------------------------ Plasma Orb: bell-mouth emitter cradling a violet plasma ball
static func _plasma() -> Node3D:
	var r := Node3D.new()
	var violet := K.candy(Color("8A3DFF"), 0.24)
	collar(r, K.anod(K.VIOLET2), K.gold())
	K.lathe(r, K.candy(K.WHITE, 0.24), PackedVector2Array([Vector2(0, 0.26), Vector2(0.5, 0.26), Vector2(0.64, 0.42), Vector2(0.66, 0.7), Vector2(0.52, 0.94), Vector2(0.34, 1.04), Vector2(0.0, 1.06)]), Vector3.ZERO, Vector3.ZERO, 64)
	for sx in [-1.0, 1.0]:
		K.ball(r, K.glow(K.MAGENTA, 2.2), Vector3(sx * 0.62, 0.62, 0.12), Vector3(0.12, 0.2, 0.08), Vector3.ZERO, 16)
	K.cyl(r, K.anod(K.VIOLET2), Vector3(0, 1.28, 0), 0.24, 0.3, 0.56, Vector3.ZERO, 40)
	K.lathe(r, violet, PackedVector2Array([Vector2(0.0, 1.5), Vector2(0.28, 1.5), Vector2(0.34, 1.62), Vector2(0.5, 1.95), Vector2(0.62, 2.18), Vector2(0.67, 2.3), Vector2(0.6, 2.35), Vector2(0.5, 2.3), Vector2(0.4, 2.12), Vector2(0.0, 2.06)]), Vector3.ZERO, Vector3.ZERO, 64)
	K.torus(r, K.gold(), Vector3(0, 2.31, 0), 0.6, 0.7, Vector3.ZERO, 64, 14)
	K.ball(r, K.glow(Color("C79BFF"), 3.0), Vector3(0, 2.26, 0), Vector3.ONE * 0.64, Vector3.ZERO, 40)
	K.ball(r, K.glow(Color(1.0, 0.95, 1.0), 3.4), Vector3(-0.05, 2.32, 0.14), Vector3.ONE * 0.28, Vector3.ZERO, 24)
	K.torus(r, K.glow(K.CYAN, 2.4), Vector3(0, 2.26, 0), 0.4, 0.44, Vector3(68, 0, 18), 48, 10)
	K.mark(r, "muzzle", Vector3(0, 2.6, 0))
	return r

# ------------------------------------------------------------------ Frost Shard: ice-crystal barrel on a frosty housing
static func _frost() -> Node3D:
	var r := Node3D.new()
	var blue := K.anod(Color("2A6FE0"))
	collar(r, blue, K.silver())
	K.box(r, K.candy(K.WHITE, 0.22), Vector3(0, 0.68, 0), Vector3(1.12, 0.8, 0.9), 0.34, Vector3.ZERO, Vector2(0.86, 0.92))
	K.box(r, K.candy(Color("7FD8FF"), 0.2), Vector3(0, 0.68, 0.38), Vector3(0.84, 0.16, 0.24), 0.07)
	K.lathe(r, blue, barrel_prof(0.3, 0.27, 0.98, 1.72, 0.06, 0.18), Vector3.ZERO, Vector3.ZERO, 48)
	K.torus(r, K.glow(Color(0.7, 0.97, 1.0), 2.6), Vector3(0, 1.64, 0), 0.28, 0.34, Vector3.ZERO, 48, 10)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.72, 0.94, 1.0)
	cm.roughness = 0.05
	cm.metallic_specular = 1.0
	cm.clearcoat_enabled = true
	cm.clearcoat = 1.0
	cm.emission_enabled = true
	cm.emission = Color(0.55, 0.9, 1.0)
	cm.emission_energy_multiplier = 0.5
	cm.rim_enabled = true
	cm.rim = 0.5
	K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), cm, Vector3(0, 2.0, 0), Vector3(0, 30, 0), Vector3(0.46, 1.15, 0.46))
	for sx in [-1.0, 1.0]:
		K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), cm, Vector3(sx * 0.5, 1.02, 0.06), Vector3(0, 0, -sx * 34.0), Vector3(0.2, 0.55, 0.2))
	K.ball(r, K.glow(Color(0.88, 1.0, 1.0), 3.0), Vector3(0, 2.0, 0.14), Vector3(0.14, 0.36, 0.08), Vector3.ZERO, 20)
	K.mark(r, "muzzle", Vector3(0, 2.7, 0))
	return r
