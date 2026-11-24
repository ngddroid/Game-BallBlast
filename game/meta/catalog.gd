## Everything the player can unlock: cannons, rovers, pets, supers, planet themes, UI themes
## and bullet trails. Prices are in coins (or gems), all earnable in play.
class_name Catalog
extends RefCounted

const CANNONS := [
	{"id": "blaster", "name": "Blaster", "desc": "Straight glowing bolts. Extra streams as Fire Rate grows.", "level": 1, "price": 0},
	{"id": "twin_spread", "name": "Twin Spread", "desc": "A fan of bolts that covers more sky.", "level": 20, "price": 2500},
	{"id": "pulse_laser", "name": "Pulse Laser", "desc": "A continuous beam that never misses what it touches.", "level": 40, "price": 8000},
	{"id": "ricochet", "name": "Ricochet Discs", "desc": "Heavy discs bounce off the walls and pierce.", "level": 70, "price": 20000},
	{"id": "rocket_pod", "name": "Rocket Pod", "desc": "Homing rockets with a splash.", "level": 120, "price": 55000},
]
const ROVERS := [
	{"id": "classic_zip", "name": "Classic Zip", "perk": "Zippy's trusty ride", "level": 1, "price": 0},
	{"id": "monster_wheels", "name": "Monster Wheels", "perk": "+1 heart", "level": 15, "price": 3000},
	{"id": "hover_tank", "name": "Hover Tank", "perk": "Faster dash recharge", "level": 30, "price": 9000},
	{"id": "candy_cart", "name": "Candy Cart", "perk": "+10% coins", "level": 50, "price": 14000},
	{"id": "steam_crawler", "name": "Steam Crawler", "perk": "+15% Super charge", "level": 80, "price": 26000},
	{"id": "star_shuttle", "name": "Star Shuttle", "perk": "Bigger magnet", "level": 100, "price": 60, "currency": "gems"},
]
const PETS := [
	{"id": "spark", "name": "Spark", "desc": "Firefly bot: fires homing sparks.", "level": 25, "price": 5000},
	{"id": "orbi", "name": "Orbi", "desc": "Mini UFO: pulls coins and capsules to you.", "level": 35, "price": 9000},
	{"id": "buzz", "name": "Buzz", "desc": "Bee-bot: slows Gloobs near the ground.", "level": 60, "price": 18000},
	{"id": "shelly", "name": "Shelly", "desc": "Space turtle: a free shield every 20 s.", "level": 90, "price": 60, "currency": "gems"},
]
const SUPERS := [
	{"id": "mega_beam", "name": "Mega Beam", "desc": "A huge piercing beam for 2 seconds.", "level": 1, "price": 0},
	{"id": "freeze_nova", "name": "Freeze Nova", "desc": "Stops every Gloob for 3 seconds.", "level": 30, "price": 7000},
	{"id": "meteor_call", "name": "Meteor Call", "desc": "Six homing meteors rain down.", "level": 80, "price": 20000},
]
const TRAILS := [
	{"id": "classic", "name": "Classic", "color": "#5FE8FF", "price": 0},
	{"id": "rose", "name": "Rose", "color": "#F27BAA", "price": 2000},
	{"id": "sun", "name": "Sunburst", "color": "#FFC23D", "price": 4000},
	{"id": "lime", "name": "Lime", "color": "#9CF56A", "price": 6000},
	{"id": "rainbow", "name": "Rainbow", "color": "rainbow", "price": 30, "currency": "gems"},
]

static func planet_themes() -> Array:
	var out := [{"id": "", "name": "Follow the Route", "price": 0, "planet": -1}]
	for i in 8:
		out.append({"id": "planet_%d" % i, "name": Difficulty.PLANETS[i], "price": 1500 + i * 1000, "planet": i, "level": i * 50 + 1})
	return out

static func ui_themes() -> Array:
	var out := []
	for k in UIKit.THEMES:
		out.append({"id": k, "name": UIKit.THEMES[k]["name"], "price": UIKit.THEMES[k]["price"]})
	return out

static func owned(group: String, id: String) -> bool:
	var o = Save.data["owned"].get(group)
	if typeof(o) == TYPE_DICTIONARY:
		return o.has(id)
	return id in o

static func buy(group: String, item: Dictionary) -> bool:
	var cur: String = item.get("currency", "coins")
	if not Save.spend(cur, int(item["price"])):
		return false
	var o = Save.data["owned"][group]
	if typeof(o) == TYPE_DICTIONARY:
		o[item["id"]] = 1
	else:
		o.append(item["id"])
	Save.mark_dirty()
	Save.changed.emit("owned")
	return true

static func cannon_star_cost(stars: int) -> Array:
	# [coins, gems] to go from `stars` to stars+1
	return [int(3000 * pow(2.2, stars - 1)), 3 * stars]
