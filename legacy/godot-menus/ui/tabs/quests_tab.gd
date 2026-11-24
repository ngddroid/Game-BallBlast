## QUESTS tab: 7-day login track, daily missions, achievements and statistics.
extends Control

var home
var _list: VBoxContainer

func build() -> void:
	clip_contents = true
	var w := size.x
	Missions.refresh()
	_list = TabKit.scroll(self, Rect2(0, 0, w, size.y))
	_list.add_child(TabKit.header("DAILY GIFT", w * 0.8, "gold"))
	var track := LoginTrack.new()
	track.custom_minimum_size = Vector2(w, 220)
	_list.add_child(track)
	var idx := Missions.login_index()
	if idx >= 0:
		var b := UIKit.button("CLAIM DAY %d" % (idx + 1), "green", Vector2(520, 130))
		b.shine_loop()
		b.pressed.connect(func():
			var rw := Missions.claim_login()
			_reward_feedback(rw)
			_rebuild())
		_list.add_child(DialogBase.row([b]))
	_list.add_child(TabKit.header("DAILY MISSIONS", w * 0.8, "pink"))
	for m in Save.data["daily"]["missions"]:
		_mission_card(m, w)
	_list.add_child(TabKit.header("ACHIEVEMENTS", w * 0.8, "purple"))
	for d in Achievements.DEFS:
		_achievement_card(d, w)
	_list.add_child(TabKit.header("STATISTICS", w * 0.8, "blue"))
	_list.add_child(_stats(w))
	TabKit.end_pad(_list)

func _rebuild() -> void:
	home.refresh()
	for c in get_children():
		c.queue_free()
	build()

func _reward_feedback(rw: Array) -> void:
	if rw.is_empty():
		return
	match rw[0]:
		"coins":
			Dialogs.reward("DAILY GIFT", {"coins": rw[1]}, "gift")
		"gems":
			Dialogs.reward("DAILY GIFT", {"gems": rw[1]}, "gem")
		"chest":
			Dialogs.reward("DAILY GIFT", Rewards.chest_contents("chest_gold"), "chest_gold_open")

func _mission_card(m: Dictionary, w: float) -> void:
	var rw: Array = m["reward"]
	var cd := TabKit.card(w, "quests", m["text"], "%d / %d   ·   reward %s %s" % [m["progress"], m["goal"], UIKit.commas(rw[1]), rw[0]], 180.0)
	var bar := TabKit.bar(w - 560, float(m["progress"]) / max(1.0, float(m["goal"])))
	bar.position = Vector2(206, 128)
	cd["root"].add_child(bar)
	var done: bool = int(m["progress"]) >= int(m["goal"])
	var b: CandyButton
	if m["claimed"]:
		b = UIKit.button("DONE", "grey", Vector2(250, 100), "check", 32)
	elif done:
		b = UIKit.button("CLAIM", "green", Vector2(250, 110))
		b.set_badge(true)
		b.sound = "reward_claim"
		b.pressed.connect(func():
			Missions.claim(m)
			Bridge.haptic("big")
			Game.toast("+%s %s" % [UIKit.commas(rw[1]), rw[0]], "coin" if rw[0] == "coins" else "gem")
			_rebuild())
	else:
		b = UIKit.button("GO", "gold", Vector2(250, 110), "play")
		b.pressed.connect(func(): Game.goto("battle", {"level": Save.current_level()}))
	TabKit.action(cd, b)
	_list.add_child(cd["root"])

func _achievement_card(d: Array, w: float) -> void:
	var t := Achievements.tier(d)
	var c := Achievements.claimed(d)
	var goals: Array = d[3]
	var next_goal: int = goals[min(t, 2)]
	var v := Achievements.value(d[2])
	var tier_name: String = ["", "Bronze", "Silver", "Gold"][t]
	var sub := "%s / %s" % [UIKit.num(v), UIKit.num(next_goal)] if t < 3 else "Completed!"
	if tier_name != "":
		sub = tier_name + " · " + sub
	var cd := TabKit.card(w, d[4], d[1], sub, 170.0)
	var stars := HBoxContainer.new()
	stars.position = Vector2(206, 112)
	for k in 3:
		stars.add_child(UIKit.icon("star" if k < t else "star_empty", 40))
	cd["root"].add_child(stars)
	var b: CandyButton
	if t > c:
		var gems := 0
		for k in range(c, t):
			gems += Achievements.REWARD[k]
		b = UIKit.button(str(gems), "green", Vector2(250, 110), "gem", 40)
		b.set_badge(true)
		b.sound = "reward_claim"
		b.pressed.connect(func():
			var g := Achievements.claim(d)
			Game.toast("+%d gems" % g, "gem")
			_rebuild())
	else:
		b = UIKit.button("%d%%" % int(100.0 * min(1.0, float(v) / max(1.0, float(next_goal)))) if t < 3 else "MAX", "dark", Vector2(250, 100), "", 34)
	TabKit.action(cd, b)
	_list.add_child(cd["root"])

func _stats(w: float) -> Control:
	var p := UIKit.panel("theme", 40, 8)
	p.custom_minimum_size = Vector2(w - 60, 520)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 14)
	var secs := Save.stat("play_seconds")
	var acc: float = 100.0 * float(Save.stat("hits")) / maxf(1.0, float(Save.stat("shots")) * 1.6)
	var rows := [
		["Levels won", UIKit.commas(Save.stat("levels_won"))], ["Highest level", UIKit.commas(Save.highest_done())],
		["Stars", UIKit.commas(Save.total_stars())], ["Gloobs popped", UIKit.commas(Save.stat("pops"))],
		["Bosses beaten", UIKit.commas(Save.stat("bosses"))], ["Perfect levels", UIKit.commas(Save.stat("perfect"))],
		["Best Endless wave", str(Save.data["best"]["endless_wave"])], ["Best Boss Rush", str(Save.data["best"]["boss_rush"])],
		["Play time", "%dh %02dm" % [secs / 3600, (secs % 3600) / 60]], ["Accuracy", "%d%%" % int(min(100.0, acc))],
	]
	for r in rows:
		grid.add_child(UIKit.body(r[0], 32, UIKit.ink2(), HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(UIKit.label(r[1], 36, UIKit.ink() if UIKit.is_light() else Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, "display", 0 if UIKit.is_light() else -1))
	p.add_content(grid, Vector2(50, 36))
	return DialogBase.row([p])


## Seven-day login track tiles.
class LoginTrack extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var idx := Missions.login_index()
		var claimed_today := idx < 0
		var streak := int(Save.data["daily"].get("login_streak", 0))
		var cur := idx if idx >= 0 else (streak - 1) % 7
		var w := (size.x - 60.0) / 7.0
		var f := UIKit.font("display")
		for i in 7:
			var r := Rect2(30 + i * w + 6, 10, w - 12, size.y - 20)
			var sb := StyleBoxFlat.new()
			sb.set_corner_radius_all(24)
			sb.bg_color = Color("#2B2340")
			draw_style_box(sb, r.grow(4))
			var got := i < cur or (claimed_today and i == cur)
			var now := i == cur and not claimed_today
			sb.bg_color = Color("#4FB477") if got else (Color("#FF9F43") if now else Color("#6F86C9"))
			draw_style_box(sb, r)
			var rw: Array = Missions.LOGIN_REWARDS[i]
			var icon_name := "coin" if rw[0] == "coins" else ("gem" if rw[0] == "gems" else "chest_gold")
			var tex := GameIcon.texture(icon_name)
			var ir := Rect2(r.position + Vector2(r.size.x * 0.15, 40), Vector2(r.size.x * 0.7, r.size.x * 0.7))
			if tex:
				draw_texture_rect(tex, ir, false)
			else:
				VectorIcons.draw_icon(self, icon_name, ir)
			var d := "D%d" % (i + 1)
			draw_string(f, r.position + Vector2(r.size.x * 0.5 - 18, 34), d, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
			var amt: String = UIKit.num(rw[1]) if rw[0] != "chest" else "★"
			var aw := f.get_string_size(amt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			draw_string_outline(f, Vector2(r.get_center().x - aw * 0.5, r.end.y - 14), amt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, Color("#2B2340"))
			draw_string(f, Vector2(r.get_center().x - aw * 0.5, r.end.y - 14), amt, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)
			if got:
				VectorIcons.draw_icon(self, "check", Rect2(r.end - Vector2(48, 48), Vector2(44, 44)))
