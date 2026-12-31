extends Node
var g
func f(n): for i in n: await get_tree().process_frame
func _ready():
	seed(5); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://sal.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout
	print("mode ", g.mode, " modal ", g.modal, " hour ", g.world.hour, " cash ", g.st.d.cash, " own ", g.st.d.own)
	if g.modal: g.ui.close()
	g.world.set_time(8.07)
	var T = g.world.towns.town("millbrook"); var q
	for b in T.b: if b.m == "saloon": q = b
	print("saloon ", q.keys())
	var w: Vector3 = q.t * Vector3(0, 0, 2.0); g.foot.pos = g.foot._loc(w); g.foot.gy = g.foot.floor_at(g.foot.pos)[0]; g.foot.yaw = 0.0; await f(60)
	for i in 40: g.foot.stick = Vector2(0, -.5); await f(1)
	print("act ", g.foot.act_id, " under ", g.foot.under.size()); g.foot._near(); print("act ", g.foot.act_id)
	if g.foot.act_id == "": g.foot.act_id = "in_saloon"
	g.foot.do_act(); await f(120)
	var n := 0
	for rr in 60:
		var B: Array = g.ui.root.find_children("*", "BaseButton", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled); if B.is_empty(): print("closed"); g.foot.act_id = "in_saloon"; g.foot.do_act(); await f(5); continue
		var b = B[randi() % B.size()]; print("press ", b.text if b is Button else "?", " cash ", g.st.d.cash); b.pressed.emit(); await f(4); await get_tree().create_timer(.1).timeout
	print("DONE"); get_tree().quit()
