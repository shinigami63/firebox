extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true, false); await get_tree().create_timer(1.0).timeout; g.st.d.own = true; g.st.d.cash = 90000.0; var W = g.world.towns
	for q in [["highcrag", "fern"], ["millbrook", "hol"], ["millbrook", "bar"], ["pinegate", "lak"], ["orc", "wel"], ["cen", "whe"], ["port", "fish"]]:
		g.st.d.at = q[0]; g.pages.put("stakes", 60); g.st.d.stakes = []; var a: Vector3 = W.T[q[0]].base.origin; var v: Vector3 = W.T[q[1]].mid; var n := maxi(3, int(a.distance_to(v) / 900.0))
		for i in n: g.st.d.stakes.append([lerpf(a.x, v.x, (i + 1.0) / n), lerpf(a.z, v.z, (i + 1.0) / n)])
		for gr in [.022, .032]:
			g.pages.map(); var m = g.ui.root.get_children()[-1]; m.grade = gr; var t := Time.get_ticks_msec(); m.ask(); var p: Dictionary = m.plan
			print(q, " ", gr, " ms ", Time.get_ticks_msec() - t, " L ", int(p.get("L", 0)), " total ", int(p.get("total", 0)), " tun ", p.get("tun"), " brg ", p.get("brg"), " grade ", snappedf(p.get("grade", 0), .0001), " R ", int(p.get("radius", 0)), " cost ", p.get("cost"), " why ", p.get("why")); g.ui.close()
	print("DONE"); get_tree().quit()
