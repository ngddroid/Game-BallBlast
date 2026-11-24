## Blobfall studio kit: brand palette, materials, procedural meshes (rounded boxes, lathes, tubes,
## puffy 2D shapes, faceted gems) and small node helpers shared by every subject.
extends RefCounted

# ------------------------------------------------------------------ palette
const NIGHT := Color("1A0F3C")
const VIOLET := Color("2B1766")
const VIOLET2 := Color("5B23B5")
const MAGENTA := Color("FF3FA4")
const CYAN := Color("3FE0FF")
const GOLD := Color("FFC93C")
const MINT := Color("5CF2A8")
const CORAL := Color("FF7A59")
const WHITE := Color("FFFFFF")
const LILAC := Color("B9A6FF")
const PINK := Color("FF8CCB")
const SKY := Color("8FE9FF")

static var _cache := {}

# ------------------------------------------------------------------ studio environment (shared by the sky and the glass shader)
const STUDIO_FN := """
float sbox(vec3 d, vec3 ax, vec2 hs, float soft) {
	vec3 rf = abs(ax.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec3 t = normalize(cross(rf, ax));
	vec3 b = cross(ax, t);
	float z = dot(d, ax);
	if (z <= 0.05) return 0.0;
	vec2 p = vec2(dot(d, t), dot(d, b)) / z;
	vec2 q = abs(p) - hs;
	float e = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	return 1.0 - smoothstep(-soft, soft, e);
}
vec3 studio(vec3 d) {
	d = normalize(d);
	vec3 c = mix(vec3(0.05, 0.035, 0.1), vec3(0.26, 0.21, 0.42), smoothstep(-0.55, 0.25, d.y));
	c = mix(c, vec3(0.30, 0.27, 0.46), smoothstep(0.25, 1.0, d.y));
	c += vec3(1.0, 0.96, 0.90) * 7.0 * sbox(d, normalize(vec3(-0.55, 0.62, 0.56)), vec2(0.40, 0.27), 0.05);
	c += vec3(0.90, 0.92, 1.00) * 2.2 * sbox(d, normalize(vec3(0.10, 1.0, -0.15)), vec2(0.75, 0.14), 0.08);
	c += vec3(0.20, 0.85, 1.00) * 5.0 * sbox(d, normalize(vec3(-0.92, 0.12, -0.38)), vec2(0.14, 0.95), 0.05);
	c += vec3(1.00, 0.22, 0.62) * 5.0 * sbox(d, normalize(vec3(0.92, 0.12, -0.38)), vec2(0.14, 0.95), 0.05);
	c += vec3(0.70, 0.74, 1.00) * 1.1 * sbox(d, normalize(vec3(0.78, 0.05, 0.62)), vec2(0.45, 0.45), 0.25);
	c += vec3(0.55, 0.35, 0.90) * 0.6 * smoothstep(-0.2, -0.9, d.y);
	return c;
}
"""

static func sky_material() -> ShaderMaterial:
	if not _cache.has("sky"):
		var s := Shader.new()
		s.code = "shader_type sky;\n" + STUDIO_FN + "\nvoid sky() { COLOR = studio(EYEDIR); }\n"
		_cache["sky"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["sky"]
	return m

const GLASS_CODE := """
shader_type spatial;
render_mode blend_mix, unshaded, cull_back, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.75, 0.92, 1.0);
uniform float body = 0.08;
uniform float shine = 1.0;
uniform float edge = 0.55;
%s
void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float fr = 0.07 + 0.93 * pow(1.0 - ndv, 3.0);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 env = studio(r) * shine;
	vec3 add = env * fr;
	vec3 col = tint * (body + fr * edge * 0.6) + add;
	float a = clamp(body + fr * edge + dot(add, vec3(0.3, 0.5, 0.2)) * 0.8, 0.0, 1.0);
	ALBEDO = col / max(a, 0.003);
	ALPHA = a;
}
"""

## Clear glass (domes, capsules). Hidden in the glow pass.
static func glass(tint := Color(0.75, 0.92, 1.0), body := 0.08, edge := 0.55, shine := 1.0) -> ShaderMaterial:
	if not _cache.has("glass"):
		var s := Shader.new()
		s.code = GLASS_CODE % STUDIO_FN
		_cache["glass"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["glass"]
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("body", body)
	m.set_shader_parameter("edge", edge)
	m.set_shader_parameter("shine", shine)
	m.set_meta("glass", true)
	return m

const JELLY_CODE := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 base : source_color = vec3(1.0, 0.3, 0.65);
uniform vec3 deep : source_color = vec3(0.6, 0.05, 0.4);
uniform float inner = 0.5;
uniform float rough = 0.12;
void fragment() {
	float ndv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = mix(deep, base, smoothstep(0.05, 0.75, ndv));
	ROUGHNESS = rough;
	SPECULAR = 0.8;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.04;
	RIM = 0.45;
	RIM_TINT = 0.85;
	EMISSION = base * inner * pow(ndv, 1.6) * 0.55;
}
"""

## Translucent-looking jelly (logo letters, Gloobs in the key art). Its emission is fake SSS, so no glow.
static func jelly(c: Color, inner := 0.5, deep := Color(0, 0, 0, 0)) -> ShaderMaterial:
	if not _cache.has("jelly"):
		var s := Shader.new()
		s.code = JELLY_CODE
		_cache["jelly"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["jelly"]
	m.set_shader_parameter("base", c)
	m.set_shader_parameter("deep", deep if deep.a > 0.0 else Color.from_hsv(c.h + 0.02, minf(1.0, c.s * 1.1 + 0.1), c.v * 0.55))
	m.set_shader_parameter("inner", inner)
	m.set_meta("noglow", true)
	return m

# ------------------------------------------------------------------ standard materials
static func candy(c: Color, rough := 0.3, coat := 0.85) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.55
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
		m.clearcoat_roughness = 0.1
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.7
	return m

## Plastic without clearcoat (matte parts, tyres).
static func matte(c: Color, rough := 0.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic_specular = 0.4
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	return m

static func rubber(c := Color("3A2E5C"), rough := 0.55) -> StandardMaterial3D:
	return matte(c, rough)

static func metal(c: Color, rough := 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 1.0
	m.roughness = rough
	m.rim_enabled = true
	m.rim = 0.15
	m.rim_tint = 0.5
	return m

static func chrome() -> StandardMaterial3D:
	return metal(Color(0.86, 0.88, 0.95), 0.12)

static func silver() -> StandardMaterial3D:
	return metal(Color(0.80, 0.82, 0.88), 0.3)

static func gold() -> StandardMaterial3D:
	return metal(Color(1.0, 0.76, 0.28), 0.22)

static func brass() -> StandardMaterial3D:
	return metal(Color(0.95, 0.66, 0.30), 0.3)

static func copper() -> StandardMaterial3D:
	return metal(Color(0.95, 0.52, 0.36), 0.3)

## Candy-anodized metal: saturated colour with metallic sparkle plus a clear coat.
static func anod(c: Color, rough := 0.3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.65
	m.roughness = rough
	m.clearcoat_enabled = true
	m.clearcoat = 0.7
	m.clearcoat_roughness = 0.1
	m.rim_enabled = true
	m.rim = 0.2
	m.rim_tint = 0.6
	return m

static func glow(c: Color, e := 2.2, albedo := Color(0, 0, 0, 0)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo if albedo.a > 0.0 else c
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

## Pure black (used for the glow-pass occluders and for deep holes).
static func hole(c := Color(0.04, 0.02, 0.08)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	m.metallic_specular = 0.2
	return m

# ------------------------------------------------------------------ node helpers
static func group(into: Node3D, at := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation_degrees = rot
	n.scale = scl
	into.add_child(n)
	return n

static func put(into: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.rotation_degrees = rot
	mi.scale = scl
	into.add_child(mi)
	return mi

static func mark(into: Node3D, name: String, at := Vector3.ZERO) -> Marker3D:
	var mk := Marker3D.new()
	mk.position = at
	mk.set_meta("anchor", name)
	into.add_child(mk)
	return mk

static func sphere_mesh(seg := 48) -> SphereMesh:
	var key := "sph%d" % seg
	if not _cache.has(key):
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = seg
		s.rings = seg / 2
		_cache[key] = s
	return _cache[key]

## Ellipsoid with diameters `dia`.
static func ball(into: Node3D, m: Material, at: Vector3, dia: Vector3, rot := Vector3.ZERO, seg := 48) -> MeshInstance3D:
	return put(into, sphere_mesh(seg), m, at, rot, dia)

static func cyl(into: Node3D, m: Material, at: Vector3, r_top: float, r_bot: float, h: float, rot := Vector3.ZERO, seg := 48) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return put(into, c, m, at, rot)

static func torus(into: Node3D, m: Material, at: Vector3, r_in: float, r_out: float, rot := Vector3.ZERO, seg := 64, ring := 24) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r_in
	t.outer_radius = r_out
	t.rings = seg
	t.ring_segments = ring
	return put(into, t, m, at, rot)

static func box(into: Node3D, m: Material, at: Vector3, size: Vector3, r := 0.1, rot := Vector3.ZERO, taper := Vector2.ONE) -> MeshInstance3D:
	return put(into, rbox_mesh(size, r, taper), m, at, rot)

static func capsule(into: Node3D, m: Material, at: Vector3, r: float, h: float, rot := Vector3.ZERO) -> MeshInstance3D:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 40
	c.rings = 12
	return put(into, c, m, at, rot)

static func lathe(into: Node3D, m: Material, prof: PackedVector2Array, at := Vector3.ZERO, rot := Vector3.ZERO, seg := 64, scl := Vector3.ONE) -> MeshInstance3D:
	return put(into, lathe_mesh(prof, seg), m, at, rot, scl)

static func tube(into: Node3D, m: Material, path: PackedVector3Array, radius: Variant, sides := 20, caps := true) -> MeshInstance3D:
	var mi := put(into, tube_mesh(path, radius, sides), m)
	if caps:
		var r0: float = radius if radius is float else (radius as PackedFloat32Array)[0]
		var r1: float = radius if radius is float else (radius as PackedFloat32Array)[-1]
		ball(into, m, path[0], Vector3.ONE * r0 * 2.0, Vector3.ZERO, 24)
		ball(into, m, path[-1], Vector3.ONE * r1 * 2.0, Vector3.ZERO, 24)
	return mi

## Puffy 2D shape placed in the XY plane (front = +Z), scaled by `scl` and rotated by `rot`.
static func puff(into: Node3D, m: Material, contours: Array, at := Vector3.ZERO, rot := Vector3.ZERO, bevel := 0.1, wall := 0.0, dome := 0.0, res := 110, scl := Vector3.ONE) -> MeshInstance3D:
	return put(into, puff_mesh(contours, bevel, wall, dome, res), m, at, rot, scl)

# ------------------------------------------------------------------ mesh assembly
static func _build(V: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array, UV := PackedVector2Array()) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	if UV.size() == V.size():
		arr[Mesh.ARRAY_TEX_UV] = UV
	arr[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## Godot front faces are clockwise: flip every triangle whose winding disagrees with its vertex normals.
static func _orient(V: PackedVector3Array, N: PackedVector3Array, I: PackedInt32Array) -> void:
	for t in range(0, I.size(), 3):
		var a := I[t]
		var b := I[t + 1]
		var c := I[t + 2]
		var fn := (V[b] - V[a]).cross(V[c] - V[a])
		if fn.dot(N[a] + N[b] + N[c]) > 0.0:
			I[t + 1] = c
			I[t + 2] = b

static func _quad(I: PackedInt32Array, a: int, b: int, c: int, d: int) -> void:
	I.append_array([a, b, c, a, c, d])

## Recompute smooth normals after a deformation, welding coincident vertices.
static func _renormal(V: PackedVector3Array, I: PackedInt32Array) -> PackedVector3Array:
	var key := {}
	var group_of := PackedInt32Array()
	group_of.resize(V.size())
	var acc: Array[Vector3] = []
	for i in V.size():
		var k := Vector3i(roundi(V[i].x * 20000.0), roundi(V[i].y * 20000.0), roundi(V[i].z * 20000.0))
		if not key.has(k):
			key[k] = acc.size()
			acc.append(Vector3.ZERO)
		group_of[i] = key[k]
	for t in range(0, I.size(), 3):
		var a := I[t]
		var b := I[t + 1]
		var c := I[t + 2]
		var fn := (V[c] - V[a]).cross(V[b] - V[a])  # clockwise front -> outward
		acc[group_of[a]] += fn
		acc[group_of[b]] += fn
		acc[group_of[c]] += fn
	var N := PackedVector3Array()
	N.resize(V.size())
	for i in V.size():
		N[i] = acc[group_of[i]].normalized()
	return N

# ------------------------------------------------------------------ rounded box
static func _axis(h: float, r: float, n: int, mid: int) -> PackedFloat32Array:
	var inner := h - r
	var out := PackedFloat32Array()
	for i in range(n, 0, -1):
		out.append(-inner - r * tan(PI / 4.0 * i / n))
	for j in mid + 1:
		out.append(-inner + 2.0 * inner * j / mid)
	for i in range(1, n + 1):
		out.append(inner + r * tan(PI / 4.0 * i / n))
	return out

## Box with every edge rounded by `r`. `taper` scales X/Z at the top (y = +h) relative to the bottom.
static func rbox_mesh(size: Vector3, r: float, taper := Vector2.ONE, n := 6, mid := 3) -> ArrayMesh:
	var ck := "rbox%s|%f|%s|%d" % [size, r, taper, n]
	if _cache.has(ck):
		return _cache[ck]
	var h := size * 0.5
	r = clampf(r, 0.0, minf(h.x, minf(h.y, h.z)))
	var inner := h - Vector3(r, r, r)
	var ax := [_axis(h.x, r, n, mid), _axis(h.y, r, n, mid), _axis(h.z, r, n, mid)]
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	for k in 3:
		for s in [-1.0, 1.0]:
			var u := (k + 1) % 3
			var v := (k + 2) % 3
			var cu: PackedFloat32Array = ax[u]
			var cv: PackedFloat32Array = ax[v]
			var base := V.size()
			for j in cv.size():
				for i in cu.size():
					var q := Vector3.ZERO
					q[k] = s * h[k]
					q[u] = cu[i]
					q[v] = cv[j]
					var c := q.clamp(-inner, inner)
					var d := q - c
					var nn := Vector3.ZERO
					if d.length_squared() > 1e-14:
						nn = d.normalized()
					else:
						nn[k] = s
					V.append(c + nn * r)
					N.append(nn)
			var w := cu.size()
			for j in cv.size() - 1:
				for i in w - 1:
					var a := base + j * w + i
					_quad(I, a, a + 1, a + w + 1, a + w)
	_orient(V, N, I)
	if taper != Vector2.ONE:
		for i in V.size():
			var t := (V[i].y + h.y) / size.y
			V[i] = Vector3(V[i].x * lerpf(1.0, taper.x, t), V[i].y, V[i].z * lerpf(1.0, taper.y, t))
		N = _renormal(V, I)
	var m := _build(V, N, I)
	_cache[ck] = m
	return m

# ------------------------------------------------------------------ lathe (surface of revolution around Y)
## `prof` = (radius, y) points ordered bottom -> top. Repeat a point to get a sharp crease.
static func lathe_mesh(prof: PackedVector2Array, seg := 64) -> ArrayMesh:
	var cnt := prof.size()
	var pn := PackedVector2Array()
	for i in cnt:
		var t: Vector2
		var dn := i + 1 < cnt and prof[i + 1].is_equal_approx(prof[i])
		var dp := i > 0 and prof[i - 1].is_equal_approx(prof[i])
		if dn:
			t = prof[i] - prof[maxi(i - 1, 0)]
		elif dp:
			t = prof[mini(i + 1, cnt - 1)] - prof[i]
		else:
			t = prof[mini(i + 1, cnt - 1)] - prof[maxi(i - 1, 0)]
		pn.append(Vector2(t.y, -t.x).normalized())
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var UV := PackedVector2Array()
	var I := PackedInt32Array()
	for j in seg + 1:
		var a := TAU * j / seg
		var ca := cos(a)
		var sa := sin(a)
		for i in cnt:
			V.append(Vector3(prof[i].x * ca, prof[i].y, prof[i].x * sa))
			N.append(Vector3(pn[i].x * ca, pn[i].y, pn[i].x * sa))
			UV.append(Vector2(float(j) / seg, float(i) / maxf(cnt - 1, 1)))
	for j in seg:
		for i in cnt - 1:
			_quad(I, j * cnt + i, (j + 1) * cnt + i, (j + 1) * cnt + i + 1, j * cnt + i + 1)
	_orient(V, N, I)
	return _build(V, N, I, UV)

## Rounded profile helper: a disc/cylinder of radius r, height h with round edges of radius e (for lathes).
static func pill_profile(r: float, h: float, e: float, steps := 8) -> PackedVector2Array:
	var p := PackedVector2Array()
	p.append(Vector2(0, -h * 0.5))
	for i in steps + 1:
		var a := -PI * 0.5 + PI * 0.5 * i / steps
		p.append(Vector2(r - e + cos(a) * e, -h * 0.5 + e + sin(a) * e))
	for i in steps + 1:
		var a := PI * 0.5 * i / steps
		p.append(Vector2(r - e + cos(a) * e, h * 0.5 - e + sin(a) * e))
	p.append(Vector2(0, h * 0.5))
	return p

# ------------------------------------------------------------------ tube along a path
static func tube_mesh(path: PackedVector3Array, radius: Variant, sides := 20) -> ArrayMesh:
	var cnt := path.size()
	var radii := PackedFloat32Array()
	for i in cnt:
		radii.append(radius if radius is float else (radius as PackedFloat32Array)[i])
	var T: Array[Vector3] = []
	for i in cnt:
		T.append((path[mini(i + 1, cnt - 1)] - path[maxi(i - 1, 0)]).normalized())
	var ref := Vector3.UP if absf(T[0].dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var nrm := T[0].cross(ref).normalized()
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	for i in cnt:
		if i > 0:
			nrm = (nrm - T[i] * nrm.dot(T[i])).normalized()
		var bin := T[i].cross(nrm)
		for s in sides + 1:
			var a := TAU * s / sides
			var d := nrm * cos(a) + bin * sin(a)
			V.append(path[i] + d * radii[i])
			N.append(d)
	for i in cnt - 1:
		for s in sides:
			var a := i * (sides + 1) + s
			_quad(I, a, a + 1, a + sides + 2, a + sides + 1)
	_orient(V, N, I)
	return _build(V, N, I)

static func arc_path(center: Vector3, r: float, a0: float, a1: float, steps := 24, plane := "xy") -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in steps + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / steps))
		if plane == "xy":
			p.append(center + Vector3(cos(a), sin(a), 0) * r)
		elif plane == "xz":
			p.append(center + Vector3(cos(a), 0, sin(a)) * r)
		else:
			p.append(center + Vector3(0, sin(a), cos(a)) * r)
	return p

## Helix (spring) along +Y.
static func helix_path(r: float, h: float, turns: float, steps := 160, base := Vector3.ZERO) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in steps + 1:
		var t := float(i) / steps
		var a := TAU * turns * t
		p.append(base + Vector3(cos(a) * r, t * h, sin(a) * r))
	return p

## Smooth path through control points (Catmull-Rom).
static func spline(pts: Array, steps := 10) -> PackedVector3Array:
	var out := PackedVector3Array()
	var n := pts.size()
	for i in n - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, n - 1)]
		for s in steps:
			var t := float(s) / steps
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t * t * t))
	out.append(pts[n - 1])
	return out

# ------------------------------------------------------------------ puffy 2D shapes
static func _hprof(d: float, rb: float, dome: float, L: float) -> Vector2:
	var t := clampf(d / rb, 0.0, 1.0)
	var s := 1.0 - t
	var z := rb * sqrt(maxf(1.0 - s * s, 0.0))
	var k := s / sqrt(maxf(1.0 - s * s, 0.0004))
	if dome > 0.0:
		var e := exp(-maxf(d, 0.0) / L)
		z += dome * (1.0 - e)
		k += dome / L * e
	return Vector2(z, k)

## Inflate closed contours (even-odd fill, Y up) into a pillow: round bevel of radius `bevel`,
## optional straight wall of total height `wall`, optional extra `dome` towards the middle.
static func puff_mesh(contours: Array, bevel := 0.1, wall := 0.0, dome := 0.0, res := 110) -> ArrayMesh:
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	var seg := PackedFloat32Array()
	for c in contours:
		var pc: PackedVector2Array = c
		for i in pc.size():
			var a := pc[i]
			var b := pc[(i + 1) % pc.size()]
			seg.append_array(PackedFloat32Array([a.x, a.y, b.x, b.y]))
			mn = mn.min(a)
			mx = mx.max(a)
	var ext := mx - mn
	var cell := maxf(ext.x, ext.y) / res
	var o := mn - Vector2(cell, cell) * 1.5
	var nx := int(ceil(ext.x / cell)) + 4
	var ny := int(ceil(ext.y / cell)) + 4
	var nseg := seg.size() / 4
	var D := PackedFloat32Array()
	D.resize(nx * ny)
	var G := PackedVector2Array()
	G.resize(nx * ny)
	for j in ny:
		var py := o.y + j * cell
		for i in nx:
			var px := o.x + i * cell
			var best := 1e30
			var bx := 0.0
			var by := 0.0
			var inside := false
			for s in nseg:
				var ax := seg[s * 4]
				var ay := seg[s * 4 + 1]
				var ex := seg[s * 4 + 2]
				var ey := seg[s * 4 + 3]
				if (ay > py) != (ey > py):
					if ax + (py - ay) * (ex - ax) / (ey - ay) > px:
						inside = not inside
				var dx := ex - ax
				var dy := ey - ay
				var l2 := dx * dx + dy * dy
				var t := 0.0
				if l2 > 0.0:
					t = clampf(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0)
				var qx := ax + t * dx - px
				var qy := ay + t * dy - py
				var d2 := qx * qx + qy * qy
				if d2 < best:
					best = d2
					bx = qx
					by = qy
			var dist := sqrt(best)
			var g := Vector2.ZERO
			if dist > 1e-9:
				g = Vector2(bx, by) / dist if inside else Vector2(-bx, -by) / dist
			D[j * nx + i] = dist if inside else -dist
			G[j * nx + i] = g
	var L := maxf(ext.x, ext.y) * 0.3
	var hw := wall * 0.5
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var UV := PackedVector2Array()
	var I := PackedInt32Array()
	var fi := PackedInt32Array()
	fi.resize(nx * ny)
	fi.fill(-1)
	var sz := maxf(ext.x, ext.y)
	for j in ny:
		for i in nx:
			var id := j * nx + i
			if D[id] <= 0.0:
				continue
			var p := o + Vector2(i, j) * cell
			var hk := _hprof(D[id], bevel, dome, L)
			var g := G[id]
			fi[id] = V.size()
			V.append(Vector3(p.x, p.y, hw + hk.x))
			N.append(Vector3(g.x * hk.y, g.y * hk.y, 1.0).normalized())
			UV.append((p - mn) / sz)
			V.append(Vector3(p.x, p.y, -hw - hk.x))
			N.append(Vector3(g.x * hk.y, g.y * hk.y, -1.0).normalized())
			UV.append((p - mn) / sz)
	var rim := {}
	for j in ny - 1:
		for i in nx - 1:
			var c := [j * nx + i, j * nx + i + 1, (j + 1) * nx + i + 1, (j + 1) * nx + i]
			var nin := 0
			for q in 4:
				if D[c[q]] > 0.0:
					nin += 1
			if nin == 0:
				continue
			var start := 0
			while D[c[start]] <= 0.0:
				start += 1
			var poly := PackedInt32Array()
			var isrim: Array[bool] = []
			for e in 4:
				var a: int = c[(start + e) % 4]
				var b: int = c[(start + e + 1) % 4]
				if D[a] > 0.0:
					poly.append(fi[a])
					isrim.append(false)
				if (D[a] > 0.0) != (D[b] > 0.0):
					var lo := mini(a, b)
					var key := lo * 2 + (1 if absi(a - b) == nx else 0)
					if not rim.has(key):
						var t := D[a] / (D[a] - D[b])
						var pa := o + Vector2(a % nx, a / nx) * cell
						var pb := o + Vector2(b % nx, b / nx) * cell
						var p := pa.lerp(pb, t)
						var g := G[a].lerp(G[b], t).normalized()
						rim[key] = V.size()
						V.append(Vector3(p.x, p.y, hw))
						N.append(Vector3(g.x, g.y, 0.0))
						UV.append((p - mn) / sz)
						V.append(Vector3(p.x, p.y, -hw))
						N.append(Vector3(g.x, g.y, 0.0))
						UV.append((p - mn) / sz)
					poly.append(rim[key])
					isrim.append(true)
			var m := poly.size()
			for k in range(1, m - 1):
				# polygon is CCW seen from +Z; Godot fronts are clockwise
				I.append_array(PackedInt32Array([poly[0], poly[k + 1], poly[k]]))
				I.append_array(PackedInt32Array([poly[0] + 1, poly[k] + 1, poly[k + 1] + 1]))
			if wall > 0.0:
				for k in m:
					var k2 := (k + 1) % m
					if isrim[k] and isrim[k2]:
						var a := poly[k]
						var b := poly[k2]
						var tri := PackedInt32Array([a, b, b + 1, a, b + 1, a + 1])
						var fn := (V[b] - V[a]).cross(V[b + 1] - V[a])
						if fn.dot(N[a] + N[b]) > 0.0:
							tri = PackedInt32Array([a, b + 1, b, a, a + 1, b + 1])
						I.append_array(tri)
	return _build(V, N, I, UV)

# ------------------------------------------------------------------ 2D shape helpers (Y up)
static func circle_pts(r: float, n := 72, c := Vector2.ZERO, a0 := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(c + Vector2.from_angle(a0 + TAU * i / n) * r)
	return p

static func ellipse_pts(rx: float, ry: float, n := 72, c := Vector2.ZERO) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		p.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return p

static func star_pts(points := 5, ro := 1.0, ri := 0.48, rot := 90.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := deg_to_rad(rot) + PI * i / points
		p.append(Vector2.from_angle(a) * (ro if i % 2 == 0 else ri))
	return p

static func heart_pts(n := 120) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var t := TAU * i / n
		var x := 16.0 * pow(sin(t), 3)
		var y := 13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t)
		p.append(Vector2(x, y + 2.0) / 17.0)
	return p

static func rect_pts(w: float, h: float, c := Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(-w, -h) * 0.5, c + Vector2(w, -h) * 0.5, c + Vector2(w, h) * 0.5, c + Vector2(-w, h) * 0.5])

static func xform(pts: PackedVector2Array, s := Vector2.ONE, rot := 0.0, off := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in pts:
		out.append((q * s).rotated(deg_to_rad(rot)) + off)
	return out

static func reverse(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	out.reverse()
	return out

## Round every corner of a polygon with radius r.
static func fillet(pts: PackedVector2Array, r: float, steps := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	for i in n:
		var p := pts[i]
		var a := pts[(i - 1 + n) % n]
		var b := pts[(i + 1) % n]
		var u := (p - a).normalized()
		var v := (b - p).normalized()
		var ang := acos(clampf(-u.dot(v), -1.0, 1.0))
		if ang > PI - 0.02 or ang < 0.02:
			out.append(p)
			continue
		var t := r / tan(ang * 0.5)
		t = minf(t, minf(p.distance_to(a), p.distance_to(b)) * 0.5)
		var rr := t * tan(ang * 0.5)
		var p1 := p - u * t
		var p2 := p + v * t
		var bis := (v - u).normalized()
		var c := p + bis * (rr / sin(ang * 0.5))
		var a1 := (p1 - c).angle()
		var da := wrapf((p2 - c).angle() - a1, -PI, PI)
		for s in steps + 1:
			out.append(c + Vector2.from_angle(a1 + da * s / steps) * rr)
	return out

## Polyline thickened into a closed outline (round caps), for strokes like checkmarks or arcs.
static func stroke_pts(line: PackedVector2Array, w: float, cap_steps := 10) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := line.size()
	for i in n:
		var t := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized()
		var nn := Vector2(-t.y, t.x)
		# miter scale
		var k := 1.0
		if i > 0 and i < n - 1:
			var t1 := (line[i] - line[i - 1]).normalized()
			var n1 := Vector2(-t1.y, t1.x)
			k = 1.0 / maxf(0.35, nn.dot(n1))
		left.append(line[i] + nn * w * 0.5 * k)
		right.append(line[i] - nn * w * 0.5 * k)
	var out := PackedVector2Array()
	out.append_array(left)
	var te := (line[n - 1] - line[n - 2]).normalized()
	var ae := Vector2(-te.y, te.x).angle()
	for s in range(1, cap_steps):
		out.append(line[n - 1] + Vector2.from_angle(ae - PI * s / cap_steps) * w * 0.5)
	right.reverse()
	out.append_array(right)
	var ts := (line[1] - line[0]).normalized()
	var as_ := Vector2(ts.y, -ts.x).angle()
	for s in range(1, cap_steps):
		out.append(line[0] + Vector2.from_angle(as_ - PI * s / cap_steps) * w * 0.5)
	return out

static func arc_line(c: Vector2, r: float, a0: float, a1: float, steps := 24) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in steps + 1:
		p.append(c + Vector2.from_angle(deg_to_rad(lerpf(a0, a1, float(i) / steps))) * r)
	return p

## Gear outline with rounded teeth.
static func gear_pts(teeth: int, ro: float, ri: float, duty := 0.5, steps := 6) -> PackedVector2Array:
	var p := PackedVector2Array()
	for t in teeth:
		var a0 := TAU * t / teeth
		var w := TAU / teeth
		p.append(Vector2.from_angle(a0) * ri)
		p.append(Vector2.from_angle(a0 + w * (0.5 - duty * 0.5) * 0.9) * ri)
		p.append(Vector2.from_angle(a0 + w * (0.5 - duty * 0.5)) * ro)
		p.append(Vector2.from_angle(a0 + w * (0.5 + duty * 0.5)) * ro)
		p.append(Vector2.from_angle(a0 + w * (0.5 + duty * 0.5) + w * 0.05) * ri)
	return fillet(p, (ro - ri) * 0.3, steps)

# ------------------------------------------------------------------ faceted gem
## Brilliant-cut gem with flat facets, table up (+Y). Diameter 1.
static func gem_mesh(sides := 8, table := 0.55, crown := 0.22, pavilion := 0.55) -> ArrayMesh:
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var I := PackedInt32Array()
	var girdle: Array[Vector3] = []
	var mid: Array[Vector3] = []
	var top: Array[Vector3] = []
	var gs := sides * 2
	for i in gs:
		var a := TAU * i / gs
		girdle.append(Vector3(cos(a) * 0.5, 0.0, sin(a) * 0.5))
	for i in sides:
		var a := TAU * (i + 0.5) / sides
		top.append(Vector3(cos(a) * 0.5 * table, crown, sin(a) * 0.5 * table))
		var a2 := TAU * i / sides
		mid.append(Vector3(cos(a2) * 0.5 * (table + 1.0) * 0.5 * 1.02, crown * 0.55, sin(a2) * 0.5 * (table + 1.0) * 0.5 * 1.02))
	var tip := Vector3(0, -pavilion, 0)
	var ctr := Vector3(0, crown * 0.2, 0)
	var tris: Array = []
	# table
	for i in sides:
		tris.append([Vector3(0, crown, 0), top[i], top[(i + 1) % sides]])
	# crown: star facets + kite facets
	for i in sides:
		var t0 := top[(i - 1 + sides) % sides]
		var t1 := top[i]
		var m := mid[i]
		tris.append([t0, t1, m])
		var g0 := girdle[(2 * i - 1 + gs) % gs]
		var g1 := girdle[2 * i]
		var g2 := girdle[(2 * i + 1) % gs]
		tris.append([t0, m, g0])
		tris.append([m, g0, g1])
		tris.append([t1, m, g2])
		tris.append([m, g1, g2])
	# small girdle band
	var band := 0.04
	for i in gs:
		var a := girdle[i]
		var b := girdle[(i + 1) % gs]
		var a2 := a - Vector3(0, band, 0)
		var b2 := b - Vector3(0, band, 0)
		tris.append([a, b, b2])
		tris.append([a, b2, a2])
	# pavilion
	for i in gs:
		var a := girdle[i] - Vector3(0, band, 0)
		var b := girdle[(i + 1) % gs] - Vector3(0, band, 0)
		var m := ((a + b) * 0.5).lerp(tip, 0.45)
		tris.append([a, b, m])
		tris.append([a, m, tip])
		tris.append([m, b, tip])
	for tr in tris:
		var a: Vector3 = tr[0]
		var b: Vector3 = tr[1]
		var c: Vector3 = tr[2]
		var fn := (b - a).cross(c - a).normalized()
		var cen := (a + b + c) / 3.0
		if fn.dot(cen - ctr) < 0.0:
			fn = -fn
		var base := V.size()
		V.append_array(PackedVector3Array([a, b, c]))
		N.append_array(PackedVector3Array([fn, fn, fn]))
		I.append_array(PackedInt32Array([base, base + 1, base + 2]))
	_orient(V, N, I)
	return _build(V, N, I)

# ------------------------------------------------------------------ font glyphs -> contours
static var _font: FontFile

static func font() -> FontFile:
	if _font == null:
		_font = FontFile.new()
		_font.load_dynamic_font(ProjectSettings.globalize_path("res://").path_join("../../game/assets/fonts/LilitaOne-Regular.ttf").simplify_path())
	return _font

## Glyph outline as contours (Y up, units = em/size scaled to `height` for cap height ~1).
static func glyph(ch: String, size := 256) -> Dictionary:
	var f := font()
	var ts := TextServerManager.get_primary_interface()
	var rid: RID = f.get_rids()[0]
	var gi := ts.font_get_glyph_index(rid, size, ch.unicode_at(0), 0)
	var data: Dictionary = ts.font_get_glyph_contours(rid, size, gi)
	var adv: Vector2 = ts.font_get_glyph_advance(rid, size, gi)
	var pts: PackedVector3Array = data.get("points", PackedVector3Array())
	var ends: PackedInt32Array = data.get("contours", PackedInt32Array())
	var out: Array = []
	var s0 := 0
	for e in ends:
		var raw: Array = []
		for i in range(s0, e + 1):
			raw.append(pts[i])
		s0 = e + 1
		out.append(_flatten(raw, size))
	return {"contours": out, "advance": adv.x / size}

static func _flatten(raw: Array, size: int) -> PackedVector2Array:
	# TrueType quadratic contour: tag 1 = on curve, 0 = conic control
	var n := raw.size()
	var pts: Array[Vector2] = []
	var on: Array[bool] = []
	for q in raw:
		var v: Vector3 = q
		pts.append(Vector2(v.x, -v.y) / size)
		on.append(int(v.z) & 1 == 1)
	# expand implied on-curve points
	var P: Array[Vector2] = []
	var O: Array[bool] = []
	for i in n:
		var j := (i + 1) % n
		P.append(pts[i])
		O.append(on[i])
		if not on[i] and not on[j]:
			P.append((pts[i] + pts[j]) * 0.5)
			O.append(true)
	var m := P.size()
	var first := O.find(true)
	var out := PackedVector2Array()
	var i := 0
	while i < m:
		var k := (first + i) % m
		var k1 := (k + 1) % m
		if O[k1]:
			out.append(P[k])
			i += 1
		else:
			var k2 := (k + 2) % m
			for s in 8:
				var t := s / 8.0
				out.append(P[k].lerp(P[k1], t).lerp(P[k1].lerp(P[k2], t), t))
			i += 2
	return out

# ------------------------------------------------------------------ patterned paint (follows curved surfaces)
const PATTERN_CODE := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform int mode = 0;
uniform vec3 col_a : source_color = vec3(1.0);
uniform vec3 col_b : source_color = vec3(1.0, 0.2, 0.4);
uniform vec3 col_c : source_color = vec3(1.0, 0.8, 0.2);
uniform vec3 dir = vec3(1.0, 0.0, 0.0);
uniform float freq = 4.0;
uniform float duty = 0.5;
uniform float offset = 0.0;
uniform float twist = 0.0;
uniform float rough = 0.3;
uniform float coat = 0.85;
uniform float metal = 0.0;
uniform vec2 ec = vec2(0.0);
uniform float er = 0.25;
uniform float zmin = 0.0;
uniform float star_metal = 0.9;
varying vec3 op;
void vertex() { op = VERTEX; }
float sd_star(vec2 p, float r, float rf) {
	const vec2 k1 = vec2(0.809016994375, -0.587785252292);
	const vec2 k2 = vec2(-k1.x, k1.y);
	p.x = abs(p.x);
	p -= 2.0 * max(dot(k1, p), 0.0) * k1;
	p -= 2.0 * max(dot(k2, p), 0.0) * k2;
	p.x = abs(p.x);
	p.y -= r;
	vec2 ba = rf * vec2(-k1.y, k1.x) - vec2(0, 1);
	float h = clamp(dot(p, ba) / dot(ba, ba), 0.0, r);
	return length(p - ba * h) * sign(p.y * ba.x - p.x * ba.y);
}
void fragment() {
	vec3 col = col_a;
	float kb = 0.0;
	float kc = 0.0;
	if (mode == 0) {
		float s = abs(fract(dot(op, dir) * freq + offset) - 0.5) * 2.0;
		float w = fwidth(s) + 0.002;
		kb = smoothstep(duty - w, duty + w, s);
	} else if (mode == 1) {
		float a = atan(op.y, op.x) / 6.2831853;
		float s = abs(fract(a * freq + length(op.xy) * twist + offset) - 0.5) * 2.0;
		float w = fwidth(s) + 0.002;
		kb = smoothstep(duty - w, duty + w, s);
	} else if (mode == 2) {
		float x = offset - dot(op, dir);
		float w = fwidth(x) + 0.0005;
		kb = smoothstep(-w, w, x);
	} else if (mode == 3) {
		float s = abs(fract(length(op.xy) * freq + offset) - 0.5) * 2.0;
		float w = fwidth(s) + 0.002;
		kb = smoothstep(duty - w, duty + w, s);
	} else if (mode == 4) {
		// emblem on the +Z side: disc col_b with a star col_c; plus an optional stripe band (dir.y = band centre, dir.z = half height)
		float side = smoothstep(zmin - 0.02, zmin + 0.02, op.z);
		vec2 q = op.xy - ec;
		float dc = length(q) - er;
		float wc = fwidth(dc) + 0.001;
		kb = (1.0 - smoothstep(-wc, wc, dc)) * side;
		float ds = sd_star(q, er * 0.72, 0.45);
		kc = (1.0 - smoothstep(-wc, wc, ds)) * side;
		if (dir.z > 0.0) {
			float db = abs(op.y - dir.y) - dir.z;
			float wb = fwidth(db) + 0.001;
			float band = (1.0 - smoothstep(-wb, wb, db)) * side * smoothstep(er + 0.02, er + 0.06, abs(q.x)) * step(0.0, freq);
			kb = max(kb, band);
		}
	}
	col = mix(col_a, col_b, kb);
	col = mix(col, col_c, kc);
	ALBEDO = col;
	ROUGHNESS = mix(rough, 0.22, kc);
	METALLIC = mix(metal, star_metal, kc);
	SPECULAR = 0.55;
	CLEARCOAT = coat;
	CLEARCOAT_ROUGHNESS = 0.1;
	RIM = 0.3;
	RIM_TINT = 0.7;
}
"""

static func pattern(mode: int, a: Color, b: Color, p := {}) -> ShaderMaterial:
	if not _cache.has("pattern"):
		var s := Shader.new()
		s.code = PATTERN_CODE
		_cache["pattern"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["pattern"]
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("col_a", a)
	m.set_shader_parameter("col_b", b)
	for k in p:
		m.set_shader_parameter(k, p[k])
	return m

## Thin additive-looking light beam (thrusters, flames): unshaded, fades along -Y of the mesh.
const BEAM_CODE := """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
uniform vec3 col : source_color = vec3(0.3, 0.9, 1.0);
uniform float strength = 1.5;
uniform float y0 = 0.5;
uniform float y1 = -0.5;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float t = clamp((op.y - y1) / (y0 - y1), 0.0, 1.0);
	float ndv = abs(dot(NORMAL, VIEW));
	float a = pow(t, 1.6) * pow(ndv, 1.2) * 0.85;
	ALBEDO = col * strength + vec3(0.6) * pow(t, 6.0);
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

static func beam(c: Color, strength := 1.5, y0 := 0.5, y1 := -0.5) -> ShaderMaterial:
	if not _cache.has("beam"):
		var s := Shader.new()
		s.code = BEAM_CODE
		_cache["beam"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["beam"]
	m.set_shader_parameter("col", c)
	m.set_shader_parameter("strength", strength)
	m.set_shader_parameter("y0", y0)
	m.set_shader_parameter("y1", y1)
	m.set_meta("glass", true)
	return m

## Obsidian with glowing lava cracks (magma horns).
const LAVA_CODE := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform vec3 rock : source_color = vec3(0.08, 0.04, 0.12);
uniform vec3 hot : source_color = vec3(1.0, 0.45, 0.1);
uniform float scale = 9.0;
uniform float glow_only = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
float crack(vec3 p) {
	float a = sin(p.y * scale + sin(p.x * scale * 1.3) * 1.6 + sin(p.z * scale * 0.9) * 1.2);
	float b = sin(p.x * scale * 0.8 - p.y * scale * 0.6 + sin(p.z * scale * 1.7) * 1.4);
	return min(abs(a), abs(b));
}
void fragment() {
	float c = crack(op);
	float line = 1.0 - smoothstep(0.06, 0.16, c);
	float near = 1.0 - smoothstep(0.1, 0.5, c);
	if (glow_only > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = hot * line * 2.0;
	} else {
		ALBEDO = mix(rock, hot * 0.6, line * 0.6);
		ROUGHNESS = 0.18;
		SPECULAR = 0.6;
		CLEARCOAT = 1.0;
		CLEARCOAT_ROUGHNESS = 0.08;
		RIM = 0.3;
		RIM_TINT = 0.5;
		EMISSION = hot * (line * 2.6 + near * 0.25);
	}
}
"""

static func lava(rock := Color(0.08, 0.04, 0.12), hot := Color(1.0, 0.45, 0.1), sc := 9.0) -> ShaderMaterial:
	if not _cache.has("lava"):
		var s := Shader.new()
		s.code = LAVA_CODE
		_cache["lava"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["lava"]
	m.set_shader_parameter("rock", rock)
	m.set_shader_parameter("hot", hot)
	m.set_shader_parameter("scale", sc)
	m.set_meta("glowpass", true)
	return m

## Cosmic gradient ring (nebula halo): colour runs around the ring, sparkles on top.
const NEBULA_CODE := """
shader_type spatial;
render_mode specular_schlick_ggx;
uniform float glow_only = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
void fragment() {
	float a = atan(op.z, op.x) / 6.2831853 + 0.5;
	vec3 c1 = vec3(1.0, 0.25, 0.64);
	vec3 c2 = vec3(0.25, 0.88, 1.0);
	vec3 c3 = vec3(0.45, 0.2, 0.95);
	float t = fract(a * 2.0);
	vec3 col = t < 0.33 ? mix(c1, c2, t / 0.33) : (t < 0.66 ? mix(c2, c3, (t - 0.33) / 0.33) : mix(c3, c1, (t - 0.66) / 0.34));
	float sp = pow(max(0.0, sin(a * 140.0) * sin(op.y * 60.0 + a * 40.0)), 18.0);
	if (glow_only > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = col * 1.2 + vec3(sp);
	} else {
		ALBEDO = col * 0.6;
		ROUGHNESS = 0.15;
		CLEARCOAT = 1.0;
		EMISSION = col * 1.1 + vec3(sp * 2.0);
	}
}
"""

static func nebula() -> ShaderMaterial:
	if not _cache.has("nebula"):
		var s := Shader.new()
		s.code = NEBULA_CODE
		_cache["nebula"] = s
	var m := ShaderMaterial.new()
	m.shader = _cache["nebula"]
	m.set_meta("glowpass", true)
	return m

## Clear ice: jelly-like translucency in icy colours.
static func ice(c := Color(0.72, 0.94, 1.0)) -> ShaderMaterial:
	return jelly(c, 0.55, Color(0.25, 0.55, 0.9))
