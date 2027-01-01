extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	var w = g.world; var l = w.land
	for id in ["south", "north"]: print(id, " n*2 ", l.lines[id].n * 2, " tunnels ", l.lines[id].tunnels.slice(0, 2), " off ", w.off, " len ", w.track.length)
	for t in w.info.tunnels:
		for e in [[t[0], -1.0], [t[1], 1.0]]:
			var o: Vector3 = w.at_track(e[0]).origin; if absf(o.x) > 2100 or absf(o.z) > 2100: continue
			var s := "mouth %.0f at %s: " % [e[0], o]; for d in range(-40, 90, 8): var f: Transform3D = w.at_track(e[0] + e[1] * d); var q := f * Vector3(0, 0, 0); var L := f * Vector3(0, 0, 5); var R := f * Vector3(0, 0, -5); s += "%d:%.0f/%.0f/%.0f " % [d, w.height(L.x, L.z) - f.origin.y, w.height(q.x, q.z) - f.origin.y, w.height(R.x, R.z) - f.origin.y]
			print(s)
	print("DONE"); get_tree().quit()
