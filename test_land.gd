extends Node3D
# Looks at the country from many places. AT="x,z,height above ground,yaw,pitch;..."  or S="metres on the main line,..."
func _ready():
	var K = load("res://game/kit.gd"); K.setup(); var w = load("res://game/world.gd").new(); add_child(w); w.hour = float(OS.get_environment("HR") if OS.get_environment("HR") != "" else "10"); await w.build(func(_a, _b): await get_tree().process_frame)
	var t0 := Time.get_ticks_msec(); var cam := Camera3D.new(); cam.far = 24000; cam.near = .1; cam.fov = 62; add_child(cam); w.set_quality(1); var L := []
	for q in OS.get_environment("AT").split(";", false): var a := q.split(","); L.append([Vector3(float(a[0]), float(a[2]), float(a[1])), float(a[3]), float(a[4]) if a.size() > 4 else -.05])
	for q in OS.get_environment("TR").split(";", false): var a := q.split(","); var f: Transform3D = w.track.frame(float(a[0])); var p: Vector3 = f * Vector3(float(a[1]), float(a[2]), float(a[3])); var g := f.basis.x; L.append([Vector3(p.x, -1000.0 - p.y, p.z), atan2(-g.x, -g.z) + float(a[4]), float(a[5]) if a.size() > 5 else -.05])
	for q in OS.get_environment("TOWN").split(";", false): var a := q.split(","); var t: Dictionary = w.towns.T[a[0]]; var p: Vector3 = t.base * Vector3(float(a[1]), 0, float(a[3])); L.append([Vector3(p.x, float(a[2]), p.z), atan2(t.base.basis.z.x, t.base.basis.z.z) + float(a[4]), float(a[5])])
	var i := 0
	for q in L:
		var p: Vector3 = q[0]; var t := Time.get_ticks_msec(); w.land.cam = p
		for k in 400:
			w.update(.3, Vector3(p.x, maxf(0, p.y), p.z), 9999); await get_tree().process_frame
			if k > 6 and w.land.busy.is_empty() and w.land.want.is_empty() and w.land.tbusy.is_empty() and w.land.done.is_empty(): break
		var y: float = -p.y - 1000.0 if p.y < -500 else w.land.height(p.x, p.z) + p.y
		cam.position = Vector3(p.x, y, p.z); cam.rotation = Vector3(q[2], q[1], 0); w.update(.3, cam.position, 9999); w.update(.3, cam.position, 9999); for k in 2: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/ld%02d.jpg" % i, .9); print("shot ", i, " ", cam.position.round(), " wait ", Time.get_ticks_msec() - t, " chunks ", w.land.nodes.size(), " trees ", w.land.tcells.size(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); i += 1
	for id in w.land.lines: print(id, " tunnels ", w.land.lines[id].tunnels, " bridges ", w.land.lines[id].bridges.size(), w.land.lines[id].bridges)
	print(w.info.stations.map(func(q): return [q.id, int(q.s)])); print("LAND DONE"); get_tree().quit()
