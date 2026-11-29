## Blobfall photo session (run non-headless, it needs a GPU window; see art/README.md):
##   Godot --path art/project --resolution 256x256 --disable-vsync --script res://snap.gd -- <out_dir> [job[:filter]]...
## Jobs: rovers cannons sides zippy pets avatars pickups gear boss icons brand backdrops (default: all), test (material check).
extends SceneTree

const Lens = preload("res://lens.gd")
const K = preload("res://kit.gd")
const T = preload("res://test.gd")
const R = preload("res://rovers.gd")
const C = preload("res://cannons.gd")
const SD = preload("res://sides.gd")
const CH = preload("res://chars.gd")
const IT = preload("res://items.gd")
const IC = preload("res://icons.gd")
const BR = preload("res://brand.gd")
const BD = preload("res://backdrops.gd")

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else ProjectSettings.globalize_path("res://../out")
	var jobs := a.slice(1) if a.size() > 1 else PackedStringArray(["rovers", "cannons", "zippy", "pets", "avatars", "pickups", "gear", "boss", "icons", "brand", "backdrops"])
	var lens := Lens.new(self, out)
	var t0 := Time.get_ticks_msec()
	for jf in jobs:
		var parts := jf.split(":")
		var job := parts[0]
		var filt := parts[1] if parts.size() > 1 else ""
		print("-- ", job, " ", filt)
		match job:
			"test":
				await T.run(lens, filt)
			"rovers":
				await R.run(lens, filt)
			"cannons":
				await C.run(lens, filt)
			"sides":
				await SD.run(lens, filt)
			"zippy":
				await CH.run_zippy(lens, filt)
			"pets":
				await CH.run_pets(lens, filt)
			"avatars":
				await CH.run_avatars(lens, filt)
			"pickups":
				await IT.run_pickups(lens, filt)
			"gear":
				await IT.run_gear(lens, filt)
			"boss":
				await IT.run_boss(lens, filt)
			"icons":
				await IC.run(lens, filt)
			"brand":
				await BR.run(lens, filt)
			"backdrops":
				await BD.run(lens, filt)
			_:
				push_error("unknown job " + job)
		await lens.develop()
	print("SNAPPED %d shots in %d ms" % [lens.shots, Time.get_ticks_msec() - t0])
	quit()
