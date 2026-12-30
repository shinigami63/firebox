extends Node
# Speed test, only runs when a marker file is present on the phone.
func _ready() -> void:
	var g = get_parent(); g.set_meta("bench", 1); await get_tree().create_timer(2).timeout; var rid := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); Engine.max_fps = 0; var w = g.world; g.st.path = "user://test_save.json"; g.st.fresh(); g.st.make_jobs(w.info.stations, 4); g.accept(g.st.d.jobs[2]); await get_tree().create_timer(6).timeout; g.hush(); var s = g.tr.steam; s.brake = 0; s.brake_cyl = 0; s.reverser = .8; s.regulator = .5
	g.set_process(true)
	for spot in [[2720.0, 2, 0.0], [330.0, 2, 0.0]]:
		var off: float = spot[0] - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = 0.0
		s.regulator = 0.0; s.brake = 1.0; g.view = spot[1]; g.yaw = spot[2]; g.side_cam = Vector3.ZERO; await get_tree().create_timer(2).timeout; var vw := int(spot[0])
		for nm in ["base", "msaa2", "msaa", "trees", "treesh", "shadow", "terrain", "grass", "train", "hud", "sky", "far", "rails", "props", "base2"]:
			_tg(g, w, nm, false); await get_tree().create_timer(.6).timeout; var c := 0.0; var gp := 0.0; var su := 0.0; var n := 0; var t0 := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t0 < 1000: await get_tree().process_frame; c += RenderingServer.viewport_get_measured_render_time_cpu(rid); gp += RenderingServer.viewport_get_measured_render_time_gpu(rid); su += RenderingServer.get_frame_setup_time_cpu(); n += 1
			print("BENCH %d no-%s fps %.1f cpu %.1f gpu %.1f draws %d prims %dk scale %.2f" % [vw, nm, n / 1.0, c / n, gp / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, get_viewport().scaling_3d_scale]); _tg(g, w, nm, true)
	print("BENCH done"); g.mode = "x"; get_tree().quit()
func _tg(g, w, n: String, on: bool) -> void:
	match n:
		"time": w.set_meta("freeze", not on)
		"msaa2": get_viewport().msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_2X
		"treesh": for k in w.trees: for m in w.trees[k].nodes: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on and w.trees[k].get("sh", false) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"scale56": get_viewport().scaling_3d_scale = g.scale3 if on else .56
		"scale85": get_viewport().scaling_3d_scale = g.scale3 if on else .85
		"all": 
			w.visible = on
			for c in w.prop_nodes + g.tr.nodes: c.visible = on
		"3d": get_viewport().disable_3d = not on
		"adjust": w.env.adjustment_enabled = on
		"fog": w.env.fog_enabled = on
		"light": g.tr.fire_light.visible = on; g.tr.head.visible = on
		"grass": w.grass.visible = on
		"trees": for k in w.trees: for m in w.trees[k].nodes: m.transparency = 0.0; m.visible = on and w.trees[k].vis
		"terrain": for c in w.chunks: c.visible = on
		"rails": for c in w.rail_nodes: c.visible = on
		"props": for c in w.prop_nodes: c.visible = on
		"train": for c in g.tr.nodes: c.visible = on
		"shadow": w.sun.shadow_enabled = on
		"glow": w.env.glow_enabled = on
		"msaa": get_viewport().msaa_3d = Viewport.MSAA_4X if on else Viewport.MSAA_DISABLED
		"smoke": g.tr.smoke.amount_ratio = 1.0; g.tr.smoke.process_mode = Node.PROCESS_MODE_INHERIT; g.tr.set_meta("nosmoke", not on)
		"far": w.far_node.visible = on
		"hud": g.hud.visible = on
		"sky": w.env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR
