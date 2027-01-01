extends "res://test_see.gd"
# Takes the picture of the empty saloon that the bar mirror shows (tex/barroom.jpg), then looks at the mirror.
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://see.json"; g.start(true, true); await w(1.5); F = g.foot; g.world.set_time(10.0, true); var T: Dictionary = g.world.towns.town("millbrook"); var tf = F.tf; if OS.get_environment("WHAT") == "bake": tf.most = 0
	var q: Dictionary = tf._b(T, ["saloon"], hash("millbrook")); await go(q.t * Vector3(0, 0, 3.0), q.t * Vector3(-5, 1.2, -2.4), .5)
	if OS.get_environment("WHAT") == "bake":
		tf.set_process(false); for f in tf.nodes.values() + tf.walkers: f.visible = false
		for m in g.world.towns.find_children("mirror", "MeshInstance3D", true, false): m.visible = false
		g.world.env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; var ex: float = g.world.env.tonemap_exposure; g.world.env.tonemap_exposure = 1.0; print("exposure ", ex)
		var v := SubViewport.new(); v.size = Vector2i(2048, 1024); v.world_3d = get_viewport().world_3d; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var c := Camera3D.new(); v.add_child(c); c.fov = 90.0; c.near = .05; c.global_transform = q.t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-5.18, 2.4, -2.4)); c.current = true
		for i in 6:
			await get_tree().process_frame
			for f in tf.nodes.values() + tf.walkers: f.visible = false
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im.resize(1024, 512, Image.INTERPOLATE_LANCZOS); im.save_jpg("/tmp/A/barroom.jpg", .9); im.save_jpg("/tmp/F/lf00.jpg", .9)
	else:
		for e in [[Vector3(0, 0, -2.4), Vector3(-5.2, 2.2, -2.4)], [Vector3(1.5, 0, 2.0), Vector3(-5.2, 2.0, -2.4)], [Vector3(-1.7, 0, -3.6), Vector3(-5.2, 2.2, -1.6)], [Vector3(-.5, 0, 5.0), Vector3(-4.6, 1.3, -2.0)]]:
			await go(q.t * e[0], q.t * e[1], .3); await shot("mirror")
		for i in 60: tf.tick = 0.0; await get_tree().process_frame
		await shot("people %s" % str(tf.tends("millbrook")))
	print("DONE"); get_tree().quit()
