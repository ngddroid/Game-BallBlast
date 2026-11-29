## Sky light for the playground: soft sun rays fanning down from the backdrop's sun (top right) and a warm
## haze around it. Additive, a handful of polygons per frame, so it costs next to nothing on phones.
class_name Atmosphere
extends Node2D

const GLOW := preload("res://assets/tex/glow.png")
## Where the HD backdrops put their sun / moon, in world units.
const SUN := Vector2(1055.0, -140.0)

var _t := 0.0
var _col := Color(1.0, 0.95, 0.8)
var _alpha := 0.06
var _rays := 6

func setup(view_top: float, tod: int, night: bool, low: bool) -> void:
	if tod == 1:
		_col = Color(1.0, 0.72, 0.48)
		_alpha = 0.075
	if night:
		_col = Color(0.62, 0.76, 1.0)
		_alpha = 0.04
	if low:
		_rays = 3
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var clear := Color(_col.r, _col.g, _col.b, 0.0)
	for i in _rays:
		var a := deg_to_rad(104.0 + float(i) * 10.5 + sin(_t * 0.23 + float(i) * 1.7) * 2.5)
		var w := deg_to_rad(2.0 + 1.3 * (0.5 + 0.5 * sin(_t * 0.31 + float(i))))
		var k := 0.55 + 0.45 * sin(_t * 0.4 + float(i) * 2.1)
		var p1 := SUN + Vector2(cos(a - w), sin(a - w)) * 2600.0
		var p2 := SUN + Vector2(cos(a + w), sin(a + w)) * 2600.0
		draw_polygon(PackedVector2Array([SUN, p1, p2]), PackedColorArray([Color(_col.r, _col.g, _col.b, _alpha * k), clear, clear]))
	var h := 0.85 + 0.15 * sin(_t * 0.7)
	draw_texture_rect(GLOW, Rect2(SUN - Vector2(300, 300) * h, Vector2(600, 600) * h), false, Color(_col.r, _col.g, _col.b, _alpha * 2.0))


## Gentle darkening toward the screen edges: focuses the eye on the arena and helps the HUD read.
class Vignette extends Node2D:
	var view_top := 0.0
	func _draw() -> void:
		var vs := Game.view_size()
		var side := maxf(0.0, (vs.x - 1080.0) * 0.5)
		var x0 := -side - 4.0
		var x1 := 1080.0 + side + 4.0
		var y0 := view_top - 4.0
		var y1 := 1924.0
		var ix := (x1 - x0) * 0.17
		var iy := (y1 - y0) * 0.11
		var e := Color(0.03, 0.0, 0.09, 0.3)
		var eb := Color(0.03, 0.0, 0.09, 0.2)
		var c := Color(0.03, 0.0, 0.09, 0.0)
		var a := Vector2(x0, y0)
		var b := Vector2(x1, y0)
		var d := Vector2(x1, y1)
		var f := Vector2(x0, y1)
		var ia := Vector2(x0 + ix, y0 + iy)
		var ib := Vector2(x1 - ix, y0 + iy)
		var id := Vector2(x1 - ix, y1 - iy)
		var if_ := Vector2(x0 + ix, y1 - iy)
		draw_polygon(PackedVector2Array([a, b, ib, ia]), PackedColorArray([e, e, c, c]))
		draw_polygon(PackedVector2Array([b, d, id, ib]), PackedColorArray([e, eb, c, c]))
		draw_polygon(PackedVector2Array([d, f, if_, id]), PackedColorArray([eb, eb, c, c]))
		draw_polygon(PackedVector2Array([f, a, ia, if_]), PackedColorArray([eb, e, c, c]))
