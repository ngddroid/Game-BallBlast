## Icon by name: uses res://assets/sprites/icons/<name>.png when available, otherwise a
## crisp vector fallback drawn in code (so the UI never shows a missing texture).
class_name GameIcon
extends Control

const DIR := "res://assets/sprites/icons/"
static var _cache := {}

var icon_name := "":
	set(v):
		icon_name = v
		_tex = _lookup(v)
		queue_redraw()
var tint := Color.WHITE
var _tex: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _tex == null:
		_tex = _lookup(icon_name)

static func _lookup(n: String) -> Texture2D:
	if n == "":
		return null
	if _cache.has(n):
		return _cache[n]
	var path := DIR + n + ".png"
	var t: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[n] = t
	return t

static func texture(n: String) -> Texture2D:
	return _lookup(n)

func _draw() -> void:
	var s := size
	if _tex:
		var ts := _tex.get_size()
		var k: float = min(s.x / ts.x, s.y / ts.y)
		var d := ts * k
		draw_texture_rect(_tex, Rect2((s - d) * 0.5, d), false, tint)
		return
	VectorIcons.draw_icon(self, icon_name, Rect2(Vector2.ZERO, s), tint)
