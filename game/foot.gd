extends Node
# On foot at a station: walk the platform and the rooms, talk to people, climb back into the cab.
const D = preload("res://game/draw.gd")
const Solid = preload("res://game/solid.gd")
const Labour = preload("res://game/labour.gd")
const Myself = preload("res://game/myself.gd")
const PEOPLE := {
	"clerk": {name = "Ada Finch", role = "Tickets and telegraph", tab = "jobs", first = "c_first", pose = "counter", at = Vector2(-6, 13.56), rot = PI, inside = true},
	"master": {name = "Harlan Reed", role = "Station master", tab = "contracts", first = "m_first", at = Vector2(-12.4, 14.25), rot = PI, inside = true},
	"banker": {name = "Mr Pruitt", role = "Northern Valley Bank", tab = "bank", first = "b_first", pose = "counter", at = Vector2(.3, 13.07), rot = PI, inside = true},
	"mech": {name = "Sully", role = "Mechanic", tab = "garage", first = "k_first", at = Vector2(0, 0), rot = 0.0},
	"amos": {name = "Amos Whitlock", role = "Your advisor", tab = "advisor", first = "a_hello", pose = "hip", at = Vector2(-11.0, 6.7), rot = PI},
	"lady": {name = "", role = "", tab = "", pose = "clasp", at = Vector2(9.5, 6.2), rot = PI},
	"gent": {name = "", role = "", tab = "", at = Vector2(14.0, 6.4), rot = PI}}
const WHO := {"c": "clerk", "m": "master", "b": "banker", "k": "mech"}
# where you can walk: x0, z0, x1, z1 in station metres
const FLOOR := [[-64.0, 2.3, 64.0, 8.12], [-8.0, 7.9, -7.2, 9.4], [-4.8, 7.9, -4.0, 9.4], [-9.5, 9.1, -2.5, 12.35], [-10.7, 9.75, -9.1, 10.65], [-14.4, 9.1, -10.25, 12.3], [-2.9, 9.75, -1.3, 10.65], [-1.75, 9.1, 2.4, 11.85]]
const ROOMS := [[-9.8, 10.9, -8.95, 12.8], [-3.05, 10.9, -2.2, 12.8], [-13.25, 11.05, -12.5, 11.75], [-9.75, 9.0, -8.95, 9.75]]      # furniture in the station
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
var walked := 0.0
var rode := 0.0
var vel := 0.0
var lamp: Array = []
var street: Array = []
var gent_t := 4.0
var act := ""
var act_id := ""
var cam_t := Transform3D()
var ease := 1.0
var tip := ""
var gy := 0.0                    # height of the floor under you
var under: Array = []            # what the town says about where you stand: [height, blocked, indoors, building]
var tf                           # the townspeople
var horse: Horse                 # yours, wherever it stands
var riding := false
var hy := 0.0                    # which way the horse faces
var hs := 0.0                    # and how fast it goes
var slope := 0.0                 # the ground ahead of him: down is positive
func setup(g) -> void:
	game = g; layer = CanvasLayer.new(); layer.layer = 2; add_child(layer); pad = load("res://game/pad.gd").new(); pad.foot = self; layer.add_child(pad); layer.visible = false; tf = load("res://game/townsfolk.gd").new(); tf.game = g; add_child(tf)
func at() -> Dictionary: return game.station(game.st.d.at)
func begin(from_cab := true) -> void:
	var q := at(); base = q.base; on = true; layer.visible = true; with = ""; ease = 1.0
	if folk.is_empty(): _people()
	_body()
	var c := cab_point()
	if from_cab: pos = Vector2(c.x, 2.75); yaw = PI; pitch = -.02; if pos.x < -8.0: yaw = PI + .9
	if from_cab and pos.x > 0.0: yaw = PI - 1.0
	riding = false; air = false; climb = {}; push = 0.0; hop = 0.0; coast = Vector2.ZERO; gy = base.origin.y + .57; gy = floor_at(pos)[0]; me.off(); me.position = Vector3(wp().x, gy, wp().z); me.rotation = Vector3(0, base.basis.get_euler().y + yaw + PI, 0); me.stand_here(); me.walks = true; nb_t = Vector3.INF; cam_t = Transform3D() if view() != 2 else cam_t; _horse(); stakes(); _place_mech(); RenderingServer.global_shader_parameter_set("g_roomd", -base.basis.z.normalized())
func end() -> void:
	if me != null and is_instance_valid(me): me.cut(); me.off(); me.visible = false; me.walks = false
	on = false; layer.visible = false; with = ""
	if hold: hold.queue_free(); hold = null
	folk.clear(); lamp.clear(); street.clear(); tf.clear()
	if horse: _tie_up(); horse.queue_free(); horse = null
	for q in pegs: if is_instance_valid(q): q.queue_free()
	pegs.clear(); riding = false
func wp(p := pos) -> Vector3: return base * Vector3(p.x, 0, p.y)
func here() -> String:                   # the town you stand in. Asked several times a frame, looked up once
	var w := wp(); if w != here_w: here_w = w; here_t = game.world.towns.nearest(w, 330.0)
	return here_t
var here_w := Vector3.INF; var here_t := ""
func _horse() -> void:            # your horse is where you left it
	var H = game.st.d.get("horse"); if horse: horse.queue_free(); horse = null
	if H == null: return
	horse = Horse.make(H.coat, true); game.add_child(horse); horse.position = Vector3(H.x, 0, H.z); horse.position.y = game.world.height(H.x, H.z); horse.rotation.y = H.yaw; horse.step_cb = func(_k = 0): if riding: game.sound.foot("grass" if under.is_empty() or under[3] == null else "stone")
var pegs: Array = []
func stakes() -> void:             # the ones you planted stand in the ground
	for q in pegs: if is_instance_valid(q): q.queue_free()
	pegs.clear(); for q in game.st.d.stakes: var m: Node3D = preload("res://game/kit.gd").model("stake"); game.add_child(m); m.position = Vector3(q[0], game.world.height(q[0], q[1]), q[1]); pegs.append(m)
func plant() -> void:
	if game.st.d.get("building") != null: game.hud_say("Your men are still laying the last line. One at a time"); return
	if game.pages.bag("stakes") < 1: return
	var w := wp(); game.pages.put("stakes", -1); game.st.d.stakes.append([w.x, w.z]); game.sound.ui("clack0", -6.0); stakes(); var n: int = game.st.d.stakes.size(); game.hud_say("Stake %d planted. %d left" % [n, game.pages.bag("stakes")]); if n == 1: game.say("f_surv1", true)
func _tie_up() -> void:
	var H = game.st.d.get("horse"); if H == null or horse == null: return
	H.x = horse.position.x; H.z = horse.position.z; H.yaw = horse.rotation.y
func mount() -> void:
	riding = true; air = false; hs = 0.0; stick = Vector2.ZERO; pos = _loc(horse.position); hy = horse.rotation.y - base.basis.get_euler().y + PI; yaw = hy; pitch = -.15; hop = 0.0; coast = Vector2.ZERO; _up_from()
	game.sound.ui("clack2", -14.0)
func dismount() -> void:
	riding = false; horse.speed = 0.0; hs = 0.0; vel = 0.0; coast = Vector2.ZERO; _tie_up(); var side := Vector2(cos(hy), -sin(hy)); var mid := pos + Vector2(sin(hy), cos(hy)) * .85; pos = mid; for d in [-1.15, 1.15, -1.8, 1.8]:
		var q: Vector2 = mid + side * d; if not floor_at(q)[1]: pos = q; break
	gy = floor_at(pos)[0]; if me != null and is_instance_valid(me) and me.visible and me.mode == "ride": me.getting = -1; me.mount_t = 1.0; me.mount_yaw = 0.0; me.mount_side = signf(horse.to_local(wp()).x); if me.mount_side == 0.0: me.mount_side = 1.0
	if view() == 2: yaw = hy + PI / 2
	if game.st.d.get("horse") == null:
		if me != null and is_instance_valid(me): me.off()
		horse.queue_free(); horse = null; game.hud_say("A boy takes the hired horse back to the stable")
func _loc(w: Vector3) -> Vector2: var l := base.affine_inverse() * w; return Vector2(l.x, l.z)
func floor_at(p: Vector2) -> Array:      # [height, blocked, indoors, building]
	for i in range(1, FLOOR.size()): var f: Array = FLOOR[i]; if p.x > f[0] and p.x < f[2] and p.y > f[1] and p.y < f[3]: return [base.origin.y + .55, not free_at(p), p.y > 8.5, null]
	if p.x > -15.3 and p.x < 9.4 and p.y > 7.9 and p.y < 15.7: return [base.origin.y, true, false, null]      # the station itself
	if absf(p.y) < 1.75 and absf(p.x) < 400.0:
		for v in game.tr.con.veh: if absf((v.s - at().s) * at().get("f", 1) - p.x) < 6.8: return [base.origin.y, true, false, null]
	var w := wp(p); var bo: Array = game.world.inside(w, gy); if not bo.is_empty(): return [_bed(w, bo[0]), bo[1], false, null]
	var r: Array = game.world.towns.feel(w)
	if not r[1] and r[3] == null and game.world.wet(w.x, w.z): r[1] = true
	if r[3] == null: r[0] = _bed(w, r[0])
	if not r[1] and p.y > 1.7 and p.y < 9.0 and absf(p.x) < 65.0: r[1] = _met(p)
	if not r[1] and not riding: for f in tf.nodes.values() + tf.walkers: if absf(f.position.x - w.x) < .5 and absf(f.position.z - w.z) < .5: r[1] = true
	if r[1]: return r
	if horse != null and not riding:       # your own horse is no ghost either: long, narrow, and not to be walked through
		var hl: Vector3 = horse.global_transform.affine_inverse() * Vector3(w.x, horse.position.y, w.z); if absf(hl.x) < .62 and hl.z > -2.35 and hl.z < 1.25: r[1] = true; return r
	var t := Solid.hit(w.x, w.z, .26, maxf(gy, r[0])); if t == INF: r[1] = true
	elif t > r[0]: r = [t, false, r[2], r[3]]
	return r
var rail := Transform3D(); var rail_on := false; var rail_s := -1.0; var rail_t := 0.0
func _rail(dt: float) -> void:           # the piece of railway you are near: you walk on its sleepers and gravel, not in them
	rail_t -= dt; if rail_t > 0.0: return
	var tk = game.world.track; var w := wp(); var best := 1e12; var at_ := rail_s; rail_t = .2
	if rail_s >= 0.0: for k in range(-15, 16): var s := clampf(rail_s + k * 2.0, 2.0, tk.length - 2.0); var o: Vector3 = tk.frame(s).origin; var d := Vector2(o.x - w.x, o.z - w.z).length_squared(); if d < best: best = d; at_ = s
	if best > 900.0:
		rail_t = 1.0; best = 1e12; var s := 2.0
		while s < tk.length - 2.0:
			var o: Vector3 = tk.frame(s).origin; var d := Vector2(o.x - w.x, o.z - w.z).length_squared(); if d < best: best = d; at_ = s
			s += 60.0
		if best < 10000.0: rail_t = 0.0
	rail_s = at_; rail_on = best < 400.0; if rail_on: rail = tk.frame(rail_s)
func _bed(w: Vector3, h: float) -> float:
	if not rail_on: return h
	var l := rail.affine_inverse() * Vector3(w.x, rail.origin.y, w.z); var z := absf(l.z); if z > 2.3 or absf(l.x) > 14.0: return h
	var t: float = rail.origin.y + rail.basis.x.y * l.x - .20 - clampf((z - 1.25) / 1.0, 0.0, 1.0) * .5; return maxf(h, t) if h > t - 1.1 else h
func _met(p: Vector2) -> bool:           # somebody of the station in the way
	for k in folk: if p.distance_to(Vector2(folk[k].position.x, folk[k].position.z)) < .62: return true
	return false
# up to half a metre you just step up. More than that, up to your chest, you climb if you keep pushing. Off an edge the same: push, and you let yourself down.
var air := false; var vy := 0.0; var push := 0.0; var ledge := []; var climb := {}
func _try(p: Vector2, big := false) -> bool:
	var r := floor_at(p); var up: float = r[0] - gy; if r[1]: return false
	var run := p.distance_to(pos); if up > (.40 if air else (.85 if r[3] != null else maxf(.52, run * 1.3))):
		if up < 1.5 and not riding: ledge = [r[0], false]
		return false
	if up < -(maxf(.62, run * 1.5 + .25) if riding else .62) and not air:
		if not riding and up > -4.0: ledge = [r[0], true]
		return false
	if big: for a in [Vector2(.5, 0), Vector2(-.5, 0), Vector2(0, .5), Vector2(0, -.5)]: if floor_at(p + a)[1]: return false
	under = r; return true
func jump() -> void:
	if air or riding or not climb.is_empty() or with != "" or hop > 0.0 or busy(): return
	hop = .10
func _walk(d: Vector2, dt: float) -> bool:
	ledge = []; if _try(pos + d): pos += d; push = 0.0; return true
	var L := ledge; var n := d.normalized(); var slid := false
	if _try(pos + Vector2(d.x, 0)): pos.x += d.x; slid = absf(n.x) > .6
	elif _try(pos + Vector2(0, d.y)): pos.y += d.y; slid = absf(n.y) > .6
	elif L.is_empty() and floor_at(pos)[1]: pos = pos.lerp(_nearest(pos), .3); return true
	else: vel = 0.0
	push = push + dt if not L.is_empty() and not slid and not air else 0.0
	if push > .22:
		push = 0.0
		if L[1]: pos += n * .30; air = true; vy = 0.0
		else:
			for q in [.7, .5, .35]:
				var r := floor_at(pos + n * q); if not r[1] and absf(r[0] - L[0]) < .2: climb = {t = 0.0, a = pos, b = pos + n * q, y = gy, h = r[0], n = n, s = clampf(.42 + .46 * (r[0] - gy), .5, 1.05), e = _edge(pos, n, q, r[0])}; game.sound.foot("wood"); break
	return slid
func _climb(dt: float) -> void:
	var c := climb; c.t += dt / float(c.get("s", .62)); var t: float = minf(1.0, c.t); gy = lerpf(c.y, c.h, smoothstep(.10, .80, t)); pos = c.a.lerp(c.b, smoothstep(.38, 1.0, t))
	if t >= 1.0: climb = {}; gy = c.h; under = floor_at(pos); coast = Vector2.ZERO; game.sound.foot("stone")
func _fall(dt: float) -> void:           # gravity
	var h: float = floor_at(pos)[0]
	if air:
		vy -= 9.8 * dt; gy += vy * dt
		if gy <= h and vy <= 0.0: gy = h; air = false; game.sound.foot("wood" if on_wood() else "stone")
	elif h < gy - .5 and h > gy - 6.0: air = true; vy = 0.0
	else: gy = lerpf(gy, h, minf(1.0, dt * 11.0))
func _ride(dt: float) -> void:
	var run := clampf(-stick.y, -.35, 1.0); var want: float = (run * 2.0 if run < .45 else lerpf(2.0, 10.5 * (1.0 + .015 * (game.needs.lv("ride") - 1)), (run - .45) / .55)) if absf(run) > .08 else 0.0; hs = move_toward(hs, want, dt * (3.2 if want > hs else 6.0)); var tw := -stick.x * (1.5 if absf(hs) < 2.6 else 1.0) * (1.0 if absf(hs) > .15 or absf(stick.x) > .35 else 0.0)
	hy += tw * dt; yaw += tw * dt; horse.turn = tw; var fw := Vector2(-sin(hy), -cos(hy)); var drop: float = gy - floor_at(pos + fw * 2.4)[0] if absf(hs) > .3 else 0.0       # downhill he shortens his step, uphill he works harder
	slope = lerpf(slope, clampf(drop / 2.4, -1.0, 1.0), minf(1.0, dt * 5.0)); var top: float = 10.5 * (1.0 + .015 * (game.needs.lv("ride") - 1)); var most: float = lerpf(top, 1.5, smoothstep(.16, .70, slope)) if slope > 0.0 else lerpf(top, 2.4, smoothstep(.18, .75, -slope)); if hs > most: hs = move_toward(hs, most, dt * 9.0)
	var d := fw * hs * dt
	if absf(hs) > .02:
		if _try(pos + d + d.normalized() * 1.1, true) and _try(pos + d): pos += d
		else:      # something in the way: he goes round it by himself if there is room, like any horse
			var way := 0.0
			for a in [.4, -.4, .8, -.8, 1.25, -1.25]:
				var e := fw.rotated(a) * signf(hs); if _try(pos + e * 1.3, true) and _try(pos + e * .3): way = a; break
			if way != 0.0: hy -= way * minf(1.0, dt * 5.0); yaw -= way * minf(1.0, dt * 5.0); hs = move_toward(hs, signf(hs) * 2.2, dt * 14.0); var e2 := fw.rotated(way) * hs * dt; if _try(pos + e2): pos += e2
			else: hs = 0.0
	gy = lerpf(gy, floor_at(pos)[0], minf(1.0, dt * 9.0)); rode += absf(hs) * dt; if rode > 200.0: rode = 0.0; game.needs.learn("ride", .30)
	horse.speed = hs; horse.position = wp(); horse.position.y = gy; horse.rotation.y = base.basis.get_euler().y + hy + PI
func cab_point() -> Vector2:     # where the cab steps are, along the platform
	var p: Vector3 = base.affine_inverse() * (game.tr.loco_tf() * Vector3(-4.4, 0, 0)); return Vector2(clampf(p.x, -62.0, 62.0), 2.3)
func _people() -> void:
	hold = Node3D.new(); game.add_child(hold); hold.global_transform = base * Transform3D(Basis(), Vector3(0, .55, 0)); var h: float = game.world.hour
	for k in PEOPLE:
		if k in ["lady", "gent"] and (h < 6.5 or h > 21.0): continue
		var f: Folk = Folk.make(k, {"clerk": "idle2", "lady": "idle2"}.get(k, "idle")); hold.add_child(f); f.position = Vector3(PEOPLE[k].at.x, 0, PEOPLE[k].at.y); f.rotation.y = PEOPLE[k].rot; f.set_amb(.22 if PEOPLE[k].get("inside", false) else 1.0); f.pose = PEOPLE[k].get("pose", "side"); folk[k] = f
	for q in [Vector3(-6, 2.6, 11.3), Vector3(-12.4, 2.6, 11.6), Vector3(.3, 2.6, 11.2)]:
		var l := OmniLight3D.new(); l.light_color = Color(1, .76, .48); l.omni_range = 6.5; l.omni_attenuation = 1.2; l.shadow_enabled = false; hold.add_child(l); l.position = q; lamp.append(l)
	for q in [Vector3(28, 3.0, 3.8), Vector3(16, 3.0, 3.8), Vector3(-4, 2.7, 5.6)]:      # platform lamps, only at night
		var l := OmniLight3D.new(); l.light_color = Color(1, .72, .42); l.omni_range = 10.0; l.omni_attenuation = 1.3; l.light_energy = 0.0; hold.add_child(l); l.position = q; street.append(l)
func _place_mech() -> void:
	if not folk.has("mech"): return
	var c := cab_point(); var x := clampf(c.x + 5.0, -60.0, 60.0); folk.mech.position = Vector3(x, 0, 3.3); folk.mech.rotation.y = PI
func who(id: String) -> Folk: return folk.get(id)
func _say(f: Folk) -> void:       # the words, so the lips can follow them
	var id: String = game.saying; f.words = game.speech.L.get(id.substr(1), "") if id.begins_with("~") else String(game.lines.get(id, "")); f.at_word = game.voice.get_playback_position() / maxf(.1, game.voice.stream.get_length()) if game.voice.stream else 0.0
func label(id: String) -> String: return PEOPLE[id].name
func free_at(p: Vector2) -> bool:
	var ok := false
	for f in FLOOR: if p.x > f[0] and p.x < f[2] and p.y > f[1] and p.y < f[3]: ok = true; break
	if not ok or Solid.clutter(p) or _met(p): return false
	for b in ROOMS: if p.x > b[0] and p.x < b[2] and p.y > b[1] and p.y < b[3]: return false
	return true
func update(dt: float) -> void:
	if not on: return
	game.home.tick(dt)
	var me := wp(); me.y = gy; tf.update(dt, me); var n: float = game.world.night; var inside: bool = indoors()
	for l in lamp: l.light_energy = lerpf(.25, 1.3, n)
	for l in street: l.light_energy = 1.9 * n; l.visible = n > .05
	_up_again()
	if with == "" and not game.modal and not busy():
		var lk: Vector2 = pad.look; pad.look = Vector2.ZERO; yaw -= lk.x * .0040; pitch = clampf(pitch - lk.y * .0036, -1.0, .9)
		_rail(dt)
		if riding: _ride(dt)
		else:
			var want := stick.length() * (4.6 if stick.length() > .92 and not inside else 2.3); if inside or stick.length() <= .92: want = minf(want, 2.05)
			want *= game.needs.pace()
			vel = move_toward(vel, want, dt * (8.0 if want > vel else 13.0))
			if hop > 0.0:       # he bends his knees first
				hop -= dt; if hop <= 0.0: hop = 0.0; air = true; vy = 3.7; game.sound.foot("grass")
			if stick.length() > .05 or vel > .08 and coast != Vector2.ZERO:
				var go_ := Vector2(stick.x, stick.y).normalized().rotated(-yaw) if stick.length() > .05 else coast; var d := go_ * vel * dt; coast = go_
				if climb.is_empty(): _walk(d, dt)
				step += vel * dt; walked += vel * dt; if walked > 250.0: walked = 0.0; game.needs.learn("strong", .12)
				if step > .78 and not air and climb.is_empty(): step = 0.0; game.sound.foot("wood" if inside or on_wood() else ("stone" if absf(pos.x) < 65.0 and pos.y > 2.2 and pos.y < 8.3 else "grass"))
				if stick.length() <= .05: push = 0.0
			else: push = 0.0; coast = Vector2.ZERO
			if climb.is_empty(): _fall(dt)
			else: _climb(dt)
	else:
		pad.look = Vector2.ZERO; stick = Vector2.ZERO; coast = Vector2.ZERO; vel = 0.0; if with != "": _nearer(dt)
		if air and climb.is_empty() and not riding: _fall(dt)
	_dress(dt, inside)
	# somebody pacing while he waits
	if folk.has("gent") and folk.gent.walk_to.is_empty():
		gent_t -= dt
		if gent_t < 0.0: gent_t = randf_range(5.0, 12.0); var x: float = 17.0 if folk.gent.position.x < 15.5 else 13.0; folk.gent.go([Vector3(x, 0, 6.5 + randf() * .4), Vector3(x + .05, 0, 6.2)])
	var eye := Vector3(wp().x, gy + 1.62, wp().z); var saying: String = game.saying; var sp: String = WHO.get(saying.get_slice("_", 0), "amos") if saying != "" and not saying.begins_with("~") else ""
	for k in folk:
		var f: Folk = folk[k]; var d := Vector2(f.position.x, f.position.z).distance_to(pos); f.visible = d < 45.0 and (inside or not PEOPLE[k].get("inside", false) or d < 16.0)
		f.look_at_pt = (cam_t.origin if view() == 2 else eye) if with == k else (eye if d < 5.5 else null); var tk: bool = sp == k and (with == k or k == "amos") and game.voice.playing; f.talking = tk; if tk: _say(f)
		if f.walk_to.is_empty(): f.play(("talk" if k in ["master", "mech", "amos"] else "talk2") if tk else ("idle2" if with == k else {"clerk": "idle2", "lady": "idle2"}.get(k, "idle")), .6)
		if with == k and not PEOPLE[k].get("inside", false) and k != "": var to := pos - Vector2(f.position.x, f.position.z); f.rotation.y = lerp_angle(f.rotation.y, atan2(to.x, to.y), minf(1.0, dt * 3.0))
	for id in tf.nodes:
		var f: Folk = tf.nodes[id]; var d: float = f.position.distance_to(eye - Vector3(0, 1.6, 0)); f.look_at_pt = (cam_t.origin if view() == 2 else eye) if with == id else (eye if d < (5.0 if f.mate == null else 2.2) else (f.mate.position + Vector3(0, f.mate.h - (.52 if f.mate.sit else .12), 0) if f.mate != null and is_instance_valid(f.mate) else null)); f.talking = with == id and game.speaker == id and game.voice.playing; if f.talking: _say(f)
		f.visible = not f.get_meta("in") or d < 26.0
		if with == id: f.walk_to.clear(); var to: Vector3 = eye - f.position; f.rotation.y = lerp_angle(f.rotation.y, atan2(to.x, to.z), minf(1.0, dt * 3.0)) if not f.sit else f.rotation.y; f.play("talk2" if f.talking else "idle2", .6)
	if under.size() and under[3] != null and under[2]: RenderingServer.global_shader_parameter_set("g_roomd", under[3].t.basis.z.normalized())
	elif room_of(pos) > 0: RenderingServer.global_shader_parameter_set("g_roomd", -base.basis.z.normalized())
	var ppl := [Vector3(wp().x, gy, wp().z)]; for f in tf.nodes.values() + tf.walkers: if f.visible and not f.sit: ppl.append(f.position)
	game.world.towns.doors(minf(dt, .05), ppl); var was := act_id; _near(); if act_id != was and tf.nodes.has(act_id) and game.st.life.D.p.has(act_id): game.speech.warm(game.st.life.D.p[act_id])
func on_wood() -> bool: return under.size() > 3 and under[3] != null
func indoors() -> bool: return room_of(pos) > 0 or (under.size() > 3 and under[2])
func who_is(id: String): return folk.get(id) if folk.has(id) else tf.nodes.get(id)
func room_of(p: Vector2) -> int:      # 0 outside, 1 booking hall, 2 office, 3 bank
	if p.y < 8.5 or p.y > 15.6 or absf(p.x) > 16.0: return 0
	return 2 if p.x < -9.9 else (3 if p.x > -2.1 else 1)
func same_room(k: String) -> bool: return room_of(Vector2(folk[k].position.x, folk[k].position.z)) == room_of(pos)
func _nearest(p: Vector2) -> Vector2:        # if you ever end up inside something, the closest place to stand
	for i in range(1, 14): for a in 12: var q := p + Vector2.from_angle(a * TAU / 12.0) * i * .3; var r := floor_at(q); if not r[1] and absf(r[0] - gy) < 1.4: return q
	return p
func _near() -> void:
	act = ""; act_id = ""; if with != "" or busy(): return
	var fw := Vector2(-sin(yaw), -cos(yaw)); var bd := 2.9; var f2 := facing()      # what you look at, or what he stands before
	for k in folk:
		if PEOPLE[k].name == "" or not same_room(k): continue
		var v := Vector2(folk[k].position.x, folk[k].position.z) - pos; var d := v.length(); if d < bd and maxf(fw.dot(v / maxf(d, .01)), f2.dot(v / maxf(d, .01))) > .45: bd = d; act = "Talk to %s" % PEOPLE[k].name; act_id = k
	for id in tf.nodes:
		var f: Folk = tf.nodes[id]; var v := _loc(f.position) - pos; var d := v.length(); var P = game.st.life.D.p.get(id)
		if P != null and not riding and d < bd and absf(f.position.y - gy) < 1.2 and maxf(fw.dot(v / maxf(d, .01)), f2.dot(v / maxf(d, .01))) > .5: bd = d; act = "Talk to %s" % (P.f if P.met else ("her" if P.s == "f" else "him")); act_id = id
	if under.size() > 3 and under[3] != null and under[2] and under[3].m == "hotel" and at_desk(under[3]): act = "Ask at the desk" if game.world.hour > 5.7 and game.world.hour < 23.6 else "Ring the bell"; act_id = "in_hotel"
	if under.size() > 3 and under[3] != null and under[2] and under[3].m == "cottage":
		var e: Vector3 = under[3].t.basis.inverse() * (base.basis * Vector3(-sin(yaw), 0, -cos(yaw))); var s: Array = game.home.near(under[3].t.affine_inverse() * wp(), Vector2(e.x, e.z).normalized()); if s.size(): act = s[0]; act_id = s[1]
		return
	var c := cab_point(); if act == "" and pos.distance_to(c) < 2.4 and game.st.d.job != null and not riding: act = "Climb aboard"; act_id = "cab"
	if riding:
		if absf(hs) < .6: act = "Get off"; act_id = "horse"
	elif act == "" and horse and _loc(horse.position).distance_to(pos) < 2.6: act = "Ride"; act_id = "horse"
	if act == "" and not riding and not game.world.towns.live.is_empty():
		var q = under[3] if under.size() > 3 else null; var w := wp(); game.world.towns.in_q = q if q != null and under[2] else null
		if q != null and under[2] and game.world.towns.shut(q): act = "Closed until seven"; act_id = "shut"
		elif q != null and under[2]:
			act = {"warehouse": "Ask at the warehouse", "saloon": "Order at the bar", "store": "See what's in the shop", "stable": "Look at the horses", "shed": "Your father's engine" if here() == "millbrook" else "Order an engine"}.get(q.m, ""); act_id = "in_" + q.m if act != "" else ""
		elif q == null or not under[2]:
			var id := here()
			if id != "": for k in game.world.towns.town(id).b:
				if absf(k.t.origin.x - w.x) > k.r + 6.0 or absf(k.t.origin.z - w.z) > k.r + 6.0 or not DOOR.has(k.m) or (k.m == "store" and not game.world.towns.shut(k)): continue
				if Labour.ASK.has(k.m): var a: Vector3 = k.t.affine_inverse() * w; if Labour.ASK[k.m].any(func(z): return a.x > z[0] and a.x < z[2] and a.z > z[1] and a.z < z[3]): act = DOOR[k.m]; act_id = "at_" + k.m; door = k; break
				if Labour.ASK.has(k.m): continue
				var B: Array = game.world.towns.B[k.m]; var l: Vector3 = k.t.affine_inverse() * w; if absf(l.x) < 1.7 and l.z > B[1] and l.z < B[1] + B[3] + 1.9: act = DOOR[k.m]; act_id = "at_" + k.m; door = k; break
	if act == "" and not riding and vel < .3 and shore(wp()): act = "Fish here"; act_id = "fish"
func at_desk(q: Dictionary) -> bool:   # before the desk of the hotel, and looking at it
	var l: Vector3 = q.t.affine_inverse() * wp(); var d := Vector2(clampf(l.x, .1, 2.2) - l.x, -.9 - l.z); var fw: Vector3 = q.t.basis.inverse() * (base.basis * Vector3(-sin(yaw), 0, -cos(yaw))); var f2 := facing(); var fb: Vector3 = q.t.basis.inverse() * (base.basis * Vector3(f2.x, 0, f2.y)); return l.z > -.6 and d.length() < 2.0 and maxf(Vector2(fw.x, fw.z).dot(d.normalized()), Vector2(fb.x, fb.z).dot(d.normalized())) > .5
var shore_at := Vector3.INF
var shore_is := false
func shore(w: Vector3) -> bool:        # is there water a step or two ahead
	if w.distance_to(shore_at) < 1.5: return shore_is
	shore_at = w; shore_is = false; for a in 8: var p := w + Vector3(cos(a * PI / 4), 0, sin(a * PI / 4)) * 5.0; if game.world.wet(p.x, p.z): shore_is = true
	return shore_is
var door: Dictionary = {}
const DOOR := {"store": "Closed until seven", "house0": "Knock on the door", "house1": "Knock on the door", "house2": "Knock on the door", "house3": "Knock on the door", "farm": "Knock on the door", "smithy": "Ask the smith", "church": "Go into the church", "sawmill": "Ask at the sawmill", "mine": "Ask at the mine", "warehouse": "Ask at the warehouse", "elevator": "Ask at the elevator"}
func do_act() -> void:
	if act_id == "": return
	if act_id == "shut" or act_id == "at_store": game.hud_say("The shop is open from seven until eight in the evening"); return
	if act_id == "cab":
		if game.st.d.job != null: board()
		else: game.hud_say("No load yet. Ask Ada Finch inside")
		return
	if act_id == "fish": stick = Vector2.ZERO; pad.stick_id = -1; game.pages.fish(); return
	if act_id == "horse":
		if riding: dismount()
		else: mount()
		return
	if act_id.begins_with("home_"): stick = Vector2.ZERO; pad.stick_id = -1; game.home.use(act_id.substr(5)); return
	if act_id.begins_with("in_") or act_id.begins_with("at_"): stick = Vector2.ZERO; pad.stick_id = -1; game.pages.place(act_id.substr(3)); return
	if tf.nodes.has(act_id): var w_: Folk = tf.nodes[act_id]; w_.set_meta("way", w_.walk_to.duplicate()); w_.set_meta("yaw", w_.rotation.y); with = act_id; ease = 0.0; pad.stick_id = -1; stick = Vector2.ZERO; game.pages.meet(act_id); return
	talk(act_id)
func board() -> void: game.sound.ui("clack2", -8.0); game.board()
func talk(id: String) -> void:
	with = id; ease = 0.0; pad.stick_id = -1; stick = Vector2.ZERO; game.greet(id); game.ui.solo = id; game.ui.office(PEOPLE[id].tab)
func leave() -> void:
	if tf.nodes.has(with): game.pages.bye(with); tf.carry_on(tf.nodes[with])
	with = ""; ease = 0.0; game.ui.solo = ""; game.ui.close(); if game.saying != "" and WHO.has(game.saying.get_slice("_", 0)): game.hush()
func camera(cam: Camera3D, dt: float) -> void:
	var tm := Time.get_ticks_msec() * .001; var w := wp(); var by := base.basis.get_euler().y; var fov := 64.0; var snap := cam_t == Transform3D(); var vw := view(); shown = vw != 2
	var t := Transform3D(Basis(Vector3.UP, by + yaw) * Basis(Vector3.RIGHT, pitch), Vector3(w.x, gy + 1.64 + sin(step / .78 * PI) * .022 * clampf(vel / 2.0, 0, 1) + sin(tm * 1.1) * .003, w.z))
	if riding: t.origin = horse.global_transform * Vector3(0, 2.46 + horse.bob * 1.1, -1.02); fov = 68.0
	if vw != 2: t = _behind(t, dt, snap); fov = 62.0 if not riding else 66.0
	if busy() and me.do_at != null and (vw != 2 or game.modal): var bt = _at_ease(); if bt != null: t = bt; fov = 40.0; shown = true
	var f = who_is(with) if with != "" else null
	if f != null:       # sit the face in the free left third, beside the papers
		var fp: Vector3 = f.global_position; var away := w - fp; away.y = 0; var ds := clampf(away.length(), 1.75, 2.1); away = away.normalized() if away.length() > .05 else f.global_basis.z; var two = _both(f, w) if vw != 2 else null; shown = two != null
		if folk.has(with) and PEOPLE[with].get("inside", false): var a2 := base.basis.inverse() * away; away = base.basis * Vector3(clampf(a2.x, -.35, .35), 0, -1.0).normalized(); ds = 2.05
		var hh: float = f.h * f.scale.y - (.40 if f.sit else 0.0); var cp := fp + away * ds; var face := Vector3(fp.x, fp.y + hh - .20, fp.z); var c3 := Vector3(cp.x, fp.y + hh - .10, cp.z); fov = 36.0
		var asp := get_viewport().get_visible_rect().size.aspect(); var off := atan(tan(deg_to_rad(fov * .5)) * asp * .64); var b := Transform3D(Basis(), c3).looking_at(face, Vector3.UP); b.basis = Basis(Vector3.UP, -off) * b.basis; t = b if two == null else two
	ease = minf(1.0, ease + dt * 1.7); var e := ease * ease * (3.0 - 2.0 * ease)
	if ease < 1.0 and cam_t != Transform3D(): cam_t = cam_t.interpolate_with(t, clampf(e * .35 + dt * 3.0, 0, 1)); cam.fov = lerpf(cam.fov, fov, clampf(dt * 5.0, 0, 1))
	else: cam_t = t; cam.fov = lerpf(cam.fov, fov, clampf(dt * 8.0, 0, 1))
	cam.global_transform = cam_t; cam.far = 320.0 if indoors() else 26000.0
	if me != null and is_instance_valid(me) and shown:       # never look through his head
		var hd: Vector3 = me.global_position + Vector3(0, me.h * .80 * me.global_basis.y.normalized().y, 0); if Vector2(hd.x - cam_t.origin.x, hd.z - cam_t.origin.z).length() < .42 and cam_t.origin.y < me.global_position.y + me.h + .35 and cam_t.origin.y > me.global_position.y - .1 and me.doing != "sleep": shown = false
	if me != null and is_instance_valid(me): me.visible = shown
# ---------- your own body, and the camera that follows it
var me = null; var me_n := ""; var shown := true; var hop := 0.0; var coast := Vector2.ZERO; var dist := 2.7; var eye_y := 0.0; var eye_p := Vector3.ZERO; var was_air := false; var from := Vector3.ZERO
func view() -> int: return clampi(int(game.st.d.get("fview", 0)), 0, 2)         # 0 behind, 1 close over the shoulder, 2 through his own eyes
func next_view() -> void: game.st.d.fview = (view() + 1) % 3; ease = .35; game.hud_say(["Behind", "Over the shoulder", "Through your own eyes"][view()])
func busy() -> bool: return me != null and is_instance_valid(me) and (me.doing != "" or (me.getting < 0 and not riding))
func facing() -> Vector2:
	if me == null or not is_instance_valid(me) or view() == 2: return Vector2(-sin(yaw), -cos(yaw))
	var a: float = me.global_rotation.y - base.basis.get_euler().y; return Vector2(sin(a), cos(a))
func _body() -> void:
	var n: String = String(game.st.d.me.get("model", "hero")); if me != null and is_instance_valid(me) and me_n == n: return
	if me != null and is_instance_valid(me): me.cut(); me.queue_free()
	me = Myself.of(n); me_n = n; game.add_child(me); Myself.me = me; game.me_body = me; me.walks = on; me.ground = _floor_w; me.visible = false; me.position = Vector3(wp().x, gy, wp().z); me.rotation.y = base.basis.get_euler().y + yaw + PI
func _floor_w(p: Vector3) -> float: return floor_at(_loc(p))[0]
func _up_again() -> void: if me != null and is_instance_valid(me) and me.doing != "" and me.soft and not game.modal: me.cut(); cam_t = Transform3D()      # the meal is over when you get up
func _up_from() -> void:          # he was standing beside the horse
	_body(); if not me.visible or me.mode != "foot": me.getting = 0; return
	from = me.global_position; var l: Vector3 = horse.to_local(from); me.mount_side = 1.0 if l.x >= 0.0 else -1.0; me.mount_yaw = wrapf(me.global_rotation.y - horse.global_rotation.y, -PI, PI); me.mount_t = 0.0; me.getting = 1
func _edge(p: Vector2, n: Vector2, q: float, h: float) -> Vector3:
	for i in 12: var d := q * (i + 1) / 12.0; if absf(float(floor_at(p + n * d)[0]) - h) < .15: var w := wp(p + n * (d - .03)); return Vector3(w.x, h, w.z)
	var w2 := wp(p + n * q * .6); return Vector3(w2.x, h, w2.z)
func _nearer(dt: float) -> void:  # a step or two closer to whoever he talks to
	var f = who_is(with); if f == null or riding or me == null or not climb.is_empty(): return
	var to := _loc(f.global_position) - pos; var far_ := 1.30; if to.length() < far_ + .06: return
	var d := to.normalized() * minf(1.25 * dt, to.length() - far_); var r := floor_at(pos + d + to.normalized() * .12); if not r[1] and absf(r[0] - gy) < .3 and not floor_at(pos + d)[1]: pos += d; gy = lerpf(gy, floor_at(pos)[0], minf(1.0, dt * 11.0))
func _dress(dt: float, inside: bool) -> void:
	_body(); if me == null: return
	var cv = game.world.get("cave"); var deep: float = clampf(float(cv), 0.0, 1.0) if cv != null else 0.0; me.shade(.24 if inside else lerpf(1.0, .12, deep), 1.0 if inside else 0.0, deep > .6 and not inside)
	if horse != null and horse.mesh: horse.mesh.set_instance_shader_parameter("amb", lerpf(1.0, .12, deep)); horse.mesh.layers = 2 if deep > .6 else 1
	if riding:
		if me.doing != "": me.cut()
		me.ride(dt, horse, from); return
	if me.getting < 0:
		var at_ := Vector3(wp().x, gy, wp().z); if horse != null and me.mount_t > 0.02 and me.visible and horse.global_position.distance_to(at_) < 4.0: me.ride(dt, horse, at_); return
		me.off(); me.global_position = at_
	if me.mode == "ride" or me.mode == "cab": me.off()
	var w := wp(); if me.doing != "": me.tick(dt); return
	me.position = Vector3(w.x, gy, w.z); var by := base.basis.get_euler().y; var want: float = me.rotation.y; var rate := 9.0; var face_cam := view() == 1 and vel < 2.3 and (stick.y > .25 or absf(stick.x) > .8)
	if with != "":
		var f = who_is(with); if f != null: var to: Vector3 = f.global_position - me.position; want = atan2(to.x, to.z); rate = 6.0; me.look_at_pt = f.global_position + Vector3(0, f.h * f.scale.y - (.52 if f.sit else .12), 0); me.gest = not game.voice.playing and fmod(me.clock, 9.0) < 3.4
	else: me.look_at_pt = null; me.gest = false
	if with == "":
		if not climb.is_empty(): want = by + atan2(climb.n.x, climb.n.y) if climb.has("n") else want; rate = 14.0
		elif view() == 2: want = by + yaw + PI; rate = 30.0
		elif face_cam: want = by + yaw + PI
		elif vel > .15 and coast != Vector2.ZERO: want = by + atan2(coast.x, coast.y)
	me.rotation.y = me.rotation.y + angle_difference(me.rotation.y, want) * (1.0 - exp(-dt * rate)); me.crouch = move_toward(me.crouch, 1.0 if hop > 0.0 else 0.0, dt * 11.0)
	if air and not me.air: me.air = true; me.air_t = 0.0
	me.vy = vy if air else me.vy
	if not air and me.air: me.land()
	if not climb.is_empty() and climb.has("e"): me.climb = {t = climb.t, h = climb.h, edge = climb.e, n = (base.basis * Vector3(climb.n.x, 0, climb.n.y)).normalized(), y0 = climb.y}
	elif not me.climb.is_empty(): me.climb = {}; me.vy = 0.0; me.land()
	me.tick(dt)
func _behind(eyes: Transform3D, dt: float, snap: bool) -> Transform3D:
	var close := view() == 1; var room := indoors(); var w := wp(); var p := Vector3(w.x, gy, w.z); var hh: float = me.h if me != null and is_instance_valid(me) else 1.75
	if riding: p = horse.global_position + horse.global_basis.z * -.9 + Vector3(0, 1.0, 0)
	if snap or eye_p.distance_to(p) > 3.0: eye_p = p; dist = 99.0
	eye_p = Vector3(p.x, lerpf(eye_p.y, p.y, 1.0 - exp(-dt * 9.0)), p.z); var pit := clampf(pitch, -1.0, .62); var b := Basis(Vector3.UP, base.basis.get_euler().y + yaw) * Basis(Vector3.RIGHT, pit - (.13 if not close else .04)); var head := eye_p + Vector3(0, hh - (.16 if close else .10), 0)
	var side := (.40 if close else .30) if not riding else (.5 if close else 0.0); var back := (1.15 if close else 3.0) if not riding else (2.9 if close else 5.0); if room: back = minf(back, 2.1)
	_cam_near(head); var s := 0.0
	for i in 2:      # out to the side first, as far as the wall allows
		var q := side * (i + 1) / 2.0; if not _clear(head + b.x * (q + .14)): break
		s = q
	var o := head + b.x * s; var far_ := back; var n := int(ceil(back / .25))
	for i in n: if not _clear(o + b.z * (back * (i + 1) / n + .16)): far_ = maxf(0.0, back * i / n - .04); break
	var near_ := far_; for i in 5: if near_ > .8 and not _thin(o + b.z * near_): near_ -= .30
	dist = near_ if snap or dist > 50.0 else minf(far_, lerpf(dist, near_, 1.0 - exp(-dt * (10.0 if near_ < dist else 3.2)))); var t := Transform3D(b, o + b.z * dist)
	if dist < .45: t = Transform3D(eyes.basis, eyes.origin.lerp(t.origin, dist / .45 * .5))
	return t
var nb := []; var nb_t := Vector3.INF
func _cam_near(p: Vector3) -> void:      # the buildings round about, looked up again every few metres
	if nb_t.distance_to(p) < 3.0: return
	nb_t = p; nb = []; var T = game.world.towns; for id in T.live:
		for q in T.town(id).get("b", []): if absf(q.t.origin.x - p.x) < q.r + 10.0 and absf(q.t.origin.z - p.z) < q.r + 10.0 and T.stands(id, q): nb.append([q, T.B[q.m], T.ROOM.get(q.m), Labour.FLOOR.has(q.m)])
const HALL := [[], [-9.4, 9.2, -2.6, 15.2], [-14.3, 9.2, -10.3, 15.2], [-1.65, 9.2, 8.9, 15.2]]      # the rooms of the station: booking hall, office, bank
func _clear(p: Vector3) -> bool:        # may the camera be here
	if game.world.has_method("inside"):
		var c: Array = game.world.inside(p, gy); if c.size() > 1: return not c[1] and p.y > c[0] + .2 and p.y < c[0] + 3.7 and not floor_at(_loc(p))[1]
	var l: Vector3 = base.affine_inverse() * p
	if l.x > -15.5 and l.x < 9.6 and l.z > 7.75 and l.z < 15.9 and l.y < 6.0:
		var rm := room_of(pos); if rm == 0: return false
		var R: Array = HALL[rm]; return l.x > R[0] + .1 and l.x < R[2] - .1 and l.z > R[1] - .05 and l.z < R[3] and l.y < 3.3
	if p.y < game.world.height(p.x, p.z) + .22: return false
	if absf(l.x) < 72.0 and l.z > 1.6 and l.z < 9.1 and l.y < Solid.plat(l) + .2: return false
	if l.x > -26.0 and l.x < 14.0 and l.z > 1.9 and l.z < 8.4 and l.y > 3.25 and l.y < 6.0 and gy < base.origin.y + 2.5: return false      # the roof over the platform
	if absf(l.z) < 2.0 and l.y < 4.9 and absf(l.x) < 400.0: for v in game.tr.con.veh: if absf((v.s - at().s) * at().get("f", 1) - l.x) < 6.9: return false
	var mine = under[3] if under.size() > 3 and under[2] else null
	for e in nb:
		var q: Dictionary = e[0]; var d: Array = e[1]; var a: Vector3 = q.t.affine_inverse() * p; if absf(a.x) > d[0] + .35 or a.z < -d[1] - .35 or a.z > d[1] + d[3] + .5: continue
		if mine != null and mine == q:
			if e[2] == null: continue
			var R: Array = e[2].r; if a.y > d[2] + 2.9: return false
			if a.z > R[3] - .15: if a.x > e[2].door[0] + .1 and a.x < e[2].door[1] - .1 and a.y < d[2] + 2.1: continue
			if e[2].has("back") and a.z < R[1] + .15 and absf(a.x) < 1.8: continue
			if a.x < R[0] + .12 or a.x > R[2] - .12 or a.z < R[1] + .12 or a.z > R[3] - .12: return false
			continue
		if e[3]: if a.y > 3.1 and a.y < 7.0: return false
		elif a.z > d[1] + .25: if a.y > d[2] + 2.45 and a.y < d[2] + 3.9: return false
		elif a.y < 6.5 and q.m != "windpump": return false
	for e in Solid.C.get(Vector2i(int(floorf(p.x / 8.0)), int(floorf(p.z / 8.0))), []):
		if not e[8] or p.y > e[7] + .1 or p.y < e[6] - .1 or e[4] < .32 and e[5] < .32: continue
		var dx: float = p.x - e[0]; var dz: float = p.z - e[1]; if absf(dx * e[2] + dz * e[3]) < e[4] + .12 and absf(-dx * e[3] + dz * e[2]) < e[5] + .12: return false
	return true
func _thin(p: Vector3) -> bool:         # posts, trees, people: the camera may look past them, but not stand in them
	for e in Solid.C.get(Vector2i(int(floorf(p.x / 8.0)), int(floorf(p.z / 8.0))), []):
		if e[8] and e[4] < .32 and e[5] < .32 and p.y < e[7] + .1 and absf(p.x - e[0]) < .45 and absf(p.z - e[1]) < .45: return false
	var l := _loc(p); if absf(l.x) < 65.0 and l.y > 2.0 and l.y < 8.9 and p.y < base.origin.y + 3.4: for i in 9: if l.distance_to(Vector2(-22.0 + i * 4.0, 4.15)) < .36: return false
	if Solid.trunk(p.x, p.z, .30): return false
	if horse != null and not riding: var hl: Vector3 = horse.to_local(p); if absf(hl.x) < .55 and hl.z > -2.3 and hl.z < .9 and hl.y < 2.0: return false
	for f in tf.nodes.values() + tf.walkers + folk.values(): if f.visible and String(with) == "": var g: Vector3 = f.global_position; if absf(g.x - p.x) < .42 and absf(g.z - p.z) < .42 and p.y < g.y + f.h + .15: return false
	return true
func _pull(a: Vector3, b: Vector3) -> float:      # how much of the way from a to b is free
	var n := maxi(4, int(a.distance_to(b) / .2)); _cam_near(a); for i in n: if not _clear(a.lerp(b, float(i + 1) / n)): return float(i) / n
	return 1.0 if _thin(b) else .8
func _left(c: Vector3, at_: Vector3, fov: float, k := .62) -> Transform3D:      # look so that this point lies in the free left part of the picture
	var asp := get_viewport().get_visible_rect().size.aspect(); var b := Transform3D(Basis(), c).looking_at(at_, Vector3.UP); b.basis = Basis(Vector3.UP, -atan(tan(deg_to_rad(fov * .5)) * asp * k)) * b.basis; return b
func _both(f, w: Vector3):        # the two of them beside the papers, seen past his shoulder. null when there is no room for it
	var a := Vector3(w.x, gy, w.z); var b: Vector3 = f.global_position; var u := b - a; u.y = 0.0; var d := u.length(); if d < .5 or d > 2.6: return null
	u /= d; var r := u.cross(Vector3.UP); var hh: float = (me.h + f.h * f.scale.y) * .5 - (.20 if f.sit else 0.0); var m := a.lerp(b, .58) + Vector3(0, hh - .30, 0)
	var out = null
	var wide := maxf(1.0, d / 1.45)
	for e in [[.62, 2.55], [.45, 2.3], [.85, 2.6], [.35, 2.1]]:
		var c: Vector3 = m - u * cos(e[0]) * e[1] * wide + r * sin(e[0]) * e[1] + Vector3(0, .16, 0); if out == null and _pull(m + Vector3(0, .3, 0), c) >= .99: out = _left(c, m, 36.0, .60)
	return out
func _at_ease():                  # he sits at a table, or lies in his bed
	var T: Transform3D = me.do_at; var c0 := T.origin + Vector3(0, .95 if me.doing != "sleep" else .15, 0); var best = null; var bk := .55
	for a in [.6, -.6, 1.1, -1.1, 2.2, -2.2]:
		var c: Vector3 = c0 + Basis(Vector3.UP, a) * T.basis.orthonormalized().z * 2.3 + Vector3(0, .45 if me.doing != "sleep" else 1.1, 0); var k := _pull(c0 + Vector3(0, .35, 0), c); if tf.nodes.values().any(func(o): return Vector2(o.global_position.x - c.x, o.global_position.z - c.z).length() < 1.35): k *= .6
		if k > bk + .05: bk = k; best = c0.lerp(c, k * .96)
		if bk >= .99: break
	if best == null: return null
	return _left(best, c0, 40.0, .60) if game.modal else Transform3D(Basis(), best).looking_at(c0, Vector3.UP)
# ---------- a meal or a glass where he is: on a free chair, or standing at the bar
func have(what: String, secs := 9.0) -> void:
	if me == null or not is_instance_valid(me) or riding or me.doing != "": return
	var q = under[3] if under.size() > 3 and under[2] else null; var at_ = null; var ch := false
	if q != null and q.m == "saloon":
		var used: Array = tf.seat.values() if tf._b(game.world.towns.town(tf.town), ["saloon"], hash(tf.town)) == q else []; var bd := 99.0
		for i in tf.SEATS.size(): if not used.has(i): var p: Vector3 = q.t * Vector3(tf.SEATS[i][0], .45, tf.SEATS[i][1]); var d := p.distance_to(wp()); if d < bd: bd = d; at_ = Transform3D(Basis(Vector3.UP, q.t.basis.get_euler().y + tf.SEATS[i][2]), p); ch = true
		if at_ == null: for c in tf.BAR: var i2: int = tf.SEATS.size() + tf.BAR.find(c); if not used.has(i2): at_ = Transform3D(Basis(Vector3.UP, q.t.basis.get_euler().y - PI / 2), q.t * Vector3(c[0], .45, c[1])); what = "drink"; break
	elif q != null and q.m == "hotel":
		var used := {}; for b in tf.bed.values(): if b[0] == int(q.i): used[b[1]] = 1
		for i in tf.HOTEL.size(): if tf.HOTEL[i][3] == "d" and not used.has(i): ch = true; at_ = Transform3D(Basis(Vector3.UP, q.t.basis.get_euler().y + tf.HOTEL[i][2]), q.t * Vector3(tf.HOTEL[i][0], .45, tf.HOTEL[i][1])); break
	ease = 1.0; me.begin_act(what, at_, secs, Callable()); me.chair = ch; me.soft = game.modal
func cab(dt: float, v: int) -> void:      # while he drives: seen from outside he is at his place, from the cab you look with his eyes
	var out: bool = v in [2, 3, 5] and game.mode == "drive"; if me == null or not is_instance_valid(me):
		if not out: return
		_body()
	elif me_n != String(game.st.d.me.get("model", "hero")): _body()
	if me == null: return
	if not out or game.tr.wreck:
		if me.visible: me.visible = false; me.no_tools()
		return
	if not me.visible: me.visible = true; me.was_shov = game.tr.shovel_t; me.shov = 0.05 if game.tr.shovel_t > .5 else -1.0
	var T: Transform3D = game.tr.loco_tf(); var tn: float = game.tr.tunnel; me.shade(lerpf(.85, .12, tn), 0.0, tn > .6); var g := fmod(me.clock, 11.0); me.drive(dt, game.tr, T * (Vector3(12.0, 2.6, 2.6) if g < 6.5 else (Vector3(-2.9, 3.0, .3) if g < 8.5 else Vector3(6.0, 1.5, 7.0))))
