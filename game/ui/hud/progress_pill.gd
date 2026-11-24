## Level title + progress bar with a little Gloob riding the fill edge.
class_name ProgressPill
extends Control

var value := 0.0
var _shown := 0.0
var title := "LEVEL 1"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_value(v: float, level: int, mode: String, wave: int) -> void:
	value = v
	match mode:
		"endless":
			title = "WAVE %d" % max(wave, 1)
		"daily":
			title = "DAILY"
		"bossrush":
			title = "BOSS RUSH"
		_:
			title = "LEVEL %d" % level
	_shown = lerpf(_shown, value, 0.15)
	queue_redraw()

func _draw() -> void:
	var f := UIKit.font("display")
	var w := size.x
	var fs := 44
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(f, Vector2((w - tw) * 0.5, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color("#2B2340"))
	draw_string(f, Vector2((w - tw) * 0.5, 40), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var bar := Rect2(10, 58, w - 20, 34)
	draw_style_box(_box(Color("#2B2340"), 17), bar.grow(5))
	draw_style_box(_box(Color(1, 1, 1, 0.92), 17), bar)
	var fw := maxf(bar.size.x * _shown, 34.0)
	var fill := Rect2(bar.position, Vector2(fw, bar.size.y))
	draw_style_box(_box(Color("#FFC23D"), 17), fill)
	draw_style_box(_box(Color(1, 1, 1, 0.3), 9), Rect2(fill.position + Vector2(8, 5), Vector2(maxf(fw - 16, 4), 9)))
	var c := Vector2(bar.position.x + fw, bar.get_center().y)
	draw_circle(c, 26, Color("#2B2340"))
	draw_circle(c, 22, Color("#FFC23D"))
	draw_circle(c + Vector2(-7, -4), 5, Color.WHITE)
	draw_circle(c + Vector2(7, -4), 5, Color.WHITE)
	draw_circle(c + Vector2(-6, -3), 2.5, Color("#2B2340"))
	draw_circle(c + Vector2(8, -3), 2.5, Color("#2B2340"))

func _box(c: Color, r: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	b.anti_aliasing = true
	return b
