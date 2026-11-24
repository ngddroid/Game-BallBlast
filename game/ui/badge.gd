## Red notification badge with a gentle pulse.
class_name Badge
extends Control

var text := "!"

static func make(t: String = "!") -> Badge:
	var b := Badge.new()
	b.text = t
	b.custom_minimum_size = Vector2(56, 56)
	b.size = Vector2(56, 56)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b

func _ready() -> void:
	pivot_offset = size * 0.5
	UIKit.pulse(self, 0.12, 0.9)

func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 28, Color("#2B2340"))
	draw_circle(c, 24, Color("#FF3B4E"))
	draw_circle(c + Vector2(-6, -8), 8, Color(1, 1, 1, 0.35))
	var f := UIKit.font("display")
	var fs := 34
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(f, c + Vector2(-w * 0.5, 12), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
