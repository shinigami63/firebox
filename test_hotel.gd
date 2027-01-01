extends Node
# Photographs of the hotel, inside and out. WHAT = steps, LOOK = which place. Draws only the frames it saves.
var g; var F; var n := 0; var q; var T
func f(k := 1): Engine.max_fps = 30; for i in k: await get_tree().process_frame
func shot(nm):
	RenderingServer.render_loop_enabled = true; await f(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/A/lf%02d.jpg" % n, .92); RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	print("shot ", n, " ", nm, "  act '", F.act, "'  people ", F.tf.nodes.size(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
func go(a: Vector3, b: Vector3, k := 14):       # stand at a, look at b, both in the hotel's own metres
	var p: Vector3 = q.t * a; var look: Vector3 = q.t * b; F.pos = F._loc(p); F.air = false; F.climb = {}; F.gy = p.y + .5; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); var d: Vector3 = look - Vector3(p.x, F.gy + 1.62, p.z); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.pitch = atan2(d.y, Vector2(d.x, d.z).length()); F.ease = 1.0; F.cam_t = Transform3D(); g.world.update(1.0, p, 9999); g.hush(); await f(k)
func hour(h: float):
	g.world.set_time(h, true); F.tf.clear(); F.tf.bed.clear(); await go(Vector3(0, .45, 3.5), Vector3(0, 1.5, 0)); for i in 240: F.tf.tick = 0.0; await f(1); if i % 12 == 0: OS.delay_msec(25)
	print("hour ", h, " ", F.tf.nodes.keys().map(func(id): var P = g.st.life.D.p[id]; return "%s(%s %s)" % [P.f, F.tf.nodes[id].who, F.tf.nodes[id].pose]))
func _ready():
	Engine.max_fps = 30; RenderingServer.render_loop_enabled = false; seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await f(1)
	g.st.path = "user://hotel.json"; g.start(true, true); await f(60); F = g.foot; g.world.set_time(8.2, true); var W: String = OS.get_environment("WHAT"); var tn: String = OS.get_environment("LOOK"); T = g.world.towns.town("millbrook" if tn == "" else tn)
	q = T.b.filter(func(z): return z.m == "hotel" and z.x < 0)[0]; await go(Vector3(0, .45, 9.5), Vector3(0, 2, 5)); await f(60)
	for k in W.split(" "):
		if k.is_valid_float(): await hour(float(k)); continue
		match k:
			"front": await go(Vector3(3.5, 0, 17), Vector3(0, 3.6, 5)); await shot("front"); await go(Vector3(0, 0, 9.6), Vector3(0, 1.7, 5)); await shot("door shut")
			"door":
				await go(Vector3(0, 0, 7.6), Vector3(0, 1.6, 0), 2); await shot("before the door"); await go(Vector3(0, 0, 6.5), Vector3(0, 1.6, 0), 4); await shot("opening"); await f(30); await shot("open")
				await go(Vector3(0, 0, 3.3), Vector3(0, 1.6, 6), 4); await shot("from inside"); await f(60); await shot("shut again")
			"room": await go(Vector3(0, 0, 4.6), Vector3(.6, 1.3, -2)); await shot("from the door"); await go(Vector3(5.6, 0, 4.6), Vector3(-2, 1.0, -.6)); await shot("from the front right"); await go(Vector3(-1.6, 0, 4.9), Vector3(4.2, .9, -1.8)); await shot("the fire"); await go(Vector3(-5.6, 0, -.6), Vector3(2, .9, 4.0)); await shot("from the back left"); await go(Vector3(1.6, 0, .2), Vector3(-4.6, .9, 2.6)); await shot("dining"); await go(Vector3(-1.0, 0, 1.0), Vector3(-3.6, 2.0, -1.8)); await shot("stairs")
			"up": await go(Vector3(-.9, 0, -1.6), Vector3(-4.4, 3.6, -1.85)); await shot("up the stairs"); await go(Vector3(-3.95, 0, -.7), Vector3(-4.6, 4.3, -2.0)); await shot("under the opening")
			"desk": await go(Vector3(1.2, 0, .35), Vector3(1.2, 1.45, -1.8)); await shot("desk"); await go(Vector3(2.2, 0, -.1), Vector3(.8, 1.0, -1.0)); await shot("on the desk")
			"coat": await go(Vector3(3.2, 0, 3.9), Vector3(1.6, 1.2, 5.1)); await shot("coats"); await go(Vector3(3.4, 0, 2.6), Vector3(5.9, .9, 3.9)); await shot("writing table")
			"fire": await go(Vector3(3.5, 0, .72), Vector3(4.3, .8, -2)); await shot("fireplace")
			"board": await go(Vector3(-4.0, 0, 2.3), Vector3(-6.1, .9, 2.4)); await shot("sideboard"); await go(Vector3(-3.85, 0, 2.3), Vector3(-2.75, .7, 3.8)); await shot("table")
			"in": await go(Vector3(5.0, 0, 7.6), Vector3(4.2, 1.3, 0)); await shot("in at a window"); await go(Vector3(-3.0, 0, 7.4), Vector3(-3.6, 1.0, 1)); await shot("in at the other"); await go(Vector3(3.0, 0, 3.4), Vector3(3.1, 1.6, 9)); await shot("out of a window")
			"folk":
				var m := 0
				for id in F.tf.nodes: 
					var a: Folk = F.tf.nodes[id]; var l: Vector3 = q.t.affine_inverse() * a.position; if absf(l.x) > 6.3 or l.z > 5.4 or l.z < -2.4 or not a.sit or m > 3: continue
					m += 1; var y: float = a.rotation.y - q.t.basis.get_euler().y; var best := Vector3.INF
					for k2 in 40: var ang: float = y + (1 if k2 % 2 else -1) * (.5 + (k2 / 8) * .22); var w: Vector3 = l + Vector3(sin(ang), 0, cos(ang)) * (1.35 + (k2 % 8) * .14); if not g.world.towns.feel(q.t * w)[1]: best = w; break
					if best == Vector3.INF: continue
					await go(best, l + Vector3(0, .62, 0)); await shot("%s %s" % [a.who, a.pose])
			"page": await go(Vector3(1.2, 0, .3), Vector3(1.2, 1.45, -1.8)); F._near(); print("act ", F.act, " ", F.act_id); F.do_act(); await f(50); await shot("page"); g.pages.shut(); await f(4)
			"talk": for id in F.tf.nodes: if F.tf.nodes[id].sit and id in F.tf.bed: F.with = id; F.ease = 0.0; g.pages.meet(id); await f(70); await shot("talking"); F.leave(); g.hush(); await f(40); await shot("after the talk"); break
	print("DONE"); RenderingServer.render_loop_enabled = true; get_tree().quit()
