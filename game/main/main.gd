## Root of the game: world stage, screen host, dialog overlay, transitions and toasts.
extends Node

var stage: Node2D
var _fade: ColorRect
var _toast_box: VBoxContainer

func _ready() -> void:
	if OS.is_debug_build():
		print("BLOBFALL_BOOT main_ready_ms=%d" % Time.get_ticks_msec())
	Game.main = self
	get_tree().set_auto_accept_quit(false)
	get_tree().set_quit_on_go_back(false)

	stage = Node2D.new()
	stage.name = "Stage"
	add_child(stage)
	Game.stage = stage
	_place_stage()
	get_viewport().size_changed.connect(_place_stage)

	var ui := CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var host := Control.new()
	host.name = "Screens"
	host.set_anchors_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(host)
	Game.screen_host = host

	var ov := CanvasLayer.new()
	ov.layer = 20
	add_child(ov)
	var overlay := Control.new()
	overlay.name = "Overlay"
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(overlay)
	Game.overlay = overlay

	var fxl := CanvasLayer.new()
	fxl.layer = 30
	add_child(fxl)
	var fx := Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxl.add_child(fx)
	Game.fx_layer = fx

	_toast_box = VBoxContainer.new()
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_toast_box.add_theme_constant_override("separation", 12)
	fx.add_child(_toast_box)

	_fade = ColorRect.new()
	_fade.color = Color(0.10, 0.06, 0.24, 1.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(_fade)

	# Embedded (Android): the native app shows every menu; Godot idles until a battle starts.
	if Game.embedded():
		Game.goto("idle", {}, false)
		_fade.color.a = 0.0
		Bridge.notify_ready()
		return
	# QA launch overrides (desktop: -- --qa-screen battle --level 12)
	var first := Game.arg("qa-screen", "battle")
	var params := {"level": int(Game.arg("level", str(Save.current_level()))), "mode": Game.arg("mode", "level")}
	if not Game.SCREENS.has(first):
		first = "battle"
	Game.goto(first, params, false)
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.35)
	# QA: save a screenshot after N seconds and quit (desktop visual checks)
	if Game.args.has("snap"):
		await get_tree().create_timer(float(Game.arg("snap-after", "4"))).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(Game.arg("snap"))
		get_tree().quit()

## The world is 1080×1920 with the ground near the bottom; taller screens show more sky.
func _place_stage() -> void:
	var vs := get_viewport().get_visible_rect().size
	stage.position = Vector2((vs.x - 1080.0) * 0.5, vs.y - 1920.0)

func fade_out(sec: float) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, sec)
	await t.finished

func fade_in(sec: float) -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 0.0, sec)
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE

func toast(text: String, icon: String = "") -> void:
	var t := UIKit.toast(text, icon)
	_toast_box.position.y = Game.safe_top() + 150
	_toast_box.size.x = Game.view_size().x
	_toast_box.add_child(t)
