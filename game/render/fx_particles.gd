## One batched particle layer drawn with a MultiMesh (single draw call). The arrays are
## members of this node so element writes stay in place (no copy-on-write).
class_name FxParticles
extends MultiMeshInstance2D

const GROUND := 1590.0
const STRIDE := 12

var max_n := 300
var floor_hit := false
var aspect := 1.0
var px := PackedFloat32Array()
var py := PackedFloat32Array()
var vx := PackedFloat32Array()
var vy := PackedFloat32Array()
var life := PackedFloat32Array()
var max_life := PackedFloat32Array()
var size := PackedFloat32Array()
var rot := PackedFloat32Array()
var spin := PackedFloat32Array()
var grav := PackedFloat32Array()
var drag := PackedFloat32Array()
var stretch := PackedFloat32Array()
var col := PackedColorArray()
var buf := PackedFloat32Array()
var n := 0

func setup(tex: Texture2D, additive: bool, count: int) -> void:
	max_n = count
	texture = tex
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	mm.mesh = q
	mm.instance_count = max_n
	mm.visible_instance_count = 0
	multimesh = mm
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	px.resize(max_n)
	py.resize(max_n)
	vx.resize(max_n)
	vy.resize(max_n)
	life.resize(max_n)
	max_life.resize(max_n)
	size.resize(max_n)
	rot.resize(max_n)
	spin.resize(max_n)
	grav.resize(max_n)
	drag.resize(max_n)
	stretch.resize(max_n)
	col.resize(max_n)
	buf.resize(max_n * STRIDE)

func spawn(x: float, y: float, vxv: float, vyv: float, lf: float, sz: float, c: Color, g: float, dr: float = 0.0, sp: float = 0.0, st: float = 0.0) -> void:
	if n >= max_n:
		return
	var i := n
	n += 1
	px[i] = x
	py[i] = y
	vx[i] = vxv
	vy[i] = vyv
	life[i] = lf
	max_life[i] = lf
	size[i] = sz
	rot[i] = randf() * TAU
	spin[i] = sp
	grav[i] = g
	drag[i] = dr
	stretch[i] = st
	col[i] = c

func clear() -> void:
	n = 0
	multimesh.visible_instance_count = 0

func step(dt: float) -> void:
	var i := 0
	while i < n:
		life[i] -= dt
		if life[i] <= 0.0:
			_kill(i)
			continue
		var dr := drag[i]
		if dr > 0.0:
			var f := 1.0 / (1.0 + dr * dt)
			vx[i] *= f
			vy[i] *= f
		vy[i] += grav[i] * dt
		px[i] += vx[i] * dt
		py[i] += vy[i] * dt
		rot[i] += spin[i] * dt
		if floor_hit and stretch[i] > 0.0 and py[i] > GROUND + 4.0:
			py[i] = GROUND + 4.0
			vy[i] = 0.0
			vx[i] *= 0.5
		i += 1
	for k in n:
		var t := life[k] / max_life[k]
		var st := stretch[k]
		var s := size[k] * (0.35 + 0.65 * t) if st >= 0.0 else size[k]
		var sx := s * aspect
		var sy := s
		var ang := rot[k]
		if st > 0.0:
			var spd := sqrt(vx[k] * vx[k] + vy[k] * vy[k])
			sx = s * (1.0 + spd * st * 0.5)
			ang = atan2(vy[k], vx[k])
		elif st < 0.0:
			sy = s * 0.55 * absf(cos(rot[k] * 2.0)) + s * 0.1
		var c := cos(ang)
		var sn := sin(ang)
		var o := k * STRIDE
		buf[o] = c * sx
		buf[o + 1] = -sn * sy
		buf[o + 2] = 0.0
		buf[o + 3] = px[k]
		buf[o + 4] = sn * sx
		buf[o + 5] = c * sy
		buf[o + 6] = 0.0
		buf[o + 7] = py[k]
		var cc := col[k]
		buf[o + 8] = cc.r
		buf[o + 9] = cc.g
		buf[o + 10] = cc.b
		buf[o + 11] = cc.a * clampf(t * 2.5, 0.0, 1.0)
	multimesh.visible_instance_count = n
	if n > 0:
		multimesh.buffer = buf

func _kill(i: int) -> void:
	var last := n - 1
	px[i] = px[last]
	py[i] = py[last]
	vx[i] = vx[last]
	vy[i] = vy[last]
	life[i] = life[last]
	max_life[i] = max_life[last]
	size[i] = size[last]
	rot[i] = rot[last]
	spin[i] = spin[last]
	grav[i] = grav[last]
	drag[i] = drag[last]
	stretch[i] = stretch[last]
	col[i] = col[last]
	n -= 1
