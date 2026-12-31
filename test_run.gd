extends Node
# Plays whole trips without drawing: a simple driver that uses only the player's controls.
var SK := OS.get_environment("SK"); var rest := 0; var waits := 0; var g; var ev := {}; var tm := [0, 0, 0]
func drive(j) -> Dictionary:
	g.accept(j); await get_tree().create_timer(3.0).timeout
	if g.mode == "foot": g.board(); await get_tree().create_timer(3.0).timeout
	for i in 60: await get_tree().physics_frame
	var s = g.tr.steam; var t := 0.0; var minp := 999.0; var mxv := 0.0; var shov := 0; var st0 = g.st.d.cash; s.brake = 0; s.reverser = .8
	while g.mode == "drive" and t < 3200:
		if g.derailed: break
		for k in 15:
			var a0 = Time.get_ticks_usec(); g._physics_process(1 / 30.0); var a1 = Time.get_ticks_usec(); (g.tr.animate(1 / 30.0) if not SK.contains("a") else null); var a2 = Time.get_ticks_usec(); (g.sound.update(1 / 30.0) if not SK.contains("s") else null); var a3 = Time.get_ticks_usec(); tm[0] += a1 - a0; tm[1] += a2 - a1; tm[2] += a3 - a2
			if g.tr.shovel_t > 0: g.tr.shovel_t -= 1 / 30.0
		var u0 := Time.get_ticks_usec()
		t += .5; var v = g.tr.con.speed(); var nx = g.next_station(); var lim = g.limit_at(g.tr.s_front()) / 3.6 - .8; var dist = nx.dist - 6.0; var stopv = sqrt(maxf(0, 2 * .28 * dist)); var tgt = minf(lim, stopv); var gr = g.world.track.grade_at(g.tr.s_front() + 60 * g.tr.dir()) * g.tr.dir()
		for a in [150, 350, 600]: tgt = minf(tgt, sqrt(pow(g.limit_at(g.tr.s_front() + a * g.tr.dir()) / 3.6, 2) + 2 * .2 * a))
		if g.hud.sig_d > 0.0: tgt = minf(tgt, sqrt(maxf(0.0, 2 * .28 * (g.hud.sig_d - 25.0))))
		if g.action_id == "waitline": g._press("action"); await get_tree().create_timer(2.2).timeout; waits += 1
		s.regulator = clampf((tgt - v) * .6 + clampf(gr * 25, 0, .8), 0, 1) if v < tgt else 0.0; s.reverser = clampf(.78 - v * .05, .28, .78); s.brake = clampf((v - tgt - .4) * .5, 0, 1) if v > tgt + .4 else 0.0; if dist < 4: s.regulator = 0; s.brake = 1
		s.sand = v < 3 and gr > .008; if s.fire + s.fresh < 235 and s.fresh < 24: if g.tr.shovel(): shov += 1
		s.injector = s.water < .62; s.blower = s.psi < 90
		minp = minf(minp, s.psi); mxv = maxf(mxv, v); if g.saying != "": ev[g.saying] = int(ev.get(g.saying, 0)) + 1; g.hush()
		if g.action_id == "arrive": g._press("action")
		if int(t) % 200 == 0 and fmod(t, 1) == 0: print("    t ", t, " s ", int(g.tr.s_front()), " v ", snappedf(v, .1), " psi ", int(s.psi), " ms ", Time.get_ticks_msec(), " ", ev); var u1 := Time.get_ticks_usec(); await get_tree().process_frame; print("      frame ms ", (Time.get_ticks_usec() - u1) / 1000, " rest ms ", rest / 1000, " sim ms ", tm)
		rest += Time.get_ticks_usec() - u0
	return {min = snappedf(t / 60, .1), arrived = g.mode == "result", minpsi = int(minp), maxkmh = int(mxv * 3.6), shovels = shov, cash = int(g.st.d.cash - st0), late = j.mins * 60 < t, s = int(g.tr.s_front()), rough = snappedf(g.rough, .01), waits = waits, comfort = int(g.comfort), kind = g.ui.kind}
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.set_physics_process(false); g.set_process(false); g.start(true, OS.get_environment("HIRED") == "1"); for i in 60: await get_tree().process_frame
	if OS.get_environment("ENG") != "": g.st.d.eng = OS.get_environment("ENG"); g.st.d.own = true; g.st.apply(g.tr.steam); g._stand(); g.st.make_jobs(g.world.reach(g.st.d.at))
	for n in int(OS.get_environment("TRIPS") if OS.get_environment("TRIPS") != "" else "5"):
		var jobs = g.st.d.jobs; var j = jobs[mini(n % 3, jobs.size() - 1)]; var tn = j.cars * (j.t + g.tare(g.st.GOODS[j.g].car)); if OS.get_environment("TO") != "": j = g.st._job("goods", g.station(g.st.d.at), g.station(OS.get_environment("TO").split(",")[n]), RandomNumberGenerator.new()); j.cars = mini(j.cars, 2)
		elif j.up and tn > g.st.pull_limit(): j = jobs[0]; tn = j.cars * (j.t + g.tare(g.st.GOODS[j.g].car))
		var r = await drive(j); print("%s %s>%s %d cars %dt pay %d limit %dmin -> %s" % [j.g, j.from, j.to, j.cars, tn, j.pay, j.mins, r]); if not r.arrived: break
		g.enter_office(); g.ui.close(); g.fill_up(); if g.st.d.cash > 300 and not g.st.d.fireman and n > 2: g.buy("fireman", 120)
		if g.st.d.cash > 700 and not g.st.has("tubes"): g.buy("tubes", 650)
		if g.st.d.own and g.repair_cost() < g.st.d.cash * .5: g.repair()
		if g.st.d.own: g.oil_round()
		print("   parts ", g.st.d.parts, " oil ", snappedf(g.st.d.oil, .01)); print("   cash %d loan %d cond %.2f day %d rep %d lim %d" % [g.st.d.cash, g.st.d.loan, g.tr.steam.condition, g.st.d.day, g.st.d.rep, g.st.pull_limit()]); for i in 20: await get_tree().process_frame
	print("advice heard: ", ev.keys()); g.st.save(); print("reload ok ", g.st.load_(), " cash ", int(g.st.d.cash)); get_tree().quit()
