extends Node3D
const Kit = preload("res://game/kit.gd")
const World = preload("res://game/world.gd")
const Train = preload("res://game/train.gd")
const Sound = preload("res://game/sound.gd")
const State = preload("res://game/state.gd")
const Hud = preload("res://game/hud.gd")
const Ui = preload("res://game/ui.gd")
const LIVERY := [Color(.055, .20, .105), Color(.028, .030, .036), Color(.34, .03, .022), Color(.03, .085, .25), Color(.26, .13, .04)]
const CLOCK := 60.0          # one real second is one minute of railway time /60
var st := State.new()
var world: World
var tr: Train
var sound: Sound
var hud: Hud
var ui: Ui
var cam: Camera3D
var modal := false
var mode := "load"           # title, office, drive
var view := 0                # 0 cab, 1 lean out, 2 chase, 3 trackside, 4 roof
var yaw := 0.0
var pitch := 0.0
var orbit := Vector2(-2.6, .22)
var dist := 26.0
var action := ""
var action_id := ""
var trouble := false
var voice: AudioStreamPlayer
var lines := {}
var vq: Array = []
var said := {}
var saying := ""
var helper_t := 0.0
var helper_f := 0.0
var side_cam := Vector3.ZERO
var stall_t := 0.0
var rough := 0.0
var over_t := 0.0
var prev_s := 0.0
var fill := ""
var fade: ColorRect
var splash: Control
var fps_t := 0.0
var fps_n := 0
var scale3 := .72
var lean := 0.0
var shake := 0.0
var save_t := 0.0
var notch_t := 0.0
var alive := 0.0
var derailed := false
var idle_t := 0.0
var auto_view := 0.0

func version_text() -> String:
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build.json")); return "Version %s (build %d)" % [b.name, int(b.content)]
func _ready() -> void:
	Engine.max_fps = 30; Kit.setup(); lines = JSON.parse_string(FileAccess.get_file_as_string("res://voice/lines.json")); get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var cl := CanvasLayer.new(); cl.layer = 9; add_child(cl); splash = load("res://game/splash.gd").new(); cl.add_child(splash)
	fade = ColorRect.new(); fade.color = Color(0, 0, 0, 0); fade.visible = false; fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(fade)
	if not st.load_(): st.fresh()
	world = World.new(); add_child(world); world.day = int(st.d.day); world.hour = float(st.d.hour)
	await world.build(func(t, f): splash.set_p(t, f); await get_tree().process_frame; await get_tree().process_frame)
	tr = Train.new(); add_child(tr); tr.setup(world); sound = Sound.new(); add_child(sound); sound.setup(tr, world)
	cam = Camera3D.new(); cam.far = 9500; cam.near = .08; cam.fov = 62; add_child(cam); cam.make_current()
	voice = AudioStreamPlayer.new(); voice.bus = "Voice"; add_child(voice); voice.finished.connect(_voice_done)
	var hl := CanvasLayer.new(); hl.layer = 2; add_child(hl); hud = Hud.new(); hud.tr = tr; hud.world = world; hud.game = self; hl.add_child(hud); hud.pressed.connect(_press); hud.visible = false
	ui = Ui.new(); ui.game = self; add_child(ui); quality(int(st.d.quality)); st.apply(tr.steam); tr.livery = LIVERY[int(st.d.livery)]; _stand(); world.update(1.0, tr.loco_tf().origin, 9999); await get_tree().process_frame; await get_tree().process_frame
	await _warm(); splash.done(); to_title(false); ui.root.modulate.a = 0.0; var tw := create_tween(); tw.tween_interval(.6); tw.tween_property(ui.root, "modulate:a", 1.0, .5); _probe()
func _warm() -> void:
	splash.set_p("Raising steam", .92); var keep := world.hour; tr.steam.psi = 165.0; tr.steam.chest = 60.0; tr.whistle = true; tr.steam.safety = true; hud.visible = true; mode = "warm"
	var spots := [[330.0, 11.0], [2700.0, 11.0], [2950.0, 18.4], [world.info.stations[1].s, 11.0], [7300.0, 11.0], [world.info.tunnel[0] - 60.0, 22.0], [world.info.tunnel[0] + 40.0, 11.0], [world.info.stations[2].s, 11.0], [330.0, keep]]
	for i in spots.size():
		world.set_time(spots[i][1], true)
		for a in [0.0, 2.1, 4.2]:
			var t: Transform3D = world.at_track(spots[i][0], Vector3(0, 4.0, 3.2)); cam.global_transform = Transform3D(t.basis * Basis(Vector3.UP, a), t.origin); world.update(1.0, t.origin, 9999); tr.animate(.03); tr.place(); await get_tree().process_frame; await get_tree().process_frame
		splash.set_p("Raising steam", .92 + .08 * i / spots.size())
	tr.whistle = false; tr.steam.safety = false; tr.steam.chest = 0.0; hud.visible = false; tr.steam.psi = 118.0; world.set_time(keep, true); mode = "load"
func _probe() -> void:
	if FileAccess.file_exists("/storage/emulated/0/Android/data/com.shinigami63.firebox/files/demo.txt"): add_child(load("res://game/demo.gd").new())
	elif FileAccess.file_exists("/storage/emulated/0/Android/data/com.shinigami63.firebox/files/bench.txt"): add_child(load("res://game/bench.gd").new())

# ---------- places
func station(id: String) -> Dictionary: 
	for q in world.info.stations: if q.id == id: return q
	return world.info.stations[0]
func tare(k: String) -> float: return Train.SPEC[k].tare / 1000.0
func next_station() -> Dictionary:
	var s: float = tr.s_front() + 2.0 * tr.dir(); var j = st.d.job
	if j != null: var q := station(j.to); return {name = q.name, dist = (q.s + 30.0 * tr.dir() - tr.s_front()) * tr.dir(), id = q.id}
	var best := {}; for q in world.info.stations: var dd: float = (q.s - s) * tr.dir(); if dd > -90 and (best.is_empty() or dd < best.dist): best = {name = q.name, dist = dd, id = q.id}
	return best if not best.is_empty() else {name = "End of line", dist = 0.0, id = ""}
var curve_slow: Array = []
var side_g := 0.0; var squeal := 0.0; var fine_t := 0.0; var town_t := 0.0
func town_at(s: float) -> bool:
	for q in world.info.stations: if absf(s - q.s) < 230: return true
	return false
func limit_at(s: float) -> int:
	if town_at(s): return 30
	if (s > 6900 and s < 8400) or (s > world.info.tunnel[0] - 60 and s < world.info.tunnel[1] + 60) or (s > world.info.bridge[0] - 40 and s < world.info.bridge[1] + 40): return 45
	if curve_slow.is_empty(): for i in int(world.track.length / 20.0) + 2: curve_slow.append(world.track.curve_at(clampf(i * 20.0, 21.0, world.track.length - 21.0)) > .00205)
	return 45 if curve_slow[clampi(int(s / 20.0), 0, curve_slow.size() - 1)] else 60
func _stand(job = null, d := 1) -> void:
	var q := station(st.d.at); var kinds := [{kind = "loco"}, {kind = "tender"}]
	if job != null: d = 1 if job.up else -1; for i in int(job.cars): kinds.append({kind = st.GOODS[job.g].car, load = job.t * 1000.0})
	elif q.id == "highcrag": d = -1
	tr.make(kinds, q.s + 34.0 * d, d); tr.steam.slip = 0; prev_s = tr.s_front()

# ---------- flow
func _fade(cb: Callable, t := .45) -> void:
	fade.visible = true; var tw := create_tween(); tw.tween_property(fade, "color:a", 1.0, t); await tw.finished; await cb.call(); world.update(1.0, tr.loco_tf().origin, 9999); await get_tree().process_frame; await get_tree().process_frame; var t2 := create_tween(); t2.tween_property(fade, "color:a", 0.0, t); t2.tween_callback(func(): fade.visible = false)
func to_title(save := true) -> void:
	if save: _keep()
	mode = "title"; hud.visible = false; hush(); var tt := tr.loco_tf(); var cdir := tt.basis * Vector3(.55, 0, -1); world.az_over = atan2(cdir.z, cdir.x) + .35; world.set_time(17.6, true); ui.title(st.has_save()); _idle_steam()
func _idle_steam() -> void: var s := tr.steam; s.regulator = 0; s.brake = 1; s.brake_cyl = 1; s.injector = false; s.blower = false; s.sand = false; tr.whistle = false; tr.bell_on = false
func start(new: bool) -> void:
	world.az_over = 99.0; world.set_time(float(st.d.hour), true)
	if new: st.fresh(); st.make_jobs(world.info.stations, 4); st.save(); world.day = 1; world.set_time(float(st.d.hour), true); st.apply(tr.steam); tr.steam.fire = 150; tr.steam.psi = 118; tr.livery = LIVERY[0]
	said.clear()
	if st.d.job != null and st.d.has("run"): _fade(_resume)
	else: _fade(func(): _stand(); enter_office(); if int(st.d.trips) == 0: say("welcome", true); vq.append("pickjob"))
func _resume() -> void:
	var r: Dictionary = st.d.run; _stand(st.d.job); var off: float = r.s - tr.s_front(); for q in tr.con.veh: q.s += off
	for k in ["psi", "water", "fire", "heat", "tender_water", "tender_coal", "sand_left"]: tr.steam.set(k, float(r.get(k, tr.steam.get(k))))
	tr.steam.broken = bool(r.get("broken", false)); tr.steam.plug_blown = bool(r.get("plug_blown", false)); rough = float(r.get("rough", 0.0)); tr.place(); _drive()
func enter_office() -> void:
	mode = "office"; hud.visible = false; _idle_steam(); if st.d.jobs.is_empty(): st.make_jobs(world.info.stations)
	_keep(); ui.office("jobs" if ui.tab == "advisor" else "")
func _keep() -> void:
	if tr.nodes.is_empty(): return
	var s := tr.steam; st.d.cond = s.condition; st.d.coal = s.tender_coal; st.d.water = s.tender_water; st.d.sand = s.sand_left; st.d.hour = world.hour; st.d.day = world.day
	if mode == "drive" and st.d.job != null: st.d.run = {s = tr.s_front(), psi = s.psi, water = s.water, fire = s.fire, heat = s.heat, tender_water = s.tender_water, tender_coal = s.tender_coal, sand_left = s.sand_left, broken = s.broken, plug_blown = s.plug_blown, rough = rough}
	st.save()
func accept(j: Dictionary) -> void:
	hush(); ui.close(); var k := j.duplicate(); k.left = float(j.mins); st.d.job = k; st.d.jobs = []; st.d.erase("run"); rough = 0.0; derailed = false
	_fade(func(): _stand(k); var s := tr.steam; s.used_coal = 0; s.used_water = 0; s.psi = maxf(s.psi, 112.0); s.fire = clampf(s.fire + s.fresh, 120.0, 200.0); s.fresh = 0.0; s.water = clampf(s.water, .62, .8); s.heat = maxf(s.heat, .5); s.brake = 1.0; s.brake_cyl = 1.0; s.reverser = 0.0; s.regulator = 0.0; _drive())
func _drive() -> void:
	mode = "drive"; hud.visible = true; view = 0; yaw = 0; pitch = 0; stall_t = 0; helper_t = 0; ui.close(); _keep(); if int(st.d.trips) == 0: say("cab", true)
	hud.say("%s for %s" % [st.GOODS[st.d.job.g].name, st.d.job.toname], 4.0)
func arrive() -> void:
	var j: Dictionary = st.d.job; var s := tr.steam; mode = "result"; hud.visible = false; _idle_steam(); var L := []; var late: bool = j.left <= 0.0; var ok: bool = rough < 1.0
	st.d.at = j.to; st.money(j.pay, "%s to %s" % [st.GOODS[j.g].name, j.toname]); L.append(["Freight" if j.g != "people" else "Tickets", j.pay])
	if not late: st.money(j.bonus, "On-time bonus"); L.append(["On-time bonus", j.bonus])
	if j.g == "people" and rough > .6: var cut: float = -roundf(j.pay * .2); st.money(cut, "Refunds for a rough ride"); L.append(["Refunds for a rough ride", cut])
	if j.g != "people" and rough > .5: var cut2: float = -roundf(j.pay * clampf((rough - .5) * .2, .04, .4)); st.money(cut2, "Damaged goods"); L.append(["Damaged goods", cut2])
	if st.d.fireman: st.charge(24, "Tom's wages"); L.append(["Tom's wages", -24.0])
	var wear: float = .010 + .0022 * j.km + rough * .02 + (.008 if not late else 0.0); s.condition = maxf(.2, s.condition - wear); st.deliver(j); st.d.trips = int(st.d.trips) + 1; st.d.km += j.km; st.d.rep = clampf(st.d.rep + (3.0 if not late and ok else (1.2 if ok else .2)), 0, 100); st.d.credit = 3000.0 + st.d.rep * 90.0
	var total := 0.0; for e in L: total += e[1]
	st.d.job = null; st.d.erase("run"); st.make_jobs(world.info.stations); tr.repaint(); sound.ui("coin", -4.0); _keep(); ui.result(L, total, "%d kg of coal and %d litres of water used. Refill from the office, on the Jobs page." % [int(s.used_coal), int(s.used_water)])
	say("late" if late else ("rough" if not ok else "arrive"), true); if int(st.d.trips) == 1: vq.append("t_money")
func give_up() -> void: ui.close(); _fade(func(): st.d.rep = maxf(0, st.d.rep - 6); st.d.job = null; st.d.erase("run"); st.make_jobs(world.info.stations); _stand(); enter_office())

# ---------- office actions
func fill_cost() -> float: var s := tr.steam; return roundf((s.coal_cap - s.tender_coal) * .055 + (s.water_cap - s.tender_water) * .0015 + (1.0 - s.sand_left) * 6.0)
func fill_up() -> void: st.charge(fill_cost(), "Coal, water and sand"); var s := tr.steam; s.tender_coal = s.coal_cap; s.tender_water = s.water_cap; s.sand_left = 1.0; sound.ui("shovel1"); sound.ui("hiss_short", -14); _keep(); ui.office()
func repair_cost() -> float: return roundf((1.0 - tr.steam.condition) * 780.0)
func repair() -> void: st.money(-repair_cost(), "Workshop repair"); tr.steam.condition = 1.0; tr.steam.broken = false; tr.repaint(); sound.ui("clack2"); _pass(3.0); ui.office()
func buy(id: String, c: float) -> void:
	if st.d.cash < c: say("poor", true); return
	var nm := id; for u in st.UP: if u.id == id: nm = u.name
	st.money(-c, {"fireman": "Hired Tom", "coach": "Passenger coach"}.get(id, nm)); sound.ui("coin", -5)
	match id:
		"fireman": st.d.fireman = true; say("hire", true)
		"coach": st.d.coaches = int(st.d.coaches) + 1; st.make_jobs(world.info.stations); say("t_people", true)
		_: _keep(); st.d.ups.append(id); st.apply(tr.steam); say("upgrade", true)
	_keep(); ui.office()
func paint(i: int) -> void:
	if int(st.d.livery) == i: return
	if st.d.cash < 40: say("poor", true); return
	st.money(-40, "New paint"); st.d.livery = i; tr.livery = LIVERY[i]; tr.repaint(); _keep(); ui.office()
func loan(v: float) -> void: st.d.cash += v; st.d.loan = maxf(0, st.d.loan + v); st.d.log.push_front([int(st.d.day), "Bank loan" if v > 0 else "Paid the bank", v]); sound.ui("coin", -8); _keep(); ui.office()
func wait_jobs() -> void: _pass(6.0); st.make_jobs(world.info.stations); _keep(); ui.office()
func _pass(h: float) -> void: 
	var a := world.hour + h; if a >= 24.0: _day()
	world.set_time(a)
func _day() -> void:
	world.day += 1; st.d.day = world.day - 1; var i := st.new_day(); st.d.day = world.day; if i > 0 and mode == "drive": hud.say("Bank interest paid: $%d" % int(i))
	if world.season() == 3 and not st.d.said.has("winter"): st.d.said["winter"] = 1; say("winter")
func quality(q: int) -> void: st.d.quality = q; world.set_quality(q); scale3 = [.60, .72, 1.0][q]; get_viewport().scaling_3d_scale = scale3; get_viewport().msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; get_viewport().mesh_lod_threshold = [3.0, 2.0, 1.0][q]

# ---------- advisor voice
func say(id: String, force := false) -> void:
	if not lines.has(id): return
	if not force:
		if not st.d.get("tips", true) or saying != "" or Time.get_ticks_msec() - int(said.get(id, -999999)) < 75000: return
	said[id] = Time.get_ticks_msec()
	if force: vq.clear(); voice.stop()
	saying = id; voice.stream = load("res://voice/%s.ogg" % id); voice.play(); ui.caption(lines[id])
func hush() -> void: vq.clear(); voice.stop(); saying = ""; ui.caption("")
func _voice_done() -> void:
	saying = ""; ui.caption(""); if vq.size() > 0: var n: String = vq.pop_front(); saying = n; said[n] = Time.get_ticks_msec(); voice.stream = load("res://voice/%s.ogg" % n); voice.play(); ui.caption(lines[n])

# ---------- help
func rescues() -> Array:
	var s := tr.steam; var hill: bool = world.track.grade_at(tr.s_front()) * tr.dir() > .004
	return [{id = "supply", name = "Supply crew", what = "Brings 500 kg of coal and 3,000 litres of water, and relights the fire if it is out.", cost = 90.0, on = absf(tr.con.speed()) < 1.0}, {id = "helper", name = "Helper engine", what = "Couples on behind and pushes you over the top of the climb." , cost = 160.0, on = hill and helper_t <= 0}, {id = "mechanic", name = "Mechanic", what = "Fixes a breakdown or a blown boiler plug, right where you stand.", cost = 140.0, on = (s.broken or s.plug_blown or s.condition < .5) and absf(tr.con.speed()) < 1.0}]
func rescue(q: Dictionary) -> void:
	ui.close(); st.charge(q.cost, "Emergency: " + q.name.to_lower()); say("rescue", true); var s := tr.steam
	_fade(func():
		match q.id:
			"helper": helper_t = 1.0; helper_f = 0.0; _late(6)
			"supply":
				s.tender_coal = minf(s.coal_cap, s.tender_coal + 500); s.tender_water = minf(s.water_cap, s.tender_water + 3000); s.water = maxf(s.water, .55)
				if s.fire < 80: _relight()
			"mechanic":
				s.broken = false; s.condition = maxf(s.condition, .5)
				if s.plug_blown: s.plug_blown = false; s.water = .6; _relight()
		if q.id != "helper": _late(10)
		sound.one("whistle_full", tr.nodes[-1].global_position - tr.loco_tf().basis.x * 30.0, -4, 1.12))
func _relight() -> void: var s := tr.steam; s.fire = 150.0; s.heat = .45; s.psi = maxf(minf(s.psi, 110.0), 85.0)
func _late(m: float) -> void: st.d.job.left = maxf(0, st.d.job.left - m); world.set_time(world.hour + m / 60.0)

# ---------- input
func _press(id: String) -> void:
	match id:
		"pause": ui.pause()
		"phone": ui.phone()
		"view": view = (view + 1) % 5; side_cam = Vector3.ZERO; yaw = 0; pitch = 0; hud.say(["Cab", "Leaning out", "Outside", "Trackside", "On the roof"][view], 1.2)
		"shovel": if tr.shovel(): sound.one("shovel%d" % (randi() % 3), tr.loco_tf() * Vector3(-3.6, 2, 0), -3.0)
		"action": if action_id == "arrive": arrive()
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: if tr and mode != "load": _keep()
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and ui: if mode == "drive": (ui.close() if modal else ui.pause())

# ---------- every frame
func _physics_process(dt: float) -> void:
	if mode == "load" or mode == "warm" or tr == null or tr.nodes.is_empty(): return
	var driving: bool = mode == "drive" and not (modal and ui.kind in ["pause", "phone", "crash"])
	if mode == "drive" and not driving: return
	var s := tr.steam
	if mode != "drive": s.fire = maxf(s.fire, 120.0); s.psi = maxf(s.psi, 105.0); s.water = maxf(s.water, .6); s.regulator = 0.0; tr.con.step(dt, 0.0, 1.0, 1.0, true); s.step(dt, 0.0, 0.0); return
	var push := 0.0
	if helper_t > 0.0:
		var g: float = world.track.grade_at(tr.s_front()) * tr.dir(); helper_f = move_toward(helper_f, 78000.0 if tr.con.speed() < 8.5 and s.regulator > .05 else 15000.0 if s.regulator > .05 else 0.0, 26000.0 * dt); push = helper_f; if g < .001: helper_t -= dt * .15; if helper_t <= 0: hud.say("Helper engine uncoupled")
	if st.d.fireman: _tom(dt)
	tr.physics(dt, world.rain * .8 + (.35 if world.season() == 3 else 0.0), push); _rules(dt)
func _tom(dt: float) -> void:
	var s := tr.steam; notch_t -= dt; if notch_t > 0: return
	notch_t = 1.6; var want: float = 215.0 + clampf(world.track.grade_at(tr.s_front() + 300 * tr.dir()) * tr.dir(), 0, .03) * 3400.0
	if s.fire + s.fresh < want and s.fresh < 20: if tr.shovel(): sound.one("shovel%d" % (randi() % 3), tr.loco_tf() * Vector3(-3.6, 2, 0), -6.0)
	if s.water < .56: s.injector = true
	elif s.water > .74: s.injector = false
	s.blower = s.psi < s.max_psi - 25 and s.draft < .4
func _rules(dt: float) -> void:
	var s := tr.steam; var v: float = tr.con.speed(); var p: float = tr.s_front(); var d := tr.dir(); var T: float = world.track.length; var kmh := absf(v) * 3.6
	st.d.job.left = maxf(0.0, st.d.job.left - dt / 60.0 * (CLOCK / 60.0)); hud.cur_limit = limit_at(p)
	var h0 := world.hour; world.set_time(world.hour + dt / 60.0); if world.hour < h0: _day()
	# end of the line
	var front := p + 6.0 * d; var rear: float = tr.con.veh[-1].s - 7.0 * d
	for e in [front, rear]:
		if (e < 8.5 or e > T - 8.5) and absf(v) > .05:
			var out: bool = (e < 8.5 and v * d < 0) or (e > T - 8.5 and v * d > 0)
			if out: if absf(v) > 3.0: _derail("You ran into the buffers"); return
			if out: for q in tr.con.veh: q.v = 0.0
	# curves and speed
	# sideways force: first the wheel flanges squeal, then the load shifts, then she leaves the rails. Tall loads go over sooner.
	side_g = lerpf(side_g, v * v * world.track.curve_at(clampf(p, 21, T - 21)), minf(1.0, dt * 3.0)); var tall: float = .88 if st.d.job.g in ["lumber", "people"] else 1.0
	squeal = clampf((side_g - .50) / .5, 0, 1)
	if side_g > 1.42 * tall: _derail("Too fast for the curve"); return
	if side_g > .84 * tall: rough += dt * (side_g - .7) * .35; shake = maxf(shake, (side_g - .7) * 1.1); hud.say("The load is shifting! Slow down" if st.d.job.g != "people" else "Passengers are being thrown about!", .4)
	# towns: people live by the line, so speeding there gets reported
	fine_t = maxf(0.0, fine_t - dt); town_t = town_t + dt if town_at(p) and kmh > hud.cur_limit + 7 else 0.0
	if town_t > 3.0 and fine_t <= 0.0: fine_t = 40.0; var f: float = 15.0 + roundf((kmh - hud.cur_limit) * .8); st.charge(f, "Fine: speeding through town"); st.d.rep = maxf(0, st.d.rep - 1.5); hud.say("Fined $%d. %d km/h through town, the limit is %d" % [int(f), int(kmh), hud.cur_limit], 4.0); sound.ui("coin", -8.0)
	hud.next_limit = 0
	for a in [100.0, 200.0, 300.0, 400.0]: var nl := limit_at(clampf(p + a * d, 0, T)); if nl < hud.cur_limit: hud.next_limit = nl; hud.next_dist = a; break
	over_t = over_t + dt if kmh > hud.cur_limit + 6 else 0.0
	if over_t > 1.5: say("fast"); s.condition = maxf(.2, s.condition - dt * .00012)
	if s.slip > 1.0: s.condition = maxf(.2, s.condition - dt * .0004)
	if tr.con.clank > .9: rough += tr.con.clank * .12; shake = maxf(shake, tr.con.clank * .4)
	elif tr.con.clank > .35: shake = maxf(shake, tr.con.clank * .15)
	if not s.broken and s.condition < .45 and absf(v) > 2 and randf() < dt * (.45 - s.condition) * .02: s.broken = true; sound.one("clack0", tr.loco_tf().origin, 4, .5); say("broken", true)
	# arriving
	var j: Dictionary = st.d.job; var q := station(j.to); var off: float = (p - q.s) * d; action = ""; action_id = ""
	var inside: bool = off > -28.0 and off < 74.0
	if inside: 
		if absf(v) < .25: action = "Unload the train" if j.g != "people" else "Let passengers off"; action_id = "arrive"
		elif absf(v) < 4: hud.say("Stop here", .3)
	if off > 76.0 and off < 400.0 and v > 0.2: say("overrun")
	# advice
	var g: float = world.track.grade_at(p) * d; var ahead: float = world.track.grade_at(clampf(p + 450.0 * d, 0, T)) * d; trouble = s.broken or s.plug_blown or stall_t > 8.0 or (s.fire < 15 and s.psi < 60)
	if s.plug_blown:
		if not said.has("plug"): say("plug", true)
	elif s.water < .16: say("water_crit")
	elif s.water < .36 and not s.injector: say("water")
	elif s.water > .93 and s.injector: say("water_high")
	elif s.slip > .8: say("slip")
	elif s.fresh > 75: say("smother")
	elif s.fire + s.fresh < 70: say("fire_low")
	elif s.safety: say("safety")
	elif s.psi < 72 and s.regulator > .3: say("psi_low")
	elif off > -900 and off < -300 and v > 4: say("approach")
	elif ahead > .015 and g < .008 and v > 3: say("hill")
	elif (world.info.tunnel[0] - p) * d > 0 and d > 0 and world.info.tunnel[0] - p < 170 and v > 1 or (d < 0 and p - world.info.tunnel[1] > 0 and p - world.info.tunnel[1] < 170 and v > 1): say("tunnel")
	elif d > 0 and absf(p - world.info.bridge[0] + 60) < 40 and v > 1 or (d < 0 and absf(p - world.info.bridge[1] - 60) < 40 and v > 1): say("bridge")
	elif world.night > .5 and world.hour > 19 and not said.has("night"): say("night")
	stall_t = stall_t + dt if (absf(v) < .3 and s.regulator > .6 and s.brake_cyl < .1 and absf(s.reverser) > .5 and g > .008) else maxf(0, stall_t - dt); if stall_t > 9.0: say("stall")
	_teach(dt, v, kmh); save_t += dt; if save_t > 20.0: save_t = 0; _keep()
	prev_s = p; shake = maxf(shake, absf(tr.con.jolt) * .02)
func _teach(dt: float, v: float, kmh: float) -> void:
	var s := tr.steam; hud.hint_ids = []; if int(st.d.trips) > 0:
		if kmh > 22 and absf(s.reverser) > .62: idle_t += dt; if idle_t > 14: idle_t = 0; say("notch_again")
		return
	var t := int(st.d.tut)
	match t:
		0: if saying != "cab": st.d.tut = 1; say("shovel", true); s.used_coal = 0
		1: hud.hint_ids = ["shovel"]; if s.used_coal >= 24 and saying == "": st.d.tut = 2; say("start", true)
		2: hud.hint_ids = (["reverser"] if s.reverser < .5 else (["brake"] if s.brake > .05 else ["regulator"])); if kmh > 14: st.d.tut = 3; say("notch", true)
		3: hud.hint_ids = ["reverser"]; if s.reverser < .5 and s.reverser > .1: st.d.tut = 4
func _derail(why: String) -> void:
	if derailed: return
	derailed = true; for q in tr.con.veh: q.v = 0.0
	tr.steam.regulator = 0; shake = 2.5; sound.one("clack0", tr.loco_tf().origin, 8, .4); sound.one("hiss_short", tr.loco_tf().origin, 6); say("derail", true); st.d.rep = maxf(0, st.d.rep - 8); tr.steam.condition = maxf(.25, tr.steam.condition - .22); st.charge(260, "Breakdown crane")
	ui.crash(why, "The breakdown crane costs $260 and the engine is damaged. The load goes on by road, and you are taken back to %s." % station(st.d.at).name, "Back to the office", func(): _fade(func(): st.d.job = null; st.d.erase("run"); st.make_jobs(world.info.stations); _stand(); derailed = false; enter_office()))
func _process(dt: float) -> void:
	if mode == "load" or mode == "warm" or tr == null or tr.nodes.is_empty(): return
	dt = minf(dt, .1); tr.animate(dt); if tr.shovel_t > 0: tr.shovel_t -= dt
	_camera(dt); world.update(dt, cam.global_position); sound.cab = mode == "drive" and view == 0; sound.update(dt); shake = move_toward(shake, 0.0, dt * 2.2)
	alive += dt; if alive > 8.0 and alive < 900.0: alive = 1000.0; load("res://boot.gd").confirm()
	# keep the frame rate steady: lower the 3D resolution a little when the phone struggles
	fps_t += dt; fps_n += 1
	if fps_t > 2.5 and not has_meta("bench") and (not modal or mode != "drive"):
		var f := fps_n / fps_t; if has_meta("demo"): print("perf fps %.1f gpu %.1f res %.2f draws %d view %d s %d" % [f, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), scale3, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), view, int(tr.s_front())])
		var mx: float = [.60, .72, 1.0][int(st.d.quality)]; if f < 27.0: scale3 = maxf(.56, scale3 - .04)
		elif f > 29.2 and scale3 < mx: scale3 = minf(mx, scale3 + .03)
		if absf(get_viewport().scaling_3d_scale - scale3) > .02: get_viewport().scaling_3d_scale = scale3
		fps_t = 0; fps_n = 0
	elif fps_t > 2.5: fps_t = 0; fps_n = 0
func _camera(dt: float) -> void:
	var t := tr.loco_tf(); var lk := hud.look; hud.look = Vector2.ZERO; var tm := Time.get_ticks_msec() * .001; var v: float = absf(tr.con.speed())
	if mode != "drive": RenderingServer.global_shader_parameter_set("g_clear", 0.0)
	if mode != "drive":
		orbit.x += dt * .028; var mid := t * Vector3(-4.0, 2.4, 0); var away := 17.0; var side := -1.0 if mode == "title" else -1.0
		var a := orbit.x; if mode == "office" or mode == "result": a = sin(tm * .05) * .5 + 2.5
		else: a = sin(tm * .045) * .55 + .75
		var dirv := t.basis * Vector3(cos(a), 0, side * absf(sin(a))).normalized(); var p := mid + dirv * away + Vector3(0, 2.2 + sin(tm * .07) * .8, 0); p.y = maxf(p.y, world.height(p.x, p.z) + 1.4); var tgt := mid; if mode != "title": p = t * Vector3(13.5 + sin(tm * .06) * 2.5, 2.3 + sin(tm * .045) * .5, 5.2 + sin(tm * .05)); tgt = t * Vector3(-1.0, 2.1, 0)
		var right := (tgt - p).cross(Vector3.UP).normalized(); cam.fov = 48; cam.look_at_from_position(p, tgt + right * (-5.5 if mode == "title" else 4.6) + Vector3(0, .8, 0)); return
	yaw -= lk.x * .0032; pitch = clampf(pitch - lk.y * .0032, -1.1, 1.0); var bob := Vector3(sin(tm * 11.3) * .004, sin(tm * 14.7) * .006 + sin(tr.con.veh[0].s * 1.05) * .006, cos(tm * 9.1) * .004) * clampf(v / 14.0, 0, 1.2) + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * .035
	RenderingServer.global_shader_parameter_set("g_clear", 1.0 if view == 2 else 0.0)
	match view:
		0:
			var base := Vector3(-4.5, 3.24, .56); var fwd := clampf(cos(yaw), 0, 1); cam.fov = lerpf(cam.fov, 68.0, clampf(dt * 8, 0, 1)); cam.global_transform = t * Transform3D(Basis(Vector3.UP, -PI / 2 + yaw) * Basis(Vector3.RIGHT, pitch - .13), base + bob + Vector3(-tr.con.jolt * .012 * fwd, 0, 0))
		1: cam.fov = lerpf(cam.fov, 62.0, clampf(dt * 8, 0, 1)); cam.global_transform = t * Transform3D(Basis(Vector3.UP, -PI / 2 + yaw - .02) * Basis(Vector3.RIGHT, pitch - .05), Vector3(-3.6, 3.12, 2.08) + bob * 1.6)
		2:
			orbit.x += lk.x * .005; orbit.y = clampf(orbit.y + lk.y * .004, -.02, 1.3); dist = clampf(dist + hud.pinch * .06, 9.0, 70.0); hud.pinch = 0; var c := t * Vector3(-3.0, 2.6, 0); var h := atan2(t.basis.x.z, t.basis.x.x); var a := h + orbit.x; var p := c + Vector3(cos(a) * cos(orbit.y), sin(orbit.y), sin(a) * cos(orbit.y)) * dist; p.y = maxf(p.y, world.height(p.x, p.z) + .9)
			if tr.tunnel > .3: p = t * Vector3(-9.0, 5.1, 0)
			cam.fov = lerpf(cam.fov, 55.0, clampf(dt * 8, 0, 1)); cam.look_at_from_position(p, c + Vector3(0, .4, 0))
		3:
			var s: float = tr.s_front(); if side_cam == Vector3.ZERO or side_cam.distance_to(t.origin) > 105.0:
				var ns := s + (62.0 if tr.con.speed() >= -.1 else -62.0) * tr.dir(); var sd := 7.5 if randf() < .5 else -7.5; if ns > world.info.bridge[0] - 30 and ns < world.info.bridge[1] + 30: sd *= 3.0
				var q: Transform3D = world.at_track(ns, Vector3(0, 0, sd)); side_cam = q.origin; side_cam.y = maxf(world.height(side_cam.x, side_cam.z) + 1.7, q.origin.y + .6 if tr.tunnel < .1 else 0.0)
				if world.in_tunnel(ns) > 0: side_cam = world.at_track(ns, Vector3(0, 1.8, 2.0)).origin
			cam.fov = lerpf(cam.fov, clampf(75.0 - side_cam.distance_to(t.origin) * .5, 26.0, 70.0), clampf(dt * 4, 0, 1)); cam.look_at_from_position(side_cam, t * Vector3(0, 2.4, 0))
		4: cam.fov = lerpf(cam.fov, 66.0, clampf(dt * 8, 0, 1)); cam.global_transform = t * Transform3D(Basis(Vector3.UP, -PI / 2 + yaw) * Basis(Vector3.RIGHT, pitch - .16), Vector3(-4.6, 5.35, 0) + bob * 1.4)
