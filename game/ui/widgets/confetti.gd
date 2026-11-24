## Full-screen confetti burst for celebrations (UI layer).
class_name Confetti
extends Control

var _p := []
var _t := 0.0
const COLS := ["#FF6B5B", "#5BB4F5", "#FFC23D", "#4FB477", "#8E63C9", "#FFFFFF"]

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Game.view_size()
	for i in 90:
		var from_left := i % 2 == 0
		var a := randf_range(-1.35, -0.6) if from_left else randf_range(-2.55, -1.8)
		var sp := randf_range(900.0, 1800.0)
		_p.append([Vector2(0 if from_left else vs.x, vs.y * 0.62), Vector2(cos(a), sin(a)) * sp, randf() * TAU, randf_range(-10, 10), Color(COLS[i % COLS.size()]), randf_range(16, 26)])

func _process(delta: float) -> void:
	_t += delta
	for p in _p:
		p[1].y += 1500.0 * delta
		p[1] *= 1.0 - 1.4 * delta
		p[0] += p[1] * delta
		p[2] += p[3] * delta
	if _t > 3.5:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var a := clampf((3.5 - _t) / 0.8, 0.0, 1.0)
	for p in _p:
		draw_set_transform(p[0], p[2], Vector2(1.0, absf(cos(p[2] * 2.0)) * 0.8 + 0.2))
		var c: Color = p[4]
		c.a = a
		draw_rect(Rect2(-p[5] * 0.5, -p[5] * 0.3, p[5], p[5] * 0.6), c)
	draw_set_transform(Vector2.ZERO)
