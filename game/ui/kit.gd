## UI kit (papercraft): palettes (UI themes), fonts, labels, card-stock buttons/panels, icons and small
## animation helpers. Everything is built in code so screens stay compact.
class_name UIKit
extends RefCounted

const FONT_DISPLAY := "res://assets/fonts/Fredoka.ttf"
const INK := "#2B2340"
const CREAM := "#FFF8EC"
const FONT_BODY := "res://assets/fonts/Nunito.ttf"

## Card-stock styles: [cut-edge highlight, face, lip, text outline] (textures from tools/gen_ui.py).
const STYLES := {
	"gold": ["#FFE3A0", "#FFC23D", "#C98F12", "#8A5A00"],
	"green": ["#B8EBC6", "#4FB477", "#2E7D4F", "#1E5434"],
	"blue": ["#C2E3FC", "#5BB4F5", "#2F7FBF", "#1F4F80"],
	"pink": ["#FFC1B9", "#FF6B5B", "#C94A3E", "#8A2E25"],
	"red": ["#FFB8BD", "#F0525D", "#A8303A", "#6E1A21"],
	"purple": ["#D9C6F2", "#8E63C9", "#5E3D8C", "#3F2760"],
	"grey": ["#F1EADB", "#C9BEA8", "#9A8E78", "#4A4234"],
	"white": ["#FFFFFF", "#FFF8EC", "#D9CCB3", "#2B2340"],
	"dark": ["#6E6290", "#3B3466", "#231E40", "#120E1C"],
	"card": ["#FFFFFF", "#FFF8EC", "#D9CCB3", "#2B2340"],
	"sky": ["#FFFFFF", "#FFF3DE", "#E2CFAE", "#2B2340"],
}

## UI themes (Shop), papercraft. Light themes: cream card stock with ink text; dark themes: dark paper cards
## with cream text. bg = menu sky gradient (top, mid, bottom); the bottom of each menu shows hills_<id>.png.
## Ids are unchanged so existing saves keep their purchase.
const THEMES := {
	"sky": {"name": "Meadow", "light": true, "bg": ["#FFE7C2", "#FFD6AE", "#FFBE95"], "ink": "#2B2340", "ink2": "#7A6C82", "bar": "#FFF8EC", "accent": "#FF6B5B", "price": 0},
	"galaxy": {"name": "Night Paper", "light": false, "bg": ["#26224A", "#332D63", "#4A4180"], "ink": "#FFF8EC", "ink2": "#CFC6EA", "bar": "#3B3466", "accent": "#FFC23D", "price": 1500},
	"candy": {"name": "Bubblegum", "light": true, "bg": ["#FFE6F0", "#FFD0E2", "#FFB3CF"], "ink": "#4A1F3A", "ink2": "#8E5C78", "bar": "#FFF8EC", "accent": "#F27BAA", "price": 2500},
	"ocean": {"name": "Seaside", "light": true, "bg": ["#E2F6FF", "#C3EAFA", "#9FD8F0"], "ink": "#173A52", "ink2": "#4E7189", "bar": "#FFF8EC", "accent": "#2F7FBF", "price": 4000},
	"lava": {"name": "Ember", "light": false, "bg": ["#3A1520", "#55202A", "#7A2E35"], "ink": "#FFF1E6", "ink2": "#F2C9BE", "bar": "#6E2E35", "accent": "#FF9F43", "price": 6000},
	"mint": {"name": "Mint Leaf", "light": true, "bg": ["#EEFFF6", "#D2F7E6", "#AFEDD3"], "ink": "#173F36", "ink2": "#4C7A6E", "bar": "#FFF8EC", "accent": "#1FA39A", "price": 6000},
}

static func ink() -> Color:
	return Color(theme()["ink"])

static func ink2() -> Color:
	return Color(theme()["ink2"])

static func is_light() -> bool:
	return bool(theme().get("light", true))

static var _fonts := {}
## OpenType "wght" axis tag (Godot only applies variations keyed by the numeric tag).
static var _WGHT: int = TextServerManager.get_primary_interface().name_to_tag("wght")
static var _label_settings := {}
static var _boxes := {}

## Cached 9-slice style box for a candy style ("theme" = current UI theme panel).
static func candy_box(style: String, pressed: bool) -> StyleBoxTexture:
	var key := style + ("_p" if pressed else "")
	if style == "theme":
		key = "panel_" + str(Save.data["equipped"].get("ui_theme", "sky"))
	if _boxes.has(key):
		return _boxes[key]
	var path := "res://assets/ui/%s.png" % (key if key.begins_with("panel_") else "btn_" + key)
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/btn_gold.png"
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.set_texture_margin_all(46.0)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	_boxes[key] = sb
	return sb

static func theme() -> Dictionary:
	var id: String = Save.data["equipped"].get("ui_theme", "sky")
	return THEMES.get(id, THEMES["sky"])

static func col(hex: String) -> Color:
	return Color(hex)

static func font(kind: String = "display", weight: int = 800) -> Font:
	var key := "%s_%d" % [kind, weight]
	if _fonts.has(key):
		return _fonts[key]
	var f: Font
	if kind == "display":
		var dv := FontVariation.new()
		dv.base_font = load(FONT_DISPLAY)
		dv.variation_opentype = {_WGHT: 650 if weight >= 700 else 600}
		f = dv
	else:
		var v := FontVariation.new()
		v.base_font = load(FONT_BODY)
		v.variation_opentype = {_WGHT: weight}
		f = v
	_fonts[key] = f
	return f

## Cached LabelSettings for (font, size, color, outline).
static func lsettings(size: int, color: Color = Color.WHITE, outline: int = -1, outline_color: Color = Color("#2B2340"), kind: String = "display", shadow: bool = true) -> LabelSettings:
	var key := "%s|%d|%s|%d|%s|%s" % [kind, size, color.to_html(), outline, outline_color.to_html(), shadow]
	if _label_settings.has(key):
		return _label_settings[key]
	var ls := LabelSettings.new()
	ls.font = font(kind)
	ls.font_size = size
	ls.font_color = color
	ls.outline_size = outline if outline >= 0 else (max(4, int(size * 0.15)) if kind == "display" else 0)
	ls.outline_color = outline_color
	if shadow:
		# soft paper shadow: the letters look cut out and lifted off the card
		ls.shadow_size = 2
		ls.shadow_color = Color(0.23, 0.13, 0.21, 0.35)
		ls.shadow_offset = Vector2(0, max(2.0, size * 0.06))
	_label_settings[key] = ls
	return ls

static func label(text: String, size: int = 40, color: Color = Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER, kind := "display", outline := -1, outline_color := Color("#2B2340")) -> Label:
	var l := Label.new()
	l.text = text
	l.label_settings = lsettings(size, color, outline, outline_color, kind)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func body(text: String, size: int = 30, color: Color = Color(0, 0, 0, 0), align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	if color.a == 0.0:
		color = ink()
	var l := Label.new()
	l.text = text
	l.label_settings = lsettings(size, color, 0, Color.BLACK, "body", false)
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func button(text: String, style: String = "gold", min_size: Vector2 = Vector2(380, 130), icon_name: String = "", font_size: int = 0) -> CandyButton:
	var b := CandyButton.new()
	b.setup(text, style, min_size, icon_name, font_size)
	return b

static func panel(style: String = "theme", radius: float = 44.0, depth: float = 10.0) -> CandyPanel:
	var p := CandyPanel.new()
	p.style = style
	p.radius = radius
	p.depth = depth
	return p

static func icon(name: String, size: float = 72.0) -> GameIcon:
	var i := GameIcon.new()
	i.icon_name = name
	i.custom_minimum_size = Vector2(size, size)
	i.size = Vector2(size, size)
	return i

## Small paper chip drawn directly (for elements too small for the 9-slice textures): soft shadow,
## darker card lip, flat face and a lighter cut edge along the top.
static func paper_chip(ci: CanvasItem, r: Rect2, style: String, radius: float = 14.0) -> void:
	var s: Array = STYLES.get(style, STYLES["white"])
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(int(radius))
	sb.anti_aliasing = true
	sb.bg_color = Color(0.23, 0.13, 0.21, 0.22)
	ci.draw_style_box(sb, Rect2(r.position + Vector2(1, 7), r.size))
	sb.bg_color = Color(s[2])
	ci.draw_style_box(sb, Rect2(r.position + Vector2(0, 5), r.size))
	sb.bg_color = Color(s[1])
	ci.draw_style_box(sb, Rect2(r.position, r.size - Vector2(0, 2)))
	ci.draw_rect(Rect2(r.position + Vector2(radius * 0.7, 1.5), Vector2(r.size.x - radius * 1.4, 2.5)), Color(s[0]))

static func outline_for(style: String) -> Color:
	if style == "theme":
		return Color(INK)
	var s: Array = STYLES.get(style, STYLES["gold"])
	return Color(s[3])

## Full-screen papercraft menu background: soft paper sky gradient, fibre grain, and layered paper hills
## (with real drop shadows) along the bottom edge.
static func backdrop() -> Control:
	var th := theme()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(th["bg"][0]), Color(th["bg"][1]), Color(th["bg"][2])])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	tex.width = 8
	tex.height = 256
	var r := TextureRect.new()
	r.texture = tex
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(r)
	var id: String = Save.data["equipped"].get("ui_theme", "sky")
	var hp := "res://assets/ui/hills_%s.png" % id
	if ResourceLoader.exists(hp):
		var hills := TextureRect.new()
		hills.texture = load(hp)
		hills.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hills.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		hills.anchor_left = 0.0
		hills.anchor_right = 1.0
		hills.anchor_top = 1.0
		hills.anchor_bottom = 1.0
		hills.offset_top = -Game.view_size().x * 620.0 / 1080.0
		hills.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hills.modulate = Color(1, 1, 1, 0.9)
		root.add_child(hills)
	var pat := TextureRect.new()
	pat.texture = load("res://assets/ui/paper_grain.png")
	pat.stretch_mode = TextureRect.STRETCH_TILE
	pat.set_anchors_preset(Control.PRESET_FULL_RECT)
	pat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pat.modulate = Color(1, 1, 1, 0.55 if th.get("light", true) else 0.35)
	root.add_child(pat)
	return root

static func toast(text: String, icon_name: String = "") -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(0, 110)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := panel("dark", 40, 6)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	p.modulate = Color(1, 1, 1, 0.96)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if icon_name != "":
		row.add_child(icon(icon_name, 64))
	row.add_child(label(text, 38))
	p.add_content(row, Vector2(36, 14))
	wrap.add_child(p)
	var w: float = max(420.0, text.length() * 22.0 + (90.0 if icon_name != "" else 0.0) + 90.0)
	p.size = Vector2(w, 110)
	p.position = Vector2((Game.view_size().x - w) * 0.5, 0)
	p.pivot_offset = p.size * 0.5
	p.scale = Vector2(0.6, 0.6)
	p.modulate.a = 0.0
	var t := wrap.create_tween()
	t.tween_property(p, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(p, "modulate:a", 1.0, 0.15)
	t.tween_interval(1.8)
	t.tween_property(p, "modulate:a", 0.0, 0.3)
	t.tween_callback(wrap.queue_free)
	return wrap

# ---------------------------------------------------------------- animation helpers

static func pop_in(node: CanvasItem, delay: float = 0.0, from_scale: float = 0.7) -> void:
	if node is Control:
		(node as Control).pivot_offset = (node as Control).size * 0.5
	node.scale = Vector2(from_scale, from_scale)
	node.modulate.a = 0.0
	var t := node.create_tween()
	t.tween_interval(delay)
	t.tween_property(node, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(node, "modulate:a", 1.0, 0.18)

static func pulse(node: CanvasItem, amount: float = 0.05, period: float = 1.1) -> Tween:
	if node is Control:
		(node as Control).pivot_offset = (node as Control).size * 0.5
	var t := node.create_tween().set_loops()
	t.tween_property(node, "scale", Vector2.ONE * (1.0 + amount), period * 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(node, "scale", Vector2.ONE, period * 0.5).set_trans(Tween.TRANS_SINE)
	return t

static func bounce(node: CanvasItem, amount: float = 0.18) -> void:
	if node is Control:
		(node as Control).pivot_offset = (node as Control).size * 0.5
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector2.ONE * (1.0 + amount), 0.08)
	t.tween_property(node, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Short abbreviated number: 950, 12.4K, 3.1M, 45B.
static func num(v: float) -> String:
	var a: float = absf(v)
	if a < 1000.0:
		return str(int(ceil(v - 0.0001))) if v > 0.0 else "0"
	var units := ["K", "M", "B", "T", "aa", "ab", "ac"]
	var i := -1
	while a >= 1000.0 and i < units.size() - 1:
		a /= 1000.0
		i += 1
	var s := ("%.1f" % a) if a < 100.0 else str(int(a))
	if s.ends_with(".0"):
		s = s.substr(0, s.length() - 2)
	return s + units[i]

static func commas(v: int) -> String:
	var s := str(abs(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out
