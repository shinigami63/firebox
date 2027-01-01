extends Node
var g; var F; var n := 0
func w(s): await get_tree().create_timer(s).timeout
func shot(nm): 
	for k in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/A/lf%02d.jpg" % n, .9); print("shot ", n, " ", nm); n += 1
func go(p: Vector3, look: Vector3, t := .6):
	F.pos = F._loc(p); F.air = false; F.climb = {}; F.gy = g.world.height(p.x, p.z) + 1.4; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); var d: Vector3 = look - Vector3(p.x, F.gy + 1.62, p.z); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.pitch = atan2(d.y, Vector2(d.x, d.z).length()); F.ease = 1.0; F.cam_t = Transform3D(); g.world.update(1.0, p, 9999); g.hush()
	for i in 12: F.tf.tick = 0.0; await get_tree().process_frame
	await w(t); g.hush()
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://see.json"; g.start(true, true); await w(1.5); F = g.foot; g.st.d.fview = 2; g.world.set_time(8.2, true); var W: String = OS.get_environment("WHAT"); var T: Dictionary = g.world.towns.town("millbrook"); var b: Transform3D = T.base
	for k in W.split(" "):
		match k:
			"gat": var G: Dictionary = g.world.towns.town("gat"); await go(G.base * Vector3(26, 0, 26), G.base * Vector3(-6, 1, 8), 3.0); await shot("gat"); await go(G.base * Vector3(-24, 0, 30), G.base * Vector3(10, 1, 62), 2.0); await shot("gat town")
			"sign": await go(b * Vector3(34, 0, 5), b * Vector3(29, 2.4, 7)); await shot("sign"); await go(b * Vector3(52, 0, 3.4), b * Vector3(28, 1.9, 6)); await shot("sign far")
			"cart": for q in g.world.towns.live["millbrook"].nodes: if is_instance_valid(q) and q.has_meta("k") : await go(q.position + q.basis.z * 3.6 + q.basis.x * 1.0, q.position + Vector3(0, .7, 0)); await shot(q.get_meta("k"))
			"porch": for q in T.b: if q.m == "hotel" or q.m == "saloon": await go(q.t * Vector3(0, 0, 7.4), q.t * Vector3(0, .6, 24), 2.5); await shot("porch " + q.m)
			"kid":
				F.pos = Vector2(4, T.zs); for i in 60: F.tf.tick = 0.0; await get_tree().process_frame
				var m := 0
				for id in F.tf.nodes: if g.st.life.D.p[id].j == "child" and m < 4: m += 1; var f = F.tf.nodes[id]; await go(f.position + f.global_basis.z * 2.2, f.position + Vector3(0, .9, 0), .3); await shot("kid %s" % g.st.life.age(g.st.life.D.p[id])); F.with = id; F.ease = 0.0; g.pages.meet(id); await w(1.6); await shot("kid talk"); F.leave(); g.hush()
			"swing":
				for q in T.b.filter(func(z): return z.m == "saloon"):
					await go(q.t * Vector3(0, 0, 10.6), q.t * Vector3(0, 1.4, 5.0), .4); await shot("front"); await go(q.t * Vector3(0, 0, 7.0), q.t * Vector3(0, 1.4, 5.0), .2); await shot("closed")
					for z in [6.35, 6.0, 5.5]: 
						F.pos = F._loc(q.t * Vector3(0, 0, z)); F.pitch = -.35; for i in 5: F.pos = F._loc(q.t * Vector3(0, 0, z)); await get_tree().process_frame
						await shot("push %.2f" % g.world.towns.swings.filter(func(e): return e[0] == q)[0][3])
					await go(q.t * Vector3(3.2, 0, -1.0), q.t * Vector3(5.2, 2.2, 0), .3); await shot("picture"); break
			"bar":
				var q = T.b.filter(func(z): return z.m == "saloon" and z.i == g.foot.tf._b(T, ["saloon"], hash("millbrook")).i)[0]
				for hh in [8.3, 12.5, 20.0]:
					g.world.set_time(hh, true); F.tf.clear(); await go(q.t * Vector3(0, 0, 5.0), q.t * Vector3(.6, 1.2, -2.0), .1); for i in 70: F.tf.tick = 0.0; await get_tree().process_frame
					await shot("bar %s nodes %d seats %d tune '%s' piano %s" % [hh, F.tf.nodes.size(), F.tf.seat.size(), F.tf.tune, F.tf.pi_id]); await go(q.t * Vector3(2.1, 0, -2.9), q.t * Vector3(4.2, 1.2, -4.6), .2); await shot("piano"); await go(q.t * Vector3(-.4, 0, .8), q.t * Vector3(-3.0, 1.1, -2.8), .2); await shot("at the bar")
			"stab":
				for q in T.b: if q.m == "stable": await go(q.t * Vector3(0, 0, 6.0), q.t * Vector3(3.4, 1.4, 1.6), .8); await shot("stable"); await go(q.t * Vector3(0, 0, .5), q.t * Vector3(-3.4, 1.4, -1.8), .5); await shot("stall")
			"road": await go(b * Vector3(-46, 0, T.zs + 4), b * Vector3(-30, 0, T.zs - 1)); await shot("road 1"); await go(b * Vector3(30, 0, T.zs - 3), b * Vector3(10, 0, T.zs + 2)); await shot("road 2")
			"hitch": for q in T.b: if q.m in ["saloon", "store"]: await go(q.t * Vector3(0, 0, 13.5), q.t * Vector3(2.8, .4, 9.8)); await shot("hitch")
			"pine":
				var G: Dictionary = g.world.towns.town("pinegate"); g.world.set_time(9.8, true)
				for q in [[6, 40, 0, 62], [-14, 56, 10, 64], [14, 50, -10, 66], [0, 30, 0, 60], [-60, 40, -80, 70]]: await go(G.base * Vector3(q[0], 0, q[1]), G.base * Vector3(q[2], .6, q[3]), 1.0); await shot("pine")
				var mb: Transform3D = g.world._level(g.world.at_track(g.world.info.stations.filter(func(z): return z.id == "pinegate")[0].s + 20.0, Vector3(0, 0, -34.0))); await go(mb * Vector3(20, 0, 14), mb * Vector3(0, 2, 0), 1.0); await shot("mill 1"); await go(mb * Vector3(-22, 0, -14), mb * Vector3(0, 2, 0), 1.0); await shot("mill 2")
			"wood":
				g.world.set_time(8.2, true); for ss in [g.world.off + 2700.0, g.world.off + 3400.0]: var t: Transform3D = g.world.at_track(ss); await go(t * Vector3(0, 0, 14), t * Vector3(6, 1, 34), 1.0); await shot("wood"); await go(t * Vector3(0, 0, 22), t * Vector3(30, 1, 26), 1.0); await shot("wood")
				g.world.set_time(14.0, true); var t2: Transform3D = g.world.at_track(g.world.off + 2700.0); await go(t2 * Vector3(0, 0, 22), t2 * Vector3(30, 1, 26), 1.0); await shot("wood noon")
			"walkers": for f in F.tf.walkers.slice(0, 2): await go(f.position + Vector3(3, 0, 1), f.position + Vector3(0, 1, 0), .2); await shot("walker")
	print("DONE"); get_tree().quit()
