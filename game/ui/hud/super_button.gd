## Super ability button: charge ring, glows and bounces when ready. It takes no input itself: the battle screen
## calls try_press() on every touch-down, so the finger that presses it keeps steering (nothing is swallowed).
class_name SuperButton
extends Control

signal pressed

var charge := 0.0
var active := false
var _t := 0.0
var _ready_seen := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pivot_offset = size * 0.5

func _process(delta: float) -> void:
	_t += delta
	if charge >= 1.0 and not _ready_seen:
		_ready_seen = true
		UIKit.bounce(self, 0.25)
	elif charge < 1.0:
		_ready_seen = false
	queue_redraw()

## Fires when `p` (screen position) is inside a generous hit circle and the Super is charged.
func try_press(p: Vector2) -> bool:
	if not visible or charge < 1.0 or active:
		return false
	var c := global_position + size * 0.5
	if p.distance_to(c) > size.x * 0.75:
		return false
	pressed.emit()
	UIKit.bounce(self, 0.2)
	return true

func _draw() -> void:
	var c := size * 0.5
	var r := size.x * 0.42
	var ready := charge >= 1.0
	if ready:
		var g := 0.6 + 0.4 * sin(_t * 6.0)
		draw_texture_rect(BattleView.GLOW, Rect2(c - Vector2(r, r) * 1.9, Vector2(r, r) * 3.8), false, Color(1.0, 0.4, 0.85, 0.7 * g))
	draw_circle(c, r + 8, Color("#2B2340"))
	draw_circle(c, r, Color("#F27BAA") if ready else Color("#4A2B8A"))
	draw_circle(c + Vector2(-r * 0.3, -r * 0.35), r * 0.3, Color(1, 1, 1, 0.25))
	draw_arc(c, r + 2, -PI * 0.5, -PI * 0.5 + TAU * clampf(charge, 0.0, 1.0), 48, Color("#FFC23D"), 10, true)
	VectorIcons.draw_icon(self, "lightning", Rect2(c - Vector2(r, r) * 0.7, Vector2(r, r) * 1.4), Color.WHITE if ready else Color(1, 1, 1, 0.5))
	if ready:
		var f := UIKit.font("display")
		var tw := f.get_string_size("SUPER", HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		draw_string_outline(f, Vector2(c.x - tw * 0.5, -10), "SUPER", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color("#2B2340"))
		draw_string(f, Vector2(c.x - tw * 0.5, -10), "SUPER", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
