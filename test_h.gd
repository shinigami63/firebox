extends Node3D
func _ready():
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.5, .56, .62); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.7, .75, .85); e.ambient_light_energy = .7; we.environment = e; add_child(we); var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .7, 0); sun.light_energy = 1.4; add_child(sun); var cam := Camera3D.new(); cam.fov = 35; add_child(cam); var i := 0
	for n in ["53a6eb7c", "fea999c1", "b08743c2"]:
		var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file("/root/obj/g/" + n + ".glb", s); var g: Node3D = d.generate_scene(s); add_child(g); var ap: AnimationPlayer = g.find_children("*", "AnimationPlayer", true, false)[0]; var sk: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]
		var lo := Vector3.ONE * 1e9; var hi := -lo; print(n)
		for a in (3 if n != "b08743c2" else 1):
			var an: String = ap.get_animation_list()[[0, 2, 0][a] if n == "fea999c1" else a]; ap.play(an); ap.seek(.5 * a + .2, true); await get_tree().process_frame; await get_tree().process_frame
			lo = Vector3.ONE * 1e9; hi = -lo
			for b in sk.get_bone_count(): var p := sk.global_transform * sk.get_bone_global_pose(b).origin; lo = lo.min(p); hi = hi.max(p); if a == 0: print(b, " ", sk.get_bone_name(b), " par ", sk.get_bone_parent(b), " ", p.snapped(Vector3.ONE * .01))
			var r := (hi - lo).length() * .5; var c := (lo + hi) * .5; cam.position = c + Vector3(1.6, .3, .9).normalized() * r * 3.6; cam.near = r * .01; cam.far = r * 90; cam.look_at(c); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/hh%02d.jpg" % i, .92); i += 1
		g.queue_free(); await get_tree().process_frame
	print("H DONE"); get_tree().quit()
