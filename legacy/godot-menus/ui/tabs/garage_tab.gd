## GARAGE tab: rover preview + firepower, upgrades, and the cannon / rover / pet / super
## collections (buy, equip, cannon stars).
extends Control

var home
var section := "upgrades"
var _list: VBoxContainer
var _preview: Node2D
var _dps: Label

const SECTIONS := [["upgrades", "UPGRADES"], ["cannons", "CANNONS"], ["rovers", "ROVERS"], ["pets", "PETS"], ["supers", "SUPERS"]]

func build() -> void:
	clip_contents = true
	var w := size.x
	var stage := Control.new()
	stage.position = Vector2(0, 0)
	stage.size = Vector2(w, 330)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage)
	var plat := Platform.new()
	plat.size = stage.size
	stage.add_child(plat)
	_preview = Node2D.new()
	_preview.position = Vector2(w * 0.5, 290)
	stage.add_child(_preview)
	_refresh_preview()
	_dps = UIKit.label("", 40, Color("#FFC23D"))
	_dps.size = Vector2(w, 50)
	_dps.position = Vector2(0, 8)
	add_child(_dps)
	var seg_holder := Control.new()
	seg_holder.position = Vector2(20, 340)
	seg_holder.size = Vector2(w - 40, 100)
	add_child(seg_holder)
	seg_holder.add_child(TabKit.segmented(SECTIONS, section, _pick, w - 40))
	_list = TabKit.scroll(self, Rect2(0, 450, w, size.y - 450))
	_fill()

func _pick(id: String) -> void:
	section = id
	for c in get_children():
		c.queue_free()
	build()

func _refresh_preview() -> void:
	for c in _preview.get_children():
		c.queue_free()
	var eq: Dictionary = Save.data["equipped"]
	var r := RoverNode.new()
	r.setup(eq.get("rover", "classic_zip"), eq.get("cannon", "blaster"))
	r.scale = Vector2(1.15, 1.15)
	_preview.add_child(r)
	var pet: String = eq.get("pet", "")
	if pet != "":
		var p := PetNode.new()
		p.pet = pet
		p.position = Vector2(-190, -230)
		_preview.add_child(p)

func _process(_d: float) -> void:
	if _dps:
		var lo := Player.loadout()
		_dps.text = "FIREPOWER  %s / sec" % UIKit.num(lo["dmg"] * lo["rate"] * lo["streams"])

func _fill() -> void:
	var w := size.x
	match section:
		"upgrades":
			for u in Upgrades.LIST:
				_upgrade_card(u, w)
		"cannons":
			for c in Catalog.CANNONS:
				_item_card("cannons", "cannon", c, w, "res://assets/sprites/cannons/%s.png" % c["id"], c["desc"])
		"rovers":
			for c in Catalog.ROVERS:
				_item_card("rovers", "rover", c, w, "res://assets/sprites/rovers/%s_body.png" % c["id"], c["perk"])
		"pets":
			var none := {"id": "", "name": "No pet", "desc": "Travel light.", "level": 1, "price": 0}
			_item_card("pets", "pet", none, w, "", none["desc"])
			for c in Catalog.PETS:
				_item_card("pets", "pet", c, w, "res://assets/sprites/pets/%s.png" % c["id"], c["desc"])
		"supers":
			for c in Catalog.SUPERS:
				_item_card("supers", "super", c, w, "", c["desc"])
	TabKit.end_pad(_list)

func _upgrade_card(u: Dictionary, w: float) -> void:
	var key: String = u["key"]
	var lv := Upgrades.level(key)
	var sub := "Lv %d   %s" % [lv, Upgrades.value_text(key, lv)]
	if not Upgrades.maxed(key):
		sub += "  →  " + Upgrades.value_text(key, lv + 1)
	sub += "\n" + u["desc"]
	var cd := TabKit.card(w, u["icon"], u["name"], sub)
	if Upgrades.maxed(key):
		var m := UIKit.button("MAX", "grey", Vector2(250, 110))
		TabKit.action(cd, m)
	else:
		var cost := Upgrades.cost(key)
		var b := UIKit.button(UIKit.num(cost), "green" if Save.coins() >= cost else "grey", Vector2(250, 110), "coin", 40)
		b.sound = "upgrade"
		b.pressed.connect(func():
			if Upgrades.buy(key):
				Bridge.haptic("select")
				home.refresh()
				_pick(section)
			else:
				Dialogs.not_enough("coins"))
		TabKit.action(cd, b)
	_list.add_child(cd["root"])

func _item_card(group: String, slot: String, item: Dictionary, w: float, tex_path: String, desc: String) -> void:
	var tex: Texture2D = load(tex_path) if tex_path != "" and ResourceLoader.exists(tex_path) else null
	var icon_name: String = {"cannons": "target", "rovers": "garage", "pets": "paw", "supers": "lightning"}[group]
	var title: String = item["name"]
	var id: String = item["id"]
	var owned := id == "" or Catalog.owned(group, id)
	var stars := 0
	if group == "cannons" and owned:
		stars = int(Save.data["owned"]["cannons"].get(id, 1))
		title += "  " + "★".repeat(stars)
	var cd := TabKit.card(w, icon_name, title, desc, 190.0, tex)
	var equipped: bool = Save.data["equipped"].get(slot, "") == id
	var lvl_req: int = item.get("level", 1)
	if equipped:
		var b := UIKit.button("EQUIPPED", "blue", Vector2(250, 100), "", 32)
		TabKit.action(cd, b)
		if group == "cannons" and stars < 5:
			var sc := Catalog.cannon_star_cost(stars)
			var sb := UIKit.button("★ " + UIKit.num(sc[0]), "pink", Vector2(250, 64), "", 28)
			sb.position = Vector2(w - 300, 120)
			sb.pressed.connect(func(): _star_up(id, sc))
			cd["root"].add_child(sb)
			cd["root"].custom_minimum_size.y = 200
	elif owned:
		var b := UIKit.button("EQUIP", "gold", Vector2(250, 110))
		b.pressed.connect(func():
			Save.data["equipped"][slot] = id
			Save.mark_dirty()
			Audio.play("unlock")
			_refresh_preview()
			_pick(section))
		TabKit.action(cd, b)
	elif Save.highest_done() + 1 < lvl_req:
		var b := UIKit.button("LV %d" % lvl_req, "grey", Vector2(250, 110), "lock", 36)
		b.pressed.connect(func(): Game.toast("Reach Level %d to unlock %s" % [lvl_req, item["name"]], "lock"))
		TabKit.action(cd, b)
	else:
		var cur: String = item.get("currency", "coins")
		var price: int = item["price"]
		var can := Save.coins() >= price if cur == "coins" else Save.gems() >= price
		var b := UIKit.button(UIKit.num(price), "green" if can else "grey", Vector2(250, 110), "coin" if cur == "coins" else "gem", 40)
		b.sound = "purchase"
		b.pressed.connect(func():
			if Catalog.buy(group, item):
				Save.data["equipped"][slot] = id
				Save.mark_dirty()
				Bridge.haptic("big")
				Dialogs.info("UNLOCKED!", "%s is yours and equipped." % item["name"], "check")
				home.refresh()
				_refresh_preview()
				_pick(section)
			else:
				Dialogs.not_enough(cur))
		TabKit.action(cd, b)
	_list.add_child(cd["root"])

func _star_up(id: String, cost: Array) -> void:
	if Save.coins() < cost[0]:
		Dialogs.not_enough("coins")
		return
	if Save.gems() < cost[1]:
		Dialogs.not_enough("gems")
		return
	Save.spend("coins", cost[0])
	Save.spend("gems", cost[1])
	Save.data["owned"]["cannons"][id] = int(Save.data["owned"]["cannons"].get(id, 1)) + 1
	Save.mark_dirty()
	Audio.play("upgrade")
	Game.toast("Cannon star up! +6% damage", "star")
	home.refresh()
	_pick(section)


## Glowing turntable under the rover preview.
class Platform extends Control:
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		var c := Vector2(size.x * 0.5, 300)
		draw_texture_rect(BattleView.GLOW, Rect2(c - Vector2(360, 260), Vector2(720, 420)), false, Color(1.0, 0.97, 0.88, 0.5))
		# paper turntable: soft shadow, mustard card lip, cream top with dashed stitching that turns
		draw_set_transform(c + Vector2(0, 14), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, 258, Color(0.23, 0.13, 0.21, 0.22))
		draw_set_transform(c + Vector2(0, 8), 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, 250, Color("#C98F12"))
		draw_set_transform(c, 0, Vector2(1, 0.22))
		draw_circle(Vector2.ZERO, 250, Color("#FFC23D"))
		draw_circle(Vector2.ZERO, 224, Color("#FFF8EC"))
		for k in 24:
			var a := _t * 0.6 + k * TAU / 24.0
			draw_arc(Vector2.ZERO, 200, a, a + 0.14, 4, Color("#D9CCB3"), 9, true)
		draw_set_transform(Vector2.ZERO)
