extends Node
# On foot at a station: walk the platform and the rooms, talk to people, climb back into the cab.
const D = preload("res://game/draw.gd")
const PEOPLE := {
	"clerk": {name = "Ada Finch", role = "Tickets and telegraph", tab = "jobs", first = "c_first", at = Vector2(-6, 13.75), rot = PI, inside = true},
	"master": {name = "Harlan Reed", role = "Station master", tab = "contracts", first = "m_first", at = Vector2(-12.4, 14.25), rot = PI, inside = true},
	"banker": {name = "Mr Pruitt", role = "Northern Valley Bank", tab = "bank", first = "b_first", at = Vector2(.3, 13.3), rot = PI, inside = true},
	"mech": {name = "Sully", role = "Mechanic", tab = "garage", first = "k_first", at = Vector2(0, 0), rot = 0.0},
	"amos": {name = "Amos Whitlock", role = "Your advisor", tab = "advisor", first = "a_hello", at = Vector2(-11.0, 6.7), rot = PI},
	"lady": {name = "", role = "", tab = "", at = Vector2(9.5, 6.2), rot = PI},
	"gent": {name = "", role = "", tab = "", at = Vector2(14.0, 6.4), rot = PI}}
const WHO := {"c": "clerk", "m": "master", "b": "banker", "k": "mech"}
# where you can walk: x0, z0, x1, z1 in station metres
const FLOOR := [[-64.0, 2.3, 64.0, 8.12], [-8.0, 7.9, -7.2, 9.4], [-4.8, 7.9, -4.0, 9.4], [-9.5, 9.1, -2.5, 12.35], [-10.7, 9.75, -9.1, 10.65], [-14.4, 9.1, -10.25, 12.3], [-2.9, 9.75, -1.3, 10.65], [-1.75, 9.1, 2.4, 11.85]]
const POSTS := [[-49.6, 7.05], [-46.4, 7.05], [38.4, 7.05], [41.6, 7.05], [-9.35, 9.35]]
const BLOCKS := [[20.7, 5.0, 28.3, 7.9], [30.2, 4.9, 33.8, 7.4], [-9.8, 10.9, -8.95, 12.8], [-3.05, 10.9, -2.2, 12.8], [-13.25, 11.05, -12.5, 11.75]]
var game
var on := false
var base := Transform3D()
var pos := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var hold: Node3D
var folk := {}
var pad: Control
var layer: CanvasLayer
var with := ""                   # who we are talking to
var stick := Vector2.ZERO
var step := 0.0
var vel := 0.0
var lamp: Array = []
var street: Array = []
var gent_t := 4.0
var act := ""
var act_id := ""
var cam_t := Transform3D()
var ease := 1.0
var tip := ""
func setup(g) -> void:
	game = g; layer = CanvasLayer.new(); layer.layer = 2; add_child(layer); pad = load("res://game/pad.gd").new(); pad.foot = self; layer.add_child(pad); layer.visible = false
func at() -> Dictionary: return game.station(game.st.d.at)
func begin(from_cab := true) -> void:
	var q := at(); base = game.world._level(game.world.at_track(q.s)); on = true; layer.visible = true; with = ""; ease = 1.0
	if folk.is_empty(): _people()
	var c := cab_point()
	if from_cab: pos = Vector2(c.x, 2.75); yaw = PI; pitch = -.02; if pos.x < -8.0: yaw = PI + .9
	if from_cab and pos.x > 0.0: yaw = PI - 1.0
	_place_mech(); RenderingServer.global_shader_parameter_set("g_roomd", -base.basis.z.normalized())
func end() -> void:
	on = false; layer.visible = false; with = ""
	if hold: hold.queue_free(); hold = null
	folk.clear(); lamp.clear(); street.clear()
func cab_point() -> Vector2:     # where the cab steps are, along the platform
	var p: Vector3 = base.affine_inverse() * (game.tr.loco_tf() * Vector3(-4.4, 0, 0)); return Vector2(clampf(p.x, -62.0, 62.0), 2.3)
func _people() -> void:
	hold = Node3D.new(); game.add_child(hold); hold.global_transform = base * Transform3D(Basis(), Vector3(0, .55, 0)); var h: float = game.world.hour
	for k in PEOPLE:
		if k in ["lady", "gent"] and (h < 6.5 or h > 21.0): continue
		var f: Folk = Folk.make(k, {"clerk": "idle2", "lady": "idle2"}.get(k, "idle")); hold.add_child(f); f.position = Vector3(PEOPLE[k].at.x, 0, PEOPLE[k].at.y); f.rotation.y = PEOPLE[k].rot; f.set_amb(.22 if PEOPLE[k].get("inside", false) else 1.0); folk[k] = f
	for q in [Vector3(-6, 2.6, 11.3), Vector3(-12.4, 2.6, 11.6), Vector3(.3, 2.6, 11.2)]:
		var l := OmniLight3D.new(); l.light_color = Color(1, .76, .48); l.omni_range = 6.5; l.omni_attenuation = 1.2; l.shadow_enabled = false; hold.add_child(l); l.position = q; lamp.append(l)
	for q in [Vector3(28, 3.0, 3.8), Vector3(16, 3.0, 3.8), Vector3(-4, 2.7, 5.6)]:      # platform lamps, only at night
		var l := OmniLight3D.new(); l.light_color = Color(1, .72, .42); l.omni_range = 10.0; l.omni_attenuation = 1.3; l.light_energy = 0.0; hold.add_child(l); l.position = q; street.append(l)
func _place_mech() -> void:
	if not folk.has("mech"): return
	var c := cab_point(); var x := clampf(c.x + 5.0, -60.0, 60.0); folk.mech.position = Vector3(x, 0, 3.3); folk.mech.rotation.y = PI
func who(id: String) -> Folk: return folk.get(id)
func label(id: String) -> String: return PEOPLE[id].name
func free_at(p: Vector2) -> bool:
	var ok := false
	for f in FLOOR: if p.x > f[0] and p.x < f[2] and p.y > f[1] and p.y < f[3]: ok = true; break
	if not ok: return false
	for q in POSTS: if p.distance_to(Vector2(q[0], q[1])) < .42: return false
	for i in 9: if p.distance_to(Vector2(-22.0 + i * 4.0, 4.15)) < .40: return false
	for x in [-58, -40, -28, 16, 28, 46, 58]: if p.distance_to(Vector2(x, 4.05)) < .40: return false
	for x in [-20, -14, 2, 8]: if absf(p.x - x) < 1.15 and p.y > 7.5: return false
	for b in BLOCKS: if p.x > b[0] and p.x < b[2] and p.y > b[1] and p.y < b[3]: return false
	for k in folk: if p.distance_to(Vector2(folk[k].position.x, folk[k].position.z)) < .62: return false
	return true
func update(dt: float) -> void:
	if not on: return
	var n: float = game.world.night; var inside: bool = pos.y > 8.5
	for l in lamp: l.light_energy = lerpf(.25, 1.3, n)
	for l in street: l.light_energy = 1.9 * n; l.visible = n > .05
	if with == "" and not game.modal:
		var lk: Vector2 = pad.look; pad.look = Vector2.ZERO; yaw -= lk.x * .0040; pitch = clampf(pitch - lk.y * .0036, -1.0, .9)
		var want := stick.length() * (3.4 if stick.length() > .92 else 2.3); vel = move_toward(vel, want, dt * 9.0)
		if stick.length() > .05:
			var dirv := Vector2(stick.x, stick.y).normalized().rotated(-yaw); var d := dirv * vel * dt
			if free_at(pos + d): pos += d
			elif free_at(pos + Vector2(d.x, 0)): pos.x += d.x
			elif free_at(pos + Vector2(0, d.y)): pos.y += d.y
			elif not free_at(pos): pos = pos.lerp(_nearest(pos), .3)
			else: vel = 0.0
			step += vel * dt
			if step > .78: step = 0.0; game.sound.foot("wood" if inside or pos.y > 2.4 else "stone")
	else: pad.look = Vector2.ZERO; vel = 0.0; stick = Vector2.ZERO
	# somebody pacing while he waits
	if folk.has("gent") and folk.gent.walk_to.is_empty():
		gent_t -= dt
		if gent_t < 0.0: gent_t = randf_range(5.0, 12.0); var x: float = 17.0 if folk.gent.position.x < 15.5 else 13.0; folk.gent.go([Vector3(x, 0, 6.5 + randf() * .4), Vector3(x + .05, 0, 6.2)])
	var eye := base * Vector3(pos.x, .55 + 1.62, pos.y); var saying: String = game.saying; var sp: String = WHO.get(saying.get_slice("_", 0), "amos") if saying != "" else ""
	for k in folk:
		var f: Folk = folk[k]; var d := Vector2(f.position.x, f.position.z).distance_to(pos); f.visible = d < 45.0 and (inside or not PEOPLE[k].get("inside", false) or d < 16.0)
		f.look_at_pt = cam_t.origin if with == k else (eye if d < 5.5 else null); var tk: bool = sp == k and (with == k or k == "amos") and game.voice.playing; f.talking = tk
		if f.walk_to.is_empty(): f.play(("talk" if k in ["master", "mech", "amos"] else "talk2") if tk else ("idle2" if with == k else {"clerk": "idle2", "lady": "idle2"}.get(k, "idle")), .6)
		if with == k and not PEOPLE[k].get("inside", false) and k != "": var to := pos - Vector2(f.position.x, f.position.z); f.rotation.y = lerp_angle(f.rotation.y, atan2(to.x, to.y), minf(1.0, dt * 3.0))
	_near()
func room_of(p: Vector2) -> int:      # 0 outside, 1 booking hall, 2 office, 3 bank
	if p.y < 8.5: return 0
	return 2 if p.x < -9.9 else (3 if p.x > -2.1 else 1)
func same_room(k: String) -> bool: return room_of(Vector2(folk[k].position.x, folk[k].position.z)) == room_of(pos)
func _nearest(p: Vector2) -> Vector2:
	var best := p; var bd := 1e9
	for f in FLOOR: var q := Vector2(clampf(p.x, f[0] + .05, f[2] - .05), clampf(p.y, f[1] + .05, f[3] - .05)); if q.distance_to(p) < bd: bd = q.distance_to(p); best = q
	return best
func _near() -> void:
	act = ""; act_id = ""; if with != "": return
	var fw := Vector2(-sin(yaw), -cos(yaw)); var bd := 2.9
	for k in folk:
		if PEOPLE[k].name == "" or not same_room(k): continue
		var v := Vector2(folk[k].position.x, folk[k].position.z) - pos; var d := v.length(); if d < bd and fw.dot(v / maxf(d, .01)) > .45: bd = d; act = "Talk to %s" % PEOPLE[k].name; act_id = k
	var c := cab_point(); if act == "" and pos.distance_to(c) < 2.4 and game.st.d.job != null: act = "Climb aboard"; act_id = "cab"
func do_act() -> void:
	if act_id == "": return
	if act_id == "cab":
		if game.st.d.job != null: board()
		else: game.hud_say("No load yet. Ask Ada Finch inside")
		return
	talk(act_id)
func board() -> void: game.sound.ui("clack2", -8.0); game.board()
func talk(id: String) -> void:
	with = id; ease = 0.0; pad.stick_id = -1; stick = Vector2.ZERO; game.greet(id); game.ui.solo = id; game.ui.office(PEOPLE[id].tab)
func leave() -> void: with = ""; ease = 0.0; game.ui.solo = ""; game.ui.close(); if game.saying != "" and WHO.has(game.saying.get_slice("_", 0)): game.hush()
func camera(cam: Camera3D, dt: float) -> void:
	var tm := Time.get_ticks_msec() * .001; var t := base * Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), Vector3(pos.x, .55 + 1.64 + sin(step / .78 * PI) * .022 * clampf(vel / 2.0, 0, 1) + sin(tm * 1.1) * .003, pos.y)); var fov := 64.0
	if with != "" and folk.has(with):       # sit the face in the free left third, beside the papers
		var f: Folk = folk[with]; var fp := Vector2(f.position.x, f.position.z); var away := pos - fp; var ds := clampf(away.length(), 1.75, 2.1); away = away.normalized()
		if PEOPLE[with].get("inside", false): away = Vector2(clampf(away.x, -.35, .35), -1.0).normalized(); ds = 2.05
		var cp := fp + away * ds; var face := Vector3(fp.x, .55 + f.h - .20, fp.y); var c3 := Vector3(cp.x, .55 + f.h - .10, cp.y); fov = 36.0
		var asp := get_viewport().get_visible_rect().size.aspect(); var off := atan(tan(deg_to_rad(fov * .5)) * asp * .64); var b := Transform3D(Basis(), c3).looking_at(face, Vector3.UP); b.basis = Basis(Vector3.UP, -off) * b.basis; t = base * b
	ease = minf(1.0, ease + dt * 1.7); var e := ease * ease * (3.0 - 2.0 * ease)
	if ease < 1.0 and cam_t != Transform3D(): cam_t = cam_t.interpolate_with(t, clampf(e * .35 + dt * 3.0, 0, 1)); cam.fov = lerpf(cam.fov, fov, clampf(dt * 5.0, 0, 1))
	else: cam_t = t; cam.fov = lerpf(cam.fov, fov, clampf(dt * 8.0, 0, 1))
	cam.global_transform = cam_t
