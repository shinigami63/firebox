extends Node
# The long climb from Millbrook to Orchard End, driven in different ways. Prints speed, steam, water and fire.
var g
func wait(s: float):
	var t := 0.0
	while t < s: await get_tree().physics_frame; t += 1.0 / Engine.physics_ticks_per_second
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://climb.json"; g.start(true); await wait(1.0)
	for way in [["everything open", 1.0, .8, .8], ["full throttle, reverser notched up as she gains speed", 1.0, .8, .32], ["lazy, half throttle", .5, .8, .3]].slice(int(OS.get_environment("WHAT")), int(OS.get_environment("WHAT")) + 1):
		g.st.d.at = "millbrook"; var J: Dictionary = g.st.d.jobs[0].duplicate(); J.to = "orc"; g.st.d.job = null; g.accept(J); await wait(1.0); g.board(); await wait(2.0); g.hush(); var s = g.tr.steam; var tr = g.tr; s.psi = 140.0; s.water = .7; s.fire = 200.0; var s0: float = tr.s_front(); var line := ""; var t := 0.0
		s.brake = 0.0; while s.brake_cyl > .05: await wait(.2)
		while t < 420.0 and absf(tr.s_front() - s0) < 6400.0:
			var v: float = absf(tr.con.speed()); var lim: float = 12.0; var open: float = way[1] if v < lim else .15
			s.regulator = open; s.reverser = way[2] if v < 5.0 else way[3]; s.blower = s.psi < 130.0; s.injector = s.water < .68; if s.fire < 190.0 and s.fresh < 6.0: tr.shovel()
			await wait(1.0); t += 1.0
			if int(t) % 45 == 0: line += " | %ds %.1fkm %dkm/h %dpsi w%d f%d k%d" % [t, absf(tr.s_front() - s0) / 1000.0, v * 3.6, s.psi, s.water * 100, s.heat * 100, s.fire]
		print(way[0], line, " mode ", g.mode)
	print("DONE"); get_tree().quit()
