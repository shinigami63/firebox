extends Node
# How loud is the launch? Peak of everything, tenth of a second by tenth of a second.
func _ready():
	DirAccess.remove_absolute("user://save.json"); var g = load("res://game/main.tscn").instantiate(); add_child(g); var t0 := Time.get_ticks_msec(); var pk := -99.0; var last := 0; var all := -99.0; var m := ""
	while Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame; if g.mode == "warm" or g.mode == "load":
			for b in AudioServer.bus_count: var q := AudioServer.get_bus_peak_volume_left_db(b, 0); if q > -40.0: print("   bus ", AudioServer.get_bus_name(b), " ", snappedf(q, .1), " at ", Time.get_ticks_msec() - t0, " playing ", g.find_children("*", "AudioStreamPlayer", true, false).filter(func(p): return p.playing and p.volume_db > -70).map(func(p): return [p.stream.resource_path, p.volume_db]), g.find_children("*", "AudioStreamPlayer3D", true, false).filter(func(p): return p.playing).map(func(p): return [p.get_parent().get_class(), p.volume_db]))
		var v := maxf(AudioServer.get_bus_peak_volume_left_db(0, 0), AudioServer.get_bus_peak_volume_right_db(0, 0)); pk = maxf(pk, v)
		if g.mode != m: m = g.mode; print("mode ", m, " at ", Time.get_ticks_msec() - t0); if m == "title": t0 = Time.get_ticks_msec() - 50000
		if Time.get_ticks_msec() - last > 500: last = Time.get_ticks_msec(); print("  ", m, " peak ", snappedf(pk, .1)); all = maxf(all, pk); pk = -99.0
	print("loudest ", all); print("DONE"); get_tree().quit()
