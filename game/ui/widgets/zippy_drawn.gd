## Vector Zippy (used until/unless the rendered mascot sprites exist).
class_name ZippyDrawn
extends Control

var mood := "happy"
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var s: float = min(size.x, size.y) / 260.0
	var c := size * 0.5 + Vector2(0, sin(_t * 3.0) * 6.0 * s)
	var o := Color("#2B2340")
	# body
	draw_circle(c + Vector2(0, 70) * s, 62 * s, o)
	draw_circle(c + Vector2(0, 70) * s, 56 * s, Color("#8E63C9"))
	# arms
	var up := mood == "cheer"
	for sd in [-1.0, 1.0]:
		var hand := c + Vector2(sd * 92, (-30.0 if up else 90.0) + sin(_t * 8.0 + sd) * (8.0 if up else 2.0)) * s
		draw_line(c + Vector2(sd * 50, 60) * s, hand, o, 22 * s, true)
		draw_line(c + Vector2(sd * 50, 60) * s, hand, Color("#AEB8DA"), 14 * s, true)
		draw_circle(hand, 15 * s, Color("#F27BAA"))
	# head
	draw_circle(c + Vector2(0, -30) * s, 92 * s, o)
	draw_circle(c + Vector2(0, -30) * s, 86 * s, Color("#EFE4CF"))
	var visor := Rect2(c + Vector2(-66, -78) * s, Vector2(132, 92) * s)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1E1440")
	sb.set_corner_radius_all(int(40 * s))
	draw_style_box(sb, visor)
	var eye := Color("#5BB4F5")
	match mood:
		"sad":
			for sd in [-1.0, 1.0]:
				draw_arc(c + Vector2(sd * 30, -26) * s, 14 * s, PI * 1.1, PI * 1.9, 10, eye, 7 * s, true)
		"wow":
			for sd in [-1.0, 1.0]:
				draw_circle(c + Vector2(sd * 30, -36) * s, 13 * s, eye)
			draw_circle(c + Vector2(0, -6) * s, 9 * s, eye)
		_:
			for sd in [-1.0, 1.0]:
				draw_arc(c + Vector2(sd * 30, -30) * s, 14 * s, PI * 1.05, PI * 1.95, 10, eye, 8 * s, true)
			draw_arc(c + Vector2(0, -16) * s, 18 * s, PI * 0.15, PI * 0.85, 10, eye, 6 * s, true)
	draw_arc(c + Vector2(-38, -60) * s, 26 * s, PI * 1.1, PI * 1.5, 8, Color(1, 1, 1, 0.5), 6 * s, true)
	# antenna
	draw_line(c + Vector2(0, -120) * s, c + Vector2(10, -160) * s, o, 8 * s, true)
	draw_circle(c + Vector2(10, -164) * s, 14 * s, Color("#FF6B5B"))
	draw_circle(c + Vector2(6, -168) * s, 5 * s, Color(1, 1, 1, 0.7))
