## Home: live planet diorama, top bar (avatar, coins, gems, settings) and a 5-tab bottom
## bar: SHOP · GARAGE · PLAY · ROUTE · QUESTS.
extends Control

const TABS := [["shop", "SHOP", "shop"], ["garage", "GARAGE", "garage"], ["play", "PLAY", "play"], ["route", "ROUTE", "route"], ["quests", "QUESTS", "quests"]]
const TAB_SCRIPTS := {
	"play": "res://ui/tabs/play_tab.gd", "shop": "res://ui/tabs/shop_tab.gd", "garage": "res://ui/tabs/garage_tab.gd",
	"route": "res://ui/tabs/route_tab.gd", "quests": "res://ui/tabs/quests_tab.gd",
}

var tab := "play"
var _content: Control
var _tab_view: Control
var _tabbar: TabBar2
var _backdrop: Control
var _diorama: HomeDiorama
var top_bar: TopBar

func setup(params: Dictionary) -> void:
	var vs := Game.view_size()
	_diorama = HomeDiorama.new()
	# lift the showcase so Zippy's rover stands on the ground just above the upgrade card
	_diorama.position = Vector2(0, -570)
	Game.stage.add_child(_diorama)
	_diorama.build()
	_backdrop = Control.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop.add_child(UIKit.backdrop())
	_backdrop.visible = false
	add_child(_backdrop)
	_content = Control.new()
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	top_bar = TopBar.new()
	top_bar.position = Vector2(0, Game.safe_top())
	top_bar.size = Vector2(vs.x, 150)
	add_child(top_bar)
	_tabbar = TabBar2.new()
	_tabbar.tabs = TABS
	_tabbar.size = Vector2(vs.x, 250 + Game.safe_bottom())
	_tabbar.position = Vector2(0, vs.y - _tabbar.size.y)
	_tabbar.selected.connect(open_tab)
	add_child(_tabbar)
	Audio.music("music_menu")
	open_tab(params.get("tab", "play"), false)
	_check_daily_popups()

func content_rect() -> Rect2:
	var vs := Game.view_size()
	var top := Game.safe_top() + 160.0
	# keep menus at a comfortable reading width on tablets and foldables
	var w: float = min(vs.x, 1200.0)
	return Rect2((vs.x - w) * 0.5, top, w, vs.y - top - _tabbar.size.y + 10)

func open_tab(id: String, animate := true) -> void:
	tab = id
	_tabbar.current = id
	_tabbar.refresh_badges()
	if _tab_view:
		_tab_view.queue_free()
	var v: Control = load(TAB_SCRIPTS[id]).new()
	var r := content_rect()
	v.position = r.position
	v.size = r.size
	v.set("home", self)
	_content.add_child(v)
	_tab_view = v
	if v.has_method("build"):
		v.build()
	var world_visible := id == "play"
	_backdrop.visible = not world_visible
	Game.stage.visible = world_visible
	_diorama.set_process(world_visible)
	if animate:
		v.modulate.a = 0.0
		v.position.y += 40
		var t := v.create_tween().set_parallel(true)
		t.tween_property(v, "modulate:a", 1.0, 0.2)
		t.tween_property(v, "position:y", r.position.y, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func refresh() -> void:
	top_bar.refresh()
	_tabbar.refresh_badges()

func on_back() -> bool:
	if tab != "play":
		open_tab("play")
		return true
	return false

func on_exit() -> void:
	Game.stage.visible = true

func _check_daily_popups() -> void:
	if Missions.login_index() >= 0 and Save.highest_done() >= 1:
		await get_tree().create_timer(0.6).timeout
		if is_inside_tree() and tab == "play":
			DailyGift.open(self)


## Top bar: avatar with player level, coins, gems, settings.
class TopBar extends Control:
	var _coins: Label
	var _gems: Label
	var _lvl: Label
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var av := AvatarButton.new()
		av.position = Vector2(24, 18)
		av.size = Vector2(120, 120)
		add_child(av)
		_coins = _pill("coin", Vector2(170, 34), 330)
		_gems = _pill("gem", Vector2(520, 34), 250)
		var gear := UIKit.button("", "white", Vector2(112, 112), "gear")
		gear.position = Vector2(size.x - 140, 18)
		gear.pressed.connect(func(): Game.goto("settings"))
		add_child(gear)
		refresh()
		Save.changed.connect(func(k): if k in ["coins", "gems", "all"]: refresh())
	func _pill(icon_name: String, pos: Vector2, w: float) -> Label:
		var p := UIKit.panel("white", 40, 6)
		p.position = pos
		p.size = Vector2(w, 86)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		var ic := UIKit.icon(icon_name, 76)
		ic.position = pos + Vector2(-18, -2)
		add_child(ic)
		var l := UIKit.label("0", 44, Color(UIKit.INK), HORIZONTAL_ALIGNMENT_RIGHT, "display", 0)
		l.position = pos + Vector2(60, 4)
		l.size = Vector2(w - 84, 70)
		add_child(l)
		return l
	func refresh() -> void:
		if not is_inside_tree():
			return
		_coins.text = UIKit.commas(Save.coins())
		_gems.text = UIKit.commas(Save.gems())


class AvatarButton extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var id: int = Save.data["equipped"].get("avatar", 1)
		var path := "res://assets/sprites/avatars/avatar_%d.png" % id
		var inner: Control
		if ResourceLoader.exists(path):
			var tr := TextureRect.new()
			tr.texture = load(path)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			inner = tr
		else:
			var z := ZippyDrawn.new()
			inner = z
		inner.position = Vector2(10, 6)
		inner.size = Vector2(100, 100)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(inner)
	func _draw() -> void:
		var c := size * 0.5
		# mustard card-stock frame with a cream inner card
		draw_style_box(UIKit.candy_box("gold", false), Rect2(Vector2(-12, -8), size + Vector2(24, 24)))
		draw_circle(c, 52, Color("#FFF8EC"))
		var xp: int = int(Save.data["xp"])
		var lvl := 1 + int(sqrt(xp / 40.0))
		var need_now := 40 * (lvl - 1) * (lvl - 1)
		var need_next := 40 * lvl * lvl
		var frac: float = float(xp - need_now) / maxf(1.0, float(need_next - need_now))
		draw_arc(c, 55, -PI * 0.5, -PI * 0.5 + TAU * frac, 48, Color("#FF6B5B"), 7, true)
		var f := UIKit.font("display")
		var txt := str(lvl)
		draw_circle(c + Vector2(44, 44), 25, Color("#C94A3E"))
		draw_circle(c + Vector2(44, 41), 23, Color("#FF6B5B"))
		var tw := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		draw_string(f, c + Vector2(44 - tw * 0.5, 51), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color("#FFF8EC"))
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			Audio.play("ui_tap")
			ProfileDialog.open()


## Bottom tab bar with a raised center PLAY tab, bouncing icons and badges.
class TabBar2 extends Control:
	signal selected(id: String)
	var tabs: Array = []
	var current := "play"
	var _btns := {}
	var _badges := {}
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		var w := size.x / tabs.size()
		for i in tabs.size():
			var t: Array = tabs[i]
			var b := TabButton.new()
			b.id = t[0]
			b.title = t[1]
			b.icon_name = t[2]
			b.center = t[0] == "play"
			b.position = Vector2(i * w, 0)
			b.size = Vector2(w, size.y)
			b.pressed.connect(func(): if current != b.id: selected.emit(b.id))
			add_child(b)
			_btns[t[0]] = b
		refresh_badges()
	func refresh_badges() -> void:
		for id in _btns:
			var b: TabButton = _btns[id]
			b.active = id == current
			var n := 0
			match id:
				"quests":
					n = Missions.claimable() + Achievements.claimable_count() + (1 if Missions.login_index() >= 0 else 0)
				"shop":
					n = 1 if Rewards.free_chest_ready() else 0
				"garage":
					n = 1 if Save.coins() >= Upgrades.cost(Upgrades.best_tip()["key"]) else 0
			b.badge = n
			b.queue_redraw()
	func _draw() -> void:
		# floating paper dock (cream card stock with a pressed lip and a soft shadow)
		var dock := Rect2(Vector2(18, 40), Vector2(size.x - 36, 214))
		draw_style_box(UIKit.candy_box("theme", false), Rect2(dock.position - Vector2(14, 8), dock.size + Vector2(28, 28)))


class TabButton extends Control:
	signal pressed
	var id := ""
	var title := ""
	var icon_name := ""
	var center := false
	var active := false
	var badge := 0
	var _bounce := 0.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
	func _process(delta: float) -> void:
		if _bounce > 0.0:
			_bounce = max(_bounce - delta * 3.0, 0.0)
			queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			_bounce = 1.0
			Audio.play("ui_tab")
			Bridge.haptic("tap")
			pressed.emit()
	func _draw() -> void:
		var light := UIKit.is_light()
		var c := Vector2(size.x * 0.5, 46.0 + 70.0)
		var lift := (44.0 if center else (22.0 if active else 0.0)) + sin(_bounce * PI) * 16.0
		if active or center:
			var r := 74.0 if center else 60.0
			var rect := Rect2(c + Vector2(-r, -r - lift), Vector2(r * 2, r * 2))
			var st := "pink" if center else "blue"
			draw_style_box(UIKit.candy_box(st, false), Rect2(rect.position - Vector2(14, 8), rect.size + Vector2(28, 28)))
		var isz := 104.0 if center else (88.0 if active else 76.0)
		var tex := GameIcon.texture(icon_name)
		var ir := Rect2(c + Vector2(-isz * 0.5, -isz * 0.5 - lift - (4.0 if (active or center) else 0.0)), Vector2(isz, isz))
		if tex:
			draw_texture_rect(tex, ir, false, Color.WHITE if (active or center or light) else Color(1, 1, 1, 0.85))
		else:
			VectorIcons.draw_icon(self, icon_name, ir)
		var f := UIKit.font("display")
		var fs := 32 if (active or center) else 28
		var tw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2(c.x - tw * 0.5, 46.0 + 172.0)
		var ink := Color(UIKit.theme()["ink"])
		var dim := Color(UIKit.theme()["ink2"])
		draw_string(f, tp, title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink if (active or center) else dim)
		if badge > 0:
			var bc := c + Vector2(isz * 0.42, -isz * 0.48 - lift)
			draw_circle(bc, 24, Color("#FFF8EC"))
			draw_circle(bc, 20, Color("#F0525D"))
			var bt := str(badge) if badge < 10 else "9+"
			var bw := f.get_string_size(bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
			draw_string(f, bc + Vector2(-bw * 0.5, 10), bt, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
