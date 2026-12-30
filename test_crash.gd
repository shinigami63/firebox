extends Node
var g; var n := 0
func shot() -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/cr%02d.jpg" % n, .88); n += 1
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.st.fresh(); g.st.d.trips = 1; g.st.d.fireman = true; g.st.make_jobs(g.world.info.stations, 4); var a = OS.get_environment("CR").split(",") # job goods, s, speed m/s, burst
	var j = null; if a[0] == "coal" or a[0] == "ore": g.st.d.at = "highcrag"
	if a[0] == "logs": g.st.d.at = "pinegate"
	for tries in 60: g.st.make_jobs(g.world.info.stations, tries); for q in g.st.d.jobs: if q.g == a[0] and j == null: j = q
	if j == null: j = g.st.d.jobs[0]
	j.cars = 3; g.accept(j); await get_tree().create_timer(2.0).timeout; g.world.set_time(10.0, true); var off = float(a[1]) - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = float(a[2])
	g.tr.place(); await get_tree().process_frame; g._derail("Too fast for the curve", a.size() > 3); var t := 0.0; var nx := 0.0
	while g.ui.kind != "crash" and t < 25.0:
		await get_tree().process_frame; t += get_process_delta_time() / Engine.time_scale
		if t >= nx: nx += float(OS.get_environment("EV") if OS.get_environment("EV") else ".6"); await shot()
	await get_tree().create_timer(.6).timeout; await shot(); print("shots ", n, " t ", snappedf(t, .1), " parts ", g.tr.steam.parts); get_tree().quit()
