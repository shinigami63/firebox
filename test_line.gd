extends Node
# Traffic on the single line: other trains, hired drivers, signals, waiting, running a red signal, two engines.
var g
func ok(n, c) -> void: print("PASS " if c else "FAIL ", n)
func wait(t) -> void: await get_tree().create_timer(t).timeout
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://test_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.set_physics_process(false); g.start(true); await wait(2.5); var T = g.traffic; var d = g.st.d
	d.cash = 9000.0; g.buy_second(); g.buy_second(); ok("two more engines", d.fleet.size() == 2)
	g.hire(d.looking[0]); ok("hired, and put on an engine", d.crew.size() == 1 and d.fleet[0].crew != ""); d.fleet[0].b = "highcrag"; g.fleet_run(d.fleet[0], true); ok("running", T.ag.size() == 2)
	var bad := 0; var both := 0; var runs := 0; var c0 = d.cash - d.loan
	for i in 60 * 60 * 3:       # three hours of play
		T.sim(1.0); var sec := {}
		for a in T.ag:
			if a.mode in ["run", "back", "broken"]: runs += 1; var k = mini(a.at, a.to); if sec.has(k): bad += 1
			if a.mode in ["run", "back", "broken"]: sec[mini(a.at, a.to)] = 1
		var at := {}
		for a in T.ag:
			if not a.mode in ["run", "back", "broken"]: if at.has(a.at * 2 + a.trk): both += 1
			if not a.mode in ["run", "back", "broken"]: at[a.at * 2 + a.trk] = 1
	var e = d.fleet[0]; print("   in 3 h: trips %d earned %d condition %.2f money %+d, moving %d%% of the time" % [e.trips, e.earned, e.cond, d.cash - d.loan - c0, runs * 100 / (60 * 60 * 3)]); print("   ", d.news.slice(0, 4))
	ok("never two trains in one section", bad == 0); ok("never two trains on one passing track", both == 0); ok("hired driver earns", e.trips > 2 and e.earned > 0)
	# you want to leave but the line ahead is taken
	var a = T.ag[0]; a.at = 1; a.to = 0; a.dest = 0; a.dir = -1; a.mode = "run"; a.s = 2200.0; a.v = 8.0; a.kinds = [{kind = "loco"}, {kind = "tender"}, {kind = "boxcar"}]; a.len = 32.0; T.ag[1].at = 2; T.ag[1].mode = "load"; T.ag[1].t = 9e9
	d.jobs = []; d.at = "millbrook"; g.st.make_jobs(g.world.info.stations, 4); var up; for j in d.jobs: if j.up: up = j
	d.couple = g.st.can_couple(); var ci = d.couple; print("   couple ", ci); g.accept(up); await wait(2.5); g.board(); await wait(2.5); ok("in the cab with two engines", g.mode == "drive" and g.tr.double() == (ci >= 0)); await get_tree().process_frame
	for i in 5: g._physics_process(1 / 30.0)
	ok("signal at stop, can wait", g.hud.sig_d > 0 and g.action_id == "waitline"); g.wait_line(); await wait(2.5); await get_tree().process_frame; await get_tree().process_frame; ok("line clear after waiting", not T.red(450.0, 1)); print("   ", g.hud.toast)
	# two engines pull
	var s = g.tr.steam; s.brake = 0; s.reverser = .78; s.regulator = .8; s.psi = 145.0; s.fire = 220.0
	for i in 30 * 60: s.psi = 145.0; g._physics_process(1 / 30.0); g.tr.animate(1 / 30.0)
	print("   after 60 s: speed %.1f m/s, te %d + %d N, second psi %d" % [g.tr.con.speed(), s.te, g.tr.con.te2, g.tr.steam2.psi if g.tr.steam2 else 0]); ok("second engine pulls", ci < 0 or g.tr.con.te2 > 4000.0)
	# meet a train head on inside the section: it stops and backs away
	for q in g.tr.con.veh: q.v = 6.0
	a.at = 1; a.to = 0; a.dest = 0; a.dir = -1; a.mode = "run"; a.v = 8.0; a.s = g.tr.s_front() + 420.0; a.hold = 0.0; s.regulator = 0; s.brake = 1.0
	for i in 30 * 40: g._physics_process(1 / 30.0)
	print("   met: gap %.0f, their mode %s, v %.1f, mine %.1f" % [a.s - g.tr.s_front(), a.mode, a.v, g.tr.con.speed()]); ok("no crash when both brake", g.mode == "drive" and a.mode in ["back", "wait", "run"])
	a.mode = "run"; a.s = g.tr.s_front() + 60.0; a.v = 0.0; for q in g.tr.con.veh: q.v = 11.0
	s.brake = 0; for i in 30 * 12: if g.mode == "drive": g._physics_process(1 / 30.0)
	ok("ramming a train is a wreck", g.mode == "crash"); print("END"); get_tree().quit()
