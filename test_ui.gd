extends Node
# Opens every screen and saves a picture of it.
var g; var i := 0
func snap(n: String) -> void:
	for k in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/u%02d.jpg" % i, .9); print(i, " ", n); i += 1
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://test_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; await get_tree().create_timer(1.5).timeout; await snap("title"); g.ui.begin(true); await snap("begin"); g.ui.close()
	for own in [true, false]:
		g.start(true, not own); await get_tree().create_timer(2.0).timeout; g.st.d.cash = 900; g.tr.steam.parts.wheels = .42; g.tr.steam.parts.boiler = .28; await snap("office welcome"); g.hush()
		for t in ["jobs", "garage", "bank", "books", "advisor"]: g.ui.office(t); await snap(t + (" own" if own else " hired"))
	g.ui.tab = "jobs"; g.accept(g.st.d.jobs[0]); await get_tree().create_timer(3.0).timeout; await snap("cab"); g.hush(); g.ui.phone(); await snap("phone"); g.ui.pause(); await snap("pause")
	g.ui.result([["Freight", 180.0], ["On-time bonus", 40.0], ["Tom's wages", -24.0]], 196.0, "420 kg of coal and 1800 litres of water used."); await snap("result")
	g.ui.wreck("Too fast for the curve", "The engine rolled over. Tom was hurt and will be off work for six days.", [["Breakdown crane", -260.0], ["Damaged wagons", -180.0], ["Lost load", -90.0], ["Insurance", 397.0]], true); await snap("wreck")
	get_tree().quit()
