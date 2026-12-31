extends Node
# Walks with the stick like a player: off the platform and back up, both ramps, the steps, into carts and posts, and watches everybody's feet.
const Solid = preload("res://game/solid.gd")
var g; var F
func f(n := 1): for i in n: await get_tree().process_frame
func put(x: float, z: float, h = null): F.pos = Vector2(x, z); F.air = false; F.climb = {}; F.gy = F.base.origin.y + (.57 if h == null else h); F.gy = F.floor_at(F.pos)[0]; await f(3)
func walk(to: Vector2, secs := 6.0, full := false) -> bool:       # hold the stick towards a point
	var t := 0.0
	while t < secs:
		var d: Vector2 = to - F.pos; if d.length() < .3: F.stick = Vector2.ZERO; return true
		F.yaw = atan2(-d.x, -d.y); F.stick = Vector2(0, -1.0 if full else -.6); await f(1); t += get_process_delta_time()
	F.stick = Vector2.ZERO; return false
func h() -> float: return snappedf(F.gy - F.base.origin.y, .01)
func say(n: String, ok: bool): print("OK   " if ok else "BAD  ", n, "   at ", F.pos.snapped(Vector2(.1, .1)), " height ", h())
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://walk.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; F = g.foot; g.world.set_time(8.1);
	await put(40, 5); var r = await walk(Vector2(40, 0.9), 5.0); await f(20); say("pushed off the platform edge", h() < -.6); await f(20)
	r = await walk(Vector2(40, 3.2), 5.0); say("climbed back from the track", h() > .5 and r)
	await put(0, 3); r = await walk(Vector2(3, 2.0), 1.0); say("a brush with the edge doesn't drop you", h() > .5)
	await put(75, 5.0, -.75); r = await walk(Vector2(60, 5), 16.0); say("up the ramp, east", r and h() > .5)
	await put(-75, 5.0, -.75); r = await walk(Vector2(-60, 6), 16.0); say("up the ramp, west", r and h() > .5)
	await put(68, .8, -.75); r = await walk(Vector2(66.5, 3.4), 6.0); say("onto the ramp from the side", r and h() > .1)
	await put(13, 14.0, -.75); r = await walk(Vector2(13, 6.0), 9.0); say("up the back steps", r and h() > .5)
	r = await walk(Vector2(13, 14.0), 6.0); say("and down again", r and h() < -.6)
	await put(-18.5, 14.0, -.75); r = await walk(Vector2(-18.5, 6.0), 6.0); say("up the other steps", r and h() > .5)
	await put(30, 11.0, -.75); r = await walk(Vector2(30, 8.2), 6.0); say("climbed the platform from behind", h() > .5)
	await put(12, -12.0, -.75); F.jump(); var top := -9.0; for i in 40: await f(1); top = maxf(top, h())
	say("jumped, highest %.2f" % top, top > -.25 and h() < -.7)
	# the town
	var T: Dictionary = g.world.towns.town("millbrook"); g.world.update(1.0, T.base * Vector3(0, 0, T.zs), 9999); F.pos = Vector2(0, T.zs); await f(40); for i in 40: F.tf.tick = 0.0; await f(1)
	var n := 0; var bad := 0
	for e in Solid.own.get("millbrook", []).map(func(q): return q[1]):
		if e[8] == false or n > 60: continue
		n += 1; var c := Vector3(e[0], 0, e[1]); var l: Vector3 = F.base.affine_inverse() * c; if absf(l.z) < 9: continue
		for a in 4:
			var s := Vector2(l.x, l.z) + Vector2.from_angle(a * TAU / 4 + .3) * (Vector2(e[4], e[5]).length() + 1.2); F.gy = g.world.height(c.x, c.z); F.pos = s; if F.floor_at(s)[1]: continue
			F.gy = F.floor_at(s)[0]; F.air = false; F.climb = {}; await walk(Vector2(l.x, l.z), 1.6); var w: Vector3 = F.wp(); var dx: float = w.x - e[0]; var dz: float = w.z - e[1]
			if absf(dx * e[2] + dz * e[3]) < e[4] - .02 and absf(-dx * e[3] + dz * e[2]) < e[5] - .02: bad += 1; print("   inside ", e)
	print("OK   " if bad == 0 else "BAD  ", n, " solid things in town pushed into from 4 sides, got inside ", bad)
	var tr := 0; var k := Vector2i(int(floorf(F.wp().x / 128)), int(floorf(F.wp().z / 128))); Solid.trunk(F.wp().x, F.wp().z, .2); for kk in Solid.idx: for c in Solid.idx[kk]: tr += Solid.idx[kk][c].size()
	print("trees and rocks known nearby ", tr)
	# everybody's feet, for some minutes of the day
	for hh in [8.0, 9.6, 12.0, 17.6]:
		g.world.set_time(hh); F.pos = Vector2(4, T.zs); F.gy = F.floor_at(F.pos)[0]; var worst := 0.0; var off := 0; var in_ := 0; var cnt := 0; var who := ""; var moved := {}; var mv := 0.0
		for i in 1300:
			await f(1); if i < 60: continue
			for q in F.tf.nodes.values() + F.tf.walkers:
				if q.sit: continue
				if moved.has(q): mv = maxf(mv, Vector2(moved[q].x - q.position.x, moved[q].z - q.position.z).length()) 
				moved[q] = q.position; cnt += 1; var gh: float = g.world.towns.feel(q.position)[0]; var e: float = absf(q.position.y - gh); off += 1 if e > .06 else 0; if e > worst: worst = e; who = "%s %s" % [q.who, q.position]
				if not q.get_meta("in") and Solid.hit(q.position.x, q.position.z, .05, q.position.y) != -INF: in_ += 1
		print("OK   " if worst < .50 and off * 60 < cnt and in_ * 200 < cnt else "BAD  ", "hour ", hh, " people ", F.tf.nodes.size(), "+", F.tf.walkers.size(), "  feet off the ground at most ", snappedf(worst, .01), " (", who, ")  off by 6 cm ", off, "  standing in things ", in_, " of ", cnt, "  biggest hop ", snappedf(mv, .01), " children ", F.tf.nodes.keys().filter(func(q): return g.st.life.D.p[q].j == "child").size())
	print("DONE"); get_tree().quit()
