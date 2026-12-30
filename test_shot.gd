extends Node
func _ready():
	DirAccess.remove_absolute("user://save.json"); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.fresh(); g.st.d.trips = 1; g.st.make_jobs(g.world.info.stations, 4); g.accept(g.st.d.jobs[2]); await get_tree().create_timer(2.5).timeout; var i := 0; var s = g.tr.steam
	for v in OS.get_environment("SHOTS").split(";"):
		var a = v.split(","); var off: float = float(a[0]) - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = 8.0
		s.brake = 0; s.brake_cyl = 0; s.reverser = .4; s.regulator = .5; s.psi = 140; g.view = int(a[1]); g.yaw = float(a[2]); g.side_cam = Vector3.ZERO; g.orbit = Vector2(float(a[4]) if a.size() > 4 else 2.4, .2); g.world.set_time(float(a[3]), true)
		for k in 14: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/v%d.jpg" % i, .92); i += 1
	get_tree().quit()
