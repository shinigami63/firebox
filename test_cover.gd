extends Node
# How much ground lies over every tunnel: nothing may cut through the lining, and nothing may stand in front of a mouth.
var g
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	var w = g.world; var l = w.land; var n := 0; var thin := 0; var block := 0
	var T := [["home", w.info.tunnel, func(s): return w.at_track(s)]]
	for id in l.lines: for t in l.lines[id].tunnels: T.append([id, t, func(s): return l.frame(id, s)])
	for t in T:
		n += 1; var c: Vector3 = t[2].call((t[1][0] + t[1][1]) * .5).origin; var len: float = t[1][1] - t[1][0]
		for k in int(len / 200.0) + 1: var p: Vector3 = t[2].call(minf(t[1][0] + k * 200.0, t[1][1])).origin; for i in 30: l.update(1.0, p, true); await get_tree().process_frame
		var line := ""; var lo := 99.0; var at := 0.0; var s: float = t[1][0] + 4.0
		while s < t[1][1] - 4.0:
			var f: Transform3D = t[2].call(s); for z in [-3.0, 0.0, 3.0]: var q := f * Vector3(0, 0, z); var h: float = w.height(q.x, q.z) - f.origin.y; if h < lo: lo = h; at = s - t[1][0]
			s += 4.0
		var fr := -99.0; for e in [[t[1][0], -1.0], [t[1][1], 1.0]]: for d in [6.0, 8.0, 12.0, 20.0]: var f: Transform3D = t[2].call(e[0] + e[1] * d); for z in [-2.6, 0.0, 2.6]: var q := f * Vector3(0, 0, z); fr = maxf(fr, w.height(q.x, q.z) - f.origin.y)
		if lo < 6.6: thin += 1
		if fr > -.3: block += 1
		if lo < 6.6 or fr > -.3: print("   ", c, t[2].call(t[1][0]).origin, t[2].call(t[1][1]).origin, t[0], " ", snappedf(len, 1), " m  least cover ", snappedf(lo, .1), " at ", at, " m; highest ground before a mouth ", snappedf(fr, .1))
	print("OK   " if thin + block == 0 else "BAD  ", n, " tunnels, ground cuts into ", thin, ", stands before the mouth of ", block); print("DONE"); get_tree().quit()
