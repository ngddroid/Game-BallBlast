## Vector fallback icons drawn with canvas primitives (used when no rendered PNG exists, and
## for small UI glyphs). All shapes have a dark outline for the sticker look.
class_name VectorIcons
extends RefCounted

const OUT := Color("#2B2340")

static func _circle(ci: CanvasItem, c: Vector2, r: float, fill: Color, outline := true) -> void:
	if outline:
		ci.draw_circle(c, r + r * 0.12, OUT)
	ci.draw_circle(c, r, fill)

static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline := true, w := 0.0) -> void:
	if outline:
		var ow: float = w if w > 0.0 else 4.0
		var closed := pts.duplicate()
		closed.append(pts[0])
		ci.draw_polyline(closed, OUT, ow * 2.0, true)
	ci.draw_colored_polygon(pts, fill)

static func star_points(c: Vector2, r_out: float, r_in: float, n: int = 5, rot: float = -PI / 2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n * 2:
		var r := r_out if i % 2 == 0 else r_in
		var a := rot + i * PI / n
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

static func draw_icon(ci: CanvasItem, name: String, rect: Rect2, tint: Color = Color.WHITE) -> void:
	var c := rect.get_center()
	var r: float = min(rect.size.x, rect.size.y) * 0.42
	var w: float = max(2.0, r * 0.12)
	match name:
		"coin":
			_circle(ci, c, r, Color("#C98F12") * tint)
			ci.draw_circle(c, r * 0.8, Color("#FFC23D") * tint)
			_poly(ci, star_points(c, r * 0.5, r * 0.22), Color("#FFF2A8") * tint, false)
		"gem":
			var pts := PackedVector2Array([c + Vector2(-r, -r * 0.3), c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r, -r * 0.3), c + Vector2(0, r)])
			_poly(ci, pts, Color("#FF6B5B") * tint, true, w)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.5, -r * 0.8), c + Vector2(r * 0.5, -r * 0.8), c + Vector2(r * 0.3, -r * 0.3), c + Vector2(-r * 0.3, -r * 0.3)]), Color("#FF9ED2") * tint)
		"star", "star_empty":
			var fill := Color("#FFC23D") if name == "star" else Color("#6E6890")
			_poly(ci, star_points(c, r, r * 0.48), fill * tint, true, w)
			if name == "star":
				ci.draw_colored_polygon(star_points(c + Vector2(0, -r * 0.08), r * 0.55, r * 0.26), Color("#FFE9A0") * tint)
		"heart":
			var pts := PackedVector2Array()
			for i in 40:
				var t := float(i) / 40.0 * TAU
				var x := 16.0 * pow(sin(t), 3)
				var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
				pts.append(c + Vector2(x, y) * r / 17.0)
			_poly(ci, pts, Color("#FF4D6D") * tint, true, w)
			ci.draw_circle(c + Vector2(-r * 0.4, -r * 0.35), r * 0.18, Color(1, 1, 1, 0.6))
		"lock":
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 24, OUT, w * 3.4, true)
			ci.draw_arc(c + Vector2(0, -r * 0.2), r * 0.45, PI, TAU, 24, Color("#C9C4E4") * tint, w * 1.8, true)
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.75, -r * 0.2), c + Vector2(r * 0.75, -r * 0.2), c + Vector2(r * 0.75, r * 0.9), c + Vector2(-r * 0.75, r * 0.9)]), Color("#FFC23D") * tint, true, w)
			ci.draw_circle(c + Vector2(0, r * 0.3), r * 0.15, OUT)
		"gear":
			var pts := PackedVector2Array()
			for i in 48:
				var a := float(i) / 48.0 * TAU
				var rr := r if (i / 3) % 2 == 0 else r * 0.78
				pts.append(c + Vector2(cos(a), sin(a)) * rr)
			_poly(ci, pts, Color("#D8D4F0") * tint, true, w)
			ci.draw_circle(c, r * 0.32, OUT)
			ci.draw_circle(c, r * 0.22, Color("#9A8E78") * tint)
		"pause":
			for sx in [-1.0, 1.0]:
				var rr := Rect2(c + Vector2(sx * r * 0.32 - r * 0.17, -r * 0.62), Vector2(r * 0.34, r * 1.24))
				ci.draw_rect(rr.grow(w), OUT)
				ci.draw_rect(rr, Color.WHITE * tint)
		"play":
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.6, -r * 0.8), c + Vector2(r * 0.9, 0), c + Vector2(-r * 0.6, r * 0.8)]), Color.WHITE * tint, true, w)
		"back_arrow":
			var pts := PackedVector2Array([c + Vector2(-r * 0.9, 0), c + Vector2(-r * 0.1, -r * 0.75), c + Vector2(-r * 0.1, -r * 0.3), c + Vector2(r * 0.85, -r * 0.3), c + Vector2(r * 0.85, r * 0.3), c + Vector2(-r * 0.1, r * 0.3), c + Vector2(-r * 0.1, r * 0.75)])
			_poly(ci, pts, Color.WHITE * tint, true, w)
		"close":
			for s in [1.0, -1.0]:
				ci.draw_line(c + Vector2(-r * 0.6, -r * 0.6 * s), c + Vector2(r * 0.6, r * 0.6 * s), OUT, w * 3.2, true)
			for s in [1.0, -1.0]:
				ci.draw_line(c + Vector2(-r * 0.6, -r * 0.6 * s), c + Vector2(r * 0.6, r * 0.6 * s), Color.WHITE * tint, w * 1.8, true)
		"check":
			var pts := PackedVector2Array([c + Vector2(-r * 0.75, 0), c + Vector2(-r * 0.2, r * 0.55), c + Vector2(r * 0.8, -r * 0.6)])
			ci.draw_polyline(pts, OUT, w * 3.4, true)
			ci.draw_polyline(pts, Color("#4FB477") * tint, w * 2.0, true)
		"plus":
			for v in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - v * r * 0.7, c + v * r * 0.7, OUT, w * 3.6, true)
			for v in [Vector2(1, 0), Vector2(0, 1)]:
				ci.draw_line(c - v * r * 0.7, c + v * r * 0.7, Color.WHITE * tint, w * 2.0, true)
		"music":
			ci.draw_line(c + Vector2(r * 0.35, r * 0.45), c + Vector2(r * 0.35, -r * 0.8), Color.WHITE * tint, w * 1.4, true)
			ci.draw_line(c + Vector2(r * 0.35, -r * 0.8), c + Vector2(r * 0.8, -r * 0.5), Color.WHITE * tint, w * 1.4, true)
			ci.draw_circle(c + Vector2(r * 0.05, r * 0.5), r * 0.33, Color.WHITE * tint)
		"sound":
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.8, -r * 0.3), c + Vector2(-r * 0.4, -r * 0.3), c + Vector2(0, -r * 0.75), c + Vector2(0, r * 0.75), c + Vector2(-r * 0.4, r * 0.3), c + Vector2(-r * 0.8, r * 0.3)]), Color.WHITE * tint, false)
			ci.draw_arc(c, r * 0.45, -0.8, 0.8, 12, Color.WHITE * tint, w, true)
			ci.draw_arc(c, r * 0.8, -0.8, 0.8, 12, Color.WHITE * tint, w, true)
		"vibration":
			ci.draw_rect(Rect2(c + Vector2(-r * 0.35, -r * 0.75), Vector2(r * 0.7, r * 1.5)), Color.WHITE * tint, false, w)
			for s in [-1.0, 1.0]:
				ci.draw_line(c + Vector2(s * r * 0.62, -r * 0.4), c + Vector2(s * r * 0.62, r * 0.4), Color.WHITE * tint, w, true)
				ci.draw_line(c + Vector2(s * r * 0.85, -r * 0.25), c + Vector2(s * r * 0.85, r * 0.25), Color.WHITE * tint, w, true)
		"info":
			_circle(ci, c, r, Color("#2B86FF") * tint)
			ci.draw_circle(c + Vector2(0, -r * 0.45), r * 0.13, Color.WHITE)
			ci.draw_line(c + Vector2(0, -r * 0.15), c + Vector2(0, r * 0.55), Color.WHITE, w * 1.6, true)
		"lightning":
			_poly(ci, PackedVector2Array([c + Vector2(r * 0.2, -r), c + Vector2(-r * 0.55, r * 0.1), c + Vector2(-r * 0.05, r * 0.1), c + Vector2(-r * 0.25, r), c + Vector2(r * 0.6, -r * 0.15), c + Vector2(r * 0.08, -r * 0.15)]), Color("#FFE14D") * tint, true, w)
		"clock":
			_circle(ci, c, r, Color("#FFFFFF") * tint)
			ci.draw_line(c, c + Vector2(0, -r * 0.6), OUT, w, true)
			ci.draw_line(c, c + Vector2(r * 0.45, 0), OUT, w, true)
		"gift", "chest_wood", "chest_gold", "chest_boss", "chest_wood_open", "chest_gold_open", "chest_boss_open":
			var body := Color("#B0652E")
			if name.begins_with("chest_gold") or name == "gift":
				body = Color("#FF6B5B") if name == "gift" else Color("#FFC23D")
			elif name.begins_with("chest_boss"):
				body = Color("#7446F0")
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.9, -r * 0.2), c + Vector2(r * 0.9, -r * 0.2), c + Vector2(r * 0.8, r * 0.85), c + Vector2(-r * 0.8, r * 0.85)]), body * tint, true, w)
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.95, -r * 0.65), c + Vector2(r * 0.95, -r * 0.65), c + Vector2(r * 0.9, -r * 0.15), c + Vector2(-r * 0.9, -r * 0.15)]), body.lightened(0.25) * tint, true, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.14, -r * 0.65), Vector2(r * 0.28, r * 1.5)), Color("#FFE08A") * tint)
		"trophy":
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.7, -r * 0.8), c + Vector2(r * 0.7, -r * 0.8), c + Vector2(r * 0.45, r * 0.1), c + Vector2(-r * 0.45, r * 0.1)]), Color("#FFC23D") * tint, true, w)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.12, r * 0.1), Vector2(r * 0.24, r * 0.45)), Color("#C98F12") * tint)
			ci.draw_rect(Rect2(c + Vector2(-r * 0.5, r * 0.55), Vector2(r, r * 0.3)), Color("#C98F12") * tint)
		"shop":
			_poly(ci, PackedVector2Array([c + Vector2(-r * 0.85, -r * 0.1), c + Vector2(r * 0.85, -r * 0.1), c + Vector2(r * 0.85, r * 0.85), c + Vector2(-r * 0.85, r * 0.85)]), Color("#EFE4CF") * tint, true, w)
			for i in 4:
				var x0 := -r + i * r * 0.5
				_poly(ci, PackedVector2Array([c + Vector2(x0, -r * 0.75), c + Vector2(x0 + r * 0.5, -r * 0.75), c + Vector2(x0 + r * 0.5, -r * 0.1), c + Vector2(x0, -r * 0.1)]), (Color("#FF6B5B") if i % 2 == 0 else Color.WHITE) * tint, false)
		"garage", "rocket", "target", "route", "quests", "palette", "paw", "crown", "flame", "trail", "factory", "calendar":
			_circle(ci, c, r, Color("#5E3D8C") * tint)
			var ch := {"garage": "G", "rocket": "R", "target": "T", "route": "M", "quests": "Q", "palette": "P", "paw": "P", "crown": "K", "flame": "F", "trail": "~", "factory": "F", "calendar": "D"}
			var f := UIKit.font("display")
			var fs := int(r * 1.1)
			var tw := f.get_string_size(ch[name], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			ci.draw_string(f, c + Vector2(-tw * 0.5, fs * 0.36), ch[name], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		_:
			_circle(ci, c, r * 0.8, Color("#9A8E78") * tint)

