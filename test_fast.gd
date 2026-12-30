extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.set_physics_process(false); g.set_process(false); g.st.fresh(); g.st.make_jobs(g.world.info.stations, 4)
	var T = g.world.track.length; var best := 0.0; var bs := 0.0; var slow := 0
	for i in range(40, int(T) - 40, 20): 
		if g.limit_at(i) == 45: slow += 20
		if g.world.track.curve_at(i) > best and not g.town_at(i): best = g.world.track.curve_at(i); bs = i
	print("sharpest curve %.0f m radius at %.0f, %d m of line at 45" % [1 / best, bs, slow])
	for c in [[bs - 150, 60.0], [bs - 150, 72.0], [bs - 150, 90.0], [150.0, 48.0]]:
		g.mode = "title"; g.derailed = false; g.accept(g.st.d.jobs[0] if g.st.d.jobs.size() else {}); for i in 30: await get_tree().process_frame
		var off = c[0] - g.tr.s_front(); for q in g.tr.con.veh: q.s += off
		var c0 = g.st.d.cash; g.rough = 0.0; g.side_g = 0.0; var mx := 0.0; g.fine_t = 0.0; g.town_t = 0.0
		for i in 360:
			for q in g.tr.con.veh: q.v = c[1] / 3.6
			g._physics_process(1 / 30.0); mx = maxf(mx, g.side_g); if g.derailed: break
		print("%d km/h from %d: side force %.2f rough %.2f derailed %s money %d said '%s'" % [c[1], c[0], mx, g.rough, g.derailed, g.st.d.cash - c0, g.hud.toast]); g.st.d.job = null; g.st.make_jobs(g.world.info.stations, 4); g.ui.close()
	get_tree().quit()
