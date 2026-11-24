## Blobfall lens: photographs one subject per SubViewport (transparent, 8x MSAA) and writes
##   <path>.png        the beauty render (premultiplied colour, see pack.py)
##   <path>.json       raw size, pixels-per-unit (ortho), projected anchors (Marker3D with meta "anchor"), meta
##   <path>_glow.png   (optional) emission-only pass on black, used by pack.py for a soft bloom
extends RefCounted

const K = preload("res://kit.gd")

var tree: SceneTree
var folder: String
var roll: Array = []
var shots := 0

func _init(t: SceneTree, out: String) -> void:
	tree = t
	folder = out

## Options:
##  yaw, pitch   camera orbit in degrees (pitch > 0 looks down from above)
##  fov          0 = orthographic, else perspective field of view
##  px           raw long side in pixels when auto-framing (default 1000)
##  ppu          fixed raw pixels per world unit (ortho); frame still auto-fits unless span is given
##  span, focus  fixed ortho frame (world size, centre)
##  margin       auto-frame margin (fraction)
##  rig          "studio" | "wheel" | "flat" | "scene"
##  glow         bool (default: auto when the subject has emissive materials)
##  opaque, bg   opaque background colour (scenes)
##  meta         Dictionary copied into the sidecar
func shoot(subject: Node3D, path: String, o := {}) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(64, 64)
	vp.transparent_bg = not o.get("opaque", false)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.use_debanding = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(vp)
	vp.add_child(subject)
	var rig := _rig(o)
	vp.add_child(rig)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.current = true
	var pitch: float = o.get("pitch", 0.0)
	var yaw: float = o.get("yaw", 0.0)
	var b := Basis.from_euler(Vector3(deg_to_rad(-pitch), deg_to_rad(yaw), 0.0))
	var fov: float = o.get("fov", 0.0)
	var margin: float = o.get("margin", 0.05)
	var ppu := 0.0
	if fov <= 0.0:
		var center: Vector3
		var span: Vector2
		if o.has("span"):
			span = o["span"]
			center = o.get("focus", Vector3.ZERO)
		else:
			var bb := _bounds(subject, b)
			span = Vector2(bb.size.x, bb.size.y) * (1.0 + margin * 2.0)
			center = b * bb.get_center()
		if o.has("ppu"):
			ppu = o["ppu"]
		else:
			ppu = float(o.get("px", 1000)) / maxf(span.x, span.y)
		vp.size = Vector2i(maxi(8, roundi(span.x * ppu)), maxi(8, roundi(span.y * ppu)))
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.size = vp.size.y / ppu
		cam.near = 0.1
		cam.far = 120.0
		cam.transform = Transform3D(b, center + b.z * 40.0)
	else:
		var bb := _bounds(subject, b)
		var center := b * bb.get_center()
		var rad := bb.size.length() * 0.5
		var dist := rad / tan(deg_to_rad(fov) * 0.5) + bb.size.z * 0.5
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		cam.near = 0.05
		cam.far = dist * 4.0 + 50.0
		var pos := center + b.z * dist
		for it in 3:
			var tb := _tan_bounds(subject, Transform3D(b, pos))
			var c := tb.get_center()
			pos += (b.x * c.x + b.y * c.y) * dist
		var tb2 := _tan_bounds(subject, Transform3D(b, pos))
		var hx := maxf(absf(tb2.position.x), absf(tb2.end.x)) * (1.0 + margin * 2.0)
		var hy := maxf(absf(tb2.position.y), absf(tb2.end.y)) * (1.0 + margin * 2.0)
		var long_px: float = o.get("px", 1000)
		var aspect := hx / hy
		if aspect >= 1.0:
			vp.size = Vector2i(roundi(long_px), maxi(8, roundi(long_px / aspect)))
		else:
			vp.size = Vector2i(maxi(8, roundi(long_px * aspect)), roundi(long_px))
		cam.fov = rad_to_deg(2.0 * atan(hy))
		cam.transform = Transform3D(b, pos)
	var glow: bool = o.get("glow", _has_emission(subject))
	roll.append({"vp": vp, "cam": cam, "path": path, "o": o, "rig": rig, "subject": subject, "ppu": ppu, "glow": glow})
	shots += 1
	if roll.size() >= 10:
		await develop()

func develop() -> void:
	if roll.is_empty():
		return
	var batch := roll.duplicate()
	roll.clear()
	print("  develop ", batch.size())
	await _frames(12)
	var glows: Array = []
	for r in batch:
		var vp: SubViewport = r["vp"]
		var img: Image = vp.get_texture().get_image()
		var f := folder.path_join(r["path"] + ".png")
		DirAccess.make_dir_recursive_absolute(f.get_base_dir())
		img.save_png(f)
		_sidecar(r, f.get_basename() + ".json")
		if r["glow"]:
			glows.append(r)
		else:
			vp.queue_free()
	if not glows.is_empty():
		for r in glows:
			_to_glow_pass(r)
		print("  glow pass: ", glows.size())
		await _frames(6)
		for r in glows:
			var vp: SubViewport = r["vp"]
			var img: Image = vp.get_texture().get_image()
			img.save_png(folder.path_join(r["path"] + "_glow.png"))
			vp.queue_free()
	await tree.process_frame

## Render frames explicitly: when the studio window is hidden/occluded macOS stops normal drawing,
## so frame_post_draw would never fire. force_draw renders the SubViewports regardless.
func _frames(n: int) -> void:
	for k in n:
		await tree.process_frame
		RenderingServer.force_draw(false, 1.0 / 60.0)

func _sidecar(r: Dictionary, path: String) -> void:
	var vp: SubViewport = r["vp"]
	var cam: Camera3D = r["cam"]
	var anchors := {}
	var stack: Array[Node] = [r["subject"]]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.has_meta("anchor") and n is Node3D:
			var p := cam.unproject_position((n as Node3D).global_position)
			anchors[n.get_meta("anchor")] = [p.x, p.y]
		for c in n.get_children():
			stack.append(c)
	var o: Dictionary = r["o"]
	var data := {"w": vp.size.x, "h": vp.size.y, "ppu": r["ppu"], "anchors": anchors, "meta": o.get("meta", {})}
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string(JSON.stringify(data, "  "))
	fa.close()

## Emission-only pass: no lights, black world, glass hidden, fake-SSS materials blacked out.
func _to_glow_pass(r: Dictionary) -> void:
	var vp: SubViewport = r["vp"]
	(r["rig"] as Node).queue_free()
	vp.transparent_bg = false
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color.BLACK
	var stack: Array[Node] = [r["subject"]]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is GeometryInstance3D:
			var gi := n as GeometryInstance3D
			var m := gi.material_override
			if m != null and m.has_meta("glass"):
				gi.visible = false
			elif (m != null and m.has_meta("noglow")) or gi.has_meta("noglow"):
				gi.material_override = black
			elif m is ShaderMaterial and m.has_meta("glowpass"):
				var m2 := (m as ShaderMaterial).duplicate() as ShaderMaterial
				m2.set_shader_parameter("glow_only", 1.0)
				gi.material_override = m2
		for c in n.get_children():
			stack.append(c)

func _has_emission(subject: Node) -> bool:
	var stack: Array[Node] = [subject]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is GeometryInstance3D:
			var m := (n as GeometryInstance3D).material_override
			if m is StandardMaterial3D and (m as StandardMaterial3D).emission_enabled:
				return true
			if m != null and m.has_meta("glowpass"):
				return true
		for c in n.get_children():
			stack.append(c)
	return false

## Exact bounds of every visible mesh vertex, expressed in the camera rotation frame.
func _bounds(subject: Node3D, b: Basis) -> AABB:
	var inv := b.inverse()
	var mn := Vector3(INF, INF, INF)
	var mx := -mn
	for v in _verts(subject):
		var p: Vector3 = inv * v
		mn = mn.min(p)
		mx = mx.max(p)
	if mn.x == INF:
		return AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	return AABB(mn, mx - mn)

func _tan_bounds(subject: Node3D, cam: Transform3D) -> AABB:
	var inv := cam.affine_inverse()
	var mn := Vector3(INF, INF, 0)
	var mx := Vector3(-INF, -INF, 0)
	for v in _verts(subject):
		var p: Vector3 = inv * v
		var z := maxf(-p.z, 0.01)
		var q := Vector3(p.x / z, p.y / z, 0)
		mn = mn.min(q)
		mx = mx.max(q)
	return AABB(mn, mx - mn)

func _verts(subject: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	var stack: Array[Node] = [subject]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Node3D and not (n as Node3D).visible:
			continue
		if n is MeshInstance3D and not n.has_meta("noframe"):
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var xf := mi.global_transform
				for s in mi.mesh.get_surface_count():
					var arr := mi.mesh.surface_get_arrays(s)
					var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var step := maxi(1, vs.size() / 4000)
					for i in range(0, vs.size(), step):
						out.append(xf * vs[i])
		for c in n.get_children():
			stack.append(c)
	return out

## Studio light rig: key softbox top-left, cool fill, cyan rim back-left, magenta rim back-right.
func _rig(o: Dictionary) -> Node3D:
	var kind: String = o.get("rig", "studio")
	var r := Node3D.new()
	var env := Environment.new()
	if o.get("opaque", false):
		env.background_mode = Environment.BG_COLOR
		env.background_color = o.get("bg", K.NIGHT)
	else:
		env.background_mode = Environment.BG_CLEAR_COLOR
	var sky := Sky.new()
	sky.sky_material = K.sky_material()
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = o.get("ambient", 0.75)
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = o.get("tonemap", Environment.TONE_MAPPER_FILMIC)
	env.tonemap_exposure = o.get("exposure", 1.05)
	env.tonemap_white = 6.0
	if o.get("ssao", true):
		env.ssao_enabled = true
		env.ssao_radius = o.get("ssao_radius", 0.35)
		env.ssao_intensity = 1.4
		env.ssao_power = 1.4
		env.ssao_detail = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = o.get("saturation", 1.12)
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	r.add_child(we)
	var key_e: float = o.get("key", 1.55)
	var specs: Array
	if kind == "wheel":
		# rotation-friendly: mostly frontal light so highlights do not betray the spin
		specs = [[Vector3(-0.25, 0.35, 0.9), Color(1.0, 0.97, 0.92), 1.35, true],
			[Vector3(-0.9, 0.1, -0.35), Color(0.3, 0.88, 1.0), 0.9, false],
			[Vector3(0.9, 0.1, -0.35), Color(1.0, 0.3, 0.7), 0.9, false],
			[Vector3(0.0, 1.0, 0.1), Color(0.9, 0.9, 1.0), 0.35, false]]
	else:
		specs = [[Vector3(-0.55, 0.62, 0.56), Color(1.0, 0.96, 0.9), key_e, o.get("shadows", true)],
			[Vector3(0.75, 0.05, 0.65), Color(0.66, 0.74, 1.0), 0.42, false],
			[Vector3(-0.92, 0.15, -0.38), Color(0.25, 0.86, 1.0), o.get("rim_c", 1.5), false],
			[Vector3(0.92, 0.15, -0.38), Color(1.0, 0.25, 0.65), o.get("rim_m", 1.3), false],
			[Vector3(0.1, 1.0, -0.15), Color(0.9, 0.92, 1.0), 0.35, false]]
	for s in specs:
		var l := DirectionalLight3D.new()
		var to_light: Vector3 = (s[0] as Vector3).normalized()
		l.transform.basis = Basis.looking_at(-to_light, Vector3.UP if absf(to_light.y) < 0.95 else Vector3.BACK)
		l.light_color = s[1]
		l.light_energy = s[2]
		l.light_specular = 0.9
		if s[3]:
			l.shadow_enabled = true
			l.light_angular_distance = 4.0
			l.shadow_blur = 1.5
			l.shadow_bias = 0.03
			l.shadow_normal_bias = 1.0
			l.directional_shadow_max_distance = 90.0
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			l.shadow_opacity = o.get("shadow_opacity", 0.55)
		r.add_child(l)
	return r
