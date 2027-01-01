extends Node3D
# The player's body, each movement as a strip of pictures from the side. WHAT = movements (walk slow brisk run back stop turn jump climb steps eat drink wash sleep sit ride mount idle talk), LOOK = person. Without graphics it measures how far planted feet slip
const Myself = preload("res://game/myself.gd")
const Kit = preload("res://game/kit.gd")
var W; var cam: Camera3D; var n := 0; var dark := DisplayServer.get_name() == "headless"; var fh := func(_p): return 0.0
var slip := 0.0; var gap := 0.0; var sunk := 0.0; var last := [null, null]; var worst := ""
func f(k := 1): for i in k: await get_tree().process_frame
func measure(m, dt: float, tag: String) -> void:       # the sole at the heel and at the ball, where the skeleton really put them
	for i in 2:
		var A: Dictionary = m.lg[i]; var g: Transform3D = m.global_transform * m.sk.transform * m.sk.get_bone_global_pose(A.b3); var rb: Basis = A.r3.inverse(); var heel: Vector3 = g * (rb * Vector3(0, -m.ak, -.05)); var ball: Vector3 = g * (rb * Vector3(0, -m.ak, .125 * m.LL / .86)); var c: Vector3 = heel if heel.y < ball.y else ball; var kind := "h" if heel.y < ball.y else "b"
		if m.mode == "foot" and not m.air and m.climb.is_empty() and not m.fe[i].up:
			if last[i] != null and last[i][1] == kind: var d: float = Vector2(c.x - last[i][0].x, c.z - last[i][0].z).length(); if d > slip: slip = d; worst = "%s foot %d %s pitch %.2f" % [tag, i, kind, m.fe[i].pitch]
			last[i] = [c, kind]; var gr: float = fh.call(c); gap = maxf(gap, c.y - gr) if absf(c.y - gr) < .3 else gap
		else: last[i] = null
		sunk = maxf(sunk, fh.call(c) - c.y)
func strip(m, name_: String, secs: float, pics: int, move: Callable, side := Vector3(1, 0, 0), away := 4.4, high := .95, warm := 0.0) -> void:      # move(t, dt) puts the body where it is at that time
	slip = 0.0; gap = 0.0; sunk = 0.0; last = [null, null]; worst = ""; var dt := 1.0 / 30.0; var t := -warm; var every := secs / pics; var nx := 0.0; var out: Image = null; var k := 0; var w := 400 if pics <= 8 else 320; var hh := 720
	while t < secs:
		move.call(t, dt); m.tick(dt); measure(m, dt, "%.2f" % t)
		if t >= nx - .001 and k < pics:
			nx += every
			if not dark:
				var p: Vector3 = m.global_position if m.doing != "sleep" else Vector3(0, .6, -.45); cam.global_position = p + side.normalized() * away + Vector3(0, high + .25 - p.y * .4, 0); cam.look_at(Vector3(p.x, high + p.y * .6, p.z)); await f(2); await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var c := im.get_region(Rect2i((im.get_width() - w) / 2, 0, w, hh)); c.convert(Image.FORMAT_RGB8)
				if out == null: out = Image.create(w * mini(pics, 8), hh * ceili(pics / 8.0), false, Image.FORMAT_RGB8)
				out.blit_rect(c, Rect2i(0, 0, w, hh), Vector2i((k % 8) * w, (k / 8) * hh))
			k += 1
		t += dt
	print("%-8s slip per frame %.1f mm (%s)  above the ground %.1f mm  below %.1f mm" % [name_, slip * 1000.0, worst, gap * 1000.0, sunk * 1000.0])
	if out != null: out.save_jpg("/tmp/F/lf%02d.jpg" % n, .88); print("shot ", n, " ", name_)
	n += 1
func line(m, v: float) -> Callable: return func(_t, dt): m.position += m.fwd() * v * dt
func _ready():
	seed(5); Kit.setup(); get_window().size = Vector2i(1600, 720); W = load("res://game/world.gd").new(); add_child(W); W._sky(); W.set_time(10.0, true); W.env.fog_enabled = false
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(120, 120); fl.mesh = pm; var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://tex/t_gravel.jpg"); fm.uv1_scale = Vector3(60, 60, 1); fl.material_override = fm; add_child(fl); cam = Camera3D.new(); cam.fov = 30; add_child(cam); get_viewport().msaa_3d = Viewport.MSAA_4X; W.sun.directional_shadow_max_distance = 30
	var who := OS.get_environment("LOOK").strip_edges(); if who == "": who = "hero"
	var what := OS.get_environment("WHAT").strip_edges(); if what == "": what = "idle slow walk brisk run start stop turn back jump climb steps eat drink wash sleep sit ride mount"
	for wn in who.split(","):
		var m = Myself.of(wn); add_child(m); m.ground = func(p): return fh.call(p); print("== ", wn)
		for k in what.split(" "):
			fh = func(_p): return 0.0
			m.position = Vector3.ZERO; m.rotation.y = 0.0; m.stand_here(); for i in 20: m.tick(1.0 / 30)
			await scene(m, k)
		m.queue_free()
	print("DONE"); get_tree().quit()
func box(c: Vector3, s: Vector3) -> Node: var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = s; b.mesh = bm; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.45, .38, .30); b.material_override = mt; b.position = c; add_child(b); return b
func scene(m, k: String) -> void:
	match k:
		"idle": await strip(m, k, 12.0, 8, func(_t, _d): pass, Vector3(.6, 0, 1))
		"slow": await strip(m, k, 1.9, 8, line(m, .7), Vector3.RIGHT, 4.4, .95, 1.5)
		"walk": await strip(m, k, .94, 8, line(m, 1.4), Vector3.RIGHT, 4.4, .95, 1.5)
		"front": await strip(m, k, .94, 8, line(m, 1.4), Vector3(0, 0, 1), 4.4, .95, 1.5)
		"behind": await strip(m, k, .94, 8, line(m, 1.4), Vector3(.2, 0, -1), 4.4, .95, 1.5)
		"brisk": await strip(m, k, .78, 8, line(m, 2.0), Vector3.RIGHT, 4.4, .95, 1.5)
		"run": await strip(m, k, .70, 8, line(m, 4.6), Vector3.RIGHT, 4.4, .95, 1.5)
		"runfront": await strip(m, k, .70, 8, line(m, 4.6), Vector3(.35, 0, 1), 4.4, .95, 1.5)
		"start": await strip(m, k, 1.3, 16, func(t, dt): m.position += m.fwd() * clampf(t * 7.0, 0, 1.5) * dt)
		"stop": await strip(m, k, 1.6, 16, func(t, dt): m.position += m.fwd() * clampf(1.5 - maxf(0.0, t - .2) * 7.0, 0, 1.5) * dt, Vector3.RIGHT, 4.4, .95, 1.0)
		"runstop": await strip(m, k, 1.6, 16, func(t, dt): m.position += m.fwd() * clampf(4.6 - maxf(0.0, t - .2) * 9.0, 0, 4.6) * dt, Vector3.RIGHT, 4.4, .95, 1.0)
		"turn": await strip(m, k, 1.9, 16, func(t, dt): m.rotation.y = move_toward(m.rotation.y, 2.6, dt * 3.0), Vector3(.3, 0, 1))
		"arc": await strip(m, k, 2.4, 16, func(t, dt): m.rotation.y += dt * 1.9; m.position += m.fwd() * 1.7 * dt, Vector3.RIGHT, 5.0, .95, .8)
		"back": await strip(m, k, 1.5, 8, line(m, -.9), Vector3.RIGHT, 4.4, .95, 1.5)
		"side": await strip(m, k, 1.5, 8, func(_t, dt): m.position += Vector3(cos(m.rotation.y), 0, -sin(m.rotation.y)) * .9 * dt, Vector3(0, 0, 1), 4.4, .95, 1.0)
		"jump":
			var s := {v = 0.0}; await strip(m, k, 1.45, 16, func(t, dt):
				m.position.z += .0
				if t < .1: m.crouch = clampf(t / .08, 0, 1)
				elif not m.air and s.v == 0.0: m.crouch = 0.0; s.v = 3.7; m.air = true; m.air_t = 0.0
				if m.air: s.v -= 9.8 * dt; m.position.y += s.v * dt; m.vy = s.v; if m.position.y <= 0.0: m.position.y = 0.0; m.land(), Vector3.RIGHT, 4.8, 1.05)
		"runjump":
			var s := {v = 0.0}; await strip(m, k, 1.3, 16, func(t, dt):
				m.position.z += 4.2 * dt
				if t > .1 and not m.air and s.v == 0.0: s.v = 3.7; m.air = true; m.air_t = 0.0
				if m.air: s.v -= 9.8 * dt; m.position.y += s.v * dt; m.vy = s.v; if m.position.y <= 0.0: m.position.y = 0.0; m.land(), Vector3.RIGHT, 4.8, 1.05, 1.0)
		"climb":
			var hh := 1.15; var b := box(Vector3(0, hh * .5, 1.45), Vector3(3, hh, 2.2)); fh = func(p): return hh if p.z > .35 else 0.0
			var c := {t = 0.0}; await strip(m, k, 1.4, 16, func(t, dt):
				var q: float = clampf(t / 1.0, 0.0, 1.0); m.climb = {t = q, h = hh, edge = Vector3(0, hh, .35), n = Vector3(0, 0, 1), y0 = 0.0} if q < 1.0 and t >= 0.0 else {}
				m.position = Vector3(0, lerpf(0.0, hh, smoothstep(.12, .80, q)), lerpf(0.0, .75, smoothstep(.38, 1.0, q)))
				if q >= 1.0 and c.t == 0.0: c.t = 1.0; m.stand_here(), Vector3.RIGHT, 5.2, 1.3); b.queue_free()
		"steps":
			var L := []; for i in 6: L.append(box(Vector3(0, .093 * (i + 1), .6 + .30 * i + 1.0), Vector3(2.4, .186 * (i + 1), 2.3 - .0)))
			fh = func(p): return clampf(ceilf((p.z - .45) / .30), 0, 6) * .186
			m.position = Vector3(0, 0, -1.2); m.stand_here(); await strip(m, k, 2.6, 16, func(_t, dt): m.position.z += 1.3 * dt; m.position.y = lerpf(m.position.y, fh.call(m.position), minf(1.0, dt * 11.0)), Vector3.RIGHT, 5.0, .95); for b in L: b.queue_free()
		"eat", "sit":
			var ch := box(Vector3(0, .22, -.14), Vector3(.42, .44, .42)); var tb := box(Vector3(0, .74, .62), Vector3(.9, .04, .6)) if k == "eat" else null; m.position = Vector3(.3, 0, -.5); m.stand_here(); m.begin_act(k, Transform3D(), 7.0, Callable()); await strip(m, k, 7.4, 16, func(_t, _d): pass, Vector3(1, 0, .55), 3.6, .85); ch.queue_free(); if tb: tb.queue_free()
		"drink", "wash": m.begin_act(k, null, 5.0, Callable()); await strip(m, k, 5.2, 16, func(_t, _d): pass, Vector3(1, 0, .6), 4.0, 1.0)
		"sleep": var bd := box(Vector3(0, .25, 0), Vector3(1.0, .5, 2.0)); m.begin_act(k, Transform3D(Basis(), Vector3(0, .5, 0)), 8.0, Callable()); await strip(m, k, 7.5, 8, func(_t, _d): pass, Vector3(1, .5, .35), 4.4, .75); bd.queue_free()
