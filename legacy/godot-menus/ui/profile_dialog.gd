## Profile: player level, avatar picker (unlocked by player level) and quick stats.
class_name ProfileDialog
extends RefCounted

static func player_level() -> int:
	return 1 + int(sqrt(int(Save.data["xp"]) / 40.0))

static func open() -> void:
	var d := DialogBase.new()
	d.build("PROFILE", 940, "purple")
	var lvl := player_level()
	d.add(UIKit.label("PLAYER LEVEL %d" % lvl, 56, Color("#FFC23D")))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	for i in range(1, 9):
		var need := (i - 1) * 3
		var unlocked := lvl >= need + 1
		var eq: bool = int(Save.data["equipped"].get("avatar", 1)) == i
		var b := UIKit.button("" if unlocked else "LV%d" % (need + 1), "gold" if eq else ("blue" if unlocked else "grey"), Vector2(180, 180), "", 30)
		var path := "res://assets/sprites/avatars/avatar_%d.png" % i
		if unlocked:
			var img: Control
			if ResourceLoader.exists(path):
				var tr := TextureRect.new()
				tr.texture = load(path)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				img = tr
			else:
				img = ZippyDrawn.new()
			img.mouse_filter = Control.MOUSE_FILTER_IGNORE
			img.position = Vector2(20, 10)
			img.size = Vector2(140, 140)
			b.add_child(img)
		var idx := i
		b.pressed.connect(func():
			if unlocked:
				Save.data["equipped"]["avatar"] = idx
				Save.mark_dirty()
				Game.pop_dialog(d)
				Game.goto("home")
			else:
				Game.toast("Reach player level %d to unlock" % (need + 1), "lock"))
		grid.add_child(b)
	d.add(DialogBase.row([grid]))
	d.add(UIKit.body("Levels won: %s   ·   Stars: %s   ·   Bosses: %s" % [UIKit.commas(Save.stat("levels_won")), UIKit.commas(Save.total_stars()), UIKit.commas(Save.stat("bosses"))], 32, UIKit.ink2()))
	var ok := UIKit.button("CLOSE", "grey", Vector2(320, 110))
	ok.pressed.connect(func(): Game.pop_dialog(d))
	d.add(DialogBase.row([ok]))
	Game.push_dialog(d)
	d.finish_layout()
