extends "res://test_see.gd"
# The pieces together: he lives at home, walks and rides through a tunnel, and stands on his own page. WHAT = home, bore, page
var c2: Camera3D
func eye(from: Vector3, to: Vector3): c2.look_at_from_position(from, to); c2.current = true
func hold(s: float, on := true):       # keeps an extra camera in charge
	var t := 0.0
	while t < s:
		if on: c2.current = true
		await get_tree().process_frame; t += get_process_delta_time()
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g); c2 = Camera3D.new(); c2.fov = 60; add_child(c2)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://last.json"; g.start(true, true); await w(2.0); F = g.foot; g.world.set_time(8.4, true); g.hush(); var T: Dictionary = g.world.towns.town("millbrook"); var H = g.home
	match OS.get_environment("WHAT"):
		"home":
			var q: Dictionary = T.b.filter(func(z): return z.m == "cottage")[0]; await go(q.t * Vector3(0, 0, 5.5), q.t * Vector3(0, 1.3, 0)); await w(1.0); await shot("before the door")
			await go(q.t * Vector3(0, .3, 1.0), q.t * Vector3(.6, 1.0, -2)); await w(1.0); await shot("inside, as you play"); H.cot().fire = H.now() + 9.0; H.dress()
			for e in [["bed", "sleep", Vector3(.2, 1.9, .6), Vector3(-2.4, .9, -1.6)], ["table", "eat", Vector3(-.6, 1.7, -.9), Vector3(1.7, .9, .5)], ["wash", "wash", Vector3(-.3, 1.7, .4), Vector3(-2.3, 1.1, 1.66)]]:
				await go(q.t * Vector3(-.2, .3, -.3), q.t * e[3]); g.needs.act(e[1], H.body_at(e[0]), 6.0); eye(q.t * e[2], q.t * e[3]); await hold(1.9); c2.current = true; await shot(e[1]); await hold(1.3); await shot(e[1]); await hold(3.6); c2.current = false; await w(.4)
		"bore":
			g.st.d.horse = {coat = "bay", name = "Juno", price = 150.0, own = true, until = 0, fast = 1.0}; g.pages._bring(); g.world._bores(); var b: Dictionary = g.world.bores[0]; var into: Vector3 = (b.p[1] - b.p[0]).normalized()
			for e in [[-16.0, false], [5.0, false], [60.0, false], [-16.0, true], [62.0, true]]:
				var k := clampi(int(maxf(e[0], 0.0) / 6.0), 0, b.p.size() - 2); var p: Vector3 = b.p[k] + (into * e[0] if e[0] < 0.0 else Vector3.ZERO); var d: Vector3 = (b.p[k + 1] - b.p[k]).normalized(); F.riding = e[1]; for i in 30: g.world.update(1.0, p + Vector3(0, 1.5, 0), 9999)
				F.pos = F._loc(p); F.gy = b.p[k].y - .65; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); F.yaw = atan2(-d.x, -d.z) - F.base.basis.get_euler().y; F.hy = F.yaw; F.pitch = -.06; F.stick = Vector2(0, -.7); await w(2.2); await shot("%s %.0f m in, gy %.1f, cave %.2f" % ["riding" if e[1] else "walking", e[0], F.gy - b.p[k].y, g.world.cave]); F.stick = Vector2.ZERO
		"page":
			await shot("first look"); g.pages.notebook(); await w(1.0); await shot("his page"); g.ui.close(); var cl: Vector2 = F.PEOPLE.clerk.at; F.pos = Vector2(cl.x, 11.2); F.gy = F.floor_at(F.pos)[0]; F.yaw = PI; await w(.8); await shot("at the counter"); F.talk("clerk"); await w(1.5); g.hush(); await shot("talk"); F.leave(); g.accept(g.st.d.jobs[0]); await w(2.0); g.board(); await w(2.5); g.hush(); await shot("cab"); g.view = 2; g.orbit = Vector2(1.3, .15); g.dist = 9.0; await w(1.0); await shot("him in the cab"); g.view = 0; g.home.tin(); await w(.5); await shot("lunch tin")
	print("DONE"); get_tree().quit()
