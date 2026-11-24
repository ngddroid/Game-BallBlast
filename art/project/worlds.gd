## The eight Blobfall planets as 3D scenes for backdrops.gd. Every builder fills the layers of a bd.Scene:
##   sky (3D clouds, planets, plumes), far, mid, near (scenery, composited with haze + blur), ground (the band
##   below the lip, kept sharp; side props go under s.gprops) and sets s.sky (sky shader) and s.light.
## The layout is seeded per planet only, so the three times of day show the same place.
extends RefCounted

const K = preload("res://kit.gd")
const B = preload("res://bd.gd")

static func build(s) -> void:
	match s.planet:
		0: candy(s)
		1: lagoon(s)
		2: lava(s)
		3: frost(s)
		4: neon(s)
		5: jungle(s)
		6: desert(s)
		_: nebula(s)

# ------------------------------------------------------------------ shared helpers
static func noise(seed: int, freq: float, kind := FastNoiseLite.FRACTAL_FBM, oct := 4) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = kind
	n.fractal_octaves = oct
	return n

## 0 in the middle of the play space, 1 towards the sides (w = half width in pixels).
static func side(px: float, w: float) -> float:
	var t := (px - 700.0) / w
	return 1.0 - exp(-t * t)

static func pxx(x: float, d: float) -> float:
	return 700.0 + B.F * x / d

## Pixel height above the horizon (positive up) of a world point.
static func pxh(p: Vector3) -> float:
	return B.F * (p.y - B.CH) / (-p.z) + B.F * B.CH / (-p.z)

static func defaults(s, sky: Dictionary, light: Dictionary) -> void:
	var t: int = s.tod
	var L := {
		"key_dir": [Vector3(0.62, 0.62, 0.45), Vector3(0.86, 0.2, 0.22), Vector3(0.55, 0.62, 0.35)][t],
		"key_col": [Color("FFF1DE"), Color("FFB27A"), Color("AFC3FF")][t],
		"key_e": [0.95, 1.15, 0.55][t],
		"fill_dir": Vector3(-0.7, 0.35, 0.6),
		"fill_col": [Color("BFD8FF"), Color("D99AE0"), Color("7A6CD8")][t],
		"fill_e": [0.22, 0.28, 0.2][t],
		"rim_dir": [Vector3(0.15, 0.4, -0.9), Vector3(0.45, 0.12, -0.88), Vector3(0.3, 0.45, -0.85)][t],
		"rim_col": [Color("FFF0D8"), Color("FF9A5A"), Color("9FB8FF")][t],
		"rim_e": [0.5, 0.9, 0.45][t],
		"amb": [0.42, 0.4, 0.42][t],
		"exposure": [1.0, 1.0, 1.15][t],
		"soft": [2.0, 2.5, 2.0][t],
		"sat": 1.15,
		"rim_sky": [Color("D2E8FF"), Color("FFB4C4"), Color("8C90FF")][t],
		"rim_sky_e": [0.3, 0.38, 0.35][t],
	}
	L.merge(light, true)
	s.light = L
	var S := {
		"ys": Vector4(0, 680, 1220, B.YH),
		"sun": Vector2(1215, [330, 430, 340][t]),
		"sun_r": [40.0, 52.0, 44.0][t],
		"moon": 1.0 if t == 2 else 0.0,
		"stars": 1.0 if t == 2 else 0.0,
	}
	S.merge(sky, true)
	s.sky = S

## The ground band: a flat surface from the bottom of the image to a lip cylinder (radius r) whose top
## silhouette lands just above row 2070. Returns the lip depth.
static func ground_band(s, gm: ShaderMaterial, lip: Material, r := 0.2) -> float:
	var g: Node3D = s.L["ground"]
	s.lip_d = B.lip_depth(r, 0.0, B.LIP - 0.35)
	var d0 := 8.0
	var d1: float = s.lip_d
	var pm := PlaneMesh.new()
	pm.size = Vector2(40.0, d1 - d0)
	K.put(g, pm, gm, Vector3(0, 0, -(d0 + d1) * 0.5))
	gm.set_shader_parameter("lip_z", -d1)
	gm.set_shader_parameter("lip_r", r)
	K.cyl(g, lip, Vector3(0, 0, -d1), r, r, 40.0, Vector3(0, 0, 90), 64)
	return d1

## Rounded lip: base colour darkening towards the bottom of the roll, a bright highlight band near the top.
static func lip_mat(c: Color, hi: Color, glow := 0.0, r := 0.2, o := {}) -> ShaderMaterial:
	var d := {"pat": 6, "pat_s": r, "col2": hi, "pat_b": 0.9, "pat_v": Vector4(0.68, 1.0, 0.35 + glow, 0), "rough": 0.3, "spec": 0.5, "rim": 0.2,
		"emit": c, "emit_e": 0.08 + glow * 0.5}
	d.merge(o, true)
	return B.mat(c, d)

## A ridge of hills: crest at depth dc(x) with pixel height crest(x) above the local ground row, width w (depth units
## as a fraction of dc). Returns height at (x, d).
static func ridge_h(x: float, d: float, dc: float, crest_px: float, w: float, base := -0.6) -> float:
	var t := (d - dc) / (dc * w)
	var b := exp(-t * t * 2.2)
	return base + crest_px * b * d / B.F

## 0 in the valley (centre of the view), 1 on the plateau at the sides.
static func valley(px: float, inner := 360.0, outer := 640.0) -> float:
	return smoothstep(inner, outer, absf(px - 700.0))

## Depth at which a valley floor at height -v shows on image row py.
static func floor_d(py: float, v: float) -> float:
	return B.F * (B.CH + v) / (py - B.YH)

## Smooth round hills: list of [px, d, radius px, top row] (top row = image row of the summit). Returns the
## height of the highest mound at (x, d), or -INF.
static func mounds(x: float, d: float, list: Array) -> float:
	var best := -INF
	for m in list:
		var d0: float = m[1]
		var x0 := B.wx(m[0], d0)
		var r: float = m[2] * d0 / B.F
		var top := B.wy(m[3], d0)
		var q := ((x - x0) * (x - x0) + (d - d0) * (d - d0) * 0.6) / (r * r)
		var k := clampf(sqrt(q), 0.0, 1.6)
		var prof := 1.0 - smoothstep(0.0, 1.0, k / 1.6)
		best = maxf(best, -60.0 + (top + 60.0) * prof * prof * (3.0 - 2.0 * prof))
	return best

## Pixel height of a world point above a valley floor at -v.
static func above(p: Vector3, v: float) -> float:
	return pxh(p) + v * B.F / (-p.z)

## Mountain range: height = (base + hpx * shaped noise) pixels above the floor row, scaled down to env_c in the
## middle of the view. Returns the height function.
static func ranges(s, layer: String, V: float, d0: float, d1: float, seed: int, hpx: float, env_c: float, freq: float, ridged: bool, cf: Callable, m: Material, base_px := 30.0, env_w := 430.0) -> Callable:
	var nf := noise(seed, freq, FastNoiseLite.FRACTAL_RIDGED if ridged else FastNoiseLite.FRACTAL_FBM, 4 if ridged else 3)
	var hf := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var env := env_c + (1.0 - env_c) * side(px, env_w)
		var n := clampf(0.5 + (0.55 if ridged else 0.75) * nf.get_noise_2d(x, d), 0.0, 1.0)
		var front := smoothstep(d0, d0 * 1.25, d)
		return -V + (base_px + hpx * n * n * (3.0 - 2.0 * n)) * env * front * d / B.F
	B.terrain(s.L[layer], m, d0, d1, 280, 70, hf, cf)
	return hf

static func vmat(rough := 0.75, spec := 0.15, rim := 0.2, o := {}) -> ShaderMaterial:
	var d := {"use_vcol": 1.0, "rough": rough, "spec": spec, "rim": rim}
	d.merge(o, true)
	return B.mat(Color.WHITE, d)

## Random (x, d) positions spread over a depth range, denser towards the sides.
static func scatter(rng: RandomNumberGenerator, n: int, d0: float, d1: float, px0 := -150.0, px1 := 1550.0, side_bias := 0.6, side_w := 380.0) -> Array:
	var out := []
	var tries := 0
	while out.size() < n and tries < n * 50:
		tries += 1
		var d := d0 * pow(d1 / d0, rng.randf())
		var px := rng.randf_range(px0, px1)
		if rng.randf() > (1.0 - side_bias) + side_bias * side(px, side_w):
			continue
		out.append(Vector2(B.wx(px, d), d))
	return out

static func cloud_mat(top: Color, bottom: Color, e := 0.0) -> ShaderMaterial:
	return B.mat(bottom, {"top_col": top, "top_amt": 1.0, "top_lo": -0.35, "top_hi": 0.75, "rough": 1.0, "spec": 0.0, "rim": 0.9, "back_lit": 0.5, "emit": top, "emit_e": e})

## A cloud placed in image space: centre (px, py) of its base, width in pixels, depth d.
static func cloud_px(s, px: float, py: float, wpx: float, m: Material, d := 9000.0, tall := 1.0) -> void:
	B.cloud(s.L["sky"], B.at(px, py, d), wpx * d / B.F, m, s.rng, tall)

# ------------------------------------------------------------------ 0 Candy Moon
static func candy(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("6AB4FF"), Color("5A5FCC"), Color("141149")][t],
		"c1": [Color("9AD2FF"), Color("A27FDE"), Color("2A2272")][t],
		"c2": [Color("E2DDFB"), Color("FF9CC2"), Color("573C96")][t],
		"c3": [Color("FFCDE8"), Color("FFBE92"), Color("9468B8")][t],
		"c4": [Color("FFCDE8"), Color("FFB08E"), Color("8A5EAE")][t],
		"sun_c": [Color("FFFCEE"), Color("FFEDB8"), Color("F6F2FF")][t],
		"halo_c": [Color("FFF4D6"), Color("FFB27A"), Color("C9C2FF")][t],
		"halo_r": [120.0, 210.0, 110.0][t], "halo_a": [0.5, 0.6, 0.35][t],
		"glow_r": [600.0, 900.0, 520.0][t], "glow_a": [0.22, 0.42, 0.16][t],
		"wisps": [0.35, 0.5, 0.22][t],
		"wisp_c": [Color("FFFFFF"), Color("FFE0C8"), Color("9C8AD8")][t],
		"wisp_c2": [Color("FFE4F2"), Color("FF9EBB"), Color("5E4AA0")][t],
		"amb_top": [Color("8EC6FF"), Color("8E78DC"), Color("2C2A80")][t],
		"amb_hor": [Color("FFE2F2"), Color("FFB6A2"), Color("6C4CA6")][t],
		"amb_gnd": [Color("D8A6D8"), Color("C27CA6"), Color("3C2C66")][t],
	}, {})
	var rng: RandomNumberGenerator = s.rng
	var glow := 0.9 if t == 2 else 0.0

	# sky: cotton-candy clouds high in the corners and low behind the mountains
	var cm := cloud_mat([Color("FFFFFF"), Color("FFE6D2"), Color("B8B0F0")][t], [Color("FFC4E4"), Color("E888B8"), Color("4A3C96")][t])
	cloud_px(s, 120, 360, 380, cm)
	cloud_px(s, 1060, 560, 260, cm, 9000.0, 0.8)
	cloud_px(s, 160, 1440, 380, cm, 9000.0, 0.9)
	cloud_px(s, 690, 1500, 300, cm, 9000.0, 0.7)
	cloud_px(s, 1250, 1420, 420, cm, 9000.0, 1.0)

	var V := 34.0
	var tmat := B.mat(Color.WHITE, {"use_vcol": 1.0, "rough": 0.75, "spec": 0.15, "rim": 0.2})
	var stick := B.mat(Color("FFF8F0"), {"rough": 0.4, "spec": 0.4, "rim": 0.4})
	var pal := [[Color("FF5FA2"), Color("FFFFFF")], [Color("FFC93C"), Color("FF7A59")], [Color("5CE8A8"), Color("FFFFFF")], [Color("B98CFF"), Color("FFFFFF")], [Color("3FD8FF"), Color("FFFFFF")]]
	var drops := [Color("FF4F8B"), Color("FFB13B"), Color("6FE06B"), Color("4FC8FF"), Color("B27BFF")]

	# far: lavender mountains with cream icing caps
	var nf := noise(11, 0.0011, FastNoiseLite.FRACTAL_FBM, 3)
	var nc := noise(12, 0.008, FastNoiseLite.FRACTAL_FBM, 2)
	var far_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var env := 0.38 + 0.62 * side(px, 430.0)
		var n := clampf(0.5 + 0.75 * nf.get_noise_2d(x, d), 0.0, 1.0)
		var front := smoothstep(1500.0, 1900.0, d)
		return -V + (40.0 + 280.0 * n * n * (3.0 - 2.0 * n)) * env * front * d / B.F
	var far_c := func(p: Vector3, n: Vector3) -> Color:
		var h := pxh(p) + V * B.F / (-p.z)
		var base := Color("7F6BE2").lerp(Color("B39CFF"), clampf(h / 260.0, 0.0, 1.0))
		var th := 150.0 + 40.0 * nc.get_noise_2d(p.x, p.z)
		var drip := 14.0 * sin(p.x * 0.04) * sin(p.x * 0.011 + 1.0)
		var cap := smoothstep(th + drip, th + drip + 8.0, h)
		return base.lerp(Color("FFF5EC"), cap)
	B.terrain(s.L["far"], B.mat(Color.WHITE, {"use_vcol": 1.0, "rough": 0.7, "spec": 0.2, "rim": 0.25}), 1500.0, 4500.0, 260, 70, far_h, far_c)

	# mid: rolling candy hill ridges across the valley, with lollipop trees and gumdrop bushes
	var nm := noise(21, 0.004, FastNoiseLite.FRACTAL_FBM, 3)
	var nm2 := noise(22, 0.0025, FastNoiseLite.FRACTAL_FBM, 2)
	var mid_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var sd := side(px, 420.0)
		var a: float = ridge_h(x, d, 1100.0 + 150.0 * nm2.get_noise_1d(x * 0.3), (70.0 + 80.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 0.0))) * (0.5 + 0.5 * sd), 0.3, 0.0)
		var b: float = ridge_h(x, d, 680.0 + 90.0 * nm2.get_noise_1d(x * 0.4 + 90.0), (50.0 + 60.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 50.0))) * (0.55 + 0.45 * sd), 0.28, 0.0)
		return -V + maxf(a, b)
	var mid_c := func(p: Vector3, n: Vector3) -> Color:
		var k := 0.5 + 0.5 * nm2.get_noise_2d(p.x * 1.5, p.z)
		var c := Color("F77CC0").lerp(Color("A884F0"), smoothstep(0.3, 0.7, k))
		c = c.lerp(Color("FFC6E6"), 0.35 * smoothstep(0.85, 1.0, n.y))
		var rx := 26.0 * sin(-p.z * 0.011 + 0.7) + 10.0 * sin(-p.z * 0.029 + 2.0) - 4.0
		var rv := absf(p.x - rx) / (3.2 - p.z * 0.006)
		return c.lerp(Color("8FF2E4"), (1.0 - smoothstep(0.75, 1.0, rv)) * (1.0 - smoothstep(-V + 0.5, -V + 3.0, p.y)))
	B.terrain(s.L["mid"], tmat, 430.0, 1700.0, 260, 80, mid_h, mid_c)
	for q in scatter(rng, 34, 520.0, 1300.0, -150.0, 1550.0, 0.6, 380.0):
		var x: float = q.x
		var d: float = q.y
		var pc: Array = pal[rng.randi() % pal.size()]
		B.lollipop(s.L["mid"], Vector3(x, mid_h.call(x, d) - 0.3, -d), rng.randf_range(34.0, 70.0) * d / B.F, pc[0], pc[1], stick, rng, glow * 0.5)
	for q in scatter(rng, 40, 480.0, 1300.0, -150.0, 1550.0, 0.4, 380.0):
		var x: float = q.x
		var d: float = q.y
		var rpx := rng.randf_range(6.0, 13.0)
		B.gumdrop(s.L["mid"], Vector3(x, mid_h.call(x, d) - rpx * 0.15 * d / B.F, -d), rpx * d / B.F, drops[rng.randi() % drops.size()], glow * 0.7)

	# near: the valley floor below the plateau with gentle mounds, big round candy hills framing the sides
	var nn := noise(31, 0.012, FastNoiseLite.FRACTAL_FBM, 3)
	var hills := [[-160.0, 80.0, 900.0, 1590.0], [160.0, 170.0, 520.0, 1700.0], [1560.0, 74.0, 900.0, 1575.0], [1290.0, 180.0, 520.0, 1690.0],
		[430.0, 340.0, 420.0, 1800.0], [990.0, 310.0, 460.0, 1790.0]]
	var river := func(x: float, d: float) -> float:
		var rx := 26.0 * sin(d * 0.011 + 0.7) + 10.0 * sin(d * 0.029 + 2.0) - 4.0
		return absf(x - rx) / (3.2 + d * 0.006)
	var near_h := func(x: float, d: float) -> float:
		var rv: float = river.call(x, d)
		var floor_y := -V + (0.5 + 0.5 * nn.get_noise_2d(x, d)) * 40.0 * d / B.F * smoothstep(0.8, 2.5, rv) - 0.6 * (1.0 - smoothstep(0.6, 1.2, rv))
		return maxf(floor_y, mounds(x, d, hills))
	var near_c := func(p: Vector3, n: Vector3) -> Color:
		var k := clampf((p.y + V) / (V + 6.0), 0.0, 1.0)
		var j := 0.5 + 0.5 * nn.get_noise_2d(p.x * 0.15 + 9.0, p.z * 0.15)
		var c := Color("A06AEA").lerp(Color("FF62AC"), smoothstep(0.2, 0.8, k * 0.7 + j * 0.3))
		c = c.lerp(Color("FFB6DA"), 0.35 * smoothstep(0.88, 1.0, n.y) * k)
		var rv: float = river.call(p.x, -p.z)
		var low := 1.0 - smoothstep(-V + 0.4, -V + 2.5, p.y)
		c = c.lerp(Color("FFE4F2"), (1.0 - smoothstep(0.85, 1.4, rv)) * low)
		return c.lerp(Color("7FF0E0"), (1.0 - smoothstep(0.6, 1.0, rv)) * low)
	B.terrain(s.L["near"], tmat, 20.0, 520.0, 300, 120, near_h, near_c)
	for q in [Vector2(-30, 50.0), Vector2(120, 74.0), Vector2(1320, 52.0), Vector2(1470, 70.0)]:
		var d: float = q.y
		var x := B.wx(q.x, d)
		var pc: Array = pal[rng.randi() % pal.size()]
		B.lollipop(s.L["near"], Vector3(x, near_h.call(x, d) - 0.3, -d), rng.randf_range(300.0, 380.0) * d / B.F, pc[0], pc[1], stick, rng, glow * 0.5)
	for q in scatter(rng, 18, 200.0, 480.0, -100.0, 1500.0, 0.3, 380.0):
		var x: float = q.x
		var d: float = q.y
		var pc: Array = pal[rng.randi() % pal.size()]
		B.lollipop(s.L["near"], Vector3(x, near_h.call(x, d) - 0.3, -d), rng.randf_range(50.0, 90.0) * d / B.F, pc[0], pc[1], stick, rng, glow * 0.5)
	for q in scatter(rng, 30, 190.0, 480.0, -100.0, 1500.0, 0.3, 380.0):
		var x: float = q.x
		var d: float = q.y
		var rpx := rng.randf_range(9.0, 18.0)
		B.gumdrop(s.L["near"], Vector3(x, near_h.call(x, d) - rpx * 0.15 * d / B.F, -d), rpx * d / B.F, drops[rng.randi() % drops.size()], glow * 0.7)
	for q in [Vector2(30, 46.0), Vector2(1380, 44.0), Vector2(230, 96.0), Vector2(1190, 100.0), Vector2(-60, 90.0)]:
		var d: float = q.y
		var x := B.wx(q.x, d)
		var rpx := rng.randf_range(26.0, 44.0)
		B.gumdrop(s.L["near"], Vector3(x, near_h.call(x, d) - rpx * 0.15 * d / B.F, -d), rpx * d / B.F, drops[rng.randi() % drops.size()], glow * 0.7)

	# ground: mint frosting turf, creamy lip, a sprinkle of sprinkles, gumdrops at the far sides
	var gm := B.ground_mat(0, {"c1": Color("6FE6B0"), "c2": Color("3DBE8C"), "c3": Color("C8FFE6")})
	var ld := ground_band(s, gm, lip_mat(Color("FFDCCB"), Color("FFFFFF"), 0.0, 0.25), 0.25)
	var spr := [Color("FF5FA2"), Color("FFD23C"), Color("3FD8FF"), Color("FFFFFF"), Color("B98CFF")]
	var g: Node3D = s.L["ground"]
	for i in 22:
		var d := rng.randf_range(10.5, ld - 0.8)
		var x := B.wx(rng.randf_range(20.0, 1380.0), d)
		var m := B.mat(spr[i % spr.size()], {"rough": 0.3, "spec": 0.5, "rim": 0.3})
		K.capsule(g, m, Vector3(x, 0.035, -d), 0.035, 0.2, Vector3(0, rng.randf_range(0, 180), 90))
	for q in [Vector2(-5.9, ld - 1.2), Vector2(-5.2, ld - 0.4), Vector2(5.4, ld - 0.6), Vector2(6.2, ld - 1.6)]:
		B.gumdrop(s.gprops, Vector3(q.x, -0.05, -q.y), rng.randf_range(0.45, 0.6), drops[rng.randi() % drops.size()], glow * 0.7)


# ------------------------------------------------------------------ 1 Coral Lagoon
static func lagoon(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("1D93EC"), Color("3B4CB4"), Color("0A1540")][t],
		"c1": [Color("55C3F7"), Color("9566C4"), Color("173068")][t],
		"c2": [Color("A6E6FA"), Color("FF8DA0"), Color("2C5890")][t],
		"c3": [Color("E6FAF2"), Color("FFC07A"), Color("5784AE")][t],
		"c4": [Color("E6FAF2"), Color("FFB070"), Color("4A78A6")][t],
		"sun_c": [Color("FFFDF0"), Color("FFE6A8"), Color("F4F6FF")][t],
		"halo_c": [Color("FFF6DA"), Color("FFA060"), Color("BFD4FF")][t],
		"halo_r": [130.0, 220.0, 110.0][t], "halo_a": [0.55, 0.65, 0.35][t],
		"glow_r": [650.0, 950.0, 520.0][t], "glow_a": [0.25, 0.45, 0.16][t],
		"wisps": [0.3, 0.5, 0.18][t],
		"wisp_c": [Color("FFFFFF"), Color("FFD8B8"), Color("8FA8D8")][t],
		"wisp_c2": [Color("D8F4FF"), Color("FF98A8"), Color("3E5C90")][t],
		"amb_top": [Color("6CC4FF"), Color("8C70D0"), Color("1C3270")][t],
		"amb_hor": [Color("D8F6F4"), Color("FFB890"), Color("4A72A6")][t],
		"amb_gnd": [Color("F0D8A0"), Color("D89070"), Color("2A3A60")][t],
	}, {"key_dir": [Vector3(0.55, 0.62, -0.12), Vector3(0.82, 0.2, -0.3), Vector3(0.5, 0.45, -0.5)][t]})
	var rng: RandomNumberGenerator = s.rng
	var glow := 1.0 if t == 2 else 0.0
	var cm := cloud_mat([Color("FFFFFF"), Color("FFE2C4"), Color("A8B8E8")][t], [Color("C4E6FA"), Color("E890A0"), Color("34487E")][t])
	cloud_px(s, 140, 330, 360, cm)
	cloud_px(s, 980, 600, 240, cm, 9000.0, 0.8)
	cloud_px(s, 220, 1480, 520, cm, 9000.0, 1.5)
	cloud_px(s, 1180, 1460, 600, cm, 9000.0, 1.7)
	cloud_px(s, 700, 1520, 300, cm, 9000.0, 0.8)
	# the sea, from just behind the lip to the horizon (far layer so the islands sit in it)
	var wm := B.water_mat({
		"shallow": [Color("1FD8C8"), Color("3AB8B8"), Color("16708C")][t],
		"deep": [Color("0592C0"), Color("2E68A8"), Color("0E3470")][t],
		"far_c": [Color("8FD8EE"), Color("F0A090"), Color("3E6A9C")][t],
		"reef": [Color("2E9AB0"), Color("6A6AA8"), Color("1A3A70")][t],
		"lum": Color("4FFFE6"), "lum_e": glow * 1.6, "d_shallow": 80.0})
	var pm := PlaneMesh.new()
	pm.size = Vector2(80000, 80000)
	K.put(s.L["far"], pm, wm, Vector3(0, -0.28, -40000.0 - 19.0))
	# far: islands with palms on the horizon
	var sand := B.mat(Color("F2D49A"), {"rough": 0.8, "spec": 0.2, "rim": 0.3})
	var green := B.mat(Color("2FB86A"), {"rough": 0.8, "spec": 0.1, "rim": 0.4, "top_col": Color("7EE070"), "top_amt": 0.6, "top_lo": 0.4, "top_hi": 0.95, "var_amt": 0.15, "var_s": 0.05})
	var trunk := B.mat(Color("A8784E"), {"rough": 0.8, "spec": 0.1, "rim": 0.3})
	var leaf := B.mat(Color("2EAF55"), {"rough": 0.7, "spec": 0.15, "rim": 0.5, "back_lit": 0.4})
	var lamp := B.mat(Color("FFD080"), {"emit": Color("FFB050"), "emit_e": 3.0 * glow, "rim": 0.0})
	for q in [[230.0, 2200.0, 520.0, 1488.0, 4], [1170.0, 3000.0, 400.0, 1512.0, 3], [620.0, 5200.0, 240.0, 1548.0, 2], [1420.0, 1500.0, 300.0, 1470.0, 2]]:
		var d: float = q[1]
		var w: float = q[2] * d / B.F
		var h: float = (B.YH + B.F * B.CH / d - q[3]) * d / B.F
		var isl := B.island(s.L["far"], Vector3(B.wx(q[0], d), -0.3, -d), w, h, sand, green, trunk, leaf, rng, q[4])
		K.ball(isl, lamp, Vector3(w * 0.1, h * 0.25, w * 0.2), Vector3.ONE * w * 0.025, Vector3.ZERO, 10)
	# mid: soft coral heads in the shallows towards the sides, a sandbar with palms on the right
	var bar := B.blob_mesh(PackedVector2Array([Vector2(1.0, -0.1), Vector2(0.95, 0.03), Vector2(0.6, 0.1), Vector2(0.0, 0.13)]), 72, 0.1, 1.5, 77)
	var bd := 260.0
	K.put(s.L["mid"], bar, sand, Vector3(B.wx(1240, bd), -0.4, -bd), Vector3.ZERO, Vector3(60, 30, 20))
	for i in 3:
		B.palm(s.L["mid"], Vector3(B.wx(1200 + i * 50, bd) , 0.8, -bd - i * 3.0), rng.randf_range(14.0, 20.0), trunk, leaf, rng, 1.0)
	# near: palms leaning in from the edges on little sand mounds
	for q in [[-70.0, 42.0, 560.0, 1.0], [40.0, 60.0, 440.0, 1.0], [1470.0, 44.0, 600.0, -1.0], [1360.0, 70.0, 380.0, -1.0]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		K.put(s.L["near"], B.blob_mesh(PackedVector2Array([Vector2(1.0, -0.2), Vector2(0.9, 0.05), Vector2(0.5, 0.18), Vector2(0.0, 0.22)]), 32, 0.2, 2.0, rng.randi()), sand, Vector3(x, -0.3, -d), Vector3.ZERO, Vector3(3.4, 2.4, 2.6))
		var pg := B.palm(s.L["near"], Vector3(x, 0.4, -d), q[2] * d / B.F, trunk, leaf, rng, 1.2)
		pg.rotation_degrees = Vector3(0, 0, -14.0 * q[3])
	# ground: golden sand, wet glossy lip, a few shells and a starfish
	var gm := B.ground_mat(1, {"c1": Color("F7D58F"), "c2": Color("E2AD62"), "c3": Color("B88652")})
	var ld := ground_band(s, gm, lip_mat(Color("B98856"), Color("FFF8EA"), 0.0, 0.2, {"rough": 0.12, "spec": 0.9}), 0.2)
	var g: Node3D = s.L["ground"]
	var shell := B.mat(Color("FFE6E0"), {"rough": 0.35, "spec": 0.5, "rim": 0.4, "pat": 4, "col2": Color("FFB8A8"), "pat_s": 0.0, "pat_v": Vector4(12, 0, 0, 0)})
	for q in [Vector2(260, 13.5), Vector2(1100, 15.0), Vector2(820, 11.0), Vector2(480, 17.0)]:
		var d: float = q.y
		K.ball(g, shell, Vector3(B.wx(q.x, d), 0.0, -d), Vector3(0.42, 0.14, 0.34), Vector3(0, rng.randf_range(0, 180), 0), 24)
	var star := B.mat(Color("FF7A59"), {"rough": 0.6, "spec": 0.3, "rim": 0.4, "var_amt": 0.2, "var_s": 12.0})
	K.puff(g, star, [K.fillet(K.star_pts(5, 1.0, 0.45), 0.12)], Vector3(B.wx(330, 11.5), 0.03, -11.5), Vector3(-90, 0, 20), 0.18, 0.0, 0.08, 80, Vector3.ONE * 0.3)
	K.puff(s.gprops, star, [K.fillet(K.star_pts(5, 1.0, 0.45), 0.12)], Vector3(5.6, 0.25, -(ld - 0.8)), Vector3(-60, 0, -10), 0.18, 0.0, 0.08, 80, Vector3.ONE * 0.45)
	K.ball(s.gprops, shell, Vector3(-5.5, 0.05, -(ld - 0.6)), Vector3(0.7, 0.3, 0.55), Vector3(0, 30, 0), 24)

# ------------------------------------------------------------------ 2 Lava Forge
static func lava(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("3A1552"), Color("230F3C"), Color("0E0618")][t],
		"c1": [Color("8A2C6C"), Color("681B52"), Color("2A0B30")][t],
		"c2": [Color("E04E5E"), Color("C83A44"), Color("4E1434")][t],
		"c3": [Color("FF9A5C"), Color("FF7A3C"), Color("8A2C34")][t],
		"c4": [Color("FF8A50"), Color("FF6A34"), Color("7A2430")][t],
		"ys": Vector4(0, 640, 1180, B.YH),
		"sun_c": [Color("FFE2B0"), Color("FFC890"), Color("F0E2FF")][t],
		"halo_c": [Color("FFA060"), Color("FF7040"), Color("C8A8FF")][t],
		"halo_r": [170.0, 240.0, 110.0][t], "halo_a": [0.5, 0.6, 0.3][t],
		"glow_r": [700.0, 900.0, 500.0][t], "glow_a": [0.3, 0.45, 0.12][t],
		"wisps": [0.45, 0.5, 0.3][t],
		"wisp_c": [Color("FFB890"), Color("FF9070"), Color("6A3A6A")][t],
		"wisp_c2": [Color("7A3A6A"), Color("5A2050"), Color("2A1030")][t],
		"amb_top": [Color("6A3A9A"), Color("5A2478"), Color("221034")][t],
		"amb_hor": [Color("D05A80"), Color("C04A60"), Color("5A2440")][t],
		"amb_gnd": [Color("5A1E34"), Color("4A1828"), Color("2E0E1C")][t],
	}, {"key_col": [Color("FFC898"), Color("FF9A60"), Color("B8A8FF")][t], "key_e": [1.0, 1.2, 0.5][t],
		"fill_col": [Color("C070C0"), Color("A050A0"), Color("5A3A9A")][t], "rim_col": [Color("FF9050"), Color("FF7030"), Color("FF6030")][t],
		"rim_e": [0.9, 1.2, 0.8][t], "rim_sky": [Color("FF9A70"), Color("FF7A50"), Color("B060A0")][t], "exposure": [1.0, 1.0, 1.2][t]})
	var rng: RandomNumberGenerator = s.rng
	var V := 30.0
	var night := t == 2
	var hot := Color("FF7A1E")
	var lava_e: float = [2.2, 2.6, 3.2][t]
	# ash clouds and the smoke plume
	var cm := cloud_mat([Color("B07A8A"), Color("A0606A"), Color("4A2A44")][t], [Color("5A2A4A"), Color("4A1C3A"), Color("1E0E20")][t])
	cloud_px(s, 160, 380, 380, cm, 9000.0, 0.7)
	cloud_px(s, 1240, 1450, 560, cm, 9000.0, 1.1)
	cloud_px(s, 120, 1480, 420, cm, 9000.0, 0.9)
	var smoke := cloud_mat([Color("C88A9A"), Color("B07080"), Color("4A2A44")][t], [Color("8A4A6A"), Color("6A3050"), Color("241020")][t])
	for i in 14:
		var k := float(i) / 13.0
		cloud_px(s, 332.0 - 230.0 * k * k, 1300.0 - 330.0 * k, 60.0 + 190.0 * k, smoke, 7000.0, 0.8)
	# far: jagged obsidian ranges and the volcano
	var rock_c := func(p: Vector3, n: Vector3) -> Color:
		var h := above(p, V)
		return Color("2A1840").lerp(Color("6A3A6A"), clampf(h / 280.0, 0.0, 1.0)).lerp(Color("1A0C24"), 0.4 * (1.0 - n.y))
	ranges(s, "far", V, 1700.0, 6000.0, 41, 230.0, 0.32, 0.0013, true, rock_c, vmat(0.45, 0.35, 0.3, {"pat": 5, "col2": hot, "pat_s": 0.006, "pat_b": lava_e * 0.6, "pat_v": Vector4(0.03, -V + 60.0, -V, 0)}))
	var vd := 3200.0
	var vR := 400.0 * vd / B.F
	var vH := (B.YH + B.F * (B.CH + V) / vd - 1320.0) * vd / B.F
	var vrock := B.mat(Color("3A2030"), {"pat": 5, "col2": hot, "pat_s": 0.004, "pat_b": lava_e, "pat_v": Vector4(0.035, -V + vH * 0.2, -V + vH, 0), "rough": 0.5, "spec": 0.3, "rim": 0.4})
	var crater := B.mat(Color("FFB040"), {"emit": Color("FF8A2A"), "emit_e": 4.0, "rim": 0.0})
	B.volcano(s.L["far"], Vector3(B.wx(330, vd), -V, -vd), vR, vH, vrock, crater, rng)
	# mid: obsidian hills with glowing lava in the low ground
	var nm := noise(43, 0.004, FastNoiseLite.FRACTAL_FBM, 3)
	var mid_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var sd := side(px, 420.0)
		var a: float = ridge_h(x, d, 1200.0 + 150.0 * nm.get_noise_1d(x * 0.3), (80.0 + 90.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 0.0))) * (0.5 + 0.5 * sd), 0.3, 0.0)
		var b: float = ridge_h(x, d, 700.0 + 90.0 * nm.get_noise_1d(x * 0.4 + 90.0), (50.0 + 70.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 50.0))) * (0.55 + 0.45 * sd), 0.28, 0.0)
		return -V + maxf(maxf(a, b), 0.0) + nm.get_noise_2d(x * 3.0, d * 3.0) * 1.5
	var mid_c := func(p: Vector3, n: Vector3) -> Color:
		return Color("2E1A34").lerp(Color("5A3450"), smoothstep(0.75, 1.0, n.y) * 0.6)
	B.terrain(s.L["mid"], vmat(0.35, 0.45, 0.3, {"pat": 5, "col2": hot, "pat_s": 0.02, "pat_b": lava_e, "pat_v": Vector4(0.035, -V + 6.0, -V + 0.5, 0)}), 430.0, 1800.0, 260, 80, mid_h, mid_c)
	# near: a winding lava river across the valley floor, basalt spires framing the sides
	var nn := noise(45, 0.012, FastNoiseLite.FRACTAL_FBM, 3)
	var river := func(x: float, d: float) -> float:
		var rx := 30.0 * sin(d * 0.010 + 2.2) + 12.0 * sin(d * 0.027 + 0.5) + 6.0
		return absf(x - rx) / (2.2 + d * 0.005)
	var hills := [[-160.0, 80.0, 900.0, 1600.0], [150.0, 170.0, 520.0, 1715.0], [1560.0, 74.0, 900.0, 1585.0], [1290.0, 180.0, 520.0, 1705.0],
		[440.0, 340.0, 420.0, 1805.0], [1000.0, 300.0, 460.0, 1795.0]]
	var near_h := func(x: float, d: float) -> float:
		var rv: float = river.call(x, d)
		var floor_y := -V + (0.5 + 0.5 * nn.get_noise_2d(x, d)) * 40.0 * d / B.F * smoothstep(0.8, 2.5, rv) - 0.8 * (1.0 - smoothstep(0.6, 1.2, rv))
		return maxf(floor_y, mounds(x, d, hills)) + nn.get_noise_2d(x * 4.0, d * 4.0) * 0.4
	var near_c := func(p: Vector3, n: Vector3) -> Color:
		var rv: float = river.call(p.x, -p.z)
		var low := 1.0 - smoothstep(-V + 0.3, -V + 2.5, p.y)
		var c := Color("2C1A3C").lerp(Color("5C3460"), 0.6 * smoothstep(0.8, 1.0, n.y))
		var r := (1.0 - smoothstep(0.55, 1.1, rv)) * low
		c = c.lerp(Color("FF8A2A").lerp(Color("FFD060"), 1.0 - smoothstep(0.0, 0.5, rv)), r)
		return Color(c.r, c.g, c.b, 1.0 - r)
	B.terrain(s.L["near"], vmat(0.22, 0.6, 0.45, {"vcol_emit": lava_e * 0.45, "pat": 5, "col2": hot, "pat_s": 0.05, "pat_b": lava_e * 0.4, "pat_v": Vector4(0.025, -V + 8.0, -V + 1.0, 0)}), 20.0, 520.0, 300, 120, near_h, near_c)
	var basalt := B.mat(Color("2C1C3C"), {"rough": 0.3, "spec": 0.55, "rim": 0.6, "top_col": Color("6A3A5A"), "top_amt": 0.5, "pat": 5, "col2": hot, "pat_s": 0.25, "pat_b": lava_e * 0.5, "pat_v": Vector4(0.03, 2.0, -2.0, 0)})
	for q in [[-40.0, 52.0, 5], [110.0, 76.0, 3], [1330.0, 54.0, 5], [1460.0, 70.0, 4], [230.0, 130.0, 2], [1180.0, 140.0, 3]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		var y0: float = near_h.call(x, d)
		for i in q[2]:
			var r := rng.randf_range(80.0, 150.0) * d / B.F
			var hh := rng.randf_range(1.4, 3.2)
			K.put(s.L["near"], B.rock_mesh(rng.randi(), 0.3, 12), basalt, Vector3(x + rng.randf_range(-1.0, 1.0) * r * 1.2, y0 + r * 0.4, -d + rng.randf_range(-1.0, 1.0) * r), Vector3(rng.randf_range(-10, 10), rng.randf_range(0, 360), rng.randf_range(-10, 10)), Vector3(r, r * hh, r))
	var ember := B.mat(Color("FFB050"), {"emit": Color("FF9A30"), "emit_e": 5.0, "rim": 0.0})
	for i in 26:
		var d := rng.randf_range(60.0, 400.0)
		var px := rng.randf_range(-100.0, 1500.0)
		var py := rng.randf_range(1560.0, 2000.0)
		K.ball(s.L["near"], ember, B.at(px, py, d), Vector3.ONE * rng.randf_range(2.0, 4.5) * d / B.F, Vector3.ZERO, 8)
	# ground: basalt tiles with glowing seams and a hot lip
	var gm := B.ground_mat(2, {"c1": Color("4A3040"), "c2": Color("1A0C12"), "ce": hot, "ee": [1.15, 1.35, 1.7][t], "fade": 0.22})
	ground_band(s, gm, lip_mat(Color("FF7A22"), Color("FFE0A0"), 1.6, 0.2, {"emit": Color("FF6A10"), "emit_e": 1.2}), 0.2)
	var rk := B.mat(Color("2E1C2C"), {"rough": 0.35, "spec": 0.5, "rim": 0.5})
	for q in [Vector3(-5.6, 0, 17.5), Vector3(5.8, 0, 18.0)]:
		K.put(s.gprops, B.rock_mesh(rng.randi(), 0.35), rk, Vector3(q.x, 0.15, -q.z), Vector3(0, rng.randf_range(0, 90), 0), Vector3(1.2, 0.9, 1.0))

# ------------------------------------------------------------------ 3 Frost Comet
static func frost(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("1E6AE0"), Color("4650B8"), Color("060F38")][t],
		"c1": [Color("6EB6FA"), Color("9A7CD8"), Color("122A66")][t],
		"c2": [Color("BFE4FF"), Color("F5A6C2"), Color("264C8C")][t],
		"c3": [Color("EAF8FF"), Color("FFD8BC"), Color("4A72AA")][t],
		"c4": [Color("EAF8FF"), Color("FFD0B8"), Color("40689E")][t],
		"sun_c": [Color("FFFFFF"), Color("FFEFD0"), Color("F2F6FF")][t],
		"halo_c": [Color("EAF6FF"), Color("FFC0A0"), Color("B8D8FF")][t],
		"halo_r": [120.0, 200.0, 110.0][t], "halo_a": [0.5, 0.6, 0.35][t],
		"glow_r": [600.0, 900.0, 500.0][t], "glow_a": [0.22, 0.4, 0.16][t],
		"aurora": [0.35, 0.45, 0.8][t],
		"au1": [Color("7AF0D0"), Color("80F0E0"), Color("3CFFA8")][t],
		"au2": [Color("B8A0FF"), Color("FF9AD8"), Color("A060FF")][t],
		"au_p": Vector4(470.0, -0.1, 1.2, 0.0),
		"wisps": [0.25, 0.4, 0.15][t],
		"wisp_c": [Color("FFFFFF"), Color("FFE6D8"), Color("8AA0D8")][t],
		"wisp_c2": [Color("D8ECFF"), Color("F0A8C8"), Color("34508A")][t],
		"amb_top": [Color("78B8FF"), Color("9C80DC"), Color("1C3474")][t],
		"amb_hor": [Color("E0F2FF"), Color("FFC8B8"), Color("4A6EA8")][t],
		"amb_gnd": [Color("D8E8F8"), Color("E0B8C8"), Color("2A3C70")][t],
	}, {"key_col": [Color("FFF6EC"), Color("FFB890"), Color("B8CCFF")][t], "key_e": [0.95, 1.15, 0.6][t], "amb": [0.36, 0.36, 0.42][t], "exposure": [0.92, 0.95, 1.1][t]})
	var rng: RandomNumberGenerator = s.rng
	var V := 30.0
	var glow := 1.0 if t == 2 else 0.0
	var cm := cloud_mat([Color("FFFFFF"), Color("FFE6E0"), Color("9AB0E0")][t], [Color("C8DCF4"), Color("D898B8"), Color("2E447C")][t])
	cloud_px(s, 1260, 1450, 520, cm, 9000.0, 1.0)
	cloud_px(s, 130, 1470, 420, cm, 9000.0, 0.9)
	# far: ridged snowy peaks
	var snow_c := func(p: Vector3, n: Vector3) -> Color:
		var h := above(p, V)
		var rock := Color("3E58A4").lerp(Color("7890D0"), clampf(h / 300.0, 0.0, 1.0))
		var snow := Color("F2F8FF")
		return rock.lerp(snow, smoothstep(0.55, 0.78, n.y + h / 1100.0))
	ranges(s, "far", V, 1700.0, 6000.0, 51, 280.0, 0.36, 0.0012, true, snow_c, vmat(0.6, 0.35, 0.35))
	var ice := B.mat(Color("9EE4FF"), {"rough": 0.12, "spec": 0.9, "rim": 1.2, "emit": Color("6AD8FF"), "emit_e": 0.15 + 0.5 * glow, "back_lit": 0.6})
	for q in [[180.0, 2400.0, 220.0], [250.0, 2600.0, 150.0], [1210.0, 2200.0, 240.0], [1120.0, 2500.0, 150.0], [880.0, 3000.0, 110.0]]:
		var d: float = q[1]
		B.crystal_cluster(s.L["far"], Vector3(B.wx(q[0], d), -V + 20.0, -d), q[2] * d / B.F, ice, rng, 5)
	# mid: snowy hills with pine forests and ice spires
	var nm := noise(53, 0.004, FastNoiseLite.FRACTAL_FBM, 3)
	var mid_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var sd := side(px, 420.0)
		var a: float = ridge_h(x, d, 1150.0 + 150.0 * nm.get_noise_1d(x * 0.3), (80.0 + 80.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 0.0))) * (0.5 + 0.5 * sd), 0.3, 0.0)
		var b: float = ridge_h(x, d, 680.0 + 90.0 * nm.get_noise_1d(x * 0.4 + 90.0), (50.0 + 60.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 50.0))) * (0.55 + 0.45 * sd), 0.28, 0.0)
		return -V + maxf(a, b)
	var hill_c := func(p: Vector3, n: Vector3) -> Color:
		return Color("8EAEE6").lerp(Color("F4F8FF"), smoothstep(0.74, 0.98, n.y))
	B.terrain(s.L["mid"], vmat(0.6, 0.3, 0.3), 430.0, 1700.0, 260, 80, mid_h, hill_c)
	var pine_m := B.mat(Color("145A62"), {"rough": 0.8, "spec": 0.1, "rim": 0.4, "top_col": Color("F4FAFF"), "top_amt": 1.0, "top_lo": 0.45, "top_hi": 0.75, "var_s": 0.5})
	var trunk := B.mat(Color("5A3A3A"), {"rough": 0.8})
	for q in scatter(rng, 160, 480.0, 1300.0, -150.0, 1550.0, 0.5, 400.0):
		var x: float = q.x
		var d: float = q.y
		B.pine(s.L["mid"], Vector3(x, mid_h.call(x, d) - 0.5, -d), rng.randf_range(40.0, 75.0) * d / B.F, pine_m, trunk, rng)
	for q in [[60.0, 800.0, 150.0], [1330.0, 760.0, 170.0], [1010.0, 1050.0, 90.0]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		B.crystal_cluster(s.L["mid"], Vector3(x, mid_h.call(x, d) - 1.0, -d), q[2] * d / B.F, ice, rng, 6)
	# near: a frozen lake in the valley, snowy mounds with pines framing the sides
	var nn := noise(55, 0.012, FastNoiseLite.FRACTAL_FBM, 3)
	var hills := [[-160.0, 80.0, 900.0, 1590.0], [160.0, 170.0, 520.0, 1705.0], [1560.0, 74.0, 900.0, 1575.0], [1290.0, 180.0, 520.0, 1700.0],
		[430.0, 340.0, 420.0, 1800.0], [990.0, 310.0, 460.0, 1792.0]]
	var lake := func(x: float, d: float) -> float:
		var cx := B.wx(700.0, 330.0) - 8.0
		return sqrt(pow((x - cx) / 70.0, 2.0) + pow((d - 330.0) / 110.0, 2.0))
	var near_h := func(x: float, d: float) -> float:
		var lk: float = lake.call(x, d)
		var floor_y := -V + (0.5 + 0.5 * nn.get_noise_2d(x, d)) * 40.0 * d / B.F * smoothstep(0.9, 1.4, lk)
		return maxf(floor_y, mounds(x, d, hills))
	var near_c := func(p: Vector3, n: Vector3) -> Color:
		var lk: float = lake.call(p.x, -p.z)
		var c := Color("88A8E4").lerp(Color("F6FAFF"), smoothstep(0.8, 0.98, n.y))
		var low := 1.0 - smoothstep(-V + 0.3, -V + 2.0, p.y)
		c = c.lerp(Color("E8F6FF"), (1.0 - smoothstep(0.95, 1.1, lk)) * low)
		return c.lerp(Color("5AB8F0"), (1.0 - smoothstep(0.8, 0.96, lk)) * low)
	B.terrain(s.L["near"], vmat(0.45, 0.45, 0.35), 20.0, 520.0, 300, 120, near_h, near_c)
	for q in scatter(rng, 60, 40.0, 480.0, -150.0, 1550.0, 0.95, 470.0):
		var x: float = q.x
		var d: float = q.y
		var y0: float = near_h.call(x, d)
		if y0 < -V + 2.0:
			continue
		B.pine(s.L["near"], Vector3(x, y0 - 0.3, -d), rng.randf_range(70.0, 150.0) * d / B.F, pine_m, trunk, rng)
	for q in [[-30.0, 46.0, 330.0], [1440.0, 50.0, 360.0], [1290.0, 66.0, 220.0]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		B.crystal_cluster(s.L["near"], Vector3(x, near_h.call(x, d) - 0.5, -d), q[2] * d / B.F, ice, rng, 6)
	# ground: packed snow with a bright white lip
	var gm := B.ground_mat(3, {"c1": Color("F2F8FF"), "c2": Color("9EBCEA"), "fade": 0.16})
	var ld := ground_band(s, gm, lip_mat(Color("E8F2FF"), Color("FFFFFF"), 0.0, 0.22), 0.22)
	for q in [Vector3(-5.5, 0, ld - 0.5), Vector3(5.7, 0, ld - 1.0)]:
		B.crystal_cluster(s.gprops, Vector3(q.x, 0.0, -q.z), rng.randf_range(0.9, 1.2), ice, rng, 4)

# ------------------------------------------------------------------ 4 Neon City
static func neon(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("2A1C70"), Color("1E1252"), Color("050722")][t],
		"c1": [Color("5A30A4"), Color("6A2292"), Color("0F1646")][t],
		"c2": [Color("C058B4"), Color("E0447E"), Color("231E66")][t],
		"c3": [Color("FF92B4"), Color("FF9E5E"), Color("4A2C84")][t],
		"c4": [Color("FF84AC"), Color("FF8A58"), Color("40287A")][t],
		"sun_c": [Color("FFE8F0"), Color("FFD8A0"), Color("F4EEFF")][t],
		"halo_c": [Color("FFB0D0"), Color("FF8A60"), Color("B0A8FF")][t],
		"halo_r": [150.0, 240.0, 120.0][t], "halo_a": [0.5, 0.6, 0.35][t],
		"glow_r": [700.0, 950.0, 520.0][t], "glow_a": [0.25, 0.45, 0.16][t],
		"stars": [0.25, 0.15, 0.6][t],
		"wisps": [0.35, 0.45, 0.2][t],
		"wisp_c": [Color("FFB8E0"), Color("FFB890"), Color("6A5AB8")][t],
		"wisp_c2": [Color("8A4AB8"), Color("A0408A"), Color("2A2266")][t],
		"amb_top": [Color("5A3AB0"), Color("5A2A90"), Color("141A50")][t],
		"amb_hor": [Color("FF90C0"), Color("FF8A70"), Color("4A2C84")][t],
		"amb_gnd": [Color("3A2A70"), Color("3A2050"), Color("140E30")][t],
	}, {"key_col": [Color("FFC8E8"), Color("FFA070"), Color("A8B0FF")][t], "key_e": [0.8, 1.0, 0.5][t],
		"fill_col": [Color("6A8AFF"), Color("8A6AE0"), Color("4A5AE0")][t], "fill_e": 0.35,
		"rim_col": [Color("FF70C8"), Color("FF8050"), Color("40D8FF")][t], "rim_e": 1.0,
		"rim_sky": [Color("FF9AD8"), Color("FFA080"), Color("6A80FF")][t], "rim_sky_e": 0.45, "exposure": [1.0, 1.0, 1.2][t]})
	var rng: RandomNumberGenerator = s.rng
	var V := 46.0
	var lit: float = [0.35, 0.45, 0.62][t]
	var we: float = [2.2, 2.6, 3.2][t]
	var walls := [Color("2A2450"), Color("33285A"), Color("221C44"), Color("3A2C60")]
	var wins := [Color("FFD27A"), Color("7AE8FF"), Color("FF8AD0")]
	var signs := [Color("FF3FA4"), Color("3FE0FF"), Color("FFC93C"), Color("8A5CFF"), Color("5CF2A8")]
	var cm := cloud_mat([Color("F0A8D8"), Color("FFA890"), Color("5A4A9A")][t], [Color("6A3A9A"), Color("7A2A70"), Color("1A1640")][t])
	cloud_px(s, 150, 420, 340, cm, 9000.0, 0.6)
	cloud_px(s, 1250, 1380, 520, cm, 9000.0, 0.8)
	# far: dense skyline, taller towards the sides
	for i in 150:
		var d := rng.randf_range(1800.0, 5200.0)
		var px := rng.randf_range(-200.0, 1600.0)
		var floor_row := B.YH + B.F * (B.CH + V) / d
		var top_row := floor_row - rng.randf_range(30.0, 110.0) - 160.0 * side(px, 420.0) * rng.randf()
		var hh := (floor_row - top_row) * d / B.F
		var w := rng.randf_range(14.0, 34.0) * d / B.F
		B.building(s.L["far"], Vector3(B.wx(px, d), -V, -d), Vector3(w, hh, w * rng.randf_range(0.7, 1.3)), walls[rng.randi() % 4], wins[rng.randi() % 3], wins[rng.randi() % 3], lit, we, Vector2(0.04, 0.03) * B.F / d * 6.0, rng.randf() * 10.0)
	# mid: closer blocks with neon signs
	var sign_m := []
	for c in signs:
		sign_m.append(B.mat(c, {"emit": c, "emit_e": [2.0, 2.4, 3.0][t], "rim": 0.0, "rough": 0.3}))
	for i in 90:
		var d := rng.randf_range(480.0, 1700.0)
		var px := rng.randf_range(-200.0, 1600.0)
		if rng.randf() > 0.35 + 0.65 * side(px, 380.0):
			continue
		var floor_row := B.YH + B.F * (B.CH + V) / d
		var top_row := floor_row - rng.randf_range(60.0, 170.0) - 120.0 * side(px, 420.0)
		var hh := (floor_row - top_row) * d / B.F
		var w := rng.randf_range(22.0, 48.0) * d / B.F
		var bpos := Vector3(B.wx(px, d), -V, -d)
		B.building(s.L["mid"], bpos, Vector3(w, hh, w), walls[rng.randi() % 4], wins[rng.randi() % 3], wins[rng.randi() % 3], lit, we, Vector2(0.05, 0.04) * B.F / d * 5.0, rng.randf() * 10.0)
		if rng.randf() < 0.55:
			var sw := w * rng.randf_range(0.4, 0.8)
			K.box(s.L["mid"], sign_m[rng.randi() % sign_m.size()], bpos + Vector3(0, hh * rng.randf_range(0.5, 0.85), w * 0.52), Vector3(sw, sw * rng.randf_range(0.2, 0.45), w * 0.04), w * 0.01)
		if rng.randf() < 0.3:
			K.box(s.L["mid"], sign_m[rng.randi() % sign_m.size()], bpos + Vector3(w * 0.52, hh * rng.randf_range(0.3, 0.7), 0), Vector3(w * 0.04, hh * 0.3, w * 0.12), w * 0.01)
	# near: streets far below, glowing traffic lines, tall towers framing the sides
	var street := func(x: float, d: float) -> float:
		return -V
	var street_c := func(p: Vector3, n: Vector3) -> Color:
		var gx := absf(fmod(absf(p.x) + 20.0, 46.0) - 23.0)
		var gz := absf(fmod(-p.z, 60.0) - 30.0)
		var road := maxf(1.0 - smoothstep(2.0, 3.5, gx), 1.0 - smoothstep(2.0, 3.5, gz))
		var c := Color("1A1630").lerp(Color("FFB060"), road * 0.8)
		return Color(c.r, c.g, c.b, 1.0 - road * 0.8)
	B.terrain(s.L["near"], vmat(0.9, 0.05, 0.1, {"vcol_emit": we * 0.35}), 60.0, 560.0, 300, 120, street, street_c)
	for i in 70:
		var d := rng.randf_range(140.0, 540.0)
		var px := rng.randf_range(200.0, 1200.0)
		var w := rng.randf_range(16.0, 30.0) * (1.0 + d / 400.0)
		var hh := rng.randf_range(4.0, 22.0)
		var bpos := Vector3(B.wx(px, d), -V, -d)
		B.building(s.L["near"], bpos, Vector3(w, hh, w * rng.randf_range(0.7, 1.2)), walls[rng.randi() % 4], wins[rng.randi() % 3], wins[rng.randi() % 3], lit, we, Vector2(0.4, 0.3), rng.randf() * 10.0)
		if rng.randf() < 0.25:
			K.box(s.L["near"], sign_m[rng.randi() % sign_m.size()], bpos + Vector3(0, hh + 0.6, 0), Vector3(w * 0.5, 1.2, 0.3), 0.1)
	for i in 60:
		var d := rng.randf_range(70.0, 520.0)
		var px := rng.randf_range(-200.0, 1600.0)
		var sd := side(px, 400.0)
		if rng.randf() > 0.15 + 0.85 * sd:
			continue
		var w := rng.randf_range(40.0, 90.0) * d / B.F
		var hh := V * rng.randf_range(0.3, 0.9) + V * 1.4 * sd * sd * rng.randf()
		var bpos := Vector3(B.wx(px, d), -V, -d)
		B.building(s.L["near"], bpos, Vector3(w, hh, w), walls[rng.randi() % 4], wins[rng.randi() % 3], wins[rng.randi() % 3], lit, we, Vector2(0.4, 0.3), rng.randf() * 10.0)
		if rng.randf() < 0.6:
			var sw := w * rng.randf_range(0.4, 0.8)
			K.box(s.L["near"], sign_m[rng.randi() % sign_m.size()], bpos + Vector3(0, hh * rng.randf_range(0.55, 0.9), w * 0.52), Vector3(sw, sw * 0.3, w * 0.04), w * 0.01)
	for q in [[-80.0, 70.0, 1080.0], [1480.0, 76.0, 1050.0], [80.0, 110.0, 1260.0], [1340.0, 120.0, 1240.0]]:
		var d: float = q[1]
		var hh := B.wy(q[2], d) + V
		var w := 120.0 * d / B.F
		var bpos := Vector3(B.wx(q[0], d), -V, -d)
		B.building(s.L["near"], bpos, Vector3(w, hh, w), walls[rng.randi() % 4], wins[0], wins[1], lit, we, Vector2(0.4, 0.3), rng.randf() * 10.0)
		K.box(s.L["near"], sign_m[rng.randi() % sign_m.size()], bpos + Vector3(-w * 0.52 if q[0] > 700.0 else w * 0.52, hh * 0.72, w * 0.2), Vector3(w * 0.05, hh * 0.22, w * 0.25), w * 0.01)
		K.ball(s.L["near"], sign_m[0], bpos + Vector3(0, hh + w * 0.3, 0), Vector3.ONE * w * 0.08, Vector3.ZERO, 12)
		K.cyl(s.L["near"], B.mat(Color("3A3060")), bpos + Vector3(0, hh + w * 0.15, 0), w * 0.015, w * 0.02, w * 0.3)
	# ground: night road with a glowing cyan lane lip
	var gm := B.ground_mat(4, {"c1": Color("2A2448"), "c3": Color("CFC8FF"), "ce": Color("3FE0FF"), "ee": 2.0, "fade": 0.25})
	ground_band(s, gm, lip_mat(Color("3FE0FF"), Color("E8FFFF"), 2.2, 0.18, {"emit": Color("3FE0FF"), "emit_e": 1.6}), 0.18)
	var post := B.mat(Color("3A3460"), {"rough": 0.3, "spec": 0.6, "rim": 0.5})
	for x in [-5.9, 5.9]:
		K.cyl(s.gprops, post, Vector3(x, 0.9, -(s.lip_d - 0.6)), 0.06, 0.08, 1.8, Vector3.ZERO, 12)
		K.ball(s.gprops, sign_m[1], Vector3(x, 1.85, -(s.lip_d - 0.6)), Vector3.ONE * 0.22, Vector3.ZERO, 16)

# ------------------------------------------------------------------ 5 Jungle Ruins
static func jungle(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("3AA4F0"), Color("4C60C0"), Color("081A36")][t],
		"c1": [Color("8AD2F8"), Color("C27AA8"), Color("123852")][t],
		"c2": [Color("D4F2EA"), Color("FFAE7C"), Color("1C565C")][t],
		"c3": [Color("EEFAE0"), Color("FFD892"), Color("2C7064")][t],
		"c4": [Color("E6F6D6"), Color("FFD08A"), Color("26665C")][t],
		"sun_c": [Color("FFFDEE"), Color("FFE8A8"), Color("F0FFF4")][t],
		"halo_c": [Color("FFF6D6"), Color("FFB070"), Color("B8F0D8")][t],
		"halo_r": [130.0, 220.0, 110.0][t], "halo_a": [0.5, 0.6, 0.32][t],
		"glow_r": [620.0, 950.0, 500.0][t], "glow_a": [0.22, 0.45, 0.15][t],
		"wisps": [0.3, 0.45, 0.2][t],
		"wisp_c": [Color("FFFFFF"), Color("FFE0B8"), Color("7AB8B0")][t],
		"wisp_c2": [Color("DDF4F0"), Color("FFA890"), Color("2A5A64")][t],
		"amb_top": [Color("78C4FF"), Color("A07ACC"), Color("143A5A")][t],
		"amb_hor": [Color("E0F6E0"), Color("FFC890"), Color("2E6A64")][t],
		"amb_gnd": [Color("6AA050"), Color("A07A40"), Color("1E3A30")][t],
	}, {"key_col": [Color("FFF2D8"), Color("FFB070"), Color("B0D8FF")][t]})
	var rng: RandomNumberGenerator = s.rng
	var V := 30.0
	var glow := 1.0 if t == 2 else 0.0
	var cm := cloud_mat([Color("FFFFFF"), Color("FFE0C0"), Color("90B8C0")][t], [Color("CFE6E0"), Color("E8A090"), Color("2A4A5A")][t])
	cloud_px(s, 130, 360, 360, cm)
	cloud_px(s, 1050, 590, 240, cm, 9000.0, 0.8)
	cloud_px(s, 700, 1440, 420, cm, 9000.0, 0.8)
	# far: two ranges of misty karst peaks
	var green_c := func(p: Vector3, n: Vector3) -> Color:
		var h := above(p, V)
		return Color("2E8A6A").lerp(Color("6CC08A"), clampf(h / 300.0, 0.0, 1.0)).lerp(Color("1E6A58"), 0.35 * (1.0 - n.y))
	var nk := noise(61, 0.0016, FastNoiseLite.FRACTAL_FBM, 2)
	var karst := func(x: float, d: float, amp: float, env_c: float, d0: float) -> float:
		var px := pxx(x, d)
		var env := env_c + (1.0 - env_c) * side(px, 430.0)
		var n := clampf(0.5 + 0.8 * nk.get_noise_2d(x, d), 0.0, 1.0)
		var peak := pow(n, 2.2)
		return -V + (20.0 + amp * peak) * env * smoothstep(d0, d0 * 1.2, d) * d / B.F
	var far1 := func(x: float, d: float) -> float:
		return karst.call(x, d, 340.0, 0.45, 3200.0)
	var far2 := func(x: float, d: float) -> float:
		return karst.call(x + 900.0, d, 230.0, 0.3, 1600.0)
	B.terrain(s.L["far"], vmat(0.7, 0.15, 0.3), 3200.0, 7000.0, 280, 60, far1, green_c)
	B.terrain(s.L["far"], vmat(0.7, 0.15, 0.3), 1600.0, 3000.0, 280, 60, far2, green_c)
	# mid: canopy hills and the stepped temple
	var nm := noise(63, 0.004, FastNoiseLite.FRACTAL_FBM, 3)
	var mid_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var sd := side(px, 420.0)
		var a: float = ridge_h(x, d, 1150.0 + 150.0 * nm.get_noise_1d(x * 0.3), (70.0 + 70.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 0.0))) * (0.5 + 0.5 * sd), 0.3, 0.0)
		var b: float = ridge_h(x, d, 680.0 + 90.0 * nm.get_noise_1d(x * 0.4 + 90.0), (45.0 + 55.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 50.0))) * (0.55 + 0.45 * sd), 0.28, 0.0)
		return -V + maxf(a, b)
	var canopy_c := func(p: Vector3, n: Vector3) -> Color:
		return Color("1F8A4A").lerp(Color("5CC85A"), smoothstep(0.7, 1.0, n.y))
	B.terrain(s.L["mid"], vmat(0.8, 0.1, 0.3), 430.0, 1700.0, 260, 80, mid_h, canopy_c)
	var leaf_a := B.mat(Color("2EA84E"), {"rough": 0.8, "spec": 0.1, "rim": 0.5, "top_col": Color("8EE05A"), "top_amt": 0.7, "top_lo": 0.2, "top_hi": 0.9, "back_lit": 0.4})
	var leaf_b := B.mat(Color("1E8A5A"), {"rough": 0.8, "spec": 0.1, "rim": 0.5, "top_col": Color("6ED070"), "top_amt": 0.6, "top_lo": 0.2, "top_hi": 0.9, "back_lit": 0.4})
	var trunk := B.mat(Color("6A4A3A"), {"rough": 0.8, "spec": 0.1, "rim": 0.3})
	for q in scatter(rng, 650, 480.0, 1400.0, -150.0, 1550.0, 0.2, 380.0):
		var x: float = q.x
		var d: float = q.y
		var r := rng.randf_range(12.0, 22.0) * d / B.F
		K.ball(s.L["mid"], leaf_a if rng.randf() < 0.6 else leaf_b, Vector3(x, mid_h.call(x, d) + r * 0.3, -d), Vector3(r * 2.2, r * 1.6, r * 2.0), Vector3.ZERO, 16)
	var stone := B.mat(Color("D2BE90"), {"rough": 0.85, "spec": 0.1, "rim": 0.4, "top_col": Color("6AB04A"), "top_amt": 0.6, "top_lo": 0.6, "top_hi": 0.95, "var_amt": 0.12, "var_s": 0.3})
	var dark := B.mat(Color("2A2420"), {"rough": 0.9})
	var torch := B.mat(Color("FFB060"), {"emit": Color("FF9A40"), "emit_e": 1.0 + 4.0 * glow, "rim": 0.0})
	var td := 950.0
	var tx := B.wx(560.0, td)
	B.temple(s.L["mid"], Vector3(tx, mid_h.call(tx, td) - 3.0, -td), 200.0 * td / B.F, stone, dark, torch)
	# near: dense canopy in the valley, giant jungle trees framing the sides
	var nn := noise(65, 0.02, FastNoiseLite.FRACTAL_FBM, 3)
	var hills := [[-160.0, 80.0, 900.0, 1610.0], [160.0, 170.0, 520.0, 1715.0], [1560.0, 74.0, 900.0, 1600.0], [1290.0, 180.0, 520.0, 1712.0]]
	var near_h := func(x: float, d: float) -> float:
		var floor_y := -V + (0.5 + 0.5 * nn.get_noise_2d(x, d)) * 60.0 * d / B.F
		return maxf(floor_y, mounds(x, d, hills))
	var near_c := func(p: Vector3, n: Vector3) -> Color:
		var j := 0.5 + 0.5 * nn.get_noise_2d(p.x * 2.0, p.z * 2.0)
		return Color("1A7A42").lerp(Color("4CBA4A"), smoothstep(0.3, 0.8, j) * 0.7 + 0.3 * smoothstep(0.8, 1.0, n.y))
	B.terrain(s.L["near"], vmat(0.85, 0.1, 0.3), 20.0, 520.0, 300, 120, near_h, near_c)
	for q in scatter(rng, 1100, 150.0, 520.0, -150.0, 1550.0, 0.15, 380.0):
		var x: float = q.x
		var d: float = q.y
		var r := rng.randf_range(18.0, 34.0) * d / B.F
		K.ball(s.L["near"], leaf_a if rng.randf() < 0.55 else leaf_b, Vector3(x, near_h.call(x, d) + r * 0.3, -d), Vector3(r * 2.2, r * 1.6, r * 2.0), Vector3.ZERO, 16)
	for q in scatter(rng, 14, 160.0, 480.0, -100.0, 1500.0, 0.5, 380.0):
		B.round_tree(s.L["near"], Vector3(q.x, near_h.call(q.x, q.y) - 0.5, -q.y), rng.randf_range(90.0, 140.0) * q.y / B.F, trunk, leaf_a, rng, 5)
	for q in [[-60.0, 46.0, 620.0], [110.0, 70.0, 420.0], [1460.0, 48.0, 640.0], [1300.0, 74.0, 440.0]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		B.jungle_tree(s.L["near"], Vector3(x, near_h.call(x, d) - 0.5, -d), q[2] * d / B.F, trunk, leaf_a, leaf_b, rng)
	var fly := B.mat(Color("E8FF90"), {"emit": Color("D8FF70"), "emit_e": 6.0 * glow, "rim": 0.0})
	if glow > 0.0:
		for i in 40:
			var d := rng.randf_range(60.0, 300.0)
			K.ball(s.L["near"], fly, B.at(rng.randf_range(-100.0, 1500.0), rng.randf_range(1650.0, 2040.0), d), Vector3.ONE * rng.randf_range(2.0, 3.5) * d / B.F, Vector3.ZERO, 8)
	# ground: vivid turf with a light-green lip, ferny tufts at the far sides
	var gm := B.ground_mat(5, {"c1": Color("6CDC3C"), "c2": Color("3AAE2E"), "c3": Color("B6F070")})
	var ld := ground_band(s, gm, lip_mat(Color("8EE65A"), Color("DEFFB6"), 0.0, 0.2), 0.2)
	for x in [-5.7, 5.8]:
		B.round_tree(s.gprops, Vector3(x, -0.2, -(ld - 0.8)), 1.6, trunk, leaf_a, rng, 5)

# ------------------------------------------------------------------ 6 Desert Mirage
static func desert(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("3C92E0"), Color("4848A6"), Color("0B1440")][t],
		"c1": [Color("84C0EE"), Color("B86E9C"), Color("1E2C6A")][t],
		"c2": [Color("D6E6EC"), Color("FF9A6C"), Color("484A8A")][t],
		"c3": [Color("FFE6C2"), Color("FFC682"), Color("886A9A")][t],
		"c4": [Color("FFDDB4"), Color("FFB870"), Color("7A5E92")][t],
		"sun": [Vector2(1120, 1150), Vector2(1110, 1230), Vector2(1215, 340)][t],
		"sun_r": [125.0, 145.0, 42.0][t],
		"sun_c": [Color("FFF6E0"), Color("FFD9A0"), Color("FFF6EC")][t],
		"halo_c": [Color("FFF0D2"), Color("FFA868"), Color("D8C8FF")][t],
		"halo_r": [300.0, 380.0, 110.0][t], "halo_a": [0.35, 0.5, 0.32][t],
		"glow_r": [700.0, 950.0, 500.0][t], "glow_a": [0.25, 0.4, 0.15][t],
		"wisps": [0.2, 0.4, 0.15][t],
		"wisp_c": [Color("FFFFFF"), Color("FFD8B0"), Color("9A90C8")][t],
		"wisp_c2": [Color("E8F0F4"), Color("FF9A90"), Color("4A4A8A")][t],
		"amb_top": [Color("78B8F0"), Color("9A70C0"), Color("1E2C6A")][t],
		"amb_hor": [Color("FFE4C0"), Color("FFB880"), Color("7A6090")][t],
		"amb_gnd": [Color("E0A870"), Color("D08060"), Color("4A3A60")][t],
	}, {"key_col": [Color("FFF0D8"), Color("FFA868"), Color("B8C0FF")][t], "key_e": [1.05, 1.25, 0.55][t],
		"key_dir": [Vector3(0.75, 0.36, 0.15), Vector3(0.9, 0.12, 0.05), Vector3(0.6, 0.45, 0.3)][t]})
	var rng: RandomNumberGenerator = s.rng
	var V := 16.0
	var glow := 1.0 if t == 2 else 0.0
	var cm := cloud_mat([Color("FFFFFF"), Color("FFE0C8"), Color("9A98C8")][t], [Color("E8E0E0"), Color("E89A90"), Color("3A3A70")][t])
	cloud_px(s, 160, 420, 300, cm, 9000.0, 0.5)
	# far: sandstone mesas on the flat horizon
	var rock := B.mat(Color("D9814E"), {"pat": 2, "col2": Color("F2B27A"), "pat_s": 0.04, "pat_v": Vector4(0.01, 3.0, 0, 0), "rough": 0.85, "spec": 0.1, "rim": 0.4, "top_col": Color("F0C080"), "top_amt": 0.5})
	var dune_c := func(p: Vector3, n: Vector3) -> Color:
		return Color("D4823E").lerp(Color("F4B466"), smoothstep(0.55, 1.0, n.y))
	var plain := func(x: float, d: float) -> float:
		return -V + 6.0 * sin(x * 0.004 + d * 0.002) * smoothstep(1500.0, 2000.0, d)
	B.terrain(s.L["far"], vmat(0.85, 0.1, 0.2), 1500.0, 9000.0, 200, 50, plain, dune_c)
	for q in [[90.0, 2600.0, 260.0, 1420.0], [330.0, 3600.0, 200.0, 1470.0], [1260.0, 2900.0, 300.0, 1400.0], [1020.0, 4200.0, 170.0, 1500.0], [640.0, 5200.0, 130.0, 1530.0]]:
		var d: float = q[1]
		var floor_row := B.YH + B.F * (B.CH + V) / d
		var hh: float = (floor_row - q[3]) * d / B.F
		B.mesa(s.L["far"], Vector3(B.wx(q[0], d), -V, -d), q[2] * 0.5 * d / B.F, hh, rock, rng, rng.randf_range(1.2, 1.8))
	# mid: dunes, a rock arch and a closer butte
	var nm := noise(73, 0.004, FastNoiseLite.FRACTAL_FBM, 3)
	var mid_h := func(x: float, d: float) -> float:
		var px := pxx(x, d)
		var sd := side(px, 420.0)
		var a: float = ridge_h(x, d, 900.0 + 120.0 * nm.get_noise_1d(x * 0.3), (40.0 + 50.0 * (0.5 + 0.5 * nm.get_noise_2d(x, 0.0))) * (0.5 + 0.5 * sd), 0.25, 0.0)
		return -V + a
	B.terrain(s.L["mid"], vmat(0.85, 0.1, 0.25), 430.0, 1600.0, 260, 80, mid_h, dune_c)
	var ad := 800.0
	B.arch(s.L["mid"], Vector3(B.wx(1170.0, ad), -V, -ad), 220.0 * ad / B.F, 190.0 * ad / B.F, 26.0 * ad / B.F, rock, rng)
	var bd := 1100.0
	B.mesa(s.L["mid"], Vector3(B.wx(170.0, bd), -V, -bd), 120.0 * bd / B.F, (B.YH + B.F * (B.CH + V) / bd - 1440.0) * bd / B.F, rock, rng, 1.4)
	# near: rolling dunes in the valley, rocky mounds at the sides
	var nn := noise(75, 0.01, FastNoiseLite.FRACTAL_FBM, 3)
	var hills := [[-200.0, 80.0, 800.0, 1650.0], [1600.0, 74.0, 800.0, 1640.0]]
	var near_h := func(x: float, d: float) -> float:
		var ph := x * 0.045 + d * 0.035 + 2.2 * nn.get_noise_2d(x, d)
		var dune := 1.0 - absf(sin(ph * 0.5))
		var floor_y := -V + pow(dune, 1.6) * 60.0 * d / B.F
		return maxf(floor_y, mounds(x, d, hills))
	B.terrain(s.L["near"], vmat(0.85, 0.1, 0.25), 20.0, 520.0, 300, 120, near_h, dune_c)
	var rk := B.mat(Color("C87048"), {"pat": 2, "col2": Color("E8A070"), "pat_s": 0.25, "pat_v": Vector4(0.1, 1.0, 0, 0), "rough": 0.85, "spec": 0.1, "rim": 0.4})
	for q in [[-20.0, 50.0, 220.0], [1430.0, 54.0, 240.0], [140.0, 90.0, 140.0], [1300.0, 96.0, 150.0]]:
		var d: float = q[1]
		var x := B.wx(q[0], d)
		K.put(s.L["near"], B.rock_mesh(rng.randi(), 0.3), rk, Vector3(x, near_h.call(x, d), -d), Vector3(0, rng.randf_range(0, 90), 0), Vector3(1.6, 1.0, 1.2) * q[2] * d / B.F)
	# ground: rippled sand with a light lip, small cacti at the far sides only
	var gm := B.ground_mat(6, {"c1": Color("F6C27E"), "c2": Color("D88E4C")})
	var ld := ground_band(s, gm, lip_mat(Color("F6DCAE"), Color("FFF6E4"), 0.0, 0.2), 0.2)
	var cact := B.mat(Color("3FA35A"), {"rough": 0.6, "spec": 0.3, "rim": 0.5, "pat": 4, "col2": Color("5CC070"), "pat_s": 0.0, "pat_v": Vector4(10, 0, 0, 0)})
	B.cactus(s.gprops, Vector3(-5.6, 0.0, -(ld - 0.7)), 2.2, cact, rng)
	B.cactus(s.gprops, Vector3(6.1, 0.0, -(ld - 1.5)), 1.5, cact, rng)
	B.cactus(s.gprops, Vector3(5.3, 0.0, -(ld - 0.4)), 1.1, cact, rng)

# ------------------------------------------------------------------ 7 Nebula Core
static func nebula(s) -> void:
	var t: int = s.tod
	defaults(s, {
		"c0": [Color("1C0C52"), Color("2A0C46"), Color("04051C")][t],
		"c1": [Color("3A1784"), Color("5A1868"), Color("0C1040")][t],
		"c2": [Color("6A2AA4"), Color("A8347C"), Color("181C58")][t],
		"c3": [Color("8E3EB4"), Color("E2686E"), Color("26296C")][t],
		"c4": [Color("4A1A86"), Color("6A2066"), Color("10123E")][t],
		"ys": Vector4(0, 800, 1350, B.YH),
		"sun": Vector2(1205, 360), "sun_r": 0.0, "halo_a": 0.0, "glow_a": 0.0,
		"halo_c": Color("FFFFFF"), "moon": 0.0,
		"stars": [1.0, 0.9, 1.2][t], "star_c": Color("FFFFFF"),
		"nebula": [0.75, 0.75, 0.65][t],
		"nb1": [Color("FF4FB0"), Color("FF6A6A"), Color("5A3AFF")][t],
		"nb2": [Color("6A4AFF"), Color("B040C0"), Color("2A8AFF")][t],
		"nb3": [Color("40E0FF"), Color("FFB060"), Color("40FFD8")][t],
		"amb_top": [Color("6A40C0"), Color("9A3A90"), Color("1E2470")][t],
		"amb_hor": [Color("A050C0"), Color("E06A80"), Color("2A3A90")][t],
		"amb_gnd": [Color("3A2080"), Color("4A1A60"), Color("101440")][t],
	}, {"key_dir": Vector3(0.6, 0.55, 0.4), "key_col": [Color("FFD8F0"), Color("FFB890"), Color("B0C0FF")][t], "key_e": [0.9, 1.0, 0.6][t],
		"fill_col": Color("6AE0FF"), "fill_e": 0.35, "rim_col": [Color("FF60D0"), Color("FF8060"), Color("50E0FF")][t], "rim_e": 1.2,
		"rim_sky": [Color("C890FF"), Color("FF9AB0"), Color("7AA0FF")][t], "rim_sky_e": 0.5, "exposure": [1.05, 1.05, 1.2][t]})
	var rng: RandomNumberGenerator = s.rng
	# ringed planet small in the top-right corner
	var pd := 30000.0
	var pbody := B.mat(Color("FFB46A"), {"pat": 2, "col2": Color("E06A8A"), "pat_s": 1.0 / 260.0, "pat_v": Vector4(0.002, 0.6, 0, 0), "rough": 0.7, "spec": 0.2, "rim": 1.2})
	var pring := B.mat(Color("FFE0C0"), {"rough": 0.6, "spec": 0.2, "rim": 0.5, "emit": Color("FFD8B0"), "emit_e": 0.15})
	B.ringed(s.L["sky"], B.at(1195, 370, pd), 62.0 * pd / B.F, pbody, pring)
	var moon_m := B.mat(Color("B8C0FF"), {"rough": 0.8, "rim": 1.0})
	K.ball(s.L["sky"], moon_m, B.at(1060, 300, pd), Vector3.ONE * 20.0 * pd / B.F, Vector3.ZERO, 32)
	# floating crystal islands, small and hazy far away, bigger towards the sides
	var rock := B.mat(Color("3A2A6A"), {"rough": 0.5, "spec": 0.35, "rim": 0.8, "top_col": Color("6A50B0"), "top_amt": 0.5, "var_amt": 0.15, "var_s": 0.05})
	var top := B.mat(Color("6AE8FF"), {"rough": 0.3, "spec": 0.5, "rim": 0.8, "emit": Color("4AC8FF"), "emit_e": 0.6})
	var crys := [B.mat(Color("7AF0FF"), {"rough": 0.1, "spec": 0.9, "rim": 1.2, "emit": Color("3FE0FF"), "emit_e": 1.4}),
		B.mat(Color("FF8AE0"), {"rough": 0.1, "spec": 0.9, "rim": 1.2, "emit": Color("FF4FC8"), "emit_e": 1.3}),
		B.mat(Color("B89AFF"), {"rough": 0.1, "spec": 0.9, "rim": 1.2, "emit": Color("8A5CFF"), "emit_e": 1.2})]
	var spots := [["far", 140.0, 1500.0, 4200.0, 150.0], ["far", 420.0, 1620.0, 5200.0, 90.0], ["far", 1000.0, 1560.0, 4600.0, 120.0], ["far", 1290.0, 1440.0, 3800.0, 170.0],
		["far", 700.0, 1680.0, 6000.0, 70.0], ["far", 860.0, 1380.0, 7000.0, 50.0],
		["mid", 60.0, 1720.0, 1300.0, 240.0], ["mid", 1330.0, 1700.0, 1200.0, 260.0], ["mid", 300.0, 1880.0, 1600.0, 120.0], ["mid", 1120.0, 1860.0, 1500.0, 130.0],
		["near", -70.0, 1900.0, 160.0, 420.0], ["near", 1490.0, 1860.0, 150.0, 440.0]]
	for q in spots:
		var d: float = q[3]
		var w: float = q[4] * d / B.F
		var base := B.at(q[1], q[2], d)
		var isl := B.float_island(s.L[q[0]], base, w, rock, top, rng)
		for i in 3 + rng.randi() % 4:
			var off := Vector3(rng.randf_range(-0.3, 0.3) * w, w * 0.06, rng.randf_range(-0.2, 0.2) * w)
			B.crystal_cluster(isl, off, w * rng.randf_range(0.25, 0.5), crys[rng.randi() % 3], rng, 4)
	for i in 40:
		var d := rng.randf_range(800.0, 6000.0)
		var px := rng.randf_range(-100.0, 1500.0)
		var py := rng.randf_range(1250.0, 2000.0)
		if absf(px - 700.0) < 300.0 and py < 1500.0:
			continue
		K.put(s.L["far"], B.rock_mesh(rng.randi(), 0.4), rock, B.at(px, py, d), Vector3(rng.randf_range(0, 360), rng.randf_range(0, 360), 0), Vector3.ONE * rng.randf_range(6.0, 16.0) * d / B.F)
	# ground: glowing crystal platform with a cyan lip
	var gm := B.ground_mat(7, {"c1": Color("2A1E6A"), "c2": Color("5A3AB0"), "ce": Color("B47CFF"), "ee": [1.2, 1.2, 1.4][t], "fade": 0.25})
	var ld := ground_band(s, gm, lip_mat(Color("3FE0FF"), Color("E8FFFF"), 1.8, 0.2, {"emit": Color("3FE0FF"), "emit_e": 1.3}), 0.2)
	B.crystal_cluster(s.gprops, Vector3(-5.6, -0.1, -(ld - 0.8)), 1.4, crys[1], rng, 5)
	B.crystal_cluster(s.gprops, Vector3(5.8, -0.1, -(ld - 1.0)), 1.6, crys[0], rng, 5)
