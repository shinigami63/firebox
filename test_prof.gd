extends Node
func _ready():
	DirAccess.remove_absolute("user://save.json"); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode == "load": await get_tree().process_frame
	g.start(true); for i in 60: await get_tree().process_frame
	g.accept(g.st.d.jobs[2]); for i in 90: await get_tree().process_frame
	g.set_process(false); g.set_physics_process(false); g.tr.steam.brake = 0; g.tr.steam.reverser = .8; g.tr.steam.regulator = .6
	for i in 200: g._physics_process(1/30.0)
	var T = {}
	for nm in ["animate", "place", "world_tick", "world_notick", "sound", "camera", "physics", "rules", "hud", "set_time"]:
		var n = 60; var t0 = Time.get_ticks_usec()
		for i in n:
			match nm:
				"animate": g.tr.animate(.033)
				"place": g.tr.place()
				"world_tick": g.world.tick = 0; g.world.update(.033, g.cam.global_position)
				"world_notick": g.world.tick = 9; g.world.update(.033, g.cam.global_position)
				"sound": g.sound.update(.033)
				"camera": g._camera(.033)
				"physics": g.tr.physics(.033, 0.0)
				"rules": g._rules(.033)
				"set_time": g.world.set_time(8.0 + i * .001)
				"hud": g.hud.layout()
		print("%s %.3f ms" % [nm, (Time.get_ticks_usec() - t0) / 1000.0 / n])
	print("nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT)); get_tree().quit()
