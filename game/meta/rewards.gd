## Grants rewards (coins, gems, fixed-content chests), the free chest timer and the Coin
## Factory idle income. All rewards are fixed and shown before they are opened.
class_name Rewards
extends RefCounted

const FREE_CHEST_SECONDS := 4 * 3600

static func now() -> int:
	return int(Time.get_unix_time_from_system())

## Fixed chest contents for the player's current progress.
static func chest_contents(kind: String = "chest_wood") -> Dictionary:
	var inc := Econ.level_income(max(1, Save.highest_done()))
	match kind:
		"chest_boss":
			return {"coins": inc * 4, "gems": 5}
		"chest_gold":
			return {"coins": inc * 3, "gems": 3}
		_:
			return {"coins": max(120, inc * 2), "gems": 1}

static func grant(kind: String, amount: int) -> void:
	match kind:
		"coins":
			Save.add_coins(amount)
		"gems":
			Save.add_gems(amount)
		"chest":
			var c := chest_contents("chest_gold")
			Save.add_coins(c["coins"])
			Save.add_gems(c["gems"])
			Save.data["chests_opened"] = int(Save.data["chests_opened"]) + 1
	Save.mark_dirty()

static func free_chest_ready() -> bool:
	return now() >= int(Save.data["daily"].get("chest_ready_at", 0))

static func free_chest_left() -> int:
	return max(0, int(Save.data["daily"].get("chest_ready_at", 0)) - now())

static func open_free_chest() -> Dictionary:
	if not free_chest_ready():
		return {}
	var c := chest_contents("chest_wood")
	Save.add_coins(c["coins"])
	Save.add_gems(c["gems"])
	Save.data["daily"]["chest_ready_at"] = now() + FREE_CHEST_SECONDS
	Save.data["chests_opened"] = int(Save.data["chests_opened"]) + 1
	Save.mark_dirty()
	return c

# ---------------------------------------------------------------- coin factory

static func factory_rate() -> float:
	# coins per hour
	return max(40.0, Econ.level_income(max(1, Save.highest_done())) * 0.9) * (1.0 + 0.25 * (int(Save.data["factory"].get("level", 1)) - 1))

static func factory_cap_hours() -> float:
	return 8.0

static func factory_amount() -> int:
	var last := int(Save.data["factory"].get("last_claim", 0))
	if last == 0:
		Save.data["factory"]["last_claim"] = now()
		Save.mark_dirty()
		return 0
	var hours := clampf(float(now() - last) / 3600.0, 0.0, factory_cap_hours())
	return int(hours * factory_rate())

static func factory_claim() -> int:
	var a := factory_amount()
	if a > 0:
		Save.add_coins(a)
		Save.data["factory"]["last_claim"] = now()
		Save.mark_dirty()
	return a

static func factory_upgrade_cost() -> int:
	return 25 * int(Save.data["factory"].get("level", 1))
