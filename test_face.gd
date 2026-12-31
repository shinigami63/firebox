extends Node3D
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.20, .16, .13); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.9, .85, .8); e.ambient_light_energy = .4; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.5, .75, 0); sun.light_energy = .95; sun.light_color = Color(1, .9, .76); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 6; add_child(sun)
	var cam := Camera3D.new(); cam.fov = 20; add_child(cam)
	for n in ["clerk", "master", "banker", "mech", "amos", "eli", "rose", "nora", "matteo", "elias", "samuel", "stan", "josef", "lin", "grace", "silas", "doc", "widow", "tom", "hero", "boy", "girl", "lady", "gent"]:
		var f := Folk.make(n); add_child(f); cam.position = Vector3(-.35, f.h - .12, 1.35); f.look_at_pt = cam.position; f.play("talk", 0.0); for j in 25: await get_tree().process_frame
		f.shape("blink", 0); var hp := f.sk.global_transform * f.sk.get_bone_global_pose(f.ih).origin; for j in 3: hp = f.sk.global_transform * f.sk.get_bone_global_pose(f.ih).origin; cam.position = hp + Vector3(-.30, .06, 1.25); cam.look_at(hp + Vector3(0, .045, .04)); await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.resize(256, 256, Image.INTERPOLATE_LANCZOS); im.save_jpg("res://ui/p_%s.jpg" % n, .92); f.queue_free()
	get_tree().quit()
