extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.st.fresh(); g.st.d.trips = 1; g.st.make_jobs(g.world.info.stations, 4); g.accept(g.st.d.jobs[2]); await get_tree().create_timer(2.5).timeout; g.pitch = .25; g.tr.steam.regulator = .3; await get_tree().create_timer(.4).timeout
	var cam = get_viewport().get_camera_3d(); var i := 0
	for n in g.hud.THINGS:
		var w = g.tr.L[n].global_position; if n == "wfill": w += Vector3(0, .17, 0)
		var p = cam.unproject_position(w); for pr in [true, false]: var e := InputEventScreenTouch.new(); e.index = 0; e.position = p; e.pressed = pr; g.hud._input(e)
		print(n, " ", p.round(), " -> ", g.hud.toast)
	await get_tree().create_timer(1.5).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/tap.jpg", .92); get_tree().quit()
