extends Node3D
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.36, .38, .40); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.9, .88, .85); e.ambient_light_energy = .30; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.6, .6, 0); sun.light_energy = .8; sun.light_color = Color(1, .94, .85); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 6; add_child(sun)
	var cam := Camera3D.new(); cam.fov = 17; add_child(cam); var n := 0
	for w in OS.get_environment("WHO").split(","):
		var f := Folk.make(w); add_child(f); f.play("talk", 0.0); for j in 4: await get_tree().process_frame
		var hp := f.sk.global_transform * f.sk.get_bone_global_pose(f.ih).origin
		for a in [0.0, .9]:
			f.blink_t = 99.0; f.shape("blink", 0); cam.position = hp + Vector3(sin(a), 0, cos(a)) * 1.15 + Vector3(0, .05, 0); f.look_at_pt = hp + Vector3(0, .08, 3); cam.look_at(hp + Vector3(0, .06, .03))
			for j in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/bd%02d.jpg" % n, .93); n += 1
		f.queue_free()
	print("DONE"); get_tree().quit()
