## Blobfall branding: the jelly "BLOBFALL" logo, the "ROVER BLASTER" banner text, the Gloob hero model,
## and the 3D layers of the app icon, splash icon and store feature graphic.
extends RefCounted

const K = preload("res://kit.gd")
const R = preload("res://rovers.gd")
const C = preload("res://cannons.gd")
const CH = preload("res://chars.gd")

static func run(lens, filt: String) -> void:
	if filt == "" or filt == "logo":
		await lens.shoot(logo(), "logo/logo", {"pitch": 4.0, "px": 2400, "margin": 0.03, "ssao": false})
		await lens.shoot(sub(), "logo/logo_sub", {"px": 1500, "margin": 0.03, "ssao": false})
	if filt == "" or filt == "icon":
		await lens.shoot(icon_scene(false), "brand/icon_fg", {"fov": 26.0, "yaw": 0.0, "pitch": 4.0, "px": 1600, "margin": 0.02})
		await lens.shoot(icon_scene(true), "brand/icon_mono", {"fov": 26.0, "yaw": 0.0, "pitch": 4.0, "px": 1600, "margin": 0.02, "glow": false, "ssao": false})
		await lens.shoot(splash_scene(), "brand/splash", {"fov": 26.0, "pitch": 4.0, "px": 1400, "margin": 0.02})
	if filt == "" or filt == "feature":
		await lens.shoot(feature_ground(), "brand/feature_ground", {"span": Vector2(10.24, 5.0), "focus": Vector3(0, 0, 0), "ppu": 200.0, "pitch": 0.0, "ssao": false})
		await lens.shoot(feature_gloobs(), "brand/feature_gloobs", {"fov": 24.0, "pitch": 2.0, "px": 1600, "margin": 0.02})
		await lens.shoot(feature_rover(), "brand/feature_rover", {"fov": 22.0, "yaw": -14.0, "pitch": 6.0, "px": 1400, "margin": 0.02})

# ------------------------------------------------------------------ logo
static func _offset(contours: Array, d: float) -> Array:
	# grow outer contours, shrink holes (Clipper works best at large coordinates).
	# The outer winding is the one of the largest contour.
	var areas: Array[float] = []
	var big_i := 0
	for ci in contours.size():
		var pc: PackedVector2Array = contours[ci]
		var area := 0.0
		for i in pc.size():
			var a := pc[i]
			var b := pc[(i + 1) % pc.size()]
			area += a.x * b.y - b.x * a.y
		areas.append(area)
		if absf(area) > absf(areas[big_i]):
			big_i = ci
	var out: Array = []
	for ci in contours.size():
		var hole := signf(areas[ci]) != signf(areas[big_i])
		var big := K.xform(contours[ci], Vector2.ONE * 1000.0)
		var res: Array = Geometry2D.offset_polygon(big, (-d if hole else d) * 1000.0, Geometry2D.JOIN_ROUND)
		for q in res:
			out.append(K.xform(q, Vector2.ONE / 1000.0))
	return out

static func _glyph_centered(ch: String) -> Dictionary:
	var g: Dictionary = K.glyph(ch)
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for c in g["contours"]:
		for p in c:
			mn = mn.min(p)
			mx = mx.max(p)
	var ctr := (mn + mx) * 0.5
	var cs: Array = []
	for c in g["contours"]:
		cs.append(K.xform(c, Vector2.ONE, 0.0, -ctr))
	return {"contours": cs, "size": mx - mn, "base": mn.y - ctr.y}

static func logo() -> Node3D:
	var r := Node3D.new()
	var word := "BLOBFALL"
	var cols := [K.MAGENTA, K.CYAN, K.GOLD, K.MINT]
	var x := 0.0
	var rots := [-7.0, 5.0, -4.0, 6.0, -6.0, 4.0, -5.0, 7.0]
	var bob := [0.0, 0.05, -0.03, 0.04, -0.02, 0.05, -0.04, 0.02]
	var gap := 0.035
	var items: Array = []
	for i in word.length():
		var g := _glyph_centered(word[i])
		var sz: Vector2 = g["size"]
		items.append([g, x + sz.x * 0.5])
		x += sz.x + gap
	var total := x - gap
	for i in items.size():
		var g: Dictionary = items[i][0]
		var cx: float = items[i][1] - total * 0.5
		var letter := K.group(r, Vector3(cx, bob[i], 0), Vector3(0, 0, rots[i]))
		var col: Color = cols[i % 4]
		var deep := Color.from_hsv(col.h + 0.03, minf(1.0, col.s + 0.15), col.v * 0.5)
		K.puff(letter, K.jelly(col, 0.55, deep), g["contours"], Vector3(0, 0, 0.04), Vector3.ZERO, 0.075, 0.05, 0.035, 150)
		# chunky night back-plate for the sticker look
		K.puff(letter, K.candy(K.VIOLET, 0.35, 0.6), _offset(g["contours"], 0.035), Vector3(0, -0.02, -0.06), Vector3.ZERO, 0.04, 0.06, 0.0, 150)
		# glossy highlight dab on the upper-left of each letter
		var hs: Vector2 = g["size"]
		K.ball(letter, K.glow(Color(1, 1, 1), 1.1), Vector3(-hs.x * 0.24, hs.y * 0.3, 0.2), Vector3(0.09, 0.05, 0.02), Vector3(0, 0, 30), 16).set_meta("noglow", true)
	return r

static func sub() -> Node3D:
	var r := Node3D.new()
	var word := "ROVER BLASTER"
	var x := 0.0
	var items: Array = []
	for i in word.length():
		if word[i] == " ":
			x += 0.18
			continue
		var g := _glyph_centered(word[i])
		var sz: Vector2 = g["size"]
		items.append([g, x + sz.x * 0.5])
		x += sz.x + 0.03
	var total := x - 0.03
	for it in items:
		var g: Dictionary = it[0]
		var l := K.group(r, Vector3(float(it[1]) - total * 0.5, float(g["base"]) * 0.0, 0))
		K.puff(l, K.candy(Color(1, 1, 1), 0.3, 0.8), g["contours"], Vector3(0, 0, 0.03), Vector3.ZERO, 0.04, 0.03, 0.01, 120)
		K.puff(l, K.candy(K.VIOLET2, 0.3, 0.6), _offset(g["contours"], 0.045), Vector3(0, 0, -0.04), Vector3.ZERO, 0.03, 0.04, 0.0, 120)
	return r

# ------------------------------------------------------------------ the Gloob hero
## A glossy jelly Gloob with big eyes and a surprised "O" mouth. mood: "wow" | "happy"
static func gloob(into: Node3D, at: Vector3, rad: float, col: Color, mood := "wow", look := Vector2.ZERO, mono := false) -> Node3D:
	var g := K.group(into, at)
	var body: Material = K.jelly(col, 0.6) if not mono else _flat(Color.WHITE)
	K.ball(g, body, Vector3.ZERO, Vector3(2.0, 1.86, 1.9) * rad, Vector3.ZERO, 96)
	if mono:
		for sx in [-1.0, 1.0]:
			K.ball(g, _flat(Color.BLACK), Vector3(sx * 0.36, 0.2, 0.82) * rad, Vector3(0.44, 0.54, 0.3) * rad, Vector3.ZERO, 32)
		K.ball(g, _flat(Color.BLACK), Vector3(0.0, -0.36, 0.86) * rad, Vector3(0.26, 0.3, 0.2) * rad, Vector3.ZERO, 32)
		return g
	for sx in [-1.0, 1.0]:
		CH.eye(g, Vector3(sx * 0.36, 0.2, 0.78) * rad, 0.25 * rad, look)
	if mood == "wow":
		K.ball(g, K.candy(Color("3A0B2E"), 0.3, 0.6), Vector3(0.0, -0.36, 0.84) * rad, Vector3(0.26, 0.32, 0.16) * rad, Vector3.ZERO, 32)
		K.ball(g, K.candy(Color("FF7FB0"), 0.4, 0.3), Vector3(0.0, -0.44, 0.87) * rad, Vector3(0.16, 0.1, 0.06) * rad, Vector3.ZERO, 16)
	else:
		K.tube(g, K.candy(Color("3A0B2E"), 0.3, 0.6), K.arc_path(Vector3(0, -0.2, 0.86) * rad, 0.2 * rad, 200.0, 340.0, 16), 0.04 * rad, 10)
	for sx in [-1.0, 1.0]:
		K.ball(g, K.candy(col.lightened(0.35), 0.5, 0.2), Vector3(sx * 0.62, -0.12, 0.66) * rad, Vector3(0.22, 0.12, 0.06) * rad, Vector3.ZERO, 16)
	# glossy jelly shine
	K.ball(g, K.glow(Color(1, 1, 1), 1.3), Vector3(-0.46, 0.56, 0.6) * rad, Vector3(0.3, 0.16, 0.06) * rad, Vector3(0, 0, 38), 24).set_meta("noglow", true)
	K.ball(g, K.glow(Color(1, 1, 1), 1.0), Vector3(-0.66, 0.34, 0.6) * rad, Vector3(0.09, 0.09, 0.04) * rad, Vector3.ZERO, 16).set_meta("noglow", true)
	return g

static func _flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m

static func _rover(into: Node3D, at: Vector3, aim: float, mono := false) -> Node3D:
	var rv := K.group(into, at)
	if not mono:
		rv.add_child(R.body("classic_zip"))
		for x in [-1.18, 1.18]:
			for z in [1.04, -1.04]:
				var w := R.wheel("classic_zip")
				w.position = Vector3(x, 0.66, z)
				if z < 0.0:
					w.rotation_degrees = Vector3(0, 180, 0)
				rv.add_child(w)
	var cn := C.build("blaster")
	cn.position = Vector3(0.62, 2.15, 0)
	cn.rotation_degrees = Vector3(0, 0, aim)
	rv.add_child(cn)
	rv.set_meta("cannon", cn)
	if mono:
		_flatten(cn, Color.WHITE)
	return rv

static func _flatten(n: Node, c: Color) -> void:
	var m := _flat(c)
	var stack: Array[Node] = [n]
	while not stack.is_empty():
		var q: Node = stack.pop_back()
		if q is GeometryInstance3D:
			(q as GeometryInstance3D).material_override = m
		for ch in q.get_children():
			stack.append(ch)

static func _bolt(into: Node3D, a: Vector3, b: Vector3, rad: float, mono := false) -> void:
	var path := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 13:
		var t := i / 12.0
		path.append(a.lerp(b, t))
		radii.append(rad * (0.25 + 0.75 * t * t))
	var core: Material = _flat(Color.WHITE) if mono else K.glow(K.CYAN, 2.6, Color(0.6, 0.95, 1.0))
	K.tube(into, core, path, radii, 20)
	if not mono:
		var inner := PackedFloat32Array()
		for i in 13:
			inner.append(radii[i] * 0.5)
		K.tube(into, K.glow(Color(1, 1, 1), 3.0), path, inner, 16)
		K.ball(into, K.glow(Color(0.9, 1.0, 1.0), 3.0), b, Vector3.ONE * rad * 2.6, Vector3.ZERO, 32)

static func _burst(into: Node3D, at: Vector3, s: float) -> void:
	K.puff(into, K.glow(K.GOLD, 2.8, Color(1.0, 0.9, 0.5)), [K.fillet(K.star_pts(8, 1.0, 0.45), 0.08, 3)], at, Vector3(0, 0, 10), 0.08, 0.0, 0.0, 80, Vector3.ONE * s)
	K.puff(into, K.glow(Color(1, 1, 1), 3.0), [K.fillet(K.star_pts(8, 0.6, 0.3), 0.06, 3)], at + Vector3(0, 0, 0.1), Vector3(0, 0, 30), 0.06, 0.0, 0.0, 80, Vector3.ONE * s)

## App icon foreground: rover lower-left firing a bolt into a big pink Gloob that splits into two.
## Muzzle position and firing direction of the rover's cannon, in the parent's space.
static func _aim(rv: Node3D) -> Array:
	var cn: Node3D = rv.get_meta("cannon")
	var mz := rv.transform * (cn.transform * Vector3(0, 2.72, 0))
	var dir := (rv.transform.basis * (cn.transform.basis * Vector3.UP)).normalized()
	return [mz, dir]

static func icon_scene(mono: bool) -> Node3D:
	var r := Node3D.new()
	var pink := Color("FF5CB4")
	var rv := _rover(r, Vector3(-2.6, -3.0, 0.4), -50.0, mono)
	rv.scale = Vector3.ONE * 0.82
	rv.rotation_degrees = Vector3(0, 12, 0)
	var am := _aim(rv)
	var mz: Vector3 = am[0]
	var dir: Vector3 = am[1]
	var hit := mz + dir * 0.95
	var big := hit + dir * 1.75 + Vector3(0.0, 0.35, -0.4)
	gloob(r, big, 1.95, pink, "wow", Vector2(-0.4, -0.5), mono)
	_bolt(r, mz + dir * 0.2, hit, 0.22, mono)
	if not mono:
		_burst(r, hit + Vector3(0, 0, 0.5), 0.62)
		# two smaller Gloobs popping off
		gloob(r, big + Vector3(-1.75, 1.75, 0.6), 0.66, pink, "happy", Vector2(0.3, -0.2))
		gloob(r, big + Vector3(1.85, -1.55, 0.6), 0.62, pink, "happy", Vector2(-0.3, 0.2))
		for q in [Vector3(-1.45, 0.65, 1.0), Vector3(1.55, -0.2, 1.1), Vector3(-1.1, 1.85, 0.9), Vector3(1.0, -1.45, 1.0)]:
			K.ball(r, K.jelly(pink, 0.6), big + q, Vector3.ONE * 0.2, Vector3.ZERO, 24)
	return r

static func splash_scene() -> Node3D:
	var r := Node3D.new()
	var pink := Color("FF5CB4")
	gloob(r, Vector3.ZERO, 1.6, pink, "wow", Vector2(-0.3, -0.4))
	_bolt(r, Vector3(-2.6, -2.5, 1.0), Vector3(-0.9, -1.0, 1.2), 0.22)
	_burst(r, Vector3(-0.95, -1.05, 1.5), 0.55)
	return r

# ------------------------------------------------------------------ store feature graphic layers
static func feature_ground() -> Node3D:
	var r := Node3D.new()
	# a giant candy planet whose top forms the horizon
	var stripes := K.pattern(0, Color("FF8CCB"), Color("FFD1EA"), {"dir": Vector3(0.3, 0.0, 1.0).normalized(), "freq": 40.0, "duty": 0.5, "rough": 0.35})
	K.ball(r, stripes, Vector3(0, -31.2, -6), Vector3.ONE * 60.0, Vector3(0, 0, 0), 128)
	# soft candy hills
	var hills := [[-4.4, -1.7, 1.6, K.MINT], [-2.5, -1.95, 1.25, Color("B9A6FF")], [3.6, -1.75, 1.5, K.GOLD], [4.9, -1.9, 1.0, K.MINT], [0.9, -2.05, 1.0, Color("B9A6FF")]]
	for h in hills:
		K.ball(r, K.candy(h[3], 0.35, 0.6), Vector3(h[0], h[1], -3.5), Vector3(h[2] * 2.2, h[2] * 1.6, 1.4), Vector3.ZERO, 64)
	# lollipop trees
	for q in [[-3.6, -0.6, K.MAGENTA], [4.3, -0.7, K.CYAN], [-1.7, -1.05, K.GOLD]]:
		K.cyl(r, K.candy(K.WHITE, 0.3), Vector3(q[0], q[1] - 0.45, -3.0), 0.05, 0.05, 0.9, Vector3.ZERO, 12)
		K.lathe(r, K.pattern(1, q[2], K.WHITE, {"freq": 4.0, "twist": 8.0, "rough": 0.25}), K.pill_profile(0.32, 0.14, 0.06), Vector3(q[0], q[1] + 0.05, -3.0), Vector3(90, 0, 0), 48)
	# distant planet with a ring
	K.ball(r, K.candy(Color("8B5CF6"), 0.3, 0.6), Vector3(-0.9, 0.55, -8.0), Vector3.ONE * 0.8, Vector3.ZERO, 48)
	K.torus(r, K.candy(K.GOLD, 0.3, 0.6), Vector3(-0.9, 0.55, -8.0), 0.52, 0.66, Vector3(16, 0, -16), 64, 12)
	K.ball(r, K.candy(K.CYAN, 0.3, 0.6), Vector3(-4.3, 1.75, -8.0), Vector3.ONE * 0.5, Vector3.ZERO, 32)
	return r

static func feature_gloobs() -> Node3D:
	var r := Node3D.new()
	gloob(r, Vector3(0.0, 0.0, 0.0), 1.5, Color("FF5CB4"), "wow", Vector2(-0.5, -0.4))
	gloob(r, Vector3(-2.6, 1.3, -0.5), 0.75, Color("3FE0FF"), "happy", Vector2(0.4, -0.3))
	gloob(r, Vector3(2.4, 1.0, -0.3), 0.9, Color("FFC93C"), "wow", Vector2(-0.4, -0.3))
	gloob(r, Vector3(1.4, -1.6, 0.4), 0.48, Color("5CF2A8"), "happy", Vector2(-0.3, 0.0))
	_burst(r, Vector3(-0.9, -0.95, 1.4), 0.5)
	return r

static func feature_rover() -> Node3D:
	var r := Node3D.new()
	var rv := _rover(r, Vector3.ZERO, 18.0)
	var am := _aim(rv)
	_bolt(r, am[0] + am[1] * 0.2, am[0] + am[1] * 2.6, 0.2)
	return r
