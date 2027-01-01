extends Node
func _ready():
	seed(4); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://bones.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; var F = g.foot; var T: Dictionary = g.world.towns.town("millbrook"); g.world.set_time(9.0); F.pos = Vector2(-20, T.zs); F.gy = F.floor_at(F.pos)[0]; g.world.update(1.0, F.wp(), 9999); for i in 40: F.tf.tick = 0.0; await get_tree().process_frame
	for mode in ["street walk", "hall"]:
		if mode == "hall": F.pos = Vector2(-7, 10.4); F.gy = F.floor_at(F.pos)[0]
		var a := 0; var b := 0; var c := 0; var n := 0
		for i in 150:
			F.stick = Vector2(0, -.7); await get_tree().process_frame; var t0 := Time.get_ticks_usec(); F.me.tick(.03); var t1 := Time.get_ticks_usec(); F._behind(Transform3D(), .03, false); var t2 := Time.get_ticks_usec(); F.floor_at(F.pos); var t3 := Time.get_ticks_usec(); a += t1 - t0; b += t2 - t1; c += t3 - t2; n += 1
		print(mode, " body ", a / n, " us, camera ", b / n, " us, floor_at ", c / n, " us, nb ", F.nb.size(), " dist ", F.dist)
	print("DONE"); get_tree().quit()
