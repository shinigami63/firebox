extends Node
var g; var n := 0
func shot(c: Camera3D) -> void:
	c.current = true; await get_tree().process_frame; c.current = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/tk%02d.jpg" % n, .92); n += 1
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; g.world.set_time(11.0, true); g.hud.visible = false; g.ui.visible = false; g.foot.layer.visible = false; g.hush(); g.set_process(false); g.foot.set_process(false)
	var c := Camera3D.new(); add_child(c); c.fov = 38
	var L := "Good morning. I have two loads today, and one of them pays rather well."
	for w in (OS.get_environment("WHO") if OS.get_environment("WHO") != "" else "clerk,master,amos,lady").split(","):
		var f = g.foot.folk[w]; f.visible = true; f.set_process(false); var p: Vector3 = f.global_position; c.global_position = p + f.global_basis.z * 2.2 + Vector3(0, 1.5, 0) + f.global_basis.x * .7; c.look_at(p + Vector3(0, .98 if w != "clerk" else 1.2, 0)); f.look_at_pt = c.global_position
		for i in 60: f._process(1 / 30.0)
		await shot(c); for i in 60: f._process(1 / 30.0)
		await shot(c); f.talking = true; f.words = L; for q in ["open", "wide", "small", "chest"]:
			f.ga = [q if q != "wide" else "wide", "" if q != "wide" else "wide"]; f.g_t = 9.0
			for i in 26: f.at_word = fmod(i / 60.0, 1.0); f.mouth = .5; f._process(1 / 30.0)
			await shot(c)
		f.talking = false
	print("DONE"); get_tree().quit()
