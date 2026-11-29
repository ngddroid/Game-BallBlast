## Deterministic battle simulation (fixed 60 Hz). Pure logic, no nodes: the same code runs
## in the game (BattleView draws it) and headless in the level validator (with bots).
class_name BattleSim
extends RefCounted

const DT := 1.0 / 60.0
const W := 1080.0
const GROUND := 1590.0
const TOP := 60.0
const ROVER_Y := GROUND - 64.0
const ROVER_R := 60.0
const ROVER_MIN_X := 80.0
const ROVER_MAX_X := W - 80.0
const MUZZLE_Y := GROUND - 190.0
const G := 2300.0
const RADII := [56.0, 78.0, 104.0, 134.0, 168.0]
const APEX := [640.0, 790.0, 920.0, 1020.0, 1100.0]
const VX := [250.0, 230.0, 210.0, 190.0, 170.0]
const LEAVES := [1, 2, 4, 8, 16]
const BULLET_SPEED := 2700.0
const BULLET_R := 12.0
const PLASMA_R := 34.0
const ROVER_SPEED := 2600.0
## Fire-rate multiplier per cannon (volleys per second = rate * this).
const WEAPON_RATE := {"gatling": 2.4, "tesla_coil": 0.6, "plasma_orb": 0.45}
const CHILL_SPEED := 0.55
const CHILL_TIME := 1.0
const ZAP_CHAIN := [0.55, 0.3]
const ZAP_REACH := 380.0
## A ball left outside the arena this long is brought back through the opposite edge.
const OUT_LIMIT := 1.5
## Side weapons: share of the main weapon's damage per second, and seconds between shots.
const SIDE_SHARE := {"wing_blasters": 0.2, "seeker_missiles": 0.2, "arc_drone": 0.18, "side_lasers": 0.26}
const SIDE_PERIOD := {"wing_blasters": 0.25, "seeker_missiles": 0.9, "arc_drone": 0.6}
const POD_DX := 150.0
const POD_Y := GROUND - 150.0
const DRONE_Y := GROUND - 330.0
const SIDE_LASER_TILT := 0.21   # radians outward from vertical
## Data-driven cannons (Weapons.SPECS): gravity of lobbed shells, burn duration, chain reach.
const LOB_G := 2600.0
const BURN_TIME := 2.0
const SPEC_KIND := 9

# ---------------------------------------------------------------- entities

class Blob:
	var id := 0
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var r := 36.0
	var size := 0
	var hp := 1.0
	var hp_max := 1.0
	var type := "gloob"
	var color := 0
	var alive := true
	var entering := false
	var shell := 0.0
	var shell_max := 0.0
	var last_hit := -10.0
	var phase_t := 0.0       # wisp phase clock / guardo plate angle
	var phased := false
	var chute := false
	var link: Blob = null
	var stack_id := -1
	var stack_slot := 0
	var apex_mul := 1.0
	var vx_mul := 1.0
	var is_boss := false
	var is_minion := false
	var comet := false
	var out_t := 0.0         # seconds spent fully outside the arena (safety net)
	var chill_t := 0.0       # Frost Shard: moves at CHILL_SPEED while > 0
	var burn_t := 0.0        # burning (flame / acid / inferno): takes burn_dps until it runs out
	var burn_dps := 0.0

class Bullet:
	var x := 0.0
	var y := 0.0
	var px := 0.0
	var py := 0.0
	var vx := 0.0
	var vy := 0.0
	var dmg := 1.0
	var kind := 0          # 0 bolt, 1 disc, 2 rocket, 3 meteor, 4 tracer, 5 plasma, 6 frost, 7 seeker, 8 wing bolt, 9 spec
	# data-driven cannons (kind 9): see Weapons.SPECS
	var look := ""
	var r := 12.0
	var age := 0.0
	var life := 0.0
	var homing := 0.0
	var splash := 0.0
	var splash_frac := 0.5
	var chill := false
	var burn := 0.0
	var split := 0
	var chain := 0
	var lob := false
	var sky := false
	var wave := 0.0
	var wave_f := 8.0
	var base_x := 0.0
	var boom := 0.0
	var returning := false
	var alive := true
	var bounces := 0
	var pierce := 0
	var crit := false
	var dead_t := 0.0
	var last_hit_id := -1

class Pickup:
	var x := 0.0
	var y := 0.0
	var px := 0.0          # position one step ago (drawing interpolates)
	var py := 0.0
	var vx := 0.0
	var vy := 0.0
	var kind := "coin"
	var value := 1
	var t := 0.0
	var alive := true
	var landed := false

class Hazard:
	var kind := "drop"
	var x := 0.0
	var y := 0.0
	var vx := 0.0
	var vy := 0.0
	var r := 34.0
	var tel := 0.0          # telegraph time left (harmless while > 0)
	var life := 6.0
	var hp := 0.0           # > 0: can be shot
	var alive := true
	var side := 0           # half-laser side (-1 left, 1 right)
	var tx := 0.0           # target x (arcs)
	var w := 0.0            # width (ice patch / laser)

# ---------------------------------------------------------------- state

var level: Dictionary
var rng := RandomNumberGenerator.new()
var time := 0.0
var blobs: Array[Blob] = []
var bullets: Array[Bullet] = []
var pickups: Array[Pickup] = []
var hazards: Array[Hazard] = []
var events: Array = []
var record_events := true
var _next_id := 1

# rover
var rx := W * 0.5
var prev_rx := W * 0.5    # rover x one step ago (drawing interpolates)
var rv := 0.0
var target_x := W * 0.5
var hearts := 2
var max_hearts := 2
var invuln := 0.0
var dash_t := 0.0
var dash_dir := 0.0
var dash_cd := 0.0
var dash_cd_max := 2.5
var super_mul := 1.0
var shield := false
var guardian := false
var shield_every := 0.0     # Lunar Lander: a fresh shield every N seconds
var shield_regen_t := 0.0
var revives := 0
var alive := true
var won := false
var lost := false
var hits_taken := 0

# weapon
var weapon := "blaster"
var dmg := 1.0
var rate := 5.0
var streams := 1
var crit_chance := 0.0
var shot_timer := 0.0
var laser_on := false
var laser_target_id := -1
var magnet_r := 170.0
# data-driven cannon (Weapons.SPECS), empty for the first nine cannons
var wspec := {}
var burst_left := 0
var burst_t := 0.0
var beam_on := false
# side weapon
var side := ""
var side_t := 0.0
var side_flip := false
var side_laser_on := false

# timers / meters
var rapid_t := 0.0
var spread_t := 0.0
var freeze_t := 0.0
var magnet_t := 0.0
var fever_t := 0.0
var fever := 0.0
var super_kind := "mega_beam"
var super_charge := 0.0
var super_t := 0.0
var chain_color := -1
var chain := 0
var wind := 0.0
var wind_t := 0.0
var gravity_mul := 1.0
var ice_floor := false
var wrap := false
var speed_mul := 1.0

# level script
var waves: Array = []
var wave_i := 0
var total_hp := 1.0
var dealt := 0.0
var coins_got := 0
var gems_got := 0
var coin_per_leaf := 1
var drop_chance := 0.0
var drops: Array = []
var pops := 0
var shots := 0
var hits := 0
var boss: Blob = null
var bosses: Array[Blob] = []
var boss_kind := -1
var boss_tier := 0
var boss_attack_t := 3.0
var boss_phase := 0
var boss_move := 0.0
var boss_shield := false
var boss_split_done := false
var stacks := {}
var pending: Array = []   # [time_due, item]
const WARN := 0.7
var forced_drop := ""
var pet := ""
var pet_t := 0.0

# ---------------------------------------------------------------- setup

## loadout: {dmg, rate, streams, crit, hearts, weapon, magnet, super, pet}
func setup(lvl: Dictionary, loadout: Dictionary, seed_value: int = 0) -> void:
	level = lvl
	rng.seed = seed_value if seed_value != 0 else int(lvl.get("seed", 1))
	dmg = float(loadout.get("dmg", 1.0))
	rate = float(loadout.get("rate", 5.0))
	streams = int(loadout.get("streams", 1))
	crit_chance = float(loadout.get("crit", 0.0))
	weapon = str(loadout.get("weapon", "blaster"))
	wspec = Weapons.spec(weapon) if Weapons.has(weapon) else {}
	max_hearts = int(loadout.get("hearts", 2)) + int(lvl.get("hearts_bonus", 0))
	hearts = max_hearts
	magnet_r = float(loadout.get("magnet", 170.0))
	super_kind = str(loadout.get("super", "mega_beam"))
	pet = str(loadout.get("pet", ""))
	dash_cd_max = float(loadout.get("dash_cd", 2.5))
	side = str(loadout.get("side", ""))
	shield = bool(loadout.get("start_shield", false))
	shield_every = float(loadout.get("shield_every", 0.0))
	shield_regen_t = shield_every
	super_mul = float(loadout.get("super_mul", 1.0))
	guardian = bool(lvl.get("guardian", false))
	revives = int(lvl.get("revives", 0)) + int(loadout.get("revive", 0))
	var mods: Dictionary = lvl.get("mods", {})
	gravity_mul = float(mods.get("gravity", 1.0))
	ice_floor = bool(mods.get("ice", false))
	wrap = bool(mods.get("wrap", false))
	wind = float(mods.get("wind", 0.0))
	speed_mul = float(lvl.get("speed", 1.0))
	waves = lvl.get("waves", [])
	total_hp = max(1.0, float(lvl.get("total_hp", 1.0)))
	coin_per_leaf = int(lvl.get("coin_per_leaf", 1))
	drop_chance = float(lvl.get("drop_chance", 0.0))
	drops = lvl.get("drops", [])
	forced_drop = str(lvl.get("forced_drop", ""))
	fever = float(lvl.get("fever_start", 0.0))
	var b: Dictionary = lvl.get("boss", {})
	if not b.is_empty():
		_spawn_boss(b)

func _ev(e: Array) -> void:
	if record_events:
		events.append(e)

# ---------------------------------------------------------------- step

## input: {"fire": bool, "x": float, "dash": -1/0/1, "super": bool}
func step(input: Dictionary) -> void:
	if won or lost:
		_update_pickups()
		return
	time += DT
	var dt := DT
	prev_rx = rx
	invuln = max(0.0, invuln - dt)
	if shield_every > 0.0:
		shield_regen_t -= dt
		if shield_regen_t <= 0.0:
			shield_regen_t = shield_every
			if not shield:
				shield = true
				_ev(["shield_up"])
	dash_cd = max(0.0, dash_cd - dt)
	rapid_t = max(0.0, rapid_t - dt)
	spread_t = max(0.0, spread_t - dt)
	freeze_t = max(0.0, freeze_t - dt)
	magnet_t = max(0.0, magnet_t - dt)
	if fever_t > 0.0:
		fever_t -= dt
		if fever_t <= 0.0:
			_ev(["fever_end"])
	else:
		fever = max(0.0, fever - dt * 0.03)
	if wind != 0.0:
		wind_t += dt
		if wind_t > 7.0:
			wind_t = 0.0
			wind = -wind
			_ev(["wind", wind])

	_spawn_waves()
	_spawn_pending()
	_move_rover(input, dt)
	if bool(input.get("super", false)) and super_charge >= 1.0:
		_fire_super()
	_update_super(dt)
	var firing: bool = input.get("fire", false)
	_fire(firing, dt)
	_update_bullets(dt)
	_update_blobs(dt)
	_update_boss(dt)
	_update_hazards(dt)
	_rover_collisions()
	_update_pickups()
	_update_pet(dt)
	_check_end()

# ---------------------------------------------------------------- waves

func leaf_units() -> int:
	var n := 0
	for b in blobs:
		if b.alive and not b.is_boss:
			n += LEAVES[b.size]
	for p in pending:
		n += LEAVES[int(p[1].get("size", 0))]
	return n

func _spawn_waves() -> void:
	while wave_i < waves.size():
		var w: Dictionary = waves[wave_i]
		if time < float(w.get("at", 0.0)):
			return
		if leaf_units() > int(w.get("gate", 99)):
			return
		for item in w["items"]:
			var sp: String = item.get("spawn", "side")
			if sp == "stack":
				_spawn_item(item)
			else:
				pending.append([time + WARN, item])
				var wx: float = float(item.get("x", 540.0))
				var wy: float = float(item.get("y", 0.0))
				if sp == "side":
					wx = -40.0 if int(item.get("side", -1)) < 0 else W + 40.0
				_ev(["warn", sp, wx, wy, int(item.get("size", 0)), int(item.get("color", 0))])
		if w.has("mode") and w["mode"] == "rift":
			_ev(["rift"])
		wave_i += 1

func _spawn_pending() -> void:
	var i := 0
	while i < pending.size():
		if time >= float(pending[i][0]):
			_spawn_item(pending[i][1])
			pending.remove_at(i)
		else:
			i += 1

func _spawn_item(it: Dictionary) -> void:
	var size: int = it.get("size", 1)
	var b := _new_blob(size, float(it["hp"]), str(it.get("type", "gloob")), int(it.get("color", 0)))
	var spawn: String = it.get("spawn", "side")
	var vxs: float = VX[size] * speed_mul * b.vx_mul
	match spawn:
		"side":
			var side: int = it.get("side", -1)
			b.x = -b.r if side < 0 else W + b.r
			b.y = float(it.get("y", 600.0))
			b.vx = vxs * (1.0 if side < 0 else -1.0)
			b.vy = 0.0
			b.entering = true
		"sky":
			b.x = clampf(float(it.get("x", W * 0.5)), b.r + 30.0, W - b.r - 30.0)
			b.y = -b.r - 30.0
			b.vx = vxs * (1.0 if rng.randf() < 0.5 else -1.0)
			b.vy = 150.0
		"chute":
			b.x = clampf(float(it.get("x", W * 0.5)), b.r + 40.0, W - b.r - 40.0)
			b.y = -b.r - 160.0
			b.vx = 0.0
			b.vy = 70.0
			b.chute = true
		"comet":
			b.comet = true
			b.x = float(it.get("x", W * 0.5))
			b.y = -60.0
			var dir: float = 1.0 if b.x < W * 0.5 else -1.0
			b.vx = dir * 260.0
			b.vy = 900.0 * speed_mul
		"stack":
			b.stack_id = int(it.get("stack", 0))
			b.stack_slot = int(it.get("slot", 0))
			b.x = float(it.get("x", W * 0.5))
			b.y = -b.r - b.stack_slot * b.r * 2.0 - 40.0
			b.vx = 0.0
			b.vy = 0.0
			if not stacks.has(b.stack_id):
				stacks[b.stack_id] = {"y": -b.r - 40.0, "speed": float(it.get("stack_speed", 55.0)), "x": b.x, "r": b.r}
	if it.has("link_prev") and blobs.size() >= 1:
		var other: Blob = blobs[blobs.size() - 1]
		b.link = other
		other.link = b
	blobs.append(b)
	_ev(["spawn", b.id, spawn])

func _new_blob(size: int, hp: float, type: String, color: int) -> Blob:
	var b := Blob.new()
	b.id = _next_id
	_next_id += 1
	b.size = size
	b.r = RADII[size]
	b.hp = hp
	b.hp_max = hp
	b.type = type
	b.color = color
	match type:
		"shell":
			b.shell_max = hp * 0.6
			b.shell = b.shell_max
		"springo":
			b.apex_mul = 1.3
		"dart":
			b.vx_mul = 1.6
	return b

# ---------------------------------------------------------------- rover

func _move_rover(input: Dictionary, dt: float) -> void:
	target_x = clampf(float(input.get("x", rx)), ROVER_MIN_X, ROVER_MAX_X)
	var dash_req: int = input.get("dash", 0)
	if dash_req != 0 and dash_cd <= 0.0 and dash_t <= 0.0:
		dash_t = 0.18
		dash_dir = float(dash_req)
		dash_cd = dash_cd_max
		_ev(["dash", dash_dir])
	if dash_t > 0.0:
		dash_t -= dt
		rx = clampf(rx + dash_dir * 3400.0 * dt, ROVER_MIN_X, ROVER_MAX_X)
		target_x = rx
		rv = 0.0
		return
	var slow := 1.0
	for h in hazards:
		if h.kind == "ice_patch" and h.alive and absf(rx - h.x) < h.w * 0.5:
			slow = 0.45
	var dx := target_x - rx
	if ice_floor:
		var want := clampf(dx * 9.0, -ROVER_SPEED * slow, ROVER_SPEED * slow)
		rv = move_toward(rv, want, 3600.0 * dt)
	else:
		rv = clampf(dx / dt, -ROVER_SPEED * slow, ROVER_SPEED * slow)
	rx = clampf(rx + rv * dt, ROVER_MIN_X, ROVER_MAX_X)

# ---------------------------------------------------------------- firing

func current_dmg() -> float:
	return dmg * (1.5 if fever_t > 0.0 else 1.0)

func current_rate() -> float:
	return rate * (2.0 if rapid_t > 0.0 else 1.0)

func current_streams() -> int:
	return streams + (2 if spread_t > 0.0 else 0)

func _fire(firing: bool, dt: float) -> void:
	_side_fire(firing, dt)
	if weapon == "pulse_laser":
		laser_on = firing
		if firing:
			_laser_tick(dt)
		return
	if not wspec.is_empty() and not (wspec["beam"] as Array).is_empty():
		beam_on = firing
		if firing:
			_beam_tick(dt)
		return
	if not firing:
		shot_timer = min(shot_timer, 0.0)
		burst_left = 0
		return
	if burst_left > 0:
		burst_t -= dt
		while burst_left > 0 and burst_t <= 0.0:
			burst_left -= 1
			burst_t += float(wspec["burst_gap"])
			_spec_shot()
	shot_timer -= dt
	var guard := 0
	var vps := current_rate() * float(WEAPON_RATE.get(weapon, 1.0))
	if not wspec.is_empty():
		vps = current_rate() * float(wspec["rate"])
	while shot_timer <= 0.0 and guard < 6:
		guard += 1
		shot_timer += 1.0 / vps
		_volley()

func _volley() -> void:
	if not wspec.is_empty():
		shots += 1
		_spec_volley()
		_ev(["shot", weapon])
		return
	var n := current_streams()
	var d := current_dmg()
	shots += 1
	match weapon:
		"twin_spread":
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				var ang := deg_to_rad(off * 7.0)
				_bullet(rx + off * 14.0, MUZZLE_Y, sin(ang) * BULLET_SPEED, -cos(ang) * BULLET_SPEED, d * 0.98, 0)
		"ricochet":
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				var dir := -1.0 if (shots + i) % 2 == 0 else 1.0
				var ang := deg_to_rad(18.0 + absf(off) * 4.0) * dir
				var bl := _bullet(rx + off * 20.0, MUZZLE_Y, sin(ang) * 1900.0, -cos(ang) * 1900.0, d * 1.85, 1)
				bl.bounces = 3
				bl.pierce = 1
		"rocket_pod":
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				_bullet(rx + off * 30.0, MUZZLE_Y, off * 120.0, -1500.0, d * 2.3, 2)
		"gatling":
			# fast hot tracers with a little scatter
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				var ang := deg_to_rad(off * 2.0 + rng.randf_range(-2.5, 2.5))
				_bullet(rx + off * 16.0 + rng.randf_range(-5.0, 5.0), MUZZLE_Y, sin(ang) * 3000.0, -cos(ang) * 3000.0, d * 0.45, 4)
		"plasma_orb":
			# one big slow orb; more streams make it heavier instead of adding orbs
			var orb := _bullet(rx, MUZZLE_Y, 0.0, -1350.0, d * float(n) * 2.4, 5)
			orb.pierce = 2
		"frost_shard":
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				_bullet(rx + off * 22.0, MUZZLE_Y, 0.0, -BULLET_SPEED * 0.92, d * 0.95, 6)
		"tesla_coil":
			_zap(d * float(n) * 1.45)
		_:
			for i in n:
				var off := (float(i) - (n - 1) * 0.5)
				_bullet(rx + off * 24.0, MUZZLE_Y, 0.0, -BULLET_SPEED, d, 0)
	_ev(["shot", weapon])

func _bullet(x: float, y: float, vx: float, vy: float, d: float, kind: int) -> Bullet:
	var b := Bullet.new()
	b.x = x
	b.y = y
	b.px = x
	b.py = y + 30.0
	b.vx = vx
	b.vy = vy
	b.kind = kind
	b.crit = crit_chance > 0.0 and rng.randf() < crit_chance
	b.dmg = d * (2.0 if b.crit else 1.0)
	bullets.append(b)
	return b

# ---------------------------------------------------------------- data-driven cannons

func _spec_volley() -> void:
	if bool(wspec["rail"]):
		_rail()
		return
	if bool(wspec["sky"]):
		_sky_strike()
		return
	_spec_shot()
	var b: int = int(wspec["burst"])
	if b > 1:
		burst_left = b - 1
		burst_t = float(wspec["burst_gap"])

## One salvo: a fan of `count` projectiles (streams add more), or parallel shots, or one heavier shot.
func _spec_shot() -> void:
	var sp := wspec
	var n := current_streams()
	var d := current_dmg() * float(sp["dmg"])
	var count: int = int(sp["count"])
	var spread: float = float(sp["spread"])
	var parallel := 1
	if sp["per_stream"] == "dmg":
		d *= float(n)
	elif count > 1:
		count += n - 1
		spread *= 1.0 + 0.12 * float(n - 1)
	else:
		parallel = n
	var sweep := float(sp["sweep"]) * sin(time * float(sp["sweep_f"]) * PI)
	var jit := float(sp["jitter"])
	var spd := float(sp["speed"])
	for p in parallel:
		var off := float(p) - float(parallel - 1) * 0.5
		for k in count:
			var f := 0.0 if count == 1 else float(k) / float(count - 1) - 0.5
			var ang := sweep + f * spread
			if jit > 0.0:
				ang += rng.randf_range(-jit, jit)
			var a := deg_to_rad(ang)
			var bl := _bullet(rx + off * float(sp["gap"]), MUZZLE_Y, sin(a) * spd, -cos(a) * spd, d, SPEC_KIND)
			_dress(bl, sp)

## Copies the spec's behaviour onto a projectile (and aims lobbed shells).
func _dress(bl: Bullet, sp: Dictionary) -> void:
	bl.look = str(sp["look"])
	bl.r = float(sp["r"])
	bl.life = float(sp["life"])
	bl.pierce = int(sp["pierce"])
	bl.bounces = int(sp["bounces"])
	bl.homing = float(sp["homing"])
	bl.splash = float(sp["splash"])
	bl.splash_frac = float(sp["splash_frac"])
	bl.chill = bool(sp["chill"])
	bl.burn = float(sp["burn"])
	bl.split = int(sp["split"])
	bl.chain = int(sp["chain"])
	bl.wave = float(sp["wave"])
	bl.wave_f = float(sp["wave_f"])
	bl.base_x = bl.x
	bl.boom = float(sp["boomerang"])
	var extra := float(sp["crit"])
	if extra > 0.0 and not bl.crit and rng.randf() < extra:
		bl.crit = true
		bl.dmg *= 2.0
	if bool(sp["lob"]):
		# the shell peaks at the height of the lowest Gloob near the rover's column, then bursts
		bl.lob = true
		var best := -1e9
		for b in blobs:
			if b.alive and not b.phased and absf(b.x - rx) < 320.0 and b.y < MUZZLE_Y - 120.0 and b.y > best:
				best = b.y
		var ty := best if best > -1e8 else 700.0
		bl.vx *= 0.25
		bl.vy = -sqrt(2.0 * LOB_G * maxf(MUZZLE_Y - ty, 220.0))

## Rail Gun: an instant line straight up that hits every Gloob in the column.
func _rail() -> void:
	var d := current_dmg() * float(wspec["dmg"]) * float(current_streams())
	var w := float(wspec["r"])
	var targets: Array[Blob] = []
	for b in blobs:
		if _zappable(b) and absf(b.x - rx) < b.r + w and b.y < MUZZLE_Y:
			targets.append(b)
	for b in targets:
		var crit := crit_chance > 0.0 and rng.randf() < crit_chance
		hits += 1
		_damage(b, d * (2.0 if crit else 1.0), crit, rx, b.y + b.r * 0.5)
	_ev(["rail", rx, targets.size()])

## Meteor Gun: each shot falls from the sky onto the Gloob closest to the rover's column.
func _sky_strike() -> void:
	var d := current_dmg() * float(wspec["dmg"]) * float(current_streams())
	var tgt: Blob = null
	var best := 1e12
	for b in blobs:
		if _zappable(b) and not b.chute:
			var score := absf(b.x - rx) + (MUZZLE_Y - b.y) * 0.25
			if score < best:
				best = score
				tgt = b
	var x := clampf(tgt.x if tgt else rx + rng.randf_range(-140.0, 140.0), 40.0, W - 40.0)
	var bl := _bullet(x, -100.0, 0.0, float(wspec["speed"]), d, SPEC_KIND)
	_dress(bl, wspec)
	bl.sky = true
	bl.py = bl.y - 30.0
	_ev(["sky", x])

## Continuous beams (Prism Beam, Sun Lance, Rainbow Ray): every Gloob a beam crosses burns.
func beam_dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a), -cos(a))

func _beam_tick(dt: float) -> void:
	var angles: Array = wspec["beam"]
	var w := float(wspec["beam_w"])
	var per := dps() * float(wspec["dmg"]) * dt / float(angles.size())
	var hit: Array = []
	for a in angles:
		var dir := beam_dir(float(a))
		for b in blobs:
			if not _zappable(b):
				continue
			var relx := b.x - rx
			var rely := b.y - MUZZLE_Y
			if relx * dir.x + rely * dir.y < 0.0:
				continue
			if absf(relx * dir.y - rely * dir.x) < b.r + w:
				hit.append(b)
	for b in hit:
		_damage(b, per, false, b.x, b.y + b.r * 0.5)

## Moves a data-driven projectile; returns true when it is used up (range, lob burst, boomerang caught).
func _spec_move(bl: Bullet, dt: float) -> bool:
	bl.age += dt
	if bl.homing > 0.0:
		var tgt: Blob = null
		var best := 1e12
		for b in blobs:
			if b.alive and not b.phased and b.y < bl.y + 40.0:
				var d2 := (b.x - bl.x) * (b.x - bl.x) + (b.y - bl.y) * (b.y - bl.y)
				if d2 < best:
					best = d2
					tgt = b
		if tgt:
			var spd := Vector2(bl.vx, bl.vy).length()
			var want := Vector2(tgt.x - bl.x, tgt.y - bl.y).normalized() * spd
			var v := Vector2(bl.vx, bl.vy).lerp(want, clampf(dt * bl.homing, 0.0, 1.0)).normalized() * spd
			bl.vx = v.x
			bl.vy = v.y
	if bl.lob:
		bl.vy += LOB_G * dt
		if bl.vy >= 0.0:
			_explode(bl, bl.x, bl.y, 1.0)
			return true
	if bl.boom > 0.0 and not bl.returning and bl.age >= bl.boom:
		bl.returning = true
		bl.last_hit_id = -1
	if bl.returning:
		var to := Vector2(rx - bl.x, MUZZLE_Y - bl.y)
		if to.length() < 80.0:
			return true
		var v2 := to.normalized() * 2400.0
		bl.vx = lerpf(bl.vx, v2.x, clampf(dt * 7.0, 0.0, 1.0))
		bl.vy = lerpf(bl.vy, v2.y, clampf(dt * 7.0, 0.0, 1.0))
	if wind != 0.0:
		bl.vx += wind * dt * 0.6
	if bl.wave > 0.0:
		bl.base_x += bl.vx * dt
		bl.x = bl.base_x + sin(bl.age * bl.wave_f) * bl.wave
	else:
		bl.x += bl.vx * dt
	bl.y += bl.vy * dt
	if bl.bounces > 0 and (bl.x < 10.0 or bl.x > W - 10.0):
		bl.vx = -bl.vx
		bl.x = clampf(bl.x, 10.0, W - 10.0)
		bl.bounces -= 1
	if bl.sky and bl.vy > 0.0 and bl.y >= GROUND - 12.0:
		if bl.splash > 0.0:
			_explode(bl, bl.x, GROUND - 20.0, bl.splash_frac)
		return true
	return bl.life > 0.0 and bl.age >= bl.life

## Area burst of a data-driven projectile at (x, y).
func _explode(bl: Bullet, x: float, y: float, frac: float) -> void:
	var rad := maxf(bl.splash, 60.0)
	var targets: Array[Blob] = []
	for b in blobs:
		if b.alive and not b.phased and (b.x - x) * (b.x - x) + (b.y - y) * (b.y - y) < (b.r + rad) * (b.r + rad):
			targets.append(b)
	for b in targets:
		_damage(b, bl.dmg * frac, false, b.x, b.y)
		_apply_status(bl, b)
	_ev(["boom", x, y, rad, bl.look])

func _apply_status(bl: Bullet, b: Blob) -> void:
	if bl.chill and not b.is_boss:
		if b.chill_t <= 0.0:
			_ev(["chill", b.id, b.x, b.y])
		b.chill_t = CHILL_TIME
	if bl.burn > 0.0:
		b.burn_dps = maxf(b.burn_dps if b.burn_t > 0.0 else 0.0, bl.dmg * bl.burn / BURN_TIME)
		b.burn_t = BURN_TIME

## On-hit effects of a data-driven projectile (after its direct damage).
func _spec_hit(bl: Bullet, b: Blob, x: float, y: float) -> void:
	_apply_status(bl, b)
	if bl.splash > 0.0 and not bl.lob:
		var targets: Array[Blob] = []
		for o in blobs:
			if o != b and o.alive and not o.phased and (o.x - x) * (o.x - x) + (o.y - y) * (o.y - y) < (o.r + bl.splash) * (o.r + bl.splash):
				targets.append(o)
		for o in targets:
			_damage(o, bl.dmg * bl.splash_frac, false, o.x, o.y)
			_apply_status(bl, o)
		_ev(["boom", x, y, bl.splash, bl.look])
	if bl.split > 0:
		for k in bl.split:
			var a := TAU * float(k) / float(bl.split) + rng.randf_range(-0.3, 0.3)
			var sh := _bullet(x, y, cos(a) * 1500.0, sin(a) * 1500.0, bl.dmg * 0.32, SPEC_KIND)
			sh.look = "shard"
			sh.r = 9.0
			sh.life = 0.4
			sh.last_hit_id = b.id
		_ev(["boom", x, y, 70.0, "shard"])
	if bl.chain > 0:
		var pts := [x, y]
		var chainl: Array[Blob] = []
		var cur := b
		for k in bl.chain:
			var nxt: Blob = null
			var bd := ZAP_REACH * ZAP_REACH
			for o in blobs:
				if not _zappable(o) or o == b or chainl.has(o):
					continue
				var d2 := (o.x - cur.x) * (o.x - cur.x) + (o.y - cur.y) * (o.y - cur.y)
				if d2 < bd:
					bd = d2
					nxt = o
			if nxt == null:
				break
			chainl.append(nxt)
			cur = nxt
		for o in chainl:
			pts.append_array([o.x, o.y])
			_damage(o, bl.dmg * 0.5, false, o.x, o.y)
		if not chainl.is_empty():
			_ev(["zap", pts, chainl.size(), "thunder"])

func _laser_tick(dt: float) -> void:
	# Continuous beam: hits the lowest blob crossing the beam column.
	var half := 18.0 + 14.0 * float(current_streams() - 1)
	var best: Blob = null
	var best_y := -1e9
	for b in blobs:
		if not b.alive or b.phased or b.entering and (b.x + b.r < 0.0 or b.x - b.r > W):
			continue
		if absf(b.x - rx) < b.r + half and b.y < MUZZLE_Y and b.y > best_y:
			best = b
			best_y = b.y
	laser_target_id = best.id if best else -1
	if best:
		var d := current_dmg() * current_rate() * float(current_streams()) * 1.02 * dt
		_damage(best, d, false, best.x, best.y + best.r * 0.8)

func _zappable(b: Blob) -> bool:
	if not b.alive or b.phased:
		return false
	return not (b.entering and (b.x + b.r < 0.0 or b.x - b.r > W))

## Tesla Coil: hit-scan lightning. Strikes the lowest Gloob above the rover, then arcs to the two nearest
## other Gloobs for ZAP_CHAIN of the damage. The `zap` event carries the bolt path as flat [x, y, ...].
func _zap(d: float) -> void:
	var half := 150.0 + 25.0 * float(current_streams() - 1)
	var first: Blob = null
	var best_y := -1e9
	for b in blobs:
		if _zappable(b) and absf(b.x - rx) < b.r + half and b.y < MUZZLE_Y and b.y > best_y:
			first = b
			best_y = b.y
	var pts := [rx, MUZZLE_Y]
	if first == null:
		# nothing in reach: a short fizzle above the coil
		pts.append_array([rx + rng.randf_range(-70.0, 70.0), MUZZLE_Y - 240.0])
		_ev(["zap", pts, 0])
		return
	var new_from := _next_id
	var chain: Array[Blob] = [first]
	var cur := first
	for k in ZAP_CHAIN.size():
		var nxt: Blob = null
		var bd := ZAP_REACH * ZAP_REACH
		for b in blobs:
			if not _zappable(b) or b.id >= new_from or chain.has(b):
				continue
			var d2 := (b.x - cur.x) * (b.x - cur.x) + (b.y - cur.y) * (b.y - cur.y)
			if d2 < bd:
				bd = d2
				nxt = b
		if nxt == null:
			break
		chain.append(nxt)
		cur = nxt
	# damage after the chain is chosen (hits can split Gloobs and add new ones)
	for k in chain.size():
		var b := chain[k]
		var hx := b.x
		var hy := b.y + b.r * 0.35
		pts.append_array([hx, hy])
		var crit := crit_chance > 0.0 and rng.randf() < crit_chance
		var mul: float = 1.0 if k == 0 else float(ZAP_CHAIN[k - 1])
		hits += 1
		_damage(b, d * mul * (2.0 if crit else 1.0), crit, hx, hy)
	_ev(["zap", pts, chain.size()])

# ---------------------------------------------------------------- side weapons

## Muzzle of the left (sx = -1) or right (sx = 1) side pod for a rover at `rover_x`. At an arena wall the outer
## pod cannot go further out, so it rises above the rover body instead of overlapping it.
static func pod_point(rover_x: float, sx: float) -> Vector2:
	var x := clampf(rover_x + sx * POD_DX, 40.0, W - 40.0)
	var squeeze := clampf(1.0 - absf(x - rover_x) / POD_DX, 0.0, 1.0)
	return Vector2(x, POD_Y - 60.0 - squeeze * 120.0)

func pod_x(sx: float) -> float:
	return pod_point(rx, sx).x

## The Arc Drone hovers on the side away from the pet.
func drone_pos() -> Vector2:
	return Vector2(clampf(rx + (POD_DX if rx > 300.0 else -POD_DX), 40.0, W - 40.0), DRONE_Y)

func side_laser_dir(sx: float) -> Vector2:
	return Vector2(sx * sin(SIDE_LASER_TILT), -cos(SIDE_LASER_TILT))

func _side_fire(firing: bool, dt: float) -> void:
	side_laser_on = false
	if side == "" or not firing or not SIDE_SHARE.has(side):
		return
	var share := dps() * float(SIDE_SHARE[side])
	if side == "side_lasers":
		side_laser_on = true
		_side_laser_tick(share * dt)
		return
	side_t -= dt
	if side_t > 0.0:
		return
	var period: float = SIDE_PERIOD[side]
	side_t = maxf(side_t + period, 0.0)
	var hit := share * period
	match side:
		"wing_blasters":
			for sx in [-1.0, 1.0]:
				var pp := pod_point(rx, sx)
				_bullet(pp.x, pp.y, 0.0, -2600.0, hit * 0.5, 8)
			_ev(["side_shot", side, 0.0])
		"seeker_missiles":
			side_flip = not side_flip
			var sx := 1.0 if side_flip else -1.0
			var sp := pod_point(rx, sx)
			_bullet(sp.x, sp.y, sx * 260.0, -1100.0, hit, 7)
			_ev(["side_shot", side, sx])
		"arc_drone":
			_drone_zap(hit)

func _drone_zap(d: float) -> void:
	var p := drone_pos()
	var best: Blob = null
	var bd := 1100.0 * 1100.0
	for b in blobs:
		if not _zappable(b):
			continue
		var d2 := (b.x - p.x) * (b.x - p.x) + (b.y - p.y) * (b.y - p.y)
		if d2 < bd:
			bd = d2
			best = b
	if best == null:
		return
	var hx := best.x
	var hy := best.y + best.r * 0.3
	var crit := crit_chance > 0.0 and rng.randf() < crit_chance
	hits += 1
	_damage(best, d * (2.0 if crit else 1.0), crit, hx, hy)
	_ev(["zap", [p.x, p.y, hx, hy], 1, "drone"])

## Side Lasers: two beams tilted outward from the pods; every Gloob a beam crosses burns.
func _side_laser_tick(d: float) -> void:
	for k in 2:
		var sx := -1.0 if k == 0 else 1.0
		var o := pod_point(rx, sx)
		var ox := o.x
		var oy := o.y
		var dir := side_laser_dir(sx)
		for b in blobs:
			if not _zappable(b):
				continue
			var relx := b.x - ox
			var rely := b.y - oy
			if relx * dir.x + rely * dir.y < 0.0:
				continue
			if absf(relx * dir.y - rely * dir.x) < b.r + 16.0:
				_damage(b, d * 0.5, false, b.x, b.y + b.r * 0.5)

# ---------------------------------------------------------------- bullets

func _update_bullets(dt: float) -> void:
	var i := 0
	var magno: Blob = null
	for b in blobs:
		if b.alive and b.type == "magno" and not b.phased:
			magno = b
			break
	while i < bullets.size():
		var bl := bullets[i]
		bl.px = bl.x
		bl.py = bl.y
		var used := false
		if bl.kind == SPEC_KIND:
			used = _spec_move(bl, dt)
		else:
			if bl.kind == 2 or bl.kind == 7:
				_home(bl, dt)
			if magno and bl.kind == 0 and absf(bl.x - magno.x) < 240.0 and bl.y > magno.y:
				bl.vx += signf(magno.x - bl.x) * 2200.0 * dt
			if wind != 0.0:
				bl.vx += wind * dt * 0.6
			bl.x += bl.vx * dt
			bl.y += bl.vy * dt
			if bl.kind == 1 and bl.bounces > 0 and (bl.x < 10.0 or bl.x > W - 10.0):
				bl.vx = -bl.vx
				bl.x = clampf(bl.x, 10.0, W - 10.0)
				bl.bounces -= 1
		var dead := used or bl.y < -160.0 or bl.y > GROUND + 40.0 or bl.x < -60.0 or bl.x > W + 60.0
		if not dead:
			dead = _bullet_hits(bl)
		if not dead:
			dead = _bullet_hazards(bl)
		if dead:
			bullets[i] = bullets[bullets.size() - 1]
			bullets.pop_back()
		else:
			i += 1

func _home(bl: Bullet, dt: float) -> void:
	var tgt: Blob = null
	var best := 1e12
	for b in blobs:
		if not b.alive or b.phased:
			continue
		var d2 := (b.x - bl.x) * (b.x - bl.x) + (b.y - bl.y) * (b.y - bl.y)
		if b.y < bl.y and d2 < best:
			best = d2
			tgt = b
	if tgt:
		var want := Vector2(tgt.x - bl.x, tgt.y - bl.y).normalized() * 1500.0
		var v := Vector2(bl.vx, bl.vy).lerp(want, clampf(dt * 5.0, 0.0, 1.0)).normalized() * 1500.0
		bl.vx = v.x
		bl.vy = v.y

## Swept segment-vs-circle test against every blob. Returns true if the bullet is used up.
func _bullet_hits(bl: Bullet) -> bool:
	var sx := bl.x - bl.px
	var sy := bl.y - bl.py
	var seg2 := sx * sx + sy * sy
	var br := PLASMA_R if bl.kind == 5 else (bl.r if bl.kind == SPEC_KIND else BULLET_R)
	for b in blobs:
		if not b.alive or b.phased or b.id == bl.last_hit_id:
			continue
		var rr := b.r + br
		if absf(b.x - bl.x) > rr + absf(sx) or absf(b.y - bl.y) > rr + absf(sy):
			if not (b.chute and absf(b.x - bl.x) < 60.0 and absf(b.y - b.r - 80.0 - bl.y) < 70.0):
				continue
		# parachute canopy above the blob
		if b.chute:
			var cy := b.y - b.r - 80.0
			if absf(bl.x - b.x) < 64.0 and absf(bl.y - cy) < 46.0:
				b.chute = false
				_ev(["chute", b.id, b.x, cy])
				_coin_burst(b.x, cy, 2)
				return true
		var t := 0.0
		if seg2 > 0.0:
			t = clampf(((b.x - bl.px) * sx + (b.y - bl.py) * sy) / seg2, 0.0, 1.0)
		var cx := bl.px + sx * t
		var cy2 := bl.py + sy * t
		var dx := b.x - cx
		var dy := b.y - cy2
		if dx * dx + dy * dy <= rr * rr:
			if b.type == "guardo" and _plate_blocks(b, cx, cy2):
				_ev(["block", b.id, cx, cy2])
				return true
			if b.type == "chromo" and rng.randf() < 0.2:
				_ev(["reflect", b.id, cx, cy2])
				return true
			hits += 1
			if bl.kind == 6 and not b.is_boss:
				if b.chill_t <= 0.0:
					_ev(["chill", b.id, cx, cy2])
				b.chill_t = CHILL_TIME
			_damage(b, bl.dmg, bl.crit, cx, cy2)
			if bl.kind == 2 or bl.kind == 7:
				_splash(b, cx, cy2, bl.dmg * 0.5)
			if bl.kind == SPEC_KIND:
				_spec_hit(bl, b, cx, cy2)
			if bl.pierce > 0:
				bl.pierce -= 1
				bl.last_hit_id = b.id
				return false
			return true
	return false

func _plate_blocks(b: Blob, x: float, y: float) -> bool:
	var a := atan2(y - b.y, x - b.x)
	for k in 2:
		var pa := b.phase_t * 1.6 + k * PI
		var d := absf(wrapf(a - pa, -PI, PI))
		if d < deg_to_rad(28.0):
			return true
	return false

func _splash(center: Blob, x: float, y: float, d: float) -> void:
	for b in blobs:
		if b == center or not b.alive or b.phased:
			continue
		if (b.x - x) * (b.x - x) + (b.y - y) * (b.y - y) < (b.r + 90.0) * (b.r + 90.0):
			_damage(b, d, false, b.x, b.y)

func _bullet_hazards(bl: Bullet) -> bool:
	for h in hazards:
		if not h.alive or h.hp <= 0.0 or h.tel > 0.0:
			continue
		var hr := h.r + (PLASMA_R if bl.kind == 5 else (bl.r if bl.kind == SPEC_KIND else BULLET_R))
		if (h.x - bl.x) * (h.x - bl.x) + (h.y - bl.y) * (h.y - bl.y) < hr * hr:
			h.hp -= bl.dmg
			if h.hp <= 0.0:
				h.alive = false
				_ev(["hazard_pop", h.kind, h.x, h.y])
			return true
	return false

# ---------------------------------------------------------------- damage / split / pop

func _damage(b: Blob, d: float, crit: bool, x: float, y: float, quiet := false) -> void:
	if not b.alive:
		return
	if b.is_boss and boss_shield:
		d *= 0.25
	b.last_hit = time
	var applied := d
	if b.shell > 0.0:
		var s: float = min(b.shell, d)
		b.shell -= s
		applied = d - s
		if b.shell <= 0.0:
			_ev(["shell_break", b.id, b.x, b.y])
		else:
			_ev(["hit_shell", b.id, x, y])
	var real: float = min(applied, b.hp)
	b.hp -= applied
	if not b.is_minion:
		dealt += real
	_add_super(real)
	if applied > 0.0 and not quiet:
		_ev(["hit", b.id, x, y, d, crit])
	if b.link and b.link.alive and applied > 0.0:
		var other := b.link
		var mirror: float = min(applied * 0.5, other.hp - 0.01)
		if mirror > 0.0:
			other.hp -= mirror
			dealt += mirror
	if b.hp <= 0.0:
		if b.is_boss:
			_boss_down(b)
		else:
			_split_or_pop(b)
	elif b.is_boss and not boss_split_done and boss_kind == 0 and boss_tier > 0 and b.hp <= b.hp_max * 0.5:
		_king_split(b)

func _split_or_pop(b: Blob) -> void:
	b.alive = false
	if b.link:
		b.link.link = null
		b.link = null
	if b.stack_id >= 0:
		_stack_drop(b)
	if b.size == 0 or b.comet:
		_pop(b)
		return
	var n := 3 if b.type == "triplet" else 2
	var child_hp := b.hp_max / float(n)
	if b.type == "triplet":
		child_hp = b.hp_max / 3.0
	var child_type := b.type
	if b.type in ["triplet", "fizz", "crowny", "twinlink"]:
		child_type = "gloob"
	if b.type == "shell":
		child_type = "gloob"
	for k in n:
		var c := _new_blob(b.size - 1, child_hp, child_type, b.color)
		var dir := -1.0 if k == 0 else (1.0 if k == 1 else 0.0)
		if n == 3 and k == 2:
			dir = 0.0
		c.x = clampf(b.x + dir * b.r * 0.45, c.r, W - c.r)
		c.y = b.y
		c.vx = (VX[c.size] * speed_mul * c.vx_mul) * (dir if dir != 0.0 else (1.0 if rng.randf() < 0.5 else -1.0))
		c.vy = min(b.vy, 0.0) - 760.0
		c.is_minion = b.is_minion
		blobs.append(c)
	_ev(["split", b.id, b.x, b.y, b.size, b.color])
	if b.type == "fizz":
		_fizz(b)

func _pop(b: Blob) -> void:
	pops += 1
	_ev(["pop", b.id, b.x, b.y, b.size, b.color, b.type])
	# fever and color chain
	fever += 0.09
	if fever >= 1.0 and fever_t <= 0.0:
		fever = 0.0
		fever_t = 6.0
		_ev(["fever"])
	if b.color == chain_color:
		chain += 1
	else:
		chain_color = b.color
		chain = 1
	var mult: int = min(chain, 5)
	if chain >= 2:
		_ev(["chain", chain, b.x, b.y])
	if not b.is_minion:
		_coin(b.x, b.y, coin_per_leaf * mult)
	if b.type == "crowny":
		_coin_burst(b.x, b.y, 6)
		_gem(b.x, b.y)
	if b.type == "fizz":
		_fizz(b)
	if b.type == "frosty":
		var h := Hazard.new()
		h.kind = "ice_patch"
		h.x = b.x
		h.y = GROUND
		h.w = 200.0
		h.life = 3.5
		hazards.append(h)
		_ev(["ice", h.x])
	if forced_drop != "":
		drops = [forced_drop] + drops
		_drop_powerup(b.x, b.y)
		drops.pop_front()
		forced_drop = ""
	elif drop_chance > 0.0 and not drops.is_empty() and rng.randf() < drop_chance:
		_drop_powerup(b.x, b.y)

func _fizz(b: Blob) -> void:
	for k in 5:
		var h := Hazard.new()
		h.kind = "goo"
		h.x = b.x
		h.y = b.y
		h.vx = (float(k) - 2.0) * 120.0
		h.vy = -350.0 - rng.randf() * 120.0
		h.r = 22.0
		h.hp = 0.001
		h.life = 4.0
		hazards.append(h)
	_ev(["fizz", b.x, b.y])

func _stack_drop(b: Blob) -> void:
	for o in blobs:
		if o.alive and o.stack_id == b.stack_id and o.stack_slot > b.stack_slot:
			o.stack_slot -= 1

# ---------------------------------------------------------------- blob physics

func _update_blobs(dt: float) -> void:
	var fdt := dt * (0.35 if freeze_t > 0.0 else 1.0)
	if super_t > 0.0 and super_kind == "freeze_nova":
		fdt = 0.0
	var g := G * gravity_mul
	var i := 0
	while i < blobs.size():
		var b := blobs[i]
		if not b.alive:
			blobs[i] = blobs[blobs.size() - 1]
			blobs.pop_back()
			continue
		i += 1
		if b.is_boss:
			continue
		var bdt := fdt
		if b.chill_t > 0.0:
			b.chill_t -= dt
			bdt *= CHILL_SPEED
		if b.burn_t > 0.0:
			b.burn_t -= dt
			_damage(b, b.burn_dps * dt, false, b.x, b.y, true)
			if not b.alive:
				continue
		# type behaviours
		match b.type:
			"mendy":
				if time - b.last_hit > 2.0 and b.hp < b.hp_max:
					b.hp = min(b.hp_max, b.hp + b.hp_max * 0.04 * dt)
			"wisp":
				b.phase_t += dt
				var cyc := fmod(b.phase_t, 4.0)
				var ph := cyc > 3.0
				if ph != b.phased:
					b.phased = ph
					_ev(["phase", b.id, ph])
			"guardo":
				b.phase_t += dt
		if b.stack_id >= 0 and stacks.has(b.stack_id):
			var st: Dictionary = stacks[b.stack_id]
			var target_y: float = float(st["y"]) - b.stack_slot * b.r * 2.0
			b.y = move_toward(b.y, target_y, 900.0 * dt)
			b.x = float(st["x"])
			if b.stack_slot == 0 and b.y + b.r >= GROUND - 4.0:
				# the bottom blob touched the ground: it breaks off and starts bouncing,
				# the rest of the tower keeps its place and goes on sliding down
				var sid := b.stack_id
				b.stack_id = -1
				b.vy = -sqrt(2.0 * g * APEX[b.size] * 0.6)
				b.vx = VX[b.size] * speed_mul * (1.0 if b.x < W * 0.5 else -1.0)
				st["y"] = float(st["y"]) - b.r * 2.0
				for o in blobs:
					if o.alive and o.stack_id == sid:
						o.stack_slot -= 1
				_ev(["stack_release", b.id])
			continue
		if b.comet:
			b.x += b.vx * bdt
			b.y += b.vy * bdt
			if b.y + b.r >= GROUND or b.y < -900.0 or b.x < -400.0 or b.x > W + 400.0:
				b.alive = false
				_ev(["comet_land", b.id, b.x])
			continue
		if b.chute:
			b.y += b.vy * bdt
			b.x += sin(time * 1.3 + b.id) * 30.0 * bdt
			if b.y > 760.0:
				b.chute = false
				_ev(["chute_off", b.id])
			continue
		b.vy += g * bdt
		b.x += b.vx * bdt
		b.y += b.vy * bdt
		if wind != 0.0:
			b.x += wind * 0.12 * bdt
		if b.y + b.r >= GROUND:
			b.y = GROUND - b.r
			b.vy = -sqrt(2.0 * g * APEX[b.size] * b.apex_mul * (1.15 if gravity_mul < 0.9 else 1.0))
			_ev(["bounce", b.id, b.x, b.size])
		if b.y - b.r < TOP and b.vy < 0.0:
			b.vy *= 0.5
		if b.entering:
			if b.x - b.r >= 0.0 and b.x + b.r <= W:
				b.entering = false
		elif wrap:
			if b.x < -b.r:
				_warp(b, W + b.r)
			elif b.x > W + b.r:
				_warp(b, -b.r)
		else:
			if b.x - b.r < 0.0:
				b.x = b.r
				b.vx = absf(b.vx)
			elif b.x + b.r > W:
				b.x = W - b.r
				b.vx = -absf(b.vx)
		_portal_edges(b, dt)
		if b.link and b.link.alive:
			var o := b.link
			var dx := o.x - b.x
			var dist := absf(dx)
			if dist > 300.0:
				b.vx += signf(dx) * 400.0 * bdt
	# tower stacks slide down
	for sid in stacks:
		var st: Dictionary = stacks[sid]
		st["y"] = float(st["y"]) + float(st["speed"]) * fdt * speed_mul

## Portal edges: a ball that ends up fully past one side comes back in through the other side, still moving the
## same way ("out on the left, in on the right"). Inside the arena the walls bounce as always, so this only
## catches balls that would otherwise be lost (e.g. a ball rolling in from the side that the rover knocked
## back out, or one pulled out by a twin link).
func _portal_edges(b: Blob, dt: float) -> void:
	if b.x + b.r >= 0.0 and b.x - b.r <= W:
		b.out_t = 0.0
		return
	b.out_t += dt
	if b.x < -b.r and b.vx < 0.0:
		_warp(b, W + b.r)
	elif b.x > W + b.r and b.vx > 0.0:
		_warp(b, -b.r)
	elif b.out_t > OUT_LIMIT:
		# stuck outside without heading in: bring it back through the opposite edge
		var from_left := b.x < 0.0
		_warp(b, W + b.r if from_left else -b.r)
		b.vx = VX[b.size] * speed_mul * b.vx_mul * (-1.0 if from_left else 1.0)

func _warp(b: Blob, nx: float) -> void:
	var ox := b.x
	b.x = nx
	b.out_t = 0.0
	b.entering = true
	_ev(["warp", b.id, ox, nx, b.y])

# ---------------------------------------------------------------- boss

const BOSS_NAMES := ["King Gloop", "Magma Belly", "Frost Warden", "Mecha Gloob", "Twin Gloobs", "Hive Queen", "Void Eye", "Nebula Titan"]

func _spawn_boss(b: Dictionary) -> void:
	boss_kind = int(b.get("kind", 0))
	boss_tier = int(b.get("tier", 0))
	var hp: float = float(b.get("hp", 100.0))
	var r: float = float(b.get("r", 170.0))
	var count := 2 if boss_kind == 4 else 1
	for k in count:
		var bb := Blob.new()
		bb.id = _next_id
		_next_id += 1
		bb.is_boss = true
		bb.size = 4
		bb.r = r * (0.78 if count == 2 else 1.0)
		bb.hp = hp / count
		bb.hp_max = bb.hp
		bb.type = "boss"
		bb.color = int(b.get("color", 0)) + k
		bb.x = W * (0.3 + 0.4 * k) if count == 2 else W * 0.5
		bb.y = -bb.r - 40.0
		bb.vx = (85.0 if boss_tier == 0 else 120.0) * (1.0 if k == 0 else -1.0)
		bb.vy = 300.0
		blobs.append(bb)
		bosses.append(bb)
	boss = bosses[0]
	boss_attack_t = float(b.get("first_attack", 4.0))
	_ev(["boss", boss_kind, boss_tier])

func boss_hp_frac() -> float:
	var hp := 0.0
	var mx := 0.0
	for bb in bosses:
		mx += bb.hp_max
		if bb.alive:
			hp += max(bb.hp, 0.0)
	return hp / mx if mx > 0.0 else 0.0

func _update_boss(dt: float) -> void:
	if bosses.is_empty():
		return
	var fdt := dt * (0.5 if freeze_t > 0.0 else 1.0)
	if super_t > 0.0 and super_kind == "freeze_nova":
		fdt = 0.0
	var any := false
	for bb in bosses:
		if not bb.alive:
			continue
		if bb.burn_t > 0.0:
			bb.burn_t -= dt
			_damage(bb, bb.burn_dps * dt, false, bb.x, bb.y, true)
			if not bb.alive:
				continue
		any = true
		_boss_move(bb, fdt)
	if not any:
		return
	var frac := boss_hp_frac()
	var ph := 0 if frac > 0.66 else (1 if frac > 0.33 else 2)
	if ph != boss_phase:
		boss_phase = ph
		_ev(["boss_phase", ph])
	# Hive queen shield while minions live
	if boss_kind == 5:
		var minions := 0
		for b in blobs:
			if b.alive and b.is_minion:
				minions += 1
		var sh := minions > 0
		if sh != boss_shield:
			boss_shield = sh
			_ev(["boss_shield", sh])
	boss_attack_t -= fdt
	if boss_attack_t <= 0.0 and time > 1.5:
		_boss_attack()
		var interval: float = max(2.1, 4.4 - 0.12 * min(boss_tier, 15) - 0.4 * boss_phase)
		boss_attack_t = interval

func _boss_move(bb: Blob, dt: float) -> void:
	var g := G * gravity_mul
	match boss_kind:
		1, 3, 5:
			# hover: glide side to side at mid height
			var target_y := 560.0 + sin(time * 0.9 + bb.id) * 60.0
			bb.y = move_toward(bb.y, target_y, 420.0 * dt)
			bb.x += bb.vx * dt * (1.0 + 0.2 * boss_phase)
			if bb.x - bb.r < 20.0:
				bb.vx = absf(bb.vx)
			elif bb.x + bb.r > W - 20.0:
				bb.vx = -absf(bb.vx)
		6:
			var target_y := 520.0 + sin(time * 1.4) * 40.0
			bb.y = move_toward(bb.y, target_y, 500.0 * dt)
			bb.phase_t += dt
			if bb.phase_t > max(2.6, 4.2 - 0.3 * boss_tier):
				bb.phase_t = 0.0
				var nx := rng.randf_range(bb.r + 40.0, W - bb.r - 40.0)
				_ev(["teleport", bb.id, bb.x, bb.y, nx])
				bb.x = nx
		_:
			bb.vy += g * dt
			bb.x += bb.vx * dt
			bb.y += bb.vy * dt
			if bb.y + bb.r >= GROUND:
				bb.y = GROUND - bb.r
				bb.vy = -sqrt(2.0 * g * (1050.0 - bb.r * 1.2))
				_ev(["boss_land", bb.id, bb.x])
			if bb.x - bb.r < 0.0:
				bb.x = bb.r
				bb.vx = absf(bb.vx)
			elif bb.x + bb.r > W:
				bb.x = W - bb.r
				bb.vx = -absf(bb.vx)

func telegraph_time() -> float:
	return max(0.8, 1.5 - 0.05 * min(boss_tier, 14) - 0.08 * boss_phase)

func _boss_attack() -> void:
	var bb: Blob = null
	for x in bosses:
		if x.alive:
			bb = x
			break
	if bb == null:
		return
	var tel := telegraph_time()
	var extra: int = min(boss_tier / 3, 2) + boss_phase
	var kind := boss_kind
	if kind == 7:
		kind = [0, 1, 2, 6][int(time * 7.0) % 4]
	_ev(["boss_attack", kind])
	match kind:
		0, 4:
			for b2 in bosses:
				if not b2.alive:
					continue
				var n: int = 1 + min(extra, 3)
				for k in n:
					var x := clampf(rx + (float(k) - (n - 1) * 0.5) * 220.0 + rng.randf_range(-40.0, 40.0), 60.0, W - 60.0)
					_hazard("drop", x, -80.0, tel)
				if boss_kind == 4:
					break
		1:
			var n: int = 2 + min(extra, 3)
			for k in n:
				var tx := clampf(rx + (float(k) - (n - 1) * 0.5) * 200.0, 60.0, W - 60.0)
				var h := _hazard("arc", bb.x, bb.y, 0.0)
				h.tx = tx
				h.life = 1.15 + tel * 0.4
				var flight := h.life
				h.vx = (tx - bb.x) / flight
				h.vy = ((GROUND - 30.0 - bb.y) - 0.5 * G * 0.8 * flight * flight) / flight
				h.r = 30.0
		2:
			var n: int = 3 + min(extra, 3)
			var xs := []
			xs.append(rx)
			for k in n - 1:
				xs.append(rng.randf_range(60.0, W - 60.0))
			for x in xs:
				_hazard("column", clampf(x, 50.0, W - 50.0), -90.0, tel)
			if boss_tier >= 1:
				var ip := Hazard.new()
				ip.kind = "ice_patch"
				ip.x = rng.randf_range(150.0, W - 150.0)
				ip.y = GROUND
				ip.w = 220.0
				ip.life = 4.0
				hazards.append(ip)
		3:
			var h := _hazard("laser", 0.0, ROVER_Y, tel + 0.2)
			h.side = -1 if rx < W * 0.5 else 1
			h.life = 0.45
			h.w = W * 0.5
		5:
			var n: int = 2 + min(extra, 2)
			for k in n:
				var m := _new_blob(1 if k % 2 == 0 else 0, max(1.0, bb.hp_max * 0.012), "gloob", 2 + k)
				m.x = clampf(bb.x + (float(k) - (n - 1) * 0.5) * 120.0, m.r, W - m.r)
				m.y = bb.y + bb.r * 0.6
				m.vx = VX[m.size] * (1.0 if k % 2 == 0 else -1.0)
				m.vy = -300.0
				m.is_minion = true
				blobs.append(m)
			_ev(["minions", bb.x, bb.y])
		6:
			var n: int = 1 + min(extra, 2)
			for k in n:
				var h := _hazard("orb", bb.x + (float(k) - (n - 1) * 0.5) * 80.0, bb.y + bb.r, tel * 0.5)
				h.hp = max(1.0, dmg * 6.0)
				h.life = 6.5
				h.r = 30.0

func _hazard(kind: String, x: float, y: float, tel: float) -> Hazard:
	var h := Hazard.new()
	h.kind = kind
	h.x = x
	h.y = y
	h.tel = tel
	h.r = 36.0
	match kind:
		"drop":
			h.r = 40.0
			h.life = tel + 2.0
		"column":
			h.r = 34.0
			h.life = tel + 2.0
	hazards.append(h)
	_ev(["hazard", kind, x, y, tel])
	return h

func _update_hazards(dt: float) -> void:
	var i := 0
	while i < hazards.size():
		var h := hazards[i]
		h.life -= dt
		if h.tel > 0.0:
			h.tel -= dt
		else:
			match h.kind:
				"drop":
					h.vy += 2600.0 * dt
					h.y += h.vy * dt
					if h.y + h.r >= GROUND:
						h.alive = false
						_ev(["hazard_land", h.kind, h.x])
				"column":
					h.vy = 2200.0
					h.y += h.vy * dt
					if h.y + h.r >= GROUND:
						h.alive = false
						_ev(["hazard_land", h.kind, h.x])
				"arc":
					h.vy += G * 0.8 * dt
					h.x += h.vx * dt
					h.y += h.vy * dt
					if h.y + h.r >= GROUND:
						h.alive = false
						_ev(["hazard_land", h.kind, h.x])
				"goo":
					h.vy += G * 0.9 * dt
					h.x += h.vx * dt
					h.y += h.vy * dt
					if h.y + h.r >= GROUND:
						h.alive = false
						_ev(["hazard_land", h.kind, h.x])
				"orb":
					var v := Vector2(rx - h.x, ROVER_Y - h.y).normalized() * 250.0
					h.vx = lerpf(h.vx, v.x, dt * 1.5)
					h.vy = lerpf(h.vy, v.y, dt * 1.5)
					h.x += h.vx * dt
					h.y += h.vy * dt
		if h.life <= 0.0:
			h.alive = false
		if not h.alive:
			hazards[i] = hazards[hazards.size() - 1]
			hazards.pop_back()
		else:
			i += 1

func _boss_down(bb: Blob) -> void:
	bb.alive = false
	_ev(["boss_down", bb.id, bb.x, bb.y])
	_coin_burst(bb.x, bb.y, 10)
	_gem(bb.x, bb.y)
	for h in hazards:
		if h.kind != "ice_patch":
			h.alive = false

func _king_split(bb: Blob) -> void:
	boss_split_done = true
	bb.alive = false
	var rem: float = max(bb.hp, 1.0)
	for k in 2:
		var c := _new_blob(3, rem / 2.0 / 4.0, "gloob", bb.color)
		c.x = clampf(bb.x + (k * 2 - 1) * 80.0, c.r, W - c.r)
		c.y = bb.y
		c.vx = VX[3] * (k * 2 - 1)
		c.vy = -700.0
		blobs.append(c)
	_ev(["king_split", bb.id, bb.x, bb.y])

# ---------------------------------------------------------------- super

func _add_super(d: float) -> void:
	if super_charge < 1.0:
		super_charge = min(1.0, super_charge + d * super_mul / (total_hp * 0.22))
		if super_charge >= 1.0:
			_ev(["super_ready"])

func _fire_super() -> void:
	super_charge = 0.0
	_ev(["super", super_kind])
	match super_kind:
		"mega_beam":
			super_t = 2.0
		"freeze_nova":
			super_t = 3.0
			for b in blobs:
				if b.alive:
					_damage(b, b.hp_max * 0.06, false, b.x, b.y)
		"meteor_call":
			super_t = 1.2
			for k in 6:
				var bl := _bullet(rng.randf_range(100.0, W - 100.0), -100.0 - k * 120.0, 0.0, 1.0, current_dmg() * current_rate() * float(current_streams()) * 1.3, 3)
				bl.vy = 1400.0
				bl.pierce = 0

func _update_super(dt: float) -> void:
	if super_t <= 0.0:
		return
	super_t -= dt
	if super_kind == "mega_beam":
		var dps := current_dmg() * current_rate() * float(current_streams()) * 5.0
		for b in blobs:
			if b.alive and not b.phased and absf(b.x - rx) < b.r + 80.0 and b.y < MUZZLE_Y:
				_damage(b, dps * dt, false, b.x, b.y + b.r * 0.7)
	elif super_kind == "meteor_call":
		for bl in bullets:
			if bl.kind == 3:
				# meteors steer toward the nearest blob below them
				var tgt: Blob = null
				var best := 1e12
				for b in blobs:
					if b.alive and not b.phased:
						var d2 := (b.x - bl.x) * (b.x - bl.x) + (b.y - bl.y) * (b.y - bl.y)
						if d2 < best:
							best = d2
							tgt = b
				if tgt:
					var v := Vector2(tgt.x - bl.x, tgt.y - bl.y).normalized() * 1600.0
					bl.vx = lerpf(bl.vx, v.x, dt * 6.0)
					bl.vy = lerpf(bl.vy, v.y, dt * 6.0)

# ---------------------------------------------------------------- rover collisions

func _rover_collisions() -> void:
	if invuln > 0.0 or dash_t > 0.0:
		return
	for b in blobs:
		if not b.alive or b.phased or b.entering and (b.x + b.r < 0.0 or b.x - b.r > W):
			continue
		if b.chute or (b.stack_id >= 0 and b.y + b.r < ROVER_Y - 40.0):
			continue
		var dx := b.x - rx
		var dy := b.y - ROVER_Y
		var rr := b.r + ROVER_R
		if dx * dx + dy * dy < rr * rr:
			_hurt(b.x)
			if b.comet:
				# comets have no gravity: a bounce would send them up and off the screen for good,
				# so they burst on the rover like they do on the ground
				b.alive = false
				_ev(["comet_land", b.id, b.x])
			elif not b.is_boss:
				b.vy = -sqrt(2.0 * G * APEX[b.size])
				var away := 1.0 if dx >= 0.0 else -1.0
				if b.entering:
					# still rolling in from the side: never knock it back out of the arena
					away = 1.0 if b.x < W * 0.5 else -1.0
				b.vx = absf(b.vx) * away
			return
	for h in hazards:
		if not h.alive or h.tel > 0.0:
			continue
		if h.kind == "ice_patch":
			continue
		if h.kind == "laser":
			if (h.side < 0 and rx < W * 0.5 + ROVER_R) or (h.side > 0 and rx > W * 0.5 - ROVER_R):
				_hurt(rx)
				return
			continue
		var dx := h.x - rx
		var dy := h.y - ROVER_Y
		var rr := h.r + ROVER_R * 0.85
		if dx * dx + dy * dy < rr * rr:
			h.alive = false
			_hurt(h.x)
			return

func _hurt(from_x: float) -> void:
	if shield:
		shield = false
		invuln = 1.0
		_ev(["shield_break", rx])
		return
	hits_taken += 1
	invuln = 1.3
	if guardian and hearts <= 1:
		_ev(["guardian", rx])
		return
	hearts -= 1
	_ev(["rover_hit", rx, from_x, hearts])
	if hearts <= 0:
		if revives > 0:
			revives -= 1
			hearts = max_hearts
			invuln = 2.5
			_ev(["revive", rx])
		else:
			alive = false

# ---------------------------------------------------------------- pickups

func _coin(x: float, y: float, value: int) -> void:
	coins_got += value
	var p := Pickup.new()
	p.x = x
	p.y = y
	p.px = p.x
	p.py = p.y
	p.vx = rng.randf_range(-160.0, 160.0)
	p.vy = rng.randf_range(-700.0, -450.0)
	p.kind = "coin"
	p.value = value
	pickups.append(p)
	_ev(["coin_drop", x, y, value])

func _coin_burst(x: float, y: float, n: int) -> void:
	for k in n:
		_coin(x, y, max(1, coin_per_leaf))

func _gem(x: float, y: float) -> void:
	gems_got += 1
	var p := Pickup.new()
	p.x = x
	p.y = y
	p.px = p.x
	p.py = p.y
	p.vy = -600.0
	p.kind = "gem"
	pickups.append(p)

func _drop_powerup(x: float, y: float) -> void:
	var p := Pickup.new()
	p.x = clampf(x, 60.0, W - 60.0)
	p.y = y
	p.px = p.x
	p.py = p.y
	p.vy = -200.0
	p.kind = str(drops[rng.randi() % drops.size()])
	pickups.append(p)
	_ev(["pu_drop", p.kind, x, y])

func _update_pickups() -> void:
	var dt := DT
	var i := 0
	while i < pickups.size():
		var p := pickups[i]
		p.px = p.x
		p.py = p.y
		p.t += dt
		var is_pu := p.kind != "coin" and p.kind != "gem"
		var dx := rx - p.x
		var dy := ROVER_Y - p.y
		var d2 := dx * dx + dy * dy
		var mr: float = magnet_r * (2.4 if magnet_t > 0.0 else 1.0)
		var vacuum := (not is_pu) and (p.landed and p.t > 1.1 or won)
		if (d2 < mr * mr and p.t > 0.25) or vacuum:
			var v := Vector2(dx, dy).normalized() * (1500.0 if vacuum else 1100.0)
			p.vx = lerpf(p.vx, v.x, 0.25)
			p.vy = lerpf(p.vy, v.y, 0.25)
			p.x += p.vx * dt
			p.y += p.vy * dt
		else:
			if is_pu:
				p.vy = min(p.vy + 900.0 * dt, 230.0)
			else:
				p.vy += G * dt
			p.x += p.vx * dt
			p.y += p.vy * dt
			if p.y > GROUND - 22.0:
				p.y = GROUND - 22.0
				p.vy = -absf(p.vy) * 0.35 if absf(p.vy) > 120.0 else 0.0
				p.vx *= 0.6
				p.landed = true
			p.x = clampf(p.x, 20.0, W - 20.0)
		if d2 < (ROVER_R + 40.0) * (ROVER_R + 40.0) and p.t > 0.15:
			_collect(p)
			pickups[i] = pickups[pickups.size() - 1]
			pickups.pop_back()
			continue
		if is_pu and p.t > 9.0:
			pickups[i] = pickups[pickups.size() - 1]
			pickups.pop_back()
			continue
		i += 1

func _collect(p: Pickup) -> void:
	match p.kind:
		"coin":
			_ev(["coin", p.value, p.x, p.y])
		"gem":
			_ev(["gem", p.x, p.y])
		"rapid":
			rapid_t = 6.0
		"spread":
			spread_t = 6.0
		"freeze":
			freeze_t = 4.0
		"shield":
			shield = true
		"magnet":
			magnet_t = 8.0
		"bomb":
			for b in blobs:
				if b.alive and not b.phased:
					_damage(b, max(b.hp_max * 0.3, current_dmg() * current_rate() * 2.0), false, b.x, b.y)
	if p.kind != "coin" and p.kind != "gem":
		_ev(["powerup", p.kind, p.x, p.y])

# ---------------------------------------------------------------- pets

func _update_pet(dt: float) -> void:
	if pet == "":
		return
	pet_t -= dt
	match pet:
		"spark":
			if pet_t <= 0.0:
				pet_t = 0.6
				var bl := _bullet(rx - 90.0, GROUND - 260.0, 0.0, -1500.0, current_dmg() * current_rate() * 0.5, 2)
				bl.kind = 2
		"buzz":
			for b in blobs:
				if b.alive and not b.is_boss and absf(b.x - rx) < 220.0 and b.y > 900.0:
					b.vx *= 1.0 - 0.6 * dt
		"shelly":
			if pet_t <= 0.0:
				pet_t = 20.0
				if not shield:
					shield = true
					_ev(["shield_up"])
		"orbi":
			magnet_t = max(magnet_t, 0.1)

# ---------------------------------------------------------------- end

func _check_end() -> void:
	if not alive:
		lost = true
		_ev(["lose"])
		return
	if wave_i >= waves.size() and pending.is_empty():
		for b in blobs:
			if b.alive:
				return
		won = true
		_ev(["win"])

func progress() -> float:
	return clampf(dealt / total_hp, 0.0, 1.0)

## Expected sustained damage per second of the current loadout (used by UI/bot).
func dps() -> float:
	return current_dmg() * current_rate() * float(current_streams())
