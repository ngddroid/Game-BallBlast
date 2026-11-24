## Difficulty curve for 10,000 levels (see docs/GAME_PLAN.md §8.2).
## Every row of 10 levels is harder on average than the row before; a breather opens each
## row and a boss closes it.
class_name Difficulty
extends RefCounted

const MAX_LEVEL := 10000
const WAVE := [-0.030, -0.015, 0.0, 0.010, -0.005, 0.015, 0.025, 0.010, 0.035, 0.080]
const STARTER := [0.02, 0.03, 0.04, 0.05, 0.06, 0.07, 0.08, 0.09, 0.10, 0.12]

const PLANETS := ["Candy Moon", "Coral Lagoon", "Lava Forge", "Frost Comet", "Neon City", "Jungle Ruins", "Desert Mirage", "Nebula Core"]
const TOD_NAMES := ["Day", "Sunset", "Night"]

## Level where each Gloob type first appears.
const TYPE_INTRO := {
	"shell": 15, "triplet": 25, "springo": 35, "dart": 45, "mendy": 60, "fizz": 80, "wisp": 110,
	"guardo": 150, "magno": 200, "frosty": 260, "crowny": 320, "twinlink": 400, "chromo": 500,
}
## Level where each mode / modifier first appears.
const MODE_INTRO := {
	"tower": 12, "chute": 18, "comet": 27, "night": 40, "rift": 50, "lowgrav": 55, "wind": 75,
	"ice": 95, "wrap": 130,
}
## Level where each power-up starts dropping.
const DROP_INTRO := {"rapid": 5, "spread": 8, "shield": 11, "freeze": 14, "magnet": 16, "bomb": 22}

static func row(level: int) -> int:
	return int(ceil(level / 10.0))

static func pos(level: int) -> int:
	return (level - 1) % 10

static func base(r: int) -> float:
	return 0.15 + 0.82 * pow(1.0 - exp(-float(r - 2) / 300.0), 0.8)

## 0..~1.03 difficulty of a level.
static func d(level: int) -> float:
	if level <= 10:
		return STARTER[clampi(level, 1, 10) - 1]
	var b := base(row(level))
	return b + WAVE[pos(level)] * (0.6 + 0.4 * b)

static func is_boss(level: int) -> bool:
	return level % 10 == 0

static func planet(level: int) -> int:
	return int((level - 1) / 50) % 8

static func tod(level: int) -> int:
	return int((level - 1) / 400) % 3

static func boss_kind(level: int) -> int:
	return (level / 10 - 1) % 8

static func boss_tier(level: int) -> int:
	return (level / 10 - 1) / 8

static func unlocked_types(level: int) -> Array:
	var out := []
	for t in TYPE_INTRO:
		if level >= TYPE_INTRO[t]:
			out.append(t)
	return out

static func unlocked_drops(level: int) -> Array:
	var out := []
	for t in DROP_INTRO:
		if level >= DROP_INTRO[t]:
			out.append(t)
	return out

## The new thing introduced exactly at this level, if any (type, mode or drop).
static func intro_at(level: int) -> Dictionary:
	for t in TYPE_INTRO:
		if TYPE_INTRO[t] == level:
			return {"kind": "type", "id": t}
	for m in MODE_INTRO:
		if MODE_INTRO[m] == level:
			return {"kind": "mode", "id": m}
	return {}

static func planet_name(level: int) -> String:
	return PLANETS[planet(level)]

## Knobs derived from D (documented in the plan).
static func pressure(dv: float) -> float:
	return 0.50 + 0.45 * dv

static func target_seconds(dv: float) -> float:
	return 28.0 + 30.0 * dv

static func max_on_screen(dv: float) -> int:
	return 2 + int(7.0 * clampf(dv, 0.0, 1.0))

static func speed(dv: float) -> float:
	return 0.9 + 0.5 * clampf(dv, 0.0, 1.0)
