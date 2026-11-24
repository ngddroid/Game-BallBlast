## SHOP tab: free chest, daily deals, planet (battle) themes, UI themes, bolt trails, gem
## exchange and the Coin Factory upgrade. Everything is bought with coins/gems earned in play.
extends Control

var home
var _list: VBoxContainer

func build() -> void:
	clip_contents = true
	var w := size.x
	_list = TabKit.scroll(self, Rect2(0, 0, w, size.y))
	# free chest
	_list.add_child(TabKit.header("FREE CHEST", w * 0.8, "gold"))
	var ready := Rewards.free_chest_ready()
	var cc := Rewards.chest_contents("chest_wood")
	var cd := TabKit.card(w, "chest_wood", "Wooden Chest", "Contains %s coins + %d gem" % [UIKit.commas(cc["coins"]), cc["gems"]])
	var b := UIKit.button("OPEN" if ready else _hm(Rewards.free_chest_left()), "green" if ready else "grey", Vector2(250, 110))
	if ready:
		b.set_badge(true)
	b.pressed.connect(func():
		if Rewards.free_chest_ready():
			Dialogs.reward("FREE CHEST", Rewards.open_free_chest(), "chest_wood_open")
			home.refresh()
			_rebuild()
		else:
			Game.toast("Next free chest in " + _hm(Rewards.free_chest_left()), "clock"))
	TabKit.action(cd, b)
	_list.add_child(cd["root"])
	# daily deals
	_list.add_child(TabKit.header("DAILY DEALS", w * 0.8, "pink"))
	for deal in Deals.today():
		_deal_card(deal, w)
	# planet themes
	_list.add_child(TabKit.header("PLANET THEMES", w * 0.8, "blue"))
	_list.add_child(UIKit.body("Lock in your favourite battlefield backdrop.", 32, Color.WHITE))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 20)
	for t in Catalog.planet_themes():
		grid.add_child(_planet_tile(t))
	var gwrap := DialogBase.row([grid])
	_list.add_child(gwrap)
	# UI themes
	_list.add_child(TabKit.header("MENU COLORS", w * 0.8, "purple"))
	var trow := HBoxContainer.new()
	trow.alignment = BoxContainer.ALIGNMENT_CENTER
	trow.add_theme_constant_override("separation", 16)
	for t in Catalog.ui_themes():
		trow.add_child(_ui_theme_tile(t))
	_list.add_child(trow)
	# trails
	_list.add_child(TabKit.header("BOLT TRAILS", w * 0.8, "gold"))
	for t in Catalog.TRAILS:
		_trail_card(t, w)
	# exchange + factory
	_list.add_child(TabKit.header("EXCHANGE", w * 0.8, "green"))
	var coins_for: int = maxi(500, Econ.level_income(maxi(1, Save.highest_done())) * 6)
	var ex := TabKit.card(w, "gem", "Gems → Coins", "Trade 10 gems for %s coins" % UIKit.commas(coins_for))
	var eb := UIKit.button("10", "green" if Save.gems() >= 10 else "grey", Vector2(250, 110), "gem", 40)
	eb.sound = "purchase"
	eb.pressed.connect(func():
		if Save.spend("gems", 10):
			Save.add_coins(coins_for)
			Audio.play("coin_burst")
			home.refresh()
			_rebuild()
		else:
			Dialogs.not_enough("gems"))
	TabKit.action(ex, eb)
	_list.add_child(ex["root"])
	var flv := int(Save.data["factory"].get("level", 1))
	var fc := TabKit.card(w, "factory", "Coin Factory Lv %d" % flv, "Makes %s coins per hour (up to 8 h). Upgrade: +25%%" % UIKit.num(Rewards.factory_rate()))
	var fcost := Rewards.factory_upgrade_cost()
	var fb := UIKit.button(str(fcost), "green" if Save.gems() >= fcost else "grey", Vector2(250, 110), "gem", 40)
	fb.sound = "upgrade"
	fb.pressed.connect(func():
		if Save.spend("gems", fcost):
			Save.data["factory"]["level"] = flv + 1
			Save.mark_dirty()
			home.refresh()
			_rebuild()
		else:
			Dialogs.not_enough("gems"))
	TabKit.action(fc, fb)
	_list.add_child(fc["root"])
	TabKit.end_pad(_list)

func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	build()

func _hm(sec: int) -> String:
	var h := sec / 3600
	var m := (sec % 3600) / 60
	return "%dh %02dm" % [h, m] if h > 0 else "%dm" % max(m, 1)

func _deal_card(deal: Dictionary, w: float) -> void:
	var item: Dictionary = deal["item"]
	var group: String = deal["group"]
	var price := int(item["price"] * 0.7)
	var cd := TabKit.card(w, {"cannons": "target", "rovers": "garage", "pets": "paw", "supers": "lightning", "trails": "trail"}.get(group, "gift"), item["name"], "-30% today only · " + group.capitalize().trim_suffix("s"))
	var bought: bool = Catalog.owned(group, item["id"])
	if bought:
		TabKit.action(cd, UIKit.button("OWNED", "grey", Vector2(250, 110)))
	else:
		var cur: String = item.get("currency", "coins")
		var b := UIKit.button(UIKit.num(price), "pink", Vector2(250, 110), "coin" if cur == "coins" else "gem", 40)
		b.sound = "purchase"
		b.pressed.connect(func():
			var it := item.duplicate()
			it["price"] = price
			if Catalog.buy(group, it):
				Bridge.haptic("big")
				Dialogs.info("DEAL!", "%s unlocked. Equip it in the Garage." % item["name"], "gift")
				home.refresh()
				_rebuild()
			else:
				Dialogs.not_enough(cur))
		TabKit.action(cd, b)
	_list.add_child(cd["root"])

func _planet_tile(t: Dictionary) -> Control:
	var tile := ThemeTile.new()
	tile.data = t
	tile.custom_minimum_size = Vector2(300, 300)
	tile.tapped.connect(func():
		var id: String = t["id"]
		var owned := id == "" or Catalog.owned("themes", id)
		if owned:
			Save.data["equipped"]["theme"] = id
			Save.mark_dirty()
			Audio.play("unlock")
			_rebuild()
		elif Save.highest_done() + 1 < int(t.get("level", 1)):
			Game.toast("Reach %s (Level %d) first" % [t["name"], t["level"]], "lock")
		elif Catalog.buy("themes", t):
			Save.data["equipped"]["theme"] = id
			Save.mark_dirty()
			Audio.play("purchase")
			home.refresh()
			_rebuild()
		else:
			Dialogs.not_enough("coins"))
	return tile

func _ui_theme_tile(t: Dictionary) -> Control:
	var th: Dictionary = UIKit.THEMES[t["id"]]
	var owned := Catalog.owned("ui_themes", t["id"])
	var eq: bool = Save.data["equipped"].get("ui_theme", "galaxy") == t["id"]
	var b := UIKit.button("✓" if eq else ("" if owned else UIKit.num(t["price"])), "dark", Vector2(180, 180), "" if owned else "coin", 30)
	var sw := Swatch.new()
	sw.colors = [Color(th["bg"][0]), Color(th["bg"][1]), Color(th["bg"][2]), Color(th["ink"])]
	sw.size = Vector2(120, 70)
	sw.position = Vector2(30, 14)
	b.add_child(sw)
	b.pressed.connect(func():
		if owned:
			Save.data["equipped"]["ui_theme"] = t["id"]
			Save.mark_dirty()
			Game.goto("home", {"tab": "shop"})
		elif Catalog.buy("ui_themes", t):
			Save.data["equipped"]["ui_theme"] = t["id"]
			Save.mark_dirty()
			Audio.play("purchase")
			Game.goto("home", {"tab": "shop"})
		else:
			Dialogs.not_enough("coins"))
	return b

func _trail_card(t: Dictionary, w: float) -> void:
	var owned := Catalog.owned("trails", t["id"])
	var eq: bool = Save.data["equipped"].get("trail", "classic") == t["id"]
	var cd := TabKit.card(w, "trail", t["name"], "Changes the color of your bolts.", 150.0)
	var b: CandyButton
	if eq:
		b = UIKit.button("IN USE", "blue", Vector2(250, 100), "", 32)
	elif owned:
		b = UIKit.button("USE", "gold", Vector2(250, 100))
		b.pressed.connect(func():
			Save.data["equipped"]["trail"] = t["id"]
			Save.mark_dirty()
			_rebuild())
	else:
		var cur: String = t.get("currency", "coins")
		b = UIKit.button(UIKit.num(t["price"]), "green", Vector2(250, 100), "coin" if cur == "coins" else "gem", 38)
		b.pressed.connect(func():
			if Catalog.buy("trails", t):
				Save.data["equipped"]["trail"] = t["id"]
				Save.mark_dirty()
				home.refresh()
				_rebuild()
			else:
				Dialogs.not_enough(cur))
	TabKit.action(cd, b)
	_list.add_child(cd["root"])


class Swatch extends Control:
	var colors: Array = []
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var w := size.x / colors.size()
		for i in colors.size():
			draw_circle(Vector2(w * (i + 0.5), size.y * 0.5), w * 0.55, Color("#2B2340"))
			draw_circle(Vector2(w * (i + 0.5), size.y * 0.5), w * 0.45, colors[i])


class ThemeTile extends Control:
	signal tapped
	var data: Dictionary
	var _down := false
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				_down = true
			elif _down:
				_down = false
				Audio.play("ui_tap")
				tapped.emit()
		elif e is InputEventMouseMotion and _down and e.relative.length() > 6.0:
			_down = false
	func _draw() -> void:
		var id: String = data["id"]
		var eq: bool = Save.data["equipped"].get("theme", "") == id
		var owned := id == "" or Catalog.owned("themes", id)
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(36)
		sb.bg_color = Color("#2B2340")
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var pi_idx: int = data.get("planet", -1)
		var pal: Array = Planet.PAL[max(pi_idx, 0)]
		var inner := Rect2(Vector2(8, 8), size - Vector2(16, 16))
		var pts := PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end, Vector2(inner.position.x, inner.end.y)])
		if pi_idx < 0:
			draw_polygon(pts, PackedColorArray([Color("#5E3D8C"), Color("#FF6B5B"), Color("#5BB4F5"), Color("#FFC23D")]))
		else:
			draw_polygon(pts, PackedColorArray([Color(pal[0]), Color(pal[0]), Color(pal[2]), Color(pal[2])]))
			draw_rect(Rect2(inner.position.x, inner.end.y - 80, inner.size.x, 80), Color(pal[7]))
			draw_circle(Vector2(inner.end.x - 60, inner.position.y + 60), 30, Color(1, 1, 0.85, 0.9))
		var f := UIKit.font("display")
		var name: String = data["name"]
		var fs := 32
		var tw := f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		while tw > size.x - 30 and fs > 20:
			fs -= 2
			tw = f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string_outline(f, Vector2((size.x - tw) * 0.5, size.y * 0.5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 8, Color("#2B2340"))
		draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5), name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
		var label := "✓ ON" if eq else ("USE" if owned else UIKit.num(data["price"]))
		if not owned and Save.highest_done() + 1 < int(data.get("level", 1)):
			label = "LV %d" % data["level"]
		var lw := f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
		var bp := Rect2((size.x - lw) * 0.5 - 20, size.y - 70, lw + 40, 52)
		sb.bg_color = Color("#4FB477") if eq else (Color("#FF9F43") if owned else Color("#5E3D8C"))
		sb.set_corner_radius_all(24)
		draw_style_box(sb, bp)
		draw_string(f, Vector2((size.x - lw) * 0.5, size.y - 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
