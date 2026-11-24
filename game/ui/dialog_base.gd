## Modal dialog: dimmed backdrop, candy panel that springs in, ribbon title, content column.
class_name DialogBase
extends Control

signal closed

var panel: CandyPanel
var column: VBoxContainer
var on_back_cb: Callable
var dismissable := true
var _dim: ColorRect

func build(title: String, width: float = 900.0, ribbon_style: String = "pink", panel_style: String = "theme") -> DialogBase:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.04, 0.01, 0.12, 0.0)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	panel = UIKit.panel(panel_style, 56, 14)
	panel.size = Vector2(width, 400)
	add_child(panel)
	column = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 26)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_content(column, Vector2(44, 110))
	if title != "":
		var rib := Ribbon.new()
		rib.text = title
		rib.style = ribbon_style
		rib.size = Vector2(min(width + 60, Game.view_size().x - 20), 150)
		rib.name = "Ribbon"
		add_child(rib)
	return self

func add(node: Control) -> Control:
	column.add_child(node)
	return node

func finish_layout() -> void:
	await get_tree().process_frame
	var vs := Game.view_size()
	var h: float = column.get_combined_minimum_size().y + 110 + 70
	panel.size = Vector2(panel.size.x, h)
	panel.position = Vector2((vs.x - panel.size.x) * 0.5, (vs.y - h) * 0.5 + 30)
	var rib := get_node_or_null("Ribbon")
	if rib:
		rib.position = Vector2((vs.x - rib.size.x) * 0.5, panel.position.y - 70)
		UIKit.pop_in(rib, 0.08, 0.5)
	var t := create_tween()
	t.tween_property(_dim, "color:a", 0.62, 0.2)
	UIKit.pop_in(panel, 0.0, 0.75)
	Audio.play("ui_open")

func close() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Audio.play("ui_close")
	var t := create_tween().set_parallel(true)
	t.tween_property(panel, "scale", Vector2(0.85, 0.85), 0.14)
	t.tween_property(self, "modulate:a", 0.0, 0.16)
	t.chain().tween_callback(func():
		closed.emit()
		queue_free())

func on_back() -> void:
	if on_back_cb.is_valid():
		on_back_cb.call()
	elif dismissable:
		Game.pop_dialog(self)

## Row of widgets centered horizontally.
static func row(children: Array, sep: int = 24) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", sep)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in children:
		r.add_child(c)
	return r
