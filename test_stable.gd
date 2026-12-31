extends "res://test_walk.gd"
# In at the front of every livery stable, straight through, out at the back, and in again.
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://walk.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; F = g.foot; var n := 0; var bad := 0
	for id in g.world.towns.T:
		var T: Dictionary = g.world.towns.town(id)
		for q in T.b:
			if q.m != "stable" or not g.world.towns.stands(id, q): continue
			g.world.update(1.0, q.t.origin, 9999); var at := func(z: float) -> Vector2: return F._loc(q.t * Vector3(0, 0, z))
			F.pos = at.call(10.5); F.air = false; F.climb = {}; F.gy = g.world.height((q.t * Vector3(0, 0, 10.5)).x, (q.t * Vector3(0, 0, 10.5)).z); F.gy = F.floor_at(F.pos)[0]; for i in 20: F.tf.tick = 0.0; await f(1)
			n += 1; var a = await walk(at.call(0.0), 8.0); var b = await walk(at.call(-12.0), 9.0); var low: float = F.gy; var c = await walk(at.call(0.0), 9.0)
			if not (a and b and c): bad += 1; print("   ", id, " in ", a, " out at the back ", b, " in again ", c, " stopped at ", q.t.affine_inverse() * F.wp(), " drop ", snappedf(q.t.origin.y - low, .01))
	print("OK   " if bad == 0 else "BAD  ", n, " stables walked through, stuck in ", bad); print("DONE"); get_tree().quit()
