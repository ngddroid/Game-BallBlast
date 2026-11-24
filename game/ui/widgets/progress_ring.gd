## Big circular progress with percentage (lose screen).
class_name ProgressRing
extends Control

var value := 0.0
var _v := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := create_tween()
	t.tween_method(func(x): _v = x; queue_redraw(), 0.0, value, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _draw() -> void:
	var c := size * 0.5
	var r: float = min(size.x, size.y) * 0.4
	draw_circle(c, r + 22, Color("#2B2340"))
	draw_arc(c, r, 0, TAU, 64, Color("#3A2580"), 30, true)
	draw_arc(c, r, -PI * 0.5, -PI * 0.5 + TAU * _v, 64, Color("#F27BAA"), 30, true)
	var f := UIKit.font("display")
	var txt := "%d%%" % int(_v * 100.0)
	var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 72).x
	draw_string_outline(f, c + Vector2(-tw * 0.5, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, 12, Color("#2B2340"))
	draw_string(f, c + Vector2(-tw * 0.5, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 72, Color.WHITE)
	var s2 := "CLEARED"
	var tw2 := f.get_string_size(s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	draw_string(f, c + Vector2(-tw2 * 0.5, 62), s2, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("#C9C1F0"))
