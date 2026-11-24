## Garage upgrades: Power, Fire Rate, Armor, Magnet, Crit, Coin Bonus.
class_name Upgrades
extends RefCounted

const LIST := [
	{"key": "power", "name": "POWER", "icon": "target", "desc": "Damage per bolt"},
	{"key": "rate", "name": "FIRE RATE", "icon": "lightning", "desc": "Bolts per second · extra streams at 12/24/36"},
	{"key": "armor", "name": "ARMOR", "icon": "heart", "desc": "+1 heart"},
	{"key": "magnet", "name": "MAGNET", "icon": "coin", "desc": "Pickup range"},
	{"key": "crit", "name": "CRIT", "icon": "flame", "desc": "Chance of double damage"},
	{"key": "coin", "name": "COIN BONUS", "icon": "gift", "desc": "More coins from every level"},
]

static func level(key: String) -> int:
	return Save.upgrade(key)

static func maxed(key: String) -> bool:
	var l := level(key)
	match key:
		"rate":
			return l >= Econ.RATE_MAX
		"armor":
			return l >= Econ.ARMOR_MAX
		"magnet":
			return l >= Econ.MAGNET_MAX
		"crit":
			return l >= Econ.CRIT_MAX
		"coin":
			return l >= Econ.COINBONUS_MAX
	return l >= Econ.POWER_MAX

static func cost(key: String) -> int:
	var l := level(key)
	match key:
		"power":
			return Econ.cost_power(l)
		"rate":
			return Econ.cost_rate(l)
		"armor":
			return Econ.cost_armor(l)
		"magnet":
			return Econ.cost_magnet(l)
		"crit":
			return Econ.cost_crit(l)
		"coin":
			return Econ.cost_coinbonus(l)
	return 0

static func value_text(key: String, l: int) -> String:
	match key:
		"power":
			return UIKit.num(Econ.dmg_at(l) * 10.0) if Econ.dmg_at(l) >= 100.0 else "%.1f" % Econ.dmg_at(l)
		"rate":
			return "%.1f/s ×%d" % [Econ.rate_at(l), Econ.streams_at(l)]
		"armor":
			return "%d ♥" % (2 + l)
		"magnet":
			return "%d" % int(Econ.magnet_radius(l))
		"crit":
			return "%d%%" % int(Econ.crit_chance(l) * 100.0)
		"coin":
			return "+%d%%" % int(Econ.coin_bonus(l) * 100.0)
	return ""

static func buy(key: String) -> bool:
	if maxed(key):
		return false
	if not Save.spend("coins", cost(key)):
		return false
	Save.set_upgrade(key, level(key) + 1)
	Missions.track("upgrade", 1)
	return true

## The upgrade that adds the most DPS per coin (for tips / "next upgrade" card).
static func best_tip() -> Dictionary:
	var n := level("power")
	var m := level("rate")
	var p := Econ.dmg_at(n) * Econ.rate_at(m) * Econ.streams_at(m)
	var gp := (Econ.dmg_at(n + 1) * Econ.rate_at(m) * Econ.streams_at(m) - p) / float(Econ.cost_power(n))
	var gr := -1.0
	if m < Econ.RATE_MAX:
		gr = (Econ.dmg_at(n) * Econ.rate_at(m + 1) * Econ.streams_at(m + 1) - p) / float(Econ.cost_rate(m))
	if gr > gp:
		return {"key": "rate", "name": "FIRE RATE"}
	return {"key": "power", "name": "POWER"}
