extends RefCounted
const K = preload("res://kit.gd")

static func run(lens, filt: String) -> void:
	var r := Node3D.new()
	var x := -6.0
	K.ball(r, K.candy(K.MAGENTA), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	K.ball(r, K.gold(), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	K.ball(r, K.chrome(), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	K.ball(r, K.candy(K.CYAN), Vector3(x, 0, 0), Vector3.ONE * 1.0)
	K.ball(r, K.glass(), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	K.ball(r, K.jelly(K.MAGENTA), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	K.ball(r, K.glow(K.CYAN, 2.5), Vector3(x, 0, 0), Vector3.ONE * 1.0); x += 1.8
	K.ball(r, K.anod(K.MINT), Vector3(x, 0, 0), Vector3.ONE * 1.6); x += 1.8
	# row 2
	x = -6.0
	K.box(r, K.candy(K.CORAL), Vector3(x, -2, 0), Vector3(1.6, 1.2, 1.0), 0.25, Vector3(0, 25, 0)); x += 1.8
	K.lathe(r, K.rubber(), K.pill_profile(0.8, 0.5, 0.2), Vector3(x, -2, 0), Vector3(90, 0, 0)); x += 1.8
	K.puff(r, K.candy(K.GOLD, 0.25), [K.fillet(K.star_pts(5, 0.85, 0.42), 0.08)], Vector3(x, -2, 0), Vector3.ZERO, 0.18, 0.0, 0.05); x += 1.8
	K.tube(r, K.candy(K.MINT), K.helix_path(0.35, 1.2, 3.0, 120, Vector3(x, -2.6, 0)), 0.08); x += 1.8
	var g := K.put(r, K.gem_mesh(), K.candy(K.PINK, 0.05, 1.0), Vector3(x, -2, 0), Vector3(25, 0, 0), Vector3.ONE * 1.5); x += 1.8
	var gl: Dictionary = K.glyph("B")
	K.puff(r, K.jelly(K.CYAN), gl["contours"], Vector3(x - 0.5, -2.6, 0), Vector3.ZERO, 0.08, 0.04, 0.02, 120, Vector3.ONE * 1.6); x += 1.8
	K.puff(r, K.candy(Color("FF3B5C"), 0.2), [K.heart_pts()], Vector3(x, -2, 0), Vector3.ZERO, 0.25, 0.0, 0.1, 100, Vector3.ONE * 0.8); x += 1.8
	K.mark(r, "m0", Vector3(-6, 0, 0))
	await lens.shoot(r, "test/materials", {"px": 2000, "pitch": 8})
