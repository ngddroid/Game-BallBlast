## Navigation, overlays (dialogs/toasts), back handling and launch arguments.
## Main (main/main.gd) registers its layers here on startup.
extends Node

signal screen_changed(name: String)

## Godot only runs the battle playground; every menu is native Android. "idle" is shown while the menus are up.
const SCREENS := {
	"idle": "res://ui/screens/idle.gd",
	"battle": "res://ui/screens/battle_screen.gd",
}

var main: Node = null
var stage: Node2D = null          # world layer (planet backdrop + battlefield)
var screen_host: Control = null    # current screen
var overlay: Control = null        # dialogs and toasts
var fx_layer: Control = null       # transitions, flying coins
var current: Control = null
var current_name := ""
var dialogs: Array[Control] = []
var args: Dictionary = {}
var _busy := false
var _last_back_ms := -1000
## Gear tried for the current battle (Garage TRY): {"cannon"|"rover"|"side": id}. Set by each "start".
var trial: Dictionary = {}

var _fps_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_parse_args()
	Engine.max_fps = int(Save.setting("fps", 60))
	Bridge.command.connect(_on_command)

## Embedded mode (Android): the native app drives everything; Godot only runs battles.
func embedded() -> bool:
	return Bridge.is_android()

func _on_command(name: String, p: Dictionary) -> void:
	match name:
		"start":
			if bool(p.get("autoplay", false)):
				args["autoplay"] = "1"
			trial = p.get("trial", {}) if typeof(p.get("trial", {})) == TYPE_DICTIONARY else {}
			Save.reload()
			Save.writer = true
			Engine.max_fps = int(Save.setting("fps", 60))
			OS.low_processor_usage_mode = false
			_busy = false
			close_all_dialogs()
			goto("battle", {"level": int(p.get("level", Save.current_level())), "mode": str(p.get("mode", "level"))}, false)
		_:
			if current and current.has_method("on_command"):
				current.on_command(name, p)

## Debug builds log the frame rate to logcat every 2 s (adb logcat -s godot).
func _process(delta: float) -> void:
	if not OS.is_debug_build():
		return
	_fps_t += delta
	if _fps_t >= 2.0:
		_fps_t = 0.0
		print("BLOBFALL_FPS %d screen=%s draw=%d" % [Engine.get_frames_per_second(), current_name, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

func _parse_args() -> void:
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		var k: String = a[i]
		if k.begins_with("--"):
			var v := "1"
			if i + 1 < a.size() and not a[i + 1].begins_with("--"):
				v = a[i + 1]
				i += 1
			args[k.substr(2)] = v
		i += 1

func arg(key: String, fallback := "") -> String:
	return str(args.get(key, fallback))

func view_size() -> Vector2:
	return main.get_viewport().get_visible_rect().size if main else Vector2(1080, 1920)

## Safe area in canvas units. On Android the host reports the status bar + camera cutout (top) and the
## navigation bar (bottom) even while the bars are hidden, so the HUD never slides under the clock or camera.
## Falls back to Godot's display safe area; 0 on desktop.
func safe_top() -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0 or not OS.has_feature("mobile"):
		return 0.0
	var px := float(DisplayServer.get_display_safe_area().position.y)
	var ins := Bridge.safe_insets()
	if ins.size() == 4:
		px = maxf(px, float(ins[0]))
	return clampf(px * view_size().y / float(win.y), 0.0, 260.0)

func safe_bottom() -> float:
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.y <= 0 or not OS.has_feature("mobile"):
		return 0.0
	var px := 0.0
	if safe.size.y > 0:
		px = float(win.y - (safe.position.y + safe.size.y))
	var ins := Bridge.safe_insets()
	if ins.size() == 4:
		px = maxf(px, float(ins[1]))
	return clampf(px * view_size().y / float(win.y), 0.0, 260.0)

func goto(name: String, params: Dictionary = {}, transition := true) -> void:
	if not SCREENS.has(name):
		name = "idle"
	if _busy:
		return
	_busy = true
	close_all_dialogs()
	if transition and current != null:
		await main.fade_out(0.18)
	if current:
		if current.has_method("on_exit"):
			current.on_exit()
		current.queue_free()
		current = null
	for c in stage.get_children():
		c.queue_free()
	var scr: Control = load(SCREENS[name]).new()
	scr.name = name.capitalize()
	scr.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_host.add_child(scr)
	current = scr
	current_name = name
	if scr.has_method("setup"):
		scr.setup(params)
	screen_changed.emit(name)
	if transition:
		await main.fade_in(0.22)
	_busy = false

# ---------------------------------------------------------------- dialogs

func push_dialog(d: Control) -> void:
	overlay.add_child(d)
	dialogs.append(d)

func pop_dialog(d: Control = null) -> void:
	if dialogs.is_empty():
		return
	if d == null:
		d = dialogs.back()
	dialogs.erase(d)
	if is_instance_valid(d):
		if d.has_method("close"):
			d.close()
		else:
			d.queue_free()

func close_all_dialogs() -> void:
	for d in dialogs.duplicate():
		if is_instance_valid(d):
			d.queue_free()
	dialogs.clear()

func toast(text: String, icon: String = "") -> void:
	if main:
		main.toast(text, icon)

# ---------------------------------------------------------------- back

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()

func handle_back() -> void:
	# Embedded: the native app owns Back (it pauses battles itself); ignore anything that reaches Godot.
	if embedded():
		return
	# Android delivers one back press twice (window event + main-loop notification, a few
	# ms apart). Without this the second copy undoes the first (pause opens, then resumes).
	var now := Time.get_ticks_msec()
	if now - _last_back_ms < 150:
		return
	_last_back_ms = now
	if OS.is_debug_build():
		print("BLOBFALL_BACK busy=%s dialogs=%d screen=%s" % [_busy, dialogs.size(), current_name])
	if _busy:
		return
	if not dialogs.is_empty():
		var d: Control = dialogs.back()
		if d.has_method("on_back"):
			d.on_back()
		else:
			pop_dialog(d)
		Audio.play("ui_back")
		return
	if current and current.has_method("on_back") and current.on_back():
		Audio.play("ui_back")
		return
	Bridge.move_to_back()
