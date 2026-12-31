extends Node
# A walk through every place with a camera. WHAT = town ids (or "all", "all:8:16" for a slice of the list), LOOK = letters: e w (along the street from the middle), i o (looking in from both ends), p (platform), b (behind the station), l (the lane up from it), t (from above), y (two back yards), n (the name board), k (the mill, the mine or the barn from the end of the road).
# Pictures go to OUT (default /tmp/A) as lf_id_view.jpg.
var g; var F; var out := "/tmp/A"
func w(s): await get_tree().create_timer(s).timeout
func shot(nm: String):
	if FileAccess.file_exists("%s/lf_%s.jpg" % [out, nm]): return
	for k in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("%s/lf_%s.jpg" % [out, nm], .88); print("shot ", nm, " t", Time.get_ticks_msec() / 1000, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func go(p: Vector3, look: Vector3, up := 0.0):
	F.pos = F._loc(p); F.air = false; F.climb = {}; F.gy = g.world.height(p.x, p.z) + 1.4; F.gy = F.floor_at(F.pos)[0] + up; F.under = F.floor_at(F.pos); var d: Vector3 = look - Vector3(p.x, F.gy + 1.62, p.z); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.pitch = atan2(d.y, Vector2(d.x, d.z).length()); F.ease = 1.0; F.cam_t = Transform3D(); g.world.update(1.0, p, 9999); g.hush()
	for i in 6: F.tf.tick = 0.0; await get_tree().process_frame
func ground(p: Vector3):      # wait until the ground here is really there
	for k in 400:
		g.world.update(1.0, p, 9999); await get_tree().process_frame
		if g.world.land.ready_near() and g.world.land.busy.is_empty() and k > 6: break
func _ready():
	if OS.get_environment("OUT") != "": out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out); seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://tour.json"; g.start(true, true); await w(1.0); F = g.foot; g.world.set_time(9.4, true); var T: Dictionary = g.world.towns.T; var ids: Array = Array(OS.get_environment("WHAT").split(" ")); var V: String = OS.get_environment("LOOK"); if V == "": V = "ewiopb"
	print("places ", T.keys().size(), " ", " ".join(T.keys().map(func(k): return "%s(%s%d%s)" % [k, T[k].kind, T[k].size, " rail" if T[k].rail else ""])))
	if String(ids[0]).begins_with("all"): var s := String(ids[0]).split(":"); ids = T.keys().slice(int(s[1]) if s.size() > 1 else 0, int(s[2]) if s.size() > 2 else 99)
	for id in ids:
		if not T.has(id) or Array(V.split("")).all(func(q): return FileAccess.file_exists("%s/lf_%s_%s.jpg" % [out, id, q])): continue      # an interrupted walk goes on where it stopped
		var t: Dictionary = T[id]; var b: Transform3D = t.base; var zs: float = t.zs; var c: float = (t.x0 + t.x1) * .5; await ground(b * Vector3(c, 0, zs)); var y := func(x: float, z: float, h: float) -> Vector3: var p: Vector3 = b * Vector3(x, 0, z); p.y = g.world.height(p.x, p.z) + h; return p
		for v in V:
			match v:
				"e": await go(b * Vector3(c - 6.0, 0, zs + 1.0), y.call(c + 24.0, zs, 1.0)); await shot(id + "_e")
				"w": await go(b * Vector3(c + 6.0, 0, zs - 1.0), y.call(c - 24.0, zs, 1.0)); await shot(id + "_w")
				"i": await go(b * Vector3(t.x0 - 10.0, 0, zs + 1.0), y.call(t.x0 + 20.0, zs, 1.0)); await shot(id + "_i")
				"o": await go(b * Vector3(t.x1 + 10.0, 0, zs + 1.0), y.call(t.x1 - 20.0, zs, 1.0)); await shot(id + "_o")
				"p": if t.rail: await go(b * Vector3(44, 0, 6.0), b * Vector3(0, 1.4, 6.0)); await shot(id + "_p")
				"b": if t.rail: await go(b * Vector3(28, 0, 30.0), b * Vector3(-4, 1.0, 10.0)); await shot(id + "_b")
				"l": if t.rail: await go(b * Vector3(0, 0, 15.0), y.call(0.0, zs, 1.0)); await shot(id + "_l")
				"y": var ys: Array = t.b.filter(func(q): return String(q.m).begins_with("house") and g.world.towns.stands(id, q)); for k in mini(2, ys.size()): var q: Dictionary = ys[(k * 3) % ys.size()]; await go(q.t * Vector3(7.5, 0, -14.0), q.t * Vector3(-1.0, .4, -5.0)); await shot("%s_y%d" % [id, k])
				"k": for q in t.b: if q.m in ["sawmill", "mine", "warehouse", "elevator", "barn"]: await go(b * Vector3(t.x0 - 12.0, 0, zs), q.t.origin + Vector3(0, 3, 0)); await shot(id + "_k"); break
				"n": await go(b * Vector3(t.x0 - 17.0, 0, zs + .5), b * Vector3(t.x0 - 8.0, 1.2, zs + 4.0)); await shot(id + "_n")
				"t": F.air = false; await go(b * Vector3(c, 0, zs + 1.0), y.call(c + 20.0, zs, 0.0)); g.world.sun.shadow_enabled = true; var cam := Camera3D.new(); add_child(cam); cam.fov = 60; cam.far = 3000.0; var q: Vector3 = b * Vector3(c, 0, zs + 62.0); cam.position = q + Vector3(0, 42, 0); cam.look_at(b * Vector3(c, 0, zs - 8.0)); cam.current = true; await shot(id + "_t"); cam.queue_free()
	print("DONE"); get_tree().quit()
