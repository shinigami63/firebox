extends "res://test_see.gd"
# The player's own body in the real game. WHAT = steps, LOOK = which person. Every step saves pictures
var T: Dictionary; var b: Transform3D
func walk(dir: Vector2, secs: float, pics := 0, nm := ""):
	var t := 0.0; var k := 0; F.stick = dir
	while t < secs:
		await get_tree().process_frame; t += get_process_delta_time(); F.stick = dir
		if pics > 0 and t > secs * (k + .7) / pics and k < pics: k += 1; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/F/lf%02d.jpg" % n, .9); print("shot ", n, " ", nm); n += 1
	F.stick = Vector2.ZERO
func sheet(nm: String, every: int, count: int, w_ := 400, cb := Callable()):     # a strip out of the running game, the middle of the picture
	var out := Image.create(w_ * (count / 2), 1440, false, Image.FORMAT_RGB8)
	for i in count:
		for k in every: await get_tree().process_frame
		if cb.is_valid(): cb.call(i)
		await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); out.blit_rect(im, Rect2i((im.get_width() - w_) / 2, 0, w_, 720), Vector2i((i % (count / 2)) * w_, (i / (count / 2)) * 720))
	out.save_jpg("/tmp/F/lf%02d.jpg" % n, .88); print("shot ", n, " ", nm); n += 1
func bd(m: String) -> Dictionary: return T.b.filter(func(z): return z.m == m)[0]
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://body.json"; g.start(true, true); await w(1.5); F = g.foot; var who := OS.get_environment("LOOK").strip_edges(); if who != "": g.st.d.me.model = who
	g.world.set_time(9.2, true); T = g.world.towns.town("millbrook"); b = T.base; g.hush(); print("== ", who)
	for k in OS.get_environment("WHAT").split(" "):
		F.with = ""; F.riding = false; F.stick = Vector2.ZERO
		match k:
			"turned": pass
			"platform": F.pos = Vector2(4, 5.6); F.yaw = PI / 2 + .3; F.pitch = -.08; F.cam_t = Transform3D(); await w(1.0); await shot("platform standing"); await walk(Vector2(0, -.7), 2.4, 2, "platform walking"); await walk(Vector2(0, -1.0), 2.0, 2, "platform running"); F.next_view(); await w(.8); await shot("close"); F.next_view(); await w(.8); await shot("own eyes"); F.next_view(); await w(.5)
			"street": await go(b * Vector3(-30, 0, T.zs), b * Vector3(20, 1, T.zs), 1.5); await shot("street"); await walk(Vector2(0, -.75), 3.0, 2, "street walking"); await walk(Vector2(.7, -.7), 2.0, 2, "street turning"); await walk(Vector2(0, 1.0), 2.0, 2, "towards the camera")
			"hall":
				for q in [[Vector2(-7.0, 10.4), 0.0], [Vector2(-5.0, 11.6), PI], [Vector2(-12.2, 10.6), PI], [Vector2(.4, 10.6), PI]]:
					F.pos = q[0]; F.gy = F.floor_at(F.pos)[0]; F.yaw = q[1]; F.pitch = -.08; F.cam_t = Transform3D(); await w(.8); await shot("station room at %s dist %.2f" % [q[0], F.dist])
			"talk":
				for q in [["clerk", Vector2(-6.0, 11.9)], ["master", Vector2(-12.4, 11.9)], ["amos", Vector2(-11.0, 4.4)], ["mech", null]]:
					var p = q[1]; if p == null: p = Vector2(F.folk.mech.position.x + .4, F.folk.mech.position.z + 1.9)
					F.pos = p; F.gy = F.floor_at(F.pos)[0]; F.yaw = PI if q[0] != "amos" else PI; F.cam_t = Transform3D(); await w(.5); F.talk(q[0]); await w(2.8); await shot("talk " + q[0]); F.leave(); await w(.8)
			"saloon":
				var q := bd("saloon"); g.world.set_time(12.5, true); await go(q.t * Vector3(0, 0, 4.0), q.t * Vector3(-.5, 1.3, -3.0), 1.5); await shot("saloon dist %.2f" % F.dist); await go(q.t * Vector3(-1.0, 0, -1.0), q.t * Vector3(-4.0, 1.3, -1.5), .8); await shot("at the bar dist %.2f" % F.dist); g.pages.place("saloon"); await w(1.0); F.have("eat", 14.0); F.me.soft = false; await w(2.2); await shot("meal"); await w(1.3); await shot("meal"); g.ui.close(); await w(1.0); await shot("meal, free"); await sheet("meal strip", 5, 16); F.me.cut(); F.have("drink", 8.0); await w(1.5); await shot("drink at the table"); F.me.cut()
			"hotel": var q := bd("hotel"); g.world.set_time(12.5, true); await go(q.t * Vector3(0, 0, 3.4), q.t * Vector3(.8, 1.3, -2.0), 1.5); await shot("hotel dist %.2f" % F.dist); F.have("eat", 9.0); await w(3.0); await shot("hotel meal"); F.me.cut()
			"porch": var q := bd("saloon"); await go(q.t * Vector3(0, 0, 11.5), q.t * Vector3(0, 1.2, 0), 1.0); await shot("porch"); await walk(Vector2(0, -.7), 4.2, 4, "in at the door")
			"horse":
				g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0, x = 0.0, z = 0.0, yaw = 0.0}; await go(b * Vector3(-36, 0, T.zs + 1.0), b * Vector3(20, 1, T.zs + 1.0), .5); var hp: Vector3 = b * Vector3(-33.4, 0, T.zs + .4); g.st.d.horse.x = hp.x; g.st.d.horse.z = hp.z; g.st.d.horse.yaw = b.basis.get_euler().y + PI / 2; F._horse(); await go(hp + F.horse.global_basis.x * 1.15 - F.horse.global_basis.z * .6, hp - F.horse.global_basis.z, .6); await shot("beside the horse"); g.set_process(true); F.act_id = "horse"; F.do_act(); F.pitch = -.12; var cc := Camera3D.new(); add_child(cc); cc.fov = 36; cc.far = 3000; cc.global_position = F.horse.global_transform * Vector3(4.6, 1.5, .6); cc.look_at(F.horse.global_transform * Vector3(0, 1.3, -.9)); cc.current = true; await sheet("mount", 3, 16)
				cc.reparent(F.horse); cc.position = Vector3(5.6, 1.5, -.2); cc.look_at(F.horse.global_transform * Vector3(0, 1.3, -.8))
				for v in [-.4, -.62, -1.0]:
					F.yaw = F.hy; var s0 := Time.get_ticks_msec(); var tt := 0.0; while tt < 2.0: await get_tree().process_frame; tt += get_process_delta_time(); F.stick = Vector2(0, v)
					await sheet("ride %.2f speed %.1f" % [v, F.hs], 1, 16, 400, func(_i): F.stick = Vector2(0, v))
				cc.current = false; g.cam.make_current(); F.stick = Vector2(0, -.6); await w(.3); await shot("riding behind"); F.next_view(); await w(.6); await shot("riding close"); g.st.d.fview = 0; F.stick = Vector2.ZERO; await w(2.0); cc.reparent(self); cc.current = true; F.act_id = "horse"; F.do_act(); cc.global_position = F.horse.global_transform * Vector3(-4.2, 1.5, 2.6); cc.look_at(F.horse.global_transform * Vector3(0, 1.1, -.9)); await sheet("dismount", 3, 16); cc.queue_free(); g.cam.make_current(); await w(.5); await shot("off the horse")
			"cab":
				g.accept(g.st.d.jobs[0]); await w(2.5); F.board(); await w(3.0); g.ui.close(); g.hush(); for v in [2, 3]: g.view = v; g.orbit = Vector2(1.3, .10); g.dist = 9.5; await w(1.0); await shot("view %d" % v)
				var cc := Camera3D.new(); add_child(cc); cc.fov = 34; var t: Transform3D = g.tr.loco_tf(); cc.global_position = t * Vector3(-3.2, 3.2, 5.0); cc.look_at(t * Vector3(-3.5, 2.7, .6)); cc.current = true; g.view = 2; await w(.5); await shot("at the throttle"); g._press("shovel"); await sheet("shovel", 2, 16); cc.global_position = t * Vector3(-7.4, 3.6, 1.6); cc.look_at(t * Vector3(-3.0, 2.6, .3)); await w(.6); await shot("from behind"); g.tr.shovel_t = 0.0; g.tr.steam.fresh = 0.0; g._press("shovel"); await sheet("shovel from behind", 2, 16); cc.queue_free(); g.cam.make_current(); g.view = 0; await w(.6); await shot("cab")
			"page":
				var cl := CanvasLayer.new(); cl.layer = 20; add_child(cl); var bg := ColorRect.new(); bg.color = Color(.10, .09, .08); bg.size = Vector2(1600, 720); cl.add_child(bg); var i := 0
				for m in ["", "nora", "samuel"]: var c = F.Myself.portrait(Vector2i(420, 640), m); c.position = Vector2(60 + i * 500, 40); cl.add_child(c); c.turn = .4 + i * 1.2; i += 1
				await w(1.0); await shot("portraits"); cl.queue_free(); await w(.3)
			"climb": await go(b * Vector3(36, 0, .6), b * Vector3(36, 0, 6), .8); await shot("below the platform"); F.stick = Vector2(0, -.7); await sheet("climbing the platform", 2, 16, 400, func(_i): F.stick = Vector2(0, -.7)); F.stick = Vector2.ZERO
	print("DONE"); get_tree().quit()
