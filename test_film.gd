extends Node
# Films the trailer. FILM=names, STILL=1 for three test pictures of each.
var g; var w; var tr; var cam: Camera3D; var set_node: Node3D
var cur := ""; var T := 0.0; var D := 1.0; var v_set := 0.0; var physics_on := true; var st := {}
var still := false; var filming := false
const SHOTS := {"dawn": 5.5, "cab": 2.0, "wheels": 2.9, "people": 2.2, "ada": 3.8, "crash": 3.8, "bridge": 3.8, "stakes": 4.1, "town": 3.7, "mine": 2.1, "factory": 3.2, "ship": 3.0, "couple": 3.3, "table": 4.5, "oldman": 5.4, "night": 5.5}
func P(s: float, o := Vector3.ZERO) -> Vector3: return w.at_track(s, o).origin
func eio(x: float) -> float: x = clampf(x, 0, 1); return x * x * (3 - 2 * x)
func train(kinds: Array, s: float, v: float, d := 1) -> void:
	var k := []; for q in kinds: k.append({kind = q} if q in ["loco", "tender"] else ({kind = "coach", g = "third", load = 3000.0} if q == "coach" else {kind = q, g = {"hopper": "coal", "flat": "logs", "boxcar": "wheat"}[q], load = 20000.0}))
	tr.make(k, s, d); v_set = v; var S = tr.steam; S.psi = 145; S.water = .7; S.fire = 210; S.heat = .8; S.brake = 0; S.brake_cyl = 0; S.reverser = .45 * 1.0; S.regulator = .55 if v > .1 else 0.0; S.slip = 0; for q in tr.con.veh: q.v = v
	g.prev_s = tr.s_front()
func folk(n: String, p: Vector3, ry: float, clip := "idle") -> Folk:
	var f: Folk = Folk.make(n, clip); set_node.add_child(f); f.position = p; f.rotation.y = ry; return f
func look(p: Vector3, at: Vector3, fov := 45.0) -> void: cam.fov = fov; p.y = maxf(p.y, w.height(p.x, p.z) + .5); cam.look_at_from_position(p, at)
func base_at(id: String) -> Transform3D: return w._level(w.at_track(g.station(id).s))
func _physics_process(dt: float) -> void:
	if tr == null or cur in ["", "crash"] or not physics_on: return
	var S = tr.steam; S.psi = 145; S.water = .7; S.fire = maxf(S.fire, 180.0); S.heat = maxf(S.heat, .7)
	if v_set > .05: S.brake = 0; S.brake_cyl = 0; tr.physics(dt, 0.0, 0.0); for q in tr.con.veh: q.v = v_set
	else: S.regulator = 0; tr.con.step(dt, 0.0, 1.0, 1.0, true); S.step(dt, 0.0, 0.0)
func _process(dt: float) -> void:
	if cur == "" or tr == null: return
	if filming: T += dt
	call("f_" + cur, T, dt)
func _ready() -> void:
	process_priority = 100; still = OS.get_environment("STILL") != ""
	g = load("res://game/main.tscn").instantiate(); add_child(g); g.st.path = "user://film_save.json"
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://film_save.json"; g.st.fresh(); g.st.d.trips = 5; w = g.world; tr = g.tr; cam = g.cam; g.quality(1); g.set_meta("bench", 1); get_viewport().msaa_3d = Viewport.MSAA_4X; g.set_physics_process(false); g.hush(); g.ui.close(); g.mode = "drive"; g.view = 2
	for c in g.find_children("*", "CanvasLayer", true, false): c.visible = false
	for nm in OS.get_environment("FILM").split(","): await shoot(nm)
	print("DONE"); get_tree().quit()
func shoot(nm: String) -> void:
	cur = ""; filming = false; T = 0.0; D = SHOTS[nm]; st = {}; physics_on = true; g.mode = "drive"; g.view = 2; g.hud.visible = false; w.day = 1; w.rain = 0.0; g.crowd.clear()
	if set_node: set_node.queue_free()
	set_node = Node3D.new(); add_child(set_node); g.traffic.ag.clear(); seed(hash(nm)); call("s_" + nm); cur = nm; get_viewport().scaling_3d_scale = .25
	for i in (36 if still else (16 if nm in ["couple", "ada"] else 90)): g.hud.visible = false; await get_tree().process_frame
	get_viewport().scaling_3d_scale = 1.0; for i in 3: await get_tree().process_frame
	if still:
		for u in ([.05, .95] if nm not in ["town", "stakes"] else [.3, .6, .95]):
			T = D * u; for i in 5: await get_tree().process_frame
			await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/film/s_%s_%d.jpg" % [nm, int(u * 100)], .9)
		print("still ", nm)
	else:
		filming = true; T = 0.0; if has_method("go_" + nm): call("go_" + nm)
		print("CUT %s %d" % [nm, Engine.get_process_frames()]); while T < D: await get_tree().process_frame
		print("END %s %d" % [nm, Engine.get_process_frames()])
	cur = ""
	if has_method("x_" + nm): call("x_" + nm)
# ---------- today
func s_dawn(): train(["loco", "tender", "boxcar", "boxcar", "boxcar"], g.station("millbrook").s + 40.0, 0.0); w.set_time(6.2, true)
func f_dawn(t, _d): var L: Transform3D = tr.loco_tf(); var u := eio(t / D); look(L * Vector3(lerpf(15.5, 11.0, u), lerpf(1.0, 1.7, u), lerpf(-5.2, -4.4, u)), L * Vector3(lerpf(3.0, 1.0, u), lerpf(2.6, 2.9, u), 0), 46)
func s_cab(): train(["loco", "tender", "boxcar", "boxcar"], 1250.0, 13.0); w.set_time(8.2, true)
func f_cab(t, _d): var L: Transform3D = tr.loco_tf(); g.view = 0; var tm: float = t * 1.0; cam.fov = 66; cam.global_transform = L * Transform3D(Basis(Vector3.UP, -PI / 2 + .10 * sin(tm * .8)) * Basis(Vector3.RIGHT, -.30 + .05 * eio(t / D)), Vector3(-5.05, 3.22, .42) + Vector3(0, sin(tm * 13.0) * .006, cos(tm * 9.0) * .004)); if filming and (t > .25 and not st.has("a")): st.a = 1; g._press("shovel")
func s_wheels(): train(["loco", "tender", "hopper", "hopper", "hopper"], 1650.0, 15.0); w.set_time(9.5, true)
func f_wheels(t, _d): var L: Transform3D = tr.loco_tf(); var u: float = t / D; look(L * Vector3(lerpf(-1.5, 4.2, u), 1.05, lerpf(-4.6, -5.4, u)), L * Vector3(lerpf(1.0, 2.0, u), lerpf(1.0, 1.6, u), 0), 52)
func s_bridge(): train(["loco", "tender", "coach", "coach", "coach"], 2905.0 if not still else 2965.0, 17.0); w.set_time(18.0, true)
func f_bridge(t, _d): var u: float = t / D; look(P(3050.0, Vector3(0, 13.0, 78.0 - 8.0 * u)), P(lerpf(2935.0, 2985.0, u), Vector3(0, -3.5, 0)), 36)
func s_people():
	train(["loco", "tender", "coach", "coach"], g.station("pinegate").s + 34.0, 0.0); w.set_time(16.2, true); g.crowd.wait_at(g.station("pinegate"), 12); for f in g.crowd.folk: f.position.x = randf_range(-9.0, 7.5)
func go_people(): g.crowd.board()
func f_people(t, _d): var b := base_at("pinegate"); var u := eio(t / D); look(b * Vector3(lerpf(12.6, 11.2, u), 2.25, lerpf(6.6, 6.2, u)), b * Vector3(0.0, 1.75, 3.6), 50)
func s_ada(): g.st.d.at = "millbrook"; train(["loco", "tender"], g.station("millbrook").s + 34.0, 0.0); w.set_time(9.5, true); g.foot.begin(true); g.foot.layer.visible = false; g.foot.pos = Vector2(-5.8, 11.35); g.foot.with = "clerk"; g.foot.cam_t = g.foot.base * Transform3D(Basis(), Vector3(-5.7, 2.05, 11.9)); g.mode = "foot"
func go_ada(): g.voice.stream = load("res://voice/c_first.ogg"); g.saying = "c_first"; g.voice.play(float(OS.get_environment("ADA") if OS.get_environment("ADA") != "" else "3.22"))
func f_ada(t, _d):
	var b: Transform3D = g.foot.base; g.foot.with = "clerk"; g.foot.ease = 1.0; var u := eio(t / D); for k in g.foot.folk: g.foot.folk[k].visible = false
	if not st.has("f"):
		set_node.global_transform = b * Transform3D(Basis(), Vector3(0, .55, 0)); st.f = folk("clerk", Vector3(-6, 0, 13.75), PI, "idle2"); st.f.set_amb(.22)
		for k in w.trees:
			for n in w.trees[k].nodes: n.layers = 0
	var f = st.f; var c := b * Vector3(lerpf(-5.45, -5.62, u), .55 + f.h - .10, lerpf(12.05, 12.25, u)); g.foot.cam_t = Transform3D(Basis(), c); f.look_at_pt = c; f.talking = filming and g.voice.playing; look(c, b * Vector3(-6.0 + .16, .55 + f.h - .13, 13.75), 27)
func x_ada(): g.voice.stop(); g.saying = ""; g.foot.end(); g.mode = "drive"
func s_crash(): g.st.d.at = "millbrook"; train(["loco", "tender", "boxcar", "boxcar", "boxcar", "boxcar"], float(OS.get_environment("CRS") if OS.get_environment("CRS") != "" else "2350"), 20.0); w.set_time(16.5, true); physics_on = false
func go_crash(): g.st.d.job = {g = "wheat", to = "pinegate", toname = "Pinegate", cars = 4, t = 20.0, pay = 100.0, mins = 60, left = 60.0, up = true, second = -1}; tr.place(); g._derail("Too fast", false)
func f_crash(_t, _d): if not g.crash: look(P(tr.s_front() + 30.0, Vector3(0, 3, 14)), tr.loco_tf() * Vector3(0, 2, 0), 50)
# ---------- planned
func hide_line(a: float, b: float) -> void:
	for n in w.get_children():
		if n is MultiMeshInstance3D and n.multimesh and n not in w.rail_nodes and n.multimesh.instance_count > 0 and n.visible:
			var q: Vector3 = n.multimesh.get_instance_transform(0).origin; var s: float = w.track.nearest(q); var bb: AABB = n.multimesh.mesh.get_aabb() if n.multimesh.mesh else AABB()
			if s > a - 600 and s < b + 100 and P(s).distance_to(q) < 16.0 and n.multimesh.instance_count <= 40 and bb.size.y > .8 and bb.size.y < 9.0: n.visible = false
		elif n is MeshInstance3D and n.material_override is ShaderMaterial and n.material_override.shader and String(n.material_override.shader.resource_path).ends_with("wire.gdshader"): n.visible = false
const S0 := 760.0
func s_stakes():
	w.set_time(9.4, true); train(["loco", "tender", "boxcar", "flat"], S0 - 260.0, 0.0); hide_line(S0, S0 + 700.0); st.rails = []
	for n in w.rail_nodes:
		var c: int = n.multimesh.instance_count; var m: Vector3 = n.multimesh.get_instance_transform(c / 2).origin; var s: float = w.track.nearest(m)
		if s > S0 - 140.0 and s < S0 + 1500.0 and P(s).distance_to(m) < 9.0: st.rails.append([n, w.track.nearest(n.multimesh.get_instance_transform(0).origin), c]); n.multimesh.visible_instance_count = 0
	st.k = []; var wood := StandardMaterial3D.new(); wood.albedo_color = Color(.62, .47, .30); wood.roughness = .9; var red := StandardMaterial3D.new(); red.albedo_color = Color(.80, .16, .08); red.roughness = .8; red.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bm := BoxMesh.new(); bm.size = Vector3(.09, 1.7, .09); bm.material = wood; var fm := BoxMesh.new(); fm.size = Vector3(.62, .36, .02); fm.material = red
	for i in 44:
		var s: float = S0 - 20.0 + i * 11.0; var n := Node3D.new(); var a := MeshInstance3D.new(); a.mesh = bm; a.position.y = .8; n.add_child(a); var f := MeshInstance3D.new(); f.mesh = fm; f.position = Vector3(.34, 1.45, 0); n.add_child(f); set_node.add_child(n); var t: Transform3D = w._level(P2(s)); n.transform = t * Transform3D(Basis(Vector3.UP, PI / 2 + randf_range(-.3, .3)) * Basis(Vector3.RIGHT, randf_range(-.06, .06)), Vector3(0, -.75, 0)); n.scale = Vector3.ONE * .001; st.k.append([n, s, n.position])
func P2(s: float) -> Transform3D: return w.at_track(s)
func f_stakes(t, _d):
	var u: float = t / D; var cs: float = lerpf(S0 - 34.0, S0 + 6.0, eio(u)); look(P(cs, Vector3(0, lerpf(3.4, 6.8, eio(u)), lerpf(4.6, 6.4, eio(u)))), P(cs + 46.0, Vector3(0, lerpf(.8, -.5, u), 0)), 52)
	var front: float = S0 - 30.0 + 480.0 * pow(clampf(t / 1.7, 0, 1), 1.6); var rf: float = S0 - 140.0 + (640.0 * pow(clampf((t - 1.8) / 2.0, 0, 1), 1.5) + 80.0 * clampf((t - 1.7) / .15, 0, 1))
	for k in st.k:
		var a: float = clampf((front - k[1]) / 14.0, 0, 1); a = 1.0 + 2.2 * pow(a - 1.0, 3) + 1.2 * pow(a - 1.0, 2) if a > 0 else 0.0; var gone: float = clampf((rf - k[1] + 4.0) / 6.0, 0, 1); k[0].scale = Vector3.ONE * maxf(.001, a * (1.0 - gone))
		if filming and a > .5 and not k.size() > 3 and k[1] < S0 + 90.0: k.append(1); g.sound.one("clack%d" % (randi() % 4), k[2], -4.0, 1.5)
	for r in st.rails: r[0].multimesh.visible_instance_count = clampi(int((rf - r[1]) / 2.4), 0, r[2])
func x_stakes(): for r in st.rails: r[0].multimesh.visible_instance_count = -1
func s_town():
	train(["loco", "tender", "coach", "boxcar", "boxcar"], g.station("millbrook").s + 34.0, 0.0); st.h = []; var hs: Array = w.get_meta("houses"); var b := base_at("millbrook")
	if not w.has_meta("more"):
		w.set_meta("more", 1); var rng := RandomNumberGenerator.new(); rng.seed = 5; var made := 0
		for tr_ in 900:
			if made >= 26: break
			var along := rng.randf_range(-150, 110); var side := rng.randf_range(28, 135); var t: Transform3D = w._level(w.at_track(g.station("millbrook").s + along, Vector3(0, 0, side))); var y: float = w.height(t.origin.x, t.origin.z); var ok: bool = maxf(absf(w.height(t.origin.x + 6, t.origin.z) - y), absf(w.height(t.origin.x, t.origin.z + 6) - y)) < 1.5
			for o in hs: if o.distance_to(t.origin) < 16.5: ok = false
			if not ok: continue
			t.origin.y = y + .35; t.basis = t.basis * Basis(Vector3.UP, [0.0, PI / 2, PI, -.3][rng.randi() % 4]); var h = w._place("house%d" % (rng.randi() % 4), t, .3); w._lit(h); hs.append(t.origin); made += 1
	for n in w.prop_nodes:
		for o in hs: if n.position.distance_to(o) < .1 and o.distance_to(b.origin) < 260.0: var l: Vector3 = b.affine_inverse() * n.position; st.h.append([n, n.transform, absf(l.x + 10.0) * .8 + l.z * .6]); break
	st.h.sort_custom(func(a, c): return a[2] < c[2])
func f_town(t, _d):
	var u: float = t / D; w.set_time(lerpf(6.4, 21.3, clampf(u * 1.28, 0, 1)), true); var b := base_at("millbrook"); look(b * Vector3(lerpf(118.0, 92.0, eio(u)), lerpf(25.0, 31.0, eio(u)), lerpf(34.0, 22.0, eio(u))), b * Vector3(-12.0, 1.0, lerpf(44.0, 46.0, u)), 44)
	for i in st.h.size():
		var h: Array = st.h[i]; var a: float = clampf((t - .2 - i * 2.3 / st.h.size()) / .4, 0, 1); var e: float = 1.0 + 2.0 * pow(a - 1.0, 3) + 1.0 * pow(a - 1.0, 2); h[0].visible = a > 0.0; h[0].transform = h[1] * Transform3D(Basis().scaled(Vector3(lerpf(.86, 1.0, a), maxf(.02, e), lerpf(.86, 1.0, a))), Vector3.ZERO)
		if filming and a > .3 and h.size() < 4: h.append(1); if i % 3 == 0: g.sound.one("clack%d" % (randi() % 4), h[1].origin, 6.0, .8)
func x_town(): for h in st.h: h[0].visible = true; h[0].transform = h[1]
func s_works(): train(["loco", "tender", "flat", "flat", "flat"], g.station("pinegate").s - 12.0, 5.0); w.set_time(19.7, true)
func f_works(t, _d): var b := base_at("pinegate"); var u := eio(t / D); look(b * Vector3(lerpf(66.0, 58.0, u), lerpf(7.0, 9.0, u), lerpf(-22.0, -26.0, u)), b * Vector3(18.0, 4.0, -24.0), 46)
func s_couple():
	var b := base_at("millbrook"); train(["loco", "tender", "coach"], g.station("millbrook").s + 30.0, 0.0); w.set_time(18.7, true); set_node.global_transform = b * Transform3D(Basis(), Vector3(0, .55, 0)); st.a = folk("lady", Vector3(12.8, 0, 5.6), PI / 2, "idle2"); st.b = folk("gent", Vector3(13.72, 0, 5.5), -PI / 2, "idle2")
func f_couple(t, _d): var b := base_at("millbrook"); var u := eio(t / D); st.a.shape("smile", .5); st.b.shape("smile", .5); st.a.look_at_pt = st.b.global_position + Vector3(0, 1.66, 0); st.b.look_at_pt = st.a.global_position + Vector3(0, 1.52, 0);  var c := b * Vector3(13.26, 2.10, 5.5); var a := lerpf(1.15, .75, u); look(c + b.basis * Vector3(cos(a) * 2.7, .02, sin(a) * 2.5), c + Vector3(0, .0, 0), 23)
func s_table():
	g.st.d.at = "millbrook"; train(["loco", "tender"], g.station("millbrook").s + 34.0, 0.0); w.set_time(23.0, true); g.foot.begin(true); g.foot.layer.visible = false; g.foot.pos = Vector2(.3, 10.0); g.mode = "foot"; var b: Transform3D = g.foot.base; set_node.global_transform = b * Transform3D(Basis(), Vector3(0, .55, 0))
	st.a = folk("gent", Vector3(-.95, 0, 11.35), .55, "talk"); st.b = folk("master", Vector3(1.55, 0, 11.45), -.6, "idle2"); for f in [st.a, st.b]: f.set_amb(.22)
func f_table(t, _d):
	var b: Transform3D = g.foot.base; var u := eio(t / D); g.foot.with = "x"; g.foot.ease = 1.0; var bk = g.foot.folk.banker; bk.look_at_pt = st.a.global_position + Vector3(0, 1.6, 0); st.a.look_at_pt = bk.global_position + Vector3(0, 1.6, 0); st.b.look_at_pt = bk.global_position + Vector3(0, 1.6, 0); var c := b * Vector3(lerpf(.75, .45, u), 2.0, lerpf(9.45, 9.75, u)); g.foot.cam_t = Transform3D(Basis(), c); look(c, b * Vector3(.3, 1.85, 13.3), 58)
func x_table(): g.foot.end(); g.mode = "drive"
func s_oldman():
	var b := base_at("millbrook"); train(["loco", "tender", "coach", "coach"], g.station("millbrook").s + 26.5, 0.0); w.set_time(18.9, true); set_node.global_transform = b * Transform3D(Basis(), Vector3(0, .55, 0)); st.a = folk("amos", Vector3(19.0, 0, 4.9), PI * .80, "idle"); var h: Folk = Folk.make("lady", "idle2"); tr.nodes[0].add_child(h); h.position = Vector3(-4.35, 1.62, .98); h.rotation.y = 0.15; st.h = h
func go_oldman(): v_set = .2; tr.steam.regulator = .6; tr.whistle = true
func f_oldman(t, _d):
	var b := base_at("millbrook"); var u := eio(t / D)
	if filming: v_set = maxf(.06, 1.15 * t); tr.whistle = t > .3 and t < 1.5
	var L: Transform3D = tr.loco_tf(); st.a.look_at_pt = L * Vector3(-4.35, 3.1, 1.0); st.h.look_at_pt = st.a.global_position + Vector3(0, 1.6, 0); look(b * Vector3(lerpf(16.4, 15.8, u), lerpf(2.45, 2.55, u), lerpf(6.6, 6.9, u)), b * Vector3(lerpf(22.6, 28.0, u), 2.25, lerpf(2.4, 1.4, u)), 46)
func x_oldman(): tr.whistle = false; if is_instance_valid(st.h): st.h.queue_free()
func s_night(): train(["loco", "tender", "coach", "coach", "coach", "coach"], 2935.0, 14.0); w.set_time(20.35, true)
func f_night(t, _d): var u: float = t / D; look(P(3045.0, Vector3(0, 14.0, 76.0)), P(lerpf(2945.0, 2985.0, u), Vector3(0, lerpf(1.0, 9.0, eio(u)), 0)), 38)
# ---------- things the game does not have yet
func clear_trees(c: Vector3, r: float, below := -1e9) -> void:
	for k in w.trees:
		for n in w.trees[k].nodes:
			for mm in [n.get_meta("near"), n.get_meta("far")]:
				for i in mm.instance_count:
					var q: Vector3 = mm.get_instance_transform(i).origin
					if Vector2(q.x - c.x, q.z - c.z).length() < r and (below < -1e8 or q.y < below): mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * .0001), q - Vector3(0, 500, 0)))
func smoke(p: Vector3, life: float, sc: float, col: Color, wind: Vector3) -> GPUParticles3D:
	var q: GPUParticles3D = tr._puffs(70, life, sc); if q.get_parent() == null: set_node.add_child(q)
	q.global_position = p; q.visible = true; q.emitting = true; q.amount_ratio = 1.0; var m: ParticleProcessMaterial = q.process_material; m.direction = wind.normalized(); m.spread = 7.0; m.initial_velocity_min = wind.length() * .85; m.initial_velocity_max = wind.length() * 1.1; m.color = col; m.scale_min = sc * .8; m.scale_max = sc * 1.5; return q
func put(n: String, t: Transform3D, wear := .3) -> Node3D: var m: Node3D = Kit.model(n); set_node.add_child(m); m.global_transform = t; Kit.paint(m, Color(.05, .14, .10), Color(.34, .06, .03), wear); return m
const Kit = preload("res://game/kit.gd")
func s_mine(): train(["loco", "tender", "hopper", "hopper", "hopper", "hopper"], g.station("highcrag").s + 104.0, 2.4, 1); w.set_time(10.5, true)
func f_mine(t, _d): var b := base_at("highcrag"); var u := eio(t / D); look(b * Vector3(lerpf(88.0, 82.0, u), lerpf(13.0, 15.0, u), lerpf(9.0, 6.0, u)), b * Vector3(42.0, 4.0, -12.0), 46)
func s_factory():
	var best := 1e9; var bt := Transform3D()
	for i in 110:
		for z in [-38.0, 38.0, -46.0, 46.0]:
			var s: float = 480.0 + i * 20.0; var t: Transform3D = w._level(w.at_track(s, Vector3(0, 0, z))); var lo := 1e9; var hi := -1e9
			for a in [-24, -12, 0, 12, 30]: for c in [-14, 0, 12]: var q: Vector3 = t * Vector3(a, 0, c); var h: float = w.height(q.x, q.z); lo = minf(lo, h); hi = maxf(hi, h)
			var sc: float = (hi - lo) + absf((hi + lo) * .5 - t.origin.y + .6) * .7
			if sc < best: best = sc; t.origin.y = (hi + lo) * .5 + .15; bt = t; st.s = s; st.z = z
	print("factory at ", st.s, " ", st.z, " rough ", best); if st.z < 0: bt = bt * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	st.t = bt; clear_trees(bt.origin, 62.0); put("factory", bt, .35); w._lit(set_node.get_child(0)); train(["loco", "tender", "boxcar", "boxcar", "hopper", "boxcar"], st.s + 6.0, 5.0); w.set_time(17.7, true)
	for q in [Vector3(21.5, 24.3, -2.5), Vector3(26.5, 20.3, 1.5)]: smoke(bt * q, 5.0, 1.9, Color(.24, .22, .21, .6), Vector3(2.4, 5.4, 1.2))
func f_factory(t, _d): var u := eio(t / D); var q: Transform3D = st.t; look(q * Vector3(lerpf(-27.0, -23.0, u), lerpf(5.0, 7.0, u), lerpf(41.0, 39.0, u)), q * Vector3(5.0, 11.0, 2.0), 50)
func s_ship():
	var c: Vector3 = P(2957.0); var river := 1e9; var d := FileAccess.get_file_as_bytes("res://world/river.bin").to_float32_array(); var bd := 1e9; var dirv := Vector3.RIGHT
	for i in range(2, d.size() / 3 - 2): var q := Vector3(d[i * 3], d[i * 3 + 1], d[i * 3 + 2]); var l := Vector2(q.x - c.x, q.z - c.z).length(); if l < bd: bd = l; river = q.y; dirv = Vector3(d[i * 3 + 6] - q.x, 0, d[i * 3 + 8] - q.z).normalized()
	st.y = river + 6.5; print("river ", river, " deck ", c.y, " level ", st.y); var pm := PlaneMesh.new(); pm.size = Vector2(1500, 1500); var mi := MeshInstance3D.new(); mi.mesh = pm; var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = "shader_type spatial; uniform sampler2D n : hint_normal, filter_linear_mipmap, repeat_enable; varying vec3 w; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment(){ vec3 a = texture(n, w.xz * 0.031 + TIME * vec2(0.012, 0.006)).xyz + texture(n, w.zx * 0.083 - TIME * vec2(0.010, 0.016)).xyz - 1.0; NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a.x, 0.0, a.y, 0.0)).xyz * 0.30); ALBEDO = vec3(0.035, 0.085, 0.10); ROUGHNESS = 0.12; SPECULAR = 0.6; }"
	sm.shader = sh; sm.set_shader_parameter("n", load("res://tex/n_rock.png")); mi.material_override = sm; set_node.add_child(mi); mi.global_position = Vector3(c.x, st.y, c.z); clear_trees(c, 420.0, st.y + 1.5)
	var side: float = 1.0; st.dir = dirv; var zc: Vector3 = w.at_track(2957.0).basis.z; if dirv.dot(zc) < 0: dirv = -dirv
	st.dir = dirv; st.c = c; var x: Vector3 = dirv; st.ship = put("ship", Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), Vector3(c.x, st.y, c.z) + dirv * 60.0), .3); w._lit(st.ship); st.pier = put("pier", Transform3D(Basis(x.cross(Vector3.UP), Vector3.UP, -x), Vector3(c.x, st.y + .4, c.z) + dirv * 122.0 + x.cross(Vector3.UP) * 47.0), .4); w._lit(st.pier)
	st.sm = smoke(st.ship.global_transform * Vector3(-5.9, 15.9, 0), 4.5, 1.7, Color(.22, .21, .21, .6), Vector3(0, 3.6, 0) - dirv * 4.5); train(["loco", "tender", "hopper", "hopper", "boxcar", "boxcar"], 2960.0, 9.0); w.set_time(17.8, true)
func f_ship(t, _d):
	var u: float = t / D; var x: Vector3 = st.dir; var z: Vector3 = x.cross(Vector3.UP); var o := Vector3(st.c.x, st.y, st.c.z); st.ship.global_position = o + x * (58.0 + 5.0 * t) + Vector3(0, .12 * sin(t * 1.4), 0); st.sm.global_position = st.ship.global_transform * Vector3(-5.9, 15.9, 0)
	look(o + x * lerpf(160.0, 155.0, u) + z * 27.0 + Vector3(0, lerpf(6.5, 7.5, u), 0), o + x * 72.0 + z * 4.0 + Vector3(0, 8.5, 0), 42)
