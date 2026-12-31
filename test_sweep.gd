extends Node
var g; var n := 0
func shot(c: Camera3D) -> void:
	c.current = true; await get_tree().process_frame; c.current = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/tk%02d.jpg" % n, .92); n += 1
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; g.world.set_time(11.0, true); g.hud.visible = false; g.ui.visible = false; g.foot.layer.visible = false; g.hush(); g.set_process(false); g.foot.set_process(false)
	var c := Camera3D.new(); add_child(c); c.fov = 38
	var f = g.foot.folk["mech"]; f.visible = true; f.set_process(false); var p: Vector3 = f.global_position; g.foot.folk["mech"].global_position = g.foot.folk["lady"].global_position; g.foot.folk["lady"].visible = false; p = f.global_position; f.rotation = g.foot.folk["lady"].rotation
	for q in ["side", "open", "clasp"]:
		for ro in [-1.2, -.6, 0.0, .6, 1.2, 1.8, 2.4, 3.0]:
			f.talking = q == "open"; f.pose = "side" if q == "open" else q; f.ga = ["open", "open"] if q == "open" else ["", ""]; f.g_t = 99.0; var u: Array = f.HH[q]; u[2] = ro
			for k in 50: f._process(1 / 30.0)
			var hp: Vector3 = f.sk.global_transform * f.sk.get_bone_global_pose(f.sk.find_bone("hand.L")).origin; c.fov = 24; c.global_position = p + f.global_basis.z * 2.2 + Vector3(0, 1.25, 0) + f.global_basis.x * .5; c.look_at(p + Vector3(0, 1.0, 0)); await shot(c)
	print("DONE"); get_tree().quit()
