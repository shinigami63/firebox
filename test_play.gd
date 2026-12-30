extends Node
var g; var n := 0
func shot(nm): 
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/p_%s.jpg" % nm, .9); print("shot ", nm, " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)); RenderingServer.render_loop_enabled = false
func wait(s): 
	var t := 0.0
	while t < s: await get_tree().physics_frame; t += 1.0 / 30
func _ready():
	RenderingServer.render_loop_enabled = false  # needs --fixed-fps
	DirAccess.remove_absolute("user://save.json"); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	await wait(1.5); await shot("title"); g.start(true); await wait(3); await shot("office"); g.ui.office("garage"); await wait(.3); pass; g.ui.office("advisor"); await wait(.2); pass
	print(g.st.d.jobs); g.accept(g.st.d.jobs[0]); await wait(2.5); await shot("cab0"); var s = g.tr.steam
	for i in 4: g._press("shovel"); await wait(1.2)
	s.brake = 0; s.reverser = .8; s.regulator = .5; g.view = 2; g.orbit = Vector2(.75, .16); g.dist = 17; await wait(9); await shot("chase0")
	RenderingServer.render_loop_enabled = true; await wait(3); await shot("chase1"); g.view = 0; g.yaw = 0; await wait(.7); await shot("cab1"); g.view = 1; await wait(.7); await shot("lean"); g.view = 3; await wait(1); await shot("side"); g.view = 0; g.yaw=-.9; await wait(.5); await shot("cabR")
	print("v ", g.tr.con.speed(), " s ", g.tr.s_front(), " psi ", s.psi, " water ", s.water, " saying ", g.saying)
	get_tree().quit()
