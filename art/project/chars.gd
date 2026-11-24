## Blobfall characters: Zippy the robot (4 poses), the four pets and the eight avatar heads.
extends RefCounted

const K = preload("res://kit.gd")
const F = preload("res://face.gd")

const POSES := ["happy", "wow", "sad", "cheer"]
const PETS := ["spark", "orbi", "buzz", "shelly"]

static func run_zippy(lens, filt: String) -> void:
	for p in POSES:
		if filt != "" and p != filt:
			continue
		await lens.shoot(zippy(p), "zippy/zippy_" + p, {"fov": 24.0, "yaw": 14.0, "pitch": 5.0, "px": 1150, "margin": 0.03})

static func run_pets(lens, filt: String) -> void:
	for p in PETS:
		if filt != "" and p != filt:
			continue
		await lens.shoot(pet(p), "pets/" + p, {"fov": 24.0, "yaw": 16.0, "pitch": 8.0, "px": 700, "margin": 0.03})

static func run_avatars(lens, filt: String) -> void:
	for i in 8:
		if filt != "" and str(i + 1) != filt:
			continue
		await lens.shoot(avatar(i), "avatars/avatar_%d" % (i + 1), {"fov": 22.0, "yaw": 10.0, "pitch": 4.0, "px": 640, "margin": 0.03})

## Cartoon eye: white ball, dark pupil, sparkle.
static func eye(into: Node3D, at: Vector3, r: float, look := Vector2(0.0, 0.0)) -> void:
	K.ball(into, K.candy(Color(1, 1, 1), 0.25, 0.8), at, Vector3.ONE * r * 2.0, Vector3.ZERO, 32)
	var pp := at + Vector3(look.x * r * 0.3, look.y * r * 0.3, r * 0.55)
	K.ball(into, K.candy(Color(0.06, 0.03, 0.14), 0.1, 1.0), pp, Vector3(r * 1.3, r * 1.4, r * 1.0), Vector3.ZERO, 32)
	K.ball(into, K.glow(Color(1, 1, 1), 1.2), pp + Vector3(-r * 0.25, r * 0.3, r * 0.42), Vector3.ONE * r * 0.42, Vector3.ZERO, 16)
	K.ball(into, K.glow(Color(1, 1, 1), 0.8), pp + Vector3(r * 0.22, -r * 0.25, r * 0.42), Vector3.ONE * r * 0.18, Vector3.ZERO, 12)

static func limb(into: Node3D, m: Material, pts: Array, r0: float, r1: float) -> void:
	var path := K.spline(pts, 10)
	var radii := PackedFloat32Array()
	for i in path.size():
		radii.append(lerpf(r0, r1, float(i) / (path.size() - 1)))
	K.tube(into, m, path, radii, 18)

# ------------------------------------------------------------------ Zippy
static func zippy(pose: String) -> Node3D:
	var root := Node3D.new()
	var z := K.group(root)
	var white := K.candy(Color(0.97, 0.96, 1.0), 0.26, 1.0)
	var violet := K.candy(K.VIOLET2, 0.28)
	var face: int = {"happy": F.HAPPY, "wow": F.WOW, "sad": F.SAD, "cheer": F.CHEER}[pose]
	var head_rot: Vector3 = {"happy": Vector3(0, 0, 5), "wow": Vector3(-6, 0, 0), "sad": Vector3(12, 0, -9), "cheer": Vector3(-4, 0, -4)}[pose]
	var lift := 0.18 if pose == "cheer" else 0.0
	var body_y := 1.2 + lift
	# legs + boots
	for sx in [-1.0, 1.0]:
		var spread := 0.12 if pose == "cheer" else 0.0
		K.capsule(z, violet, Vector3(sx * (0.34 + spread), 0.55 + lift * 0.5, 0), 0.17, 0.6, Vector3(0, 0, -sx * spread * 60.0))
		K.ball(z, white, Vector3(sx * (0.38 + spread * 1.6), 0.22 + lift * 0.3, 0.1), Vector3(0.5, 0.36, 0.66), Vector3(0, sx * 10, 0), 32)
		K.ball(z, K.candy(K.MAGENTA, 0.3), Vector3(sx * (0.38 + spread * 1.6), 0.1 + lift * 0.3, 0.1), Vector3(0.52, 0.14, 0.68), Vector3(0, sx * 10, 0), 32)
	# torso
	var torso := K.group(z, Vector3(0, body_y, 0), Vector3(0, 0, -3 if pose == "sad" else 0))
	K.box(torso, white, Vector3.ZERO, Vector3(1.25, 1.05, 0.95), 0.44, Vector3.ZERO, Vector2(0.86, 0.9))
	K.box(torso, violet, Vector3(0, -0.02, 0.38), Vector3(0.8, 0.64, 0.3), 0.15)
	var heart := K.heart_pts(72)
	K.puff(torso, K.glow(K.CYAN, 2.2, Color(0.5, 0.95, 1.0)), [heart], Vector3(0, 0.02, 0.53), Vector3.ZERO, 0.05, 0.0, 0.02, 70, Vector3.ONE * 0.22)
	for i in 3:
		K.ball(torso, K.candy([K.MAGENTA, K.GOLD, K.MINT][i], 0.25), Vector3(-0.2 + i * 0.2, -0.24, 0.54), Vector3(0.1, 0.1, 0.06), Vector3.ZERO, 16)
	K.torus(torso, K.gold(), Vector3(0, 0.5, 0), 0.32, 0.4, Vector3.ZERO, 48, 12)
	# arms
	var sh := [Vector3(-0.66, 0.24, 0.0), Vector3(0.66, 0.24, 0.0)]
	var hands: Array
	match pose:
		"happy":
			hands = [[Vector3(-0.95, 0.0, 0.1), Vector3(-1.0, -0.42, 0.2)], [Vector3(1.0, 0.55, 0.1), Vector3(1.12, 1.05, 0.25)]]
		"wow":
			hands = [[Vector3(-1.05, 0.3, 0.2), Vector3(-1.2, 0.72, 0.38)], [Vector3(1.05, 0.3, 0.2), Vector3(1.2, 0.72, 0.38)]]
		"sad":
			hands = [[Vector3(-0.78, -0.05, 0.12), Vector3(-0.74, -0.5, 0.2)], [Vector3(0.78, -0.05, 0.12), Vector3(0.74, -0.5, 0.2)]]
		_:
			hands = [[Vector3(-1.0, 0.75, 0.05), Vector3(-1.2, 1.35, 0.15)], [Vector3(1.0, 0.75, 0.05), Vector3(1.2, 1.35, 0.15)]]
	for i in 2:
		var s: Vector3 = sh[i]
		K.ball(torso, violet, s, Vector3.ONE * 0.36, Vector3.ZERO, 24)
		limb(torso, white, [s, hands[i][0], hands[i][1]], 0.13, 0.12)
		K.ball(torso, violet, hands[i][1], Vector3(0.34, 0.34, 0.3), Vector3.ZERO, 24)
		var sx := -1.0 if i == 0 else 1.0
		K.ball(torso, violet, hands[i][1] + Vector3(-sx * 0.13, 0.08, 0.08), Vector3(0.14, 0.18, 0.12), Vector3(0, 0, sx * 30), 16)
	# head
	var ant := "bulb"
	F.head(z, Vector3(0, body_y + 1.42, 0), 1.0, {"face": face, "rot": head_rot, "antenna": ant, "visor": {"eye_dx": 0.56, "half_ext": Vector2(0.98, 0.5), "corner": 0.36}})
	if pose == "cheer":
		for i in 5:
			var a := TAU * i / 5.0
			K.puff(root, K.candy([K.GOLD, K.MAGENTA, K.CYAN, K.MINT, K.CORAL][i], 0.3), [K.fillet(K.star_pts(5, 0.16, 0.07), 0.025, 3)], Vector3(cos(a) * 1.9, body_y + 1.6 + sin(a) * 1.25, -0.3), Vector3(0, 0, i * 20), 0.03, 0.0, 0.0, 50)
	return root

# ------------------------------------------------------------------ pets
static func pet(id: String) -> Node3D:
	var r := Node3D.new()
	match id:
		"spark":
			var gold := K.candy(K.GOLD, 0.25)
			var p := K.group(r, Vector3.ZERO, Vector3(0, -10, 8))
			# glowing tail bulb
			K.ball(p, K.glow(Color(0.85, 1.0, 0.2), 3.0, Color(0.85, 1.0, 0.3)), Vector3(0.78, -0.12, -0.05), Vector3(0.95, 0.82, 0.82), Vector3(0, 0, -15), 48)
			K.torus(p, K.anod(K.VIOLET2), Vector3(0.42, -0.04, -0.03), 0.3, 0.4, Vector3(0, 0, 75), 48, 12)
			K.ball(p, gold, Vector3(0.18, 0.0, 0.0), Vector3(0.72, 0.62, 0.62), Vector3.ZERO, 40)
			F.head(p, Vector3(-0.32, 0.18, 0.05), 0.42, {"face": F.DOTS, "shell": K.GOLD.lightened(0.25), "antenna": "twin", "bulb": Color(0.8, 1.0, 0.5), "ears": K.VIOLET2, "rot": Vector3(0, -20, 0), "visor": {"eye_dx": 0.5}})
			var wing := K.ellipse_pts(0.5, 0.2, 48)
			for i in 2:
				var w := K.group(p, Vector3(0.22, 0.32, -0.1 + i * 0.05), Vector3(0, 0, 50 + i * 25))
				K.puff(w, K.glass(Color(0.6, 1.0, 0.9), 0.18, 0.7), [wing], Vector3(0.45, 0, 0), Vector3.ZERO, 0.03, 0.0, 0.0, 60)
			for sx in [-1.0, 1.0]:
				limb(p, K.anod(K.VIOLET2), [Vector3(0.0 + sx * 0.12, -0.25, 0.2), Vector3(-0.05 + sx * 0.15, -0.45, 0.25), Vector3(-0.12 + sx * 0.12, -0.55, 0.3)], 0.04, 0.035)
		"orbi":
			var silver := K.metal(Color(0.86, 0.86, 0.95), 0.2)
			K.lathe(r, K.candy(K.VIOLET2, 0.25), PackedVector2Array([Vector2(0.0, -0.32), Vector2(0.4, -0.3), Vector2(0.75, -0.16), Vector2(0.98, -0.04), Vector2(1.02, 0.02), Vector2(0.98, 0.07), Vector2(0.6, 0.18), Vector2(0.0, 0.2)]), Vector3.ZERO, Vector3.ZERO, 72)
			K.torus(r, silver, Vector3(0, 0.02, 0), 0.95, 1.06, Vector3.ZERO, 72, 14)
			var cols := [K.MAGENTA, K.GOLD, K.MINT, K.CYAN]
			for i in 10:
				var a := TAU * i / 10.0
				K.ball(r, K.glow(cols[i % 4], 2.4), Vector3(cos(a) * 0.82, -0.12, sin(a) * 0.82), Vector3.ONE * 0.15, Vector3.ZERO, 16)
			K.cyl(r, K.glow(K.CYAN, 2.4), Vector3(0, -0.33, 0), 0.28, 0.24, 0.05, Vector3.ZERO, 40)
			K.torus(r, K.gold(), Vector3(0, 0.18, 0), 0.5, 0.6, Vector3.ZERO, 64, 12)
			F.head(r, Vector3(0, 0.45, 0.02), 0.36, {"face": F.HAPPY, "shell": Color(0.85, 1.0, 0.95), "antenna": "bulb", "bulb": K.GOLD, "rot": Vector3(0, -14, 0), "visor": {"eye_dx": 0.5}})
			K.ball(r, K.glass(Color(0.75, 0.92, 1.0), 0.04, 0.55), Vector3(0, 0.18, 0), Vector3(1.08, 1.3, 1.08), Vector3.ZERO, 64)
		"buzz":
			var stripes := K.pattern(0, K.GOLD, K.NIGHT, {"dir": Vector3(1, 0, 0), "freq": 3.2, "duty": 0.5, "offset": 0.25, "rough": 0.25})
			var p := K.group(r, Vector3.ZERO, Vector3(0, -12, 0))
			K.ball(p, stripes, Vector3(0.38, -0.05, 0), Vector3(1.05, 0.86, 0.86), Vector3(0, 0, -8), 48)
			K.lathe(p, K.chrome(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.06, 0.16), Vector2(0.0, 0.24)]), Vector3(0.88, -0.12, 0), Vector3(0, 0, -100), 24)
			F.head(p, Vector3(-0.36, 0.12, 0.04), 0.5, {"face": F.HAPPY, "shell": Color(1.0, 0.92, 0.6), "antenna": "twin", "bulb": K.MAGENTA, "ears": K.NIGHT, "rot": Vector3(0, -18, 0), "visor": {"eye_dx": 0.5}})
			var wing := K.ellipse_pts(0.48, 0.26, 48)
			for i in 2:
				var w := K.group(p, Vector3(0.32, 0.36, -0.05 + i * 0.1), Vector3(0, 0, 62 + i * 30))
				K.puff(w, K.glass(Color(0.7, 0.95, 1.0), 0.16, 0.7), [wing], Vector3(0.42, 0, 0), Vector3.ZERO, 0.03, 0.0, 0.0, 60)
			for i in 3:
				limb(p, K.candy(K.NIGHT, 0.3), [Vector3(0.1 + i * 0.22, -0.4, 0.25), Vector3(0.05 + i * 0.22, -0.6, 0.32), Vector3(0.0 + i * 0.22, -0.68, 0.36)], 0.035, 0.03)
		_:
			# Shelly the space turtle with a starry glass-dome shell
			var mint := K.candy(K.MINT, 0.3)
			var p := K.group(r, Vector3.ZERO, Vector3(0, 32, 0))
			for q in [Vector3(-0.62, -0.32, 0.5), Vector3(0.55, -0.32, 0.52), Vector3(-0.55, -0.32, -0.5), Vector3(0.55, -0.32, -0.5)]:
				K.ball(p, mint, q, Vector3(0.46, 0.26, 0.36), Vector3(0, 0, 0), 24)
			K.ball(p, mint, Vector3(0.92, -0.26, 0), Vector3(0.24, 0.16, 0.18), Vector3.ZERO, 16)
			K.lathe(p, K.candy(Color("2CCB9A"), 0.3), PackedVector2Array([Vector2(0.0, -0.42), Vector2(0.72, -0.4), Vector2(0.86, -0.3), Vector2(0.86, -0.16), Vector2(0.0, -0.14)]), Vector3.ZERO, Vector3.ZERO, 64)
			K.torus(p, K.gold(), Vector3(0, -0.15, 0), 0.76, 0.88, Vector3.ZERO, 64, 12)
			# starry sky inside the dome
			K.ball(p, K.candy(Color("2B1766"), 0.35, 0.6), Vector3(0, -0.15, 0), Vector3(1.4, 1.0, 1.4), Vector3.ZERO, 48)
			var rng := RandomNumberGenerator.new()
			rng.seed = 4
			for i in 14:
				var a := rng.randf() * TAU
				var el := rng.randf_range(0.15, 1.2)
				var d := Vector3(cos(a) * cos(el), sin(el), sin(a) * cos(el))
				K.ball(p, K.glow([K.GOLD, K.CYAN, K.MAGENTA, Color(1, 1, 1)][i % 4], 2.6), Vector3(0, -0.15, 0) + d * Vector3(0.69, 0.49, 0.69), Vector3.ONE * rng.randf_range(0.05, 0.09), Vector3.ZERO, 12)
			K.ball(p, K.candy(K.GOLD, 0.3), Vector3(0.1, 0.18, 0.3), Vector3.ONE * 0.2, Vector3.ZERO, 24)
			K.torus(p, K.candy(K.CORAL, 0.3), Vector3(0.1, 0.18, 0.3), 0.14, 0.2, Vector3(70, 0, 20), 32, 8)
			K.ball(p, K.glass(Color(0.7, 0.9, 1.0), 0.04, 0.6), Vector3(0, -0.15, 0), Vector3(1.6, 1.2, 1.6), Vector3.ZERO, 64)
			# head, turned to the viewer
			var h := K.group(p, Vector3(-0.98, -0.05, 0.12), Vector3(0, -30, 6))
			K.capsule(h, mint, Vector3(0.3, -0.12, 0), 0.2, 0.6, Vector3(0, 0, 90))
			K.ball(h, mint, Vector3.ZERO, Vector3(0.78, 0.72, 0.72), Vector3.ZERO, 40)
			eye(h, Vector3(-0.05, 0.12, 0.3), 0.12)
			eye(h, Vector3(-0.3, 0.12, 0.18), 0.12)
			K.tube(h, K.candy(Color("1C6E58"), 0.4), K.spline([Vector3(-0.33, -0.08, 0.26), Vector3(-0.2, -0.15, 0.33), Vector3(-0.05, -0.1, 0.35)], 6), 0.02, 8)
			K.ball(h, K.candy(Color("FF9FC8"), 0.5), Vector3(0.08, -0.04, 0.3), Vector3(0.12, 0.07, 0.05), Vector3(0, 40, 0), 12)
	return r

# ------------------------------------------------------------------ avatars
static func avatar(i: int) -> Node3D:
	var r := Node3D.new()
	var specs := [
		{"shell": Color(0.97, 0.96, 1.0), "face": F.HAPPY, "eye": K.CYAN, "bezel": K.VIOLET2, "ears": K.GOLD, "antenna": "bulb", "bulb": K.MAGENTA},
		{"shell": K.MAGENTA, "face": F.WINK, "eye": Color(1.0, 0.85, 0.3), "bezel": K.VIOLET, "ears": K.CYAN, "antenna": "spring", "bulb": K.GOLD},
		{"shell": K.CYAN, "face": F.DOTS, "eye": K.MINT, "bezel": K.NIGHT, "ears": K.MAGENTA, "antenna": "twin", "bulb": K.CORAL},
		{"shell": K.GOLD, "face": F.SCANNER, "eye": Color(1.0, 0.35, 0.55), "bezel": K.VIOLET, "ears": K.VIOLET2, "antenna": "fin", "bulb": K.CORAL},
		{"shell": K.MINT, "face": F.SQUARE, "eye": K.CYAN, "bezel": K.VIOLET2, "ears": K.GOLD, "antenna": "bulb", "bulb": K.CYAN},
		{"shell": K.CORAL, "face": F.STARRY, "eye": Color(1.0, 0.9, 0.4), "bezel": K.NIGHT, "ears": K.MINT, "antenna": "spring", "bulb": K.MAGENTA},
		{"shell": K.VIOLET2, "face": F.CALM, "eye": Color(1.0, 0.45, 0.8), "bezel": K.NIGHT, "ears": K.GOLD, "antenna": "twin", "bulb": K.GOLD},
		{"shell": Color(0.72, 0.75, 0.86), "face": F.GRIN, "eye": K.CYAN, "bezel": K.CORAL, "ears": K.CORAL, "antenna": "bulb", "bulb": K.MINT},
	]
	var o: Dictionary = specs[i]
	o["visor"] = {"eye_dx": 0.56, "half_ext": Vector2(0.96, 0.5)}
	F.head(r, Vector3.ZERO, 1.0, o)
	return r
