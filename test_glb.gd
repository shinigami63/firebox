extends Node3D
# Looks at any glb files: DIR, FILES=a,b
func _ready():
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.5, .56, .62); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.7, .75, .85); e.ambient_light_energy = .7; we.environment = e; add_child(we); var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.8, .7, 0); sun.light_energy = 1.4; add_child(sun); var cam := Camera3D.new(); cam.fov = 35; add_child(cam); var i := 0
	for n in OS.get_environment("FILES").split(","):
		var d := GLTFDocument.new(); var s := GLTFState.new(); if d.append_from_file(OS.get_environment("DIR") + n + ".glb", s) != OK: continue
		var g: Node3D = d.generate_scene(s); add_child(g); var ap = g.find_children("*", "AnimationPlayer", true, false); var sk = g.find_children("*", "Skeleton3D", true, false); var tris := 0; var bb := AABB(); var first := true
		for m in g.find_children("*", "MeshInstance3D", true, false):
			for q in m.mesh.get_surface_count(): tris += m.mesh.surface_get_array_index_len(q) / 3
			var b: AABB = m.global_transform * m.get_aabb(); bb = b if first else bb.merge(b); first = false
		print(n, " tris ", tris, " bones ", sk[0].get_bone_count() if sk else 0, " anims ", (ap[0].get_animation_list() as Array).map(func(a): return a + " %.1f" % ap[0].get_animation(a).length) if ap else [], " size ", bb.size)
		if ap: ap[0].play(ap[0].get_animation_list()[0]); ap[0].seek(.4, true)
		for k in 3: await get_tree().process_frame
		var r := bb.size.length() * .5; var c := bb.get_center(); cam.position = c + Vector3(1.4, .45, 1.6).normalized() * r * 3.0; cam.near = r * .01; cam.far = r * 50; cam.look_at(c); await get_tree().process_frame; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/gb%02d.jpg" % i, .92); i += 1; g.queue_free(); await get_tree().process_frame
	print("GLB DONE"); get_tree().quit()
