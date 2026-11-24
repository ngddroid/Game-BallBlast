## Home-screen world: the current planet, Zippy's rover idling (with the equipped rover,
## cannon and pet) and a few friendly Gloobs bouncing in the distance.
class_name HomeDiorama
extends Node2D

var planet: Planet
var rover: RoverNode
var _blobs := []
var _t := 0.0
var _layer: Node2D

func build() -> void:
	var lvl := Save.current_level()
	planet = Planet.new()
	planet.view_top = 1920.0 - Game.view_size().y + 570.0
	add_child(planet)
	var pl := Difficulty.planet(lvl)
	var theme: String = Save.data["equipped"].get("theme", "")
	if theme.begins_with("planet_"):
		pl = int(theme.substr(7))
	planet.build(pl, Difficulty.tod(lvl))
	_layer = Node2D.new()
	_layer.scale = Vector2(0.6, 0.6)
	_layer.position = Vector2(216, 500)
	_layer.modulate = Color(1, 1, 1, 0.92)
	add_child(_layer)
	for i in 3:
		var b := BattleSim.Blob.new()
		b.id = i + 1
		b.r = [70.0, 52.0, 60.0][i]
		b.size = 2
		b.color = [0, 1, 5][i]
		b.hp = 99
		b.hp_max = 99
		var n := GloobNode.new()
		n.setup(b)
		_layer.add_child(n)
		_blobs.append([n, 200.0 + i * 300.0, 300.0, (1 if i % 2 == 0 else -1) * 110.0, 0.0, b.r])
	var eq: Dictionary = Save.data["equipped"]
	rover = RoverNode.new()
	rover.setup(eq.get("rover", "classic_zip"), eq.get("cannon", "blaster"))
	rover.position = Vector2(540, BattleSim.GROUND)
	rover.scale = Vector2(1.25, 1.25)
	add_child(rover)

func _process(delta: float) -> void:
	_t += delta
	var ground := 1590.0
	for bl in _blobs:
		bl[4] += 1500.0 * delta
		bl[1] += bl[3] * delta
		bl[2] += bl[4] * delta
		if bl[2] + bl[5] > ground:
			bl[2] = ground - bl[5]
			bl[4] = -sqrt(2.0 * 1500.0 * 700.0)
			bl[0].on_bounce(2)
		if bl[1] < bl[5] or bl[1] > 1080.0 - bl[5]:
			bl[3] = -bl[3]
			bl[1] = clampf(bl[1], bl[5], 1080.0 - bl[5])
		bl[0].step_to(bl[1], bl[2])
		bl[0].step_to(bl[1], bl[2])
		bl[0].sync(1.0, delta, false)
	rover.position.x = 540.0 + sin(_t * 0.7) * 40.0
	rover.vel = cos(_t * 0.7) * 28.0
	if fmod(_t, 2.6) < delta:
		rover.shot()
