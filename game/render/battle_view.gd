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
## Quiet per-cannon shot sound: [sound, volume dB]. The Tesla Coil plays on its zap, the laser has a loop.
const SHOT_SFX := {
	"blaster": ["shot_blaster", -12.0], "twin_spread": ["shot_spread", -12.0], "ricochet": ["shot_ricochet", -10.0],
	"rocket_pod": ["shot_rocket", -10.0], "gatling": ["shot_gatling", -14.0], "plasma_orb": ["shot_plasma", -8.0],
	"frost_shard": ["shot_frost", -11.0],
}
## Projectile colour and size per bullet kind (0 bolt uses the equipped trail colour).
const KIND_LOOK := {1: ["#FFC93C", 54.0], 2: ["#FF7A3D", 60.0], 3: ["#FF5FAE", 120.0], 4: ["#FFB347", 44.0], 6: ["#8FF0FF", 66.0], 7: ["#FF5FAE", 50.0], 8: ["#7CF2FF", 40.0]}
## Projectile art of the data-driven cannons: look -> [colour, size, mode]. Modes: bolt (stretched along its
## flight), round (soft disc), star (spinning star), flame (glowing particles that grow and redden), orb (drawn
## by the beam layer).
const LOOKS := {
	"pellet": ["#FFD166", 34.0, "round"], "burst": ["#7CF2FF", 54.0, "bolt"], "wave": ["#B6FF6A", 58.0, "bolt"],
	"flame": ["#FF9A3D", 70.0, "flame"], "boomerang": ["#FFB347", 100.0, "star"], "star": ["#FFE45C", 80.0, "star"],
	"acid": ["#9CF56A", 42.0, "round"], "shell": ["#FF9AD0", 60.0, "round"], "spiral": ["#FF5FD8", 52.0, "bolt"],
	"sniper": ["#FFFFFF", 110.0, "bolt"], "micro": ["#FF7A3D", 46.0, "bolt"], "thunder": ["#9FE8FF", 70.0, "orb"],
	"shrapnel": ["#FFC93C", 54.0, "round"], "shard": ["#FFE08A", 26.0, "bolt"], "cryo": ["#BFF6FF", 56.0, "bolt"],
	"inferno": ["#FF6A1F", 76.0, "round"], "void": ["#7A3DFF", 90.0, "orb"], "meteor": ["#FF8A3D", 86.0, "round"],
	"rail": ["#E6F7FF", 40.0, "bolt"], "prism": ["#9FF0FF", 40.0, "bolt"], "sun": ["#FFD24D", 40.0, "bolt"],
	"rainbow": ["#FFFFFF", 40.0, "bolt"],
}
## Shot sounds of the data-driven cannons: [sound, pitch, dB] (beams use the laser loop).
const SPEC_SFX := {
	"scatter_gun": ["shot_spread", 0.85, -10.0], "burst_rifle": ["shot_blaster", 1.1, -12.0], "wave_gun": ["shot_blaster", 0.9, -12.0],
	"flame_jet": ["shot_spread", 0.6, -16.0], "boomerang": ["shot_ricochet", 0.9, -10.0], "star_thrower": ["shot_ricochet", 1.2, -10.0],
	"acid_spitter": ["shot_spread", 1.3, -12.0], "bubble_mortar": ["shot_rocket", 0.8, -9.0], "spiral_blaster": ["shot_blaster", 1.25, -12.0],
	"star_sniper": ["shot_plasma", 0.7, -7.0], "rail_gun": ["shot_plasma", 1.4, -7.0], "swarm_launcher": ["shot_rocket", 1.3, -11.0],
	"thunder_cannon": ["shot_tesla", 0.8, -8.0], "shrapnel_cannon": ["shot_rocket", 1.0, -9.0], "cryo_storm": ["shot_frost", 1.0, -10.0],
	"inferno": ["shot_rocket", 0.7, -8.0], "void_launcher": ["shot_plasma", 0.55, -7.0], "meteor_gun": ["shot_rocket", 0.6, -8.0],
}
## Beam colours of the beam cannons.
const BEAM_COLS := {
	"prism_beam": ["#9FF0FF", "#FF9AD0", "#FFFFFF"], "sun_lance": ["#FFD24D"],
	"rainbow_ray": ["#FF5F6D", "#FFB347", "#FFE45C", "#7CFF8A", "#7CC8FF"],
}
const SIDE_SFX := {"wing_blasters": ["shot_blaster", 1.45, -16.0], "seeker_missiles": ["shot_rocket", 1.3, -14.0], "arc_drone": ["shot_tesla", 1.4, -15.0]}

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
var _bullet_glow: FxParticles
var _round: FxParticles
var _round_core: FxParticles
var _stars: FxParticles
## Rail Gun flashes: [x, life].
var _rails := []
## Tesla lightning bolts on screen: [flat points, life, max life, hits].
var _zaps := []
## Portal flashes where a ball left / came back through a side edge: [x, y, colour, life].
var _edge_portals := []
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
var _pods: SidePodLayer
## Interpolation factor between the last two simulation steps (0..1), shared with the draw layers.
var _alpha := 1.0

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
	var atmo := Atmosphere.new()
	atmo.setup(_view_top, int(lvl.get("tod", 0)), night or int(lvl.get("tod", 0)) == 2, _quality_low)
	add_child(atmo)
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
	var side_id: String = str(loadout.get("side", ""))
	if side_id != "" and ResourceLoader.exists("res://assets/sprites/sides/%s.png" % side_id):
		_pods = SidePodLayer.new()
		_pods.view = self
		_pods.setup(side_id)
		add_child(_pods)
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
	_bullet_glow = FxParticles.new()
	_bullet_glow.setup(GLOW, true, 420)
	add_child(_bullet_glow)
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
	_round = FxParticles.new()
	_round.setup(DISC, false, 300)
	add_child(_round)
	_round_core = FxParticles.new()
	_round_core.setup(GLOW, true, 300)
	add_child(_round_core)
	_stars = FxParticles.new()
	_stars.setup(SPARKLE, true, 200)
	add_child(_stars)
	add_child(fx)
	if night:
		var dark := NightOverlay.new()
		dark.view = self
		add_child(dark)
	var vig := Atmosphere.Vignette.new()
	vig.view_top = _view_top
	add_child(vig)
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
	_alpha = clampf(alpha, 0.0, 1.0)
	var prev_x := rover.position.x
	# interpolate between simulation steps: smooth at any frame rate, no extra lag behind the finger
	rover.position.x = lerpf(sim.prev_rx, sim.rx, _alpha)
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
	elif Weapons.is_beam(sim.weapon):
		Audio.laser(sim.beam_on and not sim.won and not sim.lost)
	for w in _warns:
		w[3] -= delta
	_warns = _warns.filter(func(w): return w[3] > 0.0)
	for z in _zaps:
		z[1] -= delta
	_zaps = _zaps.filter(func(z): return z[1] > 0.0)
	for p in _edge_portals:
		p[3] -= delta
	_edge_portals = _edge_portals.filter(func(p): return p[3] > 0.0)
	for rl in _rails:
		rl[1] -= delta
	_rails = _rails.filter(func(rl): return rl[1] > 0.0)
	# burning Gloobs (flame, acid, inferno) smoulder
	if Engine.get_process_frames() % 3 == 0 and not _quality_low:
		for b in sim.blobs:
			if b.alive and b.burn_t > 0.0:
				fx.additive.spawn(b.x + randf_range(-b.r, b.r) * 0.6, b.y - b.r * 0.5, randf_range(-30, 30), randf_range(-220, -120), 0.45, randf_range(24, 40), Color(1.0, 0.55, 0.15, 0.85), -60.0, 1.2)
	rover.super_ready = sim.super_charge >= 1.0 and sim.super_t <= 0.0
	_coin_pitch_t -= delta
	if _coin_pitch_t <= 0.0:
		_coin_pitch = 1.0

func _draw_bullets(delta: float) -> void:
	_bullets.clear()
	_bullet_core.clear()
	_bullet_trail.clear()
	_bullet_glow.clear()
	_round.clear()
	_round_core.clear()
	_stars.clear()
	var fever := sim.fever_t > 0.0
	var t := Time.get_ticks_msec() * 0.001
	var frame := Engine.get_process_frames()
	var a := _alpha
	for bl in sim.bullets:
		var bx := lerpf(bl.px, bl.x, a)
		var by := lerpf(bl.py, bl.y, a)
		var c := _trail_color
		var sz := 74.0
		if KIND_LOOK.has(bl.kind):
			c = Color(KIND_LOOK[bl.kind][0])
			sz = KIND_LOOK[bl.kind][1]
		if (fever or _trail_rainbow) and bl.kind != 5:
			c = Color.from_hsv(fmod(t * 1.5 + bl.x * 0.002, 1.0), 0.65, 1.0)
		if bl.crit:
			c = Color("#FFF27A")
		if bl.kind == BattleSim.SPEC_KIND:
			if _draw_spec_bullet(bl, bx, by, t, frame):
				continue
			var lk: Array = LOOKS.get(bl.look, ["#FFFFFF", 50.0, "bolt"])
			c = Color(lk[0])
			sz = lk[1]
			if bl.crit:
				c = Color("#FFF27A")
		if bl.kind == 5:
			# plasma orbs are drawn by the beam layer; here only their sparkle trail
			if frame % 2 == 0 and not _quality_low:
				fx.additive.spawn(bx + randf_range(-22, 22), by + randf_range(-10, 30), randf_range(-60, 60), randf_range(40, 160), 0.4, randf_range(18, 34), Color(0.8, 0.55, 1.0, 0.8), 0.0, 1.5)
			continue
		if bl.kind == 6 and frame % 3 == 0 and not _quality_low:
			fx.additive.spawn(bx + randf_range(-8, 8), by + 30, randf_range(-40, 40), randf_range(20, 90), 0.3, randf_range(12, 22), Color(0.75, 0.97, 1.0, 0.8), 0.0, 2.0)
		if bl.kind == 7 and frame % 2 == 0 and not _quality_low:
			fx.smoke(bx, by + 20, 1, Color(1, 1, 1, 0.22))
		# soft halo under every projectile (reads as bloom)
		_bullet_glow.spawn(bx, by, 0, 0, 1.0, sz * 1.55, Color(c.r, c.g, c.b, 0.3), 0.0)
		var ang := atan2(bl.vy, bl.vx) + PI * 0.5
		# rotation is applied through the "rot" slot (stretch 0)
		var dir := Vector2(bl.vx, bl.vy).normalized()
		_bullet_trail.spawn(bx - dir.x * sz * 0.9, by - dir.y * sz * 0.9, 0, 0, 1.0, sz * 2.4, Color(c.r, c.g, c.b, 0.45), 0.0)
		_bullet_trail.rot[_bullet_trail.n - 1] = ang
		_bullets.spawn(bx, by, 0, 0, 1.0, sz, Color(c.r, c.g, c.b, 1.0), 0.0)
		_bullets.rot[_bullets.n - 1] = ang
		_bullet_core.spawn(bx, by, 0, 0, 1.0, sz * 0.9, Color(1, 1, 1, 0.55), 0.0)
		_bullet_core.rot[_bullet_core.n - 1] = ang
	_bullet_glow.step(0.0)
	_bullet_trail.step(0.0)
	_bullets.step(0.0)
	_bullet_core.step(0.0)
	_round.step(0.0)
	_round_core.step(0.0)
	_stars.step(0.0)

## Draws a data-driven projectile that is not a plain bolt. Returns true when done (bolts fall through to the
## shared bolt drawing).
func _draw_spec_bullet(bl, bx: float, by: float, t: float, frame: int) -> bool:
	var lk: Array = LOOKS.get(bl.look, ["#FFFFFF", 50.0, "bolt"])
	var c := Color(lk[0])
	var sz: float = lk[1]
	match lk[2]:
		"round":
			_bullet_glow.spawn(bx, by, 0, 0, 1.0, sz * 2.1, Color(c.r, c.g, c.b, 0.4), 0.0)
			_round.spawn(bx, by, 0, 0, 1.0, sz, c, 0.0)
			_round_core.spawn(bx - sz * 0.12, by - sz * 0.14, 0, 0, 1.0, sz * 0.55, Color(1, 1, 1, 0.7), 0.0)
			if not _quality_low and frame % 2 == 0 and bl.look in ["inferno", "meteor"]:
				fx.additive.spawn(bx + randf_range(-10, 10), by + randf_range(-6, 6), randf_range(-60, 60), -bl.vy * 0.08 + randf_range(-40, 40), 0.35, randf_range(26, 44), Color(1.0, 0.55, 0.2, 0.85), -120.0, 1.5)
			elif not _quality_low and frame % 4 == 0 and bl.look == "acid":
				fx.normal.spawn(bx, by + 10, randf_range(-30, 30), 120, 0.4, 12, Color(0.6, 0.95, 0.35, 0.9), 900.0, 0.5, 0.0, 0.002)
			return true
		"star":
			_bullet_glow.spawn(bx, by, 0, 0, 1.0, sz * 1.6, Color(c.r, c.g, c.b, 0.45), 0.0)
			_stars.spawn(bx, by, 0, 0, 1.0, sz, c, 0.0)
			_stars.rot[_stars.n - 1] = t * (14.0 if bl.look == "boomerang" else 9.0) + bl.base_x
			_stars.spawn(bx, by, 0, 0, 1.0, sz * 0.5, Color(1, 1, 1, 0.9), 0.0)
			_stars.rot[_stars.n - 1] = -t * 8.0
			return true
		"flame":
			# a flame grows, cools from yellow to red and fades over its short life
			var k := clampf(bl.age / maxf(bl.life, 0.01), 0.0, 1.0)
			var fc := Color(1.0, 0.95, 0.5).lerp(Color(1.0, 0.3, 0.1), k)
			_bullet_glow.spawn(bx, by, 0, 0, 1.0, sz * (0.7 + 1.4 * k), Color(fc.r, fc.g, fc.b, 0.75 * (1.0 - k * 0.6)), 0.0)
			_round_core.spawn(bx, by, 0, 0, 1.0, sz * (0.35 + 0.5 * k), Color(1, 1, 0.85, 0.8 * (1.0 - k)), 0.0)
			return true
		"orb":
			return true
	return false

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
			var sfx: Array = SHOT_SFX.get(e[1], [])
			if not sfx.is_empty():
				Audio.play(sfx[0], 1.0, sfx[1])
			var ssx: Array = SPEC_SFX.get(e[1], [])
			if not ssx.is_empty():
				Audio.play(ssx[0], ssx[1], ssx[2])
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
		"zap":
			var zkind: String = str(e[3]) if e.size() > 3 else "tesla"
			_zaps.append([e[1], 0.13, 0.13, e[2], zkind])
			if zkind == "drone":
				Audio.play("shot_tesla", 1.4 + randf_range(-0.05, 0.05), -15.0)
				if _pods:
					_pods.kick(0.0)
			else:
				Audio.play("shot_tesla", 1.0 + randf_range(-0.06, 0.06), -8.0 if e[2] > 0 else -14.0)
			var zp: Array = e[1]
			for j in range(2, zp.size(), 2):
				fx.sparks(zp[j], zp[j + 1], Color("#9FE8FF"), 3, 520.0)
		"boom":
			var bc := Color(LOOKS.get(e[4], ["#FFD166"])[0])
			var rad: float = e[3]
			fx.ring(e[1], e[2], Color(bc.r, bc.g, bc.b, 0.9).lightened(0.2), rad * 1.1, 12.0, 0.35)
			fx.flash(e[1], e[2], bc.lightened(0.3), rad * 1.4, 0.22)
			fx.sparks(e[1], e[2], bc.lightened(0.4), 6, 600.0)
			if rad >= 140.0:
				_shake(0.2)
				Audio.play("bomb", 1.5, -14.0)
		"rail":
			_rails.append([e[1], 0.22])
			fx.sparks(e[1], BattleSim.MUZZLE_Y - 40.0, Color("#E6F7FF"), 6, 700.0)
			_shake(0.08)
		"sky":
			fx.twinkle(e[1], maxf(_view_top + 60.0, 30.0), Color("#FFB347"), 4)
		"side_shot":
			if _pods:
				_pods.kick(float(e[2]))
			var ss: Array = SIDE_SFX.get(e[1], [])
			if not ss.is_empty():
				Audio.play(ss[0], ss[1], ss[2])
		"chill":
			fx.sparks(e[2], e[3], Color("#CFF7FF"), 5, 420.0)
			Audio.play("freeze", 1.7, -14.0)
		"warp":
			var wn: GloobNode = _gloobs.get(e[1])
			if wn:
				wn.snap()
			var wc := _gcol(wn.blob.color).lightened(0.35) if wn else Color.WHITE
			_edge_portals.append([0.0 if e[2] < 540.0 else 1080.0, e[4], wc, 0.5])
			_edge_portals.append([0.0 if e[3] < 540.0 else 1080.0, e[4], wc, 0.5])
			Audio.play("portal_open", 1.45, -10.0)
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
			fx.glints(e[2], e[3], c.lightened(0.5), 4 + e[4])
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
			fx.glints(e[2], e[3], c.lightened(0.5), 8)
			fx.glow(e[2], e[3], c.lightened(0.2), 340.0, 0.3)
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
			if OS.is_debug_build():
				print("BLOBFALL_SUPER fired kind=%s finger_down=%s rover_x=%d" % [e[1], finger_down, int(sim.rx)])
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
		var a: float = view._alpha
		for p in view.sim.pickups:
			var pos := Vector2(lerpf(p.px, p.x, a), lerpf(p.py, p.y, a))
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
		for ep in view._edge_portals:
			_edge_portal(ep, t)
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

	## Upright glowing slit on a side wall where a ball wrapped through.
	func _edge_portal(ep: Array, t: float) -> void:
		var k: float = clampf(ep[3] / 0.5, 0.0, 1.0)
		var open := sin(k * PI)
		var c: Color = ep[2]
		var p := Vector2(ep[0], ep[1])
		draw_set_transform(p, 0.0, Vector2(0.32, 1.0))
		draw_texture_rect(BattleView.GLOW, Rect2(Vector2(-200, -200), Vector2(400, 400)), false, Color(c.r, c.g, c.b, 0.8 * open))
		draw_arc(Vector2.ZERO, 120.0 * (0.6 + 0.4 * open), 0.0, TAU, 40, Color(1, 1, 1, 0.85 * open), 9.0, true)
		draw_arc(Vector2.ZERO, 100.0 * (0.6 + 0.4 * open), t * 6.0, t * 6.0 + 2.2, 20, Color(c.r, c.g, c.b, open), 7.0, true)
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
		if s.weapon == "pulse_laser" and s.laser_on and not s.won and not s.lost:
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
		var t := Time.get_ticks_msec() * 0.001
		# Plasma Orb: glowing core with counter-rotating energy arcs
		for bl in s.bullets:
			if bl.kind != 5:
				continue
			var p := Vector2(lerpf(bl.px, bl.x, view._alpha), lerpf(bl.py, bl.y, view._alpha))
			draw_texture_rect(BattleView.GLOW, Rect2(p - Vector2(130, 130), Vector2(260, 260)), false, Color(0.72, 0.42, 1.0, 0.6))
			draw_texture_rect(BattleView.GLOW, Rect2(p - Vector2(60, 60), Vector2(120, 120)), false, Color(0.9, 0.8, 1.0, 0.85))
			for k in 3:
				var a0 := t * 9.0 + k * TAU / 3.0
				draw_arc(p, 44.0, a0, a0 + 1.5, 14, Color(0.86, 0.68, 1.0, 0.95), 6.0, true)
				var a1 := -t * 13.0 + k * TAU / 3.0
				draw_arc(p, 30.0, a1, a1 + 1.1, 10, Color(0.55, 0.95, 1.0, 0.9), 4.0, true)
			draw_circle(p, 22.0, Color(0.97, 0.92, 1.0, 1.0))
		# beam cannons (Prism Beam, Sun Lance, Rainbow Ray): beams fan out from the muzzle
		if s.beam_on and not s.won and not s.lost and not s.wspec.is_empty():
			var cols: Array = BattleView.BEAM_COLS.get(s.weapon, ["#9FF0FF"])
			var angles: Array = s.wspec["beam"]
			var bw: float = float(s.wspec["beam_w"])
			var fl := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.05)
			var mz := Vector2(x, muzzle)
			for i in angles.size():
				var bc := Color(cols[i % cols.size()])
				var dir := s.beam_dir(float(angles[i]))
				draw_set_transform(mz, atan2(dir.x, -dir.y))
				draw_texture_rect(BattleView.BEAM, Rect2(-bw * 1.6, -2800, bw * 3.2, 2800), false, Color(bc.r, bc.g, bc.b, 0.85 * fl))
				draw_rect(Rect2(-bw * 0.3, -2800, bw * 0.6, 2800), Color(1, 1, 1, 0.85))
				draw_set_transform(Vector2.ZERO)
			draw_texture_rect(BattleView.GLOW, Rect2(mz - Vector2(90, 90), Vector2(180, 180)), false, Color(1, 1, 1, 0.8))
		# Rail Gun: a bright line that fades fast
		for rl in view._rails:
			var rk: float = rl[1] / 0.22
			var rx: float = rl[0]
			draw_rect(Rect2(rx - 30.0 * rk, view._view_top, 60.0 * rk, muzzle - view._view_top), Color(0.6, 0.9, 1.0, 0.35 * rk))
			draw_rect(Rect2(rx - 6.0, view._view_top, 12.0, muzzle - view._view_top), Color(1, 1, 1, rk))
		# Void and Thunder orbs
		var tt := Time.get_ticks_msec() * 0.001
		for bl in s.bullets:
			if bl.kind != BattleSim.SPEC_KIND or not (bl.look == "void" or bl.look == "thunder"):
				continue
			var op := Vector2(lerpf(bl.px, bl.x, view._alpha), lerpf(bl.py, bl.y, view._alpha))
			if bl.look == "void":
				# a small black hole: violet halo, bright event-horizon rim and swirling arms pulled inward
				var pulse := 0.9 + 0.1 * sin(tt * 9.0)
				draw_texture_rect(BattleView.GLOW, Rect2(op - Vector2(170, 170) * pulse, Vector2(340, 340) * pulse), false, Color(0.6, 0.25, 1.0, 0.95))
				draw_texture_rect(BattleView.GLOW, Rect2(op - Vector2(90, 90), Vector2(180, 180)), false, Color(1.0, 0.5, 0.9, 0.7))
				for k in 4:
					var a0 := tt * 6.0 + k * TAU / 4.0
					draw_arc(op, 66.0, a0, a0 + 1.1, 16, Color(0.9, 0.6, 1.0, 0.9), 8.0, true)
					draw_arc(op, 54.0, -a0 * 1.3, -a0 * 1.3 + 0.8, 12, Color(1.0, 0.75, 1.0, 0.9), 5.0, true)
				draw_circle(op, 44.0, Color(0.95, 0.7, 1.0, 1.0))
				draw_circle(op, 38.0, Color(0.06, 0.0, 0.14, 1.0))
				draw_circle(op + Vector2(-11, -12), 8.0, Color(0.85, 0.7, 1.0, 0.85))
			else:
				draw_texture_rect(BattleView.GLOW, Rect2(op - Vector2(100, 100), Vector2(200, 200)), false, Color(0.5, 0.85, 1.0, 0.75))
				draw_circle(op, 24.0, Color(0.9, 0.98, 1.0, 1.0))
				for k in 4:
					var a1 := randf() * TAU
					var p1 := op + Vector2(cos(a1), sin(a1)) * 26.0
					var p2 := op + Vector2(cos(a1 + 0.4), sin(a1 + 0.4)) * 52.0
					draw_line(p1, p2, Color(0.75, 0.95, 1.0, 0.9), 3.0, true)
		# Side Lasers: two beams tilted outward from the pods (pods follow the drawn rover)
		if s.side_laser_on and view._pods and not s.won and not s.lost:
			var flick := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.045)
			for sx in [-1.0, 1.0]:
				var o := view._pods.muzzle(sx)
				var dir := s.side_laser_dir(sx)
				draw_set_transform(o, atan2(dir.x, -dir.y))
				draw_texture_rect(BattleView.BEAM, Rect2(-22, -2600, 44, 2600), false, Color(1.0, 0.45, 0.85, 0.85 * flick))
				draw_rect(Rect2(-5, -2600, 10, 2600), Color(1, 0.9, 0.97, 0.9))
				draw_set_transform(Vector2.ZERO)
				draw_texture_rect(BattleView.GLOW, Rect2(o - Vector2(46, 46), Vector2(92, 92)), false, Color(1.0, 0.6, 0.9, 0.9))
		# Tesla / Arc Drone lightning: jagged bolt re-drawn every frame (flicker), glow at each strike
		if not view._zaps.is_empty():
			var muzzle_pt: Vector2 = view.rover.position + view.rover.muzzle_offset()
			for z in view._zaps:
				var k: float = z[1] / z[2]
				var pts: Array = z[0]
				var drone: bool = z.size() > 4 and z[4] == "drone"
				var thunder: bool = z.size() > 4 and z[4] == "thunder"
				var start: Vector2 = view._pods.drone_muzzle() if drone and view._pods else (Vector2(pts[0], pts[1]) if drone or thunder else muzzle_pt)
				var path := _bolt_path(pts, start)
				var outer := Color(0.75, 0.4, 1.0, 0.35 * k) if drone else Color(0.35, 0.75, 1.0, 0.35 * k)
				var mid := Color(0.9, 0.7, 1.0, 0.85 * k) if drone else Color(0.62, 0.95, 1.0, 0.85 * k)
				draw_polyline(path, outer, 16.0 if drone else 24.0, true)
				draw_polyline(path, mid, 6.0 if drone else 9.0, true)
				draw_polyline(path, Color(1, 1, 1, k), 2.5 if drone else 3.5, true)
				for j in range(2, path.size() - 1, 4):
					var a := path[j]
					var dir := (path[j + 1] - a).rotated(randf_range(-1.1, 1.1)) * randf_range(0.6, 1.2)
					draw_line(a, a + dir, Color(0.7, 0.95, 1.0, 0.7 * k), 3.0, true)
				draw_texture_rect(BattleView.GLOW, Rect2(start - Vector2(70, 70), Vector2(140, 140)), false, Color(0.55, 0.9, 1.0, 0.9 * k))
				if int(z[3]) > 0:
					for j in range(2, pts.size() - 1, 2):
						var hp := Vector2(pts[j], pts[j + 1])
						draw_texture_rect(BattleView.GLOW, Rect2(hp - Vector2(90, 90), Vector2(180, 180)), false, Color(0.5, 0.9, 1.0, 0.85 * k))

	## Jagged lightning through the flat point list (first point replaced by the coil tip).
	func _bolt_path(pts: Array, start: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.append(start)
		var a := start
		var i := 2
		while i + 1 < pts.size():
			var b := Vector2(pts[i], pts[i + 1])
			var seg := b - a
			var L := seg.length()
			var nrm := Vector2(-seg.y, seg.x) / maxf(L, 0.001)
			var steps := clampi(int(L / 48.0), 3, 14)
			for k in range(1, steps):
				var f := float(k) / float(steps)
				out.append(a + seg * f + nrm * randf_range(-1.0, 1.0) * minf(L * 0.08, 28.0))
			out.append(b)
			a = b
			i += 2
		return out


## Side weapon pods floating beside the rover (or the Arc Drone above it): bob, recoil, muzzle flash and a soft
## hover glow. Positions follow the drawn rover so pods and shots line up.
class SidePodLayer extends Node2D:
	var view: BattleView
	var side := ""
	var _tex: Texture2D
	var _info := {}
	var _t := 0.0
	var _kick := [0.0, 0.0]
	var _flash := [0.0, 0.0]
	var _drone := Vector2.ZERO
	const POD_H := 92.0
	const DRONE_H := 104.0
	func setup(id: String) -> void:
		side = id
		_tex = load("res://assets/sprites/sides/%s.png" % id)
		_info = Accessory._info("sides/" + id)
	func _ready() -> void:
		if view and view.sim:
			_drone = view.sim.drone_pos()
	func kick(sx: float) -> void:
		for k in 2:
			if sx == 0.0 or (sx < 0.0) == (k == 0):
				_kick[k] = 1.0
				_flash[k] = 1.0
	func _size() -> Vector2:
		var h := DRONE_H if side == "arc_drone" else POD_H
		return Vector2(h * _tex.get_width() / float(_tex.get_height()), h)
	## Where a pod's shots leave (sx = -1 left, 1 right), in world units.
	func muzzle(sx: float) -> Vector2:
		var k := 0 if sx < 0.0 else 1
		return BattleSim.pod_point(view.rover.position.x, sx) + Vector2(0, sin(_t * 3.0 + k * 1.7) * 6.0 + _kick[k] * 10.0)
	func drone_muzzle() -> Vector2:
		var sz := _size()
		var mz: Array = _info.get("muzzle", [0.5, 0.9])
		var pv: Array = _info.get("pivot", [0.5, 1.0])
		return _drone + Vector2(0, sin(_t * 2.4) * 10.0) + Vector2((float(mz[0]) - float(pv[0])) * sz.x, (float(mz[1]) - float(pv[1])) * sz.y)
	func _process(delta: float) -> void:
		_t += delta
		for k in 2:
			_kick[k] = maxf(_kick[k] - delta * 7.0, 0.0)
			_flash[k] = maxf(_flash[k] - delta * 10.0, 0.0)
		if view and view.sim:
			var want: Vector2 = view.sim.drone_pos()
			want.x = clampf(view.rover.position.x + (want.x - view.sim.rx), 40.0, BattleSim.W - 40.0)
			_drone = _drone.lerp(want, clampf(delta * 6.0, 0.0, 1.0))
		queue_redraw()
	func _draw() -> void:
		if _tex == null or view == null or view.sim == null:
			return
		var sz := _size()
		var mz: Array = _info.get("muzzle", [0.5, 0.05])
		if side == "arc_drone":
			var pv: Array = _info.get("pivot", [0.5, 1.0])
			var base := _drone + Vector2(0, sin(_t * 2.4) * 10.0)
			draw_texture_rect(BattleView.GLOW, Rect2(base + Vector2(-60, -30), Vector2(120, 70)), false, Color(0.6, 0.9, 1.0, 0.35))
			draw_texture_rect(_tex, Rect2(base - Vector2(float(pv[0]) * sz.x, float(pv[1]) * sz.y), sz), false)
			if _flash[0] > 0.0:
				var m := drone_muzzle()
				draw_texture_rect(BattleView.GLOW, Rect2(m - Vector2(50, 50), Vector2(100, 100)), false, Color(0.8, 0.6, 1.0, _flash[0]))
			return
		for k in 2:
			var sx := -1.0 if k == 0 else 1.0
			var m := muzzle(sx)
			var top := m - Vector2(float(mz[0]) * sz.x, float(mz[1]) * sz.y)
			# soft hover glow under the pod
			draw_set_transform(Vector2(m.x, top.y + sz.y + 6.0), 0.0, Vector2(1.0, 0.35))
			draw_texture_rect(BattleView.GLOW, Rect2(Vector2(-48, -48), Vector2(96, 96)), false, Color(0.55, 0.9, 1.0, 0.4))
			draw_set_transform(Vector2.ZERO)
			draw_texture_rect(_tex, Rect2(top, sz), false)
			if _flash[k] > 0.0:
				var f: float = _flash[k]
				draw_texture_rect(BattleView.GLOW, Rect2(m - Vector2(38, 38) * f, Vector2(76, 76) * f), false, Color(1.0, 0.95, 0.7, 0.9 * f))
				draw_circle(m, 9.0 * f, Color(1, 1, 1, f))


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
