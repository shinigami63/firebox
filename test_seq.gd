extends Node
var g; var n := 0
func grab(k): 
	for i in k: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/seq/%04d.jpg" % n, .85); n += 1
func _ready():
	DirAccess.remove_absolute("user://save.json"); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	await grab(3); g.start(true); await grab(12); g.accept(g.st.d.jobs[2]); await grab(16); var s = g.tr.steam; s.brake = 0; s.reverser = .8; s.regulator = .7; s.psi = 145; await grab(16); g._press("shovel"); await grab(6); g.yaw = -1.2; await grab(8); g.world.set_time(22.5, true); g.yaw = 0; await grab(8); g._press("shovel"); await grab(8); print("n ", n); g.view = 2; g.orbit = Vector2(2.4, .25); await grab(3); get_tree().quit()
