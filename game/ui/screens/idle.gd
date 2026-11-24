## Embedded mode: what Godot shows while the native menus are on screen. Nothing to draw, so the
## engine runs at a low frame rate and never writes the save (the native app owns it).
extends Control

func setup(_p: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Save.writer = false
	Audio.music("")
	Audio.laser(false)
	Audio.fever(false)
	Engine.max_fps = 10
	OS.low_processor_usage_mode = true
	var bg := ColorRect.new()
	bg.color = Color("#FFE7C2")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	Game.stage.visible = false

func on_exit() -> void:
	Game.stage.visible = true
	OS.low_processor_usage_mode = false

func on_back() -> bool:
	return true
