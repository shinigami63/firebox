extends "res://test_see.gd"
# Small places that were wrong: the shop by day and after eight, its keeper, and the coal seen from the cab.
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://see.json"; g.start(true, true); await w(1.5); F = g.foot; var tf = F.tf
	for e in [["millbrook", 10.0], ["orc", 18.5], ["millbrook", 21.0]]:
		g.world.set_time(e[1], true); g.st.d.at = e[0]; var T: Dictionary = g.world.towns.town(e[0]); var q: Dictionary = T.b.filter(func(z): return z.m == "store")[0]; g.world.update(1.0, q.t.origin, 9999); F.begin(false)
		await go(q.t * Vector3(0, 0, 9.0), q.t * Vector3(0, 1.5, 0), .5); for i in 60: tf.tick = 0.0; await get_tree().process_frame
		await shot("outside %s %.1f act %s" % [e[0], e[1], F.act]); print("minds ", tf.minds(e[0]))
		if e[1] < 20.0: await go(q.t * Vector3(.3, .45, 1.5), q.t * Vector3(-.7, 1.4, -4.6), .5); await shot("inside act %s" % F.act); await go(q.t * Vector3(0, .45, -1.0), q.t * Vector3(-3.6, 1.5, -1.6), .3); await shot("jars")
	g.st.d.at = "millbrook"; g.world.set_time(10.0, true); g.accept(g.st.d.jobs[0]); await w(1.0); g.board(); await w(2.0); g.hush()
	for v in [[0, PI, 0.0], [0, PI, -.35], [0, 2.6, -.2], [4, PI, -.3], [2, 0.0, 0.0]]: g.view = v[0]; g.yaw = v[1]; g.pitch = v[2]; await w(.6); g.yaw = v[1]; g.pitch = v[2]; await shot("cab")
	print("DONE"); get_tree().quit()
