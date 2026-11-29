## Visual for one Gloob: jelly shader quad, HP number, accessories, squash/wobble/blink and
## mood animation. Positions are interpolated between simulation steps.
class_name GloobNode
extends Node2D

const SHADER := preload("res://render/shaders/gloob.gdshader")
const GLOW_TEX := preload("res://assets/tex/glow.png")
const WHITE := preload("res://assets/tex/white.png")
const EXT := 1.4

## [light, base, dark] per Gloob color index.
const COLORS := [
	["#FF9AD0", "#FF2E93", "#9A0752"], ["#9EEBFF", "#16B4FF", "#0656A0"], ["#C8FF7A", "#5ED11F", "#2A7408"],
	["#FFC27A", "#FF7A14", "#A63A00"], ["#D0B2FF", "#8A3DFF", "#40129E"], ["#FFF07A", "#FFC414", "#A87800"],
	["#FF9A9A", "#FF2E45", "#9E0A1A"], ["#8CFFE0", "#10D2A2", "#06705A"],
]
const BOSS_COLORS := [5, 3, 1, 4, 0, 2, 4, 6]

var id := 0
var blob = null          # BattleSim.Blob
var r := 50.0
var _body: Sprite2D
var _mat: ShaderMaterial
var _label: Label
var _acc: Node2D
var _prev := Vector2.ZERO
var _cur := Vector2.ZERO
var _trail_col := Color.WHITE
var _trail_drawn := false
var _squash := 0.0
var _squash_v := 0.0
var _wobble := 0.0
var _flash := 0.0
var _blink_t := 2.0
var _blink := 0.0
var _angry_t := 0.0
var _t := 0.0
var _last_hp := -1.0
var _label_pop := 0.0
var _spin := 0.0
var _plates: Array = []
var dead := false

## Shared per-frame inputs set by BattleView.
static var look_x_target := 540.0
static var glow_level := 0.0
static var boss_kind := 0

func setup(b) -> void:
	blob = b
	id = b.id
	r = b.r
	_cur = Vector2(b.x, b.y)
	_prev = _cur
	position = _cur
	_t = randf() * 10.0
	_blink_t = randf_range(1.0, 4.0)
	_body = Sprite2D.new()
	_body.texture = WHITE
	var s := (r * EXT * 2.0) / 64.0
	_body.scale = Vector2(s, s)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var ci: int = BOSS_COLORS[b.color % 8] if b.is_boss else b.color % 8
	var cs: Array = COLORS[ci]
	if b.type == "chromo":
		cs = ["#FFFFFF", "#C9D3E6", "#5E6A86"]
	elif b.type == "wisp":
		cs = ["#F0FBFF", "#B9E8FF", "#5A86B8"]
	elif b.type == "mendy":
		cs = COLORS[2]
	elif b.type == "frosty":
		cs = ["#F4FCFF", "#9FE2FF", "#3E86B8"]
	_trail_col = Color(cs[1])
	_mat.set_shader_parameter("col_light", Color(cs[0]))
	_mat.set_shader_parameter("col_base", Color(cs[1]))
	_mat.set_shader_parameter("col_dark", Color(cs[2]))
	_mat.set_shader_parameter("boss", 1.0 if b.is_boss else 0.0)
	_mat.set_shader_parameter("face", 0.0 if b.comet else 1.0)
	_mat.set_shader_parameter("glow", 0.6 if b.is_boss else 0.0)
	_body.material = _mat
	add_child(_body)
	_acc = Node2D.new()
	add_child(_acc)
	_build_accessories(b)
	if not b.comet and not b.is_boss:
		_label = Label.new()
		var fs := int(clampf(r * 0.74, 38.0, 128.0))
		_label.label_settings = UIKit.lsettings(fs, Color.WHITE, max(8, int(fs * 0.22)), Color(cs[2]).darkened(0.6))
		_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.size = Vector2(r * 2.6, fs * 1.4)
		_label.position = Vector2(-r * 1.3, r * 0.12 - fs * 0.7)
		_label.pivot_offset = _label.size * 0.5
		add_child(_label)
	# drop-in: pops out of the portal stretched tall, then settles with a jelly wobble
	scale = Vector2(0.12, 0.12)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(0.72, 1.32), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_wobble = 1.2
	_flash = 0.7

func _build_accessories(b) -> void:
	var gear := ""
	match b.type:
		"springo": gear = "coil"
		"dart": gear = "fins"
		"mendy": gear = "plus_badge"
		"fizz": gear = "fuse"
		"magno": gear = "horseshoe_hat"
		"frosty": gear = "ice_cap"
		"crowny": gear = "crown_small"
	if gear != "":
		_acc.add_child(Accessory.make(gear, r, false))
	if b.type == "guardo":
		for k in 2:
			var pl := Accessory.make("shield_plate", r, false)
			_acc.add_child(pl)
			_plates.append(pl)
	if b.is_boss:
		var parts := [["king_crown"], ["magma_horns"], ["frost_crown"], ["mecha_helmet"], ["twin_band_a"], ["hive_tiara", "hive_wings"], ["void_horns"], ["nebula_halo"]]
		var kind: int = boss_kind
		var list: Array = parts[clampi(kind, 0, 7)]
		if kind == 4 and b.color % 2 == 1:
			list = ["twin_band_b"]
		for n in list:
			_acc.add_child(Accessory.make(n, r, true))

## Called every frame; `alpha` interpolates between the last two sim steps.
func sync(alpha: float, delta: float, frozen: bool) -> void:
	var b = blob
	position = _prev.lerp(_cur, clampf(alpha, 0.0, 1.0))
	_t += delta
	# squash spring + speed stretch
	_squash_v += (-_squash * 180.0 - _squash_v * 14.0) * delta
	_squash += _squash_v * delta
	var stretch := clampf(absf(b.vy) / 7500.0, 0.0, 0.085) if not b.is_boss else 0.0
	var sx := 1.0 + _squash - stretch * 0.6
	var sy := 1.0 - _squash + stretch
	_mat.set_shader_parameter("squash", Vector2(sx, sy))
	_wobble = max(_wobble - delta * 1.6, 0.25)
	_mat.set_shader_parameter("wobble", _wobble)
	_mat.set_shader_parameter("wob_t", _t)
	_flash = max(_flash - delta * 7.0, 0.0)
	_mat.set_shader_parameter("flash", _flash)
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink = 1.0
		_blink_t = randf_range(1.8, 4.5)
	_blink = max(_blink - delta * 8.0, 0.0)
	_mat.set_shader_parameter("blink", 1.0 - absf(_blink * 2.0 - 1.0) if _blink > 0.0 else 0.0)
	_angry_t -= delta
	var hp_frac: float = b.hp / max(b.hp_max, 0.0001)
	var mood := 0.0
	if frozen:
		mood = 3.0
	elif _angry_t > 0.0:
		mood = 1.0
	elif hp_frac < 0.3:
		mood = 2.0
	_mat.set_shader_parameter("mood", mood)
	_mat.set_shader_parameter("frozen", 0.8 if frozen else (0.5 if b.chill_t > 0.0 else 0.0))
	_mat.set_shader_parameter("crack", 0.0)
	_mat.set_shader_parameter("shell", b.shell / max(b.shell_max, 0.001) if b.shell_max > 0.0 else 0.0)
	_mat.set_shader_parameter("ghost", 0.35 if b.phased else 1.0)
	_mat.set_shader_parameter("glow", (0.6 if b.is_boss else 0.0) + glow_level)
	var look_x := clampf((look_x_target - position.x) / 400.0, -1.0, 1.0)
	_mat.set_shader_parameter("look", Vector2(look_x, 0.6))
	if _label:
		var hp: float = max(b.hp, 0.0)
		if hp != _last_hp:
			_label.text = UIKit.num(hp)
			if _last_hp >= 0.0:
				_label_pop = 1.0
			_last_hp = hp
		_label_pop = max(_label_pop - delta * 6.0, 0.0)
		_label.scale = Vector2.ONE * (1.0 + _label_pop * 0.18)
		_label.rotation = -rotation
	for k in _plates.size():
		var a: float = b.phase_t * 1.6 + k * PI
		var pl: Accessory = _plates[k]
		if pl.get_child_count() > 0:
			pl.position = Vector2.ZERO
			pl.rotation = a + PI * 0.5
		else:
			pl.position = Vector2(cos(a), sin(a)) * (r + 16.0)
			pl.rotation = a + PI * 0.5
	var fast: bool = (not b.is_boss) and Vector2(b.vx, b.vy).length() > 1500.0
	if b.chute or fast or _trail_drawn:
		queue_redraw()
	modulate.a = 1.0

func step_to(x: float, y: float) -> void:
	_prev = _cur
	_cur = Vector2(x, y)

## The ball went through a portal edge: jump without smearing across the screen.
func snap() -> void:
	_prev = _cur
	position = _cur

func on_bounce(size: int) -> void:
	_squash_v += 7.0 - size * 0.6
	_wobble = 1.0

func on_hit() -> void:
	_flash = 0.85
	_angry_t = 0.6
	_wobble = min(_wobble + 0.25, 1.2)
	_squash_v -= 1.6

func _draw() -> void:
	_trail_drawn = false
	if blob and not blob.is_boss:
		# soft motion trail behind fast Gloobs (drawn under the body)
		var v := Vector2(blob.vx, blob.vy)
		var sp := v.length()
		if sp > 1500.0:
			_trail_drawn = true
			var dir := (-v / sp).rotated(-rotation)
			var k := clampf((sp - 1500.0) / 2500.0, 0.25, 1.0)
			for i in 3:
				var d := r * (0.55 + float(i) * 0.5)
				var rr := r * (1.15 - float(i) * 0.18)
				var c := Color(_trail_col.r, _trail_col.g, _trail_col.b, (0.34 - float(i) * 0.1) * k)
				draw_texture_rect(GLOW_TEX, Rect2(dir * d - Vector2(rr, rr), Vector2(rr, rr) * 2.0), false, c)
	if blob and blob.chute:
		# parachute canopy and strings
		var cy := -r - 80.0
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI + float(i) / 16.0 * PI
			pts.append(Vector2(cos(a) * 70.0, cy + sin(a) * 46.0))
		pts.append(Vector2(70, cy))
		draw_colored_polygon(pts, Color("#FFF3E6"))
		for i in 4:
			var x := -70.0 + i * 46.6
			draw_colored_polygon(PackedVector2Array([Vector2(x, cy), Vector2(x + 23, cy - 46 * sin(PI * (i * 46.6 + 23) / 140.0)), Vector2(x + 46, cy)]), Color("#FF5FAE") if i % 2 == 0 else Color("#3FE0FF"))
		for sx in [-60.0, -20.0, 20.0, 60.0]:
			draw_line(Vector2(sx, cy), Vector2(sx * 0.4, -r * 0.6), Color(1, 1, 1, 0.8), 2.0, true)
		draw_polyline(pts, Color("#1A0F3C"), 4.0, true)
