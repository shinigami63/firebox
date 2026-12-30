extends Node3D
# A line-up of people in daylight: whole figures, faces, and frames of each clip.
func _ready():
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.55, .65, .78); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.62, .7, .85); e.ambient_light_energy = .75; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .7, 0); sun.light_energy = 1.5; sun.light_color = Color(1, .95, .86); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 20; add_child(sun)
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_color = Color(.36, .33, .29); fl.material_override = fm; add_child(fl)
	var cam := Camera3D.new(); cam.fov = 40; add_child(cam); var L := OS.get_environment("WHO").split(","); var F := []; var x := 0.0
	for n in L: var f := Folk.make(n); f.position = Vector3(x, 0, 0); add_child(f); F.append(f); x += .95
	var mid := (x - .95) / 2; var i := 0
	for c in OS.get_environment("CLIPS").split(","):
		for f in F: f.play(c, 0.0); f.look_at_pt = null
		for k in 3:
			for j in 6: await get_tree().process_frame
			cam.position = Vector3(mid - .8, 1.25, 1.7 + x * 1.25); cam.look_at(Vector3(mid, .92, 0)); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/f%02d.jpg" % i, .92); i += 1
	for f in F: f.play("idle", 0.0)
	for f in F:
		f.look_at_pt = f.position + Vector3(-.35, 1.62, 1.3); for j in 20: await get_tree().process_frame
		cam.position = f.position + Vector3(-.28, 1.66, .95); cam.look_at(f.position + Vector3(0, 1.6, 0)); f.shape("open", .5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/f%02d.jpg" % i, .92); i += 1
	print("shots ", i, " anims ", F[0].ap.get_animation_list(), " bones ", F[0].sk.get_bone_count()); get_tree().quit()
