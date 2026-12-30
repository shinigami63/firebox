extends Node3D
func _ready():
	var Kit = load("res://game/kit.gd"); Kit.setup(); var w = load("res://game/world.gd").new(); add_child(w); w.hour = float(OS.get_environment("HOUR") if OS.get_environment("HOUR") else "8.5"); w.day = int(OS.get_environment("DAY") if OS.get_environment("DAY") else "1")
	var t0 = Time.get_ticks_msec(); await w.build(func(a, b): print(a, " ", Time.get_ticks_msec() - t0); await get_tree().process_frame)
	w.set_quality(1); var cam = Camera3D.new(); add_child(cam); cam.far = 9500; cam.near = .1; cam.fov = 55; cam.current = true; var i = 0
	for v in OS.get_environment("VIEWS").split(";"):
		var a = v.split(","); var t = w.at_track(float(a[0]), Vector3(float(a[1]), float(a[2]), float(a[3]))); var l = w.at_track(float(a[4]), Vector3(0, float(a[5]), float(a[6]))); cam.look_at_from_position(t.origin, l.origin); w.tick = 0; w.update(.3, t.origin, 9999); for k in int(OS.get_environment("FR") if OS.get_environment("FR") else "6"): await get_tree().process_frame
		print("draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/v%d.jpg" % i, .9); i += 1
	get_tree().quit()
