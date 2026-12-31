extends Node
var g; var i := 0
func snap(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/m%02d.jpg" % i, .9); print(i, " ", n); i += 1
func wait(t) -> void: await get_tree().create_timer(t).timeout
func to(s: float, v := 0.0) -> void: var off: float = s - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = v
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://test_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true); await wait(2.2); var d = g.st.d; d.cash = 9000.0; g.buy_second(); d.fleet[0].cond = .8; d.trips = 1; g.st.d.tips = false; g.hush(); var j; for q in d.jobs: if q.up and q.to == "highcrag": j = q
	d.couple = 0; g.accept(j); await wait(2.5); g.world.set_time(11.0, true); g.hush(); await snap("two engines on foot"); g.board(); await wait(2.5); g.hush(); var P = g.station("pinegate").s; var T = g.traffic; var a = T.ag[0]
	a.at = 1; a.dest = 1; a.trk = 0; a.dir = -1; T._load_up(a); a.dest = 1; a.mode = "load"; a.t = 9e9; var s = g.tr.steam; s.brake = 0; s.reverser = .5; s.regulator = .6; s.psi = 145
	to(1500.0, 11.0); g.view = 2; g.orbit = Vector2(2.4, .2); await wait(1.2); await snap("two engines outside")
	to(P - 130.0, 8.0); g.view = 0; g.yaw = .5; await wait(.8); await snap("passing from the cab"); to(P - 10.0, 8.0); g.view = 1; g.yaw = 0; await wait(.6); await snap("leaning out"); g.view = 2; g.orbit = Vector2(-2.2, .25); await wait(.8); await snap("passing outside")
	a.at = 2; a.to = 1; a.dest = 1; a.dir = -1; a.mode = "run"; a.s = P + 620.0; a.v = 8.0; to(P + 60.0, 0.0); s.brake = 1; s.regulator = 0; g.view = 0; g.yaw = 0; await wait(1.0); await snap("signal at stop, train coming"); g.view = 1; await wait(1.5); await snap("from the window"); await wait(12.0); await snap("later"); await wait(12.0); await snap("later 2")
	g.st.d.tips = true; get_tree().quit()
