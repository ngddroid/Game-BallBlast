## A Gloob accessory (crown, fuse, coil, boss helmet...). Uses the art-studio sprite and its
## manifest anchors when present, otherwise draws a vector version.
class_name Accessory
extends Node2D

static var _manifest := {}
static var _loaded := false

var gear := ""
var r := 50.0
var boss := false
var _t := 0.0

static func manifest() -> Dictionary:
	if not _loaded:
		_loaded = true
		var path := "res://assets/sprites/manifest.json"
		if FileAccess.file_exists(path):
			var d = JSON.parse_string(FileAccess.get_file_as_string(path))
			if typeof(d) == TYPE_DICTIONARY:
				_manifest = d
	return _manifest

static func make(name: String, radius: float, is_boss: bool) -> Accessory:
	var a := Accessory.new()
	a.gear = name
	a.r = radius
	a.boss = is_boss
	var dir := "boss" if is_boss else "gear"
	var path := "res://assets/sprites/%s/%s.png" % [dir, name]
	var info := _info(dir + "/" + name)
	if ResourceLoader.exists(path) and info.has("gloob_center"):
		# The manifest says where the Gloob centre falls in the image: put that at our origin.
		var sp := Sprite2D.new()
		sp.texture = load(path)
		var ref: float = float(info.get("ref_radius", 256.0 if is_boss else 128.0))
		var k := radius / ref
		sp.scale = Vector2(k, k)
		var gc: Array = info["gloob_center"]
		var ts := sp.texture.get_size()
		sp.offset = Vector2((0.5 - float(gc[0])) * ts.x, (0.5 - float(gc[1])) * ts.y)
		a.add_child(sp)
		if str(info.get("layer", "front")) == "back":
			a.z_index = -1
	else:
		a.position = _anchor_pos(name, radius)
	return a

static func _info(key: String) -> Dictionary:
	var m := manifest()
	for k in [key, key + ".png", "game/assets/sprites/" + key + ".png", "sprites/" + key + ".png"]:
		if m.has(k):
			return m[k]
	if m.has("sprites") and typeof(m["sprites"]) == TYPE_DICTIONARY:
		var s: Dictionary = m["sprites"]
		for k in [key, key + ".png"]:
			if s.has(k):
				return s[k]
	return {}

## Where on the Gloob outline the accessory attaches (in Gloob-local pixels).
static func _anchor_pos(name: String, radius: float) -> Vector2:
	match name:
		"fins":
			return Vector2(0, 0)
		"plus_badge":
			return Vector2(radius * 0.55, radius * 0.35)
		"shield_plate":
			return Vector2.ZERO
		"hive_wings", "nebula_halo":
			return Vector2(0, -radius * 0.2)
		"twin_band_a", "twin_band_b":
			return Vector2(0, -radius * 0.62)
		_:
			return Vector2(0, -radius * 0.9)

func _ready() -> void:
	if get_child_count() == 0:
		set_process(gear == "fuse")
		queue_redraw()

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	if get_child_count() > 0:
		return
	var o := Color("#1A0F3C")
	var s := r / 128.0
	match gear:
		"crown_small", "king_crown":
			var w := 90.0 * s * (1.6 if boss else 1.0)
			var h := 60.0 * s * (1.6 if boss else 1.0)
			var pts := PackedVector2Array([Vector2(-w, 0), Vector2(-w, -h), Vector2(-w * 0.5, -h * 0.45), Vector2(0, -h * 1.15), Vector2(w * 0.5, -h * 0.45), Vector2(w, -h), Vector2(w, 0)])
			draw_polyline(pts + PackedVector2Array([pts[0]]), o, 10 * s, true)
			draw_colored_polygon(pts, Color("#FFC93C"))
			draw_rect(Rect2(-w, -h * 0.25, w * 2, h * 0.25), Color("#F5A000"))
			for x in [-w * 0.55, 0.0, w * 0.55]:
				draw_circle(Vector2(x, -h * 0.12), 9 * s, Color("#FF3FA4"))
		"fuse":
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(Vector2(sin(i * 0.8) * 10 * s, -i * 8 * s))
			draw_polyline(pts, o, 12 * s, true)
			draw_polyline(pts, Color("#C9A26A"), 7 * s, true)
			var tip := pts[pts.size() - 1]
			var f := 0.7 + 0.3 * sin(_t * 30.0)
			draw_circle(tip, 16 * s * f, Color(1.0, 0.7, 0.2, 0.6))
			draw_circle(tip, 8 * s * f, Color(1.0, 0.95, 0.6))
		"coil":
			var pts := PackedVector2Array()
			for i in 40:
				var a := i * 0.6
				pts.append(Vector2(cos(a) * 16 * s, -i * 2.4 * s))
			draw_polyline(pts, o, 9 * s, true)
			draw_polyline(pts, Color("#D8D4F0"), 5 * s, true)
			draw_circle(pts[pts.size() - 1], 12 * s, Color("#FF3FA4"))
		"fins":
			for sd in [-1.0, 1.0]:
				var pts := PackedVector2Array([Vector2(sd * r * 0.92, -r * 0.2), Vector2(sd * r * 1.35, -r * 0.05), Vector2(sd * r * 0.95, r * 0.3)])
				draw_colored_polygon(pts, Color("#3FE0FF"))
				draw_polyline(pts + PackedVector2Array([pts[0]]), o, 5 * s, true)
		"plus_badge":
			draw_circle(Vector2.ZERO, 30 * s, o)
			draw_circle(Vector2.ZERO, 25 * s, Color.WHITE)
			draw_rect(Rect2(-6 * s, -16 * s, 12 * s, 32 * s), Color("#2EBF4C"))
			draw_rect(Rect2(-16 * s, -6 * s, 32 * s, 12 * s), Color("#2EBF4C"))
		"horseshoe_hat":
			draw_arc(Vector2(0, -20 * s), 46 * s, PI, TAU, 24, o, 34 * s, true)
			draw_arc(Vector2(0, -20 * s), 46 * s, PI, TAU, 24, Color("#FF4A5C"), 24 * s, true)
			for sd in [-1.0, 1.0]:
				draw_rect(Rect2(Vector2(sd * 46 * s - 12 * s, -22 * s), Vector2(24 * s, 18 * s)), Color("#E6E1FF"))
		"ice_cap":
			var pts := PackedVector2Array()
			for i in 11:
				var x := -70.0 * s + i * 14.0 * s
				pts.append(Vector2(x, (-26.0 if i % 2 == 0 else 6.0) * s))
			pts.append(Vector2(70 * s, 10 * s))
			pts.append(Vector2(-70 * s, 10 * s))
			draw_colored_polygon(pts, Color("#E4F7FF"))
		"shield_plate":
			draw_arc(Vector2.ZERO, 0.0001 + 12 * s, 0, TAU, 8, Color.TRANSPARENT)
			var pts := PackedVector2Array([Vector2(-34 * s, -8 * s), Vector2(34 * s, -8 * s), Vector2(28 * s, 10 * s), Vector2(-28 * s, 10 * s)])
			draw_colored_polygon(pts, Color("#C9D3E6"))
			draw_polyline(pts + PackedVector2Array([pts[0]]), o, 6 * s, true)
		"magma_horns", "void_horns":
			var c := Color("#2A1420") if gear == "magma_horns" else Color("#3A1D73")
			for sd in [-1.0, 1.0]:
				var pts := PackedVector2Array([Vector2(sd * r * 0.35, r * 0.15), Vector2(sd * r * 0.75, -r * 0.6), Vector2(sd * r * 0.55, r * 0.2)])
				draw_colored_polygon(pts, c)
				draw_polyline(pts, Color("#FF6A1F") if gear == "magma_horns" else Color("#3FE0FF"), 4, true)
		"frost_crown":
			for i in 7:
				var x := (-3.0 + i) * r * 0.12
				var h := r * (0.35 - absf(-3.0 + i) * 0.05)
				draw_colored_polygon(PackedVector2Array([Vector2(x - r * 0.06, 0), Vector2(x, -h), Vector2(x + r * 0.06, 0)]), Color("#CFF4FF"))
		"mecha_helmet":
			draw_arc(Vector2(0, r * 0.75), r * 0.95, PI * 1.15, PI * 1.85, 24, Color("#8E98B8"), r * 0.3, true)
			draw_rect(Rect2(-r * 0.5, r * 0.28, r, r * 0.12), Color("#3FE0FF"))
		"twin_band_a", "twin_band_b":
			draw_rect(Rect2(-r * 0.85, -r * 0.1, r * 1.7, r * 0.22), Color("#FF3FA4") if gear == "twin_band_a" else Color("#3FE0FF"))
		"hive_tiara":
			draw_colored_polygon(PackedVector2Array([Vector2(-r * 0.4, 0), Vector2(-r * 0.2, -r * 0.3), Vector2(0, -r * 0.1), Vector2(r * 0.2, -r * 0.3), Vector2(r * 0.4, 0)]), Color("#FFC93C"))
		"hive_wings":
			for sd in [-1.0, 1.0]:
				draw_set_transform(Vector2(sd * r * 0.95, -r * 0.3), sd * -0.5, Vector2(1, 0.55))
				draw_circle(Vector2.ZERO, r * 0.45, Color(0.85, 0.95, 1.0, 0.55))
				draw_set_transform(Vector2.ZERO)
		"nebula_halo":
			draw_arc(Vector2(0, -r * 0.8), r * 0.7, 0, TAU, 40, Color(1.0, 0.85, 0.5, 0.8), 10, true)
