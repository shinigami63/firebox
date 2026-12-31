extends Node
# Drives itself so the running game can be recorded and checked. Only with a marker file.
func _ready() -> void:
	var g = get_parent(); g.set_meta("demo", 1); RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true); await get_tree().create_timer(1.0).timeout; g.st.path = "user://test_save.json"; print("DEMO begin"); g.start(true); await get_tree().create_timer(5.0).timeout; g.hush(); g.st.d.trips = 1
	# walk along the platform, into the building, talk to everyone, back to the engine
	var F = g.foot; print("DEMO foot"); var way := [Vector2(12, 3.4), Vector2(0, 5.4), Vector2(-7.6, 7.4), Vector2(-7.6, 9.8), Vector2(-6.2, 11.2)]
	for w in way:
		while F.pos.distance_to(w) > .3:
			var v: Vector2 = (w - F.pos).normalized(); F.yaw = lerp_angle(F.yaw, atan2(-v.x, -v.y), .10); F.stick = Vector2(0, -1); await get_tree().process_frame
	F.stick = Vector2.ZERO; F.talk("clerk"); await get_tree().create_timer(9.0).timeout; F.leave(); await get_tree().create_timer(.6).timeout
	F.pos = Vector2(-10.6, 10.6); F.yaw = PI * .75; await get_tree().create_timer(1.5).timeout; F.pos = Vector2(-12.2, 12.0); F.talk("master"); await get_tree().create_timer(9.0).timeout; F.leave(); F.pos = Vector2(.3, 11.2); F.talk("banker"); await get_tree().create_timer(7.0).timeout; F.leave()
	F.pos = F.cab_point() + Vector2(4.5, 3.0); F.talk("mech"); await get_tree().create_timer(7.0).timeout; F.leave(); g.accept(g.st.d.jobs[2]); await get_tree().create_timer(2.5).timeout; g.board(); await get_tree().create_timer(2.5).timeout; g.hush(); print("DEMO drive")
	var s = g.tr.steam; g.orbit = Vector2(2.4, .2); s.brake = 0; s.brake_cyl = 0; s.reverser = .8; s.regulator = .8; s.psi = 145; print("DEMO [start"); g.hud.look = Vector2.ZERO
	# a plain drive: nothing is switched off, no jumps except one change of place
	for vv in [[0, 0.0, 5.0], [2, 0.0, 5.0], [0, -1.2, 4.0], [3, 0.0, 4.0]]: g.view = vv[0]; g.yaw = vv[1]; await get_tree().create_timer(vv[2]).timeout
	var off: float = 2350.0 - g.tr.s_front(); for q in g.tr.con.veh: q.s += off; q.v = 14.0
	s.regulator = .7; s.reverser = .45; s.fire = 230; g.view = 0; g.yaw = 0.0; g.side_cam = Vector3.ZERO; g._log("DEMO forest"); g._press("shovel")
	for vv in [[0, 0.0, 9.0], [0, -1.1, 9.0], [2, 0.0, 14.0], [3, 0.0, 14.0], [1, 0.0, 8.0], [4, 0.0, 7.0], [0, 1.1, 6.0]]:
		g.view = vv[0]; g.yaw = vv[1]; g.orbit = Vector2(2.4, .2); s.psi = maxf(s.psi, 130.0); s.water = maxf(s.water, .6); await get_tree().create_timer(vv[2]).timeout
	g._log("DEMO done"); g.mode = "x"; get_tree().quit()
