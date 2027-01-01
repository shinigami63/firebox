extends "res://test_walk.gd"
# On foot and on the horse through every tunnel: in at one end, out at the other, along the walls, never through them, never up on the hill.
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://walk.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; F = g.foot; var W = g.world; W._bores(); var bad := 0; var n := 0
	g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0}; g.pages._bring()
	for b in W.bores:
		var L: int = b.p.size(); var ends := [[0, 1], [L - 1, L - 2]]; n += 1; var msg := ""
		for e in ends:
			var m: Vector3 = b.p[e[0]]; var into: Vector3 = (b.p[e[1]] - m).normalized(); var side := Vector3(-into.z, 0, into.x)
			for horse in [false, true]:
				var s0: Vector3 = m - into * 22.0; for i in 25: W.update(1.0, s0, 9999); await f(1)
				F.riding = horse; F.hs = 0.0; F.air = false; F.climb = {}; F.pos = F._loc(s0); F.gy = m.y - .7; var ok := true; var worst := 0.0
				for k in [0, 3, 6, 9]:
					if k >= L: break
					var to: Vector3 = b.p[k if e[0] == 0 else L - 1 - k]; if horse: var d: Vector3 = to - F.wp(); F.hy = atan2(-d.x, -d.z) - F.base.basis.get_euler().y
					var r = await walk(F._loc(to), 14.0, true) if not horse else await ride(to); W.update(.1, F.wp() + Vector3(0, F.gy + 1.6, 0), 9999); worst = maxf(worst, absf(F.gy - to.y + .7)); if not r: ok = false; break
				if ok and not horse:
					for sg in [1.0, -1.0]:
						var w0: Vector3 = F.wp(); await walk(F._loc(w0 + side * sg * 8.0), 2.0); var dd := INF
						for p in b.p: dd = minf(dd, Vector2(p.x - F.wp().x, p.z - F.wp().z).length())
						if dd > 4.1: ok = false; msg += " through the wall %.1f" % dd
				if worst > 1.2: ok = false
				if not ok: msg += "  %s from end %d stopped at %.0f m, height off %.1f" % ["riding" if horse else "walking", 0 if e[0] == 0 else 1, F.wp().distance_to(Vector3(m.x, 0, m.z)), worst]
		if msg != "": bad += 1; print("   tunnel ", n, " ", b.p[0], msg)
	print("OK   " if bad == 0 else "BAD  ", n, " tunnels walked and ridden into from both ends, trouble in ", bad); print("DONE"); get_tree().quit()
func ride(to: Vector3) -> bool:
	var t := 0.0
	while t < 14.0:
		var d: Vector3 = to - F.wp(); d.y = 0; if d.length() < 1.6: F.stick = Vector2.ZERO; return true
		var a: float = wrapf(atan2(-d.x, -d.z) - F.base.basis.get_euler().y - F.hy, -PI, PI); F.stick = Vector2(clampf(-a * 2.0, -1, 1), -.6); await f(1); t += get_process_delta_time()
	F.stick = Vector2.ZERO; return false
