## Blobfall backdrop photographer (job `backdrops`, filter `p3`, `p3_1` or `t2` for every night).
## Builds one planet scene (worlds.gd) per planet and time of day and photographs it in passes, which
## art/backdrops.py composites (haze, depth-of-field blur, bloom, exact ground line). Writes out/backdrops/pP_T/:
##   sky.png                     sky shader alone, opaque, exact colours (linear tonemap)
##   sky3d / far / mid / near    each scenery layer alone on transparent black (premultiplied, filmic)
##   ground.png                  the ground band, rows GY0..2400 at GS x, with its side props
##   gprops.png                  the side props alone (the only things allowed above the lip)
##   glow.png                    emission of the whole scene on black (bloom source)
##   meta.json
extends RefCounted

const B = preload("res://bd.gd")
const WD = preload("res://worlds.gd")

const GY0 := 1560.0
const GS := 2.0
const FILES := {"sky": "sky3d", "far": "far", "mid": "mid", "near": "near"}
const SHADOW := {"sky": 14000.0, "far": 6000.0, "mid": 2000.0, "near": 600.0, "ground": 40.0}
const AO := {"sky": 0.0, "far": 20.0, "mid": 8.0, "near": 3.0, "ground": 0.35}

static var _globals_done := false

static func run(lens, filt: String) -> void:
	_globals()
	for p in 8:
		for t in 3:
			var id := "p%d_%d" % [p, t]
			if filt == "" or id == filt or id.begins_with(filt + "_") or filt == "t%d" % t:
				var t0 := Time.get_ticks_msec()
				await shoot(lens, p, t)
				print("  backdrop %s %d ms" % [id, Time.get_ticks_msec() - t0])

static func _globals() -> void:
	if _globals_done:
		return
	_globals_done = true
	RenderingServer.global_shader_parameter_add("bd_glow", RenderingServer.GLOBAL_VAR_TYPE_FLOAT, 0.0)
	RenderingServer.global_shader_parameter_add("bd_rim", RenderingServer.GLOBAL_VAR_TYPE_VEC4, Vector4(1, 1, 1, 0))

static func shoot(lens, p: int, t: int) -> void:
	var tree: SceneTree = lens.tree
	var s := B.Scene.new(p, t)
	WD.build(s)
	var id := "p%d_%d" % [p, t]
	var dir: String = (lens.folder as String).path_join("backdrops/" + id)
	DirAccess.make_dir_recursive_absolute(dir)

	var vp := SubViewport.new()
	vp.size = Vector2i(1400, 2400)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.use_debanding = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(vp)
	vp.add_child(s.root)
	var env := _env(s)
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var rig := _lights(s)
	vp.add_child(rig)
	var key: DirectionalLight3D = rig.get_node("key")
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_FRUSTUM
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.near = 0.5
	cam.far = 60000.0
	cam.position = Vector3(0, B.CH, 0)
	_glints(s.root, s.light.get("key_dir", Vector3(0.6, 0.6, 0.4)))
	var rimc: Color = s.light.get("rim_sky", Color(1, 1, 1))
	var rl := rimc.srgb_to_linear()
	RenderingServer.global_shader_parameter_set("bd_rim", Vector4(rl.r, rl.g, rl.b, float(s.light.get("rim_sky_e", 0.5))))
	RenderingServer.global_shader_parameter_set("bd_glow", 0.0)

	var full := Rect2(0, 0, B.IW, B.IH)
	_frame(cam, vp, full, 1.0)
	# 1. scenery layers (transparent)
	for ln in ["sky", "far", "mid", "near"]:
		_show(s, [ln])
		_mode(env, vp, s, ln)
		key.directional_shadow_max_distance = SHADOW[ln]
		await _grab(lens, vp, dir.path_join(FILES[ln] + ".png"))
	# 2. ground band at 2x, then its side props alone
	_show(s, ["ground"])
	_mode(env, vp, s, "ground")
	key.directional_shadow_max_distance = SHADOW["ground"]
	_frame(cam, vp, Rect2(0, GY0, B.IW, B.IH - GY0), GS)
	await _grab(lens, vp, dir.path_join("ground.png"))
	for c in (s.L["ground"] as Node3D).get_children():
		(c as Node3D).visible = c == s.gprops
	await _grab(lens, vp, dir.path_join("gprops.png"))
	for c in (s.L["ground"] as Node3D).get_children():
		(c as Node3D).visible = true
	# 3. sky alone (opaque, exact colours)
	_show(s, [])
	_frame(cam, vp, full, 1.0)
	_mode(env, vp, s, "sky")
	await _grab(lens, vp, dir.path_join("sky.png"))
	# 4. emission of everything (bloom)
	_show(s, ["sky", "far", "mid", "near", "ground"])
	_frame(cam, vp, full, 1.0)
	rig.visible = false
	_mode(env, vp, s, "glow")
	RenderingServer.global_shader_parameter_set("bd_glow", 1.0)
	await _grab(lens, vp, dir.path_join("glow.png"))
	RenderingServer.global_shader_parameter_set("bd_glow", 0.0)

	var meta := {"planet": p, "tod": t, "lip_row": B.LIP, "horizon_row": B.YH, "focal": B.F, "cam_h": B.CH,
		"lip_depth": s.lip_d, "ground_y0": GY0, "ground_scale": GS}
	var fa := FileAccess.open(dir.path_join("meta.json"), FileAccess.WRITE)
	fa.store_string(JSON.stringify(meta, "  "))
	fa.close()
	vp.queue_free()
	await tree.process_frame
	lens.shots += 1

static func _show(s, only: Array) -> void:
	for n in B.LAYERS:
		(s.L[n] as Node3D).visible = only.has(n)

static func _grab(lens, vp: SubViewport, path: String) -> void:
	await lens._frames(12)
	var img := vp.get_texture().get_image()
	img.save_png(path)

## Lens shift: the camera renders the final-image rectangle r at `scale` pixels per final pixel.
static func _frame(cam: Camera3D, vp: SubViewport, r: Rect2, scale: float) -> void:
	vp.size = Vector2i(roundi(r.size.x * scale), roundi(r.size.y * scale))
	var n := cam.near
	cam.size = r.size.y / B.F * n
	var c := r.get_center()
	cam.frustum_offset = Vector2((c.x - B.IW * 0.5) / B.F * n, (B.YH - c.y) / B.F * n)

static func _env(s) -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = B.sky_mat(s.sky)
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.tonemap_white = 6.0
	return env

static func _mode(env: Environment, vp: SubViewport, s, kind: String) -> void:
	var L: Dictionary = s.light
	if kind == "glow":
		vp.transparent_bg = false
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color.BLACK
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color.BLACK
		env.ambient_light_energy = 0.0
		env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.adjustment_enabled = false
		env.ssao_enabled = false
		return
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = L.get("amb", 1.0)
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	if kind == "sky":
		vp.transparent_bg = false
		env.background_mode = Environment.BG_SKY
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.adjustment_enabled = false
		env.ssao_enabled = false
		return
	vp.transparent_bg = true
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = L.get("exposure", 1.0) * float(L.get("exp_" + kind, 1.0))
	env.adjustment_enabled = true
	env.adjustment_saturation = L.get("sat", 1.12)
	env.adjustment_contrast = 1.03
	var ao: float = AO[kind]
	env.ssao_enabled = ao > 0.0
	if ao > 0.0:
		env.ssao_radius = ao
		env.ssao_intensity = 1.2
		env.ssao_power = 1.3
		env.ssao_detail = 0.5

static func _lights(s) -> Node3D:
	var r := Node3D.new()
	var L: Dictionary = s.light
	var specs := [
		["key", L.get("key_dir", Vector3(0.6, 0.6, 0.45)), L.get("key_col", Color("FFF0DC")), L.get("key_e", 2.0), true],
		["fill", L.get("fill_dir", Vector3(-0.7, 0.35, 0.6)), L.get("fill_col", Color("B8D4FF")), L.get("fill_e", 0.45), false],
		["rim", L.get("rim_dir", Vector3(0.15, 0.35, -0.92)), L.get("rim_col", Color("FFE6C8")), L.get("rim_e", 0.8), false],
	]
	for sp in specs:
		var l := DirectionalLight3D.new()
		l.name = sp[0]
		var to_light: Vector3 = (sp[1] as Vector3).normalized()
		l.transform.basis = Basis.looking_at(-to_light, Vector3.UP if absf(to_light.y) < 0.95 else Vector3.BACK)
		l.light_color = sp[2]
		l.light_energy = sp[3]
		l.light_specular = 0.8
		if sp[4]:
			l.shadow_enabled = true
			l.light_angular_distance = L.get("soft", 2.0)
			l.shadow_blur = 1.5
			l.shadow_bias = 0.1
			l.shadow_normal_bias = 2.6
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			l.shadow_opacity = L.get("shadow_opacity", 0.75)
		r.add_child(l)
	return r

static func _glints(n: Node, dir: Vector3) -> void:
	if n is GeometryInstance3D:
		var m := (n as GeometryInstance3D).material_override
		if m is ShaderMaterial and (m as ShaderMaterial).shader == B._shader("water", B.WATER):
			(m as ShaderMaterial).set_shader_parameter("glint_dir", dir.normalized())
	for c in n.get_children():
		_glints(c, dir)
