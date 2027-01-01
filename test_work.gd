extends Node
# Walks into the places of work with the stick: in, round the machines, out again, against every pile, and looks at who works there and whether they stand right.
const Solid = preload("res://game/solid.gd")
const Labour = preload("res://game/labour.gd")
var g; var F; var bad := 0; var P0_ := false
func f(n := 1): for i in n: await get_tree().process_frame
func say(n: String, ok: bool): bad += 0 if ok else 1; print("OK   " if ok else "BAD  ", n)
func put(w: Vector3): F.pos = F._loc(w); F.air = false; F.climb = {}; F.gy = maxf(g.world.height(w.x, w.z), w.y); F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); await f(2)
func walk(w: Vector3, secs := 6.0) -> bool:
	var to: Vector2 = F._loc(w); var t := 0.0
	while t < secs:
		var d: Vector2 = to - F.pos; if d.length() < .25: F.stick = Vector2.ZERO; return true
		F.yaw = atan2(-d.x, -d.y); F.stick = Vector2(0, -.6); await f(1); t += get_process_delta_time()
	F.stick = Vector2.ZERO; return false
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://work.json"; g.start(true, true); await get_tree().create_timer(1.0).timeout; F = g.foot
	# [town, building, ways in and out: points in the building's own frame]
	var WAY := {"sawmill": [[2.0, 9.0], [2.0, 3.4], [6.6, 2.4], [6.75, -2.1], [6.6, 2.4], [-.2, 2.2], [2.0, 6.75], [-13.4, 6.75], [-13.6, 1.6], [-7.2, 1.6], [-7.4, -3.2], [-3.5, -3.2], [-7.4, -3.2], [-7.2, 1.6], [-13.6, 1.6]], "smithy": [[0, 6.0], [0, 2.4], [1.9, 1.0], [2.1, -1.2], [1.9, 1.0], [-1.2, 1.4], [-1.6, -.9], [-1.2, 1.4], [0, 6.0]], "mine": [[0, 7.0], [0, 2.4], [0, 4.4], [4.6, 2.6], [4.3, -4.8], [6.6, -5.6], [4.3, -4.8], [4.6, 5.0], [18.0, 5.2]]}
	for e in [["pinegate", "sawmill"], ["saw", "sawmill"], ["hun", "sawmill"], ["nor", "sawmill"], ["pinegate", "smithy"], ["millbrook", "smithy"], ["gat", "smithy"], ["highcrag", "mine"], ["iron", "mine"], ["mon", "mine"]]:
		var T: Dictionary = g.world.towns.town(e[0]); var L: Array = T.b.filter(func(q): return q.m == e[1]); if L.is_empty(): print("     no ", e[1], " in ", e[0]); continue
		var q: Dictionary = L[0]; g.world.set_time(9.2, true); var W := func(x, z): return q.t * Vector3(x, 0, z)
		F.pos = F._loc(W.call(2.0, 9.0)); g.world.update(1.0, W.call(2.0, 9.0), 9999); for i in 80: F.tf.tick = 0.0; await f(1)
		if not is_instance_valid(q.get("node")): say("%s %s stands" % e, false); continue
		var B: Array = Labour.FLOOR[e[1]][0]; var lo := 9.0; var hi := -9.0; for a in 9: for b in 9: var w: Vector3 = W.call(lerpf(B[0], B[2], a / 8.0), lerpf(B[1], B[3], b / 8.0)); var d: float = g.world.height(w.x, w.z) - q.t.origin.y; lo = minf(lo, d); hi = maxf(hi, d)
		say("%s %s ground under the floor %.2f to %.2f" % [e[0], e[1], lo, hi], hi < B[4] and lo > -1.3)
		if OS.get_environment("QUICK") != "": P0_ = true
		var P: Array = WAY[e[1]] if not P0_ else [WAY[e[1]][0]]; await put(W.call(P[0][0], P[0][1])); var stuck := ""
		for i in range(1, P.size()): if not await walk(W.call(P[i][0], P[i][1]), 14.0): stuck += " to %s got %s" % [P[i], q.t.affine_inverse() * F.wp()]; await put(W.call(P[i][0], P[i][1]))
		say("%s %s walked in, round and out%s" % [e[0], e[1], stuck], stuck == "")
		# against everything solid, from four sides
		var n := 0; var ins := 0
		for k in Solid.own.get(e[0], []).map(func(z): return z[1]):
			if P0_ or not k[8] or Vector2(k[0] - q.t.origin.x, k[1] - q.t.origin.z).length() > 27.0: continue
			n += 1; var c := Vector3(k[0], 0, k[1]); var far: float = Vector2(k[4], k[5]).length() + .9
			for a in 4:
				var s: Vector3 = c + Vector3(cos(a * TAU / 4 + .3), 0, sin(a * TAU / 4 + .3)) * far; await put(s); if F.floor_at(F.pos)[1]: continue
				await walk(c, 1.4); var w: Vector3 = F.wp(); var dx: float = w.x - k[0]; var dz: float = w.z - k[1]; if absf(dx * k[2] + dz * k[3]) < k[4] - .02 and absf(-dx * k[3] + dz * k[2]) < k[5] - .02 and F.gy < k[7] - .15: ins += 1; print("     inside ", k)
		say("%s %s pushed against %d solid things, got inside %d" % [e[0], e[1], n, ins], ins == 0)
		# who is at work
		await put(W.call(2.0, 9.0)); g.world.set_time(9.2, true); F.tf.clear(); for i in 500: F.tf.tick = minf(F.tf.tick, .1); await f(1)
		var busy := []; var badly := 0; for id in F.tf.nodes: var o = F.tf.nodes[id]; if o.pose == "work": busy.append("%s(%s)" % [g.st.life.D.p[id].j, o.busy]); if absf(o.position.y - g.world.towns.feel(o.position)[0]) > .06 or Solid.hit(o.position.x, o.position.z, .16, o.position.y) != -INF: badly += 1; print("     stands badly ", o.busy, q.t.affine_inverse() * o.position)
		if busy.size() < 2: for id in F.tf.nodes: var o = F.tf.nodes[id]; print("     ", g.st.life.D.p[id].j, " hour ", snappedf(g.world.hour, .1), " pose ", o.pose, " at ", (q.t.affine_inverse() * o.position).snapped(Vector3.ONE * .1), " walks ", o.walk_to.size(), " spot ", (q.t.affine_inverse() * F.tf.spot(g.st.life.D.p[id], g.world.hour)[0]).snapped(Vector3.ONE * .1) if F.tf.spot(g.st.life.D.p[id], g.world.hour).size() else [])
		say("%s %s at work %s" % [e[0], e[1], busy], busy.size() >= (1 if e[1] == "smithy" else 2) and badly == 0)
		await put(W.call(Labour.ASK[e[1]][0][0] + .8, Labour.ASK[e[1]][0][3] - .3)); F.act = ""; var acts := {}; for i in 12: F.yaw = i * TAU / 12; F._near(); acts[F.act] = 1
		say("%s %s buttons %s" % [e[0], e[1], acts.keys()], acts.keys().any(func(z): return z.begins_with("Ask")))
		g.world.set_time(18.6, true); for i in 900: F.tf.tick = minf(F.tf.tick, .1); await f(1)
		say("%s %s after hours %d still at it, saw %.2f" % [e[0], e[1], F.tf.nodes.values().filter(func(o): return o.pose == "work").size(), F.tf.lab.S[q.node].run if F.tf.lab.S.has(q.node) else 0.0], F.tf.nodes.values().all(func(o): return o.pose != "work"))
	# the warehouse: up the steps, in at the open door, round the goods, out. And through the wagon shed of the elevator
	for e in [["port", "warehouse", [[0, 10.5], [0, 7.0], [0, 3.0], [-5.6, 1.6], [-5.6, -2.6], [0, 1.4], [6.4, 1.3], [6.4, 2.4], [0, 3.0], [0, 7.0]]], ["whe", "elevator", [[7.6, 5.5], [7.6, 0.0], [7.6, -5.5]]]]:
		var T: Dictionary = g.world.towns.town(e[0]); var q: Dictionary = T.b.filter(func(z): return z.m == e[1])[0]; g.world.set_time(9.2, true); var W := func(p): return q.t * Vector3(p[0], 0, p[1])
		F.pos = F._loc(W.call(e[2][0])); g.world.update(1.0, W.call(e[2][0]), 9999); for i in 400: F.tf.tick = minf(F.tf.tick, .1); await f(1)
		await put(W.call(e[2][0])); var stuck := ""; for i in range(1, e[2].size()): if not await walk(W.call(e[2][i]), 14.0): stuck += " to %s got %s" % [e[2][i], q.t.affine_inverse() * F.wp()]; await put(W.call(e[2][i]) + Vector3(0, q.t.origin.y * 0.0 + .9, 0))
		say("%s %s walked through%s" % [e[0], e[1], stuck], stuck == ""); var who := []; for id in F.tf.nodes: var o = F.tf.nodes[id]; if o.get_meta("in") and o.position.distance_to(q.t.origin) < 12.0: who.append("%s blocked %s" % [g.st.life.D.p[id].j, g.world.towns.feel(o.position)[1]])
		print("     inside: ", who)
	# a whole shift with you looking on: they come, start, rest at noon, start again and go home on their own feet
	for e in [["pinegate", "sawmill"], ["saw", "sawmill"], ["highcrag", "mine"], ["millbrook", "smithy"]]:
		var q: Dictionary = g.world.towns.town(e[0]).b.filter(func(z): return z.m == e[1])[0]; await put(q.t * Vector3(2.6, 0, 7.0)); g.world.set_time(6.4, true); F.tf.clear(); for i in 400: F.tf.tick = minf(F.tf.tick, .1); await f(1)
		for hh in [[6.9, 0], [7.4, 1], [12.02, 0], [13.02, 1], [17.55, 0]]:
			g.world.set_time(hh[0], true); var hop := 0.0; var was := {}; for i in 2100:
				await f(1); for id in F.tf.nodes: var o = F.tf.nodes[id]; if was.has(id) and o.visible and not o.sit: var d: float = Vector2(was[id].x - o.position.x, was[id].z - o.position.z).length(); if d > .3 and F.wp().distance_to(Vector3(o.position.x, F.wp().y, o.position.z)) < 16.0 and d < 60.0: hop = maxf(hop, d)
				was.clear(); for id in F.tf.nodes: was[id] = F.tf.nodes[id].position
			var n: int = F.tf.nodes.values().filter(func(o): return o.pose == "work").size(); say("%s %s %.1f o'clock: %d at work, biggest jump near you %.2f" % [e[0], e[1], hh[0], n, hop], (n > 0) == (hh[1] == 1) and hop < .6)
	print("bad ", bad); print("DONE"); get_tree().quit()
