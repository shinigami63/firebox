extends Node
# Drives a real train through a tunnel and photographs it. WHAT = "metres past the mouth you go in by, view, yaw, pitch, seconds to run before" ; separated. LOOK = hour, or hour/mode (south, home, north)
var g; var n := 0
func wait(s: float):
	var t := 0.0
	while t < s: await get_tree().physics_frame; t += 1.0 / Engine.physics_ticks_per_second
func _ready():
	RenderingServer.render_loop_enabled = false  # needs --fixed-fps
	var lk := OS.get_environment("LOOK").split("/"); var which: String = lk[1] if lk.size() > 1 else "south"; seed(5)
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://bore.json"; g.start(true); await wait(1.0); var J = null; for j in g.st.d.jobs: if (j.to in ["orchard", "orc", "ORC"]) == (which == "south"): J = j
	if J == null: J = g.st.d.jobs[0]
	print("job to ", J.to); g.accept(J); await wait(1.0); g.board(); await wait(2.0); g.hush(); g.world.set_time(float(lk[0]), true); g.st.d.hour = float(lk[0])
	var s = g.tr.steam; var tr = g.tr; var d: int = tr.con.dir; var T: Array = g.world.info.tunnel
	for t in g.world.info.tunnels: if which == "south" and absf(t[1] - 20760.0) < 30.0: T = t
	if which == "north": for t in g.world.info.tunnels: if t[0] > g.world.off + 11000 and T[0] < g.world.off + 11000: T = t
	print("tunnel ", T, " dir ", d)
	for v in OS.get_environment("WHAT").split(";"):
		var e := v.split(","); var want: float = (T[0] + float(e[0])) if d > 0 else (T[1] - float(e[0])); var run: float = float(e[4]) if e.size() > 4 else 3.0
		var off: float = want - tr.s_front() - d * run * 9.0; for q in tr.con.veh: q.s += off; q.v = 9.0 * (signf(q.v) if q.v != 0.0 else 1.0)
		s.brake = 0; s.brake_cyl = 0; s.reverser = .8; s.regulator = .8; s.psi = 140; s.fire = 230; s.water = .7; g.view = int(e[1]); g.yaw = float(e[2]); g.pitch = float(e[3]); g.orbit = Vector2(2.4, .2); g.side_cam = Vector3.ZERO
		if e.size() > 5: g.hud.whistle(true) if g.hud.has_method("whistle") else tr.set("whistle", true)
		for i in 20: tr.place(); g.world.update(1.0, tr.loco_tf().origin, 9999)
		RenderingServer.render_loop_enabled = true; await wait(run); g.yaw = float(e[2]); g.pitch = float(e[3]); for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/A/lf%02d.jpg" % n, .9); print("shot ", n, " ", v, " front ", snappedf((tr.s_front() - T[0]) if d > 0 else (T[1] - tr.s_front()), .1), " tunnel ", snappedf(tr.tunnel, .01), " cave ", snappedf(g.world.cave, .01), " v ", snappedf(tr.con.speed(), .1)); n += 1; RenderingServer.render_loop_enabled = false; tr.whistle = false
	print("DONE"); get_tree().quit()
