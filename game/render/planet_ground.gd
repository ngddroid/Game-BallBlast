## Clean, crisp ground band the rover drives on: a bright lip at the ground line, the main
## surface with soft horizontal bands, and a few low details along the edge only.
class_name PlanetGround
extends Node2D

const GROUND := 1590.0
const BOTTOM := 2800.0
var planet := 0
var pal: Array = []
var tint := Color.WHITE

func _draw() -> void:
	var main := Color(pal[4]) * tint
	var lip := Color(pal[5]) * tint
	var stripe := Color(pal[6]) * tint
	main.a = 1.0
	lip.a = 1.0
	stripe.a = 1.0
	# surface with a vertical shade
	draw_polygon(PackedVector2Array([Vector2(-600, GROUND), Vector2(1680, GROUND), Vector2(1680, BOTTOM), Vector2(-600, BOTTOM)]),
		PackedColorArray([main.lightened(0.06), main.lightened(0.06), main.darkened(0.22), main.darkened(0.22)]))
	# soft horizontal bands (like mown turf / sand ripples / road lanes)
	for i in 6:
		var y := GROUND + 70.0 + i * 64.0
		draw_rect(Rect2(-600, y, 2280, 22), Color(stripe.r, stripe.g, stripe.b, 0.55))
	# top lip: bright rim with a thin shadow under it
	draw_rect(Rect2(-600, GROUND - 6, 2280, 22), lip)
	draw_rect(Rect2(-600, GROUND - 6, 2280, 6), lip.lightened(0.35))
	draw_rect(Rect2(-600, GROUND + 16, 2280, 8), Color(0, 0, 0, 0.12))
	# low edge details
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + planet
	match planet:
		0, 5:
			for i in 70:
				var x := -200.0 + i * 22.0 + rng.randf_range(-6, 6)
				var h := rng.randf_range(10, 22)
				draw_colored_polygon(PackedVector2Array([Vector2(x - 6, GROUND), Vector2(x, GROUND - h), Vector2(x + 6, GROUND)]), lip.lightened(0.1))
		2:
			for i in 9:
				var x := 60.0 + i * 120.0
				draw_polyline(PackedVector2Array([Vector2(x, GROUND + 20), Vector2(x + 18, GROUND + 70), Vector2(x - 8, GROUND + 130), Vector2(x + 22, GROUND + 210)]), Color(1.0, 0.5, 0.15, 0.75), 4, true)
		4:
			for i in 14:
				draw_rect(Rect2(i * 90.0, GROUND + 150, 50, 10), Color(1, 0.85, 0.3, 0.85))
		7:
			for i in 10:
				var x := i * 120.0
				draw_line(Vector2(x, GROUND + 18), Vector2(x + 50, GROUND + 300), Color(0.3, 0.9, 1.0, 0.3), 4, true)
		3:
			for i in 40:
				draw_circle(Vector2(rng.randf_range(-100, 1180), rng.randf_range(GROUND + 40, GROUND + 320)), rng.randf_range(2, 4), Color(1, 1, 1, 0.8))
