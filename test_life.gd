extends Node
# Walks through a morning in town the way a player would, and photographs it.
var g
var n := 0
func shot(nm := "") -> void:
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/E/lf%02d.jpg" % n, .9); print("shot ", n, " ", nm, " pos ", g.foot.pos, " act '", g.foot.act, "' folk ", g.foot.tf.nodes.size(), "+", g.foot.tf.walkers.size(), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
func goto_(w: Vector3, yaw := 0.0) -> void:       # stand somewhere (world point), facing a world direction
	g.foot.pos = g.foot._loc(w); g.foot.gy = g.foot.floor_at(g.foot.pos)[0]; g.foot._try(g.foot.pos); g.foot.yaw = yaw - g.foot.base.basis.get_euler().y; g.foot.pitch = 0.0; g.foot.ease = 1.0; g.foot.cam_t = Transform3D(); g.world.update(1.0, w, 9999)
	for k in 14: g.foot.tf.tick = 0.0; await get_tree().process_frame
func into(t: String, m: String, l: Vector3, back := false) -> void:
	for q in g.world.towns.town(t).b: if q.m == m: await goto_(q.t * l, q.t.basis.get_euler().y + (PI if back else 0.0)); g.foot.pos = g.foot._loc(q.t * l); return
	print("no ", m)
func _ready():
	DirAccess.remove_absolute("user://save.json"); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; seed(int(OS.get_environment("SEED"))); g.start(true, true); await get_tree().create_timer(3.0).timeout; print("route ", g.world.route, " at ", g.st.d.at, " saying ", g.saying)
	var W: String = OS.get_environment("WHAT"); if W == "": W = "start street saloon talk store stable ride shed map"
	g.world.set_time(10.0, true)
	for w in W.split(" "):
		match w:
			"sit":
				g.world.set_time(20.0, true); await into("millbrook", "saloon", Vector3(-.4, 0, 1.6)); g.foot.yaw -= .9; for i in 30: g.foot.tf.tick = 0.0; await get_tree().process_frame
				await shot("sit"); g.world.set_time(11.0, true); await into("millbrook", "hotel", Vector3(-4.3, 0, 10.6)); await shot("porch")
			"look": for q in OS.get_environment("LOOK").split(";"): var a := q.split(","); var T: Dictionary = g.world.towns.town(a[0]); await goto_(T.base * Vector3(float(a[1]), 0, float(a[2])), T.base.basis.get_euler().y + float(a[3])); await shot(q)
			"start": await shot("platform")
			"street": var T: Dictionary = g.world.towns.town("millbrook"); await goto_(T.base * Vector3(-52, 0, T.zs), T.base.basis.get_euler().y - PI / 2); await shot("street")
			"eve": g.world.set_time(19.0, true); var T: Dictionary = g.world.towns.town("millbrook"); await goto_(T.base * Vector3(30, 0, T.zs), T.base.basis.get_euler().y + PI / 2); await shot("evening")
			"saloon": g.world.set_time(19.5, true); await into("millbrook", "saloon", Vector3(0, 0, 3.6)); await shot("saloon"); g.pages.place("saloon"); await shot("bar"); g.foot.leave(); g.ui.close(); g.world.set_time(10.0, true)
			"talk":
				await into("millbrook", "store", Vector3(0, 0, 1.0)); for i in 20: g.foot.tf.tick = 0.0; await get_tree().process_frame
				for id in g.foot.tf.nodes: print("  person ", g.st.life.full(g.st.life.D.p[id]), " ", g.st.life.D.p[id].j, " ", g.foot.tf.nodes[id].position)
				var best := ""; for id in g.foot.tf.nodes: best = id; break
				if best != "": var f = g.foot.tf.nodes[best]; await goto_(f.position + f.global_basis.z * 1.9, f.rotation.y); g.foot.with = best; g.foot.ease = 0.0; g.pages.meet(best); await get_tree().create_timer(2.0).timeout; await shot("talk"); g.pages.talk("mind"); await get_tree().create_timer(1.0).timeout; await shot("mind"); g.foot.leave()
			"store": await into("millbrook", "store", Vector3(0, 0, 2.6)); await shot("store"); g.pages.place("store"); await shot("shop"); g.st.d.cash = 400.0; g.pages.pay(6, "x"); g.pages.put("stakes", 20); g.ui.close()
			"stable": await into("millbrook", "stable", Vector3(0, 0, 6.0)); await shot("stable"); g.pages.stable(); await shot("horses"); g.foot.leave(); g.ui.close(); g.st.d.cash = 400.0; g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0}; g.pages._bring()
			"ride":
				await into("millbrook", "stable", Vector3(0, 0, 9.0)); g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0}; g.pages._bring(); var h = g.foot.horse; await goto_(h.position + h.global_basis.x * 2.0, h.rotation.y + PI / 2); await shot("horse"); g.foot.mount(); g.foot.hy = g.foot.hy + PI; g.foot.yaw = g.foot.hy
				for i in 60: g.foot.stick = Vector2(0, -1); await get_tree().process_frame
				await shot("ride"); g.foot.stick = Vector2.ZERO; g.foot.hs = 0; g.foot.dismount()
			"shed": await into("millbrook", "shed", Vector3(2.4, 0, 10.6)); await shot("shed"); g.pages.shed(); await shot("rosalind"); g.ui.close()
			"map":
				g.pages.put("stakes", 30); g.st.d.own = true; g.st.d.cash = 20000.0; g.pages.map(); await shot("map"); var m = g.ui.root.get_children()[-1]; var v: Vector3 = g.world.towns.T["fern"].mid; var a: Vector3 = g.world.towns.T["highcrag"].base.origin
				for i in 6: g.st.d.stakes.append([lerpf(a.x, v.x, (i + 1) / 6.0) + sin(i * 1.7) * 300.0, lerpf(a.z, v.z, (i + 1) / 6.0) + 200.0])
				g.st.d.stakes[-1] = [v.x + 60, v.z + 60]; m.ask(); print(m.plan.get("why"), " total ", m.plan.get("total"), " L ", m.plan.get("L"), " spots ", m.plan.get("spots", []).size(), " cost ", m.plan.get("cost"), " days ", m.plan.get("days")); m.c = Vector2(-3000, -3300); m.z = .07; await shot("plan"); g.ui.close()
			"night": g.world.set_time(21.5, true); var T: Dictionary = g.world.towns.town("millbrook"); await goto_(T.base * Vector3(30, 0, T.zs), T.base.basis.get_euler().y + PI / 2); await shot("night"); g.world.set_time(10.0, true)
			"build":
				g.st.d.own = true; g.st.d.cash = 90000.0; g.pages.put("stakes", 30); var v: Vector3 = g.world.towns.T[OS.get_environment("TO")].mid; var a: Vector3 = g.world.towns.T["millbrook"].base.origin
				for i in 5: g.st.d.stakes.append([lerpf(a.x, v.x, (i + 1) / 5.0) + [0, 250, 300, 100, 60][i], lerpf(a.z, v.z, (i + 1) / 5.0)])
				g.pages.map(); await shot("m"); var m = g.ui.root.get_children()[-1]; m.ask(); var pl: Dictionary = m.plan; print("PLAN ok ", pl.ok, " ", pl.why, " total ", pl.total, " L ", pl.L, " grade ", pl.grade, " R ", pl.radius, " tun ", pl.tun, " brg ", pl.brg, " cost ", pl.cost, " dir ", pl.dir, " days ", pl.days); m.c = Vector2((a.x + v.x) / 2, (a.z + v.z) / 2); m.z = .1; await shot("plan"); m.build(); g.ui.close()
				g.st.d.building.ready = int(g.st.d.day) + 1; await g.pages.sleep(.9); await get_tree().create_timer(2.0).timeout; print("lines ", g.st.d.lines.size(), " routes ", g.world.routes.keys(), " reach ", g.world.reach("millbrook").map(func(q): return q.id + "/" + q.route)); print("cash ", g.st.d.cash)
				var id: String = g.st.d.lines[0].id; for s in [300.0, 1500.0, pl.L - 160.0]: var f: Transform3D = g.world.land.frame(id, s); g.world.set_time(10.0, true); await goto_(f.origin + Vector3(0, 0, 0) - f.basis.x * 24.0 + f.basis.z * 9.0, atan2(-f.basis.x.x, -f.basis.x.z)); g.foot.gy = maxf(g.foot.gy, f.origin.y) + 4.0; g.foot.cam_t = Transform3D(); await shot("line at %d" % int(s))
				var j: Dictionary = g.st._job("goods", g.world.reach("millbrook").filter(func(q): return q.id == "millbrook")[0], g.world.reach("millbrook").filter(func(q): return q.id == OS.get_environment("TO"))[0], RandomNumberGenerator.new()); print(j); g.accept(j); await get_tree().create_timer(3.0).timeout; g.board(); await get_tree().create_timer(3.0).timeout; g.view = 2; await shot("train ready"); var tt: Array = g.world.info.tunnels[-1]; print("tunnels ", g.world.info.tunnels, " bridges ", g.world.info.bridges)
				for q in [[tt[0] - 40.0, 2], [(tt[0] + tt[1]) / 2, 0], [tt[1] + 30.0, 2], [g.world.info.bridges[-1][0] + 20.0, 2]]:
					var of: float = q[0] - g.tr.s_front()
					for vv in g.tr.con.veh: vv.s += of
					g.view = q[1]; g.orbit = Vector2(2.4, .25); g.world.update(1.0, g.tr.loco_tf().origin, 9999); await get_tree().create_timer(1.0).timeout; await shot("at %d" % int(q[0]))
				var br: Array = g.world.land.lines[id].bridges; var bb: Array = br[-1]
				for s in range(int(bb[0]) - 48, int(bb[1]) + 60, 12): var hf: Transform3D = g.world.land.frame(id, s); print("HH ", s, " rail ", snappedf(hf.origin.y, .1), " land ", snappedf(g.world.land.height(hf.origin.x, hf.origin.z), .1), " wh ", snappedf(g.world.height(hf.origin.x, hf.origin.z), .1), " side ", snappedf(g.world.height(hf.origin.x + hf.basis.z.x * 60, hf.origin.z + hf.basis.z.z * 60), .1))
				for sd in [[60.0, 0.3], [-30.0, 0.9]]:
					var bf: Transform3D = g.world.land.frame(id, lerpf(bb[0], bb[1], sd[1])); var cp: Vector3 = bf.origin + bf.basis.z * sd[0] - bf.basis.x * 40.0; cp.y = maxf(g.world.height(cp.x, cp.z) + 3.0, bf.origin.y - 14.0)
					g.world.update(1.0, cp, 9999); var c := Camera3D.new(); add_child(c); c.far = 4000; c.global_position = cp; c.look_at(bf.origin - Vector3(0, 5, 0)); c.current = true; g.hud.visible = false; await get_tree().create_timer(.5).timeout; c.current = true; await shot("side"); c.queue_free()
				var tn0: Array = g.world.land.lines[id].tunnels[0]; var tm: Transform3D = g.world.land.frame(id, tn0[0] + 30.0); var c2 := Camera3D.new(); add_child(c2); c2.global_position = tm.origin + Vector3(0, 2.4, 0); c2.look_at(tm.origin + tm.basis.x * 40 + Vector3(0, 2.4, 0)); g.world.update(1.0, tm.origin, 9999); c2.current = true; await get_tree().create_timer(.5).timeout; c2.current = true; await shot("tun")
				print("route ", g.world.route, " s ", g.tr.s_front(), " next ", g.next_station())
			"works":
				var at := "cen"; g.st.d.cash = 30000.0; g.st.d.own = true; await into(at, "shed", Vector3(2.4, 0, 10.6)); await shot("works"); g.pages.want.k = 0; g.pages.works(); await shot("order"); g.pages.want = {k = 2, press = 1, tend = 1, steam = 0, liv = 2, nm = 3}
				g.pages.works(); g.st.d.order = {eng = "ten", press = 1, tend = 1, steam = 0, liv = 3, name = "Evening Star", ready = 1, at = at, due = 100.0}; g.pages.works(); await shot("ready"); g.pages._collect(); await get_tree().create_timer(3.0).timeout; print("ENG ", g.st.d.eng, " ", g.st.d.at, " ", g.st.d.fleet, " wheel ", g.tr.steam.wheel); await shot("out")
				for k in ["ten", "deca", "loco"]:
					g.st.d.eng = k; g.st.apply(g.tr.steam); g.tr.livery = g.LIVERY[{"ten": 3, "deca": 1, "loco": 2}[k]]; g._stand(); await get_tree().process_frame
					var lt: Transform3D = g.tr.loco_tf(); var c := Camera3D.new(); add_child(c); c.fov = 42; c.global_position = lt * Vector3(9.0, 2.3, -9.5); c.look_at(lt * Vector3(-.5, 2.1, 0)); c.current = true; g.hud.visible = false; await get_tree().create_timer(.6).timeout; c.current = true; await shot(k); c.queue_free()
			"who": g.to_title(false); g.ui.who(true); await shot("who")
			"own":
				g.pages.put("stakes", 30); g.st.d.own = true; g.st.d.cash = 20000.0; g.pages.map(); var m = g.ui.root.get_children()[-1]; var v: Vector3 = g.world.towns.T["fern"].mid; var a: Vector3 = g.world.towns.T["highcrag"].base.origin
				for i in 6: g.st.d.stakes.append([lerpf(a.x, v.x, (i + 1) / 6.0) + sin(i * 1.7) * 300.0, lerpf(a.z, v.z, (i + 1) / 6.0) + 200.0])
				g.st.d.stakes[-1] = [v.x + 60, v.z + 60]; m.ask(); await shot("a")
				for k in [260, 700, 1200]: m.find_children("*", "ScrollContainer", true, false)[0].scroll_vertical = k; await shot("s%d" % k)
				g.ui.close()
			"fish": g.pages.fish(); await shot("fish"); g.ui.close()
			"pause": g.ui.pause(); await shot("pause"); g.ui.credits(); await shot("credits"); g.ui.close()
			"family": g.st.d.me.sp = g.st.life.D.p.keys()[3]; g.pages.notebook("family"); await shot("family"); g.pages.notebook("people"); await shot("people"); g.pages.notebook("accounts"); await shot("accounts"); g.ui.close()
			"note": g.pages.notebook(); await shot("note"); g.pages.notebook("news"); await shot("news"); g.ui.close()
	print("DONE"); get_tree().quit()
