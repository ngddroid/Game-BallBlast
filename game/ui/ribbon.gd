## Title ribbon (papercraft): a card-stock band with a lighter cut edge, dashed stitching, a soft lifted
## shadow and V-cut folded tails tucked behind it. Used on dialogs and screen headers.
class_name Ribbon
extends Control

var text := ""
var style := "pink"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5

func _draw() -> void:
	var s: Array = UIKit.STYLES.get(style, UIKit.STYLES["pink"])
	var hi := Color(s[0])
	var face := Color(s[1])
	var lip := Color(s[2])
	var shadow := Color(0.23, 0.13, 0.21, 0.28)
	var w := size.x
	var h := size.y * 0.62
	var y0 := (size.y - h) * 0.5
	var tail := 70.0
	# folded tails behind the band, with a V cut at the outer end
	for sd in [-1.0, 1.0]:
		var base := [Vector2(tail * 0.6 + 16, y0 + 20), Vector2(0, y0 + 20), Vector2(tail * 0.42, y0 + 20 + h * 0.5), Vector2(0, y0 + 20 + h), Vector2(tail * 0.6 + 16, y0 + 20 + h)]
		var sh := PackedVector2Array()
		var tp := PackedVector2Array()
		for p in base:
			var x: float = p.x if sd < 0.0 else w - p.x
			tp.append(Vector2(x, p.y))
			sh.append(Vector2(x + 3, p.y + 7))
		draw_colored_polygon(sh, shadow)
		draw_colored_polygon(tp, lip)
		# fold shading where the tail tucks under the band
		var fold := PackedVector2Array([tp[0], tp[4], Vector2(tp[4].x - sd * -18.0, tp[4].y - 6.0)])
		draw_colored_polygon(fold, lip.darkened(0.25))
	# band shadow + band
	var band := Rect2(tail * 0.6, y0, w - tail * 1.2, h)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(14)
	sb.bg_color = face
	sb.shadow_color = shadow
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 7)
	draw_style_box(sb, band)
	# lighter cut edge along the top and a darker lip along the bottom
	draw_rect(Rect2(band.position + Vector2(10, 0), Vector2(band.size.x - 20, 3)), hi)
	draw_rect(Rect2(band.position + Vector2(10, band.size.y - 6), Vector2(band.size.x - 20, 6)), lip)
	# dashed stitching
	var st := Color(1, 0.97, 0.92, 0.55)
	var x := band.position.x + 22.0
	while x < band.end.x - 30.0:
		draw_line(Vector2(x, band.position.y + 12), Vector2(x + 14, band.position.y + 12), st, 3.0, true)
		draw_line(Vector2(x, band.end.y - 16), Vector2(x + 14, band.end.y - 16), st, 3.0, true)
		x += 26.0
	var f := UIKit.font("display")
	var fs := int(clamp(h * 0.6, 30.0, 74.0))
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	while tw > band.size.x - 70.0 and fs > 28:
		fs -= 2
		tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2((w - tw) * 0.5, y0 + h * 0.5 + fs * 0.34)
	draw_string(f, p + Vector2(0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.23, 0.13, 0.21, 0.35))
	draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 12, Color(s[3]))
	draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FFF8EC"))
