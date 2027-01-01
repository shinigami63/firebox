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
var crowd                    # passengers on the platform
var comfort := 100.0
var acc_s := 0.0
var v_prev := 0.0
var busy_doors := 0.0
var pages                    # towns, people, your notebook
var speech
var needs                    # food, rest, health, spirits, skills
var home                     # the cottage and everything done in it
var speaker := ""            # which townsperson is speaking
var traffic                  # other trains on the line
var me_body = null      # the man himself, when he is there to be seen
var foot                     # walking around at a station
var alive := 0.0
var derailed := false
var idle_t := 0.0
var auto_view := 0.0

func version_text() -> String:
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build.json")); return "Version %s (build %d)" % [b.name, int(b.content)]
func _ready() -> void:
	if FileAccess.file_exists("/storage/emulated/0/Android/data/com.shinigami63.firebox/files/quiet.txt"): AudioServer.set_bus_mute(0, true)      # self-tests make no noise
	Engine.max_fps = 45; Kit.setup(); lines = JSON.parse_string(FileAccess.get_file_as_string("res://voice/lines.json")); get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var cl := CanvasLayer.new(); cl.layer = 9; add_child(cl); splash = load("res://game/splash.gd").new(); cl.add_child(splash)
	fade = ColorRect.new(); fade.color = Color(0, 0, 0, 0); fade.visible = false; fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fade.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(fade)
	if not st.load_(): st.fresh()
	world = World.new(); add_child(world); world.day = int(st.d.day); world.hour = float(st.d.hour)
	speech = load("res://game/speech.gd").new(); speech.game = self; await world.build(func(t, f): splash.set_p(t, f); await get_tree().process_frame; await get_tree().process_frame)
	State.places = world.land.info.places; State.railed = world.info.stations.map(func(q): return q.id) + world.land.info.lines.east.map(func(q): return q.id); st.begin_life(); st.life.ev_cb = _heard
	for L in st.d.lines: world.built(L)
	if st.d.get("route", "main") != "main" and world.routes.has(st.d.route): world.use(st.d.route)
	tr = Train.new(); add_child(tr); tr.setup(world); sound = Sound.new(); add_child(sound); sound.setup(tr, world)
	cam = Camera3D.new(); cam.far = 26000; cam.near = .08; cam.fov = 62; add_child(cam); cam.make_current()
	voice = AudioStreamPlayer.new(); voice.bus = "Voice"; add_child(voice); voice.finished.connect(_voice_done)
	var hl := CanvasLayer.new(); hl.layer = 2; add_child(hl); hud = Hud.new(); hud.tr = tr; hud.world = world; hud.game = self; hl.add_child(hud); hud.pressed.connect(_press); hud.visible = false
	ui = Ui.new(); ui.game = self; add_child(ui); pages = load("res://game/pages.gd").new(); pages.setup(self); needs = load("res://game/needs.gd").new(); needs.setup(self); home = load("res://game/home.gd").new(); home.setup(self); st.biz_income = pages.biz_income; foot = load("res://game/foot.gd").new(); add_child(foot); foot.setup(self); traffic = load("res://game/traffic.gd").new(); add_child(traffic); traffic.setup(self); crowd = load("res://game/crowd.gd").new(); add_child(crowd); crowd.game = self; quality(int(st.d.quality)); st.apply(tr.steam); needs.me(); needs.steam(); tr.livery = LIVERY[int(st.d.livery)]; _stand(); world.update(1.0, tr.loco_tf().origin, 9999); await get_tree().process_frame; await get_tree().process_frame
	await _warm(); splash.done()
	if st.has_save() and st.d.has("begin"): st.d.erase("begin"); st.save(); to_title(false); ui.close(); start(false); _probe(); return
	to_title(false); ui.root.modulate.a = 0.0; var tw := create_tween(); tw.tween_interval(.6); tw.tween_property(ui.root, "modulate:a", 1.0, .5); _probe()
var held: Array = []
func _warm() -> void:
	for f in ["res://people/horse.glb", "res://people/horse.png", "res://people/horse_n.png", "res://shaders/horse.gdshader", "res://game/map.gd", "res://ui/country.jpg"]: held.append(load(f))
	splash.set_p("Raising steam", .92); var keep := world.hour; tr.steam.psi = 165.0; tr.steam.chest = 60.0; tr.whistle = true; tr.steam.safety = true; hud.visible = true; mode = "warm"
	var spots := [[station("millbrook").s, 11.0], [world.off + 2700.0, 11.0], [world.off + 2950.0, 18.4], [station("pinegate").s, 11.0], [world.off + 7300.0, 11.0], [world.info.tunnel[0] - 60.0, 22.0], [world.info.tunnel[0] + 40.0, 11.0], [station("highcrag").s, 11.0], [station(st.d.at).s, keep]]
	for i in spots.size():
		world.set_time(spots[i][1], true)
		for a in [0.0, 2.1, 4.2]:
			var t: Transform3D = world.at_track(spots[i][0], Vector3(0, 4.0, 3.2)); cam.global_transform = Transform3D(t.basis * Basis(Vector3.UP, a), t.origin); world.update(1.0, t.origin, 9999); tr.animate(.03); tr.place(); await get_tree().process_frame; await get_tree().process_frame
		splash.set_p("Raising steam", .92 + .08 * i / spots.size())
	# people and rooms too, so nobody appears with a hitch the first time
	foot.base = station(st.d.at).base; foot._people()
	for v in [[Vector3(-6, 2.2, 10.0), Vector3(-6, 1.8, 14)], [Vector3(-12.4, 2.2, 10.5), Vector3(-12.4, 1.8, 14.3)], [Vector3(0, 2.2, 10.0), Vector3(.3, 1.8, 14)], [Vector3(9, 2.2, 4.0), Vector3(11, 1.6, 6.3)], [Vector3(-9, 2.2, 5.0), Vector3(-11, 1.6, 7)]]:
		cam.global_transform = foot.base * Transform3D(Basis(), v[0]).looking_at(v[1], Vector3.UP); for f in foot.folk.values(): f.visible = true
		world.update(1.0, cam.global_position, 9999); await get_tree().process_frame; await get_tree().process_frame
	foot.end()
	tr.whistle = false; tr.steam.safety = false; tr.steam.chest = 0.0; hud.visible = false; tr.steam.psi = 118.0; world.set_time(keep, true); mode = "load"
func _probe() -> void:
	if FileAccess.file_exists("/storage/emulated/0/Android/data/com.shinigami63.firebox/files/demo.txt"): add_child(load("res://game/demo.gd").new())
	elif FileAccess.file_exists("/storage/emulated/0/Android/data/com.shinigami63.firebox/files/bench.txt"): add_child(load("res://game/bench.gd").new())

# ---------- places
func station(id: String) -> Dictionary:       # on the route in use first, then anywhere
	for q in world.info.stations: if q.id == id: return q
	for r in world.routes: for q in world.routes[r].stations: if q.id == id: return q
	return world.routes.main.stations[3]
func go_route(id: String) -> void: if world.route != id and world.routes.has(id): world.use(id); curve_slow.clear(); st.d.route = id; tr.track = world.track; tr.con.track = world.track
func here_route() -> void:                   # stand on a route that really has this station
	if world.info.stations.any(func(q): return q.id == st.d.at): return
	for r in world.routes: if world.routes[r].stations.any(func(q): return q.id == st.d.at): go_route(r); return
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
	if world.route == "main" and s > world.off + 6900 and s < world.off + 8400: return 45
	for w in world.info.tunnels: if s > w[0] - 60 and s < w[1] + 60: return 45
	for w in world.info.bridges: if s > w[0] - 40 and s < w[1] + 40: return 45
	if curve_slow.is_empty(): for i in int(world.track.length / 20.0) + 2: curve_slow.append(world.track.curve_at(clampf(i * 20.0, 21.0, world.track.length - 21.0)) > .00205)
	return 45 if curve_slow[clampi(int(s / 20.0), 0, curve_slow.size() - 1)] else 60
func _class_of(i: int) -> String:      # first class rides in front, away from the smoke of nothing at all
	var n := 0
	for c in ["first", "second", "third"]:
		n += int(st.d.cars[c])
		if i < n: return c
	return "third"
func _stand(job = null, d := 1) -> void:
	if job != null and job.has("route"): go_route(job.route)
	here_route()
	var q := station(st.d.at); var kinds := [{kind = "loco", eng = st.d.get("eng", "loco")}, {kind = "tender"}]
	var sec := int(job.get("second", -1)) if job != null else -1; if sec >= st.d.fleet.size(): sec = -1
	if sec >= 0: kinds += [{kind = "loco", eng = st.d.fleet[sec].get("eng", "loco")}, {kind = "tender"}]
	if job != null: d = 1 if job.up else -1; for i in int(job.cars): kinds.append({kind = st.GOODS[job.g].car, load = job.t * 1000.0, g = job.g if job.g != "people" else _class_of(i)})
	elif q.id in ["highcrag", "spa"] or q.s > world.track.length - 400.0: d = -1
	tr.make(kinds, q.s + 34.0 * d, d); if sec >= 0: tr.set_second(float(st.d.fleet[sec].cond), LIVERY[int(st.d.fleet[sec].livery)])
	tr.steam.slip = 0; prev_s = tr.s_front()

# ---------- flow
func _fade(cb: Callable, t := .45) -> void:
	fade.visible = true; var tw := create_tween(); tw.tween_property(fade, "color:a", 1.0, t); await tw.finished; await cb.call(); world.update(1.0, tr.loco_tf().origin, 9999); await get_tree().process_frame; await get_tree().process_frame; var t2 := create_tween(); t2.tween_property(fade, "color:a", 0.0, t); t2.tween_callback(func(): fade.visible = false)
func to_title(save := true) -> void:
	if save: _keep()
	foot.end(); ui.solo = ""; mode = "title"; hud.visible = false; hush(); var tt := tr.loco_tf(); var cdir := tt.basis * Vector3(.55, 0, -1); world.az_over = atan2(cdir.z, cdir.x) + .35; world.set_time(17.6, true); ui.title(st.has_save()); _idle_steam()
func _idle_steam() -> void: var s := tr.steam; s.regulator = 0; s.brake = 1; s.brake_cyl = 1; s.injector = false; s.blower = false; s.sand = false; tr.whistle = false; tr.bell_on = false
func start(new: bool, hired := false) -> void:
	if new and world.routes.size() > 2: st.fresh(); st.begin_life(); _shape(); _begin_as(hired); st.d.begin = 1; st.save(); get_tree().reload_current_scene(); return
	world.az_over = 99.0; world.set_time(float(st.d.hour), true)
	if new:
		st.fresh(); st.begin_life(); st.life.ev_cb = _heard
		_shape(); _begin_as(hired)
	if new: st.make_jobs(world.reach(st.d.at), 4); st.save(); world.day = 1; world.set_time(float(st.d.hour), true); st.apply(tr.steam); needs.me(); needs.steam(); tr.steam.fire = 150; tr.steam.psi = 118; tr.livery = LIVERY[0]
	said.clear(); traffic.rebuild(); world.towns.redo("millbrook")
	if st.d.job != null and st.d.has("run"): _fade(_resume)
	elif st.d.job != null: _fade(func(): _stand(st.d.job); enter_office())
	else: _fade(func(): _stand(); enter_office(); if int(st.d.trips) == 0 and not st.d.met.has("clerk"): say("welcome" if st.d.own else "f_son1", true); vq.append_array(["a_foot"] if st.d.own else ["f_son2", "f_son3", "a_foot"]); st.d.met["foot"] = 1)
func first(k: String) -> void: if not st.d.said.has(k) and lines.has(k) and saying == "": st.d.said[k] = 1; say(k, true)
var first_t := 0.0
func _firsts(dt: float) -> void:            # things Amos only says once
	first_t -= dt; if first_t > 0.0 or saying != "" or int(st.d.trips) < 1: return
	first_t = 2.0; var e: String = st.d.get("eng", "loco"); var v: float = absf(tr.con.speed()); if v < 2.0: return
	if e != "loco" and v > 5.0: first("f_" + e)
	if String(world.route).begins_with("p"):
		first("f_line1"); var s: float = tr.s_front(); for b in world.info.get("bridges", []): if s > b[0] + 20.0 and s < b[1] and b[1] - b[0] > 90.0: first("f_trestle")
	if world.hour > 21.0 or world.hour < 4.0: first("f_night")
	if world.season() == 3: first("f_snow")
	if tr.loco_tf().origin.length() > 34000.0: first("f_far")
func _shape() -> void: var y: Dictionary = ui.you; var m: Dictionary = st.d.me; m.f = String(y.f).strip_edges() if String(y.f).strip_edges() != "" else "Jack"; m.l = String(y.l).strip_edges() if String(y.l).strip_edges() != "" else "Harlan"; m.model = ui.FACES[y.face][0]; m.s = ui.FACES[y.face][1]; m.gift = y.gift
func _begin_as(hired: bool) -> void:
	if hired: st.d.own = false; st.d.cash = 60.0; st.d.loan = 0.0; st.d.rep = 5.0; st.d.credit = 1200.0; st.d.cash = 18.0; st.d.loan = 900.0; st.d.father = {told = [], parts = [], seen = false, done = false}; for k in st.d.parts: st.d.parts[k] = .8
func _resume() -> void:
	var r: Dictionary = st.d.run; _stand(st.d.job); var off: float = r.s - tr.s_front(); for q in tr.con.veh: q.s += off
	for k in ["psi", "water", "fire", "heat", "tender_water", "tender_coal", "sand_left"]: tr.steam.set(k, float(r.get(k, tr.steam.get(k))))
	tr.steam.broken = bool(r.get("broken", false)); tr.steam.hot = float(r.get("hot", 0.0)); tr.steam.plug_blown = bool(r.get("plug_blown", false)); rough = float(r.get("rough", 0.0)); comfort = float(st.d.job.get("comfort", 100.0)); v_prev = 0.0; tr.place(); _drive()
func hud_say(t: String) -> void: ui.toast(t)
func enter_office() -> void:         # you step down onto the platform
	mode = "foot"; hud.visible = false; _idle_steam(); ui.solo = ""; ui.tab = "jobs"; if st.d.jobs.is_empty(): st.make_jobs(world.reach(st.d.at))
	if st.d.own and st.d.loan > st.d.credit * 1.35 + 600.0 and st.d.cash < 50.0: _hired(); if vq.size() and saying == "": _voice_done()
	contract_check(); if st.d.offer == null or int(st.d.offer.day) != int(st.d.day) or st.d.offer.from != st.d.at: st.make_offer(world.reach(st.d.at))
	_keep(); ui.close(); foot.begin(); if int(st.d.trips) > 0 and not st.d.met.has("foot"): st.d.met["foot"] = 1; say("a_foot")
func greet(id: String) -> void:
	var P: Dictionary = foot.PEOPLE[id]; var new: bool = not st.d.met.has(id); st.d.met[id] = 1; var l := ""; var night: bool = world.hour > 21.5 or world.hour < 5.0
	match id:
		"clerk": l = "c_night" if night else ("c_hello" if randf() < .5 else "c_hello2")
		"master": l = "m_hired" if not st.d.own else ("m_open" if st.d.contract != null else ("m_offer" if st.d.offer != null and int(st.d.offer.patience) > 0 else "m_none"))
		"banker": l = "b_debt" if st.d.loan > st.d.credit * .7 and st.d.loan > 900 else "b_hello"
		"mech": var c: float = tr.steam.condition; var w := 1.0; for k in tr.steam.parts: w = minf(w, tr.steam.parts[k]); l = "k_bad" if w < .36 else ("k_ok" if c < .82 else "k_good")
		"amos": l = "a_hello"
	if st.d.last_done == "contract" and id == "master": l = "m_done"; st.d.last_done = ""; new = false
	elif st.d.last_done == "late" and id == "master": l = "m_late"; st.d.last_done = ""; new = false
	if new:
		say(P.first, true)
		if l != P.first and id in ["master", "mech"]: vq.append(l)
	else: say(l, true)
func contract_check() -> void:
	var c = st.d.contract; if c == null or int(st.d.day) <= int(c.due): return
	var left: int = int(c.n) - int(c.done); var pen := roundf(c.pay * left * .25 / 5.0) * 5.0; st.charge(pen, "Contract broken: %d loads missing" % left); st.d.rep = maxf(0, st.d.rep - 8.0); st.d.contract = null; st.d.last_done = "late"; ui.toast("Contract broken. Penalty $%d" % int(pen))
func haggle(j: Dictionary) -> void:        # push a shipper for a better price, at a risk
	if j.get("asked", false): return
	j.asked = true; st.d.pushed = int(st.d.get("pushed", 0)) + 1; var x := randf(); needs.learn("trade", 1.5); var win: float = .42 + .012 * (needs.lv("trade") - 1) + st.d.rep / 220.0 - int(st.d.pushed) * .07
	if x < win: var up := randf_range(1.07, 1.16); j.pay = roundf(j.pay * up / 5.0) * 5.0; j.up_by = up; say("c_yes", true); sound.ui("coin", -10)
	elif x > .90 - int(st.d.pushed) * .05: st.d.jobs.erase(j); say("c_lost", true)
	else: say("c_no", true)
	_keep(); ui.office()
func ask(what: String) -> void:            # negotiating a contract with the station master
	var o: Dictionary = st.d.offer; if o.asked.has(what) and int(o.asked[what]) > 1: return
	var k := int(o.asked.get(what, 0)); o.asked[what] = k + 1; o.patience = int(o.patience) - 1; needs.learn("trade", 1.2); var win: float = .50 + .012 * (needs.lv("trade") - 1) + st.d.rep / 200.0 - k * .25
	if int(o.patience) < 0: st.d.offer.patience = -1; say("m_gone", true); _keep(); ui.office(); return
	if randf() < win:
		match what:
			"price": o.pay = roundf(o.pay * randf_range(1.06, 1.12) / 5.0) * 5.0; say("m_price", true)
			"time": o.days = int(o.days) + (2 if randf() < .35 else 1); say("m_time", true)
			"adv": o.adv = roundf(o.pay * o.n * .15 / 5.0) * 5.0; say("m_adv", true)
	else: say("m_last" if int(o.patience) <= 0 else "m_no", true)
	_keep(); ui.office()
func sign_contract() -> void:
	var o: Dictionary = st.d.offer; o.due = int(st.d.day) + int(o.days); st.d.contract = o; st.d.offer = null; if o.adv > 0: st.money(o.adv, "Contract advance"); sound.ui("coin", -6)
	st.make_jobs(world.reach(st.d.at)); say("m_sign", true); _keep(); ui.office()
func board() -> void:                # up into the cab and away
	if st.d.job.g == "people" and crowd.folk.size() > 0: crowd.board()
	hush(); _fade(func(): foot.end(); var s := tr.steam; s.used_coal = 0; s.used_water = 0; s.psi = maxf(s.psi, 112.0); s.fire = clampf(s.fire + s.fresh, 120.0, 200.0); s.fresh = 0.0; s.water = clampf(s.water, .62, .8); s.heat = maxf(s.heat, .5); s.brake = 1.0; s.brake_cyl = 1.0; s.reverser = 0.0; s.regulator = 0.0; _drive())
func _keep() -> void:
	if tr.nodes.is_empty(): return
	var s := tr.steam; st.d.parts = s.parts.duplicate(); st.d.oil = s.oil; st.d.coal = s.tender_coal; st.d.water = s.tender_water; st.d.sand = s.sand_left; st.d.hour = world.hour; st.d.day = world.day
	if mode == "drive" and st.d.job != null: st.d.run = {s = tr.s_front(), psi = s.psi, water = s.water, fire = s.fire, heat = s.heat, tender_water = s.tender_water, tender_coal = s.tender_coal, sand_left = s.sand_left, broken = s.broken, hot = s.hot, plug_blown = s.plug_blown, rough = rough}
	st.save()
func ship_own(g: String, here: Dictionary, to: Dictionary) -> void:
	var S: Dictionary = st.d.stock[st.d.at]; var tn: float = minf(float(S[g]), 90.0); S[g] = float(S[g]) - tn; if S[g] < .5: S.erase(g)
	accept(st.own_job(g, tn, here, to))
func accept(j: Dictionary) -> void:
	if not st.d.own: var S := tr.steam; S.tender_coal = S.coal_cap; S.tender_water = S.water_cap; S.sand_left = 1.0; S.oil = 1.0; for q in S.parts: S.parts[q] = maxf(S.parts[q], .74)
	hush(); ui.solo = ""; ui.close(); var k := j.duplicate(); k.left = float(j.mins); k.second = int(st.d.couple); st.d.couple = -1; st.d.job = k; st.d.jobs = []; st.d.erase("run"); rough = 0.0; comfort = 100.0; acc_s = 0.0; v_prev = 0.0; busy_doors = 0.0; derailed = false; st.d.pushed = 0
	if not foot.on: _fade(func(): _stand(k); board()); return
	foot.with = ""; foot.ease = 0.0; _fade(func(): _stand(k); _idle_steam(); foot._place_mech(); _made_up(k); foot.yaw = 0.0 if foot.pos.y > 8.6 else foot.yaw; say("c_go", true); _keep(), .35)
func _made_up(k: Dictionary) -> void:
	crowd.clear()
	if k.g == "people": crowd.wait_at(foot.at(), 9); crowd.board()
func _drive() -> void:
	mode = "drive"; hud.visible = true; view = 0; var hq := station(st.d.job.from); orbit = Vector2(-2.6 * float(hq.get("f", 1)) * tr.dir(), .22); yaw = 0; pitch = 0; stall_t = 0; helper_t = 0; ui.close(); _keep(); if int(st.d.trips) == 0: say("cab", true)
	hud.say("%s for %s" % [st.GOODS[st.d.job.g].name, st.d.job.toname], 4.0)
	if tr.double(): say("v_second", true)
func open_doors() -> void:           # a stop on the way: some get off, some get on
	var j: Dictionary = st.d.job; var id: String = j.stops[0]; j.stops = j.stops.slice(1); var q := station(id); busy_doors = 11.0; view = 5; tr.steam.regulator = 0.0; tr.steam.brake = 1.0
	crowd.wait_at(q, 6); crowd.alight(4); crowd.board(); var leg: float = absf(station(j.to).s - q.s) / 1000.0; var off := int(j.pax.n * randf_range(.18, .34)); var room: int = int(j.pax.seats) - int(j.pax.n) + off; var tk := st.tickets(leg, .55); var k: float = minf(1.0, float(room) / maxf(tk.n, 1.0)); var pay := roundf(tk.pay * k * (1.0 if st.d.own else .27)); j.pax.n = int(j.pax.n) - off + int(tk.n * k); j.pay += pay; hud.say("%d got off, %d got on.  +$%d in tickets" % [off, int(tk.n * k), int(pay)], 5.0); say("p_stop", true); _keep()
func let_off() -> void:              # end of the line for these passengers
	busy_doors = 6.5; view = 5; tr.steam.regulator = 0.0; tr.steam.brake = 1.0; crowd.wait_at(station(st.d.job.to), 3); crowd.alight(6); await get_tree().create_timer(5.5).timeout
	if mode == "drive": busy_doors = 0.0; arrive()
func arrive() -> void:
	var j: Dictionary = st.d.job; var s := tr.steam; mode = "result"; hud.visible = false; _idle_steam(); var L := []; var late: bool = j.left <= 0.0; var ok: bool = rough < 1.0
	view = 0; crowd.clear(); st.d.at = j.to; st.money(j.pay, "%s to %s" % [st.GOODS[j.g].name, j.toname]); L.append(["Freight" if j.g != "people" else "Tickets", j.pay])
	if not late: st.money(j.bonus, "On-time bonus"); L.append(["On-time bonus", j.bonus])
	if j.g == "people":
		var share := 0.0
		if comfort < 62.0: share = -.22
		elif comfort > 91.0 and not late: share = .10
		if share != 0.0: var cut: float = roundf(j.pay * share); st.money(cut, "Refunds for a rough ride" if share < 0 else "Tips and return tickets"); L.append(["Refunds for a rough ride" if share < 0 else "Tips and return tickets", cut])
		st.d.trust = clampf(lerpf(st.d.trust, comfort - (18.0 if late else 0.0) - 20.0 * float(j.get("missed", 0)), .22), 5.0, 100.0)
	if j.g != "people" and rough > .5: var cut2: float = -roundf(j.pay * clampf((rough - .5) * .2, .04, .4)); st.money(cut2, "Damaged goods"); L.append(["Damaged goods", cut2])
	if st.d.fireman and int(st.d.tom_back) <= int(st.d.day): st.charge(24, "Tom's wages"); L.append(["Tom's wages", -24.0])
	var sc := int(j.get("second", -1))
	if sc >= 0 and sc < st.d.fleet.size(): st.charge(48, "Second engine: crew and coal"); L.append(["Second engine: crew and coal", -48.0]); st.d.fleet[sc].at = j.to; st.d.fleet[sc].cond = maxf(.05, float(st.d.fleet[sc].cond) - .02)
	s.wear("wheels", rough * .02); s.wear("bearings", rough * .01); st.deliver(j); st.d.trips = int(st.d.trips) + 1; st.d.km += j.km; needs.learn("drive", j.km * (1.0 if ok else .4)); needs.learn("trade", 1.0); needs.up("mood", .04 if not late and ok else -.03); st.d.rep = clampf(st.d.rep + (3.0 if not late and ok else (1.2 if ok else .2)), 0, 100); st.d.credit = 3000.0 + st.d.rep * 90.0 if st.d.own else 500.0 + st.d.rep * 28.0
	var total := 0.0; for e in L: total += e[1]
	if j.get("contract", false) and st.d.contract != null:
		var c: Dictionary = st.d.contract; c.done = int(c.done) + 1
		if int(c.done) >= int(c.n): var ex: float = roundf(c.pay * c.n * .15 / 5.0) * 5.0; st.money(ex, "Contract completed"); L.append(["Contract completed", ex]); total += ex; st.d.rep = clampf(st.d.rep + 6.0, 0, 100); st.d.contract = null; st.d.last_done = "contract"
		else: L.append(["Contract: %d of %d loads" % [int(c.done), int(c.n)], 0.0])
	st.d.job = null; st.d.erase("run"); st.make_jobs(world.reach(st.d.at)); tr.repaint(); sound.ui("coin", -4.0); _keep(); ui.result(L, total, ("Comfort %d%%. " % int(comfort) if j.g == "people" else "") + "%d kg of coal and %d litres of water used." % [int(s.used_coal), int(s.used_water)])
	say("late" if late else ("rough" if not ok else "arrive"), true); if int(st.d.trips) == 1: vq.append("t_money")
func give_up() -> void: ui.close(); _fade(func(): st.d.rep = maxf(0, st.d.rep - 6); st.d.job = null; st.d.erase("run"); st.make_jobs(world.reach(st.d.at)); _stand(); enter_office())

# ---------- office actions
func fill_cost() -> float: var s := tr.steam; return roundf((s.coal_cap - s.tender_coal) * .055 + (s.water_cap - s.tender_water) * .0015 + (1.0 - s.sand_left) * 6.0)
func fill_up() -> void: st.charge(fill_cost(), "Coal, water and sand"); var s := tr.steam; s.tender_coal = s.coal_cap; s.tender_water = s.water_cap; s.sand_left = 1.0; sound.ui("shovel1"); sound.ui("hiss_short", -14); _keep(); ui.office()
const PART_COST := {"boiler": 300, "pipes": 110, "valves": 130, "bearings": 90, "wheels": 160, "brakes": 80}
const PART_HOURS := {"boiler": 20.0, "pipes": 5.0, "valves": 6.0, "bearings": 4.0, "wheels": 10.0, "brakes": 3.0}
func part_cost(k: String) -> float: return roundf((1.0 - tr.steam.parts[k]) * PART_COST[k] * (1.35 if tr.steam.parts[k] < .3 else 1.0))
func repair_cost() -> float:
	var a := 0.0
	for k in PART_COST: a += part_cost(k)
	return a
func repair(k := "") -> void:
	needs.learn("strong", 1.5)
	var s := tr.steam; var L: Array = [k] if k != "" else PART_COST.keys(); var h := 0.0
	for p in L: if s.parts[p] < .985: st.money(-part_cost(p), "New %s" % s.PARTS[p].to_lower() if s.parts[p] < .5 else "Repair: %s" % s.PARTS[p].to_lower()); h = maxf(h, PART_HOURS[p] * (1.0 - s.parts[p])); s.parts[p] = 1.0
	s.broken = false; s.fault = ""; s.hot = 0.0; s.strain = 0.0; tr.repaint(); sound.ui("clack2"); _pass(maxf(1.0, h)); _keep(); ui.office()
func oil_round() -> void: var s := tr.steam; s.oil = 1.0; s.hot = 0.0; s.parts.bearings = maxf(s.parts.bearings, minf(.6, s.parts.bearings + .05)); _pass(.7); sound.ui("hiss_short", -18); _keep(); ui.office()
func insure() -> void:
	st.d.insured = not st.d.insured
	if st.d.insured: say("t_insure", true)
	_keep(); ui.office()
func buy(id: String, c: float) -> void:
	if st.d.cash < c: say("poor", true); return
	var nm := id; for u in st.UP: if u.id == id: nm = u.name
	st.money(-c, {"fireman": "Hired Tom", "coach_third": "Third class coach", "coach_second": "Second class coach", "coach_first": "First class coach"}.get(id, nm)); sound.ui("coin", -5)
	match id:
		"fireman": st.d.fireman = true; say("hire", true)
		"coach_third", "coach_second", "coach_first": st.d.cars[id.substr(6)] = int(st.d.cars[id.substr(6)]) + 1; if st.d.job == null: st.make_jobs(world.reach(st.d.at)); say("t_people", true)
		_: _keep(); st.d.ups.append(id); st.apply(tr.steam); say("upgrade", true)
	_keep(); ui.office()
func paint(i: int) -> void:
	if int(st.d.livery) == i: return
	if st.d.cash < 40: say("poor", true); return
	st.money(-40, "New paint"); st.d.livery = i; tr.livery = LIVERY[i]; tr.repaint(); _keep(); ui.office()
func loan(v: float) -> void:
	st.d.cash += v; st.d.loan = maxf(0, st.d.loan + v)
	if v < 0 and st.d.loan <= 0.0 and st.d.get("father") != null: first("f_debt")
	st.d.log.push_front([int(st.d.day), "Bank loan" if v > 0 else "Paid the bank", v]); sound.ui("coin", -8); _keep(); ui.office()
func wait_jobs() -> void: _pass(6.0); st.make_jobs(world.reach(st.d.at)); _keep(); ui.office()
func _pass(h: float) -> void: 
	for i in int(h * 90.0): traffic.sim(4.0)
	_hours(h)
	var a := world.hour + h; if a >= 24.0: _day()
	world.set_time(a)
var blink_t := 0.0
func _hours(h: float) -> void:        # you get tired like anybody else
	if needs == null: return
	needs.hours(h); var m: Dictionary = st.d.me
	if mode == "drive" and m.rest < .12:
		blink_t -= h * 360.0; if blink_t < 0.0: blink_t = randf_range(22, 45); fade.visible = true; var tw := create_tween(); tw.tween_property(fade, "color:a", .96, .5); tw.tween_interval(.35 + (.12 - m.rest) * 6.0); tw.tween_property(fade, "color:a", 0.0, .3); tw.tween_callback(func(): fade.visible = false); hud.say("You can hardly keep your eyes open", 3.0); if not said.has("f_tired"): say("f_tired", true)
func _day() -> void:
	world.day += 1; st.d.day = world.day - 1; var i := st.new_day(); st.d.day = world.day; needs.new_day(); if i > 0 and mode == "drive": hud.say("Bank interest paid: $%d" % int(i))
	if st.d.get("horse") == null and foot.horse and not foot.riding: foot.horse.queue_free(); foot.horse = null      # the hired horse went back
	var B = st.d.get("building")
	if B != null and int(st.d.day) >= int(B.ready):
		st.d.erase("building"); B.erase("ready"); st.d.lines.append(B); world.built(B); st.life.rail[B.end] = 1; st.life.near_rail = {}; st.life.D.t[B.end].u = 30.0; for p in st.life.here(B.end): p.u += 15.0
		st.d.book.append([int(st.d.day), "line", "The first rails reached %s. You laid them." % st.life.nm(B.end), ""]); hud_note("Your line to %s is finished" % st.life.nm(B.end)); say("f_built", true)
	var OR = st.d.get("order"); if OR != null and int(OR.ready) == int(st.d.day): hud_note("%s is finished. She waits in %s" % [OR.name, st.life.nm(OR.at)]); world.towns.redo(OR.at)
	if st.d.me.kids.size() > 0: first("f_child")
	if world.season() == 3 and not st.d.said.has("winter"): st.d.said["winter"] = 1; say("winter")
func quality(q: int) -> void: st.d.quality = q; world.set_quality(q); scale3 = [.60, .72, 1.0][q]; get_viewport().scaling_3d_scale = scale3; get_viewport().msaa_3d = [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_4X][q]; get_viewport().mesh_lod_threshold = [3.0, 2.0, 1.0][q]

# ---------- advisor voice
func _heard(key: String, a: String, b: String, t: String) -> void:      # something happened to somebody; you only learn of it if you know them
	for id in [a, b]:
		var p: Dictionary = st.life.D.p.get(id, {}); if p.is_empty() or not p.met or key in ["quarrel", "courting", "ship"]: continue
		var s: String = pages.headline(st.life.D.news[0]); if s != "": st.d.book.append([int(st.d.day), key, s, p.m]); st.note(s)
		break
func greet_person(id: String, line: String, P := {}) -> void:
	if line == "" or not speech.L.has(line): return
	var p: Dictionary = st.life.D.p.get(id, P); if p.is_empty(): return
	var v: Array = speech.voice(p, st.life.age(p)); line = speech.fit(line, v[0]); vq.clear(); voice.stop(); speaker = id; saying = "~" + line; var s: AudioStream = speech.stream(v[0], line); ui.face_of = p.m; ui.caption(speech.L[line])
	if s: voice.stream = s; voice.pitch_scale = v[1]; voice.play()
	else: get_tree().create_timer(2.0 + speech.L[line].length() * .05).timeout.connect(func(): if saying == "~" + line: _voice_done())
func say_line(line: String) -> void: greet_person("", line, {id = "x", s = "m", m = "mech", b = st.d.day - 200.0})
func say(id: String, force := false) -> void:
	if not lines.has(id): return
	if not force:
		if not st.d.get("tips", true) or saying != "" or Time.get_ticks_msec() - int(said.get(id, -999999)) < 75000: return
	said[id] = Time.get_ticks_msec()
	if force: vq.clear(); voice.stop()
	speaker = ""; voice.pitch_scale = 1.0; saying = id; voice.stream = load("res://voice/%s.ogg" % id); voice.play(); ui.caption(lines[id])
func hush() -> void: speaker = ""; vq.clear(); voice.stop(); saying = ""; ui.caption("", true)
func _voice_done() -> void:
	speaker = ""; voice.pitch_scale = 1.0; saying = ""; ui.caption(""); if vq.size() > 0: var n: String = vq.pop_front(); saying = n; said[n] = Time.get_ticks_msec(); voice.stream = load("res://voice/%s.ogg" % n); voice.play(); ui.caption(lines[n])

# ---------- help
func rescues() -> Array:
	var s := tr.steam; var hill: bool = world.track.grade_at(tr.s_front()) * tr.dir() > .004
	return [{id = "supply", name = "Supply crew", what = "Brings 500 kg of coal and 3,000 litres of water, and relights the fire if it is out.", cost = 90.0, on = absf(tr.con.speed()) < 1.0}, {id = "helper", name = "Helper engine", what = "Couples on behind and pushes you over the top of the climb." , cost = 160.0, on = hill and helper_t <= 0}, {id = "mechanic", name = "Mechanic", what = "Gets a broken engine moving again, right where you stand. Not a proper repair.", cost = 140.0, on = (s.broken or s.plug_blown or s.hot > .5 or s.condition < .45) and absf(tr.con.speed()) < 1.0}]
func rescue(q: Dictionary) -> void:
	ui.close(); if st.d.job == null: return
	st.charge(q.cost, "Emergency: " + q.name.to_lower()); say("rescue", true); var s := tr.steam
	_fade(func():
		match q.id:
			"helper": helper_t = 1.0; helper_f = 0.0; _late(6)
			"supply":
				s.tender_coal = minf(s.coal_cap, s.tender_coal + 500); s.tender_water = minf(s.water_cap, s.tender_water + 3000); s.water = maxf(s.water, .55)
				if s.fire < 80: _relight()
			"mechanic":
				s.broken = false; s.fault = ""; s.hot = 0.0; s.strain = 0.0; s.oil = maxf(s.oil, .5); for k in s.parts: s.parts[k] = maxf(s.parts[k], .38)
				if s.plug_blown: s.plug_blown = false; s.water = .6; _relight()
		if q.id != "helper": _late(10)
		sound.one("whistle_full", tr.nodes[-1].global_position - tr.loco_tf().basis.x * 30.0, -4, 1.12))
func _relight() -> void: var s := tr.steam; s.fire = 150.0; s.heat = .45; s.psi = maxf(minf(s.psi, 110.0), 85.0)
func _late(m: float) -> void: if st.d.job != null: st.d.job.left = maxf(0, st.d.job.left - m); world.set_time(world.hour + m / 60.0)

# ---------- input
func _press(id: String) -> void:
	match id:
		"pause": ui.pause()
		"phone": ui.phone()
		"tin": hud.held.erase("tin"); home.tin()
		"view": view = (view + 1) % 5; side_cam = Vector3.ZERO; yaw = 0; pitch = 0; hud.say(["Cab", "Leaning out", "Outside", "Trackside", "On the roof"][view], 1.2)
		"shovel": if tr.shovel(): tr.shovel_t = needs.swing(); needs.shovelled(); sound.one("shovel%d" % (randi() % 3), tr.loco_tf() * Vector3(-3.6, 2, 0), -3.0)
		"action":
			if busy_doors > 0.0: pass
			elif action_id == "arrive" and st.d.job.g == "people": let_off()
			elif action_id == "arrive": arrive()
			elif action_id == "stop": open_doors()
			elif action_id == "waitline": wait_line()
			elif action_id == "rake": s_rake()
			elif action_id in ["water", "coal"]: serving = action_id; sound.ui("clack2", -8.0)
func s_rake() -> void: tr.steam.rake(); tr.shovel_t = 0.0; sound.one("shovel0", tr.loco_tf() * Vector3(-3.6, 2, 0), 0.0, .7); sound.one("hiss_short", tr.loco_tf() * Vector3(-3.0, 1, 0), -4.0); hud.say("Fire raked out. Blower on, and build it up slowly", 3.0)
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_CLOSE_REQUEST: if tr and not mode in ["load", "warm", "title"]: _keep()      # nothing to save there, and the clock on the title is only for the light
	if w == NOTIFICATION_WM_GO_BACK_REQUEST and ui and mode in ["drive", "foot"]:
		if mode == "foot" and foot.with != "": foot.leave()
		elif modal: ui.close()
		else: ui.pause()

# ---------- every frame
func _physics_process(dt: float) -> void:
	if mode == "load" or mode == "warm" or tr == null or tr.nodes.is_empty(): return
	var driving: bool = mode == "drive" and not (modal and ui.kind in ["pause", "phone", "crash", "tin"])
	if mode == "drive" and not driving: return
	var s := tr.steam
	if mode == "crash": return
	if mode == "foot" and not modal:
		traffic.sim(dt); var h1 := world.hour; _hours(dt / 360.0); world.set_time(world.hour + dt / 360.0)
		if world.hour < h1: _day()
	if mode != "drive": s.fire = maxf(s.fire, 120.0); s.psi = maxf(s.psi, 105.0); s.water = maxf(s.water, .6); s.regulator = 0.0; tr.con.step(dt, 0.0, 1.0, 1.0, true); s.step(dt, 0.0, 0.0); return
	var push := 0.0
	if helper_t > 0.0:
		var g: float = world.track.grade_at(tr.s_front()) * tr.dir(); helper_f = move_toward(helper_f, 78000.0 if tr.con.speed() < 8.5 and s.regulator > .05 else 15000.0 if s.regulator > .05 else 0.0, 26000.0 * dt); push = helper_f; if g < .001: helper_t -= dt * .15; if helper_t <= 0: hud.say("Helper engine uncoupled")
	if st.d.fireman and int(st.d.tom_back) <= int(st.d.day): _tom(dt)
	tr.physics(dt, world.rain * .8 + (.35 if world.season() == 3 else 0.0), push); traffic.sim(dt); _rules(dt)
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
	var h0 := world.hour; _hours(dt / 360.0); world.set_time(world.hour + dt / 360.0); if world.hour < h0: _day()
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
	if _signals(p, d, v): return
	# towns: people live by the line, so speeding there gets reported
	fine_t = maxf(0.0, fine_t - dt); town_t = town_t + dt if town_at(p) and kmh > hud.cur_limit + 7 else 0.0
	if town_t > 3.0 and fine_t <= 0.0: fine_t = 40.0; var f: float = 15.0 + roundf((kmh - hud.cur_limit) * .8); st.charge(f, "Fine: speeding through town"); say("v_fined", true); st.d.rep = maxf(0, st.d.rep - 1.5); hud.say("Fined $%d. %d km/h through town, the limit is %d" % [int(f), int(kmh), hud.cur_limit], 4.0); sound.ui("coin", -8.0)
	hud.next_limit = 0
	for a in [100.0, 200.0, 300.0, 400.0]: var nl := limit_at(clampf(p + a * d, 0, T)); if nl < hud.cur_limit: hud.next_limit = nl; hud.next_dist = a; break
	over_t = over_t + dt if kmh > hud.cur_limit + 6 else 0.0
	if over_t > 1.5: say("fast"); s.wear("bearings", dt * .00010); s.wear("wheels", dt * .00008)
	if tr.con.clank > .9: rough += tr.con.clank * .12; shake = maxf(shake, tr.con.clank * .4)
	elif tr.con.clank > .35: shake = maxf(shake, tr.con.clank * .15)
	if side_g > 1.05 * tall: say("v_curve")
	if not s.broken and s.parts.valves < .3 and absf(v) > 2 and randf() < dt * (.3 - s.parts.valves) * .03: s.broken = true; s.fault = "valve"; sound.one("clack0", tr.loco_tf().origin, 4, .5); say("broken", true)
	if s.broken and s.fault == "bearing" and not said.has("v_seized"): sound.one("clack0", tr.loco_tf().origin, 6, .4); say("v_seized", true)
	if s.strain > .22 and Time.get_ticks_msec() - int(said.get("v_strain", -99999)) > 9000: say("v_strain", true); sound.one("clack1", tr.loco_tf() * Vector3(1, 2.6, 0), 4, .3)
	shake = maxf(shake, s.strain * .5)
	if s.strain >= 1.0: _derail("The boiler burst", true); return
	# arriving
	var j: Dictionary = st.d.job; var q := station(j.to); var off: float = (p - q.s) * d; action = ""; action_id = ""
	var inside: bool = off > -28.0 and off < 74.0
	if inside: 
		if absf(v) < .25: action = "Unload the train" if j.g != "people" else "Let passengers off"; action_id = "arrive"
		elif absf(v) < 4: hud.say("Stop here", .3)
	if j.g == "people": _passengers(dt, p, d, v)
	if off > 76.0 and off < 400.0 and v > 0.2 and s.tender_water > s.water_cap * .6: say("overrun")
	_service(dt, v)
	if s.choked() and action == "": action = "Rake out the fire"; action_id = "rake"
	if v < -.35 and s.reverser > .1 and s.brake_cyl < .3 and world.track.grade_at(p) * d > .004: say("v_rollback"); hud.nudge_b = true
	else: hud.nudge_b = false
	if helper_t > 0.0 and s.regulator <= .05 and s.brake < .1: hud.say("Open the throttle a little and the helper will push", .4)
	hud.nudge = []
	if st.d.get("tips", true):
		if (s.water < .46 and not s.injector) or (s.water > .84 and s.injector): hud.nudge.append("injector")
		if (absf(v) < 1.0 and s.psi < 95.0 and not s.blower and s.fire > 60.0) or (s.blower and s.safety): hud.nudge.append("blower")
		if s.fire + s.fresh < 110.0: hud.nudge.append("shovel")
	# advice
	var g: float = world.track.grade_at(p) * d; var ahead: float = world.track.grade_at(clampf(p + 450.0 * d, 0, T)) * d; trouble = s.broken or s.plug_blown or stall_t > 8.0 or (s.fire < 15 and s.psi < 60)
	if s.plug_blown:
		if not said.has("plug"): say("plug", true)
	elif s.water < .16: say("water_crit")
	elif s.water < .5 and s.injector and s.water_rate < -.008 and absf(s.reverser) > .4 and v > 3.0: say("v_thirsty")
	elif s.water < .36 and not s.injector: say("water")
	elif s.water > .93 and s.injector: say("water_high")
	elif s.slip > .8: say("slip")
	elif s.choked() and s.psi < s.max_psi - 25: say("v_choked")
	elif s.fresh > 75: say("smother")
	elif s.fire + s.fresh < 70: say("fire_low")
	elif s.safety: say("safety")
	elif s.psi < 72 and s.regulator > .3: say("psi_low")
	elif off > -900 and off < -300 and v > 4: say("approach")
	elif ahead > .015 and g < .008 and v > 3: say("hill")
	elif _ahead(world.info.tunnels, p, d, 170.0) and v > 1: say("tunnel")
	elif _ahead(world.info.bridges, p, d, 110.0) and v > 1: say("bridge")
	elif world.night > .5 and world.hour > 19 and not said.has("night"): say("night")
	elif s.hot > .72: say("v_hot2")
	elif s.hot > .38: say("v_hot")
	elif once("v_boiler", s.parts.boiler < .36 and v > 3): pass
	elif once("v_brakes", s.parts.brakes < .42 and s.brake_cyl > .3 and v > 6): pass
	elif once("v_pipes", s.parts.pipes < .5 and s.psi > 80 and v > 2): pass
	elif once("v_valves", s.parts.valves < .5 and v > 3 and s.regulator > .3): pass
	elif once("v_flat", s.parts.wheels < .5 and v > 5): pass
	elif once("v_oil", s.oil < .14): pass
	if action == "" and hud.sig_d > 0.0 and hud.sig_d < 330.0 and absf(v) < .25: action = "Wait for the line to clear"; action_id = "waitline"
	stall_t = stall_t + dt if (absf(v) < .3 and s.regulator > .6 and s.brake_cyl < .1 and absf(s.reverser) > .5 and g > .008) else maxf(0, stall_t - dt); if stall_t > 9.0: say("stall")
	_teach(dt, v, kmh); save_t += dt; if save_t > 20.0: save_t = 0; _keep()
	prev_s = p; shake = maxf(shake, absf(tr.con.jolt) * .02)
func _ahead(W: Array, p: float, d: int, r: float) -> bool:
	for w in W: var a: float = (w[0] - p) if d > 0 else (p - w[1]); if a > 0 and a < r and w[1] - w[0] > 30.0: return true
	return false
func hud_note(t: String) -> void:
	st.note(t)
	if mode == "drive": hud.say(t, 4.0)
	elif mode == "foot": ui.toast(t)
var sig_last := 0.0
func _passengers(dt: float, p: float, d: int, v: float) -> void:
	var j: Dictionary = st.d.job; var acc: float = (v - v_prev) / maxf(dt, .001); v_prev = v; acc_s = lerpf(acc_s, acc, minf(1.0, dt * 2.5)); busy_doors = maxf(0.0, busy_doors - dt)
	comfort = clampf(comfort - dt * needs.less("drive", .03) * (maxf(0.0, absf(acc_s) - .62) * 9.0 + maxf(0.0, side_g - .52) * 11.0) - (tr.con.clank * 5.0 if tr.con.clank > .5 else 0.0) + dt * .035, 0.0, 100.0); j.comfort = comfort
	if comfort < 78.0 and comfort > 60.0: say("p_rough")
	var nx: Dictionary = station(j.stops[0]) if j.get("stops", []).size() > 0 else station(j.to); var off: float = (p - nx.s) * d
	if off > -620.0 and off < 90.0: crowd.wait_at(nx, 6)
	elif crowd.at != "" and busy_doors <= 0.0 and absf(off) > 700.0: crowd.clear()
	if j.get("stops", []).size() > 0:
		if off > -28.0 and off < 74.0:
			if absf(v) < .25: action = "Open the doors"; action_id = "stop"
			elif absf(v) < 5: hud.say("Stop here for passengers", .3)
		elif off > 110.0: j.stops = j.stops.slice(1); j.missed = int(j.get("missed", 0)) + 1; var cut := roundf(j.pay * .18); j.pay -= cut; comfort = maxf(0.0, comfort - 15.0); hud.say("You passed %s. Angry passengers, $%d refunded" % [nx.name, int(cut)], 5.0); say("p_missed", true)
	if busy_doors > 0.0: action = ""; tr.steam.brake = 1.0
func _signals(p: float, d: int, v: float) -> bool:      # single line: keep to the arms, or meet somebody head on
	hud.sig_d = 0.0
	for g in world.signals:
		if world.route != "main": break
		g.red = traffic.red(g.s, g.sd)
		if g.sd != d: continue
		var off: float = (g.s - p) * d; if off > -1.0 and off < 460.0 and g.red: hud.sig_d = maxf(off, 1.0); if v > 1.0 and off < 420.0: say("v_signal")
		if g.red and off <= 0.0 and off > -8.0 and v > .4 and absf(sig_last - g.s) > 1.0: sig_last = g.s; st.charge(60, "Fine: passed a signal at stop"); st.d.rep = maxf(0, st.d.rep - 4.0); hud.say("Fined $60. You passed a signal at stop", 4.0); say("v_spad", true)
	if absf(p - sig_last) > 1200.0: sig_last = 0.0
	var a = traffic.hit(p + 6.0 * d, d, v) if world.route == "main" else null; if a == null: return false
	if absf(v) + a.v > 2.2: a.mode = "broken"; a.t = 400.0; a.v = 0.0; if a.own: traffic.fleet(a).cond = maxf(.05, float(traffic.fleet(a).cond) * .4)
	if absf(v) + a.v > 2.2: _derail("You ran into another train"); return true
	for q in tr.con.veh: q.v = 0.0
	return false
func wait_line() -> void:             # time passes at the signal; it does not count against your bonus
	var i := -1; for g in world.signals: if g.sd == tr.dir() and g.red and (g.s - tr.s_front()) * tr.dir() > -1.0 and (g.s - tr.s_front()) * tr.dir() < 400.0: i = int(g.s)
	if i < 0: return
	_fade(func():
		var n := 0.0
		while n < 2400.0 and traffic.red(float(i), tr.dir()): traffic.sim(.5); n += .5
		var h2 := world.hour; world.set_time(world.hour + n / 360.0)
		if world.hour < h2: _day()
		hud.say("Waited %d minutes. The line is clear" % int(n), 3.0))
func fleet_arrived(a: Dictionary) -> void:      # your other train delivers
	var e: Dictionary = traffic.fleet(a); var c := st.crew(e.crew); var j: Dictionary = a.job; var pay: float = j.pay * .9; var t := ""
	if randf() < .07 * (1.2 - c.care): pay *= .65; t = ", some of it damaged"
	pay = roundf(pay - 26.0 - j.cars * 4.0); st.money(pay, "%s: %s to %s" % [c.name, st.GOODS[j.g].name.to_lower(), traffic.S(a.at).name]); st.deliver(j); e.at = traffic.S(a.at).id; e.trips = int(e.trips) + 1; e.earned = float(e.earned) + pay; e.cond = clampf(e.cond - .021 * (1.35 - c.care * .7), .03, 1.0); c.trips = int(c.trips) + 1; c.skill = minf(.98, c.skill + .004); st.d.rep = minf(100.0, st.d.rep + .25)
	sound.ui("coin", -14.0); hud_note("%s delivered %s to %s%s. $%d" % [c.name, st.GOODS[j.g].name.to_lower(), traffic.S(a.at).name, t, int(pay)])
	if e.cond < .22 and randf() < .12: e.on = false; st.charge(180, "%s came off the rails" % e.name); e.cond = maxf(.05, e.cond - .1); hud_note("%s came off the rails at low speed. She needs repairs" % e.name); traffic.call_deferred("sync")
	elif e.cond < .35: hud_note("%s says %s needs repairs" % [c.name, e.name])
func fleet_broken(a: Dictionary) -> void: var e: Dictionary = traffic.fleet(a); st.charge(55, "Roadside repair: %s" % e.name); e.cond = maxf(e.cond, .30); hud_note("%s has broken down on the line" % e.name); say("v_broken")
func buy_second() -> void:
	if st.d.cash + maxf(0.0, st.d.credit - st.d.loan) < 1700.0: say("poor", true); return
	const N := ["Old Bess", "Prairie Rose", "Number Nine", "The Mule", "Sister Kate"]; st.charge(1700, "Second engine"); st.d.fleet.append({name = N[st.d.fleet.size() % N.size()], cond = randf_range(.62, .78), at = st.d.at, livery = (int(st.d.livery) + 1 + st.d.fleet.size()) % LIVERY.size(), crew = "", on = false, a = st.d.at, b = "pinegate" if st.d.at != "pinegate" else "millbrook", trips = 0, earned = 0.0}); sound.ui("coin", -4); st.look_for_drivers(); _keep(); ui.office("trains")
func hire(c: Dictionary) -> void:
	st.d.looking.erase(c); st.d.crew.append(c); say("t_crew" if st.d.crew.size() == 1 else "hire", true)
	for e in st.d.fleet: if e.crew == "": e.crew = c.id; break
	traffic.sync(); _keep(); ui.office()
func fire_driver(c: Dictionary) -> void:
	for e in st.d.fleet: if e.crew == c.id: e.crew = ""; e.on = false
	st.d.crew.erase(c); traffic.sync(); _keep(); ui.office()
func fleet_run(e: Dictionary, on: bool) -> void:
	e.on = on; e.a = e.at if on else e.a; if on and e.b == e.a: e.b = "millbrook" if e.a != "millbrook" else "pinegate"
	traffic.sync(); if on and int(e.trips) == 0: say("v_hiredrun", true)
	_keep(); ui.office()
func fleet_fix(e: Dictionary) -> void: var c: float = roundf((1.0 - e.cond) * 620.0); st.money(-c, "Repairs: %s" % e.name); e.cond = 1.0; sound.ui("clack2"); _pass(3.0); _keep(); ui.office()
var serving := ""
var served := 0.0
func _service(dt: float, v: float) -> void:       # water towers and coal stages along the line
	var s := tr.steam; var at: float = tr.con.veh[1].s; var near := ""
	for q in world.info.stations:
		for k in [["water", 92.0 * q.f], ["coal", -82.0 * q.f]]:
			var full: bool = s.tender_water > s.water_cap * .985 if k[0] == "water" else s.tender_coal > s.coal_cap * .985; var off: float = absf(at - (q.s + k[1]))
			if full: continue
			if off < 5.0: near = k[0]
			elif off < 70.0 and absf(v) < 7.0 and absf(v) > .3 and (s.tender_water if k[0] == "water" else s.tender_coal) < (s.water_cap if k[0] == "water" else s.coal_cap) * .7: hud.say("%s stop %d m %s" % ["Water" if k[0] == "water" else "Coal", int(off), "ahead" if (q.s + k[1] - at) * tr.dir() > 0 else "behind"], .4)
	if serving != "" and (near != serving or absf(v) > .3):
		if served > .5: st.money(-roundf(served * 100.0) / 100.0, "Water on the road" if serving == "water" else "Coal on the road")
		serving = ""; served = 0.0
	if serving == "water": var a: float = minf(s.water_cap * dt / 9.0, s.water_cap - s.tender_water); s.tender_water += a; if st.d.own: served += a * .0015
	if serving == "coal": var a: float = minf(s.coal_cap * dt / 9.0, s.coal_cap - s.tender_coal); s.tender_coal += a; if st.d.own: served += a * .055
	if serving != "": st.d.job.left = maxf(0, st.d.job.left - dt * .22); action = ""; action_id = ""
	elif near != "" and absf(v) < .25 and action == "": action = "Fill the tank" if near == "water" else "Load coal"; action_id = near
	sound.pour = serving
	for id in world.spouts: if world.spouts[id]: var sp: Node3D = world.spouts[id]; if not sp.has_meta("r"): sp.set_meta("r", sp.rotation.z)
	for id in world.spouts: if world.spouts[id]: var on: bool = serving == "water" and absf(at - (station(id).s + 92.0 * station(id).f)) < 5.0; world.spouts[id].rotation.z = lerpf(world.spouts[id].rotation.z, float(world.spouts[id].get_meta("r")) + (-.5 if on else 0.0), clampf(dt * 2.0, 0, 1))
func once(id: String, c: bool) -> bool:      # a remark about a worn part, once a trip
	if not c or saying != "" or st.d.job.get("said", {}).has(id): return false
	if not st.d.job.has("said"): st.d.job.said = {}
	st.d.job.said[id] = 1; say(id); return true
func _teach(dt: float, v: float, kmh: float) -> void:
	var s := tr.steam; hud.hint_ids = []; if int(st.d.trips) > 0:
		if kmh > 22 and absf(s.reverser) > .62: idle_t += dt; if idle_t > 14: idle_t = 0; say("notch_again")
		return
	var t := int(st.d.tut)
	match t:
		0: if saying != "cab": st.d.tut = 1; say("shovel", true); s.used_coal = 0
		1: hud.hint_ids = ["shovel"]; if s.used_coal >= 24 and saying == "": st.d.tut = 10; say("l_blower", true)
		10: hud.hint_ids = ["blower"]; if s.blower and saying == "": st.d.tut = 2; say("start", true)
		2: hud.hint_ids = (["reverser"] if s.reverser < .5 else (["brake"] if s.brake > .05 else ["regulator"])); if kmh > 14: st.d.tut = 3; say("notch", true)
		3: hud.hint_ids = ["reverser"]; if s.reverser < .5 and s.reverser > .1: st.d.tut = 4; idle_t = 0
		4: idle_t += dt; if s.blower: hud.hint_ids = ["blower"]
		5: hud.hint_ids = ["injector"]; if s.injector: st.d.tut = 6
		6: if s.water > .76 and saying == "": st.d.tut = 7; say("water_high", true); idle_t = 0
		7: hud.hint_ids = ["injector"] if s.injector else []; idle_t += dt; if idle_t > 25 and saying == "": st.d.tut = 8; say("l_tank", true)
	if t == 4 and idle_t > 16 and saying == "" and s.water < .82: st.d.tut = 5; say("l_injector", true)
var crash: Node3D
func _derail(why: String, burst := false) -> void:
	if derailed: return
	print("DERAIL ", why, " s ", tr.s_front(), " v ", tr.con.speed(), " side ", side_g); derailed = true; mode = "crash"; hud.visible = false; hush(); ui.close(); tr.steam.regulator = 0; tr.whistle = false; tr.bell_on = false; tr.repaint()
	var p: float = tr.s_front(); var a: Vector3 = world.track.frame(p - 12.0 * tr.dir(), tr.dir()).basis.x; var b: Vector3 = world.track.frame(p + 12.0 * tr.dir(), tr.dir()).basis.x; var turn: float = a.cross(b).y; var sgn := 1.0 if turn > .002 else (-1.0 if turn < -.002 else (1.0 if randf() < .5 else -1.0))
	crash = load("res://game/crash.gd").new(); add_child(crash); crash.begin(self, sgn, burst); shake = 2.2
	crash.finished.connect(func(info): _wreck(why, info)); await get_tree().create_timer(1.6).timeout; say("derail" if not burst else "v_burst", true)
func _wreck(why: String, info: Dictionary) -> void:
	# how bad was it? speed, rolling over and falling all count
	var s := tr.steam; var d := st.d; var j: Dictionary = d.job; var L := []; var own: bool = d.own
	var sev: float = clampf((info.v - 4.0) / 18.0, 0, 1) * .65 + (.30 if info.up < .6 else (.12 if info.up < .85 else 0.0)) + clampf(info.fell / 14.0, 0, .5) + (.8 if info.boom else 0.0)
	for k in s.parts: s.wear(k, sev * randf_range(.30, .85) + (.12 if k in ["wheels", "bearings"] else 0.0))
	if info.boom: s.parts.boiler = .03
	var total: bool = sev >= .88; var bill := 0.0
	if own:
		var crane: float = roundf((70.0 + 45.0 * info.tipped + 170.0 * sev) / 5.0) * 5.0; var wag: float = roundf(int(j.cars) * 48.0 * clampf(sev, .1, 1.0) / 5.0) * 5.0; var cargo: float = roundf(j.pay * clampf(sev, .1, .8) / 5.0) * 5.0
		L.append(["Breakdown crane", -crane]); L.append(["Damaged wagons", -wag]); L.append(["Lost load", -cargo]); bill = crane + wag + cargo
		if d.insured: var ins: float = roundf(bill * .75); L.append(["Insurance pays", ins]); bill -= ins
	else: L.append(["Taken from your wages", -40.0]); bill = 40.0
	st.charge(bill, "Accident"); d.rep = maxf(0, d.rep - 5 - 12 * sev); d.stats.wrecks = int(d.stats.get("wrecks", 0)) + 1
	var note := "She dropped off the rails and stayed upright. It could have been much worse." if sev < .28 else ("She's badly knocked about, but she can be mended." if not total else "There's nothing left to mend.")
	if d.fireman and own and int(d.tom_back) <= int(d.day):
		var r := randf()
		if sev > .85 and r < (.6 if info.boom else .3): d.fireman = false; L.append(["Support for Tom's family", -300.0]); st.charge(300, "Support for Tom's family"); d.rep = maxf(0, d.rep - 6); note += " Tom was killed."; vq.append("v_tomgone")
		elif sev > .4 and r < .75: d.tom_back = int(d.day) + 3 + int(sev * 7); L.append(["Tom's doctor", -60.0]); st.charge(60, "Tom's doctor"); note += " Tom is hurt and will be away until day %d." % int(d.tom_back); vq.append("v_tom")
	if own and total: st.money(260, "Scrap iron"); L.append(["Sold for scrap", 260.0]); d.ups = []
	if not vq.size(): vq.append("v_wreck")
	if saying == "": _voice_done()
	d.job = null; d.erase("run"); _pass(3.0 + 6.0 * sev); st.make_jobs(world.reach(st.d.at)); st.save()
	ui.wreck(why, note, L, own and total)
func after_wreck(choice := "") -> void:
	ui.close(); _fade(func():
		if crash: crash.queue_free(); crash = null
		tr.wreck = false; derailed = false; shake = 0.0; var d := st.d
		if choice == "used": _engine(1500.0)
		elif choice == "wages": _hired()
		var s := tr.steam; s.broken = false; s.fault = ""; s.hot = 0; s.strain = 0; s.plug_blown = false; s.fire = 150; s.water = .65; s.psi = 100; s.heat = .45; s.fresh = 0
		if not d.own: for k in s.parts: s.parts[k] = maxf(s.parts[k], .74)
		_stand(); enter_office())
func _engine(cost: float) -> void:          # a second-hand engine, tired but yours
	var was: bool = st.d.own; st.charge(cost, "Second-hand engine"); st.d.own = true; st.d.eng = "loco"; st.d.ups = []; var s := tr.steam; st.apply(s); for k in s.parts: s.parts[k] = randf_range(.58, .80)
	s.oil = .8; _keep(); if not was: vq.append("v_own")
func _hired() -> void:
	var d := st.d; d.own = false; d.eng = "loco"; d.ups = []; d.fireman = false; d.insured = false; d.cars = {"third": 0, "second": 0, "first": 0}; if d.loan > 0: d.log.push_front([int(d.day), "The bank took what was left", -maxf(d.cash, 0.0)]); d.loan = 0.0
	d.cash = minf(maxf(d.cash, 0.0), 80.0); if d.cash < 20: d.cash = 20.0
	d.rep = d.rep * .6; st.apply(tr.steam); for k in tr.steam.parts: tr.steam.parts[k] = .8
	st.make_jobs(world.reach(st.d.at)); vq.append("v_ruin")
func buy_engine() -> void:
	_engine(1500.0); st.make_jobs(world.reach(st.d.at)); sound.ui("coin", -4)
	if vq.size(): _voice_done()
	_keep(); ui.office("jobs")
var far_t := 0.0
func _far_train() -> void:            # from a distance the engine loses its small parts and its shadow
	for a in [tr.nodes] + traffic.ag.map(func(q): return q.nodes):
		for n in a:
			if not is_instance_valid(n): continue
			var d: float = n.global_position.distance_to(cam.global_position); var f: bool = d > 55.0; if n.get_meta("f", false) == f and n.has_meta("f"): continue
			n.set_meta("f", f)
			for m in n.find_children("*", "MeshInstance3D", true, false):
				if m.get_parent().name.begins_with("far") or String(m.get_parent().name).begins_with("far"): continue
				if not m.has_meta("cs"): m.set_meta("cs", m.cast_shadow); m.set_meta("sm", m.get_aabb().size.length() < 1.3)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if f else m.get_meta("cs")
				if m.get_meta("sm"): m.transparency = 0.0; m.visibility_range_end = 55.0
var cost := [0, 0, 0, 0, 0]
func _log(t: String) -> void:
	print(t); var P := "/storage/emulated/0/Android/data/com.shinigami63.firebox/files/perf.txt"; var f := FileAccess.open(P, FileAccess.READ_WRITE if FileAccess.file_exists(P) else FileAccess.WRITE); if f: f.seek_end(); f.store_line(t)
func _process(dt: float) -> void:
	if mode == "load" or mode == "warm" or tr == null or tr.nodes.is_empty(): return
	var c0 := Time.get_ticks_usec(); dt = minf(dt, .1); tr.animate(dt); if tr.shovel_t > 0: tr.shovel_t -= dt
	var c1 := Time.get_ticks_usec()
	hud.show_ctl = view != 5
	foot.update(dt); traffic.show_all(dt); if mode != "foot": foot.cab(dt, view)
	for g in world.signals: g.red = traffic.red(g.s, g.sd)
	var c2 := Time.get_ticks_usec()
	if mode == "foot": foot.camera(cam, dt); RenderingServer.global_shader_parameter_set("g_clear", 0.0)
	elif mode == "crash" and crash: crash.camera(cam, dt, shake); RenderingServer.global_shader_parameter_set("g_clear", 1.0)
	else: _camera(dt)
	var c3 := Time.get_ticks_usec(); world.update(dt, cam.global_position); var c4 := Time.get_ticks_usec(); sound.cab = mode == "drive" and view == 0; sound.update(dt); var c5 := Time.get_ticks_usec(); if has_meta("demo"): cost[0] += c1 - c0; cost[1] += c2 - c1; cost[2] += c4 - c3; cost[3] += c5 - c4; cost[4] = maxi(cost[4], c5 - c0)
	if has_meta("bench") and Time.get_ticks_usec() - c0 > 25000: _log("SLOW train %d foot %d world %d sound %d us" % [c1 - c0, c2 - c1, c4 - c3, c5 - c4])
	shake = move_toward(shake, 0.0, dt * 2.2); if mode == "drive": _firsts(dt)
	far_t -= dt; if far_t < 0.0: far_t = .7; _far_train(); if int(st.d.get("quality", 1)) == 1: world.sun.directional_shadow_max_distance = 42.0 if mode == "drive" and view == 0 else 68.0
	alive += dt; if alive > 8.0 and alive < 900.0: alive = 1000.0; load("res://boot.gd").confirm()
	# keep the frame rate steady: lower the 3D resolution a little when the phone struggles
	fps_t += dt; fps_n += 1
	if fps_t > 2.5 and not has_meta("bench") and (not modal or mode != "drive"):
		var f := fps_n / fps_t; if has_meta("demo"): _log("perf fps %.1f gpu %.1f cpu %.1f script %.1f phys %.1f prims %dk draws %d res %.2f view %d s %d" % [f, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()) + RenderingServer.get_frame_setup_time_cpu(), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), scale3, view, int(tr.s_front())] + " | anim %.1f traffic %.1f world %.1f sound %.1f worst %.1f hud %.1f" % [cost[0] / 1000.0 / fps_n, cost[1] / 1000.0 / fps_n, cost[2] / 1000.0 / fps_n, cost[3] / 1000.0 / fps_n, cost[4] / 1000.0, hud.cost / 1000.0 / fps_n]); cost = [0, 0, 0, 0, 0]; hud.cost = 0
		var mx: float = [.60, .72, 1.0][int(st.d.quality)]; if f < 27.0: scale3 = maxf(.56, scale3 - .04)
		elif f > 29.2 and scale3 < mx: scale3 = minf(mx, scale3 + .03)
		if absf(get_viewport().scaling_3d_scale - scale3) > .02: get_viewport().scaling_3d_scale = scale3
		fps_t = 0; fps_n = 0
	elif fps_t > 2.5: fps_t = 0; fps_n = 0
var clear := 1.0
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
			var free := 1.0; for k in range(2, 11): var q := c.lerp(p, k / 10.0); if world.height(q.x, q.z) + .6 > q.y: free = maxf(.34, (k - 1) / 10.0); break      # a hillside in between: come closer and look from higher up
			clear = lerpf(clear, free, clampf(dt * (7.0 if free < clear else 1.5), 0, 1)); if clear < .99: p = c.lerp(p, clear) + Vector3(0, (1.0 - clear) * 7.0, 0); p.y = maxf(p.y, world.height(p.x, p.z) + .9)
			if tr.tunnel > .3: p = t * Vector3(-9.0, 5.1, 0)
			cam.fov = lerpf(cam.fov, 55.0, clampf(dt * 8, 0, 1)); cam.look_at_from_position(p, c + Vector3(0, .4, 0))
		3:
			var s: float = tr.s_front(); if side_cam == Vector3.ZERO or side_cam.distance_to(t.origin) > 105.0:
				var ns := s + (62.0 if tr.con.speed() >= -.1 else -62.0) * tr.dir(); var sd := 7.5 if randf() < .5 else -7.5; if ns > world.info.bridge[0] - 30 and ns < world.info.bridge[1] + 30: sd *= 3.0
				var q: Transform3D = world.at_track(ns, Vector3(0, 0, sd)); side_cam = q.origin; side_cam.y = maxf(world.height(side_cam.x, side_cam.z) + 1.7, q.origin.y + .6 if tr.tunnel < .1 else 0.0)
				if world.in_tunnel(ns) > 0: side_cam = world.at_track(ns, Vector3(0, 1.8, 2.0)).origin
			cam.fov = lerpf(cam.fov, clampf(75.0 - side_cam.distance_to(t.origin) * .5, 26.0, 70.0), clampf(dt * 4, 0, 1)); cam.look_at_from_position(side_cam, t * Vector3(0, 2.4, 0))
		5:      # from the platform, watching the doors
			var q := station(crowd.at if crowd.at != "" else st.d.job.to); var b: Transform3D = q.base; var ds: Array = crowd.doors(); var mx := 0.0; for x in ds: mx += x / ds.size()
			mx = clampf(mx, -40.0, 40.0); cam.fov = lerpf(cam.fov, 52.0, clampf(dt * 8, 0, 1)); cam.look_at_from_position(b * Vector3(mx + 11.0 + sin(tm * .25), 2.45, 7.2), b * Vector3(mx - 1.0, 1.7, 2.0)); if busy_doors <= 0.0: view = 0
		4: cam.fov = lerpf(cam.fov, 66.0, clampf(dt * 8, 0, 1)); cam.global_transform = t * Transform3D(Basis(Vector3.UP, -PI / 2 + yaw) * Basis(Vector3.RIGHT, pitch - .16), Vector3(-4.6, 5.35, 0) + bob * 1.4)
func goal() -> String:
	if st.d.job != null: return "Your train is ready. Climb aboard"
	if foot.riding: return "Thumb up to go, sideways to turn"
	var F = st.d.get("father"); if F != null and not F.done and not F.seen and int(st.d.trips) > 0 and st.d.at == "millbrook" and foot.pos.length() < 260.0: return "Your father's shed is past the end of the platform"
	var wy: float = home.way(); var close: bool = wy >= 0.0 and wy < 420.0
	if needs.ill(): return "You're ill. Tap the bars and send for the doctor"
	if needs.val("rest") < .2: return "You're tired. Go home and sleep, %d m" % int(wy) if close and not home.at_home() else ("You're tired. Go to bed" if home.at_home() else "You're tired. Find a bed")
	if needs.val("food") < .2: return "You're hungry. Eat from your bag" if needs.kinds(st.d.grub, false).size() > 0 else ("You're hungry. There's food at home" if close and home.cot().food.size() > 0 else "You're hungry. Try the store or the saloon")
	if home.at_home(): return "Your father's cottage" if not home.cot().own else "Your cottage"
	if close and not home.cot().seen and int(st.d.trips) < 3: return "Ask Ada Finch for a load, or see your father's cottage"
	return "Ask Ada Finch inside for a load" if foot.pos.length() < 140.0 else "Your train stands at %s, %.1f km" % [station(st.d.at).name, foot.pos.length() / 1000.0]
