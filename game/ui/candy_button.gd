## Chunky 3D candy button drawn from pre-rendered 9-slice textures (batchable, no per-button
## shader): press-down animation, haptic + sound, optional icon, sub-label (price), badge and
## a shine sweep. Works inside ScrollContainers (a drag cancels the press).
class_name CandyButton
extends Control

signal pressed

const MARGIN := 14.0
const DEPTH := 10.0

var style := "gold"
var text := ""
var icon_name := ""
var font_size := 0
var sound := "ui_tap"
var disabled := false:
	set(v):
		disabled = v
		_refresh_label()
		queue_redraw()

var _row: HBoxContainer
var _col: VBoxContainer
var _label: Label
var _icon: GameIcon
var _sub: Label
var _badge: Control
var _down := false
var _down_pos := Vector2.ZERO
var _press := 0.0
var _press_t: Tween
var _shine := -1.0
var _shine_t: Tween
var _pending_sub := []

func setup(t: String, s: String, min_size: Vector2, ic: String = "", fs: int = 0) -> void:
	text = t
	style = s
	icon_name = ic
	font_size = fs
	custom_minimum_size = min_size
	size = min_size

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	focus_mode = Control.FOCUS_NONE
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", 12)
	add_child(_row)
	if icon_name != "":
		var isz: float = min(custom_minimum_size.y * 0.52, 84.0)
		_icon = UIKit.icon(icon_name, isz)
		_row.add_child(_icon)
	if text != "":
		var fs := font_size if font_size > 0 else int(clamp(custom_minimum_size.y * 0.36, 26.0, 64.0))
		_label = UIKit.label(text, fs, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "display", -1, UIKit.outline_for(style))
		_row.add_child(_label)
	resized.connect(_layout)
	if not _pending_sub.is_empty():
		var ps: Array = _pending_sub
		_pending_sub = []
		set_sub(ps[0], ps[1])
	_layout()

func set_text(t: String) -> void:
	text = t
	if _label:
		_label.text = t

func set_style(s: String) -> void:
	style = s
	_refresh_label()
	queue_redraw()

func _refresh_label() -> void:
	var st := "grey" if disabled else style
	if _label:
		_label.label_settings = UIKit.lsettings(_label.label_settings.font_size, Color.WHITE, -1, UIKit.outline_for(st))
	if _sub:
		_sub.label_settings = UIKit.lsettings(_sub.label_settings.font_size, Color.WHITE, -1, UIKit.outline_for(st))

## Small second line under the main content (e.g. a price or a timer).
func set_sub(t: String, icon_n: String = "") -> void:
	if _row == null:
		_pending_sub = [t, icon_n]
		return
	if _sub == null:
		var box := HBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 6)
		if icon_n != "":
			box.add_child(UIKit.icon(icon_n, 40))
		_sub = UIKit.label(t, 34, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, "display", -1, UIKit.outline_for(style))
		box.add_child(_sub)
		_col = VBoxContainer.new()
		_col.alignment = BoxContainer.ALIGNMENT_CENTER
		_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_col.add_theme_constant_override("separation", -6)
		remove_child(_row)
		_col.add_child(_row)
		_col.add_child(box)
		add_child(_col)
		_layout()
	else:
		_sub.text = t

func set_badge(on: bool, txt: String = "!") -> void:
	if on and _badge == null:
		_badge = Badge.make(txt)
		add_child(_badge)
		_layout()
	elif not on and _badge:
		_badge.queue_free()
		_badge = null

func shine_loop(period: float = 2.6) -> void:
	if _shine_t:
		_shine_t.kill()
	_shine_t = create_tween().set_loops()
	_shine_t.tween_method(func(v: float):
		_shine = v
		queue_redraw(), -0.3, 1.3, 0.7)
	_shine_t.tween_callback(func():
		_shine = -1.0
		queue_redraw())
	_shine_t.tween_interval(period)

func _layout() -> void:
	if _row == null:
		return
	var face_h := size.y - DEPTH * (1.0 - _press * 0.75)
	var content: Control = _col if _col else _row
	content.position = Vector2(0, _press * DEPTH * 0.75)
	content.size = Vector2(size.x, face_h - _press * DEPTH * 0.75)
	if _badge:
		_badge.position = Vector2(size.x - 34, -22)
	pivot_offset = size * 0.5

func _draw() -> void:
	var st := "grey" if disabled else style
	var box := UIKit.candy_box(st, _press > 0.5)
	draw_style_box(box, Rect2(-MARGIN, -MARGIN * 0.6, size.x + MARGIN * 2.0, size.y + MARGIN * 2.0))
	if _shine >= -0.2 and _shine <= 1.2:
		# diagonal light band clipped to the face rectangle (inset from the corners)
		var face_top := _press * DEPTH * 0.75 + 4.0
		var face_bot := size.y - DEPTH - 2.0
		var inset: float = minf(size.y * 0.32, 34.0) * 0.6
		var x0 := inset
		var x1 := size.x - inset
		var cx := lerpf(x0 - 60.0, x1 + 60.0, _shine)
		var bw := 26.0
		var skew := (face_bot - face_top) * 0.35
		var pts := PackedVector2Array([
			Vector2(clampf(cx - bw + skew, x0, x1), face_top), Vector2(clampf(cx + bw + skew, x0, x1), face_top),
			Vector2(clampf(cx + bw - skew, x0, x1), face_bot), Vector2(clampf(cx - bw - skew, x0, x1), face_bot)])
		if pts[1].x - pts[0].x > 1.0 or pts[2].x - pts[3].x > 1.0:
			draw_colored_polygon(pts, Color(1, 0.97, 0.92, 0.16))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_down = true
			_down_pos = event.global_position
			_set_pressed(true)
			Bridge.haptic("tap")
		elif _down:
			_down = false
			_set_pressed(false)
			if Rect2(Vector2.ZERO, size).grow(20).has_point(event.position):
				if disabled:
					Audio.play("ui_error")
				else:
					Audio.play(sound)
					UIKit.bounce(self, 0.06)
					pressed.emit()
	elif event is InputEventMouseMotion and _down:
		if event.global_position.distance_to(_down_pos) > 26.0:
			_down = false
			_set_pressed(false)

func _set_pressed(on: bool) -> void:
	if _press_t:
		_press_t.kill()
	_press_t = create_tween()
	_press_t.tween_method(func(v: float):
		_press = v
		_layout()
		queue_redraw(), _press, 1.0 if on else 0.0, 0.05 if on else 0.1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_down = false
		_set_pressed(false)
