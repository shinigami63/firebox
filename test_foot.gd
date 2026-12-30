extends Node
# Walks around a station, talks to everybody and photographs what the player sees.
var g; var i := 0
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/w%02d.jpg" % i, .9); print(i, " ", n); i += 1
func frames(n: int) -> void: for k in n: await get_tree().process_frame
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://test_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true); await get_tree().create_timer(2.2).timeout; g.world.set_time(float(OS.get_environment("HR") if OS.get_environment("HR") != "" else "9.5"), true); await frames(8); await snap("step down")
	var F = g.foot; F.yaw = PI + 1.3; F.pitch = -.05; await frames(5); await snap("platform one way"); F.yaw = PI - 1.35; await frames(5); await snap("other way")
	F.pos = Vector2(-7.6, 9.6); F.yaw = PI; F.pitch = 0; await frames(5); await snap("in the hall"); F.pos = Vector2(-9.9, 10.2); F.yaw = PI * .62; await frames(5); await snap("office door"); F.pos = Vector2(-2.1, 10.2); F.yaw = -PI * .62; await frames(5); await snap("bank door")
	F.pos = Vector2(-6, 9.6); F.yaw = 0; await frames(5); await snap("looking out")
	for k in ["clerk", "master", "banker", "mech", "amos"]:
		var f = F.who(k); F.pos = Vector2(f.position.x + .2, f.position.z + (-2.4 if k in ["clerk", "master", "banker", "amos"] else 2.0)); F.with = ""; F.talk(k); await frames(26); await snap("talk " + k); F.leave(); await frames(2)
	g.accept(g.st.d.jobs[0]); await get_tree().create_timer(2.0).timeout; F.pos = Vector2(-4.4, 7.4); F.yaw = PI + PI - .5; await frames(8); await snap("train ready"); F.pos = F.cab_point() + Vector2(-1.5, 1.9); F.yaw = -.6; await frames(5); await snap("by the cab: " + F.act)
	get_tree().quit()
