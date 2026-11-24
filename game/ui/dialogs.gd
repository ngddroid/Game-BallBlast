## All game dialogs: pause, revive, win, lose, new-Gloob intro, locked level (watch ad),
## confirmations, rewards and "not enough coins".
class_name Dialogs
extends RefCounted

static func _new(title: String, width := 900.0, ribbon := "pink") -> DialogBase:
	var d := DialogBase.new()
	d.build(title, width, ribbon)
	return d

static func _show(d: DialogBase) -> DialogBase:
	Game.push_dialog(d)
	d.finish_layout()
	return d

static func _close(d: DialogBase) -> void:
	Game.pop_dialog(d)

# ---------------------------------------------------------------- battle

static func pause_menu(screen) -> void:
	var d := _new("PAUSED", 820, "purple")
	d.on_back_cb = func():
		_close(d)
		screen.resume()
	d.add(_toggles_row())
	var resume := UIKit.button("RESUME", "gold", Vector2(560, 140), "play")
	resume.pressed.connect(func():
		_close(d)
		screen.resume())
	d.add(_centered(resume))
	var restart := UIKit.button("RESTART", "blue", Vector2(270, 110))
	restart.pressed.connect(func():
		_close(d)
		screen.restart())
	var home := UIKit.button("HOME", "purple", Vector2(270, 110))
	home.pressed.connect(func():
		_close(d)
		Game.goto("home"))
	d.add(DialogBase.row([restart, home]))
	_show(d)

static func _toggles_row() -> HBoxContainer:
	var items := []
	for spec in [["music", "music"], ["sfx", "sound"], ["vibration", "vibration"]]:
		var key: String = spec[0]
		var on: bool = float(Save.setting(key, 1.0)) > 0.0
		var b := UIKit.button("", "blue" if on else "grey", Vector2(130, 120), spec[1])
		b.pressed.connect(func():
			var now_on: bool = float(Save.setting(key, 1.0)) > 0.0
			if key == "vibration":
				Save.set_setting(key, 0 if now_on else 1)
			else:
				Save.set_setting(key, 0.0 if now_on else 0.85)
			b.set_style("grey" if now_on else "blue"))
		items.append(b)
	return DialogBase.row(items, 30)

static func _centered(c: Control) -> HBoxContainer:
	return DialogBase.row([c])

static func revive_offer(screen) -> void:
	var d := _new("REVIVE?", 820, "pink")
	d.dismissable = false
	var heart := UIKit.icon("heart", 150)
	d.add(_centered(heart))
	UIKit.pulse(heart, 0.1, 0.8)
	d.add(UIKit.body("Keep your progress: %d%% cleared!" % int(screen.view.sim.progress() * 100.0), 38))
	var go_lose := func():
		_close(d)
		screen._finish(false)
	d.on_back_cb = go_lose
	if Save.gems() >= Progress.REVIVE_GEMS:
		var b := UIKit.button("REVIVE", "pink", Vector2(560, 140), "heart")
		b.set_sub("%d" % Progress.REVIVE_GEMS, "gem")
		b.pressed.connect(func():
			if Save.spend("gems", Progress.REVIVE_GEMS):
				_close(d)
				screen.revive())
		d.add(_centered(b))
	if Bridge.ads_available():
		var ad := UIKit.button("WATCH AD", "green", Vector2(560, 130), "play")
		ad.pressed.connect(func():
			Bridge.show_rewarded("revive", "")
			var cb := func(_p, _pl, rewarded):
				if rewarded:
					_close(d)
					screen.revive()
			Bridge.ad_finished.connect(cb, CONNECT_ONE_SHOT))
		d.add(_centered(ad))
	var no := UIKit.button("NO THANKS", "grey", Vector2(400, 100))
	no.pressed.connect(go_lose)
	d.add(_centered(no))
	_show(d)

static func win_panel(screen, res: Dictionary) -> void:
	var title := "LEVEL COMPLETE!"
	if res.get("boss", false):
		title = "BOSS DEFEATED!"
	match res["mode"]:
		"daily":
			title = "CHALLENGE WON!"
		"bossrush":
			title = "RUSH COMPLETE!"
	var d := _new(title, 900, "gold")
	d.dismissable = false
	d.on_back_cb = func():
		_close(d)
		Game.goto("home")
	var zippy := _zippy("cheer", 230)
	d.add(_centered(zippy))
	if res["mode"] == "level":
		var stars := StarRow.new()
		stars.mask = res["stars"]
		stars.custom_minimum_size = Vector2(760, 210)
		d.add(stars)
	var coins_row := _amount_row("coin", res["coins"], 64)
	d.add(coins_row)
	if res["gems"] > 0:
		d.add(_amount_row("gem", res["gems"], 52))
	if res.get("best", false):
		d.add(UIKit.label("NEW BEST!", 54, Color("#FFC23D")))
	var next := UIKit.button("NEXT", "gold", Vector2(600, 150), "play")
	next.shine_loop()
	if res["mode"] == "level":
		next.pressed.connect(func():
			_close(d)
			Game.goto("battle", {"level": int(res.get("next_level", res["level"] + 1))}))
	else:
		next.set_text("CONTINUE")
		next.pressed.connect(func():
			_close(d)
			Game.goto("home"))
	d.add(_centered(next))
	var replay := UIKit.button("REPLAY", "blue", Vector2(280, 110))
	replay.pressed.connect(func():
		_close(d)
		screen.restart())
	var home := UIKit.button("HOME", "purple", Vector2(280, 110))
	home.pressed.connect(func():
		_close(d)
		Game.goto("home"))
	d.add(DialogBase.row([replay, home]))
	_show(d)
	var conf := Confetti.new()
	d.add_child(conf)

static func lose_panel(screen, res: Dictionary) -> void:
	var title := "SO CLOSE!"
	if res["mode"] == "endless":
		title = "WAVE %d" % int(res.get("wave", 0))
	var d := _new(title, 880, "pink")
	d.dismissable = false
	d.on_back_cb = func():
		_close(d)
		Game.goto("home")
	var ring := ProgressRing.new()
	ring.value = res["progress"]
	ring.custom_minimum_size = Vector2(260, 260)
	if res["mode"] == "level":
		d.add(_centered(ring))
	else:
		d.add(_centered(_zippy("sad", 200)))
	d.add(_amount_row("coin", res["coins"], 56))
	if res.get("best", false):
		d.add(UIKit.label("NEW BEST!", 50, Color("#FFC23D")))
	if res["mode"] == "level":
		var tip := Upgrades.best_tip()
		if not tip.is_empty():
			var tipbox := UIKit.panel("sky", 36, 6)
			tipbox.custom_minimum_size = Vector2(780, 150)
			var r := HBoxContainer.new()
			r.alignment = BoxContainer.ALIGNMENT_CENTER
			r.add_theme_constant_override("separation", 20)
			r.add_child(UIKit.icon("garage", 80))
			var l := UIKit.body("Tip: upgrade %s to hit harder!" % tip["name"], 32)
			l.custom_minimum_size = Vector2(380, 0)
			r.add_child(l)
			var up := UIKit.button("UPGRADE", "green", Vector2(240, 100), "", 32)
			up.pressed.connect(func():
				_close(d)
				Game.goto("home", {"tab": "garage"}))
			r.add_child(up)
			tipbox.add_content(r, Vector2(20, 14))
			d.add(tipbox)
	var retry := UIKit.button("RETRY", "gold", Vector2(600, 150))
	retry.shine_loop()
	retry.pressed.connect(func():
		_close(d)
		screen.restart())
	d.add(_centered(retry))
	var home := UIKit.button("HOME", "purple", Vector2(300, 110))
	home.pressed.connect(func():
		_close(d)
		Game.goto("home"))
	d.add(_centered(home))
	_show(d)

static func intro_card(intro: Dictionary) -> void:
	var screen = Game.current
	if screen and screen.has_method("open_pause"):
		screen.view.paused = true
	var info := Intros.info(intro)
	var d := _new("NEW!", 860, "blue")
	if intro.get("kind", "") == "type":
		var preview := IntroPreview.new()
		preview.intro = intro
		preview.custom_minimum_size = Vector2(760, 300)
		d.add(preview)
	else:
		d.add(_centered(_zippy("wow", 280)))
	d.add(UIKit.label(info["name"], 64, Color("#FFC23D")))
	var body := UIKit.body(info["desc"], 36)
	body.custom_minimum_size = Vector2(760, 0)
	d.add(body)
	var ok := UIKit.button("GOT IT!", "gold", Vector2(480, 140))
	var go := func():
		_close(d)
		if screen and is_instance_valid(screen) and screen.view:
			screen.view.paused = false
	ok.pressed.connect(go)
	d.on_back_cb = go
	d.add(_centered(ok))
	_show(d)

# ---------------------------------------------------------------- menus

static func unlock_level(level: int) -> void:
	var d := _new("LEVEL %d" % level, 860, "purple")
	d.add(_centered(UIKit.icon("lock", 140)))
	var first_open := Save.current_level()
	if Bridge.ads_available():
		d.add(UIKit.body("Watch a short ad to unlock this level right now.", 38))
		var ad := UIKit.button("WATCH AD", "green", Vector2(600, 150), "play")
		ad.shine_loop()
		ad.pressed.connect(func():
			Bridge.show_rewarded("unlock_level", str(level))
			var cb := func(_p, payload, rewarded):
				if rewarded and int(payload) == level:
					Save.unlock(level)
					Save.flush()
					_close(d)
					Game.toast("Level %d unlocked!" % level, "check")
					Game.goto("battle", {"level": level})
			Bridge.ad_finished.connect(cb, CONNECT_ONE_SHOT))
		d.add(_centered(ad))
	else:
		d.add(UIKit.body("Finish Level %d first to keep travelling the Star Route." % first_open, 38))
		var play := UIKit.button("PLAY LEVEL %d" % first_open, "gold", Vector2(620, 150), "play")
		play.pressed.connect(func():
			_close(d)
			Game.goto("battle", {"level": first_open}))
		d.add(_centered(play))
	var close := UIKit.button("CLOSE", "grey", Vector2(320, 100))
	close.pressed.connect(func(): _close(d))
	d.add(_centered(close))
	_show(d)

static func confirm(title: String, text: String, yes: String, on_yes: Callable, style := "red") -> void:
	var d := _new(title, 860, style)
	var b := UIKit.body(text, 38)
	b.custom_minimum_size = Vector2(760, 0)
	d.add(b)
	var y := UIKit.button(yes, style, Vector2(330, 120))
	y.pressed.connect(func():
		_close(d)
		on_yes.call())
	var n := UIKit.button("CANCEL", "grey", Vector2(330, 120))
	n.pressed.connect(func(): _close(d))
	d.add(DialogBase.row([n, y]))
	_show(d)

static func not_enough(currency: String) -> void:
	var d := _new("NOT ENOUGH", 820, "red")
	d.add(_centered(UIKit.icon("coin" if currency == "coins" else "gem", 130)))
	var t := "Win levels, finish quests and claim the Coin Factory to earn more coins." if currency == "coins" else "Gems come from bosses, quests, achievements and the daily gift."
	var b := UIKit.body(t, 36)
	b.custom_minimum_size = Vector2(720, 0)
	d.add(b)
	var play := UIKit.button("PLAY", "gold", Vector2(420, 130), "play")
	play.pressed.connect(func():
		_close(d)
		Game.goto("battle", {"level": Save.current_level()}))
	d.add(_centered(play))
	_show(d)
	Audio.play("ui_error")

static func reward(title: String, items: Dictionary, icon_name: String = "chest_gold_open") -> void:
	var d := _new(title, 820, "gold")
	var ic := UIKit.icon(icon_name, 200)
	d.add(_centered(ic))
	UIKit.bounce(ic, 0.3)
	if items.get("coins", 0) > 0:
		d.add(_amount_row("coin", items["coins"], 60))
	if items.get("gems", 0) > 0:
		d.add(_amount_row("gem", items["gems"], 52))
	var ok := UIKit.button("COLLECT", "green", Vector2(460, 140))
	ok.pressed.connect(func(): _close(d))
	d.add(_centered(ok))
	_show(d)
	Audio.play("chest_open")
	Audio.play("reward_claim")
	d.add_child(Confetti.new())

static func info(title: String, text: String, icon_name := "info") -> void:
	var d := _new(title, 860, "blue")
	d.add(_centered(UIKit.icon(icon_name, 120)))
	var b := UIKit.body(text, 36)
	b.custom_minimum_size = Vector2(760, 0)
	d.add(b)
	var ok := UIKit.button("OK", "gold", Vector2(360, 120))
	ok.pressed.connect(func(): _close(d))
	d.add(_centered(ok))
	_show(d)

# ---------------------------------------------------------------- pieces

static func _amount_row(icon_name: String, amount: int, size: int) -> HBoxContainer:
	var l := UIKit.label("+0", size, Color.WHITE)
	var r := DialogBase.row([UIKit.icon(icon_name, size * 1.3), l], 14)
	var t := l.create_tween()
	t.tween_interval(0.5)
	t.tween_method(func(v: float):
		var nv := int(v)
		if l.text != "+" + UIKit.commas(nv):
			l.text = "+" + UIKit.commas(nv)
			Audio.play("countup", 1.0 + v / max(amount, 1) * 0.5, -6.0), 0.0, float(amount), 0.9)
	return r

static func _zippy(mood: String, size: float) -> Control:
	var path := "res://assets/sprites/zippy/zippy_%s.png" % mood
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(size, size)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t := tr.create_tween().set_loops()
		tr.pivot_offset = Vector2(size, size) * 0.5
		t.tween_property(tr, "rotation", 0.06, 0.5).set_trans(Tween.TRANS_SINE)
		t.tween_property(tr, "rotation", -0.06, 0.5).set_trans(Tween.TRANS_SINE)
		return tr
	var z := ZippyDrawn.new()
	z.mood = mood
	z.custom_minimum_size = Vector2(size, size)
	return z
