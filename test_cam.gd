extends Node
# The camera behind him, through a whole town: how often and how hard does it jump, and is it ever inside something
func _ready():
	seed(4); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://bones.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; var F = g.foot; var T: Dictionary = g.world.towns.town("millbrook"); g.world.set_time(9.0); F.pos = Vector2(-20, T.zs); F.gy = F.floor_at(F.pos)[0]; g.world.update(1.0, F.wp(), 9999); for i in 40: F.tf.tick = 0.0; await get_tree().process_frame
	var jumps := 0; var worst := 0.0; var bad := 0; var hid := 0; var n := 0; var us := 0; var was := 9.0; var close := 0
	for i in 6000:
		if i % 300 == 0: F.pos = Vector2(randf_range(T.x0, T.x1), T.zs + randf_range(-5, 5)) if i % 900 else Vector2(randf_range(-60, 60), randf_range(3, 7)); F.yaw = randf() * TAU; F.gy = g.world.height(F.wp().x, F.wp().z) + 1.0; F.gy = F.floor_at(F.pos)[0]; if F.floor_at(F.pos)[1]: F.pos = F._nearest(F.pos); F.cam_t = Transform3D(); was = 99.0
		if i % 40 == 0: F.stick = Vector2.from_angle(randf() * TAU) * randf_range(.3, 1.0)
		F.yaw += sin(i * .02) * .02; F.pitch = sin(i * .013) * .5; await get_tree().process_frame
		var t0 := Time.get_ticks_usec(); F._behind(Transform3D(), .001, false); us += Time.get_ticks_usec() - t0; n += 1
		if was < 50.0: var d: float = absf(F.dist - was); worst = maxf(worst, d); jumps += 1 if d > .5 else 0
		was = F.dist; bad += 0 if F._clear(F.cam_t.origin) else 1; hid += 0 if F.me.visible else 1; close += 1 if F.dist < 1.0 else 0
	print("frames ", n, "  camera jumps over half a metre ", jumps, " worst ", snappedf(worst, .01), "  inside something ", bad, "  he is hidden ", hid, "  closer than a metre ", close, "  cost ", us / n, " us"); print("DONE"); get_tree().quit()
