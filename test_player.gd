extends Node
# Plays like a new player: walks up to things, uses the button on the screen, opens every page and presses every button on it, at real hours, poor first and rich later.
# SEED, SECS, WAY (hired / owner), PART (all, towns, people, station, drive, ride, line). Prints SILENT for a button that does nothing, STUCK for a page without a way out, WIDE for text that runs off the paper.
var g; var F; var r := RandomNumberGenerator.new(); var T0 := 0; var lim := 0; var presses := 0; var kinds := {}; var told := {}; var reached := {}; var acts := {}
const OUT := ["Leave", "Close", "Back", "Pack up", "Fold", "Cancel", "Hang up", "Carry on", "Back to the cab", "To the office"]
const NOT := ["Save and go to the title", "Give up this job (reputation drops)"]
func f(n := 1): for i in n: await get_tree().process_frame
func late() -> bool: return Time.get_ticks_msec() - T0 > lim
func tell(k: String, t: String): if not told.has(k + t): told[k + t] = 1; print(k, " ", t)
func buttons() -> Array: return g.ui.root.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())
func label(b) -> String:
	if b is Button and b.text != "": return b.text
	var l = b.find_children("*", "Label", true, false); return l[0].text if l.size() else b.get_class()
func plain(t: String) -> String:
	var o := ""; for c in t: o += "#" if c in "0123456789" else c
	while "##" in o: o = o.replace("##", "#")
	return o.left(34)
func sig() -> String:
	var o := "%s %s %s %s %s %.1f %.2f %s %s %s" % [g.mode, g.modal, g.ui.kind, g.foot.with, g.saying, g.world.hour, g.st.d.cash, g.fade.visible, g.ui.bubble.visible, g.ui.sub.text]
	if g.ui.kind == "map": var m = g.ui.root.get_children()[-1]; o += "%s %s" % [m.z, m.c]
	if g.ui.tst and g.ui.tst.modulate.a > .05: o += g.ui.tst.text
	for c in g.ui.root.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion(): continue
		if c is Label: o += c.text
		elif c is Button: o += c.text + str(c.disabled); var s = c.get_theme_stylebox("normal"); if s is StyleBoxFlat: o += str(s.bg_color) + str(s.border_width_left)
	return o
func look(where: String) -> void:           # is the page itself in order
	if not g.modal or g.ui.kind == "title": return
	var W: float = g.ui.root.size.x; var H: float = g.ui.root.size.y; var words := 0
	for c in g.ui.root.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or not c.is_visible_in_tree(): continue
		var q: Rect2 = c.get_global_rect(); if (c is Label or c is BaseButton) and (q.end.x > W + 1.0 or q.position.x < -1.0): tell("WIDE", "%s: '%s' to %d of %d" % [where, c.text.left(40) if c is Label or c is Button else "?", int(q.end.x), int(W)])
		if c is Label and c.text != "": words += 1; if "%" in c.text and ("%s" in c.text or "%d" in c.text) or "null" in c.text or "<" in c.text: tell("ODD", where + ": " + c.text)
		if c is Label and c.clip_text and c.get_theme_font("font").get_string_size(c.text, 0, -1, c.get_theme_font_size("font_size")).x > c.size.x + 1.0: tell("CUT", where + ": " + c.text)
	if words < 2: tell("EMPTY", where)
func press(b, where: String) -> void:
	var t := label(b); g.hush(); if g.ui.tst: g.ui.tst.modulate.a = 0.0
	var a := sig(); presses += 1; kinds[plain(t)] = int(kinds.get(plain(t), 0)) + 1; print("   press ", where, " > ", t.left(60)); b.pressed.emit(); await f(3)
	if sig() == a and not t in ["Jobs", "Trains", "Contracts", "Garage", "Bank", "Books", "Advisor", "Button", "You", "People", "News", "Family book"]: tell("SILENT", "%s > %s" % [where, plain(t)])
	var n := 0; while g.fade.visible and n < 90: n += 1; await f(1)
	look(where + " > " + plain(t))
func out(where: String) -> void:            # and out again, the way a player would
	for i in 14:
		if not g.modal and g.foot.with == "": return
		if not g.modal: await f(20); if not g.modal and g.foot.with != "": tell("STUCK", where + ": talking to " + g.foot.with + " with nothing on the screen"); g.foot.leave(); return
		var B := buttons().filter(func(b): return label(b) in OUT)
		if B.is_empty(): tell("STUCK", where + ": no way out of " + g.ui.kind + " " + str(g.pages.cur)); g.foot.leave(); g.ui.close(); return
		B[-1].pressed.emit(); await f(2); var n := 0; while g.fade.visible and n < 90: n += 1; await f(1)
	tell("STUCK", where + ": still there after 14 tries"); g.foot.leave(); g.ui.close()
func crawl(open_: Callable, where: String, deep := 2, most := 40) -> void:       # every button on this page, each time from a fresh page, and a few more on what comes after
	if late(): return
	await open_.call(); await f(2); look(where); var i := 0; var seen := {}
	if not g.modal: await out(where); return
	while i < most and not late():
		var B := buttons().filter(func(b): var t := label(b); return not t in NOT and not t in OUT and not t.begins_with("Become") and not seen.has(plain(t) + str(t.length())))
		if B.is_empty(): break
		var b = B[0]; seen[plain(label(b)) + str(label(b).length())] = 1; i += 1; await press(b, where)
		for j in r.randi_range(0, deep):
			var C := buttons().filter(func(c): return not label(c) in NOT and not label(c).begins_with("Become")); if C.is_empty() or g.mode not in ["foot", "drive"]: break
			await press(C[r.randi() % C.size()], where + "+")
		if g.mode == "drive" or g.st.d.job != null: await home()
		if g.mode in ["result", "crash"]: await out(where)
		if r.randf() < .15: g._notification(NOTIFICATION_WM_GO_BACK_REQUEST); await f(2)
		await out(where); await open_.call(); await f(2); if not g.modal: break
	await out(where)
func home() -> void: g.st.d.job = null; g.st.d.erase("run"); g.crowd.clear(); if g.mode == "drive": g._stand(); g.enter_office(); await f(3)
func clock(h: float) -> void: g._pass(fposmod(h - g.world.hour, 24.0)); await f(2)
func to(w: Vector3, look_at_: Vector3) -> void:
	F.riding = false; F.air = false; F.climb = {}; F.pos = F._loc(w); F.gy = g.world.height(w.x, w.z) + 1.2; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); var d := look_at_ - w; F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; await f(2)
func town(id: String) -> void:
	var T: Dictionary = g.world.towns.town(id); var w: Vector3 = T.base * Vector3(3, 0, T.zs); g.world.update(1.0, w, 9999); await to(w, w + T.base.basis.x); for i in 34: F.tf.tick = 0.0; await f(1)
	if F.here() != id: tell("WHERE", "%s street counts as '%s'" % [id, F.here()])
func reach(q: Dictionary) -> String:        # stand where the button for this building comes up
	var B: Array = g.world.towns.B[q.m]; var R = g.world.towns.ROOM.get(q.m); var c: Vector3 = q.t.origin
	if R:
		for z in [R.r[3] - 1.2, 2.0, 0.0, -2.0, 4.0]: for x in [0.0, 2.2, -2.2, R.r[2] - .5]:
			var w: Vector3 = q.t * Vector3(x, 0, z); w.y = q.t.origin.y + B[2]; if g.world.towns.feel(w)[1]: continue
			await to(w, c); for k in 4: F.yaw += PI / 2; await f(1); if F.act_id == "in_" + q.m: return F.act_id
		return ""
	for dz in [1.2, .6, 1.7]: for x in [0.0, 1.0, -1.0]:
		await to(q.t * Vector3(x, 0, B[1] + B[3] + dz), c); for k in 3: if F.act_id == "at_" + q.m: return F.act_id
		F.yaw += PI; await f(1); if F.act_id == "at_" + q.m: return F.act_id
	return ""
func face(id: String) -> bool:              # walk up to somebody
	for a in 8:
		var n = F.who_is(id); if n == null: return false
		var p: Vector3 = n.global_position; await to(p + Vector3(cos(a * PI / 4), 0, sin(a * PI / 4)) * 1.2, p); if F.act_id == id: return true
	return false
func do_() -> void: acts[F.act_id] = 1; F.do_act(); await f(3)
func ask(id: String, where: String, deep := 1) -> void:
	if not F.tf.nodes.has(id) or late(): return
	if not await face(id): tell("CANT", "walk up to " + where); return
	await crawl(func(): if F.act_id == id or await face(id): await do_(), where, deep)
func rich() -> void: g.st.d.cash = 30000.0; for k in g.pages.GIFTS: g.pages.put(k, 3)
func places(id: String, hour: float, done: Dictionary) -> void:
	await town(id); print("== ", id, " at ", hour, " cash ", int(g.st.d.cash))
	for q in g.world.towns.town(id).b:
		if late(): return
		if not g.world.towns.stands(id, q): continue
		if g.world.towns.nearest(q.t.origin, 330.0) != id: tell("WHERE", "%s of %s counts as '%s'" % [q.m, id, g.world.towns.nearest(q.t.origin, 330.0)])
		if not F.DOOR.has(q.m) and not g.world.towns.ROOM.has(q.m): continue
		var key: String = q.m + str(int(g.st.d.cash > 1000.0)) + str(int(hour > 18.0 or hour < 6.0)); if int(done.get(key, 0)) >= 2: continue
		if q.m == "cottage":      # your own home: every thing in it that can be used
			for s in g.home.SPOT: g.world.update(1.0, q.t.origin, 9999); g.st.d.cot.fire = g.home.now() + 5.0; var p: Vector3 = g.home.SPOT[s][5]; await to(q.t * Vector3(clampf(p.x, -1.5, 1.4), .3, clampf(p.z, -1.3, 1.2)), q.t * p); await crawl(func(): g.home.use(s), "home " + s, 2, 8); await out("home " + s)
			continue
		var a := await reach(q); if a == "": tell("CANT", "find the button at %s %d in %s (%s)" % [q.m, int(q.i), id, F.act_id]); continue
		done[key] = int(done.get(key, 0)) + 1; reached[q.m] = 1; await crawl(func(): if F.act_id == a or await reach(q) != "": await do_(), "%s in %s" % [q.m, id])
func folk(id: String, done: Dictionary) -> void:
	for k in F.tf.nodes.keys():
		var p: Dictionary = g.st.life.D.p.get(k, {}); if p.is_empty() or late(): continue
		var rel: String = "me" if p.sp == "me" else ("own" if "me" in p.par else ("love" if p.get("love", "") == "me" else ("low" if p.u < -8 else ("high" if p.u > 30 else "mid")))); var key: String = p.j + rel; if done.has(key): continue
		done[key] = 1; await ask(k, "%s %s in %s" % [rel, p.j, id])
func seat(id: String, h: float) -> void:     # give everybody a different standing with you, and go round again
	var L: Array = g.st.life.here(id); L.shuffle(); var i := 0
	for p in L:
		if p.sp == "me" or "me" in p.par: continue
		p.met = r.randf() < .7; p.u = [-70.0, -20.0, 3.0, 25.0, 50.0, 85.0][i % 6]; if p.u > 40 and p.sp == "" and p.j != "child" and g.st.d.me.sp == "": p.love = "me"
		if i % 4 == 0: p.c = -6.0
		if i % 5 == 0: p.hp = .3
		i += 1
func wed(id: String) -> void:
	var L = g.st.life; var P := {}; for p in L.here(id): if p.sp == "" and p.j != "child" and L.age(p) > 19 and L.age(p) < 45: P = p; break
	if P.is_empty(): P = L.D.p[L._person(id, 24.0)]
	P.sp = "me"; P.u = 70.0; g.st.d.me.sp = P.id
	for a in [2.0, 7.0, 15.0, 19.0]: var c: String = L._person(id, a); L._child_of(c, P.id, ""); L.D.p[c].par = [P.id, "me"]; L.D.p[c].met = true; L.D.p[c].u = 60.0; g.st.d.me.kids.append(c)
func _ready():
	get_window().size = Vector2i(1600, 720); r.seed = int(OS.get_environment("SEED")); seed(r.seed); lim = maxi(60, int(OS.get_environment("SECS"))) * 1000; var part := OS.get_environment("PART"); if part == "": part = "all"
	g = load("res://game/main.tscn").instantiate(); add_child(g); while g.mode != "title": await f(1)
	await f(30); F = g.foot; g.st.path = "user://player_%d.json" % r.seed; T0 = Time.get_ticks_msec(); var hired: bool = OS.get_environment("WAY") != "owner"; print("screen ", g.ui.root.size)
	g.ui.begin(false); await f(3); var two := buttons().filter(func(b): return label(b) == "Start here"); two[0 if hired else 1].pressed.emit(); await f(3); for b in buttons(): if label(b) == "Another name": b.pressed.emit()
	for b in buttons(): if not label(b) in ["Begin", "Back"]: b.pressed.emit()
	await f(2); for b in buttons(): if label(b) == "Begin": b.pressed.emit()
	await get_tree().create_timer(3.0).timeout; print("new game, cash ", g.st.d.cash, " mode ", g.mode)
	var done := {}; var who := {}
	if part in ["all", "station"]: await station()
	if part in ["all", "drive"]: await drive()
	if part in ["all", "towns", "people"]:
		var ids: Array = g.world.towns.T.keys(); var tour := ["millbrook", "pinegate", "highcrag", "port"]; var rest := ids.filter(func(q): return not q in tour); for i in range(rest.size() - 1, 0, -1): var j := r.randi() % (i + 1); var t = rest[i]; rest[i] = rest[j]; rest[j] = t
		tour += rest; var n := 0
		for h in [8.0, 12.5, 20.0, 23.5, 2.0, 5.0] + [9.0, 20.0, 13.0, 18.0, 22.0, 7.0, 16.0, 11.0, 21.0, 8.0, 19.0, 10.0]:
			if late(): break
			var id: String = tour[n % tour.size()]; n += 1; await clock(h); if n == 4: rich(); g.st.d.own = true
			if n > 4: g.st.d.cash = 30000.0 if n % 3 else 18.0; seat(id, h)
			if n == 6: wed(id)
			await town(id); if part != "towns": await folk(id, who)
			if part != "people": await places(id, h, done)
	if part in ["all", "engines"]: await engines()
	if part in ["all", "ride"]: await ride()
	if part in ["all", "line"]: await line()
	if part in ["all", "books"]: await books()
	g.st.save(); print("load ", g.st.load_(), " presses ", presses, " kinds ", kinds.size(), " places ", reached.keys(), " day ", g.st.d.day, " secs ", (Time.get_ticks_msec() - T0) / 1000)
	print("DONE"); get_tree().quit()
func station() -> void:
	for h in [8.0, 12.5, 20.0, 2.0]:
		await clock(h); g.enter_office(); await f(5)
		for k in F.folk.keys():
			if F.PEOPLE[k].name == "" or late(): continue
			if not await face(k): tell("CANT", "reach " + k); continue
			await crawl(func(): if F.act_id == k or await face(k): await do_(), "%s %s" % [k, "owner" if g.st.d.own else "hired"], 1)
		if h == 8.0: await crawl(func(): g.ui.pause(), "pause", 1)
		if h == 12.5: rich(); g.st.d.own = true; g.st.apply(g.tr.steam); g.st.d.cars.third = 1; g.st.d.stock = {"millbrook": {"grain": 40.0}}; g.st.make_jobs(g.world.reach(g.st.d.at))
		if h == 20.0: for t in ["jobs", "trains", "contracts", "garage", "bank", "books", "advisor"]: await crawl(func(): g.ui.solo = ""; g.ui.office(t), "office " + t, 1)
func put_at(id: String) -> void:             # the train rolls into this station and stops
	var q: Dictionary = g.station(id); var off: float = q.s + 20.0 * g.tr.dir() - g.tr.s_front(); for v in g.tr.con.veh: v.s += off; v.v = 0.0
	g.tr.steam.regulator = 0.0; g.tr.steam.brake = 1.0; await f(6)
func drive() -> void:
	for round_ in 7:
		if late(): return
		g.enter_office(); await f(3); if g.st.d.jobs.is_empty(): g.st.make_jobs(g.world.reach(g.st.d.at))
		if round_ == 2: g.st.d.own = true; g.st.d.cash = 9000.0; g.st.d.cars.third = 2; g.st.d.cars.first = 1; g.st.make_jobs(g.world.reach(g.st.d.at))
		if round_ == 4: g.buy_second(); await f(2); var c: Dictionary = g.st.d.looking[0]; g.hire(c); g.fleet_run(g.st.d.fleet[0], true); await out("trains")
		var P: Array = g.st.d.jobs.filter(func(j): return (j.g == "people") == (round_ in [2, 3])); if P.is_empty(): P = g.st.d.jobs
		if not await face("clerk"): tell("CANT", "reach the clerk")
		await do_(); print("== drive ", round_, " ", P[0].g, " to ", P[0].to); g.accept(P[0]); await f(40); await crawl(func(): if await face("clerk"): await do_(), "clerk with a job", 0, 3)
		if g.st.d.job == null: g.st.make_jobs(g.world.reach(g.st.d.at)); g.accept(g.st.d.jobs[0]); await f(40)
		await to(F.wp(F.cab_point() + Vector2(0, .6)), F.wp(F.cab_point())); if F.act_id != "cab": tell("CANT", "climb aboard (%s)" % F.act_id); F.board()
		else: F.do_act()
		await f(60); if g.mode != "drive": tell("STUCK", "the cab: mode " + g.mode); continue
		for k in ["view", "shovel", "view", "view", "view", "view", "action"]: g._press(k); await f(8)
		g.tr.steam.regulator = .7; g.tr.steam.reverser = .8; g.tr.steam.brake = 0.0; await f(200); print("   speed ", snappedf(g.tr.con.speed(), .1), " at ", g.world.hour)
		if round_ == 1:
			for k in 3: g.ui.phone(); await f(3); var B := buttons().filter(func(b): return label(b) != "Hang up"); if B.size() > k: await press(B[k], "phone")
			g.ui.close(); g.tr.steam.broken = true; g.tr.con.veh.map(func(v): v.v = 0.0; return 0); await crawl(func(): g.ui.phone(), "phone broken", 0, 4)
			await crawl(func(): g.ui.pause(), "pause driving", 0, 9)
		if g.mode != "drive" or g.st.d.job == null: await out("drive"); continue
		if round_ == 5: g._derail("test", true); await f(400); await out_wreck(); continue
		if round_ == 6: g.st.d.own = true; g.st.d.cash = 0.0; g.st.d.loan = 9000.0; g._derail("test"); await f(400); await out_wreck(); continue
		if round_ == 3: g.to_title(); await f(20); g.start(false); await f(60); print("   continued, mode ", g.mode, " job ", g.st.d.job != null)
		while g.st.d.job.get("stops", []).size() > 0 and not late():
			await put_at(g.st.d.job.stops[0]); await f(10); if g.action_id != "stop": tell("CANT", "open the doors (%s)" % g.action_id); break
			g._press("action"); await f(420)
		await put_at(g.st.d.job.to); await f(10); if g.action_id != "arrive": tell("CANT", "arrive (%s) off by speed %.2f" % [g.action_id, g.tr.con.speed()]); await home(); continue
		g._press("action"); await f(220 if g.st.d.job != null and g.st.d.job.g == "people" else 10); if g.mode != "result": tell("STUCK", "arrived but mode is " + g.mode)
		look("result"); await out("result"); await f(30); print("   now at ", g.st.d.at, " mode ", g.mode, " cash ", int(g.st.d.cash))
func engines() -> void:                    # a contract to the end, another engine to drive, your father's engine, and one built to order
	g.st.d.own = true; g.st.d.cash = 20000.0; g.enter_office(); await f(3); for k in 3: await crawl(func(): g.ui.solo = "master"; F.with = "master"; g.ui.office("contracts"), "master with an offer", 0, 5); if g.st.d.contract != null: break
	if g.st.d.contract == null: g.st.make_offer(g.world.reach(g.st.d.at)); g.sign_contract(); await out("contract")
	var c: Dictionary = g.st.d.contract; for i in int(c.n):
		g.st.d.at = c.from; g._stand(); g.enter_office(); g.st.make_jobs(g.world.reach(c.from)); await f(2); var J: Array = g.st.d.jobs.filter(func(j): return j.get("contract", false)); if J.is_empty(): tell("CANT", "find the contract load"); break
		g.accept(J[0]); await f(40); F.board(); await f(60); await put_at(c.to); g._press("action"); await f(10); look("result"); await out("result"); await f(20)
	print("   contract over: ", g.st.d.contract == null, " ", g.st.d.last_done); if await face("master"): await do_(); await out("master")
	g.st.d.offer = null; g.st.make_offer(g.world.reach(g.st.d.at)); g.sign_contract(); await out("contract"); for i in 12: g._pass(24.0)
	g.enter_office(); await f(5); print("   late contract gone: ", g.st.d.contract == null)
	if g.st.d.fleet.is_empty(): g.buy_second(); await out("trains")
	var e: Dictionary = g.st.d.fleet[0]; e.at = g.st.d.at; e.on = false; g.traffic.sync(); g.ui.office("trains"); await f(2); var B := buttons().filter(func(b): return label(b) == "Drive her"); if B.is_empty(): tell("CANT", "drive the other engine")
	else: await press(B[0], "trains"); await f(60); print("   now driving ", g.st.d.ename)
	g.st.d.father = {told = [], parts = [], seen = false, done = false}; g.world.towns.redo("millbrook"); await town("millbrook"); var sh: Dictionary = {}; for q in g.world.towns.town("millbrook").b: if q.m == "shed": sh = q
	await reach(sh); await do_(); for i in 7: B = buttons().filter(func(b): return label(b).begins_with("$") or label(b) == "Light the fire"); if B.size(): await press(B[0], "your father's shed"); await f(10)
	print("   Rosalind done: ", g.st.d.father.done); await out("shed"); await reach(sh); if F.act_id == "in_shed": await do_(); await out("shed")
	for id in ["port", "cen"]:
		g.st.d.cash = 30000.0; g.st.d.order = null; await town(id); for q in g.world.towns.town(id).b: if q.m == "shed": sh = q
		if await reach(sh) == "": tell("CANT", "reach the works at " + id); continue
		await do_(); B = buttons().filter(func(b): return label(b).begins_with("Pay ")); if B.is_empty(): tell("CANT", "order an engine"); continue
		await press(B[-1], "works"); await out("works"); for i in 7: g._pass(24.0); await f(12)
		await reach(sh); await do_(); B = buttons().filter(func(b): return label(b).begins_with("Pay ")); if B.is_empty(): tell("CANT", "take the engine out"); continue
		await press(B[0], "works"); await f(60); print("   driving ", g.st.d.ename, " from ", g.st.d.at, " mode ", g.mode); g.st.make_jobs(g.world.reach(id)); g.accept(g.st.d.jobs[0]); await f(40); F.board(); await f(200); await home()
func out_wreck() -> void:
	look("wreck"); var B := buttons(); if B.is_empty(): tell("STUCK", "wreck: mode %s kind %s" % [g.mode, g.ui.kind]); return
	await press(B[-1], "wreck"); await f(60); if g.mode != "foot": tell("STUCK", "after the wreck: " + g.mode)
func ride() -> void:
	await clock(9.0); g.st.d.horse = null; g.st.d.cash = 18.0; await town("millbrook"); var q: Dictionary = {}; for k in g.world.towns.town("millbrook").b: if k.m == "stable": q = k
	for go in 2:
		if go == 1: g.st.d.cash = 900.0
		if await reach(q) == "": tell("CANT", "reach the stable"); return
		await do_(); var B := buttons().filter(func(b): return label(b) == ("Hire $2 a day" if go == 0 else "Hand back") or go == 1 and label(b).begins_with("$")); if B.is_empty(): tell("CANT", "hire a horse"); return
		await press(B[0], "stable"); if go == 1: B = buttons().filter(func(b): return label(b).begins_with("$")); if B.size(): await press(B[-1], "stable")
		await out("stable"); if F.horse == null: tell("CANT", "see the horse"); continue
		var ok := false; for a in 8: var hp: Vector3 = F.horse.position; await to(hp + Vector3(cos(a), 0, sin(a)) * 1.6, hp); if F.act_id == "horse": ok = true; break
		if not ok: tell("CANT", "get on the horse (%s)" % F.act_id); continue
		F.do_act(); F.hy += 2.4; F.stick = Vector2(0, -1); await f(300); print("   rode, speed ", F.hs); g._day(); await f(5); g.st.d.cash = 0.0; g._day(); await f(5); g.st.d.cash = 900.0; F.stick = Vector2.ZERO; await f(90); print("   ", F.act, " horse ", g.st.d.horse); F.do_act(); await f(10)
		if F.riding: tell("STUCK", "on the horse")
	# the water
	var o: Vector3 = g.world.towns.town("millbrook").base.origin; var best := Vector3.INF
	for a in 64: for d in range(60, 1500, 15): var p := o + Vector3(cos(a * TAU / 64), 0, sin(a * TAU / 64)) * d; if g.world.wet(p.x, p.z) and best == Vector3.INF: best = p - Vector3(cos(a * TAU / 64), 0, sin(a * TAU / 64)) * 4.0
	if best != Vector3.INF:
		g.world.update(1.0, best, 9999); await to(best, best + Vector3.ONE); await f(20); if F.act_id != "fish": tell("CANT", "fish (%s)" % F.act_id)
		for k in 6: g.pages.fish(); await f([4, 20, 100, 270, 300, 4][k]); var B := buttons().filter(func(b): return label(b) in ["Wait for it", "Pull!"]); if B.size(): await press(B[0], "fishing"); await crawl(func(): pass, "fished", 1, 3) if k < 5 else null
		await out("fish")
func line() -> void:
	g.enter_office(); g.st.d.own = false; g.st.d.cash = 18.0; g.st.d.stakes = []; await f(2); await crawl(func(): g.pages.map(), "map poor", 1, 8); g.pages.put("stakes", 3); await f(1); for i in 3: F.plant(); F.pos.x += 5.0; await f(2)
	await crawl(func(): g.pages.map(), "map stakes", 1, 9); g.pages.put("stakes", 60); g.st.d.own = true; g.st.d.cash = 90000.0
	for q in [["highcrag", "fern"], ["millbrook", "hol"], ["millbrook", "bar"], ["pinegate", "lak"], ["orc", "wel"], ["cen", "whe"], ["port", "fish"]]:
		if late() or g.st.d.get("building") != null: break
		var a: Vector3 = g.world.towns.T[q[0]].base.origin; var v: Vector3 = g.world.towns.T[q[1]].mid; var n := maxi(3, int(a.distance_to(v) / 900.0)) if r.randf() < .8 else 1; var keep := []; for i in n: keep.append([lerpf(a.x, v.x, (i + 1.0) / n), lerpf(a.z, v.z, (i + 1.0) / n)])
		var ask_ := func():
			if g.ui.kind == "map" or g.st.d.get("building") != null: return
			g.st.d.stakes = keep.duplicate(true); g.pages.map(); g.ui.root.get_children()[-1].grade = .032; g.ui.root.get_children()[-1].ask()
		ask_.call(); var p: Dictionary = g.ui.root.get_children()[-1].plan; print("== line ", q, " with ", keep.size(), " ok ", p.get("ok"), " ", p.get("why")); g.ui.close()
		if r.randf() < .5 or not p.get("ok", false): await crawl(ask_, "plan " + q[1], 0, 16)
		if g.st.d.get("building") == null: ask_.call(); await f(2)
		for k in 30:
			var B := buttons().filter(func(b): return label(b).begins_with("Take it by law")); if B.is_empty(): break
			await press(B[0], "plan")
		var C := buttons().filter(func(b): return label(b).begins_with("Build it")); if C.size(): await press(C[0], "plan")
		await out("plan")
	if g.st.d.get("building") == null: return
	await crawl(func(): g.pages.map(), "map building", 1, 6); F.plant(); await f(2); for i in 40: g._pass(24.0); if g.st.d.get("building") == null: break
	await f(5); var L: Dictionary = g.st.d.lines[-1]; print("built to ", L.end); g.st.d.at = L.end; g._stand(); g.enter_office(); await f(5); g.st.make_jobs(g.world.reach(L.end)); await crawl(func(): g.ui.solo = ""; g.ui.office("jobs"), "jobs at the new station", 0, 4); await town(L.end); g.st.d.jobs = []; g._stand(); g.enter_office(); await f(5); var J: Array = g.st.d.jobs; if J.size(): g.accept(J[0]); await f(40); F.board(); await f(60); print("   on the new line, route ", g.world.route, " mode ", g.mode); g.tr.steam.brake = 0.0; g.tr.steam.regulator = .8; g.tr.steam.reverser = .8; await f(300); await put_at(J[0].to); g._press("action"); await f(10); await out("new line"); print("   now at ", g.st.d.at)
func books() -> void:                      # the notebook, and becoming somebody else with a train of your own on the line
	g.enter_office(); await f(3); if g.st.d.me.sp == "": wed("millbrook")
	g.st.d.staff.append({id = g.st.life.here("millbrook")[0].id, wage = 2.0, what = "station", at = "millbrook"}); for t in ["you", "people", "news", "book"]: await crawl(func(): g.pages.notebook(t), "notebook " + t, 1, 6)
	for go in 2:
		g.st.d.own = true; g.st.d.cash = 9000.0; if g.st.d.fleet.is_empty(): g.buy_second(); await f(1)
		if g.st.d.crew.is_empty(): g.st.d.looked = 0; g.st.look_for_drivers(); g.hire(g.st.d.looking[0])
		g.fleet_run(g.st.d.fleet[0], true); await out("trains"); for p in g.st.life.D.p.values(): if p.sp == "" and go == 0 and g.st.life.age(p) > 20 and not "me" in p.par: p.met = true; p.u = 70.0
		var H: Array = g.pages.heirs(); if go == 0: H = H.filter(func(k): return not "me" in g.st.life.D.p[k].par and g.st.life.D.p[k].sp != "me")
		if H.is_empty(): continue
		print("== become ", H[0]); g.pages.notebook("you"); await f(2); g.pages._heir(H[0]); g.pages.become(H[0]); await f(90); for i in 3: g._pass(9.0); await f(20)
		await crawl(func(): g.pages.notebook("you"), "notebook of the new life", 1, 6)
