## Zippy's rover: body, wheels, cannon, cockpit dome, muzzle flash, recoil, shield bubble,
## hit blink and dash afterimages. Uses art-studio sprites when present (manifest anchors),
## otherwise a crisp vector rover drawn in code.
class_name RoverNode
extends Node2D

const GROUND := 1590.0
const GLOW := preload("res://assets/tex/glow.png")

var rover_id := "classic_zip"
var cannon_id := "blaster"
var vel := 0.0
var firing := false
var invuln := 0.0
var shield := false
var dashing := false
var fever := false
var _wheel_a := 0.0
var _recoil := 0.0
var _recoil_v := 0.0
var _flash := 0.0
var _flash_rot := 0.0
var _heat := 0.0        # 0..1, builds up while firing; the barrel glows warm
var _dip := 0.0         # body dips a little on every shot
var _bob := 0.0
var _tilt := 0.0
var _t := 0.0
var _body_tex: Texture2D
var _wheel_tex: Texture2D
var _cannon_tex: Texture2D
var _info := {}
var _cinfo := {}
var _trail := []
var hidden_cannon := false
## Super charged: a warm aura pulses around the cannon (matches the HUD button).
var super_ready := false
var _flash_col := Color(1.0, 0.92, 0.55)
var _flash_size := 1.0

## Muzzle flash tint and size per cannon.
const FLASH := {
	"gatling": ["#FFB347", 0.7], "tesla_coil": ["#9FE8FF", 1.1], "plasma_orb": ["#C79BFF", 1.35],
	"frost_shard": ["#BFF6FF", 0.95], "pulse_laser": ["#8FFFE8", 0.8], "rocket_pod": ["#FF9A5A", 1.1],
}

const BODY_W := 210.0

const PALETTES := {
	"classic_zip": ["#7A4DFF", "#4E25C8", "#FF3FA4"],
	"monster_wheels": ["#FF7A3D", "#C2400F", "#FFD84D"],
	"hover_tank": ["#3FC8FF", "#1C78C8", "#7CFFB2"],
	"candy_cart": ["#FF7AC6", "#D0338A", "#FFF27A"],
	"steam_crawler": ["#C89A5A", "#7E5A2E", "#3FE0FF"],
	"star_shuttle": ["#F2F4FF", "#9AA6D6", "#FF3FA4"],
	"moon_buggy": ["#F2F4FF", "#FF8A2B", "#3FE0FF"],
	"tread_tank": ["#3FB984", "#2E8F67", "#FFC93C"],
	"blaze_rig": ["#E83B3B", "#A81F1F", "#FFFFFF"],
	"jet_bike": ["#FF3FA4", "#5B23B5", "#3FE0FF"],
}

func setup(rover: String, cannon: String) -> void:
	rover_id = rover
	cannon_id = cannon
	var bp := "res://assets/sprites/rovers/%s_body.png" % rover
	if ResourceLoader.exists(bp):
		_body_tex = load(bp)
		_info = Accessory._info("rovers/%s_body" % rover)
		# wheels or hover thrusters, as the art manifest says
		var wp := "res://assets/sprites/" + str(_info.get("wheel_sprite", "rovers/%s_wheel.png" % rover))
		_wheel_tex = load(wp) if ResourceLoader.exists(wp) else null
	if FLASH.has(cannon):
		_flash_col = Color(FLASH[cannon][0])
		_flash_size = float(FLASH[cannon][1])
	elif Weapons.has(cannon):
		var look: String = str(Weapons.spec(cannon)["look"])
		_flash_col = Color(BattleView.LOOKS.get(look, ["#FFF0A0"])[0]).lerp(Color.WHITE, 0.35)
		_flash_size = 1.0
	var cp := "res://assets/sprites/cannons/%s.png" % cannon
	if ResourceLoader.exists(cp):
		_cannon_tex = load(cp)
		_cinfo = Accessory._info("cannons/" + cannon)

func muzzle_offset() -> Vector2:
	return Vector2(0, -190 + _recoil)

func shot() -> void:
	# springy kick: the barrel snaps back, overshoots a little, then settles
	_recoil = 15.0
	_recoil_v = 0.0
	_flash = 1.0
	_flash_rot = randf() * TAU
	_heat = minf(_heat + 0.035, 1.0)
	_dip = 3.5

func _process(delta: float) -> void:
	_t += delta
	_wheel_a += vel * delta / 34.0
	_recoil_v += (-_recoil * 900.0 - _recoil_v * 32.0) * delta
	_recoil += _recoil_v * delta
	_flash = max(_flash - delta * 12.0, 0.0)
	_heat = max(_heat - delta * (0.18 if firing else 0.55), 0.0)
	_dip = move_toward(_dip, 0.0, delta * 40.0)
	_bob = sin(_t * 9.0) * (2.0 if absf(vel) > 50.0 else 0.6)
	_tilt = lerpf(_tilt, clampf(-vel / 9000.0, -0.08, 0.08), clampf(delta * 10.0, 0.0, 1.0))
	invuln = max(invuln - delta, 0.0)
	if dashing or absf(vel) > 1800.0:
		_trail.push_front([position.x, 0.5])
	for tr in _trail:
		tr[1] -= delta * 2.5
	while not _trail.is_empty() and _trail.back()[1] <= 0.0:
		_trail.pop_back()
	queue_redraw()

func _draw() -> void:
	var blink := invuln > 0.0 and int(invuln * 14.0) % 2 == 0
	var pal: Array = PALETTES.get(rover_id, PALETTES["classic_zip"])
	# dash afterimages
	for tr in _trail:
		var dx: float = tr[0] - position.x
		draw_set_transform(Vector2(dx, 0))
		draw_circle(Vector2(0, -70), 70, Color(0.6, 0.9, 1.0, tr[1] * 0.35))
		draw_set_transform(Vector2.ZERO)
	# ground shadow
	draw_set_transform(Vector2(0, 2), 0, Vector2(1, 0.18))
	draw_circle(Vector2.ZERO, 120, Color(0, 0, 0, 0.28))
	draw_set_transform(Vector2(0, _bob + _dip), _tilt)
	if super_ready:
		var sp := 0.5 + 0.5 * sin(_t * 7.0)
		draw_texture_rect(GLOW, Rect2(Vector2(-170, -360), Vector2(340, 340)), false, Color(1.0, 0.78, 0.25, 0.32 + 0.22 * sp))
		draw_texture_rect(GLOW, Rect2(Vector2(-110, -150), Vector2(220, 120)), false, Color(1.0, 0.85, 0.4, 0.25 + 0.15 * sp))
	var mod := Color(1, 0.55, 0.6) if blink else Color.WHITE
	if _body_tex:
		_draw_sprite_rover(mod)
	else:
		if not hidden_cannon:
			_draw_cannon(pal, mod)
		_draw_vector_body(pal, mod)
	draw_set_transform(Vector2.ZERO)
	# shield bubble
	if shield:
		var pulse := 0.85 + 0.15 * sin(_t * 6.0)
		draw_circle(Vector2(0, -80), 150 * pulse, Color(0.4, 0.9, 1.0, 0.12))
		draw_arc(Vector2(0, -80), 150 * pulse, 0, TAU, 48, Color(0.6, 0.95, 1.0, 0.8), 5, true)
		draw_arc(Vector2(-40, -150), 50, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.6), 6, true)

## Sprite rover assembled from the art manifest: body -> cannon -> wheels. The rover origin
## is the ground point under the cannon mount, so bolts leave the barrel.
func _draw_sprite_rover(mod: Color) -> void:
	var tw := float(_body_tex.get_width())
	var th := float(_body_tex.get_height())
	var W := BODY_W * 1.12
	var s := W / tw
	var H := th * s
	var gy: float = float(_info.get("pivot", [0.5, 1.0])[1])
	var cm: Array = _info.get("cannon_mount", [0.5, 0.3])
	var body_pos := Vector2(-float(cm[0]) * W, -gy * H)
	draw_texture_rect(_body_tex, Rect2(body_pos, Vector2(W, H)), false, mod)
	if not hidden_cannon and _cannon_tex:
		var cscale: float = s * float(_info.get("cannon_scale", {}).get(cannon_id, 0.9))
		var csz := _cannon_tex.get_size() * cscale
		var cp: Array = _cinfo.get("pivot", [0.5, 0.95])
		var mount := Vector2(0, (float(cm[1]) - gy) * H + _recoil)
		var crect := Rect2(mount - Vector2(float(cp[0]) * csz.x, float(cp[1]) * csz.y), csz)
		draw_texture_rect(_cannon_tex, crect, false, mod)
		var mz: Array = _cinfo.get("muzzle", [0.5, 0.05])
		var m := mount + Vector2((float(mz[0]) - float(cp[0])) * csz.x, (float(mz[1]) - float(cp[1])) * csz.y)
		# barrel heat: a warm glow creeping down the barrel under sustained fire
		if _heat > 0.05:
			var hc := Color(1.0, 0.55, 0.15, 0.55 * _heat)
			draw_texture_rect(GLOW, Rect2(m + Vector2(-csz.x * 0.55, csz.y * 0.02), Vector2(csz.x * 1.1, csz.y * (0.25 + 0.35 * _heat))), false, hc)
			draw_texture_rect(GLOW, Rect2(m - Vector2(csz.x * 0.5, csz.x * 0.5), Vector2(csz.x, csz.x)), false, Color(1.0, 0.75, 0.3, 0.5 * _heat))
		_draw_cannon_life(m, mount, csz)
		if _flash > 0.0:
			_draw_muzzle_flash(m, _flash)
	if _wheel_tex:
		var wd0: float = float(_info.get("wheel_scale", 0.3)) * W
		var kind := str(_info.get("wheel_kind", "wheel"))
		var sizes: Array = _info.get("wheel_sizes", [])
		var wheels: Array = _info.get("wheels", [[0.25, 0.95], [0.75, 0.95]])
		for i in wheels.size():
			var w: Array = wheels[i]
			# vehicles with mixed wheel sizes (tractor, racer, hot rod) scale each wheel
			var wd: float = wd0 * (float(sizes[i]) if i < sizes.size() else 1.0)
			var c := body_pos + Vector2(float(w[0]) * W, float(w[1]) * H)
			if kind == "wheel":
				draw_set_transform(Vector2(0, _bob) + c.rotated(_tilt), _tilt + _wheel_a)
				draw_texture_rect(_wheel_tex, Rect2(Vector2(-wd, -wd) * 0.5, Vector2(wd, wd)), false, mod)
			elif kind == "foot":
				# skis glide flat; mech feet take turns stepping while the walker moves
				var lift := 0.0
				if rover_id == "mech_walker" and absf(vel) > 60.0:
					lift = maxf(sin(_t * 13.0 + float(i) * PI), 0.0) * 12.0
				draw_set_transform(Vector2(0, _bob - lift) + c.rotated(_tilt), _tilt)
				draw_texture_rect(_wheel_tex, Rect2(Vector2(-wd, -wd) * 0.5, Vector2(wd, wd)), false, mod)
			else:
				var g := 0.75 + 0.25 * sin(_t * 18.0)
				draw_set_transform(Vector2(0, _bob) + c.rotated(_tilt), _tilt)
				draw_texture_rect(GLOW, Rect2(Vector2(-wd * 0.7, -wd * 0.1), Vector2(wd * 1.4, wd * 0.9)), false, Color(0.4, 0.9, 1.0, 0.6 * g))
				draw_texture_rect(_wheel_tex, Rect2(Vector2(-wd, -wd) * 0.5, Vector2(wd, wd)), false, mod)
		draw_set_transform(Vector2(0, _bob), _tilt)

func _draw_cannon(pal: Array, mod: Color) -> void:
	var base := Vector2(0, -118 + _recoil)
	if _cannon_tex:
		var h := 118.0
		var k := h / _cannon_tex.get_height()
		var size := _cannon_tex.get_size() * k
		draw_texture_rect(_cannon_tex, Rect2(base + Vector2(-size.x * 0.5, -size.y + 14), size), false, mod)
	else:
		var o := Color("#1A0F3C")
		var c1 := Color("#5A6488")
		var c2 := Color("#AEB8DA")
		match cannon_id:
			"twin_spread":
				for sd in [-1.0, 1.0]:
					var tip := base + Vector2(sd * 30, -96)
					draw_line(base + Vector2(sd * 10, 0), tip, o, 34, true)
					draw_line(base + Vector2(sd * 10, 0), tip, c2, 24, true)
			"pulse_laser":
				draw_rect(Rect2(base + Vector2(-26, -70), Vector2(52, 70)), o)
				draw_rect(Rect2(base + Vector2(-21, -66), Vector2(42, 64)), c1)
				var g := 0.6 + 0.4 * sin(_t * 10.0)
				draw_circle(base + Vector2(0, -84), 24, o)
				draw_circle(base + Vector2(0, -84), 19, Color(0.4, 1.0, 0.9, g))
			"rocket_pod":
				draw_rect(Rect2(base + Vector2(-44, -80), Vector2(88, 80)), o)
				draw_rect(Rect2(base + Vector2(-39, -75), Vector2(78, 72)), Color("#E05A4A"))
				for ix in 2:
					for iy in 2:
						draw_circle(base + Vector2(-18 + ix * 36, -58 + iy * 34), 12, o)
			"ricochet":
				draw_rect(Rect2(base + Vector2(-34, -60), Vector2(68, 60)), o)
				draw_rect(Rect2(base + Vector2(-29, -56), Vector2(58, 54)), c1)
				draw_circle(base + Vector2(0, -78), 30, o)
				draw_circle(base + Vector2(0, -78), 25, Color("#FFC93C"))
				draw_circle(base + Vector2(0, -78), 9, o)
			_:
				var top := base + Vector2(0, -100)
				draw_line(base, top, o, 52, true)
				draw_line(base, top, c2, 42, true)
				draw_line(base + Vector2(-10, 0), top + Vector2(-10, 0), Color(1, 1, 1, 0.45), 8, true)
				for k in 3:
					var y := -24.0 - k * 26.0
					draw_rect(Rect2(base + Vector2(-23, y - 5), Vector2(46, 10)), Color("#3FE0FF") if not fever else Color.from_hsv(fmod(_t + k * 0.2, 1.0), 0.7, 1.0))
				draw_rect(Rect2(top + Vector2(-27, -4), Vector2(54, 16)), o)
				draw_rect(Rect2(top + Vector2(-23, -1), Vector2(46, 10)), c1)
	if _flash > 0.0:
		_draw_muzzle_flash(base + Vector2(0, -110), _flash)

func _draw_vector_body(pal: Array, mod: Color) -> void:
	var o := Color("#1A0F3C")
	var c_top := Color(pal[0]) * mod
	var c_bot := Color(pal[1]) * mod
	var acc := Color(pal[2])
	# chassis
	var w := BODY_W * 0.5
	var pts := PackedVector2Array()
	for i in 13:
		var a := PI + float(i) / 12.0 * PI
		pts.append(Vector2(cos(a) * w, -64 + sin(a) * 54))
	pts.append(Vector2(w, -40))
	pts.append(Vector2(w - 12, -22))
	pts.append(Vector2(-w + 12, -22))
	pts.append(Vector2(-w, -40))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, o, 12, true)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(c_top.lerp(c_bot, clampf((p.y + 118.0) / 96.0, 0.0, 1.0)))
	draw_polygon(pts, cols)
	# gloss band + stripe
	draw_arc(Vector2(0, -64), w * 0.82, PI * 1.12, PI * 1.5, 16, Color(1, 1, 1, 0.35), 10, true)
	draw_rect(Rect2(-w + 14, -50, BODY_W - 28, 10), acc)
	# cockpit dome with Zippy
	var dome := Vector2(-38, -112)
	draw_circle(dome, 40, o)
	draw_circle(dome, 35, Color(0.65, 0.9, 1.0, 0.35))
	draw_circle(dome + Vector2(0, 4), 24, Color("#E6E1FF"))
	draw_circle(dome + Vector2(0, 4), 19, Color("#1E1440"))
	var eye := 0.0 if int(_t * 0.4) % 7 != 0 else 1.0
	for sd in [-1.0, 1.0]:
		draw_rect(Rect2(dome + Vector2(sd * 8 - 3, 0 - 5 + eye * 4), Vector2(6, 10 - eye * 8)), Color("#3FE0FF"))
	draw_arc(dome, 30, PI * 1.15, PI * 1.45, 8, Color(1, 1, 1, 0.75), 5, true)
	draw_line(dome + Vector2(10, -24), dome + Vector2(18, -48), o, 5, true)
	draw_circle(dome + Vector2(18, -50), 7, acc)
	# wheels
	for wx in [-w * 0.6, w * 0.6]:
		var c := Vector2(wx, -34)
		draw_circle(c, 38, o)
		draw_circle(c, 33, Color("#2A2244"))
		draw_circle(c, 18, Color("#FFC93C"))
		for k in 4:
			var a := _wheel_a + k * PI * 0.5
			draw_line(c, c + Vector2(cos(a), sin(a)) * 28, Color("#5A4E8A"), 6, true)
		draw_circle(c, 8, o)


## Small idle / firing effects that make each special cannon feel alive. m = muzzle, mount = cannon base.
func _draw_cannon_life(m: Vector2, mount: Vector2, csz: Vector2) -> void:
	match cannon_id:
		"gatling":
			# rotating barrel shine: bright bands sweep across the barrel cluster while firing
			if firing:
				var bw := csz.x * 0.34
				var top := m.y + csz.y * 0.04
				var h := (mount.y - csz.y * 0.42) - top
				for k in 3:
					var f := fmod(_t * 7.0 + float(k) / 3.0, 1.0)
					var x := m.x + (f - 0.5) * bw * 2.0
					var a := sin(f * PI) * 0.5
					draw_rect(Rect2(Vector2(x - 3.0, top), Vector2(6.0, h)), Color(1, 1, 1, a))
		"tesla_coil":
			# the orb crackles: a couple of tiny arcs flick around it
			var orb := m + Vector2(0, csz.y * 0.1)
			draw_texture_rect(GLOW, Rect2(orb - Vector2(46, 46), Vector2(92, 92)), false, Color(0.55, 0.9, 1.0, 0.45 + 0.25 * sin(_t * 9.0)))
			if int(_t * 20.0) % 3 != 0:
				var seed := int(_t * 20.0)
				for k in 2:
					var a0 := float((seed * 37 + k * 101) % 360) * PI / 180.0
					var p0 := orb + Vector2(cos(a0), sin(a0)) * 14.0
					var p1 := orb + Vector2(cos(a0 + 0.4), sin(a0 + 0.4)) * 30.0
					var p2 := orb + Vector2(cos(a0 - 0.2), sin(a0 - 0.2)) * 44.0
					draw_polyline(PackedVector2Array([p0, p1, p2]), Color(0.8, 0.97, 1.0, 0.9), 2.5, true)
		"plasma_orb":
			var g := 0.5 + 0.5 * sin(_t * 5.0)
			draw_texture_rect(GLOW, Rect2(m + Vector2(-60, -30), Vector2(120, 120)), false, Color(0.75, 0.5, 1.0, 0.35 + 0.3 * g))
		"frost_shard":
			var g2 := 0.5 + 0.5 * sin(_t * 3.0)
			draw_texture_rect(GLOW, Rect2(m + Vector2(-50, -20), Vector2(100, 110)), false, Color(0.7, 0.95, 1.0, 0.25 + 0.2 * g2))

## Star-shaped muzzle flash: soft glow, a rotating 4-point star, a hot white core and a short
## forward streak. Drawn in the rover's local space.
func _draw_muzzle_flash(m: Vector2, f: float) -> void:
	var warm := _flash_col
	var z := _flash_size
	draw_texture_rect(GLOW, Rect2(m - Vector2(85, 85) * f * z, Vector2(170, 170) * f * z), false, Color(warm.r, warm.g, warm.b, 0.85 * f))
	var pts := PackedVector2Array()
	var rr := 62.0 * (0.6 + 0.4 * f) * z
	for i in 8:
		var a := _flash_rot + i * PI / 4.0
		var rad := rr if i % 2 == 0 else rr * 0.22
		pts.append(m + Vector2(cos(a), sin(a)) * rad)
	draw_colored_polygon(pts, Color(1.0, 0.97, 0.8, 0.9 * f))
	draw_rect(Rect2(m + Vector2(-7, -95 * f), Vector2(14, 95 * f)), Color(1, 1, 1, 0.55 * f))
	draw_circle(m, 15.0 * f, Color(1, 1, 1, f))

