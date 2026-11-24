## Daily missions (3 per day from a template pool) and the 7-day login track.
class_name Missions
extends RefCounted

const TEMPLATES := [
	{"kind": "pops", "text": "Pop %d Gloobs", "goals": [60, 150, 300], "reward": ["coins", 1.0]},
	{"kind": "levels", "text": "Win %d levels", "goals": [2, 4, 6], "reward": ["coins", 1.5]},
	{"kind": "coins", "text": "Collect %d coins", "goals": [300, 1000, 3000], "reward": ["gems", 2]},
	{"kind": "flawless", "text": "Win %d levels without losing a heart", "goals": [1, 2, 3], "reward": ["gems", 3]},
	{"kind": "boss", "text": "Defeat %d boss", "goals": [1, 1, 2], "reward": ["gems", 4]},
	{"kind": "fever", "text": "Trigger FEVER %d times", "goals": [2, 4, 6], "reward": ["coins", 1.2]},
	{"kind": "dash", "text": "Dash %d times", "goals": [5, 12, 25], "reward": ["coins", 1.0]},
	{"kind": "super", "text": "Use your Super %d times", "goals": [2, 4, 8], "reward": ["coins", 1.3]},
	{"kind": "upgrade", "text": "Buy %d upgrades", "goals": [2, 4, 8], "reward": ["coins", 1.0]},
]

const LOGIN_REWARDS := [["coins", 150], ["gems", 2], ["coins", 400], ["gems", 4], ["coins", 900], ["chest", 1], ["gems", 12]]

static func today() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0)

static func refresh() -> void:
	var d: Dictionary = Save.data["daily"]
	var t := today()
	if int(d.get("mission_day", -1)) == t and not d["missions"].is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = t * 31 + 7
	var pool := TEMPLATES.duplicate()
	if Save.highest_done() < 10:
		pool = pool.filter(func(x): return x["kind"] != "boss" and x["kind"] != "flawless")
	var tier := 0 if Save.highest_done() < 40 else (1 if Save.highest_done() < 300 else 2)
	var list := []
	for i in 3:
		var k := rng.randi() % pool.size()
		var tpl: Dictionary = pool[k]
		pool.remove_at(k)
		var goal: int = tpl["goals"][tier]
		var rw: Array = tpl["reward"]
		var amount: int
		if rw[0] == "coins":
			amount = int(round(max(150.0, Econ.level_income(max(1, Save.highest_done())) * 3.0) * float(rw[1]) / 10.0) * 10)
		else:
			amount = int(rw[1])
		list.append({"kind": tpl["kind"], "text": tpl["text"] % goal, "goal": goal, "progress": 0, "reward": [rw[0], amount], "claimed": false})
	d["missions"] = list
	d["mission_day"] = t
	Save.mark_dirty()

static func track(kind: String, n: int) -> void:
	refresh()
	for m in Save.data["daily"]["missions"]:
		if m["kind"] == kind and not m["claimed"]:
			m["progress"] = min(int(m["goal"]), int(m["progress"]) + n)
	Save.mark_dirty()

static func claimable() -> int:
	refresh()
	var c := 0
	for m in Save.data["daily"]["missions"]:
		if not m["claimed"] and int(m["progress"]) >= int(m["goal"]):
			c += 1
	return c

static func claim(m: Dictionary) -> void:
	if m["claimed"] or int(m["progress"]) < int(m["goal"]):
		return
	m["claimed"] = true
	Rewards.grant(m["reward"][0], int(m["reward"][1]))

# ---------------------------------------------------------------- login track

## Index (0..6) of today's login reward, or -1 when already claimed today.
static func login_index() -> int:
	var d: Dictionary = Save.data["daily"]
	var t := today()
	if int(d.get("login_claimed", -1)) == t:
		return -1
	var last := int(d.get("login_day", -1))
	var streak := int(d.get("login_streak", 0))
	if last == t - 1:
		return streak % 7
	return 0

static func claim_login() -> Array:
	var idx := login_index()
	if idx < 0:
		return []
	var d: Dictionary = Save.data["daily"]
	var t := today()
	d["login_streak"] = idx + 1
	d["login_day"] = t
	d["login_claimed"] = t
	var rw: Array = LOGIN_REWARDS[idx]
	Rewards.grant(rw[0], int(rw[1]))
	return rw
