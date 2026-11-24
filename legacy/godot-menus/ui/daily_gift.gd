## Daily gift popup (7-day login track) and the profile dialog (avatar picker + name).
class_name DailyGift
extends RefCounted

static func open(home) -> void:
	var idx := Missions.login_index()
	if idx < 0:
		Game.toast("Gift claimed today. See you tomorrow!", "gift")
		return
	var d := DialogBase.new()
	d.build("DAILY GIFT", 960, "gold")
	var track: Control = load("res://ui/tabs/quests_tab.gd").LoginTrack.new()
	track.custom_minimum_size = Vector2(860, 210)
	d.add(track)
	var rw: Array = Missions.LOGIN_REWARDS[idx]
	d.add(UIKit.label("DAY %d" % (idx + 1), 64, Color("#FFC23D")))
	var b := UIKit.button("CLAIM", "green", Vector2(520, 140))
	b.shine_loop()
	b.sound = "reward_claim"
	b.pressed.connect(func():
		Game.pop_dialog(d)
		var got := Missions.claim_login()
		var items := {}
		if got[0] == "coins":
			items["coins"] = got[1]
		elif got[0] == "gems":
			items["gems"] = got[1]
		else:
			items = Rewards.chest_contents("chest_gold")
		Dialogs.reward("DAY %d GIFT" % (idx + 1), items, "gift")
		if home and is_instance_valid(home):
			home.refresh())
	d.add(DialogBase.row([b]))
	Game.push_dialog(d)
	d.finish_layout()
