## A hovering pet companion (sprite when rendered, vector fallback otherwise).
class_name PetNode
extends Node2D

var pet := "spark"
var _t := 0.0
var _tex: Texture2D

func _ready() -> void:
	var p := "res://assets/sprites/pets/%s.png" % pet
	if ResourceLoader.exists(p):
		_tex = load(p)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var bob := Vector2(0, sin(_t * 3.0) * 10.0)
	if _tex:
		var s: float = 130.0 / maxf(_tex.get_width(), _tex.get_height())
		var sz := _tex.get_size() * s
		draw_texture_rect(_tex, Rect2(bob - sz * 0.5, sz), false)
		return
	var o := Color("#1A0F3C")
	match pet:
		"spark":
			draw_texture_rect(BattleView.GLOW, Rect2(bob + Vector2(-20, 0) - Vector2(50, 50), Vector2(100, 100)), false, Color(1, 0.95, 0.4, 0.8))
			draw_circle(bob, 34, o)
			draw_circle(bob, 29, Color("#7A4DFF"))
			for sd in [-1.0, 1.0]:
				draw_circle(bob + Vector2(sd * 28, -26 + sin(_t * 30.0) * 4.0), 18, Color(0.8, 0.95, 1.0, 0.6))
			draw_circle(bob + Vector2(10, -4), 7, Color("#3FE0FF"))
		"orbi":
			draw_set_transform(bob, 0, Vector2(1, 0.4))
			draw_circle(Vector2.ZERO, 60, o)
			draw_circle(Vector2.ZERO, 54, Color("#C9D3E6"))
			draw_set_transform(Vector2.ZERO)
			draw_circle(bob + Vector2(0, -16), 28, Color(0.6, 0.9, 1.0, 0.7))
			for k in 3:
				draw_circle(bob + Vector2(-34 + k * 34, 6), 6, Color.from_hsv(fmod(_t + k * 0.3, 1.0), 0.6, 1.0))
		"buzz":
			draw_circle(bob, 36, o)
			draw_circle(bob, 31, Color("#FFC93C"))
			for k in 2:
				draw_rect(Rect2(bob + Vector2(-30, -8 + k * 16), Vector2(60, 7)), o)
			for sd in [-1.0, 1.0]:
				draw_circle(bob + Vector2(sd * 22, -34 + sin(_t * 30.0) * 4.0), 18, Color(0.85, 0.95, 1.0, 0.6))
		"shelly":
			draw_circle(bob + Vector2(0, 10), 44, o)
			draw_circle(bob + Vector2(0, 10), 38, Color("#4E9A48"))
			draw_circle(bob + Vector2(0, -4), 30, Color(0.6, 0.95, 1.0, 0.55))
			draw_circle(bob + Vector2(40, 18), 14, Color("#7FD83A"))
