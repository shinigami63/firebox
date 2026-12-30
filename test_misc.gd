extends Node
var g
func ok(n, c) -> void: print("PASS " if c else "FAIL ", n)
func step(sec: float) -> void: for i in int(sec * 30): g._physics_process(1 / 30.0)
func wait(n := 40) -> void: for i in n: await get_tree().process_frame
func call_(id) -> void:
	await wait(5)
	for q in g.rescues(): if q.id == id: ok("  %s offered" % id, q.on); g.rescue(q)
	await get_tree().create_timer(2.5).timeout; g.hush()
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.st.fresh(); g.st.make_jobs(g.world.info.stations, 4); g.set_physics_process(false); var s = g.tr.steam
	g.accept(g.st.d.jobs[1]); await wait(); await get_tree().create_timer(3.5).timeout; ok("in the cab", g.mode == "drive")
	# out of fire and water
	g.hush(); s.fire = 0; s.fresh = 0; s.heat = .02; s.psi = 10; s.tender_coal = 0; s.tender_water = 0; s.water = .2; s.brake = 1; step(20); ok("no steam: engine says trouble", g.trouble); var c0 = g.st.d.cash; await call_("supply"); step(5); print("   coal %d water %d psi %d cost %d" % [s.tender_coal, s.tender_water, s.psi, c0 - g.st.d.cash]); ok("supply crew refills", s.tender_coal > 300 and s.tender_water > 2000 and s.psi > 60)
	# boiler run dry
	s.water = .001; s.fire = 220; s.heat = .9; s.injector = false; s.psi = 140; s.regulator = 0; step(60); ok("dry boiler blows the plug", s.plug_blown); g._keep(); await call_("mechanic"); step(3); await get_tree().create_timer(3.0).timeout; print("   mode ", g.mode, " modal ", g.modal, " kind ", g.ui.kind, " fade ", g.fade.visible); print("   plug ", s.plug_blown, " psi ", s.psi, " water ", s.water, " fire ", s.fire, " broken ", s.broken); ok("mechanic fixes it", not s.plug_blown and s.psi > 50)
	# stuck on the hill
	var off = 9000.0 - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = 0.0
	s.psi = 60; s.brake = 0; s.regulator = 0; s.reverser = .8; await call_("helper"); var p0 = g.tr.s_front(); s.regulator = .3; step(60); print("   moved %d m, speed %.1f" % [g.tr.s_front() - p0, g.tr.con.speed()]); ok("helper engine pushes uphill", g.tr.s_front() - p0 > 60)
	# save in the middle, load again
	s.broken = true; g._keep(); var at = g.tr.s_front(); var psi = s.psi; var cash = g.st.d.cash; g.to_title(); await wait(); ok("load", g.st.load_()); g.start(false); await get_tree().create_timer(2.5).timeout; ok("back at the same place", absf(g.tr.s_front() - at) < 1.0 and g.mode == "drive"); ok("same steam, money and fault", absf(s.psi - psi) < 3 and g.st.d.cash == cash and s.broken)
	# the advisor speaks up when he should
	g.rescue({id = "mechanic", name = "Mechanic", cost = 0.0}); await get_tree().create_timer(2.5).timeout; g.said.clear(); g.hush(); g.vq.clear(); s.water = .30; s.injector = false; s.plug_blown = false; s.fire = 200; step(1); ok("warns about low water", g.said.has("water")); g.hush(); s.water = .12; step(1); ok("warns about very low water", g.said.has("water_crit")); g.hush(); s.water = .7
	for q in g.tr.con.veh: q.v = 21.0
	s.regulator = 1.0; s.brake = 0.0; for k in 10:
		for q in g.tr.con.veh: q.v = 21.0
		step(.5); g.hush()
	ok("tells you to slow down", g.said.has("fast"))
	# water tower and coal stage at Pinegate
	for kk in [["water", 92.0], ["coal", -82.0]]:
		var pq = g.station("pinegate"); off = pq.s + kk[1] - g.tr.con.veh[1].s; for q in g.tr.con.veh: q.s += off; q.v = 0.0
		s.regulator = 0; s.brake = 1; s.brake_cyl = 1; s.tender_water = 1500.0; s.tender_coal = 300.0; g.derailed = false; g.mode = "drive"; step(.3); ok(kk[0] + " offered: " + g.action, g.action_id == kk[0]); g._press("action"); step(3); print("   half way ", s.tender_water, " ", s.tender_coal, " spout ", g.world.spouts["pinegate"].rotation.z); step(8); ok(kk[0] + " filled", (s.tender_water / s.water_cap if kk[0] == "water" else s.tender_coal / s.coal_cap) > .98 and g.serving == "")
	# the train steps back while Amos talks
	g.say("approach", true); for k in 60: g.sound.update(1 / 30.0)
	var bi = AudioServer.get_bus_index("World"); var dd = AudioServer.get_bus_volume_db(bi); g.hush(); for k in 120: g.sound.update(1 / 30.0)
	print("   talking %.1f dB, silent %.1f dB" % [dd, AudioServer.get_bus_volume_db(bi)]); ok("train quieter under the voice", dd < -10 and AudioServer.get_bus_volume_db(bi) > -1)
	# give up
	g.give_up(); await get_tree().create_timer(2.5).timeout; ok("give up returns to the office", g.mode == "foot" and g.st.d.job == null and g.st.d.jobs.size() > 0)
	# every screen opens
	for m in [["office", "jobs"], ["office", "garage"], ["office", "bank"], ["office", "books"], ["office", "advisor"]]: g.ui.office(m[1]); await wait(3); ok("screen " + m[1], g.ui.root.get_child_count() > 0)
	# hired: no garage bills, then a ruined owner drives for wages
	g.st.d.loan = 9000.0; g.st.d.cash = 0.0; g.enter_office(); ok("ruin makes you a hired driver", not g.st.d.own); for m in ["jobs", "garage", "bank", "books", "advisor"]: g.ui.office(m); await wait(3); ok("hired screen " + m, g.ui.root.get_child_count() > 0)
	# contract: negotiate, sign, deliver it all
	g.st.fresh(); g.st.d.rep = 40.0; g.world.day = 1; g.enter_office(); await wait(5); ok("standing on the platform", g.foot.on and g.st.d.offer != null)
	var o = g.st.d.offer; var p0c = o.pay; g.ask("price"); g.ask("time"); g.ask("adv"); print("   price %d -> %d, days %d, advance %d, patience %d" % [p0c, g.st.d.offer.pay, g.st.d.offer.days, g.st.d.offer.adv, g.st.d.offer.patience]); g.sign_contract(); var c = g.st.d.contract; ok("contract signed", c != null and g.st.d.jobs[0].get("contract", false))
	var rep0 = g.st.d.rep
	for k in int(c.n): g.st.d.at = c.from; g.st.make_jobs(g.world.info.stations); g.st.d.job = g.st.d.jobs[0].duplicate(); g.st.d.job.left = 5.0; g.rough = 0.0; g.arrive(); g.ui.close()
	ok("contract completed and paid", g.st.d.contract == null and g.st.d.rep > rep0 + 5 and g.st.d.last_done == "contract")
	g.st.make_offer(g.world.info.stations); g.sign_contract(); g.st.d.day = int(g.st.d.contract.due) + 1; var cc = g.st.d.cash - g.st.d.loan; g.contract_check(); ok("missed contract costs money", g.st.d.contract == null and g.st.d.cash - g.st.d.loan < cc)
	for k in 6: g.st.make_jobs(g.world.info.stations); var jj = g.st.d.jobs[0]; g.haggle(jj)
	ok("haggling keeps the job list valid", g.st.d.jobs.size() >= 3)
	print("END"); get_tree().quit()
