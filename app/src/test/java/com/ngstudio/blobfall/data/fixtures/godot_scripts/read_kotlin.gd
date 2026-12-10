extends Node
## Loads a save written by the Kotlin port, checks it like a battle would, simulates a battle end.
func _ready() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0]
	var res := {}
	Save.reload()
	res["main_file_ok"] = not Save._read(Save.FILE).is_empty()
	res["data_after_load"] = Save.data.duplicate(true)
	res["coins"] = Save.coins()
	res["highest_done"] = Save.highest_done()
	res["current_level"] = Save.current_level()
	var lo := Player.loadout()
	res["firepower"] = UIKit.num(lo["dmg"] * lo["rate"] * lo["streams"])
	res["today"] = Missions.today()
	var before = Save.data["daily"]["missions"]
	var day_before := int(Save.data["daily"]["mission_day"])
	Missions.track("pops", 3)
	res["regenerated"] = not is_same(before, Save.data["daily"]["missions"]) or int(Save.data["daily"]["mission_day"]) != day_before
	res["note"] = Save.data.get("port_test_note", "")
	# battle end as Progress.finish would write it
	Save.complete(36, 5)
	Save.add_coins(77)
	Save.flush()
	FileAccess.open(out_path, FileAccess.WRITE).store_string(JSON.stringify(res, "", true, true))
	print("READ_KOTLIN ok=", res["main_file_ok"], " regenerated=", res["regenerated"], " note=", res["note"])
	get_tree().quit()
