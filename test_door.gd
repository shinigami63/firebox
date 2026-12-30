extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.st.fresh(); g.st.d.trips = 1; g.st.make_jobs(g.world.info.stations, 4); g.accept(g.st.d.jobs[2]); await get_tree().create_timer(2.5).timeout; g._press("shovel")
	for i in 60:
		await RenderingServer.frame_post_draw; print("d ", i, " open ", snappedf(g.tr.door_open, .01)); if i > 30: get_viewport().get_texture().get_image().get_region(Rect2i(200, 100, 400, 260)).save_jpg("/tmp/d%02d.jpg" % i, .9)
	get_tree().quit()
