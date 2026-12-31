extends SceneTree
func _init():
	var Life = load("res://game/life.gd"); var info = JSON.parse_string(FileAccess.get_file_as_string("res://world/land.json")); var rl := ["millbrook", "pinegate", "highcrag"]
	var L = Life.new(); L.setup(info.places, rl); L.fresh(1)
	for d in 40:
		L.tick()
		if d % 10 == 0:
			var n := {}; var mx := 0.0; var W := {}
			for P in L.D.p.values():
				n[P.t] = int(n.get(P.t, 0)) + 1; W[P.w] = int(W.get(P.w, 0)) + 1
				for k in P.tie: mx = maxf(mx, float(P.tie[k]))
			print(d, n, mx, W)
	for P in L.D.p.values().slice(0, 8): print(P)
	quit()
