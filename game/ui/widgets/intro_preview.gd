## Live preview of a newly introduced Gloob type or mode on the intro card.
class_name IntroPreview
extends Control

var intro := {}
var _node: GloobNode
var _t := 0.0
var _fake

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	var b := BattleSim.Blob.new()
	b.id = 1
	b.size = 2
	b.r = 90.0
	b.hp = 120.0
	b.hp_max = 120.0
	b.color = 1
	b.type = intro.get("id", "gloob") if intro.get("kind", "") == "type" else "gloob"
	if b.type == "shell":
		b.shell = 50.0
		b.shell_max = 70.0
	_fake = b
	_node = GloobNode.new()
	_node.setup(b)
	add_child(_node)

func _process(delta: float) -> void:
	_t += delta
	var y := size.y * 0.58 - absf(sin(_t * 2.6)) * 70.0
	_node.step_to(size.x * 0.5, y)
	_node.step_to(size.x * 0.5, y)
	if _fake.type == "wisp":
		_fake.phased = fmod(_t, 3.0) > 2.2
	_fake.phase_t = _t
	_node.sync(1.0, delta, false)
	if absf(sin(_t * 2.6)) < 0.05:
		_node.on_bounce(2)
