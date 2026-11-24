## Rounded candy panel (9-slice texture) with a content container inside.
class_name CandyPanel
extends Control

const MARGIN := 14.0
var style := "theme"
var radius := 44.0
var depth := 10.0
var gloss := 0.18
var _content: Control
var _pad := Vector2(28, 24)

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)

func set_style(s: String) -> void:
	style = s
	queue_redraw()

func add_content(node: Control, pad: Vector2 = Vector2(28, 24)) -> void:
	_pad = pad
	_content = node
	add_child(node)
	_layout()

func _layout() -> void:
	if _content:
		_content.position = _pad
		_content.size = size - _pad * 2 - Vector2(0, depth)
	pivot_offset = size * 0.5
	queue_redraw()

func _draw() -> void:
	draw_style_box(UIKit.candy_box(style, false), Rect2(-MARGIN, -MARGIN * 0.6, size.x + MARGIN * 2.0, size.y + MARGIN * 2.0))
