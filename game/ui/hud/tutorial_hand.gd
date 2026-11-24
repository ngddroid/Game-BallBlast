## Animated tutorial hint for the Starter Orbit (a hand demonstrating the gesture + text).
class_name TutorialHand
extends Control

var kind := "move"
var _t := 0.0
var _life := 7.0
var _label: Label

const TEXT := {
	"move": "Drag left and right · Hold to blast!",
	"split": "Big Gloobs split into smaller ones!",
	"coins": "Pop Gloobs to grab coins!",
	"hearts": "Dodge! You have hearts now",
	"powerup": "Catch the power-up capsule!",
	"dash": "Double-tap to DASH through danger!",
	"big": "Patience: big ones take longer",
	"chain": "Same color in a row = COMBO coins",
	"fever": "Pop fast to fill FEVER!",
	"boss": "Boss! Watch for the red warnings",
}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vs := Game.view_size()
	_label = UIKit.label(TEXT.get(kind, ""), 46, Color("#FFF6E0"))
	_label.size = Vector2(vs.x, 80)
	_label.position = Vector2(0, vs.y * 0.52)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)
	UIKit.pop_in(_label, 1.6)
	if kind != "move":
		_life = 5.0

func dismiss_soon() -> void:
	_life = min(_life, 2.5)

func _process(delta: float) -> void:
	_t += delta
	_life -= delta
	if _life <= 0.0:
		modulate.a -= delta * 2.0
		if modulate.a <= 0.0:
			queue_free()
	queue_redraw()

func _draw() -> void:
	if kind != "move" and kind != "dash":
		return
	if _t < 1.6:
		return
	var vs := Game.view_size()
	var y := vs.y - 420.0 - Game.safe_bottom()
	var x := vs.x * 0.5 + sin((_t - 1.6) * 2.4) * 260.0
	var tap := kind == "dash" and fmod(_t, 1.0) < 0.3
	draw_circle(Vector2(x, y), 70 if not tap else 90, Color(1, 1, 1, 0.12))
	# simple cartoon hand
	var o := Color("#2B2340")
	var skin := Color("#FFE0C2")
	draw_circle(Vector2(x, y + 40), 44, o)
	draw_circle(Vector2(x, y + 40), 38, skin)
	draw_line(Vector2(x - 6, y + 20), Vector2(x - 6, y - 50), o, 34, true)
	draw_line(Vector2(x - 6, y + 20), Vector2(x - 6, y - 50), skin, 24, true)
	draw_circle(Vector2(x - 6, y - 52), 12, skin)
