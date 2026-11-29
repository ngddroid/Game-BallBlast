## Blobfall side weapons: small pods that float beside the rover (Wing Blasters, Seeker Missiles, Side Lasers) and
## the Arc Drone. Upright, pivot = bottom centre (y = 0), muzzle = where shots leave.
extends RefCounted

const K = preload("res://kit.gd")

const IDS := ["wing_blasters", "seeker_missiles", "arc_drone", "side_lasers"]

static func run(lens, filt: String) -> void:
	for id in IDS:
		if filt != "" and not id.begins_with(filt):
			continue
		await lens.shoot(build(id), "sides/" + id, {"pitch": 12.0, "px": 600, "margin": 0.04})

static func build(id: String) -> Node3D:
	match id:
		"wing_blasters":
			return _wing()
		"seeker_missiles":
			return _seeker()
		"arc_drone":
			return _drone()
		_:
			return _lasers()

# ------------------------------------------------------------------ Wing Blaster pod: winged capsule with a short barrel
static func _wing() -> Node3D:
	var r := Node3D.new()
	K.capsule(r, K.candy(K.WHITE, 0.24), Vector3(0, 0.56, 0), 0.27, 1.02)
	K.torus(r, K.candy(K.MAGENTA, 0.26), Vector3(0, 0.42, 0), 0.25, 0.32, Vector3.ZERO, 48, 12)
	var wing := K.fillet(PackedVector2Array([Vector2(0, 0), Vector2(0.58, -0.18), Vector2(0.64, 0.04), Vector2(0.12, 0.36)]), 0.06, 5)
	K.puff(r, K.candy(K.MAGENTA, 0.26), [wing], Vector3(0.18, 0.48, 0.0), Vector3.ZERO, 0.05, 0.02, 0.0, 60)
	K.puff(r, K.candy(K.MAGENTA, 0.26), [K.xform(wing, Vector2(-1, 1))], Vector3(-0.18, 0.48, 0.0), Vector3.ZERO, 0.05, 0.02, 0.0, 60)
	K.ball(r, K.glow(K.CYAN, 2.0), Vector3(0, 0.66, 0.25), Vector3(0.14, 0.14, 0.06), Vector3.ZERO, 16)
	K.cyl(r, K.anod(K.VIOLET2), Vector3(0, 1.16, 0), 0.09, 0.12, 0.5, Vector3.ZERO, 32)
	K.cyl(r, K.chrome(), Vector3(0, 1.43, 0), 0.13, 0.13, 0.08, Vector3.ZERO, 32)
	K.ball(r, K.glow(K.CYAN, 2.6), Vector3(0, 1.48, 0), Vector3(0.17, 0.06, 0.17), Vector3.ZERO, 24)
	K.mark(r, "pivot", Vector3.ZERO)
	K.mark(r, "muzzle", Vector3(0, 1.5, 0))
	return r

# ------------------------------------------------------------------ Seeker pod: two launch tubes with candy missiles peeking out
static func _seeker() -> Node3D:
	var r := Node3D.new()
	K.box(r, K.candy(Color("2CCB9A"), 0.26), Vector3(0, 0.55, 0), Vector3(0.82, 0.92, 0.62), 0.22)
	K.box(r, K.candy(K.GOLD, 0.25), Vector3(0, 1.0, 0), Vector3(0.86, 0.1, 0.66), 0.04)
	K.puff(r, K.candy(K.WHITE, 0.3), [K.fillet(K.star_pts(5, 0.13, 0.06), 0.02, 3)], Vector3(0, 0.55, 0.32), Vector3.ZERO, 0.02, 0.0, 0.0, 50)
	var nose := K.pattern(2, K.WHITE, Color("FF2E4D"), {"dir": Vector3(0, -1, 0), "offset": -0.08, "rough": 0.22})
	for sx in [-0.2, 0.2]:
		K.cyl(r, K.anod(K.VIOLET2), Vector3(sx, 1.15, 0), 0.15, 0.15, 0.26, Vector3.ZERO, 32)
		K.cyl(r, K.hole(), Vector3(sx, 1.28, 0), 0.11, 0.11, 0.02, Vector3.ZERO, 24)
		K.lathe(r, nose, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.1, 0.08), Vector2(0.08, 0.16), Vector2(0.05, 0.24), Vector2(0.0, 0.28)]), Vector3(sx, 1.25, 0), Vector3.ZERO, 24)
	K.mark(r, "pivot", Vector3.ZERO)
	K.mark(r, "muzzle", Vector3(0, 1.5, 0))
	return r

# ------------------------------------------------------------------ Arc Drone: round helper bot with a rotor and a spark orb
static func _drone() -> Node3D:
	var r := Node3D.new()
	K.ball(r, K.candy(K.WHITE, 0.22), Vector3(0, 0.6, 0), Vector3(0.92, 0.72, 0.92), Vector3.ZERO, 48)
	K.torus(r, K.gold(), Vector3(0, 0.6, 0), 0.42, 0.5, Vector3.ZERO, 64, 12)
	for sx in [-0.14, 0.14]:
		K.ball(r, K.candy(K.NIGHT, 0.3), Vector3(sx, 0.68, 0.4), Vector3(0.1, 0.13, 0.06), Vector3.ZERO, 16)
	K.ball(r, K.glow(Color(0.6, 0.92, 1.0), 2.8), Vector3(0, 0.26, 0.05), Vector3(0.34, 0.28, 0.34), Vector3.ZERO, 32)
	K.cyl(r, K.chrome(), Vector3(0, 1.02, 0), 0.04, 0.04, 0.24, Vector3.ZERO, 12)
	K.torus(r, K.anod(K.VIOLET2), Vector3(0, 1.14, 0), 0.5, 0.56, Vector3.ZERO, 64, 10)
	for k in 3:
		var a := TAU * k / 3.0
		K.box(r, K.candy(K.CYAN, 0.25), Vector3(cos(a) * 0.26, 1.14, sin(a) * 0.26), Vector3(0.46, 0.03, 0.12), 0.015, Vector3(0, -rad_to_deg(a), 0))
	K.mark(r, "pivot", Vector3.ZERO)
	K.mark(r, "muzzle", Vector3(0, 0.22, 0.1))
	return r

# ------------------------------------------------------------------ Side Laser emitter: pink crystal on an anodised base
static func _lasers() -> Node3D:
	var r := Node3D.new()
	K.lathe(r, K.anod(K.VIOLET2), PackedVector2Array([Vector2(0, 0), Vector2(0.34, 0), Vector2(0.4, 0.08), Vector2(0.36, 0.42), Vector2(0.24, 0.56), Vector2(0, 0.58)]), Vector3.ZERO, Vector3.ZERO, 48)
	K.torus(r, K.glow(K.MAGENTA, 2.4), Vector3(0, 0.5, 0), 0.22, 0.28, Vector3.ZERO, 48, 10)
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(1.0, 0.7, 0.9)
	cm.roughness = 0.05
	cm.metallic_specular = 1.0
	cm.clearcoat_enabled = true
	cm.clearcoat = 1.0
	cm.emission_enabled = true
	cm.emission = K.MAGENTA
	cm.emission_energy_multiplier = 0.5
	cm.rim_enabled = true
	cm.rim = 0.5
	K.put(r, K.gem_mesh(6, 0.4, 0.5, 0.9), cm, Vector3(0, 0.98, 0), Vector3(0, 30, 0), Vector3(0.34, 0.8, 0.34))
	K.ball(r, K.glow(Color(1.0, 0.85, 0.95), 3.0), Vector3(0, 1.3, 0.06), Vector3(0.1, 0.24, 0.06), Vector3.ZERO, 16)
	for sx in [-1.0, 1.0]:
		K.capsule(r, K.chrome(), Vector3(sx * 0.3, 0.7, 0), 0.05, 0.5, Vector3(0, 0, sx * 20.0))
	K.mark(r, "pivot", Vector3.ZERO)
	K.mark(r, "muzzle", Vector3(0, 1.5, 0))
	return r
