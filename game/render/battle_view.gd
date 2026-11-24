## Draws a running BattleSim: planet, Gloobs, rover, bullets, pickups, hazards and effects.
## Steps the simulation at a fixed 60 Hz with interpolation, Focus slow-motion, hit-stop and
## screen shake, and turns simulation events into particles, sounds and haptics.
class_name BattleView
extends Node2D

signal finished(won: bool)
signal coins_changed(total: int)
signal banner(text: String, color: Color)
signal boss_started(kind: int)
signal hurt(hearts: int)

const DT := BattleSim.DT
const GLOW := preload("res://assets/tex/glow.png")
const BOLT := preload("res://assets/tex/bolt.png")
const BULLET_BODY := preload("res://assets/tex/bullet_body.png")
const BULLET_CORE := preload("res://assets/tex/bullet_core.png")
const BEAM := preload("res://assets/tex/beam.png")
const DISC := preload("res://assets/tex/disc.png")
const SPARKLE := preload("res://assets/tex/sparkle.png")
const PU_COLORS := {"rapid": "#FFC93C", "spread": "#3FE0FF", "freeze": "#9FE8FF", "shield": "#7CFF8A", "magnet": "#FF5FAE", "bomb": "#FF7A3D"}
const PU_NAMES := {"rapid": "RAPID FIRE!", "spread": "SPREAD SHOT!", "freeze": "FREEZE!", "shield": "SHIELD!", "magnet": "MAGNET!", "bomb": "MEGA BOMB!"}

var sim: BattleSim
var level: Dictionary
var planet: Planet
var rover: RoverNode
var fx: Fx
var input := {"fire": false, "x": 540.0, "dash": 0, "super": false}
var finger_down := false
var time_scale := 1.0
var focus_enabled := true
var paused := false
var bot: Bot = null
var coins_run := 0
var glow_level := 0.0
var _gloobs := {}
var _acc := 0.0
var _hitstop := 0.0
var _trauma := 0.0
var _shake_t := 0.0
var _gloob_layer: Node2D
var _bullets: FxParticles
var _bullet_core: FxParticles
var _bullet_trail: FxParticles
var _pickups: Node2D
var _hazards: Node2D
var _shadows: Node2D
var _beams: Node2D
var _warns := []
var _shots := 0
var _started_t := 0.0
var _ended := false
var _hit_spark_t := {}
var _dmg_t := {}
var _coin_pitch := 1.0
var _coin_pitch_t := 0.0
var _view_top := 0.0
var _quality_low := false
var reduced_motion := false
var _stage_base := Vector2.ZERO
var _end_timer := -1.0
var _trail_color := Color("#FFC93C")
var _trail_rainbow := false
var _pet: PetNode

func start(lvl: Dictionary, loadout: Dictionary) -> void:
	level = lvl
	sim = BattleSim.new()
	sim.setup(lvl, loadout)
	var vs := Game.view_size()
	_view_top = 1920.0 - vs.y
	_quality_low = Save.setting("quality", "auto") == "low"
	reduced_motion = bool(Save.setting("reduced_motion", false))
	focus_enabled = bool(Save.setting("focus", true))
	planet = Planet.new()
	planet.view_top = _view_top
	add_child(planet)
	var night: bool = lvl.get("mods", {}).get("night", false)
	var pl: int = lvl.get("planet", 0)
	var theme: String = Save.data["equipped"].get("theme", "")
	if theme != "" and theme.begins_with("planet_"):
		pl = int(theme.substr(7))
	planet.build(pl, int(lvl.get("tod", 0)), night)
	planet.set_quality(_quality_low)
	glow_level = 0.35 if night else 0.0
	GloobNode.glow_level = glow_level
	_shadows = ShadowLayer.new()
	_shadows.view = self
	add_child(_shadows)
	fx = Fx.new()
	fx.quality_low = _quality_low
	_hazards = HazardLayer.new()
	_hazards.view = self
	add_child(_hazards)
	_gloob_layer = Node2D.new()
	add_child(_gloob_layer)
	_pickups = PickupLayer.new()
	_pickups.view = self
	add_child(_pickups)
	rover = RoverNode.new()
	rover.setup(str(loadout.get("rover", "classic_zip")), str(loadout.get("weapon", "blaster")))
	rover.position = Vector2(sim.rx, BattleSim.GROUND)
	add_child(rover)
	var pet_id: String = str(loadout.get("pet", ""))
	if pet_id != "":
		_pet = PetNode.new()
		_pet.pet = pet_id
		_pet.position = Vector2(sim.rx - 150, BattleSim.GROUND - 300)
		add_child(_pet)
	var trail: String = Save.data["equipped"].get("trail", "classic")
	for tr in Catalog.TRAILS:
		if tr["id"] == trail:
			if tr["color"] == "rainbow":
				_trail_rainbow = true
			else:
				_trail_color = Color(tr["color"])
	_beams = BeamLayer.new()
	_beams.view = self
	add_child(_beams)
	_bullet_trail = FxParticles.new()
	_bullet_trail.setup(BOLT, true, 420)
	_bullet_trail.aspect = 0.32
	add_child(_bullet_trail)
	_bullets = FxParticles.new()
	_bullets.setup(BULLET_BODY, false, 420)
	_bullets.aspect = 0.42
	add_child(_bullets)
	_bullet_core = FxParticles.new()
	_bullet_core.setup(BULLET_CORE, true, 420)
	_bullet_core.aspect = 0.42
	add_child(_bullet_core)
	add_child(fx)
	if night:
		var dark := NightOverlay.new()
		dark.view = self
		add_child(dark)
	# wide screens: soft curtains outside the 1080-wide arena so its walls read clearly
	if Game.view_size().x > 1120.0:
		var cur := ArenaCurtains.new()
		cur.view_top = _view_top
		add_child(cur)
	input["x"] = sim.rx
	if not sim.bosses.is_empty():
		GloobNode.boss_kind = sim.boss_kind

func set_finger(down: bool) -> void:
	finger_down = down
	input["fire"] = down

func _process(delta: float) -> void:
	if sim == null or paused:
		return
	# Focus slow-motion while the finger is lifted (or full pause when disabled)
	var want := 1.0
	if bot == null and not finger_down and not sim.won and not sim.lost:
		want = 0.15 if focus_enabled else 0.0
	time_scale = move_toward(time_scale, want, delta * (6.0 if want > time_scale else 4.0))
	if bot:
		input = bot.decide(sim)
		finger_down = true
	if _hitstop > 0.0:
		_hitstop -= delta
	else:
		_acc += delta * time_scale
		var steps := 0
		while _acc >= DT and steps < 4:
			_acc -= DT
			steps += 1
			sim.step(input)
			input["dash"] = 0
			input["super"] = false
			_after_step()
		if steps >= 4:
			_acc = 0.0
	var alpha := _acc / DT
	_sync_visuals(alpha, delta)
	_update_shake(delta)
	if _end_timer > 0.0:
		_end_timer -= delta
		if _end_timer <= 0.0:
			finished.emit(sim.won)

func _after_step() -> void:
	for b in sim.blobs:
		var n: GloobNode = _gloobs.get(b.id)
		if n == null:
			n = GloobNode.new()
			n.setup(b)
			_gloob_layer.add_child(n)
			_gloobs[b.id] = n
			if _started_t > 0.2 and not b.is_boss:
				var sc := _gcol(b.color)
				fx.ring(b.x, b.y, sc.lightened(0.4), b.r * 1.7, 10.0, 0.35)
				fx.twinkle(b.x, b.y, sc.lightened(0.5), 5)
		n.step_to(b.x, b.y)
	for e in sim.events:
		_event(e)
	sim.events.clear()
	# remove nodes of dead blobs
	for id in _gloobs.keys():
		var n: GloobNode = _gloobs[id]
		if not n.blob.alive:
			_gloobs.erase(id)
			n.queue_free()

func _sync_visuals(alpha: float, delta: float) -> void:
	_started_t += delta
	GloobNode.look_x_target = sim.rx
	var frozen := sim.freeze_t > 0.0 or (sim.super_t > 0.0 and sim.super_kind == "freeze_nova")
	for id in _gloobs:
		_gloobs[id].sync(alpha, delta, frozen)
	var prev_x := rover.position.x
	rover.position.x = lerpf(rover.position.x, sim.rx, clampf(delta * 30.0, 0.0, 1.0))
	rover.vel = (rover.position.x - prev_x) / max(delta, 0.001)
	rover.firing = bool(input.get("fire", false))
	# dust kicked up when the rover races sideways
	if absf(rover.vel) > 1100.0 and Engine.get_process_frames() % 4 == 0:
		fx.smoke(rover.position.x - signf(rover.vel) * 95.0, BattleSim.GROUND - 8.0, 1, Color(1, 1, 1, 0.24))
	rover.invuln = sim.invuln
	rover.shield = sim.shield
	rover.dashing = sim.dash_t > 0.0
	rover.fever = sim.fever_t > 0.0
	planet.parallax_x = sim.rx - 540.0
	if _pet:
		var want := Vector2(rover.position.x + (-150.0 if rover.position.x > 300.0 else 150.0), BattleSim.GROUND - 300.0)
		_pet.position = _pet.position.lerp(want, clampf(delta * 4.0, 0.0, 1.0))
	_draw_bullets(delta)
	_pickups.queue_redraw()
	_hazards.queue_redraw()
	_shadows.queue_redraw()
	_beams.queue_redraw()
	if sim.weapon == "pulse_laser":
		Audio.laser(sim.laser_on and not sim.won)
	for w in _warns:
		w[3] -= delta
	_warns = _warns.filter(func(w): return w[3] > 0.0)
	_coin_pitch_t -= delta
	if _coin_pitch_t <= 0.0:
		_coin_pitch = 1.0

func _draw_bullets(delta: float) -> void:
	_bullets.clear()
	_bullet_core.clear()
	_bullet_trail.clear()
	var fever := sim.fever_t > 0.0
	var t := Time.get_ticks_msec() * 0.001
	for bl in sim.bullets:
		var c := _trail_color
		var sz := 74.0
		match bl.kind:
			1:
				c = Color("#FFC93C")
				sz = 54.0
			2:
				c = Color("#FF7A3D")
				sz = 60.0
			3:
				c = Color("#FF5FAE")
				sz = 120.0
		if fever or _trail_rainbow:
			c = Color.from_hsv(fmod(t * 1.5 + bl.x * 0.002, 1.0), 0.65, 1.0)
		if bl.crit:
			c = Color("#FFF27A")
		var ang := atan2(bl.vy, bl.vx) + PI * 0.5
		# rotation is applied through the "rot" slot (stretch 0)
		var dir := Vector2(bl.vx, bl.vy).normalized()
		_bullet_trail.spawn(bl.x - dir.x * sz * 0.9, bl.y - dir.y * sz * 0.9, 0, 0, 1.0, sz * 2.4, Color(c.r, c.g, c.b, 0.45), 0.0)
		_bullet_trail.rot[_bullet_trail.n - 1] = ang
		_bullets.spawn(bl.x, bl.y, 0, 0, 1.0, sz, Color(c.r, c.g, c.b, 1.0), 0.0)
		_bullets.rot[_bullets.n - 1] = ang
		_bullet_core.spawn(bl.x, bl.y, 0, 0, 1.0, sz * 0.9, Color(1, 1, 1, 0.55), 0.0)
		_bullet_core.rot[_bullet_core.n - 1] = ang
	_bullet_trail.step(0.0)
	_bullets.step(0.0)
	_bullet_core.step(0.0)

# ---------------------------------------------------------------- events

func _gcol(ci: int) -> Color:
	return Color(GloobNode.COLORS[ci % 8][1])

func _event(e: Array) -> void:
	match e[0]:
		"warn":
			var x: float = e[2]
			var y: float = e[3]
			if e[1] == "sky" or e[1] == "chute":
				y = max(_view_top + 90.0, 40.0)
			elif e[1] == "comet":
				y = max(_view_top + 70.0, 30.0)
			_warns.append([x, y, _gcol(e[5]), 0.75, e[1]])
			Audio.play("portal_open", 1.0 + randf_range(-0.05, 0.05), -6.0)
		"spawn":
			pass
		"shot":
			rover.shot()
			_shots += 1
			if _shots % 7 == 0:
				var mp: Vector2 = rover.position + rover.muzzle_offset()
				fx.smoke(mp.x, mp.y - 16.0, 1, Color(1, 1, 1, 0.2))
		"bounce":
			var n: GloobNode = _gloobs.get(e[1])
			if n:
				n.on_bounce(e[3])
			# landing: dust puffs on both sides and a ripple across the ground
			var bx: float = e[2]
			var bs: int = e[3]
			var spread := 34.0 + bs * 14.0
			fx.smoke(bx - spread, BattleSim.GROUND - 6, 1 + bs / 2, Color(1, 1, 1, 0.3))
			fx.smoke(bx + spread, BattleSim.GROUND - 6, 1 + bs / 2, Color(1, 1, 1, 0.3))
			var rc := _gcol(n.blob.color) if n else Color.WHITE
			fx.ripple(bx, Color(rc.r, rc.g, rc.b, 0.75).lightened(0.25), 70.0 + bs * 38.0)
			if bs >= 3:
				_shake(0.08 * (bs - 2))
		"hit":
			var n: GloobNode = _gloobs.get(e[1])
			if n:
				n.on_hit()
			var now := Time.get_ticks_msec()
			if now - int(_hit_spark_t.get(e[1], 0)) > 70:
				_hit_spark_t[e[1]] = now
				var c := _gcol(n.blob.color) if n else Color.WHITE
				fx.sparks(e[2], e[3], c.lightened(0.3), 3, 420.0)
				Audio.play("hit_soft", 1.0 + (0.0 if not n else -0.06 * n.blob.size))
				if e[5]:
					fx.text(e[2], e[3] - 40, "CRIT!", Color("#FFF27A"), 44)
			if Save.setting("dmg_numbers", true) and now - int(_dmg_t.get(e[1], 0)) > 160:
				_dmg_t[e[1]] = now
				fx.text(e[2] + randf_range(-40, 40), e[3] - 20, UIKit.num(e[4]), Color.WHITE, 54)
		"hit_shell":
			fx.sparks(e[2], e[3], Color("#BFF4FF"), 2, 300.0)
			Audio.play("hit_shell")
		"shell_break":
			fx.sparks(e[2], e[3], Color("#E6FAFF"), 14, 800.0)
			fx.ring(e[2], e[3], Color(0.8, 0.95, 1.0, 0.9), 160.0, 10.0)
			Audio.play("shield_break", 1.2)
		"block", "reflect":
			fx.sparks(e[2], e[3], Color("#E6E1FF"), 4, 500.0)
			Audio.play("hit_metal")
		"split":
			var c := _gcol(e[5])
			fx.goo(e[2], e[3], c, 10 + e[4] * 3, 1.0 + e[4] * 0.12)
			fx.flash(e[2], e[3], Color(1.0, 0.95, 0.8, 0.95), 230.0 + e[4] * 50.0, 0.2)
			fx.ring(e[2], e[3], Color(1, 1, 1, 0.9), 110.0 + e[4] * 45.0, 14.0, 0.35)
			fx.sparks(e[2], e[3], c.lightened(0.4), 8, 800.0)
			Audio.play("split", 1.15 - e[4] * 0.08)
			Bridge.haptic("pop")
			_shake(0.12 + e[4] * 0.05)
			if e[4] >= 3:
				_hitstop = 0.04
		"pop":
			var c := _gcol(e[5])
			fx.goo(e[2], e[3], c, 16, 1.15)
			fx.flash(e[2], e[3], Color(1.0, 0.9, 0.55, 1.0), 300.0, 0.24)
			fx.flash(e[2], e[3], c.lightened(0.3), 200.0, 0.3)
			fx.sparks(e[2], e[3], Color(1, 1, 1, 0.95), 10, 950.0)
			fx.ring(e[2], e[3], Color(0.6, 0.95, 1.0, 0.95), 170.0, 16.0, 0.4)
			fx.decal(e[2], c, 170.0)
			Audio.play("pop_small")
			Bridge.haptic("pop")
			_shake(0.15)
			Save.stat_add("pops")
		"chain":
			if e[1] >= 3:
				fx.text(e[2], e[3] - 90, "COMBO ×%d" % min(e[1], 5), Color("#FFD84D"), 50)
				Audio.play("combo", 1.0 + min(e[1], 8) * 0.06)
		"coin":
			coins_run += int(e[1])
			coins_changed.emit(coins_run)
			_coin_pitch = min(_coin_pitch + 0.04, 1.9)
			_coin_pitch_t = 0.6
			Audio.play("coin", _coin_pitch, -2.0)
			fx.twinkle(sim.rx, BattleSim.ROVER_Y - 40, Color("#FFE27A"), 2)
		"gem":
			Audio.play("gem")
			fx.twinkle(sim.rx, BattleSim.ROVER_Y - 40, Color("#FF7AD6"), 6)
			banner.emit("+1 GEM", Color("#FF7AD6"))
		"powerup":
			var c := Color(PU_COLORS.get(e[1], "#FFFFFF"))
			Audio.play("powerup")
			Bridge.haptic("select")
			fx.ring(sim.rx, BattleSim.ROVER_Y - 60, c, 220.0, 16.0, 0.5)
			fx.twinkle(sim.rx, BattleSim.ROVER_Y - 60, c, 10)
			banner.emit(PU_NAMES.get(e[1], ""), c)
			if e[1] == "bomb":
				Audio.play("bomb")
				_shake(0.6)
				fx.ring(540, 900, Color(1, 0.7, 0.3, 0.9), 900.0, 30.0, 0.6)
			elif e[1] == "freeze":
				Audio.play("freeze")
			elif e[1] == "shield":
				Audio.play("shield_up")
			elif e[1] == "magnet":
				Audio.play("magnet")
		"fever":
			Audio.play("fever_start")
			Audio.fever(true)
			banner.emit("FEVER!", Color("#FF5FD8"))
			Save.stat_add("fevers")
			Bridge.haptic("big")
		"fever_end":
			Audio.fever(false)
		"dash":
			Audio.play("dash")
			fx.smoke(sim.rx, BattleSim.GROUND - 20, 4, Color(1, 1, 1, 0.4))
			Save.stat_add("dashes")
		"rover_hit":
			Audio.play("rover_hit")
			Audio.play("heart_lost")
			Bridge.haptic("hurt")
			_shake(0.9)
			_hitstop = 0.09
			fx.sparks(sim.rx, BattleSim.ROVER_Y - 40, Color("#FF6A7A"), 14, 900.0)
			hurt.emit(e[3])
		"guardian", "shield_break":
			Audio.play("shield_break")
			fx.ring(sim.rx, BattleSim.ROVER_Y - 60, Color(0.6, 0.95, 1.0, 0.9), 200.0, 14.0)
			_shake(0.35)
			if e[0] == "guardian":
				hurt.emit(sim.hearts)
		"shield_up":
			Audio.play("shield_up")
		"revive":
			banner.emit("SECOND CHANCE!", Color("#7CFF8A"))
			Audio.play("super_ready")
			hurt.emit(sim.hearts)
		"super_ready":
			Audio.play("super_ready")
		"super":
			Save.stat_add("supers")
			Bridge.haptic("big")
			_shake(0.5)
			match e[1]:
				"mega_beam":
					Audio.play("super_beam")
				"freeze_nova":
					Audio.play("super_freeze")
					fx.ring(sim.rx, BattleSim.ROVER_Y, Color(0.7, 0.95, 1.0, 0.9), 1300.0, 40.0, 0.8)
				"meteor_call":
					Audio.play("super_meteor")
		"boss":
			boss_started.emit(e[1])
			GloobNode.boss_kind = e[1]
			Audio.play("boss_roar")
			Audio.duck(1.6)
		"boss_attack":
			Audio.play("boss_warning", 1.0, -3.0)
		"boss_phase":
			Audio.play("boss_roar", 1.1)
			_shake(0.5)
		"boss_land":
			_shake(0.45)
			fx.smoke(e[2], BattleSim.GROUND - 10, 6, Color(1, 1, 1, 0.45))
			Audio.play("pop_big", 0.6, -4.0)
		"hazard_land":
			fx.smoke(e[2], BattleSim.GROUND - 10, 4, Color(1, 0.9, 0.8, 0.5))
			fx.sparks(e[2], BattleSim.GROUND - 10, Color("#FF9A5A"), 5, 500.0)
			_shake(0.25)
		"hazard_pop":
			fx.sparks(e[2], e[3], Color("#C9A6FF"), 8, 600.0)
			Audio.play("pop_small", 1.3)
		"boss_down":
			Audio.play("boss_defeat")
			Bridge.haptic("boss")
			_shake(1.0)
			_hitstop = 0.18
			fx.goo(e[2], e[3], Color("#FF5FAE"), 40, 1.8)
			fx.confetti(e[2], e[3], 60, 1400.0)
			fx.ring(e[2], e[3], Color(1, 0.9, 0.5, 1.0), 700.0, 30.0, 0.7)
			fx.ring(e[2], e[3], Color(1, 0.5, 0.8, 0.9), 450.0, 20.0, 0.5)
			Save.stat_add("bosses")
		"king_split":
			Audio.play("pop_big", 0.8)
			_shake(0.7)
			fx.goo(e[2], e[3], Color("#FFCF33"), 30, 1.5)
			banner.emit("THE KING SPLITS!", Color("#FFC93C"))
		"teleport":
			fx.twinkle(e[2], e[3], Color("#B58CFF"), 12)
			fx.twinkle(e[4], e[3], Color("#B58CFF"), 12)
			Audio.play("portal_open", 1.3)
		"minions":
			Audio.play("split", 0.8)
		"chute":
			fx.confetti(e[2], e[3], 10, 400.0)
			Audio.play("pop_small", 1.5)
		"comet_land":
			fx.smoke(e[2], BattleSim.GROUND - 8, 3, Color(1, 0.8, 0.6, 0.5))
			fx.decal(e[2], Color("#FF9030"), 90.0)
			Audio.play("hit_soft", 0.7)
		"fizz":
			Audio.play("bomb", 1.4, -6.0)
		"ice":
			Audio.play("freeze", 1.3, -6.0)
		"wind":
			banner.emit("WIND SHIFT!", Color("#BFF4FF"))
		"rift":
			Audio.play("portal_open", 0.8)
		"win":
			_ended = true
			Audio.laser(false)
			_hitstop = 0.12
			_end_timer = 1.6
			Audio.play("pop_big", 0.9)
		"lose":
			_ended = true
			Audio.laser(false)
			_end_timer = 1.3

# ---------------------------------------------------------------- shake

func _shake(amount: float) -> void:
	if reduced_motion:
		return
	_trauma = min(_trauma + amount * 0.5, 1.0)

func _update_shake(delta: float) -> void:
	_trauma = max(_trauma - delta * 1.8, 0.0)
	_shake_t += delta * 40.0
	var k := _trauma * _trauma
	position = _stage_base + Vector2(sin(_shake_t * 1.1) * 22.0 * k, cos(_shake_t * 1.37) * 18.0 * k)
	rotation = sin(_shake_t * 0.9) * 0.012 * k

func set_base(p: Vector2) -> void:
	_stage_base = p
	position = p


## Ground shadows under Gloobs (size/alpha by height).
class ShadowLayer extends Node2D:
	var view: BattleView
	func _draw() -> void:
		if view == null or view.sim == null:
			return
		for b in view.sim.blobs:
			if not b.alive or b.chute:
				continue
			var h := clampf((BattleSim.GROUND - (b.y + b.r)) / 900.0, 0.0, 1.0)
			var w := b.r * (1.1 - h * 0.5)
			draw_set_transform(Vector2(b.x, BattleSim.GROUND + 4), 0, Vector2(1.0, 0.2))
			draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.22 * (1.0 - h * 0.7)))
		draw_set_transform(Vector2.ZERO)
		# goo string between linked twins
		for b in view.sim.blobs:
			if b.alive and b.link and b.link.alive and b.id < b.link.id:
				var a := Vector2(b.x, b.y)
				var c := Vector2(b.link.x, b.link.y)
				var mid := (a + c) * 0.5 + Vector2(0, 40)
				var pts := PackedVector2Array()
				for i in 13:
					var t := float(i) / 12.0
					pts.append(a.lerp(mid, t).lerp(mid.lerp(c, t), t))
				draw_polyline(pts, Color("#1A0F3C"), 16, true)
				draw_polyline(pts, Color(GloobNode.COLORS[b.color % 8][0]), 9, true)


## Coins, gems and power-up capsules.
class PickupLayer extends Node2D:
	var view: BattleView
	var _coin: Texture2D
	var _gem: Texture2D
	var _strip: Texture2D
	var _pu := {}
	func _ready() -> void:
		_coin = GameIcon.texture("coin")
		if ResourceLoader.exists("res://assets/sprites/pickups/coin_strip.png"):
			_strip = load("res://assets/sprites/pickups/coin_strip.png")
		if ResourceLoader.exists("res://assets/sprites/pickups/gem.png"):
			_gem = load("res://assets/sprites/pickups/gem.png")
		if _gem == null:
			_gem = GameIcon.texture("gem")
		for k in ["rapid", "spread", "freeze", "shield", "magnet", "bomb"]:
			var p := "res://assets/sprites/pickups/pu_%s.png" % k
			if ResourceLoader.exists(p):
				_pu[k] = load(p)
	func _draw() -> void:
		if view == null or view.sim == null:
			return
		var t := Time.get_ticks_msec() * 0.001
		for p in view.sim.pickups:
			var pos := Vector2(p.x, p.y)
			match p.kind:
				"coin":
					if _strip:
						var fr := int(t * 14.0 + p.x * 0.05) % 8
						draw_texture_rect_region(_strip, Rect2(pos - Vector2(28, 28), Vector2(56, 56)), Rect2(fr * 120, 0, 120, 120))
					else:
						var sx := absf(cos(t * 6.0 + p.x * 0.01))
						draw_set_transform(pos, 0, Vector2(maxf(sx, 0.15), 1.0))
						VectorIcons.draw_icon(self, "coin", Rect2(-26, -26, 52, 52))
						draw_set_transform(Vector2.ZERO)
				"gem":
					draw_texture_rect(BattleView.GLOW, Rect2(pos - Vector2(50, 50), Vector2(100, 100)), false, Color(1, 0.4, 0.8, 0.5))
					if _gem:
						draw_texture_rect(_gem, Rect2(pos - Vector2(30, 30), Vector2(60, 60)), false)
					else:
						VectorIcons.draw_icon(self, "gem", Rect2(pos - Vector2(30, 30), Vector2(60, 60)))
				_:
					var c := Color(BattleView.PU_COLORS.get(p.kind, "#FFFFFF"))
					var bob := sin(t * 4.0 + p.x) * 6.0
					var q := pos + Vector2(0, bob)
					draw_texture_rect(BattleView.GLOW, Rect2(q - Vector2(80, 80), Vector2(160, 160)), false, Color(c.r, c.g, c.b, 0.55))
					if _pu.has(p.kind):
						draw_texture_rect(_pu[p.kind], Rect2(q - Vector2(44, 44), Vector2(88, 88)), false)
					else:
						draw_circle(q, 40, Color("#1A0F3C"))
						draw_circle(q, 35, c)
						draw_circle(q + Vector2(-10, -12), 12, Color(1, 1, 1, 0.6))
						var f := UIKit.font("display")
						var letter: String = str(p.kind).substr(0, 1).to_upper()
						draw_string(f, q + Vector2(-13, 13), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)


## Boss/hazard telegraphs and projectiles, ice patches and spawn portals.
class HazardLayer extends Node2D:
	var view: BattleView
	func _draw() -> void:
		if view == null or view.sim == null:
			return
		var t := Time.get_ticks_msec() * 0.001
		for w in view._warns:
			_portal(w, t)
		for h in view.sim.hazards:
			if not h.alive:
				continue
			var tel: float = h.tel
			match h.kind:
				"ice_patch":
					draw_set_transform(Vector2(h.x, BattleSim.GROUND + 6), 0, Vector2(1, 0.16))
					draw_circle(Vector2.ZERO, h.w * 0.5, Color(0.75, 0.95, 1.0, 0.75))
					draw_set_transform(Vector2.ZERO)
				"drop", "column":
					if tel > 0.0:
						var pulse := 0.5 + 0.5 * sin(t * 18.0)
						draw_line(Vector2(h.x, view._view_top), Vector2(h.x, BattleSim.GROUND), Color(1, 0.3, 0.35, 0.18 + 0.12 * pulse), h.r * 2.0)
						draw_set_transform(Vector2(h.x, BattleSim.GROUND + 4), 0, Vector2(1, 0.25))
						draw_circle(Vector2.ZERO, h.r * (1.6 - tel * 0.4), Color(1, 0.25, 0.3, 0.45 + 0.3 * pulse))
						draw_set_transform(Vector2.ZERO)
						_warn_icon(Vector2(h.x, BattleSim.GROUND - 90), pulse)
					else:
						var c := Color("#FFC93C") if h.kind == "drop" else Color("#CFF4FF")
						draw_texture_rect(BattleView.GLOW, Rect2(Vector2(h.x, h.y) - Vector2(h.r, h.r) * 2.0, Vector2(h.r, h.r) * 4.0), false, Color(c.r, c.g, c.b, 0.6))
						if h.kind == "drop":
							draw_colored_polygon(VectorIcons.star_points(Vector2(h.x, h.y), h.r, h.r * 0.5, 5, t * 6.0), c)
						else:
							draw_colored_polygon(PackedVector2Array([Vector2(h.x - h.r * 0.6, h.y - h.r * 1.6), Vector2(h.x + h.r * 0.6, h.y - h.r * 1.6), Vector2(h.x, h.y + h.r)]), c)
				"arc":
					var land := Vector2(h.tx, BattleSim.GROUND + 4)
					draw_set_transform(land, 0, Vector2(1, 0.25))
					draw_circle(Vector2.ZERO, h.r * 1.8, Color(1, 0.35, 0.1, 0.45 + 0.25 * sin(t * 16.0)))
					draw_set_transform(Vector2.ZERO)
					draw_texture_rect(BattleView.GLOW, Rect2(Vector2(h.x, h.y) - Vector2(70, 70), Vector2(140, 140)), false, Color(1, 0.5, 0.1, 0.8))
					draw_circle(Vector2(h.x, h.y), h.r, Color("#FF6A1F"))
					draw_circle(Vector2(h.x, h.y) + Vector2(-8, -8), h.r * 0.45, Color("#FFD36A"))
				"laser":
					var x0 := 0.0 if h.side < 0 else 540.0
					if tel > 0.0:
						var pulse := 0.5 + 0.5 * sin(t * 20.0)
						draw_rect(Rect2(x0, BattleSim.ROVER_Y - 70, 540, 140), Color(1, 0.2, 0.3, 0.14 + 0.12 * pulse))
						for k in 6:
							var xx := x0 + 40.0 + k * 90.0
							draw_line(Vector2(xx, BattleSim.ROVER_Y - 70), Vector2(xx + 40, BattleSim.ROVER_Y + 70), Color(1, 0.3, 0.3, 0.35), 8)
						_warn_icon(Vector2(x0 + 270, BattleSim.ROVER_Y - 140), pulse)
					else:
						draw_texture_rect(BattleView.BEAM, Rect2(x0, BattleSim.ROVER_Y - 60, 540, 120), false, Color(1, 0.3, 0.4, 0.95))
						draw_rect(Rect2(x0, BattleSim.ROVER_Y - 10, 540, 20), Color(1, 0.95, 0.95, 0.9))
				"orb":
					var p := Vector2(h.x, h.y)
					draw_texture_rect(BattleView.GLOW, Rect2(p - Vector2(80, 80), Vector2(160, 160)), false, Color(0.7, 0.4, 1.0, 0.8))
					draw_circle(p, h.r, Color("#8A4DFF"))
					draw_circle(p, h.r * 0.5, Color("#E6D8FF"))
				"goo":
					draw_circle(Vector2(h.x, h.y), h.r + 4, Color("#1A0F3C"))
					draw_circle(Vector2(h.x, h.y), h.r, Color("#9BE84A"))
	## Spawn portal: opens fast, swirls in two directions around a dark core while sparkles are
	## pulled in, then flares just before the Gloob drops out.
	func _portal(w: Array, t: float) -> void:
		var left: float = clampf(w[3] / 0.75, 0.0, 1.0)
		var k := 1.0 - left
		var c: Color = w[2]
		var pos := Vector2(w[0], w[1])
		var open := 1.0 - pow(1.0 - clampf(k * 2.2, 0.0, 1.0), 3.0)
		var R := 118.0 * (0.25 + 0.75 * open)
		draw_set_transform(pos, 0.0, Vector2(1.0, 0.5 if w[4] != "side" else 1.0))
		draw_texture_rect(BattleView.GLOW, Rect2(Vector2(-R, -R) * 1.9, Vector2(R, R) * 3.8), false, Color(c.r, c.g, c.b, 0.75 * open))
		draw_circle(Vector2.ZERO, R * 0.7, Color(c.r * 0.55, c.g * 0.55, c.b * 0.6, 0.9 * open))
		draw_circle(Vector2.ZERO, R * 0.5, Color(c.r * 0.8, c.g * 0.8, c.b * 0.85, 0.9 * open))
		draw_texture_rect(BattleView.GLOW, Rect2(Vector2(-R, -R) * 0.55, Vector2(R, R) * 1.1), false, Color(1, 1, 1, 0.55 * open))
		draw_arc(Vector2.ZERO, R * 0.7, 0.0, TAU, 40, Color(1, 1, 1, 0.6 * open), 4.0, true)
		for i in 3:
			var a0 := t * 5.0 + float(i) * TAU / 3.0
			draw_arc(Vector2.ZERO, R * (0.72 + 0.08 * float(i)), a0, a0 + 1.7, 18, Color(1, 1, 1, 0.85 * open), 7.0, true)
			var a1 := -t * 7.5 + float(i) * TAU / 3.0
			draw_arc(Vector2.ZERO, R * 0.98, a1, a1 + 1.0, 14, Color(c.r, c.g, c.b, 0.95 * open).lightened(0.35), 5.0, true)
		for i in 7:
			var a := float(i) * TAU / 7.0 + t * 2.2
			var d := R * (1.35 - fmod(t * 1.6 + float(i) * 0.143, 1.0) * 1.0)
			draw_circle(Vector2(cos(a), sin(a)) * d, 5.0, Color(1, 1, 1, 0.8 * open))
		if left < 0.22:
			var f := 1.0 - left / 0.22
			draw_texture_rect(BattleView.GLOW, Rect2(Vector2(-R, -R) * 1.2 * (0.6 + f), Vector2(R, R) * 2.4 * (0.6 + f)), false, Color(1, 1, 1, 0.7 * f))
		draw_set_transform(Vector2.ZERO)

	func _warn_icon(p: Vector2, pulse: float) -> void:
		var pts := PackedVector2Array([p + Vector2(0, -38), p + Vector2(36, 26), p + Vector2(-36, 26)])
		draw_colored_polygon(pts, Color(1, 0.85, 0.2, 0.75 + 0.25 * pulse))
		draw_polyline(pts + PackedVector2Array([pts[0]]), Color("#1A0F3C"), 6, true)
		draw_line(p + Vector2(0, -16), p + Vector2(0, 6), Color("#1A0F3C"), 8, true)
		draw_circle(p + Vector2(0, 16), 4, Color("#1A0F3C"))


## Pulse-laser weapon beam and the Mega Beam super.
class BeamLayer extends Node2D:
	var view: BattleView
	func _draw() -> void:
		if view == null or view.sim == null:
			return
		var s := view.sim
		var x: float = view.rover.position.x
		var muzzle := BattleSim.MUZZLE_Y - 20.0
		if s.weapon == "pulse_laser" and s.laser_on and not s.won:
			var top := view._view_top
			for b in s.blobs:
				if b.id == s.laser_target_id:
					top = b.y + b.r * 0.6
			var w := 36.0 + 26.0 * (s.current_streams() - 1)
			var flick := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.05)
			draw_texture_rect(BattleView.BEAM, Rect2(x - w, top, w * 2.0, muzzle - top), false, Color(0.4, 1.0, 0.9, 0.9 * flick))
			draw_rect(Rect2(x - w * 0.18, top, w * 0.36, muzzle - top), Color(1, 1, 1, 0.9))
			draw_texture_rect(BattleView.GLOW, Rect2(Vector2(x, top) - Vector2(80, 80), Vector2(160, 160)), false, Color(0.6, 1.0, 0.95, 0.9))
		if s.super_t > 0.0 and s.super_kind == "mega_beam":
			var top2 := view._view_top
			var w2 := 150.0 + sin(Time.get_ticks_msec() * 0.03) * 12.0
			draw_texture_rect(BattleView.BEAM, Rect2(x - w2, top2, w2 * 2.0, muzzle - top2), false, Color(1.0, 0.45, 0.85, 0.95))
			draw_rect(Rect2(x - 26, top2, 52, muzzle - top2), Color(1, 1, 1, 0.95))
		if s.super_t > 0.0 and s.super_kind == "freeze_nova":
			draw_rect(Rect2(-60, view._view_top, 1200, 2000), Color(0.6, 0.9, 1.0, 0.12))


## Darkened margins beyond the arena walls (only visible on wide screens).
class ArenaCurtains extends Node2D:
	var view_top := 0.0
	func _draw() -> void:
		for sd in [-1.0, 1.0]:
			var x0: float = 0.0 if float(sd) < 0.0 else 1080.0
			var x1: float = x0 + float(sd) * 800.0
			var pts := PackedVector2Array([Vector2(x0, view_top - 200), Vector2(x1, view_top - 200), Vector2(x1, 2600), Vector2(x0, 2600)])
			draw_polygon(pts, PackedColorArray([Color(0.06, 0.08, 0.2, 0.35), Color(0.06, 0.08, 0.2, 0.55), Color(0.06, 0.08, 0.2, 0.55), Color(0.06, 0.08, 0.2, 0.35)]))
			draw_line(Vector2(x0, view_top - 200), Vector2(x0, 2600), Color(1, 1, 1, 0.35), 6)


## Night mode: darkness with the rover headlight cone and Gloob glows punched through.
class NightOverlay extends Node2D:
	var view: BattleView
	func _process(_d: float) -> void:
		queue_redraw()
	func _draw() -> void:
		if view == null or view.sim == null:
			return
		var x: float = view.rover.position.x
		draw_rect(Rect2(-60, view._view_top - 100, 1200, 2200), Color(0.02, 0.0, 0.08, 0.32))
		var cone := PackedVector2Array([Vector2(x - 30, BattleSim.MUZZLE_Y), Vector2(x - 260, view._view_top), Vector2(x + 260, view._view_top), Vector2(x + 30, BattleSim.MUZZLE_Y)])
		draw_polygon(cone, PackedColorArray([Color(1, 0.95, 0.7, 0.22), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.0), Color(1, 0.95, 0.7, 0.22)]))
