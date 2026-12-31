extends Node
var g
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://probe.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout
	for id in ["millbrook", "pinegate", "highcrag"]: print(id, " base same ", g.world.towns.T[id].base.is_equal_approx(g.station(id).base), " KINDS ", g.world.KINDS.has(id))
	for id in g.world.towns.T:
		var T: Dictionary = g.world.towns.T[id]; if not T.rail: continue
		var b: Transform3D = T.get("sbase", T.base); var s: String = id + " "
		for z in [0.0, 1.5, 2.5, 9.2, 12.0, 17.0, 25.0]:
			s += "| z%.1f " % z
			for x in [-75, -68, -40, 0, 12, 40, 68, 75]: var w := b * Vector3(x, 0, z); s += "%.2f " % (g.world.height(w.x, w.z) - b.origin.y)
		print(s)
	print("DONE"); get_tree().quit()
