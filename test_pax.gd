extends Node
# A passenger run: tickets, prices, boarding, a stop on the way, comfort, a missed stop.
var g; var i := 0; var pics := OS.get_environment("PICS") == "1"
func ok(n, c) -> void: print("PASS " if c else "FAIL ", n)
func wait(t) -> void: await get_tree().create_timer(t).timeout
func snap(n: String) -> void:
	if not pics: return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/x%02d.jpg" % i, .9); print(i, " ", n); i += 1
func to(s: float, v := 0.0) -> void: var off: float = s - g.tr.s_front(); for q in g.tr.con.veh: q.s += off * 1.0; q.v = v
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://test_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true); await wait(2.5); g.hush(); g.vq.clear(); var d = g.st.d; g.world.set_time(10.0, true)
	d.cash = 9000.0; for c in ["third", "third", "second", "first"]: g.buy("coach_" + c, 100)
	ok("four coaches", g.st.coaches() == 4); g.hush(); var j = d.jobs[0]; for q in d.jobs: if q.g == "people" and q.to == "highcrag": j = q
	ok("sells tickets and stops on the way", j.g == "people" and j.stops.size() == 1 and j.pax.n > 40); print("   ", j.pax, " pay ", j.pay, " mins ", j.mins)
	var row := []
	for m in [.6, .8, 1.0, 1.3, 1.6]: d.fares.third = m; row.append("%.1f: %d%% -> $%d" % [m, int(g.st.fill("third") * 100), int(g.st.fill("third") * 56 * .32 * 11 * m)])
	d.fares.third = 1.0; print("   third class coach by price: ", row); g.foot.talk("clerk"); await wait(1.5); await snap("prices"); g.foot.leave(); g.ui.solo = ""; g.ui.office("trains"); await wait(.5); await snap("trains empty"); d.cash = 5000; g.buy_second(); g.hush(); await wait(.4); await snap("trains"); g.hire(d.looking[0]); g.hush(); await wait(.4); await snap("hired"); g.fleet_run(d.fleet[0], true); g.hush(); await wait(.4); await snap("running"); g.ui.close()
	g.foot.pos = Vector2(8.0, 7.6); g.foot.yaw = .5; g.accept(j); await wait(2.6); g.hush(); await snap("boarding 1"); await wait(1.6); await snap("boarding 2"); await wait(2.0); await snap("boarding 3")
	g.board(); await wait(2.5); g.hush(); ok("driving with passengers", g.mode == "drive"); var s = g.tr.steam; var P = g.station("pinegate").s
	for a in g.traffic.ag: a.mode = "load"; a.t = 9e9
	to(P - 90.0, 5.0); g.view = 0; await wait(1.0); await snap("coming in"); to(P + 40.0, 0.0); s.brake = 1.0; await wait(.6); ok("can open the doors", g.action_id == "stop"); var p0 = g.st.d.job.pay; g._press("action"); await wait(2.5); await snap("doors 1"); await wait(2.5); await snap("doors 2"); await wait(2.5); await snap("doors 3"); await wait(4.5); ok("money from new passengers, stop done", g.st.d.job.pay > p0 and g.st.d.job.stops.is_empty() and g.view == 0)
	var c0 = g.comfort; to(P + 900.0, 14.0); s.brake = 1.0; await wait(3.0); print("   comfort after a full brake: %.0f -> %.0f" % [c0, g.comfort]); ok("hard braking hurts comfort", g.comfort < c0 - 4.0)
	to(g.station("highcrag").s + 30.0, 0.0); s.brake = 1.0; await wait(.8); g._press("action"); await wait(3.0); await snap("arrival"); await wait(4.5); ok("arrived", g.mode == "result"); await snap("result")
	g.enter_office(); await wait(.5); var ex = null; for q in g.st.d.jobs: if q.g == "people" and q.to == "millbrook": ex = q
	g.accept(ex); await wait(2.5); g.board(); await wait(2.5); var p1 = g.st.d.job.pay; to(P - 130.0, 9.0); await wait(1.0); ok("driving past a stop costs you", g.st.d.job.pay < p1 and int(g.st.d.job.get("missed", 0)) == 1)
	print("END"); get_tree().quit()
