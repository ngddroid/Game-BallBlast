## Three level stars (Clear · Flawless · Speedy) that fly in one by one.
class_name StarRow
extends Control

var mask := 0
var _shown := [0.0, 0.0, 0.0]
const NAMES := ["CLEAR", "FLAWLESS", "SPEEDY"]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var t := create_tween()
		t.tween_interval(0.35 + i * 0.32)
		t.tween_method(func(v): _shown[i] = v; queue_redraw(), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if mask & (1 << i):
			t.tween_callback(func():
				Audio.play("star_%d" % (i + 1))
				Bridge.haptic("select"))

func _draw() -> void:
	var w := size.x / 3.0
	var f := UIKit.font("display")
	for i in 3:
		var got := (mask & (1 << i)) != 0
		var c := Vector2(w * (i + 0.5), size.y * 0.42 - (16.0 if i == 1 else 0.0))
		var s: float = _shown[i]
		var r := 70.0 * s * (1.12 if i == 1 else 1.0)
		if r > 1.0:
			if got:
				draw_texture_rect(BattleView.GLOW, Rect2(c - Vector2(r, r) * 1.8, Vector2(r, r) * 3.6), false, Color(1, 0.85, 0.3, 0.5))
			VectorIcons.draw_icon(self, "star" if got else "star_empty", Rect2(c - Vector2(r, r) * 1.2, Vector2(r, r) * 2.4))
		var fs := 30
		var tw := f.get_string_size(NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := Vector2(c.x - tw * 0.5, size.y - 8)
		draw_string_outline(f, p, NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("#2B2340"))
		draw_string(f, p, NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE if got else Color("#9A8E78"))
