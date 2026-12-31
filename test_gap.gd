extends Node
# Does every building stand on the ground? Gap under each corner, in every town.
var g
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	var tot := 0; var bad := 0; var by := {}
	for id in g.world.towns.T:
		var T: Dictionary = g.world.towns.T[id]; var worst := 0.0; var wm := ""; var bury := 0.0; var bm := ""
		for q in T.b:
			if q.x >= 0 and g.world.towns.on_line(q, T.b): continue
			var B: Array = g.world.towns.B[q.m]; tot += 1; var gmin := 0.0; var gmax := 0.0
			for a in 5: for b in 5: var w: Vector3 = q.t * Vector3(lerpf(-B[0], B[0], a / 4.0), 0, lerpf(-B[1], B[1], b / 4.0)); var d: float = g.world.height(w.x, w.z) - q.t.origin.y; gmin = minf(gmin, d); gmax = maxf(gmax, d)
			if gmin < -.25: bad += 1; by[q.m] = by.get(q.m, 0) + 1
			if gmin < worst: worst = gmin; wm = "%s x%d" % [q.m, q.x]
			if gmax > bury: bury = gmax; bm = "%s x%d" % [q.m, q.x]
		if worst < -.25 or bury > .3: print(id, " rail ", T.rail, " gap ", snappedf(worst, .01), " ", wm, "  buried ", snappedf(bury, .01), " ", bm)
	print("buildings ", tot, " with a gap over 25 cm ", bad, " ", by); print("DONE"); get_tree().quit()
