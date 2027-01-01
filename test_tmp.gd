extends "res://test_walk.gd"
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	var l = g.world.land; var L = l.lines.north; for t in L.tunnels: if absf(l.frame("north", t[1]).origin.x - 26160.0) < 30.0: 
		print("tunnel ", t, " next ", L.tunnels.filter(func(q): return q[0] > t[0]).slice(0, 1), " bridges ", L.bridges.filter(func(q): return q[1] > t[0] - 100 and q[0] < t[1] + 400), " stops ", L.stops.filter(func(q): return absf(float(q.s) - t[1]) < 500))
		for d in range(-12, 60, 4): var f: Transform3D = l.frame("north", t[1] + d); print("  ", d, " ", snappedf(g.world.height(f.origin.x, f.origin.z) - f.origin.y, .1), " natural ", snappedf(l.ground(f.origin.x, f.origin.z) - f.origin.y, .1))
	g.st.path = "user://walk.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; F = g.foot; var W = g.world; W._bores(); var b = W.bores[0]; var m: Vector3 = b.p[0]; var into: Vector3 = (b.p[1] - m).normalized(); var s0 := m - into * 22.0
	for i in 25: W.update(1.0, s0, 9999); await f(1)
	F.riding = false; F.pos = F._loc(s0); F.gy = m.y - .7
	for k in [0, 3, 6, 9]: var t0 := Time.get_ticks_msec(); var r = await walk(F._loc(b.p[k]), 14.0, true); print(k, " ", r, " ", F.wp().distance_to(Vector3(b.p[k].x, 0, b.p[k].z)), " vel ", F.vel, " ", W.inside(F.wp(), F.gy), " gy ", F.gy)
	print("DONE"); get_tree().quit()
