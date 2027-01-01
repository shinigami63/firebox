extends Node
# Photographs of the cottage, the bars, the pages of the man himself. WHAT = steps. LOOK=small keeps the screen as the phone has it
var g; var F; var n := 0; var q; var T
func f(k := 1): Engine.max_fps = 30; for i in k: await get_tree().process_frame
func shot(nm):
	RenderingServer.render_loop_enabled = true; await f(5); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/H/lf%02d.jpg" % n, .92); RenderingServer.render_loop_enabled = false
	print("shot ", n, " ", nm, "  act '", F.act, "'", " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
func go(a: Vector3, b: Vector3, k := 14):       # stand at a, look at b, both in the metres of the cottage
	var p: Vector3 = q.t * a; var look: Vector3 = q.t * b; F.pos = F._loc(p); F.air = false; F.climb = {}; F.gy = p.y + .5; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); var d: Vector3 = look - Vector3(p.x, F.gy + 1.62, p.z); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.pitch = atan2(d.y, Vector2(d.x, d.z).length()); F.ease = 1.0; F.cam_t = Transform3D(); g.world.update(1.0, p, 9999); g.hush(); await f(k)
func _ready():
	Engine.max_fps = 30; RenderingServer.render_loop_enabled = false; seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await f(1)
	g.st.path = "user://home.json"; g.start(true, true); await f(60); F = g.foot; g.world.set_time(9.2, true); var W: String = OS.get_environment("WHAT"); T = g.world.towns.town("millbrook")
	q = T.b.filter(func(z): return z.m == "cottage")[0]; await go(Vector3(0, 0, 7.5), Vector3(0, 2, 2)); await f(60); var H = g.home; var C: Dictionary = H.cot()
	for k in W.split(" "):
		if k.is_valid_float(): g.world.set_time(float(k), true); await f(20); continue
		match k:
			"all": C.up = H.UP.keys(); H.dress()
			"none": C.up = []; H.dress()
			"fire": C.fire = H.now() + 9.0; H.dress()
			"low": g.st.d.me.merge({food = .22, rest = .10, hp = .62, mood = .40, clean = .12}, true)
			"start": await go(Vector3(29, .5, 24), Vector3(0, 2.0, 0)); await shot("first minutes, from the platform")
			"front": await go(Vector3(5.5, 0, 11), Vector3(0, 1.9, 1)); await shot("front"); await go(Vector3(0, 0, 7.0), Vector3(0, 1.5, 2)); await shot("door"); await go(Vector3(-9, 0, -7), Vector3(0, 1.9, 0)); await shot("from behind")
			"door": await go(Vector3(.1, 0, 3.7), Vector3(-.1, 1.4, 0), 40); await shot("door open")
			"room": await go(Vector3(0, 0, 2.2), Vector3(-.6, 1.0, -2)); await shot("from the door"); await go(Vector3(-1.6, 0, 1.9), Vector3(1.8, .9, -2)); await shot("towards the stove"); await go(Vector3(1.3, 0, -1.3), Vector3(-2.6, .9, .9)); await shot("back to the washstand"); await go(Vector3(-1.5, 0, -1.9), Vector3(2.0, .9, 1.6)); await shot("from the bed")
			"close": await go(Vector3(.6, 0, -.6), Vector3(1.25, .7, -2.3)); await shot("stove"); await go(Vector3(-1.2, 0, -.6), Vector3(-2.6, .6, -1.6)); await shot("bed"); await go(Vector3(-1.5, 0, .3), Vector3(-3.0, 1.4, -.25)); await shot("trunk and photograph"); await go(Vector3(-1.6, 0, 1.3), Vector3(-2.9, .9, 1.7)); await shot("washstand"); await go(Vector3(1.9, 0, -1.0), Vector3(2.6, 1.1, -2.5)); await shot("dresser"); await go(Vector3(.9, 0, .2), Vector3(2.2, .7, .5)); await shot("table"); await go(Vector3(-.5, 0, -1.0), Vector3(-.6, .9, -2.5)); await shot("bench and pegs"); await go(Vector3(.9, 0, .9), Vector3(2.5, .6, 2.1)); await shot("corner")
			"house": var hs = T.b.filter(func(z): return z.m == "house0")[0]; g.st.d.houses["millbrook/%d" % int(hs.i)] = {comfort = 1, t = "millbrook"}; g.pages.house("millbrook", hs); await f(8); await shot("a bought house"); g.ui.close(); g.st.d.houses.clear()
			"lit": C.fire = H.now() + 5.0; H.dress(); await go(Vector3(.7, 0, -.9), Vector3(1.1, .75, -2.2)); await shot("stove lit"); await go(Vector3(-.9, 0, .6), Vector3(1.4, 1.0, -2.2)); await shot("stove lit from the room")
			"you": await go(Vector3(0, 0, 7.5), Vector3(0, 1.5, 2)); g.pages.notebook(); await f(8); await shot("notebook"); var sc = g.ui.root.find_children("*", "ScrollContainer", true, false)[0]; sc.scroll_vertical = 420; await f(4); await shot("notebook 2"); sc.scroll_vertical = 900; await f(4); await shot("notebook 3"); g.ui.close()
			"pages":
				await go(Vector3(-.6, 0, -.6), Vector3(1.25, .9, -2.3))
				for c in ["bed", "stove", "table", "larder", "trunk"]: C.fire = H.now() + 5.0; H.use(c); await f(8); await shot("page " + c); g.ui.close()
			"store": var s = T.b.filter(func(z): return z.m == "store")[0]; var q0 = q; q = s; await go(Vector3(0, 0, 2.5), Vector3(0, 1.4, -4)); g.pages.place("store"); g.hush(); await f(8); await shot("store"); var sc = g.ui.root.find_children("*", "ScrollContainer", true, false)[0]; sc.scroll_vertical = 560; await f(4); await shot("store 2"); g.ui.close(); q = q0
			"hotel": var s = T.b.filter(func(z): return z.m == "hotel")[0]; var q0 = q; q = s; await go(Vector3(1.2, 0, .35), Vector3(1.2, 1.45, -1.8)); g.pages.hotel("Grand Hotel"); await f(8); await shot("hotel"); g.ui.close(); q = q0
			"clerk": F.pos = Vector2(-6, 11.4); F.gy = F.floor_at(F.pos)[0]; F.yaw = PI; await f(8); F.talk("clerk"); await f(60); g.hush(); var sc = g.ui.root.find_children("*", "ScrollContainer", true, false)[0]; sc.scroll_vertical = 900; await f(6); await shot("bunk"); F.leave()
			"map": await go(Vector3(0, 0, 7.5), Vector3(0, 1.5, 2)); g.pages.map(); await f(8); await shot("map"); g.ui.root.get_children()[-1].z = .12; await f(4); await shot("map near"); g.ui.close()
			"job": g.accept(g.st.d.jobs[0]); await f(90); g.hush(); await go(Vector3(29, .5, 24), Vector3(0, 2.0, 0)); await shot("on foot with a job")
			"cab":
				if g.st.d.job == null: g.accept(g.st.d.jobs[0]); await f(90)
				g.board(); await f(150); g.hush(); await f(5); await shot("cab"); g.home.tin(); await f(8); await shot("lunch tin"); g.ui.close()
			"people": g.st.d.job.g = "people"; g.st.d.job.pax = {n = 40, seats = 56, third = 40, second = 0, first = 0, pay = 20}; g.st.d.job.stops = []; await f(20); await shot("cab with passengers")
	print("DONE"); get_tree().quit()
