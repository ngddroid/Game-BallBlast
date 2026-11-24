## Economy: upgrade formulas, costs, coins per level and the expected-power table that keeps
## all 10,000 levels fair (level HP is derived from what a normal player can deal).
class_name Econ
extends RefCounted

const RATE_MAX := 43
const POWER_MAX := 3000
const ARMOR_MAX := 1
const MAGNET_MAX := 20
const CRIT_MAX := 20
const COINBONUS_MAX := 25

static var _table: Array = []   # per level: [P, n, m, hp, income]

static func dmg_at(n: int) -> float:
	return 1.0 + 0.6 * n + 0.012 * n * n

static func rate_at(m: int) -> float:
	return min(22.0, 6.5 + 0.36 * m)

static func streams_at(m: int) -> int:
	return min(4, 1 + m / 12)

static func cost_power(n: int) -> int:
	return int(round(10.0 + 6.0 * pow(float(n), 1.45)))

static func cost_rate(m: int) -> int:
	return int(round(15.0 + 12.0 * pow(float(m), 1.6)))

static func cost_armor(a: int) -> int:
	return [6000][a] if a < ARMOR_MAX else 0

static func cost_magnet(k: int) -> int:
	return int(round(120.0 * pow(1.35, k)))

static func cost_crit(k: int) -> int:
	return int(round(400.0 * pow(1.4, k)))

static func cost_coinbonus(k: int) -> int:
	return int(round(300.0 * pow(1.33, k)))

static func magnet_radius(k: int) -> float:
	return 170.0 + 22.0 * k

static func crit_chance(k: int) -> float:
	return 0.02 * k

static func coin_bonus(k: int) -> float:
	return 0.04 * k

static func income_for(hp: float, dv: float) -> int:
	return int(round((20.0 + pow(max(hp, 1.0), 0.42) * 3.0) * (1.0 + 0.5 * dv)))

## Builds (once) the table of the expected player's power at every level: a "sensible
## spender" buys whichever upgrade adds the most DPS per coin.
static func _build() -> void:
	_table.resize(Difficulty.MAX_LEVEL + 1)
	var n := 0
	var m := 0
	var coins := 0
	for level in range(1, Difficulty.MAX_LEVEL + 1):
		var dv := Difficulty.d(level)
		var p := dmg_at(n) * rate_at(m) * streams_at(m)
		var hp: float
		if level <= 10:
			hp = StarterLevels.total_hp(level)
		else:
			hp = Difficulty.pressure(dv) * p * Difficulty.target_seconds(dv)
		var income := income_for(hp, dv)
		_table[level] = [p, n, m, hp, income]
		coins += income
		while true:
			var cp := cost_power(n)
			var cr := cost_rate(m) if m < RATE_MAX else 1 << 60
			var gp := (dmg_at(n + 1) * rate_at(m) * streams_at(m) - p) / cp
			var gr := (dmg_at(n) * rate_at(m + 1) * streams_at(m + 1) - p) / cr if m < RATE_MAX else -1.0
			if gp >= gr and coins >= cp:
				coins -= cp
				n += 1
			elif gr > gp and coins >= cr:
				coins -= cr
				m += 1
			else:
				break
			p = dmg_at(n) * rate_at(m) * streams_at(m)

static func expected(level: int) -> Array:
	if _table.is_empty():
		_build()
	return _table[clampi(level, 1, Difficulty.MAX_LEVEL)]

static func expected_dps(level: int) -> float:
	return float(expected(level)[0])

static func level_hp(level: int) -> float:
	return float(expected(level)[3])

static func level_income(level: int) -> int:
	return int(expected(level)[4])

## Loadout of the expected player at a level (used by bots in validation).
static func expected_loadout(level: int, power_mul: float = 1.0) -> Dictionary:
	var e := expected(level)
	var n: int = e[1]
	var m: int = e[2]
	return {
		"dmg": dmg_at(n) * power_mul, "rate": rate_at(m), "streams": streams_at(m), "crit": 0.0,
		"hearts": 2, "weapon": "blaster", "magnet": 170.0, "super": "mega_beam", "pet": "",
	}
