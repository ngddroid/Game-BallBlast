## Boss Rush: fight the bosses you have already beaten back to back (up to 5).
class_name BossRush
extends RefCounted

static func unlocked() -> bool:
	return Save.highest_done() >= 30

static func levels() -> Array:
	var h := Save.highest_done()
	var out := []
	var top := (h / 10) * 10
	var l := top
	while l >= 10 and out.size() < 5:
		if Save.is_done(l):
			out.push_front(l)
		l -= 10
	if out.is_empty():
		out = [10]
	return out
