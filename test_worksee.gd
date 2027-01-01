extends Node
# Photographs of places of work. WHAT = town/building/hour, LOOK = views in the building's own frame: x,z>x,y,z;...   (a sixth number raises the eye)
var g; var F; var n := 0
func w(s): await get_tree().create_timer(s).timeout
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://ws.json"; g.start(true, true); await w(1.0); F = g.foot; g.st.d.fview = 2; var A := OS.get_environment("WHAT").split("/"); var T: Dictionary = g.world.towns.town(A[0]); var q: Dictionary = T.b.filter(func(z): return z.m == A[1])[0]; g.world.set_time(float(A[2]), true)
	var first := true; var B0: Vector3 = q.t.origin; var fine := func(p: Vector3) -> bool: return absf(p.x) < 2048.0 and absf(p.z) < 2048.0 or g.world.land.nodes.keys().any(func(k): return k.z == 256 and g.world.land.nodes[k].mi.visible and p.x >= k.x * 256.0 and p.x < (k.x + 1) * 256.0 and p.z >= k.y * 256.0 and p.z < (k.y + 1) * 256.0)
	for i in 400:      # until the fine ground is really there
		F.pos = F._loc(B0); g.world.update(1.0, B0, 9999); await w(.25); if i > 8 and [Vector3(0, 0, 0), Vector3(25, 0, 14), Vector3(-25, 0, 14), Vector3(0, 0, -20)].all(func(o): return fine.call(q.t * o)): print("fine after ", i); break
	g.world.towns.redo(A[0]); g.world.update(1.0, B0, 9999)
	print("ground ready")
	for v in OS.get_environment("LOOK").split(";"):
		var e := v.split(">"); var a := e[0].split(","); var b := e[1].split(","); var p: Vector3 = q.t * Vector3(float(a[0]), 0, float(a[1])); var look: Vector3 = q.t * Vector3(float(b[0]), float(b[1]), float(b[2]))
		F.pos = F._loc(p); F.air = false; F.climb = {}; F.gy = g.world.height(p.x, p.z) + .6; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); g.world.update(1.0, p, 9999); g.hush()
		if first: first = false; for i in 90: F.tf.tick = 0.0; await get_tree().process_frame
		await w(5.0 if n == 0 else 1.6)
		F.pos = F._loc(p); F.gy = F.floor_at(F.pos)[0]; var d: Vector3 = look - Vector3(p.x, F.gy + 1.62, p.z); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.pitch = atan2(d.y, Vector2(d.x, d.z).length()); F.ease = 1.0; F.cam_t = Transform3D()
		var hold := Transform3D(); if a.size() > 2: hold = Transform3D(Basis(), Vector3(p.x, g.world.height(p.x, p.z) + float(a[2]), p.z)).looking_at(look, Vector3.UP)
		for k in 5: await get_tree().process_frame
		if a.size() > 2: for c in g.find_children("*", "Camera3D", true, false): if c.current: g.set_process(false); c.global_transform = hold; await get_tree().process_frame; await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/F/lf%02d.jpg" % n, .9); g.set_process(true); print("shot ", n, " ", v, "  busy ", F.tf.nodes.values().filter(func(o): return o.pose == "work").map(func(o): return o.busy), " act ", F.act, " tris ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
	print("DONE"); get_tree().quit()
