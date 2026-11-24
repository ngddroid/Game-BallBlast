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
const ROVER_SPEED := 2600.0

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

class Bullet:
	var x := 0.0
	var y := 0.0
	var px := 0.0
	var py := 0.0
	var vx := 0.0
	var vy := 0.0
	var dmg := 1.0
	var kind := 0          # 0 bolt, 1 disc, 2 rocket, 3 meteor
	var alive := true
	var bounces := 0
	var pierce := 0
	var crit := false
	var dead_t := 0.0
	var last_hit_id := -1

class Pickup:
	var x := 0.0
	var y := 0.0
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
	max_hearts = int(loadout.get("hearts", 2)) + int(lvl.get("hearts_bonus", 0))
	hearts = max_hearts
	magnet_r = float(loadout.get("magnet", 170.0))
	super_kind = str(loadout.get("super", "mega_beam"))
	pet = str(loadout.get("pet", ""))
	dash_cd_max = float(loadout.get("dash_cd", 2.5))
	super_mul = float(loadout.get("super_mul", 1.0))
	guardian = bool(lvl.get("guardian", false))
	revives = int(lvl.get("revives", 0))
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
	invuln = max(0.0, invuln - dt)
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
	if weapon == "pulse_laser":
		laser_on = firing
		if firing:
			_laser_tick(dt)
		return
	if not firing:
		shot_timer = min(shot_timer, 0.0)
		return
	shot_timer -= dt
	var guard := 0
	while shot_timer <= 0.0 and guard < 6:
		guard += 1
		shot_timer += 1.0 / current_rate()
		_volley()

func _volley() -> void:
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
		if bl.kind == 2:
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
		var dead := bl.y < -120.0 or bl.y > GROUND + 40.0 or bl.x < -60.0 or bl.x > W + 60.0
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
	for b in blobs:
		if not b.alive or b.phased or b.id == bl.last_hit_id:
			continue
		var rr := b.r + BULLET_R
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
			_damage(b, bl.dmg, bl.crit, cx, cy2)
			if bl.kind == 2:
				_splash(b, cx, cy2, bl.dmg * 0.5)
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
		if (h.x - bl.x) * (h.x - bl.x) + (h.y - bl.y) * (h.y - bl.y) < (h.r + BULLET_R) * (h.r + BULLET_R):
			h.hp -= bl.dmg
			if h.hp <= 0.0:
				h.alive = false
				_ev(["hazard_pop", h.kind, h.x, h.y])
			return true
	return false

# ---------------------------------------------------------------- damage / split / pop

func _damage(b: Blob, d: float, crit: bool, x: float, y: float) -> void:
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
	if applied > 0.0:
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
			b.x += b.vx * fdt
			b.y += b.vy * fdt
			if b.y + b.r >= GROUND:
				b.alive = false
				_ev(["comet_land", b.id, b.x])
			continue
		if b.chute:
			b.y += b.vy * fdt
			b.x += sin(time * 1.3 + b.id) * 30.0 * fdt
			if b.y > 760.0:
				b.chute = false
				_ev(["chute_off", b.id])
			continue
		b.vy += g * fdt
		b.x += b.vx * fdt
		b.y += b.vy * fdt
		if wind != 0.0:
			b.x += wind * 0.12 * fdt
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
				b.x = W + b.r
			elif b.x > W + b.r:
				b.x = -b.r
		else:
			if b.x - b.r < 0.0:
				b.x = b.r
				b.vx = absf(b.vx)
			elif b.x + b.r > W:
				b.x = W - b.r
				b.vx = -absf(b.vx)
		if b.link and b.link.alive:
			var o := b.link
			var dx := o.x - b.x
			var dist := absf(dx)
			if dist > 300.0:
				b.vx += signf(dx) * 400.0 * fdt
	# tower stacks slide down
	for sid in stacks:
		var st: Dictionary = stacks[sid]
		st["y"] = float(st["y"]) + float(st["speed"]) * fdt * speed_mul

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
			if not b.is_boss:
				b.vy = -sqrt(2.0 * G * APEX[b.size])
				b.vx = absf(b.vx) * (1.0 if dx >= 0.0 else -1.0)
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
	p.vy = -600.0
	p.kind = "gem"
	pickups.append(p)

func _drop_powerup(x: float, y: float) -> void:
	var p := Pickup.new()
	p.x = clampf(x, 60.0, W - 60.0)
	p.y = y
	p.vy = -200.0
	p.kind = str(drops[rng.randi() % drops.size()])
	pickups.append(p)
	_ev(["pu_drop", p.kind, x, y])

func _update_pickups() -> void:
	var dt := DT
	var i := 0
	while i < pickups.size():
		var p := pickups[i]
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
