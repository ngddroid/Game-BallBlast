## PLAY tab (papercraft): a cream title card (level + planet), the paper level path for this row of 10
## (boss at the end), the live planet diorama in the middle, then the big PLAY button and three paper
## tiles: MODES (Daily / Endless / Boss Rush), the next upgrade, and REWARDS (daily gift, free chest,
## coin factory).
extends Control

var home

func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var w := size.x
	var h := size.y
	var lvl := Save.current_level()
	# title card
	var card := TitleCard.new()
	card.level = lvl
	card.size = Vector2(minf(w - 120.0, 720.0), 168)
	card.position = Vector2((w - card.size.x) * 0.5, 0)
	add_child(card)
	UIKit.pop_in(card, 0.03, 0.7)
	# level path
	var path := LevelPath.new()
	path.level = lvl
	path.size = Vector2(minf(w - 60.0, 1000.0), 150)
	path.position = Vector2((w - path.size.x) * 0.5, 196)
	add_child(path)
	UIKit.pop_in(path, 0.1, 0.8)
	# PLAY
	var play := UIKit.button("PLAY", "pink", Vector2(minf(w - 160.0, 780.0), 190), "play", 92)
	play.set_sub("LEVEL %s" % UIKit.commas(lvl))
	play.position = Vector2((w - play.size.x) * 0.5, h - 452)
	play.pressed.connect(func(): Game.goto("battle", {"level": lvl}))
	add_child(play)
	play.shine_loop(2.4)
	UIKit.pop_in(play, 0.15, 0.6)
	# tiles
	var tw := (minf(w - 60.0, 1000.0) - 40.0) / 3.0
	var x0 := (w - (tw * 3.0 + 40.0)) * 0.5
	var ty := h - 232.0
	var modes := _tile("MODES", "target", "blue", _modes_hint(), tw)
	modes.position = Vector2(x0, ty)
	modes.pressed.connect(_open_modes)
	if Daily.unlocked() and not Daily.done_today():
		modes.set_badge(true)
	add_child(modes)
	var tip := Upgrades.best_tip()
	var key: String = tip["key"]
	var cost := Upgrades.cost(key)
	var up := _tile(str(tip["name"]).to_upper() + " +1", "lightning", "gold" if Save.coins() >= cost else "grey", UIKit.num(cost) + " coins", tw)
	up.position = Vector2(x0 + tw + 20.0, ty)
	up.sound = "upgrade"
	up.pressed.connect(func():
		if Upgrades.buy(key):
			Bridge.haptic("select")
			home.refresh()
			_rebuild()
		else:
			Dialogs.not_enough("coins"))
	add_child(up)
	var rewards := _tile("REWARDS", "gift", "purple", _rewards_hint(), tw)
	rewards.position = Vector2(x0 + (tw + 20.0) * 2.0, ty)
	rewards.pressed.connect(_open_rewards)
	if _reward_ready():
		rewards.set_badge(true)
	add_child(rewards)
	for i in 3:
		UIKit.pop_in(get_child(get_child_count() - 3 + i), 0.2 + i * 0.05, 0.8)
	await get_tree().process_frame
	if is_instance_valid(play):
		UIKit.pulse(play, 0.025, 1.4)

func _tile(text: String, icon_name: String, style: String, sub: String, w: float) -> CandyButton:
	var b := UIKit.button(text, style, Vector2(w, 176), icon_name, 40)
	b.set_sub(sub)
	return b

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	build()

func _hm(sec: int) -> String:
	var hh := sec / 3600
	var m := (sec % 3600) / 60
	return "%dh%02d" % [hh, m] if hh > 0 else "%dm" % max(m, 1)

func _modes_hint() -> String:
	if Daily.unlocked() and not Daily.done_today():
		return "Daily ready!"
	var n := int(Daily.unlocked()) + int(Endless.unlocked()) + int(BossRush.unlocked())
	return "%d of 3 open" % n

func _reward_ready() -> bool:
	return Missions.login_index() >= 0 or Rewards.free_chest_ready() or Rewards.factory_amount() >= 50

func _rewards_hint() -> String:
	if _reward_ready():
		return "Ready!"
	return "Chest " + _hm(Rewards.free_chest_left())

# ---------------------------------------------------------------- dialogs

func _open_modes() -> void:
	var d := DialogBase.new()
	d.build("GAME MODES", 900, "blue")
	d.add(_mode_row("DAILY CHALLENGE", "target", Daily.unlocked(), 12,
		("Done today, come back tomorrow" if Daily.done_today() else "A new hand-picked level every day") if Daily.unlocked() else "",
		func():
			Game.pop_dialog(d)
			_daily()))
	d.add(_mode_row("ENDLESS STORM", "flame", Endless.unlocked(), 15, "How long can you last?", func():
		Game.pop_dialog(d)
		_endless()))
	d.add(_mode_row("BOSS RUSH", "crown", BossRush.unlocked(), 30, "Beat the bosses back to back", func():
		Game.pop_dialog(d)
		_bossrush()))
	var close := UIKit.button("CLOSE", "white", Vector2(360, 110))
	close.pressed.connect(func(): Game.pop_dialog(d))
	d.add(DialogBase.row([close]))
	Game.push_dialog(d)
	d.finish_layout()

func _mode_row(title: String, icon_name: String, open: bool, unlock_at: int, sub: String, cb: Callable) -> Control:
	var b := UIKit.button(title, "gold" if open else "grey", Vector2(780, 150), icon_name if open else "lock", 44)
	b.set_sub(sub if open else "Unlocks at Level %d" % unlock_at)
	b.pressed.connect(cb)
	return DialogBase.row([b])

func _open_rewards() -> void:
	var d := DialogBase.new()
	d.build("REWARDS", 900, "purple")
	var gift_ready := Missions.login_index() >= 0
	var g := UIKit.button("DAILY GIFT", "pink" if gift_ready else "grey", Vector2(780, 150), "calendar", 44)
	g.set_sub("Ready to claim!" if gift_ready else "Claimed today")
	if gift_ready:
		g.set_badge(true)
	g.pressed.connect(func():
		Game.pop_dialog(d)
		if gift_ready:
			DailyGift.open(home)
		else:
			Game.toast("Come back tomorrow for the next gift", "calendar"))
	d.add(DialogBase.row([g]))
	var chest_ready := Rewards.free_chest_ready()
	var c := UIKit.button("FREE CHEST", "gold" if chest_ready else "grey", Vector2(780, 150), "chest_wood", 44)
	c.set_sub("Open now!" if chest_ready else "Next in " + _hm(Rewards.free_chest_left()))
	if chest_ready:
		c.set_badge(true)
	c.pressed.connect(func():
		Game.pop_dialog(d)
		_free_chest())
	d.add(DialogBase.row([c]))
	var fac := Rewards.factory_amount()
	var f := UIKit.button("COIN FACTORY", "green" if fac >= 50 else "grey", Vector2(780, 150), "factory", 44)
	f.set_sub("%s coins waiting" % UIKit.num(fac))
	f.pressed.connect(func():
		Game.pop_dialog(d)
		_factory())
	d.add(DialogBase.row([f]))
	var close := UIKit.button("CLOSE", "white", Vector2(360, 110))
	close.pressed.connect(func(): Game.pop_dialog(d))
	d.add(DialogBase.row([close]))
	Game.push_dialog(d)
	d.finish_layout()

func _free_chest() -> void:
	if not Rewards.free_chest_ready():
		Game.toast("Next free chest in " + _hm(Rewards.free_chest_left()), "clock")
		return
	var items := Rewards.open_free_chest()
	Dialogs.reward("FREE CHEST", items, "chest_wood_open")
	home.refresh()
	_rebuild()

func _factory() -> void:
	var a := Rewards.factory_claim()
	if a <= 0:
		Game.toast("The Coin Factory is still working…", "factory")
		return
	Audio.play("coin_burst")
	Game.toast("+%s coins from the factory!" % UIKit.commas(a), "coin")
	home.refresh()
	_rebuild()

func _daily() -> void:
	if not Daily.unlocked():
		Game.toast("Daily Challenge unlocks at Level 12", "lock")
		return
	if Daily.done_today():
		Game.toast("Today's challenge is done. Come back tomorrow!", "check")
		return
	Game.goto("battle", {"mode": "daily", "level": 0})

func _endless() -> void:
	if not Endless.unlocked():
		Game.toast("Endless Storm unlocks at Level 15", "lock")
		return
	Game.goto("battle", {"mode": "endless", "level": 0})

func _bossrush() -> void:
	if not BossRush.unlocked():
		Game.toast("Boss Rush unlocks at Level 30", "lock")
		return
	Game.goto("battle", {"mode": "bossrush", "level": 0})


## Cream paper card: "LEVEL 24 · DAY" in coral caps over the planet (or boss) name in ink.
class TitleCard extends Control:
	var level := 1
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var box := UIKit.candy_box("white", false)
		draw_style_box(box, Rect2(Vector2(-14, -8), size + Vector2(28, 28)))
		var boss := Difficulty.is_boss(level)
		var top := "LEVEL %s  ·  %s" % [UIKit.commas(level), "BOSS" if boss else Difficulty.TOD_NAMES[Difficulty.tod(level)].to_upper()]
		var name: String = BattleSim.BOSS_NAMES[Difficulty.boss_kind(level)] if boss else Difficulty.planet_name(level)
		var fb := UIKit.font("body", 900)
		var fd := UIKit.font("display")
		var ink := Color(UIKit.INK)
		var accent := Color("#FF6B5B")
		var s1 := 30
		var w1 := fb.get_string_size(top, HORIZONTAL_ALIGNMENT_LEFT, -1, s1).x
		draw_string(fb, Vector2((size.x - w1) * 0.5, 52), top, HORIZONTAL_ALIGNMENT_LEFT, -1, s1, accent)
		var s2 := 74
		var w2 := fd.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x
		while w2 > size.x - 60.0 and s2 > 40:
			s2 -= 4
			w2 = fd.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, s2).x
		draw_string(fd, Vector2((size.x - w2) * 0.5, 132), name, HORIZONTAL_ALIGNMENT_LEFT, -1, s2, ink)


## Paper level path for the current row of 10: done (teal, check), current (coral, number, gently
## bobbing), upcoming (cream, number), boss (mustard, crown). Dashed stitching joins the chips.
class LevelPath extends Control:
	var level := 1
	var _t := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		draw_style_box(UIKit.candy_box("white", false), Rect2(Vector2(-14, -8), size + Vector2(28, 28)))
		var first := (Difficulty.row(level) - 1) * 10 + 1
		var n := 10
		var x0 := 64.0
		var x1 := size.x - 64.0
		var y := size.y * 0.42
		var fd := UIKit.font("display")
		var ink := Color(UIKit.INK)
		# stitching
		var sx := x0
		while sx < x1:
			draw_line(Vector2(sx, y), Vector2(minf(sx + 14.0, x1), y), Color("#D9CCB3"), 4.0, true)
			sx += 24.0
		for i in n:
			var l := first + i
			var x := lerpf(x0, x1, float(i) / float(n - 1))
			var boss := i == n - 1
			var done := Save.is_done(l)
			var cur := l == level
			var half := 38.0 if cur else (34.0 if boss else 27.0)
			var bob := sin(_t * 3.0) * 4.0 if cur else 0.0
			var r := Rect2(Vector2(x - half, y - half + bob), Vector2(half * 2.0, half * 2.0))
			var style := "white"
			if done:
				style = "green"
			elif cur:
				style = "pink"
			elif boss:
				style = "gold"
			UIKit.paper_chip(self, r, style, 18.0 if cur else 14.0)
			if boss and not cur:
				var ct := GameIcon.texture("crown")
				if ct:
					draw_texture_rect(ct, Rect2(r.get_center() - Vector2(24, 26), Vector2(48, 48)), false)
			elif done and not cur:
				var ck := GameIcon.texture("check")
				if ck:
					draw_texture_rect(ck, Rect2(r.get_center() - Vector2(18, 20), Vector2(36, 36)), false)
			else:
				var t := str(l)
				var fs := 34 if cur else 24
				if l >= 1000:
					fs -= 8
				var tw := fd.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				var col := Color("#FFF8EC") if cur else ink
				var p := Vector2(r.get_center().x - tw * 0.5, r.get_center().y + fs * 0.32)
				if cur:
					draw_string_outline(fd, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("#8A2E25"))
				draw_string(fd, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
		var fb := UIKit.font("body", 800)
		var label := "BOSS AT LEVEL %s" % UIKit.commas(first + 9)
		var lw := fb.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(fb, Vector2((size.x - lw) * 0.5, size.y - 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(UIKit.theme()["ink2"]))
