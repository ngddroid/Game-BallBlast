## Shared building blocks for the menu tabs: scroll lists, section headers, item cards,
## segmented pickers and progress bars.
class_name TabKit
extends RefCounted

static func scroll(parent: Control, rect: Rect2) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.position = rect.position
	sc.size = rect.size
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 18
	parent.add_child(sc)
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(rect.size.x, 0)
	col.add_theme_constant_override("separation", 26)
	sc.add_child(col)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 10)
	col.add_child(pad)
	return col

static func end_pad(col: VBoxContainer, h: float = 60.0) -> void:
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, h)
	col.add_child(pad)

static func header(text: String, width: float, style: String = "purple") -> Control:
	var r := Ribbon.new()
	r.text = text
	r.style = style
	r.custom_minimum_size = Vector2(width, 110)
	return r

## A horizontal card: [icon] title / subtitle ... [action button]
static func card(width: float, icon_name: String, title: String, sub: String, height: float = 170.0, tex: Texture2D = null) -> Dictionary:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(width, height)
	wrap.mouse_filter = Control.MOUSE_FILTER_PASS
	var p := UIKit.panel("theme", 40, 8)
	p.position = Vector2(30, 0)
	p.size = Vector2(width - 60, height - 10)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	wrap.add_child(p)
	var ic: Control
	if tex:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic = tr
	else:
		ic = UIKit.icon(icon_name, height - 50)
	ic.position = Vector2(56, 18)
	ic.size = Vector2(height - 50, height - 50)
	wrap.add_child(ic)
	var t := UIKit.label(title, 42, UIKit.ink() if UIKit.is_light() else Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, "display", 0 if UIKit.is_light() else -1)
	t.position = Vector2(56 + height - 30, 14)
	t.size = Vector2(width - height - 330, 56)
	t.clip_text = true
	wrap.add_child(t)
	var s := UIKit.body(sub, 28, UIKit.ink2(), HORIZONTAL_ALIGNMENT_LEFT)
	s.position = Vector2(56 + height - 30, 70)
	s.size = Vector2(width - height - 330, height - 90)
	wrap.add_child(s)
	return {"root": wrap, "title": t, "sub": s, "icon": ic, "panel": p}

static func action(card_d: Dictionary, b: Control) -> void:
	var root: Control = card_d["root"]
	b.position = Vector2(root.custom_minimum_size.x - 300, (root.custom_minimum_size.y - 10 - b.custom_minimum_size.y) * 0.5)
	root.add_child(b)

static func bar(width: float, value: float, color: Color = Color("#4FB477")) -> Control:
	var b := BarWidget.new()
	b.value = value
	b.color = color
	b.custom_minimum_size = Vector2(width, 30)
	return b

static func segmented(items: Array, current: String, on_pick: Callable, width: float) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var w: float = (width - 10.0 * (items.size() - 1) - 40.0) / items.size()
	for it in items:
		var b := UIKit.button(it[1], "blue" if it[0] == current else "dark", Vector2(w, 96), "", 30)
		b.sound = "ui_tab"
		var id: String = it[0]
		b.pressed.connect(func(): on_pick.call(id))
		row.add_child(b)
	return row


class BarWidget extends Control:
	var value := 0.0
	var color := Color("#4FB477")
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(15)
		sb.bg_color = Color("#2B2340")
		draw_style_box(sb, Rect2(Vector2.ZERO, size).grow(4))
		sb.bg_color = Color("#DCE7FA") if UIKit.is_light() else Color("#2E1A6A")
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		if value > 0.0:
			sb.bg_color = color
			draw_style_box(sb, Rect2(Vector2.ZERO, Vector2(maxf(size.x * clampf(value, 0.0, 1.0), size.y), size.y)))
			draw_rect(Rect2(8, 4, maxf(size.x * clampf(value, 0.0, 1.0) - 16, 2), 7), Color(1, 1, 1, 0.35))
