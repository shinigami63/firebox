extends SceneTree
func _init():
	var Life = load("res://game/life.gd"); var info = JSON.parse_string(FileAccess.get_file_as_string("res://world/land.json")); var rl := ["millbrook", "pinegate", "highcrag"]; for l in info.lines: for q in info.lines[l]: rl.append(q.id)
	var L = Life.new(); L.setup(info.places, rl); L.fresh(1)
	for d in 160: L.tick()
	for g in ["tools", "coal", "lumber", "salt", "grain", "goods", "cattle", "fish", "imports"]:
		var need := 0.0; var stock := 0.0; var make := 0.0; var short := 0
		for q in info.places:
			var n: float = L._need(q.id, g); need += n; stock += L.D.t[q.id].stock.get(g, 0.0); if L.days_left(g, q.id) < 1.6: short += 1
			var mk: float = L.MAKES[q.kind].get(g, 0.0); if mk > 0: make += mk * pow(clampf(L.D.t[q.id].pop / L.START[q.kind], .15, 2.6), .85) * clampf(1.25 - float(L.D.t[q.id].stock.get(g, 0.0)) / (mk * 26.0), 0, 1)
		print(g, " need ", int(need), " make ", int(make), " stock ", int(stock), " places short ", short)
	quit()
