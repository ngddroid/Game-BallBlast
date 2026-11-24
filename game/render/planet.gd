## Planet backdrop, designed for readability. Uses the HD rendered backdrop
## (assets/backdrops/p<planet>_<tod>.webp, 1400×2400, ground line at image y 2070) when
## present; otherwise a calm procedural scene: soft-focus scenery baked once at low
## resolution (a natural depth-of-field blur) over an animated sky, and a crisp ground band.
## Ambient weather particles always run on top. 8 planets × 3 times of day.
class_name Planet
extends Node2D

const GROUND := 1590.0
const W := 1080.0
const SKY := preload("res://render/shaders/sky.gdshader")
const GLOW := preload("res://assets/tex/glow.png")

## [sky top, sky bottom, far, mid, ground main, ground lip, ground stripe, accent]
const PAL := [
	["#7CC9FF", "#FFE6F5", "#C2B2F2", "#FFC6E3", "#62D6A0", "#A8F5CF", "#4FC28C", "#FF5FAE"],
	["#46BEFF", "#D9F7FF", "#7FD0EA", "#FFE2A8", "#F5C565", "#FFE6A8", "#E2AE4C", "#FF7A59"],
	["#4A1630", "#FF8A4A", "#7A2E40", "#45202E", "#4A2C38", "#FF7A3D", "#3A222D", "#FF6A1F"],
	["#5AA8FF", "#EAF7FF", "#BFD9F5", "#EEF7FF", "#F2FAFF", "#FFFFFF", "#D3E6F5", "#7FDBFF"],
	["#1B1047", "#8A2FA0", "#3A2470", "#2A1A5A", "#2B2547", "#3FE0FF", "#221C3B", "#FF3FA4"],
	["#58CCFF", "#DFF8DA", "#86CFA4", "#56BE76", "#47C25B", "#8CF07A", "#3BAE4F", "#FFD84D"],
	["#FF9A66", "#FFE7C2", "#E8A070", "#F3C17C", "#EFB763", "#FFDA9A", "#DC9F4E", "#4E9A48"],
	["#12083A", "#5A2A9A", "#3C2C80", "#4B3AB0", "#3A2F8A", "#7FE8FF", "#2E2470", "#3FE0FF"],
]

var planet := 0
var tod := 0
var night := false
var view_top := -600.0
var parallax_x := 0.0
var _sky_mat: ShaderMaterial
var _soft: Sprite2D
var _image: Sprite2D
var _img_base_x := -160.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()

static var _noise_tex: NoiseTexture2D

func build(p: int, t: int, force_night := false) -> void:
	planet = clampi(p, 0, 7)
	tod = clampi(t, 0, 2)
	night = force_night or tod == 2
	_rng.seed = 9100 + planet * 77
	for c in get_children():
		c.queue_free()
	var path := "res://assets/backdrops/p%d_%d.webp" % [planet, 2 if night else tod]
	if ResourceLoader.exists(path):
		_build_image(path)
	else:
		_build_sky()
		_build_soft_scenery()
		var ground := PlanetGround.new()
		ground.planet = planet
		ground.pal = PAL[planet]
		ground.tint = _tint().lerp(Color.WHITE, 0.35)
		add_child(ground)
	_build_ambient()

func _build_image(path: String) -> void:
	var tex: Texture2D = load(path)
	var vis_w: float = Game.view_size().x if Game.main else 1080.0
	var f: float = max(1.0, (vis_w + 40.0) / 1400.0)
	var origin := Vector2(540.0 - 700.0 * f, 1590.0 - 2070.0 * f)
	# Fill above / below the image (extra-tall screens, the lifted home showcase) by stretching
	# its first / last pixel rows: no CPU read-back of the texture needed.
	var top_rows := Sprite2D.new()
	top_rows.texture = tex
	top_rows.centered = false
	top_rows.region_enabled = true
	top_rows.region_rect = Rect2(0, 1, 1400, 2)
	top_rows.position = Vector2(origin.x, view_top - 500.0)
	top_rows.scale = Vector2(f, maxf(1.0, (origin.y - (view_top - 500.0)) / 2.0 + 2.0))
	add_child(top_rows)
	var bottom_rows := Sprite2D.new()
	bottom_rows.texture = tex
	bottom_rows.centered = false
	bottom_rows.region_enabled = true
	bottom_rows.region_rect = Rect2(0, 2396, 1400, 2)
	bottom_rows.position = Vector2(origin.x, origin.y + 2390.0 * f)
	bottom_rows.scale = Vector2(f, 500.0)
	add_child(bottom_rows)
	_image = Sprite2D.new()
	_image.texture = tex
	_image.centered = false
	_image.scale = Vector2(f, f)
	_image.position = origin
	_img_base_x = origin.x
	add_child(_image)

func _col(i: int) -> Color:
	return Color(PAL[planet][i])

func _tint() -> Color:
	if night:
		return Color(0.5, 0.55, 0.85) if planet != 4 and planet != 7 else Color(0.85, 0.85, 1.0)
	if tod == 1:
		return Color(1.0, 0.85, 0.78)
	return Color.WHITE

static func noise_texture() -> NoiseTexture2D:
	if _noise_tex == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = 0.012
		n.fractal_octaves = 3
		_noise_tex = NoiseTexture2D.new()
		_noise_tex.width = 256
		_noise_tex.height = 256
		_noise_tex.seamless = true
		_noise_tex.noise = n
	return _noise_tex

func _build_sky() -> void:
	var r := ColorRect.new()
	r.position = Vector2(-400, view_top - 200)
	r.size = Vector2(W + 800, GROUND - view_top + 260)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = SKY
	var top := _col(0)
	var hor := _col(1)
	var sun := Color("#FFF6CF")
	var sun_pos := Vector2(0.86, 0.1)
	var sun_size := 0.05
	if tod == 1:
		top = top.lerp(Color("#5A3A9A"), 0.5)
		hor = hor.lerp(Color("#FFB07A"), 0.6)
		sun = Color("#FFB35A")
		sun_pos = Vector2(0.18, 0.3)
		sun_size = 0.06
	if night:
		top = top.lerp(Color("#0A0722"), 0.78)
		hor = hor.lerp(Color("#33306E"), 0.72)
		sun = Color("#EEF2FF")
		sun_pos = Vector2(0.84, 0.1)
		sun_size = 0.04
		_sky_mat.set_shader_parameter("moon", 1.0)
	_sky_mat.set_shader_parameter("top", top)
	_sky_mat.set_shader_parameter("mid", top.lerp(hor, 0.55))
	_sky_mat.set_shader_parameter("horizon", hor)
	_sky_mat.set_shader_parameter("mid_pos", 0.5)
	_sky_mat.set_shader_parameter("sun_col", sun)
	_sky_mat.set_shader_parameter("sun_pos", sun_pos)
	_sky_mat.set_shader_parameter("sun_size", sun_size)
	_sky_mat.set_shader_parameter("aspect", r.size.x / r.size.y)
	_sky_mat.set_shader_parameter("noise_tex", noise_texture())
	var cloud := Color(1, 1, 1, 0.7)
	if planet == 2:
		cloud = Color("#7A3040")
		cloud.a = 0.5
	elif planet in [4, 7]:
		cloud = Color("#6A3AA0")
		cloud.a = 0.35
	if night:
		cloud = cloud.darkened(0.5)
		cloud.a *= 0.5
	_sky_mat.set_shader_parameter("cloud_col", cloud)
	_sky_mat.set_shader_parameter("clouds", 0.0 if planet == 7 else 0.55)
	_sky_mat.set_shader_parameter("stars", 1.0 if night or planet == 7 else (0.3 if planet == 4 else 0.0))
	_sky_mat.set_shader_parameter("aurora", (0.9 if night else 0.35) if planet == 3 else 0.0)
	_sky_mat.set_shader_parameter("nebula", 0.9 if planet == 7 else (0.3 if planet == 4 and night else 0.0))
	_sky_mat.set_shader_parameter("nebula_col", Color("#FF4FD8") if planet == 7 else Color("#6A3AD0"))
	r.material = _sky_mat
	add_child(r)

## Far + mid scenery drawn once into a small SubViewport (40% resolution). Upscaled on screen
## it is soft like a depth-of-field blur, and costs a single draw call per frame.
func _build_soft_scenery() -> void:
	var holder := Node2D.new()
	var far := Node2D.new()
	var mid := Node2D.new()
	holder.add_child(far)
	holder.add_child(mid)
	var haze := _col(1)
	var far_c := _col(2).lerp(haze, 0.35)
	var mid_c := _col(3).lerp(haze, 0.15)
	match planet:
		4:
			_skyline(far, GROUND - 560, 300, 120, far_c, true)
			_skyline(mid, GROUND - 330, 220, 95, mid_c, false)
		6:
			_mesas(far, GROUND - 440, far_c, far_c.darkened(0.12))
			_hills(mid, GROUND - 170, 70, mid_c, mid_c.darkened(0.12))
		7:
			_islands(far, far_c, far_c.darkened(0.2))
			_hills(mid, GROUND - 170, 80, mid_c, mid_c.darkened(0.2))
		1:
			_sea(far)
			_ridge(far, GROUND - 330, 110, far_c, far_c.darkened(0.1), 3)
			_hills(mid, GROUND - 140, 50, mid_c, mid_c.darkened(0.08))
		_:
			_ridge(far, GROUND - 560, 280, far_c, far_c.lerp(haze, 0.2), 6, planet in [0, 3, 5])
			_hills(mid, GROUND - 190, 80, mid_c, mid_c.darkened(0.12))
	var props := PlanetProps.new()
	props.planet = planet
	props.seed_value = 500 + planet
	props.animate = false
	mid.add_child(props)
	var tint := _tint()
	far.modulate = tint
	mid.modulate = tint
	# bake at ~1/3 of the screen's pixel density: upscaled, it reads as a soft focus blur
	var win := DisplayServer.window_get_size()
	var vis := Game.view_size() if Game.main else Vector2(1080, 1920)
	var k: float = clampf(float(win.x) / vis.x if win.x > 0 else 0.66, 0.3, 1.0) * 0.32
	var top := view_top - 60.0
	var h := GROUND + 40.0 - top
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.size = Vector2i(int((W + 800.0) * k), int(h * k))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	holder.position = Vector2(400.0, -top) * k
	holder.scale = Vector2(k, k)
	holder.process_mode = Node.PROCESS_MODE_DISABLED
	vp.add_child(holder)
	add_child(vp)
	_soft = Sprite2D.new()
	_soft.centered = false
	_soft.texture = vp.get_texture()
	_soft.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_soft.position = Vector2(-400.0, top)
	_soft.scale = Vector2(1.0 / k, 1.0 / k)
	add_child(_soft)

func _poly(parent: Node, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var p := Polygon2D.new()
	p.polygon = pts
	p.vertex_colors = cols
	parent.add_child(p)

func _ridge(parent: Node, base_y: float, amp: float, ca: Color, cb: Color, peaks: int, snow := false) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var x := -420.0
	var step := (W + 840.0) / float(peaks * 2)
	var tops := []
	pts.append(Vector2(-420, GROUND + 30))
	cols.append(cb)
	var up := true
	for i in peaks * 2 + 1:
		var y := base_y + (_rng.randf_range(-amp, -amp * 0.5) if up else _rng.randf_range(-amp * 0.2, amp * 0.1))
		pts.append(Vector2(x, y))
		cols.append(ca)
		if up:
			tops.append(Vector2(x, y))
		x += step * _rng.randf_range(0.85, 1.15)
		up = not up
	pts.append(Vector2(W + 420, GROUND + 30))
	cols.append(cb)
	_poly(parent, pts, cols)
	if snow:
		var sc := Color(1, 1, 1, 0.75)
		for t in tops:
			var w := _rng.randf_range(50, 80)
			_poly(parent, PackedVector2Array([t, t + Vector2(w, w * 0.9), t + Vector2(w * 0.35, w * 0.7), t + Vector2(0, w * 0.9), t + Vector2(-w * 0.4, w * 0.68), t + Vector2(-w, w * 0.9)]), PackedColorArray([sc, sc, sc, sc, sc, sc]))

func _hills(parent: Node, base_y: float, amp: float, ca: Color, cb: Color) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	pts.append(Vector2(-420, GROUND + 40))
	cols.append(cb)
	var ph := _rng.randf() * TAU
	for i in 61:
		var x := -420.0 + i * (W + 840.0) / 60.0
		pts.append(Vector2(x, base_y - amp * (0.5 + 0.5 * sin(x * 0.0055 + ph)) - amp * 0.3 * sin(x * 0.015 + ph * 2.0)))
		cols.append(ca)
	pts.append(Vector2(W + 420, GROUND + 40))
	cols.append(cb)
	_poly(parent, pts, cols)

func _skyline(parent: Node, base_y: float, max_h: float, wmin: float, ca: Color, far: bool) -> void:
	var sky := SkylineNode.new()
	sky.base_y = base_y
	sky.max_h = max_h
	sky.wmin = wmin
	sky.ca = ca
	sky.far = far
	sky.seed_value = 33 + (1 if far else 2)
	parent.add_child(sky)

func _mesas(parent: Node, base_y: float, ca: Color, cb: Color) -> void:
	var x := -420.0
	while x < W + 420.0:
		var w := _rng.randf_range(180, 320)
		var h := _rng.randf_range(140, 320)
		var top := base_y + 300 - h
		_poly(parent, PackedVector2Array([Vector2(x, GROUND + 20), Vector2(x + w * 0.12, top + 20), Vector2(x + w * 0.2, top), Vector2(x + w * 0.82, top), Vector2(x + w * 0.9, top + 24), Vector2(x + w, GROUND + 20)]), PackedColorArray([cb, ca, ca.lightened(0.12), ca.lightened(0.12), ca, cb]))
		x += w * _rng.randf_range(0.9, 1.3)

func _islands(parent: Node, ca: Color, cb: Color) -> void:
	for i in 6:
		var cx := _rng.randf_range(-200, W + 200)
		var cy := _rng.randf_range(GROUND - 900, GROUND - 450)
		var w := _rng.randf_range(90, 180)
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for k in 14:
			var a := PI + float(k) / 13.0 * PI
			pts.append(Vector2(cx + cos(a) * w, cy + sin(a) * w * 0.25))
			cols.append(ca.lightened(0.15))
		pts.append(Vector2(cx + w * 0.4, cy + w * 0.6))
		cols.append(cb)
		pts.append(Vector2(cx, cy + w * 1.1))
		cols.append(cb.darkened(0.2))
		pts.append(Vector2(cx - w * 0.5, cy + w * 0.5))
		cols.append(cb)
		_poly(parent, pts, cols)
	_ridge(parent, GROUND - 300, 120, ca, cb, 5)

func _sea(parent: Node) -> void:
	var top := GROUND - 400.0
	var sea := Color("#2FB4DA")
	_poly(parent, PackedVector2Array([Vector2(-420, top), Vector2(W + 420, top), Vector2(W + 420, GROUND + 20), Vector2(-420, GROUND + 20)]), PackedColorArray([sea.lightened(0.3), sea.lightened(0.3), sea, sea]))

func _build_ambient() -> void:
	var p := CPUParticles2D.new()
	p.texture = GLOW
	p.amount = 18
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.local_coords = false
	var col := Color(1, 1, 1, 0.45)
	match planet:
		2:
			p.position = Vector2(W * 0.5, GROUND + 20)
			p.emission_rect_extents = Vector2(W * 0.6, 10)
			p.gravity = Vector2(10, -90)
			p.amount = 28
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.11
			col = Color("#FF8A3D")
		3:
			p.position = Vector2(W * 0.5, view_top - 40)
			p.emission_rect_extents = Vector2(W * 0.6, 10)
			p.gravity = Vector2(-12, 70)
			p.amount = 40
			p.lifetime = 12.0
			p.preprocess = 12.0
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.11
			col = Color(1, 1, 1, 0.85)
		4:
			p.position = Vector2(W * 0.5, view_top - 40)
			p.emission_rect_extents = Vector2(W * 0.6, 10)
			p.gravity = Vector2(-60, 900)
			p.amount = 40
			p.lifetime = 2.6
			p.preprocess = 2.6
			p.scale_amount_min = 0.03
			p.scale_amount_max = 0.05
			col = Color(0.7, 0.85, 1.0, 0.4)
		5:
			p.position = Vector2(W * 0.5, GROUND - 400)
			p.emission_rect_extents = Vector2(W * 0.55, 380)
			p.gravity = Vector2(0, -4)
			p.initial_velocity_min = 4
			p.initial_velocity_max = 18
			p.spread = 180
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.1
			col = Color("#E8FF7A") if night else Color(1, 1, 1, 0.3)
		6:
			p.position = Vector2(-60, GROUND - 200)
			p.emission_rect_extents = Vector2(10, 220)
			p.gravity = Vector2(160, 0)
			p.initial_velocity_min = 60
			p.initial_velocity_max = 140
			p.amount = 24
			p.lifetime = 5.0
			p.preprocess = 5.0
			p.scale_amount_min = 0.03
			p.scale_amount_max = 0.06
			col = Color(1.0, 0.89, 0.7, 0.5)
		7:
			p.position = Vector2(W * 0.5, GROUND - 800)
			p.emission_rect_extents = Vector2(W * 0.55, 800)
			p.scale_amount_min = 0.04
			p.scale_amount_max = 0.09
			col = Color("#9FE8FF")
		_:
			p.position = Vector2(W * 0.5, GROUND - 700)
			p.emission_rect_extents = Vector2(W * 0.55, 700)
			p.gravity = Vector2(0, -6)
			p.scale_amount_min = 0.05
			p.scale_amount_max = 0.12
			col = Color(1, 1, 1, 0.4)
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
	var clear := Color(col.r, col.g, col.b, 0.0)
	ramp.colors = PackedColorArray([clear, col, col, clear])
	p.color_ramp = ramp
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD if planet in [2, 4, 7] or night else CanvasItemMaterial.BLEND_MODE_MIX
	p.material = mat
	add_child(p)

func set_quality(low: bool) -> void:
	for c in get_children():
		if c is CPUParticles2D and low:
			c.amount = max(8, c.amount / 2)

func _process(delta: float) -> void:
	_t += delta
	if _sky_mat:
		_sky_mat.set_shader_parameter("time_s", _t)
	if _soft:
		_soft.position.x = -400.0 - parallax_x * 0.05
	if _image:
		_image.position.x = _img_base_x - parallax_x * 0.025


## City skyline with lit windows (Neon City), drawn once into the soft bake.
class SkylineNode extends Node2D:
	var base_y := 1000.0
	var max_h := 260.0
	var wmin := 100.0
	var ca := Color.BLACK
	var far := true
	var seed_value := 1
	func _draw() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var x := -420.0
		while x < 1500.0:
			var w := rng.randf_range(wmin, wmin * 1.8)
			var h := rng.randf_range(max_h * 0.45, max_h * 1.3)
			var top := base_y + 300.0 - h
			draw_rect(Rect2(x, top, w, 1700.0 - top), ca)
			var wy := top + 20.0
			while wy < 1590.0:
				var wx := x + 12.0
				while wx < x + w - 18.0:
					if rng.randf() < 0.45:
						var c := Color("#FFE27A") if rng.randf() < 0.6 else Color("#7FE8FF")
						c.a = 0.5 if far else 0.8
						draw_rect(Rect2(wx, wy, 10, 14), c)
					wx += 22.0
				wy += 30.0
			if not far and rng.randf() < 0.35:
				var neon := Color("#FF3FA4") if int(x) % 2 == 0 else Color("#3FE0FF")
				draw_rect(Rect2(x + w * 0.2, top + 30, w * 0.6, 26), neon, false, 6)
			x += w + rng.randf_range(4, 18)
