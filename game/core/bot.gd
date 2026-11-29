## Bot player used to prove levels are fair (validator) and for on-device autoplay QA.
## It predicts Gloob and hazard motion a short time ahead, scores candidate positions by
## safety and by how many Gloobs it can shoot from there, and moves like a finger would.
class_name Bot
extends RefCounted

var skill := "standard"
var horizon := 1.0
var interval := 0.1
var noise := 20.0
var margin := 15.0
var use_dash := true
var _t := 0.0
var _target := 540.0
var _rng := RandomNumberGenerator.new()
const CANDS := 25

func _init(level_skill: String = "standard", seed_value: int = 7) -> void:
	skill = level_skill
	_rng.seed = seed_value
	match skill:
		"novice":
			horizon = 0.55
			interval = 0.25
			noise = 50.0
			margin = 0.0
			use_dash = false
		"expert":
			horizon = 1.2
			interval = 0.05
			noise = 5.0
			margin = 25.0
		_:
			pass

func decide(sim: BattleSim) -> Dictionary:
	_t -= BattleSim.DT
	var dash := 0
	if _t <= 0.0:
		_t = interval
		var res := _plan(sim)
		_target = res[0]
		dash = res[1]
	return {"fire": true, "x": _target, "dash": dash, "super": sim.super_charge >= 1.0 and skill != "novice"}

## Sample times (seconds ahead) at which threats are checked: dense near-term.
const TAUS := [0.05, 0.1, 0.15, 0.2, 0.27, 0.35, 0.45, 0.55, 0.7, 0.85, 1.0, 1.2]
const SUB := 0.025

func _plan(sim: BattleSim) -> Array:
	var nt := 0
	while nt < TAUS.size() and TAUS[nt] <= horizon + 0.001:
		nt += 1
	# Predicted threat samples [x, y, r] at each sample time.
	var preds := []
	var g := BattleSim.G * sim.gravity_mul
	var fscale := 0.35 if sim.freeze_t > 0.0 else 1.0
	for b in sim.blobs:
		if not b.alive:
			continue
		var arr := []
		var x := b.x
		var y := b.y
		var vx := b.vx
		var vy := b.vy
		var t := 0.0
		var chill := b.chill_t
		for k in nt:
			while t < TAUS[k] - 0.0001:
				var dt := SUB * fscale * (BattleSim.CHILL_SPEED if chill > 0.0 else 1.0)
				chill -= SUB
				t += SUB
				if b.is_boss and sim.boss_kind in [1, 3, 5, 6]:
					x += vx * dt
				elif b.comet:
					x += vx * dt
					y += vy * dt
				elif b.chute or b.stack_id >= 0:
					y += (70.0 if b.chute else 60.0) * dt
				else:
					vy += g * dt
					x += vx * dt
					y += vy * dt
					if y + b.r >= BattleSim.GROUND:
						y = BattleSim.GROUND - b.r
						vy = -sqrt(2.0 * g * BattleSim.APEX[b.size] * b.apex_mul * (1.15 if sim.gravity_mul < 0.9 else 1.0))
					if not b.entering:
						if x - b.r < 0.0:
							x = b.r
							vx = absf(vx)
						elif x + b.r > BattleSim.W:
							x = BattleSim.W - b.r
							vx = -absf(vx)
			arr.append(Vector3(x, y, b.r))
		preds.append(arr)
	var columns := []   # [x, half_width, t_from, t_to]
	for h in sim.hazards:
		if not h.alive:
			continue
		match h.kind:
			"drop":
				columns.append([h.x, h.r, h.tel + 0.55 if h.tel > 0.0 else 0.0, h.tel + 1.4])
			"column":
				columns.append([h.x, h.r, h.tel + 0.35 if h.tel > 0.0 else 0.0, h.tel + 0.9])
			"arc":
				var tl := _arc_land(h)
				columns.append([h.tx, h.r, tl - 0.35, tl + 0.1])
			"laser":
				var cx := BattleSim.W * 0.25 if h.side < 0 else BattleSim.W * 0.75
				columns.append([cx, BattleSim.W * 0.25, h.tel - 0.1, h.tel + 0.5])
			"goo", "orb":
				var arr := []
				var x := h.x
				var y := h.y
				var vx := h.vx
				var vy := h.vy
				var t := 0.0
				for k in nt:
					while t < TAUS[k] - 0.0001:
						t += SUB
						if h.kind == "goo":
							vy += g * 0.9 * SUB
						x += vx * SUB
						y += vy * SUB
					arr.append(Vector3(x, y, h.r))
				preds.append(arr)
	var rr := BattleSim.ROVER_R + margin
	var speed := BattleSim.ROVER_SPEED * (0.6 if sim.ice_floor else 1.0)
	var best_x := sim.rx
	var best_score := -1e18
	var best_ttc := 0.0
	for c in CANDS + 1:
		var cx: float = sim.rx if c == CANDS else lerpf(BattleSim.ROVER_MIN_X, BattleSim.ROVER_MAX_X, float(c) / float(CANDS - 1))
		var ttc := horizon + 0.2
		var clearance := 300.0
		for k in nt:
			var tau: float = TAUS[k]
			var travel := speed * tau
			var px := sim.rx + clampf(cx - sim.rx, -travel, travel)
			var hit := false
			for arr in preds:
				var q: Vector3 = arr[k]
				var dx := q.x - px
				var dy := q.y - BattleSim.ROVER_Y
				var dist := sqrt(dx * dx + dy * dy) - q.z - rr
				if dist < clearance:
					clearance = dist
				if dist < 0.0:
					hit = true
			for col in columns:
				if tau >= col[2] and tau <= col[3]:
					var dist2: float = absf(px - float(col[0])) - float(col[1]) - rr
					if dist2 < clearance:
						clearance = dist2
					if dist2 < 0.0:
						hit = true
			if hit:
				ttc = tau
				break
		var attack := 0.0
		var ka: int = min(3, nt - 1)
		for arr in preds:
			var q: Vector3 = arr[ka]
			if q.y < BattleSim.MUZZLE_Y and absf(q.x - cx) < q.z * 0.8:
				attack += 1.0 + q.z / 60.0
		var score := ttc * 1000.0 + clampf(clearance, -200.0, 160.0) * 0.6 + attack * 40.0 - absf(cx - sim.rx) * 0.03
		if score > best_score:
			best_score = score
			best_x = cx
			best_ttc = ttc
	var dash := 0
	if use_dash and sim.dash_cd <= 0.0 and best_ttc <= 0.12:
		dash = -1 if sim.rx > BattleSim.W * 0.5 else 1
	return [clampf(best_x + _rng.randf_range(-noise, noise), BattleSim.ROVER_MIN_X, BattleSim.ROVER_MAX_X), dash]

func _arc_land(h) -> float:
	# time until a ballistic arc reaches the ground
	var g := BattleSim.G * 0.8
	var a := 0.5 * g
	var b: float = h.vy
	var c: float = h.y + h.r - BattleSim.GROUND
	var disc := b * b - 4.0 * a * c
	if disc < 0.0:
		return 0.0
	return (-b + sqrt(disc)) / (2.0 * a) + max(h.tel, 0.0)

## Plays a whole level headlessly; returns a result summary.
static func play(level: Dictionary, loadout: Dictionary, skill: String, seed_value: int, max_seconds: float = 240.0) -> Dictionary:
	var sim := BattleSim.new()
	sim.record_events = false
	sim.setup(level, loadout, seed_value)
	var bot := Bot.new(skill, seed_value * 31 + 7)
	var steps := int(max_seconds / BattleSim.DT)
	for i in steps:
		sim.step(bot.decide(sim))
		if sim.won or sim.lost:
			break
	return {
		"won": sim.won, "lost": sim.lost, "time": sim.time, "hits": sim.hits_taken,
		"hearts": sim.hearts, "progress": sim.progress(), "pops": sim.pops, "timeout": not (sim.won or sim.lost),
	}
