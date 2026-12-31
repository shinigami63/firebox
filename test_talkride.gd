extends Node
# People don't jump when you stop talking to them, and a horse gets down a hill.
var g; var F
func f(n := 1): for i in n: await get_tree().process_frame
func _ready():
	seed(6); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://tr.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; F = g.foot; g.hush(); var T = g.world.towns.town("millbrook"); var worst := 0.0; var n := 0
	for hh in [9.0, 12.4, 17.6, 20.5]:
		g.world.set_time(hh); F.pos = Vector2(4, T.zs); F.gy = F.floor_at(F.pos)[0]; for i in 200: F.tf.tick = 0.0; await f(); if F.tf.nodes.size() > 7: break
		for id in F.tf.nodes.keys():
			if not F.tf.nodes.has(id): continue
			var p: Folk = F.tf.nodes[id]; var a := randf() * TAU; F.pos = F._loc(p.position + Vector3(cos(a), 0, sin(a)) * 2.0); F.gy = p.position.y; F.air = false; F.act_id = id; F.do_act(); await f(50); var was := p.position; F.leave(); g.hush(); var j := 0.0
			for i in 240:
				await f(); if not is_instance_valid(p): break
				j = maxf(j, p.position.distance_to(was)); was = p.position
			n += 1; if j > .35: print("  jump ", snappedf(j, .1), " ", g.st.life.D.p[id].j, " hour ", hh, " in ", p.get_meta("in"), " sit ", p.sit)
			worst = maxf(worst, j)
	print("OK   " if worst < .35 else "BAD  ", n, " talks, biggest jump afterwards ", snappedf(worst, .01))
	g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0}; g.pages._bring(); F.riding = true; var stuck := 0; var runs := 0; var steep := 0.0
	for k in 60:
		var c: Vector3 = T.base.origin; var w := Vector3(c.x + randf_range(-1500, 1500), 0, c.z + randf_range(-1500, 1500)); if g.world.wet(w.x, w.z): continue
		F.pos = F._loc(w); F.gy = g.world.height(w.x, w.z); F.hs = 0.0; var best := 0.0; var by := 0.0      # straight down the steepest way
		for q in 24: var d := Vector2.from_angle(q * TAU / 24); var e: Vector3 = F.wp(F.pos + d * 30.0); var dr: float = F.gy - g.world.height(e.x, e.z); if dr > best: best = dr; by = atan2(-d.x, -d.y)
		F.hy = by; F.yaw = by; var p0: Vector2 = F.pos; F.stick = Vector2(0, -1); if F.floor_at(F.pos)[1]: continue
		await f(300); runs += 1; steep = maxf(steep, best / 30.0); if F.pos.distance_to(p0) < 12.0: stuck += 1; print("  stopped after ", snappedf(F.pos.distance_to(p0), .1), " m, slope ", snappedf(best / 30.0, .01), " blocked ", F.floor_at(F.pos + (F.pos - p0).normalized() * 1.5)[1])
	print("OK   " if stuck * 12 < runs else "BAD  ", runs, " rides downhill, stopped ", stuck, ", steepest ", snappedf(steep, .01)); print("DONE"); get_tree().quit()
