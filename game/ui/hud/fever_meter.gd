## Fever meter: fills as Gloobs pop; flashes rainbow during Fever.
class_name FeverMeter
extends Control

var value := 0.0
var active := false
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var r := Rect2(48, 8, size.x - 56, size.y - 16)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#2B2340")
	bg.set_corner_radius_all(16)
	draw_style_box(bg, r.grow(4))
	var fill := StyleBoxFlat.new()
	fill.set_corner_radius_all(14)
	fill.bg_color = Color.from_hsv(fmod(_t * 0.8, 1.0), 0.6, 1.0) if active else Color("#F27BAA")
	draw_style_box(fill, Rect2(r.position, Vector2(maxf(r.size.x * clampf(value, 0.0, 1.0), 20.0), r.size.y)))
	VectorIcons.draw_icon(self, "lightning", Rect2(0, 0, 48, 48), Color.WHITE)
	if active:
		var f := UIKit.font("display")
		draw_string_outline(f, Vector2(r.position.x + 20, r.end.y - 6), "FEVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, Color("#2B2340"))
		draw_string(f, Vector2(r.position.x + 20, r.end.y - 6), "FEVER", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
