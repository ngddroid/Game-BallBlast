## Talks to the Android host (Kotlin plugin "BlastBridge"). On desktop every call has a
## safe fallback so the game runs in the editor and in headless tools.
extends Node

signal ad_finished(placement: String, payload: String, rewarded: bool)
## Commands from the native app (start, pause, resume, restart, quit, revive, decline_revive, super, settings).
signal command(name: String, payload: Dictionary)

var _android: Object = null
var _debug_desktop_ads := true

func _ready() -> void:
	if Engine.has_singleton("BlastBridge"):
		_android = Engine.get_singleton("BlastBridge")
		_android.connect("ad_result", _on_ad_result)
		_android.connect("command", _on_command)

func is_android() -> bool:
	return _android != null

## Debug build = Godot debug library (godot-debug) or running from the editor/desktop.
func is_debug() -> bool:
	if _android:
		return bool(_android.isDebugBuild())
	return OS.is_debug_build()

func app_version() -> String:
	if _android:
		return str(_android.appVersion())
	return "1.0.0-dev"

func ads_available() -> bool:
	if _android:
		return bool(_android.adsAvailable())
	return _debug_desktop_ads and OS.is_debug_build()

## Rewarded ad; the answer comes through `ad_finished`.
func show_rewarded(placement: String, payload: String = "") -> void:
	if _android:
		_android.showRewarded(placement, payload)
	else:
		# Desktop: pretend the ad played after a short delay.
		get_tree().create_timer(0.6).timeout.connect(func(): ad_finished.emit(placement, payload, ads_available()))

func _on_command(name: String, payload: String) -> void:
	var p = JSON.parse_string(payload) if payload != "" else {}
	command.emit.call_deferred(name, p if typeof(p) == TYPE_DICTIONARY else {})

## Tells the native app the engine is up and waiting for a battle.
func notify_ready() -> void:
	if _android:
		_android.godotReady()

## Live HUD values for the native overlay (sent a few times per second).
func battle_state(d: Dictionary) -> void:
	if _android:
		_android.battleState(JSON.stringify(d))

## One-off battle moments for the native overlay (banner, hurt, boss, intro, revive_offer, paused, finished, closed …).
func battle_event(kind: String, d: Dictionary = {}) -> void:
	if _android:
		_android.battleEvent(kind, JSON.stringify(d))

func _on_ad_result(placement: String, payload: String, rewarded: bool) -> void:
	# Signals from Java arrive on the Godot thread; defer so UI changes happen in idle time.
	ad_finished.emit.call_deferred(placement, payload, rewarded)

## Haptic pulses by intent. Strength follows the Vibration setting (0 off, 1 light, 2 strong).
const HAPTICS := {
	"tap": [12, 60], "select": [16, 90], "hit": [28, 140], "pop": [14, 70], "big": [45, 200],
	"hurt": [70, 255], "win": [60, 160], "boss": [90, 255], "error": [35, 120],
}

var _last_haptic := 0

func haptic(kind: String) -> void:
	var level: int = Save.setting("vibration", 1)
	if level <= 0 or _android == null:
		return
	var now := Time.get_ticks_msec()
	if now - _last_haptic < 45 and kind in ["pop", "tap", "select"]:
		return
	_last_haptic = now
	var h: Array = HAPTICS.get(kind, [15, 80])
	var amp: int = h[1] if level >= 2 else int(h[1] * 0.55)
	var ms: int = h[0] if level >= 2 else int(h[0] * 0.8)
	_android.vibrate(ms, max(1, amp))

func open_legal(page: String) -> void:
	if _android:
		_android.openLegal(page)
	else:
		OS.shell_open(ProjectSettings.globalize_path("res://../app/src/main/assets/legal/%s.html" % page))

## Safe area in physical pixels [top, bottom, left, right]: status bar + camera cutout + navigation bar,
## measured even while the system bars are hidden. Empty on desktop.
func safe_insets() -> PackedInt32Array:
	if _android:
		var v = _android.safeInsets()
		if v is PackedInt32Array and v.size() == 4:
			return v
	return PackedInt32Array()

## Keeps Android's edge-swipe Back gesture out of the bottom [height_px] physical pixels (rover drag strip).
func set_gesture_exclusion(height_px: int) -> void:
	if _android:
		_android.setGestureExclusion(height_px)

func move_to_back() -> void:
	if _android:
		_android.moveToBack()
	else:
		get_tree().quit()
