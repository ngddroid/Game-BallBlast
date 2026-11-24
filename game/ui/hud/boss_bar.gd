## Boss health bar with name plate and shield indicator.
class_name BossBar
extends Control

var value := 1.0
var shield := false
var title := "BOSS"
var _shown := 1.0
var _lag := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_shown = lerpf(_shown, value, 0.25)
	_lag = move_toward(_lag, _shown, delta * 0.35) if _lag > _shown else _shown
	queue_redraw()

func _draw() -> void:
	var f := UIKit.font("display")
	var fs := 38
	var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string_outline(f, Vector2((size.x - tw) * 0.5, 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Color("#2B2340"))
	draw_string(f, Vector2((size.x - tw) * 0.5, 34), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FFC23D"))
	var r := Rect2(0, 48, size.x, 30)
	var b := StyleBoxFlat.new()
	b.set_corner_radius_all(15)
	b.bg_color = Color("#2B2340")
	draw_style_box(b, r.grow(5))
	b.bg_color = Color("#3A1F70")
	draw_style_box(b, r)
	b.bg_color = Color(1, 1, 1, 0.75)
	draw_style_box(b, Rect2(r.position, Vector2(r.size.x * _lag, r.size.y)))
	b.bg_color = Color("#7CB8FF") if shield else Color("#F0525D")
	draw_style_box(b, Rect2(r.position, Vector2(maxf(r.size.x * _shown, 0.0), r.size.y)))
