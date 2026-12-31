extends SceneTree
func _init():
	var Life = load("res://game/life.gd"); var info = JSON.parse_string(FileAccess.get_file_as_string("res://world/land.json")); var rl := ["millbrook", "pinegate", "highcrag"]; for l in info.lines: for q in info.lines[l]: rl.append(q.id)
	for sd in int(OS.get_environment("SEEDS") if OS.get_environment("SEEDS") != "" else "3"):
		var L = Life.new(); L.setup(info.places, rl); L.fresh(sd + 1); var cnt := {}; L.ev_cb = func(k, a, b, t): cnt[k] = int(cnt.get(k, 0)) + 1
		var t0 := Time.get_ticks_msec(); var hi := 0.0; var lo := 9.0; var emp := 0
		for d in 480: 
			L.tick()
			
			for g in ["grain", "coal", "goods"]:
				for q in info.places:
					var p: float = L.price(g, q.id); hi = maxf(hi, p); lo = minf(lo, p)
					if p > 1.8: emp += 1
			if d % 160 == 159 and sd == 0:
				var s := ""
				for q in info.places: s += "%s %d/%.2f%s " % [q.id, L.D.t[q.id].pop, L.D.t[q.id].good, ("!" + L.D.t[q.id].short) if L.D.t[q.id].short != "" else ""]
				print("day ", d + 1, " folk ", L.D.p.size(), " ", s)
		var tot := 0.0; var small := 0
		for q in info.places:
			tot += L.D.t[q.id].pop
			if L.D.t[q.id].pop < 40: small += 1
		var cs := 0.0; var ag := 0.0; var sg := 0
		for P in L.D.p.values():
			cs += P.c; ag += L.age(P)
			if P.sp != "": sg += 1
		print("seed ", sd + 1, " ms/day ", (Time.get_ticks_msec() - t0) / 480.0, " pop ", int(tot), " near-empty ", small, " price ", snappedf(lo, .01), "-", snappedf(hi, .01), " dear days ", emp / 480.0 / 120.0, " folk ", L.D.p.size(), " avg cash ", int(cs / L.D.p.size()), " avg age ", int(ag / L.D.p.size()), " married ", sg); print("   ", cnt)
	quit()
