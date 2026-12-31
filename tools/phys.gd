extends SceneTree
func _init():
	for k in ["loco", "ten", "deca"]:
		for c in [[90.0, .0], [90.0, .015], [250.0, .0], [250.0, .015], [250.0, .022]]:
			var s = load("res://game/steam.gd").new(); s.become(k); s.max_psi = 170.0; s.water_cap = 19000.0; s.coal_cap = 5000.0; s.tender_coal = 5000.0; s.tender_water = 19000.0; s.oil = 1.0; s.psi = 160.0; s.fire = 220.0; s.heat = .75; s.water = .7
			var m: float = (c[0] * 1000.0 + s.TYPES[k].mass + 45000.0); var v := 0.5; var vm := 0.0; var t := 0.0; var pmin := 999.0; var d := 0.0
			while t < 600.0:
				s.regulator = 1.0 if s.slip < .2 else .4; s.reverser = clampf(.8 - v * .045, .25, .8); s.injector = s.water < .65; s.sand = c[1] > .01 and v < 6.0
				if s.fire + s.fresh < 230.0 and s.fresh < 25.0: s.shovel()
				s.step(1.0 / 30, v, 0.0, 0.0); var res: float = m * 9.81 * (c[1] + .0028 + .00004 * v * v); v = maxf(0.0, v + (s.te - res) / m / 30.0); vm = maxf(vm, v); d += v / 30.0; t += 1.0 / 30
				if t > 60: pmin = minf(pmin, s.psi)
			print("%s %3d t grade %.1f%%: end %.0f km/h, top %.0f, %.1f km, psi low %.0f end %.0f, coal used %.0f" % [k, c[0], c[1] * 100, v * 3.6, vm * 3.6, d / 1000, pmin, s.psi, s.used_coal])
	quit()
