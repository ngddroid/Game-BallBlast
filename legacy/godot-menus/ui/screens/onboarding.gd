## First-launch onboarding: 4 live mini-scenes, a big NEXT button and page dots.
## There is deliberately no skip button.
extends Control

const PAGES := [
	["GLOOBS ARE FALLING!", "A cosmic storm is raining wobbly jelly Gloobs onto Zippy's planets."],
	["DRAG & BLAST", "Drag anywhere to move. Hold your finger down to fire. Try it here!"],
	["POP BIG INTO SMALL", "Big Gloobs split into smaller ones. Pop them all for coins!"],
	["UPGRADE · COLLECT · EXPLORE", "Power up your cannon, collect rovers, pets and themes, and travel 10,000 levels."],
]

var _page := 0
var _stage_box: Control
var _scene: Control
var _title: Label
var _text: Label
var _dots: HBoxContainer
var _next: CandyButton

func setup(_p: Dictionary) -> void:
	var vs := Game.view_size()
	var planet := Planet.new()
	planet.view_top = 1920.0 - vs.y
	Game.stage.add_child(planet)
	planet.build(0, 0)
	var top := Game.safe_top()
	var logo_path := "res://assets/sprites/logo/logo.png"
	if ResourceLoader.exists(logo_path):
		var logo := TextureRect.new()
		logo.texture = load(logo_path)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.size = Vector2(620, 190)
		logo.position = Vector2((vs.x - 620) * 0.5, top + 30)
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(logo)
	var card_h := 620.0
	var card_top := vs.y - 50.0 - Game.safe_bottom() - card_h
	_stage_box = Control.new()
	_stage_box.position = Vector2(70, top + 240)
	_stage_box.size = Vector2(vs.x - 140, card_top - 40.0 - (top + 240))
	add_child(_stage_box)
	var card := UIKit.panel("card", 56, 12)
	card.position = Vector2(50, card_top)
	card.size = Vector2(vs.x - 100, card_h)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)
	_title = UIKit.label("", 66, Color("#2B2340"), HORIZONTAL_ALIGNMENT_CENTER, "display", 0)
	_title.size = Vector2(card.size.x - 60, 90)
	_title.position = card.position + Vector2(30, 34)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_title)
	_text = UIKit.body("", 38, Color("#4A5A8C"))
	_text.size = Vector2(card.size.x - 120, 140)
	_text.position = card.position + Vector2(60, 128)
	add_child(_text)
	_dots = HBoxContainer.new()
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots.add_theme_constant_override("separation", 18)
	_dots.size = Vector2(vs.x, 40)
	_dots.position = Vector2(0, card.position.y + 300)
	add_child(_dots)
	_next = UIKit.button("NEXT", "gold", Vector2(620, 160), "play")
	_next.position = Vector2((vs.x - 620) * 0.5, card.position.y + 380)
	_next.pressed.connect(_advance)
	add_child(_next)
	_next.shine_loop()
	Audio.music("music_menu")
	_show_page()

func _show_page() -> void:
	if _scene:
		_scene.queue_free()
	_scene = OnboardScene.new()
	_scene.page = _page
	_scene.size = _stage_box.size
	_stage_box.add_child(_scene)
	UIKit.pop_in(_scene, 0.0, 0.85)
	_title.text = PAGES[_page][0]
	_text.text = PAGES[_page][1]
	UIKit.pop_in(_title, 0.05, 0.6)
	_text.modulate.a = 0.0
	create_tween().tween_property(_text, "modulate:a", 1.0, 0.4).set_delay(0.15)
	for c in _dots.get_children():
		c.queue_free()
	for i in PAGES.size():
		var dot := Dot.new()
		dot.on = i == _page
		dot.custom_minimum_size = Vector2(60 if i == _page else 26, 26)
		_dots.add_child(dot)
	_next.set_text("LET'S BLAST!" if _page == PAGES.size() - 1 else "NEXT")

func _advance() -> void:
	if _page < PAGES.size() - 1:
		_page += 1
		Audio.play("ui_tab")
		_show_page()
	else:
		Save.set_flag("onboarding_done")
		Save.flush()
		Game.goto("battle", {"level": 1})

func on_back() -> bool:
	if _page > 0:
		_page -= 1
		_show_page()
	return true


class Dot extends Control:
	var on := false
	func _draw() -> void:
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(13)
		sb.bg_color = Color("#FF9F43") if on else Color("#C9D6F0")
		draw_style_box(sb, Rect2(Vector2.ZERO, size))


## Twinkling star field for menu backgrounds.
class StarField extends Control:
	var _s := []
	var _t := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 42
		for i in 70:
			_s.append([Vector2(rng.randf(), rng.randf()), rng.randf_range(1.5, 4.0), rng.randf() * TAU])
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		for s in _s:
			var a := 0.35 + 0.35 * sin(_t * 2.0 + s[2])
			draw_circle(s[0] * size, s[1], Color(1, 1, 1, a))
