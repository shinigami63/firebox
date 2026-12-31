extends Node3D
# Other trains on the single line: your hired drivers and a rival company. They pass in the station loops and keep to the signals.
const Kit = preload("res://game/kit.gd")
const SPEC = preload("res://game/train.gd").SPEC
const HALF = preload("res://game/train.gd").HALF
var game
var world
var ag: Array = []           # running trains
var chuff: Array = []
var ci := 0
var blocked_t := 0.0
func setup(g) -> void:
	game = g; world = g.world
	for i in 3: var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = 22.0; p.max_distance = 1100.0; add_child(p); chuff.append(p)
func S(i: int) -> Dictionary: return world.info.home[i]
func idx(id: String) -> int:
	for i in world.info.home.size(): if S(i).id == id: return i
	return 0
func rebuild() -> void:          # a fresh start: everybody at a station
	for a in ag: _hide(a)
	ag.clear(); var here := idx(game.st.d.at); ag.append(_agent("rival", (here + 2) % 3 if here != 1 else 2)); sync()
func sync() -> void:             # match the trains to the company books
	var d: Dictionary = game.st.d
	for a in ag.duplicate():
		if a.own and (int(a.id) >= d.fleet.size() or fleet(a).crew == "" or not fleet(a).on):
			if int(a.id) < d.fleet.size(): fleet(a).at = S(a.at).id
			_hide(a); ag.erase(a)
	for i in d.fleet.size():
		var e: Dictionary = d.fleet[i]; if e.crew == "" or not e.on: continue
		var there := false
		for a in ag: if a.id == str(i): there = true
		if there: continue
		var a := _agent(str(i), idx(e.at)); a.trk = maxi(0, free_track(a.at, a)); a.own = true; a.name = e.name; a.t = 45.0; ag.append(a)
func _agent(id: String, k: int) -> Dictionary: return {id = id, own = false, name = "Northern Valley Railway", at = k, to = -1, dest = -1, s = S(k).s, v = 0.0, dir = 1, mode = "load", t = randf_range(20.0, 90.0), nodes = [], kinds = [], job = null, len = 60.0, beat = 0, trk = 0, trk2 = 0, hold = 0.0, L = {}, base = {}, whist = false}
func fleet(a: Dictionary) -> Dictionary: var i := int(a.id); return game.st.d.fleet[i] if i < game.st.d.fleet.size() else {name = a.name, cond = .6, crew = "", on = false, at = "millbrook", a = "millbrook", b = "pinegate", livery = 0, trips = 0, earned = 0.0}      # an engine you no longer own runs until the next sync
func crew(a: Dictionary) -> Dictionary: return game.st.crew(fleet(a).crew) if a.own else {"skill": .6, "care": .7, "name": "their driver"}

# ---------- who may go where
func section_of(s: float) -> int:        # -1 inside station limits
	for i in world.info.home.size() - 1: if s > S(i).s + 155.0 and s < S(i + 1).s - 155.0: return i
	return -1
func player_in(i: int) -> bool:
	if world.route != "main": return false
	var c = game.tr.con; if c.veh.is_empty(): return false
	return section_of(c.veh[0].s + 6.0 * c.dir) == i or section_of(c.veh[-1].s - 6.0 * c.dir) == i
func player_wants(i: int) -> bool:
	if world.route != "main": return false
	var j = game.st.d.job; if game.mode != "drive" or j == null: return false
	var p: float = game.tr.s_front(); var e: float = game.station(j.to).s; var lo := minf(p, e); var hi := maxf(p, e); return hi > S(i).s + 160.0 and lo < S(i + 1).s - 160.0
func agent_in(i: int):
	for a in ag: if a.mode in ["run", "back", "broken"] and mini(a.at, a.to) == i: return a
	return null
func red(q_s: float, sd: int) -> bool:   # the signal at the end of a station, for a train leaving on that side
	for k in world.info.home.size(): if absf(S(k).s + sd * 150.0 - q_s) < 2.0: var i: int = k if sd > 0 else k - 1; return i >= 0 and i < world.info.home.size() - 1 and agent_in(i) != null
	return false
func free_track(k: int, me) -> int:      # two side tracks at every station; -1 when both are taken
	var used := [false, false]
	for a in ag:
		if a == me: continue
		if a.at == k and not a.mode in ["run", "broken"]: used[a.trk] = true
		if a.to == k and a.mode in ["run", "broken"]: used[a.trk2] = true
		if a.at == k and a.mode in ["run", "broken"]: used[a.trk] = used[a.trk] or (a.s - S(k).s) * a.dir < 170.0
	return 0 if not used[0] else (1 if not used[1] else -1)

# ---------- moving
func sim(dt: float) -> void:
	for a in ag:
		match a.mode:
			"load":
				a.t -= dt
				if a.t <= 0.0: _load_up(a)
			"wait":
				if a.dest == a.at or a.dest < 0: a.mode = "load"; a.t = 5.0; continue
				var n: int = a.at + (1 if a.dest > a.at else -1); var i := mini(a.at, n); a.hold += dt
				if agent_in(i) == null and not player_in(i) and not player_wants(i) and free_track(n, a) >= 0: a.trk2 = free_track(n, a); a.to = n; a.dir = 1 if n > a.at else -1; a.mode = "run"; a.v = 0.0; a.s = S(a.at).s + a.len * .5 * a.dir; a.whist = false
			"run", "back": _run(a, dt)
			"broken":
				a.t -= dt; a.v = move_toward(a.v, 0.0, dt * .6); a.s += a.dir * a.v * dt
				if a.t <= 0.0: a.mode = "run"
func _run(a: Dictionary, dt: float) -> void:
	var c := crew(a); var back: bool = a.mode == "back"; var goal: float = S(a.at if back else a.to).s + a.len * .5 * (a.dir if not back else a.dir); var d: int = -a.dir if back else a.dir; var left: float = (goal - a.s) * d
	var g: float = world.routes.main.track.grade_at(clampf(a.s, 20.0, world.routes.main.track.length - 20.0)) * d; var top: float = game.limit_at(a.s) / 3.6 * lerpf(.86, 1.02, c.skill); if g > .008: top = minf(top, lerpf(6.2, 9.0, c.skill))
	if back: top = 5.0
	top = minf(top, sqrt(maxf(0.0, 2.0 * .22 * (left - 1.0)))); var acc := .16
	# somebody in front? stop, and after a while back away
	var pc = game.tr.con
	if not pc.veh.is_empty() and game.mode == "drive" and not back:
		var pf: float = pc.veh[0].s + 6.0 * pc.dir; var pr: float = pc.veh[-1].s - 6.0 * pc.dir; var near: float = minf((pf - a.s) * d, (pr - a.s) * d); if maxf((pf - a.s) * d, (pr - a.s) * d) > 0.0: near = maxf(near, 0.0)
		if near >= 0.0 and near < 520.0 and section_of(pf) == section_of(a.s) and section_of(a.s) >= 0:
			top = 0.0; acc = .75; a.hold += dt; if near < 200.0 and not a.whist: a.whist = true; whistle(a)
			if a.v < .1 and a.hold > 6.0: a.mode = "back"; a.hold = 0.0; game.hud_note("The other train is backing up to let you through")
	a.v = move_toward(a.v, top, dt * (acc if top > a.v else maxf(acc, .5))); a.s += d * a.v * dt
	if left < 1.2 or (left < 3.0 and a.v < .2):
		a.v = 0.0
		if not back: a.at = a.to; a.trk = a.trk2
		a.to = -1; a.hold = 0.0
		if a.at == a.dest and not back: _arrived(a)
		else: a.mode = "wait"
	elif a.own and a.mode == "run":
		var e := fleet(a); if randf() < dt * .00030 * clampf(.55 - e.cond, 0.0, .55) * 3.0: a.mode = "broken"; a.t = 170.0; game.fleet_broken(a)
	if a.mode == "run" and left < 420.0 and left > 380.0 and not a.whist: a.whist = true; whistle(a)
func _load_up(a: Dictionary) -> void:
	if a.own:
		var e := fleet(a); var j: Dictionary = game.st.fleet_job(e, S(a.at), S(idx(e.b if S(a.at).id == e.a else e.a)), e.a); a.job = j; a.dest = idx(j.to); a.kinds = [{kind = "loco", eng = e.get("eng", "loco")}, {kind = "tender"}]; for k in int(j.cars): a.kinds.append({kind = game.st.GOODS[j.g].car, g = j.g, load = 1.0})
	else:
		a.dest = [2, [0, 2][randi() % 2], 0][a.at]; var g: String = [["grain", "goods", "tools"], ["logs", "lumber"], ["coal", "ore"]][a.at][randi() % [3, 2, 2][a.at]]; a.job = {g = g, cars = randi_range(3, 5), to = S(a.dest).id}; a.kinds = [{kind = "loco", eng = ["deca", "loco", "ten"][randi() % 3]}, {kind = "tender"}]; for k in int(a.job.cars): a.kinds.append({kind = game.st.GOODS[g].car, g = g, load = 1.0})
	a.len = 0.0; for k in a.kinds: a.len += SPEC[k.kind].front + SPEC[k.kind].rear
	_hide(a); a.mode = "wait"; a.hold = 0.0
func _arrived(a: Dictionary) -> void:
	if a.own: game.fleet_arrived(a)
	else: var m: Dictionary = game.st.d.market[a.job.g]; m[a.job.to] = maxf(.6, float(m.get(a.job.to, 1.0)) - .03 * a.job.cars)
	a.mode = "load"; a.t = 170.0 if a.own else 260.0

# ---------- showing
func loop_pos(s: float, a: Dictionary) -> Vector3:      # main line between stations, a side track inside them
	for i in world.info.home.size():
		if absf(s - S(i).s) > 175.0: continue
		var tk: int = a.trk2 if a.to == i and a.mode in ["run", "broken"] else a.trk
		var u: float = (s - (S(i).s - 96.0)) / 8.0; var P: Array = world.info.sidings[i * 2 + 1].pts
		if tk == 0 or u < 0.0 or u > P.size() - 1.001: u = (s - (S(i).s - 150.0)) / 8.0; P = world.info.sidings[i * 2].pts
		if u < 0.0 or u > P.size() - 1.001: continue
		var k := int(u); var f := u - k; var v := []
		for q in [-1, 0, 1, 2]: var w: Array = P[clampi(k + q, 0, P.size() - 1)]; v.append(Vector3(w[0], w[1], w[2]))
		return v[1].cubic_interpolate(v[2], v[0], v[3], f)
	return world.routes.main.track.pos(s)
func frame(ag_: Dictionary, s: float, d: int, half: float) -> Transform3D:
	var a := loop_pos(s + half * d, ag_); var b := loop_pos(s - half * d, ag_); var x := (a - b).normalized(); var z := x.cross(Vector3.UP).normalized(); return Transform3D(Basis(x, z.cross(x), z), loop_pos(s, ag_) * .5 + (a + b) * .25)
func _hide(a: Dictionary) -> void:
	for n in a.nodes: n.queue_free()
	a.nodes = []; a.L = {}
func _show(a: Dictionary) -> void:
	var lv: Color = game.LIVERY[int(fleet(a).livery)] if a.own else Color(.028, .030, .036)
	for k in a.kinds:
		var mn: String = "flatm" if k.get("g", "") == "tools" else (k.get("eng", "loco") if k.kind == "loco" else k.kind); var m := Kit.model(mn); add_child(m); a.nodes.append(m); Kit.paint(m, lv if k.kind != "coach" else Color(.03, .05, .12), Color(.42, .05, .025) if a.own else Color(.16, .10, .04), .35)
		if k.kind == "boxcar": Kit.sign_text(m, "F.B. & CO" if a.own else "N.V.R.", Color(.92, .9, .84), Color(.26, .045, .03) if a.own else Color(.13, .08, .035))
		for q in m.find_children("*", "GeometryInstance3D", true, false): q.visibility_range_end = 900.0
		Kit.light(m, mn, 900.0); Kit.paint(m, lv if k.kind != "coach" else Color(.03, .05, .12), Color(.42, .06, .04) if a.own else Color(.13, .10, .08), .4)
	for n in Kit.parts(a.nodes[0]): a.L[String(n.name)] = n; a.base[String(n.name)] = n.position; n.set_instance_shader_parameter("org", n.position)
func show_all(dt: float) -> void:
	for a in ag:
		if a.kinds.is_empty(): continue
		var hd: float = a.s if a.mode in ["run", "back", "broken"] else S(a.at).s + a.len * .5 * a.dir; var mid: Vector3 = world.routes.main.track.pos(clampf(hd, 0.0, world.routes.main.track.length)); var near := mid.distance_to(world.cam_pos) < 950.0
		if near and a.nodes.is_empty(): _show(a)
		elif not near and not a.nodes.is_empty(): _hide(a)
		if a.nodes.is_empty(): continue
		var s: float = hd
		for i in a.nodes.size():
			var sp: Dictionary = SPEC[a.kinds[i].kind]; s -= sp.front * a.dir; a.nodes[i].transform = frame(a, s, a.dir, HALF[a.kinds[i].kind]); s -= sp.rear * a.dir
			var tn: float = world.in_tunnel(s); Kit.param(a.nodes[i], "amb", lerpf(1.0, .05, tn)) if absf(tn - a.kinds[i].get("tn", 0.0)) > .02 else null; a.kinds[i].tn = tn
		var ph: float = hd * a.dir / .7; game.tr.rods(a.L, a.base, ph, hd * a.dir)
		var b := int(ph / (PI / 2)); if b != a.beat and a.v > .3:
			a.beat = b; var p: AudioStreamPlayer3D = chuff[ci]; ci = (ci + 1) % 3; p.stream = game.sound.snd("chuff%d" % (absi(b) % 8)); p.global_position = a.nodes[0].global_transform * Vector3(3.9, 4.6, 0); p.volume_db = -3.0; p.pitch_scale = lerpf(.8, 1.02, clampf(a.v / 14.0, 0, 1)) * (.94 if a.own else 1.05); p.play()
func whistle(a: Dictionary) -> void:
	if world.routes.main.track.pos(a.s).distance_to(world.cam_pos) < 1200.0: game.sound.one("whistle_full", world.routes.main.track.pos(a.s) + Vector3(0, 4, 0), 0.0, 1.10 if not a.own else .92)
func hit(p_front: float, d: int, v: float):  # did you run into somebody? returns the train
	for a in ag:
		if a.mode in ["run", "back", "broken"] and section_of(a.s) >= 0:
			var fr: float = a.s; var re: float = a.s - a.len * a.dir; var lo := minf(fr, re); var hi := maxf(fr, re); if p_front > lo - .5 and p_front < hi + .5 and absf(v) + a.v > 1.0: return a
	return null
func eta(i: int) -> float:                 # seconds until the section clears
	var a = agent_in(i); if a == null: return 0.0
	var g: float = S(a.at if a.mode == "back" else a.to).s; return absf(g - a.s) / 9.0 + (a.t if a.mode == "broken" else 0.0) + 20.0
