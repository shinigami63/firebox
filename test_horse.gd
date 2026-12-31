extends Node3D
func _ready():
	var W = load("res://game/world.gd").new(); add_child(W); W._sky(); W.set_time(10.0, true); W.env.fog_enabled = false
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(60, 60); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://tex/t_gravel.jpg"); fm.uv1_scale = Vector3(15, 15, 1); fl.material_override = fm; add_child(fl); var cam := Camera3D.new(); cam.fov = 32; add_child(cam); get_viewport().msaa_3d = Viewport.MSAA_4X; var i := 0; W.sun.directional_shadow_max_distance = 30
	var h := Horse.make(); add_child(h)
	for q in [[0.0, 0], [1.6, 1], [1.6, 2], [1.6, 3], [4.0, 1], [4.0, 2], [9.0, 1], [9.0, 2], [9.0, 3], [9.0, 4]]:
		h.speed = q[0]; h.ph = q[1] * .23; for k in 2: await get_tree().process_frame
		h.set_process(false); h.ph = q[1] * .23; h._process(.0001); cam.position = Vector3(5.6, 1.5, 1.4) if i > 0 else Vector3(3.6, 1.6, 2.6); cam.look_at(Vector3(0, .95, -.55)); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/hs%02d.jpg" % i, .92); i += 1; h.set_process(true)
	print("HORSE DONE"); get_tree().quit()
