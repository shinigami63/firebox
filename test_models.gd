extends Node3D
# Photographs buildings and things in daylight. MODELS=a,b,c  IN=1 adds an inside view
func _ready():
	var K = load("res://game/kit.gd"); K.setup(); var W = load("res://game/world.gd").new(); add_child(W); W._sky(); W.grass_mat = null; W.set_time(float(OS.get_environment("HR") if OS.get_environment("HR") != "" else "10.0"), true); W.sun.directional_shadow_max_distance = 80
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(400, 400); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://tex/t_gravel.jpg"); fm.uv1_scale = Vector3(90, 90, 1); fl.material_override = fm; add_child(fl)
	var cam := Camera3D.new(); cam.fov = 45; add_child(cam); get_viewport().msaa_3d = Viewport.MSAA_4X; var i := 0; var man := Folk.make("gent"); add_child(man)
	for n in OS.get_environment("MODELS").split(","):
		var m: Node3D = K.model(n); add_child(m); K.paint(m, Color(.11, .19, .15), Color(.30, .07, .05), .3); K.param(m, "lit", 1.0); K.sign_text(m, {"saloon": "THE IRON HORSE", "store": "GENERAL STORE", "stable": "LIVERY STABLE", "hotel": "GRAND HOTEL", "smithy": "BLACKSMITH", "warehouse": "PORT MERROW DOCKS", "elevator": "GRAIN"}.get(n, n.to_upper()), Color(.16, .07, .04), Color(.80, .74, .58), 7.0)
		var bb := AABB(); for q in m.find_children("*", "MeshInstance3D", true, false): bb = bb.merge(q.transform * q.get_aabb())
		var r := bb.size.length() * .5; var c := bb.get_center(); man.position = Vector3(bb.end.x * .62, 0, bb.end.z + 1.4); var ins = m.find_child("inside", true, false)
		if ins: ins.set_instance_shader_parameter("room", 1.0); ins.set_instance_shader_parameter("amb", .22)
		cam.fov = 45; cam.position = c + Vector3(r * 1.15, r * .35, r * 1.9); cam.position.y = maxf(1.7, c.y + r * .25); cam.look_at(c); for k in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/md%02d.jpg" % i, .92); i += 1
		if ins and OS.get_environment("IN") != "":
			cam.fov = 70; cam.position = Vector3(2.6 if n != "shed" else 1.8, 2.1, bb.end.z - 4.6); cam.look_at(Vector3(-1.5, 1.4, -bb.end.z * .3)); for k in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/md%02d.jpg" % i, .92); i += 1
		m.queue_free(); await get_tree().process_frame
	print("MODELS DONE"); get_tree().quit()
