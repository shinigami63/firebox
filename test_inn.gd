extends Node
# Walks into the hotels of several towns like a player: through the door, round the room to the desk, out again. Then watches who is there all day.
var g; var F; var bad := 0
func f(k := 1): for i in k: await get_tree().process_frame
func say(n: String, ok: bool): print("OK   " if ok else "BAD  ", n); bad += 0 if ok else 1
func walk(q: Dictionary, to: Vector2, secs := 7.0) -> bool:       # hold the stick towards a point in the hotel's own metres
	var t := 0.0; var goal: Vector2 = F._loc(q.t * Vector3(to.x, 0, to.y))
	while t < secs:
		var d: Vector2 = goal - F.pos; if d.length() < .12: F.stick = Vector2.ZERO; return true
		F.yaw = atan2(-d.x, -d.y); F.stick = Vector2(0, -.6); await f(1); t += get_process_delta_time()
	F.stick = Vector2.ZERO; return false
func at(q: Dictionary) -> Vector3: return q.t.affine_inverse() * Vector3(F.wp().x, F.gy, F.wp().z)
func near(a: Vector3, x: float, z: float, r := .5) -> bool: return Vector2(a.x - x, a.z - z).length() < r
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await f(1)
	g.st.path = "user://inn.json"; g.start(true, true); await f(60); F = g.foot; var Ts: Object = g.world.towns
	for tn in ["millbrook", "cen", "port", "ship", "red"]:
		var T: Dictionary = Ts.town(tn); if T.is_empty(): print("no town ", tn); continue
		for q in T.b.filter(func(z): return z.m == "hotel" and z.x < 0):
			var w: Vector3 = q.t * Vector3(0, 0, 9.6); g.world.set_time(5.0); g.world.update(1.0, w, 9999); F.pos = F._loc(w); F.air = false; F.climb = {}; F.gy = g.world.height(w.x, w.z) + .3; F.gy = F.floor_at(F.pos)[0]; F.tf.clear(); await f(20); for i in 60: Ts.update(.1, w, true); if Ts.hinged.any(func(s): return s[0] == q): break
			var H = Ts.hinged.filter(func(s): return s[0] == q)[0]; var nm := "%s, %s: " % [tn, q.name]; say(nm + "door shut while nobody is near", H[3] < .01)
			var ok: bool = await walk(q, Vector2(0, 6.4)); var ang: float = H[3]; ok = ok and await walk(q, Vector2(0, 4.4)); say(nm + "in at the door, which had opened %.2f as one came to it, height %.2f" % [ang, at(q).y], ok and F.under[2] and absf(at(q).y - .45) < .08 and H[3] > 1.2)
			await walk(q, Vector2(.4, 1.6)); await f(80); say(nm + "it fell shut behind", H[3] < .01)
			F._near(); say(nm + "no desk button in the middle of the room", F.act_id != "in_hotel"); await walk(q, Vector2(1.2, -.3)); F.yaw = F.yaw; await f(3); F._near(); say(nm + "at the desk the button says '%s'" % F.act, F.act_id == "in_hotel" and near(at(q), 1.2, -.3, .45))
			await walk(q, Vector2(1.2, -2.2), 2.0); say(nm + "not through the desk", at(q).z > -.45)
			ok = true; for p in [[1.0, .3], [-.75, .3], [-.75, -.4], [-.75, -1.9], [-.75, -.4], [-1.7, -.7], [-5.5, -.75], [-5.44, 1.2], [-5.5, 2.4], [-5.52, 3.3], [-5.9, 4.0], [-5.52, 3.3], [-5.5, 2.4], [-5.44, 1.2], [-5.5, -.75], [-1.7, -.7], [-1.7, 2.29], [-3.85, 2.29], [-3.85, 4.3], [-3.85, 2.29], [-1.75, 2.29], [-1.75, 4.6], [.3, 3.6], [2.6, 3.4], [4.6, 3.5], [4.6, 2.4], [5.5, 2.35], [5.3, .72], [5.5, 2.35], [2.7, 2.4], [2.7, 1.6], [2.7, .74], [3.35, .70], [2.7, .74], [1.6, .75], [.1, 3.6]]:
				var r: bool = await walk(q, Vector2(p[0], p[1])); if not r: ok = false; print("   could not reach ", p, " stands at ", at(q).snapped(Vector3.ONE * .01))
			say(nm + "all round the room", ok)
			var inside := 0; for k in 40:        # push into things from everywhere
				var a := Vector2(randf_range(-6, 6), randf_range(-2.1, 5.0)); if Ts.feel(q.t * Vector3(a.x, 0, a.y))[1]: continue
				F.pos = F._loc(q.t * Vector3(a.x, 0, a.y)); F.gy = (q.t * Vector3(0, .45, 0)).y; await walk(q, Vector2(randf_range(-6, 6), randf_range(-2.2, 5.2)), 1.5); var l := at(q); for b in Ts.ROOM.hotel.block: if l.x > b[0] and l.x < b[2] and l.z > b[1] and l.z < b[3]: inside += 1
				if absf(l.x) > 6.4 or l.z < -2.4: inside += 1
			say(nm + "pushed about at random, got inside things %d times" % inside, inside == 0)
			F.pos = F._loc(q.t * Vector3(0, 0, 3.4)); F.gy = (q.t * Vector3(0, .45, 0)).y; ok = await walk(q, Vector2(0, 9.4)); say(nm + "and out again", ok and not F.under[2])
	# everybody has a place of his own
	for tn in ["millbrook", "port", "cen"]:
		var T: Dictionary = Ts.town(tn); var hs: Array = T.b.filter(func(z): return z.m == "hotel" and z.x < 0); var q: Dictionary = hs[0]; var w: Vector3 = q.t * Vector3(0, 0, 3.6); g.world.update(1.0, w, 9999); F.pos = F._loc(w); F.gy = w.y + .45; F.tf.clear(); var line := ""; var worst := 0; var gone := 0; var hop := 0.0
		for hh in [5.9, 7.2, 8.7, 10.0, 12.6, 15.5, 18.6, 19.9, 21.0, 22.5, 23.8, 3.0]:
			g.world.set_time(hh); for i in 420: F.tf.tick = minf(F.tf.tick, .05); await f(1); if i % 10 == 0: OS.delay_msec(6)
			var seen := {}; var here := 0; var host := false; var h_id: String = F.tf.host_of(tn, q)
			for id in F.tf.nodes:
				var a: Folk = F.tf.nodes[id]; var l: Vector3 = q.t.affine_inverse() * a.position; if absf(l.x) > 6.4 or l.z > 5.4 or l.z < -2.4: continue
				if a.walk_to.is_empty(): here += 1
				if id == h_id: host = near(l, F.tf.DESK[0], F.tf.DESK[1], .2); continue
				if not a.walk_to.is_empty(): continue
				var key := "%.1f %.1f" % [l.x, l.z]; if seen.has(key): worst += 1; print("   two on one chair ", key, " at ", hh)
				seen[key] = 1; if not a.sit: worst += 1; print("   stands about ", a.who, " ", l, " at ", hh)
			if hh > 5.8 and hh < 23.5 and not host: gone += 1; print("   no keeper at ", hh, " ", h_id, " ", F.tf.nodes.keys())
			line += "%s:%d  " % [hh, here]
		var twice := 0; var ids := {}; for P in F.tf.vi + F.tf.stay: twice += 1 if ids.has(P.id) or F.tf.hosts(tn).has(P.id) else 0; ids[P.id] = 1
		print("   people downstairs ", line); say("%s: nobody shares a chair or stands in the way (%d), the keeper was missing %d times, nobody in two places (%d)" % [tn, worst, gone, twice], worst == 0 and gone == 0 and twice == 0)
	print("DONE bad ", bad); get_tree().quit()
