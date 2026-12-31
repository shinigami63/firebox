extends Node
var g; var n := 0
func shot(c: Camera3D) -> void:
	for k in 2: await get_tree().process_frame
	c.current = true; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/ft%02d.jpg" % n, .92); n += 1
func low(f) -> float:     # height of the lowest foot bone above the ground it should stand on
	var o := 9.0; for b in ["foot.L", "foot.R", "toe.L", "toe.R"]: var i: int = f.sk.find_bone(b); if i >= 0: o = minf(o, (f.sk.global_transform * f.sk.get_bone_global_pose(i)).origin.y)
	return o
func sl2(d: Array) -> float: d.sort(); return d[d.size() / 2]
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true, true); await get_tree().create_timer(3.0).timeout; g.world.set_time(11.0, true); g.hud.visible = false; g.ui.visible = false; g.foot.layer.visible = false
	var c := Camera3D.new(); add_child(c); c.fov = 30
	print("bones ", range(g.foot.folk.values()[0].sk.get_bone_count()).map(func(i): return g.foot.folk.values()[0].sk.get_bone_name(i)) if "folk" in g.foot else "")
	for k in g.foot.folk: var f = g.foot.folk[k]; print(k, " pos ", f.global_position, " floor ", g.foot.floor_at(g.foot._loc(f.global_position))[0], " lowest foot ", low(f), " clip ", f.cur)
	for k in g.foot.folk:
		if k in ["clerk", "master", "banker"]: continue
		var f = g.foot.folk[k]; var p: Vector3 = f.global_position; c.global_position = p + f.global_basis.z * 4.2 + f.global_basis.x * 1.2 + Vector3(0, 1.0, 0); c.look_at(p + Vector3(0, .85, 0)); await shot(c); if n > 5: break
	for who in ["lady", "tom", "widow", "stan"]:
		var f := Folk.make(who, "idle"); g.foot.hold.add_child(f); f.set_amb(1.0); f.position = Vector3(-4, 0, 6.6); f.speed = 1.3; f.go([Vector3(9, 0, 6.6)]); var last := []; var ds := []; var sl := 0.0; var m := 0; f.set_process(false); for i in 20: f._process(1 / 30.0)
		for i in 60:
			f._process(1 / 30.0); var a: Vector3 = (f.sk.global_transform * f.sk.get_bone_global_pose(f.sk.find_bone("foot.L"))).origin; var b: Vector3 = (f.sk.global_transform * f.sk.get_bone_global_pose(f.sk.find_bone("foot.R"))).origin
			if last.size(): var st := 0 if a.y < b.y else 1; ds.append(Vector2([a, b][st].x - last[st].x, [a, b][st].z - last[st].z).length() * 30.0)
			last = [a, b]
			if i % 5 == 0 and i < 30: var p: Vector3 = f.global_position; c.fov = 34; c.global_position = p + f.global_basis.x * 4.2 + Vector3(0, .9, 0); c.look_at(p + Vector3(0, .85, 0)); await shot(c)
		print(who, " pace ", f._measure("walk"), " foot slides ", snappedf(sl2(ds), .01), " m/s while walking 1.3, low foot off floor ", snappedf(f.lift, .001)); f.queue_free()
	print("DONE"); get_tree().quit()
