extends Node
# Speed test on the phone, only when a marker file is there: goes to the heaviest places, measures, and takes a picture of each.
const OUT := "/storage/emulated/0/Android/data/com.shinigami63.firebox/files/"
var g; var w; var rid; var only := ""
func log_(t: String) -> void: g._log(t)
func at(tn: String, x: float, z: float, a: float) -> void:
	var T: Dictionary = w.towns.town(tn); var p: Vector3 = T.base * Vector3(x, 0, z); g.foot.pos = g.foot._loc(p); g.foot.gy = g.foot.floor_at(g.foot.pos)[0]; g.foot._try(g.foot.pos); g.foot.yaw = T.base.basis.get_euler().y + a - g.foot.base.basis.get_euler().y; g.foot.pitch = -.04
func inside(tn: String, m: String, l: Vector3) -> void:
	for q in w.towns.town(tn).b: if q.m == m: g.foot.pos = g.foot._loc(q.t * l); g.foot.gy = g.foot.floor_at(g.foot.pos)[0]; g.foot._try(g.foot.pos); g.foot.yaw = q.t.basis.get_euler().y - g.foot.base.basis.get_euler().y; return
func train(s: float, v: int) -> void:
	var off: float = s - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = 0.0
	g.view = v; g.side_cam = Vector3.ZERO; g.tr.steam.brake = 1.0
func measure(nm: String, load_t := 9.0) -> void:
	var t1 := Time.get_ticks_msec(); while Time.get_ticks_msec() - t1 < load_t * 1000.0: await get_tree().process_frame
	var c := 0.0; var gp := 0.0; var n := 0; var worst := 0.0; var t0 := Time.get_ticks_usec(); var last := t0
	while Time.get_ticks_usec() - t0 < 5000000: await get_tree().process_frame; var now := Time.get_ticks_usec(); worst = maxf(worst, (now - last) / 1000.0); last = now; c += RenderingServer.viewport_get_measured_render_time_cpu(rid); gp += RenderingServer.viewport_get_measured_render_time_gpu(rid); n += 1
	log_("BENCH %-12s fps %.1f worst %.0f ms  cpu %.1f gpu %.1f draws %d prims %dk scale %.2f size %s mem %d MB" % [nm, n / 5.0, worst, c / n, gp / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, get_viewport().scaling_3d_scale, get_viewport().size, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(OUT + "b_%s.jpg" % nm, .85)
func _ready() -> void:
	g = get_parent(); w = g.world; await get_tree().create_timer(2).timeout; rid = get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED); g.st.path = "user://test_save.json"; only = FileAccess.get_file_as_string(OUT + "bench.txt").strip_edges(); log_("BENCH start %s %s" % [Time.get_datetime_string_from_system(), only])
	g.start(true, true); await get_tree().create_timer(4).timeout; g.hush(); w.set_time(10.0, true)
	var L := {"platform": func(): pass, "street": func(): at("millbrook", -52, 62, -PI / 2), "saloon": func(): inside("millbrook", "saloon", Vector3(0, 0, 3.6)), "port": func(): at("port", -60, 62, -PI / 2), "forest": func(): at("fern", 60, 30, 1.0), "desert": func(): at("red", 40, 90, .5), "night": func(): w.set_time(21.5, true); at("millbrook", 30, 62, PI / 2)}
	for k in L: if only == "" or only.contains(k): L[k].call(); await measure(k)
	w.set_time(10.0, true); var j: Dictionary = g.st._job("goods", w.reach("millbrook")[3], w.reach("millbrook")[5], RandomNumberGenerator.new()); g.accept(j); await get_tree().create_timer(4).timeout; g.board(); await get_tree().create_timer(4).timeout; g.hush()
	for q in [["cab", w.off + 2720.0, 0], ["chase", w.off + 5000.0, 2], ["mountain", 47000.0, 2], ["coast", 3000.0, 2]]: if only == "" or only.contains(q[0]): train(q[1], q[2]); await measure(q[0])
	log_("BENCH done"); get_tree().quit()
