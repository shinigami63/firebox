extends Node3D
# The people of whatever town you are in, out and about at the right hour: at work, on their porch, in the saloon, asleep.
const Towns = preload("res://game/towns.gd")
const Solid = preload("res://game/solid.gd")
const Labour = preload("res://game/labour.gd")
const SEATS := [[1.25, 2.36, .16], [.46, 3.45, 1.73], [1.55, 4.24, 3.3], [2.34, 3.15, 4.87], [4.39, .67, 5.3], [3.07, .41, .59], [2.81, 1.73, 2.16], [4.13, 1.99, 3.73], [1.64, -1.84, 6.13], [.56, -1.04, 1.42], [1.36, .04, 2.99], [2.44, -.76, 4.56], [2.76, -3.65, 1.08], [3.15, -2.36, 2.65]]
const BAR := [[-2.22, -1.05], [-2.22, -2.35], [-2.22, -3.65]]      # standing at the bar, between the stools
const TUNES := {"tune_valley": "Red River Valley", "tune_range": "Home on the Range", "tune_susanna": "Oh! Susanna", "tune_camptown": "Camptown Races", "tune_rag1": "The Crossfield Rag", "tune_rag2": "Rosalind's Two-Step"}
const PORCH := {"saloon": [[3.4, 7.0, .05], [4.4, 7.1, -.2]], "hotel": [[-4.8, 6.7, .1], [-3.9, 6.7, -.1], [3.6, 6.7, .1], [4.6, 6.7, -.1]], "farm": [[-3.0, 4.5, .1]]}
var game
var lab                      # the people at the saw, the anvil and the pit
var nodes := {}              # person id -> Folk
var walkers: Array = []      # people you don't know, going about their business
var town := ""
var tick := 0.0
var most := 10
var seat := {}               # person id -> which chair, kept as long as they stay
const CROWD := ["stan", "josef", "matteo", "elias", "samuel", "lady", "gent", "rose", "lin", "grace", "nora", "tom", "boy", "girl", "eli"]
func clear() -> void:
	for f in nodes.values() + walkers: if is_instance_valid(f): f.queue_free()
	nodes.clear(); walkers.clear(); town = ""; for p in au.values(): p.stop()
	if lab: lab.clear()
func _b(T: Dictionary, ms: Array, k: int) -> Dictionary:
	var key: String = T.id + "".join(ms); if not known.has(key): known[key] = T.b.filter(func(q): return q.m in ms)
	var L: Array = known[key]; return L[k % L.size()] if L.size() else {}
var known := {}              # town + kinds of building -> which ones. Towns never move
func _homes(T: Dictionary) -> Array:
	if not known.has(T.id): known[T.id] = T.b.filter(func(q): return (q.m.begins_with("house") or q.m == "farm") and q.x < 0)
	return known[T.id]
func spot(P: Dictionary, h: float) -> Array:         # [place, facing, indoors] or [] when at home behind a closed door
	var T: Dictionary = game.world.towns.town(P.t); if T.is_empty(): return []
	var k := absi(hash(P.id)); var ho := _homes(T); var home: Dictionary = ho[k % ho.size()] if ho.size() else {}
	var out := func(q: Dictionary, dx: float, dz := .8) -> Array:
		if q.is_empty(): return []
		var B: Array = Towns.B[q.m]; return [q.t * Vector3(clampf(dx, -B[0] + .6, B[0] - .6), 0, B[1] + maxf(B[3], .0) * .5 + dz * (0.0 if B[3] > 0 else 1.0)), q.t.basis.get_euler().y + (k % 7 - 3) * .16, false]
	var wake: float = 5.6 + (k % 9) * .15; if P.j == "barkeep": wake = 6.3
	if h < wake or h > (23.8 if P.j == "barkeep" else 21.4 + (k % 5) * .3): return []
	var off: float = (k % 100) * .05 - 2.5; var dd: int = int(game.st.d.day); var sal := _b(T, ["saloon"], hash(P.t))
	if sal.size() and pianist(P.t) == P.id and playing(h): return [sal.t * Vector3(4.2, .45, -4.16), sal.t.basis.get_euler().y + PI, true, true, "piano"]
	if sal.size() and P.j != "child" and P.j != "barkeep":      # an early coffee, a bite at noon, an hour when there's no work
		var go := false; match P.j:
			"old": go = h > 7.0 and h < 11.2 and (k + dd) % 3 != 0
			"idle", "driver", "fireman": go = h > 9.5 and h < 16.5 and (k + dd) % 3 == 0
			"smith", "carpenter", "miner", "logger", "docker", "hand", "fisher", "farmer", "stable": go = h > 12.0 and h < 13.3 and (k + dd * 3) % 4 == 0
		if go: return [sal.t * Vector3(0, .45, 0), 0.0, true, true, "sal", sal]
	if lab:
		var wk: Array = lab.place(P, T, h); if wk.is_empty(): wk = lab.store(P, T, h)
		if wk.size(): return wk
	if h < 17.5 + (k % 5) * .2 or P.j == "barkeep":
		match P.j:
			"barkeep": var q := _b(T, ["saloon"], k); if q.size(): return [q.t * Vector3(-4.6, .45, -2.2 - (k % 3) * .7), q.t.basis.get_euler().y + PI / 2, true]
			"keeper", "clerk": var q := _b(T, ["store"], k); if q.size(): return [q.t * Vector3(-.9 if P.j == "keeper" else 1.1, .45, -4.65), q.t.basis.get_euler().y, true]
			"stable": var q := _b(T, ["stable"], k); if q.size(): return [q.t * Vector3(1.5, .1, 4.8), q.t.basis.get_euler().y - .5, true]
			"smith", "carpenter": var q := _b(T, ["smithy", "barn"], k); if q.size(): return out.call(q, 1.6 if P.j == "smith" else -1.8, 1.2)
			"preacher", "teacher": var q := _b(T, ["church"], k); if q.size(): return out.call(q, 1.4 if P.j == "teacher" else -1.0, 1.6)
			"miner", "logger", "docker", "hand", "fisher": var q := _b(T, ["mine", "sawmill", "warehouse", "barn"], k); if q.size(): return out.call(q, off * 2.0, 2.2 + (k % 3))
			"farmer": var q := _b(T, ["barn", "farm", "elevator"], k); if q.size(): return out.call(q, off, 2.0 + (k % 4))
			"old": var q := _b(T, ["saloon", "hotel"], k); if q.size() and h > 9: var c: Array = PORCH[q.m][k % PORCH[q.m].size()]; return [q.t * Vector3(c[0], .45, c[1]), q.t.basis.get_euler().y + c[2], false, true]
			"fireman", "driver": return [T.base * Vector3(-30.0 - k % 9, 0, 5.0), T.base.basis.get_euler().y + PI, false]
			"child": var g := int(h * 1.5) + k; return [T.base * Vector3(lerpf(T.x0, T.x1, .25 + .5 * fposmod(g * .381, 1.0)), 0, T.zs + (3.4 if g % 2 else -3.2)), k * .7, false]
		if (k + int(h / 3.0)) % 3 == 0: var q := _b(T, ["store", "hotel", "saloon"], k + int(h / 3.0)); if q.size(): return out.call(q, off)
	elif P.j != "child" and (k + int(game.st.d.day) * 7) % 5 < 3:
		if sal.size(): return [sal.t * Vector3(0, .45, 0), 0.0, true, true, "sal", sal]
	return out.call(home, off) if home.size() else []
func pianist(t: String) -> String:          # somebody in every town with a saloon can play
	var key := t + str(int(game.st.d.day) / 6); if key == pi_key and (pi_id == "" or game.st.life.D.p.get(pi_id, {}).get("t", "") == t): return pi_id
	pi_key = key; pi_id = ""; var bv := 1 << 40
	for P in game.st.life.here(t): if P.j not in ["child", "barkeep", "keeper", "old"]: var v := absi(hash(P.id + "piano")) + ((1 << 36) if P.j in ["smith", "logger", "miner"] else 0); if v < bv: bv = v; pi_id = P.id      # somebody with time in the morning, if there is one
	return pi_id
var pi_key := ""; var pi_id := ""
func playing(h: float) -> bool: return (h > 7.7 and h < 10.2) or (h > 11.6 and h < 13.6) or (h > 17.3 and h < 23.4)
func visitors(t: String, h: float) -> Array:       # people from other places who happen to be here today. You never know who
	var key := t + str(int(game.st.d.day)); if key != vi_key:
		vi_key = key; vi = []; var all: Array = game.st.life.D.p.values(); var rng := RandomNumberGenerator.new(); rng.seed = hash(key) + 5
		for i in 40:
			if vi.size() >= 7 or all.is_empty(): break
			var P: Dictionary = all[rng.randi() % all.size()]; if P.t == t or P.sp == "me" or P.j in ["child", "old", "barkeep", "keeper"] or game.st.life.age(P) < 18 or vi.any(func(q): return q.id == P.id): continue
			vi.append(P)
	var W := [[6.5, 12.4], [10.8, 18.4], [15.5, 23.0], [7.1, 11.0], [11.6, 14.4], [17.8, 23.6], [18.6, 23.2]]; var o := []; for i in vi.size(): if h > W[i][0] and h < W[i][1]: o.append(vi[i])
	return o
var vi_key := ""; var vi := []
func _chairs(L: Array) -> void:             # everybody in the saloon gets a place of his own
	var here := {}; for e in L: if e[2].size() > 5: here[e[1].id] = 1
	for id in seat.keys(): if not here.has(id): seat.erase(id)
	for e in L:
		if e[2].size() < 6: continue
		var id: String = e[1].id; var S: Dictionary = e[2][5]; var n := SEATS.size() + BAR.size()
		if not seat.has(id):
			var k := absi(hash(id + str(int(game.st.d.day)))) % n; var used: Array = seat.values(); for i in n: if not used.has((k + i * 5) % n): seat[id] = (k + i * 5) % n; break
			if not seat.has(id): seat[id] = k
		var c: int = seat[id]; var y: float = S.t.basis.get_euler().y
		if c < SEATS.size(): e[2] = [S.t * Vector3(SEATS[c][0], .45, SEATS[c][1]), y + SEATS[c][2], true, true]
		else: var b: Array = BAR[c - SEATS.size()]; e[2] = [S.t * Vector3(b[0], .45, b[1]), y - PI / 2, true]
func body(P: Dictionary) -> String: return P.m + "2" if P.j == "child" and P.m in ["boy", "girl"] and game.st.life.age(P) >= 8.6 else P.m
func _put(f: Folk, s: Array) -> void:
	f.position = s[0]; f.rotation.y = s[1]; f.set_amb(.24 if s[2] else 1.0); f.set_meta("in", s[2]); f.sit = s.size() > 3
	if f.sit: f.pose = "piano" if s.size() > 4 and s[4] is String and s[4] == "piano" else "lap"; f.top = .66 if f.pose == "lap" else .80
	elif f.pose in ["lap", "piano"]: f.pose = "side"
	_ground(f)
func _ground(f: Folk) -> void: f.gy = game.world.towns.feel(f.position)[0]; f.position.y = f.gy
func open_at(f, p: Vector3) -> bool:          # can somebody walk here
	var r: Array = game.world.towns.feel(p); if r[1] or absf(r[0] - f.position.y) > .75 or Solid.hit(p.x, p.z, .30, f.position.y) != -INF: return false
	var e: Vector3 = game.foot.wp(); if absf(e.x - p.x) < .6 and absf(e.z - p.z) < .6: return false
	for o in nodes.values() + walkers: if o != f and o.walk_to.is_empty() and absf(o.position.x - p.x) < .5 and absf(o.position.z - p.z) < .5: return false
	return true
func _tread(dt: float) -> void:            # everybody's feet follow the ground, a few people looked up each frame
	var all: Array = nodes.values() + walkers; var i := Engine.get_process_frames() % 4
	for k in all.size():
		var f: Folk = all[k]; if f.sit or not f.visible: continue
		if f.gy < -9e8 or (k % 4 == i and not f.walk_to.is_empty()):
			var r: Array = game.world.towns.feel(f.position); f.gy = r[0]; if r[2] != f.get_meta("lit_in", not r[2]): f.set_meta("lit_in", r[2]); f.set_amb(.24 if r[2] else 1.0)
		f.position.y = lerpf(f.position.y, f.gy, minf(1.0, dt * 12.0)) if absf(f.position.y - f.gy) < 2.0 else f.gy
func _arrive(f: Folk, s: Array, hid: bool) -> void:
	if hid and f.position.distance_to(s[0]) < 4.5:      # the last step round the chair
		var tw := f.create_tween(); tw.set_parallel(); tw.tween_property(f, "position", s[0], .25 + f.position.distance_to(s[0]) * .32); tw.tween_property(f, "rotation:y", f.rotation.y + wrapf(float(s[1]) - f.rotation.y, -PI, PI), .5); tw.chain().tween_callback(func(): if is_instance_valid(f): _put(f, s))
	elif hid: _put(f, s)
	elif lab.same(f.position, s[0]) or f.position.distance_to(s[0]) < 1.6: var tw := f.create_tween(); tw.set_parallel(); tw.tween_property(f, "position", Vector3(s[0].x, f.position.y, s[0].z), .15 + f.position.distance_to(s[0]) * .5); tw.tween_property(f, "rotation:y", f.rotation.y + wrapf(float(s[1]) - f.rotation.y, -PI, PI), .5)
	else: f.rotation.y = s[1]
func carry_on(f: Folk) -> void:            # the talk is over: walk on along the same way, or turn back to the work
	var w: Array = f.get_meta("way", []); f.set_meta("way", [])
	if w.size() > 0: f.go(w, f.walk_done)
	elif not f.sit and f.has_meta("yaw"): var tw := f.create_tween(); tw.tween_interval(1.6); tw.tween_property(f, "rotation:y", f.rotation.y + wrapf(float(f.get_meta("yaw")) - f.rotation.y, -PI, PI), .9)
func _route(a: Vector3, b: Vector3) -> Array:       # out to the edge of the street, along it, and in again
	var T: Dictionary = game.world.towns.town(town); if T.is_empty(): return [b]
	var inv: Transform3D = T.base.affine_inverse(); var p := inv * a; var q := inv * b; if absf(p.x - q.x) < 5.0 or absf(p.z - T.zs) > 18.0 or absf(q.z - T.zs) > 18.0: return [b]
	var s := signf((p.z + q.z) * .5 - T.zs); if s == 0.0: s = 1.0
	var z: float = T.zs + s * 2.0; var e := signf(q.x - p.x); return [T.base * Vector3(p.x + e * 1.5, 0, z), T.base * Vector3(q.x - e * 1.5, 0, z), b]
func _door(s: Array) -> Array:             # the way in from the street to somebody's place indoors or on a porch
	var q = game.world.towns.feel(s[0])[3]; if q == null or Labour.FLOOR.has(q.m): return []
	var B: Array = Towns.B[q.m]; if Towns.ROOM.has(q.m) and Towns.ROOM[q.m].r[3] > 5.0 and q.m != "shed": var n: float = Towns.ROOM[q.m].r[3]; return [q.t * Vector3(0, 0, B[1] + maxf(B[3], 0.0) + .7), q.t * Vector3(0, 0, B[1] + .7), q.t * Vector3(0, 0, n - 1.4)]
	return [q.t * Vector3(0, 0, B[1] + maxf(B[3], 0.0) + .7)] + ([q.t * Vector3(0, 0, B[1] + B[3] * .5)] if B[3] > 0.0 else [])
var au := {}
var bell_h := -1
var tune := ""; var gap := 2.0; var clink := 4.0; var blow := 9.0; var near_in := 0.0; var chat_t := 0.0; var was_z := 99.0
func next_tune(h: float) -> void:
	var L: Array = ["tune_valley", "tune_range"] if h < 11.0 else (["tune_range", "tune_susanna", "tune_valley", "tune_camptown"] if h < 15.0 else ["tune_susanna", "tune_rag1", "tune_camptown", "tune_rag2", "tune_range", "tune_rag1"])
	var i := L.find(tune); tune = L[(i + 1) % L.size()] if i >= 0 else L[randi() % L.size()]; var p: AudioStreamPlayer3D = au.tune; p.stream = load("res://audio/%s.ogg" % tune); p.play(); gap = randf_range(5.0, 11.0)
func _sounds(dt: float, at: Vector3) -> void:       # the piano, voices, glasses and the stove; hammering, the bell on the hour, a rooster at dawn
	if au.is_empty():
		for q in [["tune", 6.0, 85.0], ["murmur_loop", 4.0, 40.0], ["room_loop", 3.0, 14.0]]:
			var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = q[1]; p.max_distance = q[2]; p.volume_db = -60.0; add_child(p); au[q[0]] = p
			if q[0] != "tune": var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % q[0]).duplicate(); s.loop = true; p.stream = s
	var h: float = game.world.hour; var T: Dictionary = game.world.towns.town(town) if town != "" else {}; var S: Dictionary = _b(T, ["saloon"], hash(town)) if not T.is_empty() else {}; var sal := not S.is_empty() and at.distance_to(S.t.origin) < 95.0
	var l: Vector3 = S.t.affine_inverse() * at if sal else Vector3(99, 0, 99); var inside: bool = sal and absf(l.x) < 5.4 and absf(l.z) < 5.9; near_in = move_toward(near_in, 1.0 if inside else 0.0, dt * 2.2)
	var guests := 0; if sal: for id in seat: guests += 1
	var P: Folk = nodes.get(pi_id) if sal else null; var man: bool = sal and playing(h) and pianist(town) != ""; var pt: AudioStreamPlayer3D = au.tune
	if man:
		pt.global_position = S.t * Vector3(4.2, 1.5, -5.0); pt.volume_db = lerpf(pt.volume_db, lerpf(-9.0, -5.0, near_in), minf(1.0, dt * 3.0)); pt.attenuation_filter_cutoff_hz = lerpf(1500.0, 16000.0, near_in); pt.attenuation_filter_db = lerpf(-20.0, -4.0, near_in)
		if not pt.playing: gap -= dt; if gap < 0.0: next_tune(h)
	elif pt.playing: pt.volume_db -= dt * 14.0; if pt.volume_db < -55.0: pt.stop()
	if P != null and is_instance_valid(P) and P.pose == "piano": P.keys = 1.0 if pt.playing else 0.0
	for k in ["murmur_loop", "room_loop"]:
		var p: AudioStreamPlayer3D = au[k]; var on: bool = sal and (guests > 1 if k == "murmur_loop" else inside)
		if on: p.global_position = S.t * (Vector3(2.0, 1.4, 1.0) if k == "murmur_loop" else Vector3(-.6, 1.2, -4.0)); p.volume_db = lerpf(p.volume_db, (lerpf(-34.0, -15.0, clampf(guests / 9.0, 0, 1)) + lerpf(-7.0, 0.0, near_in)) if k == "murmur_loop" else -9.0, minf(1.0, dt * 2.0))
		else: p.volume_db = lerpf(p.volume_db, -60.0, minf(1.0, dt * 3.0))
		if on and not p.playing: p.play(randf() * 20.0)
		elif not on and p.playing and p.volume_db < -52.0: p.stop()
	if sal and guests > 0:
		clink -= dt * (.4 + guests * .16); if clink < 0.0: clink = randf_range(3.0, 9.0); var n: String = ["glass0", "glass1", "glass1", "glass2", "chair0"][randi() % 5]; game.sound.one(n, S.t * Vector3(randf_range(-3.0, 4.0), 1.2, randf_range(-4.0, 3.5)), lerpf(-19.0, -10.0, near_in), randf_range(.92, 1.1))
	# company: two at a time talk, and look at each other while they do
	chat_t -= dt; if chat_t < 0.0:
		chat_t = randf_range(2.5, 5.0); var G := []; for f in nodes.values(): f.chat = false; f.mate = null; if f.get_meta("in") and f.walk_to.is_empty() and f.pose != "piano": G.append(f)
		G.shuffle(); for f in G.slice(0, 2 if G.size() < 7 else 3):
			var bd := 3.4; for o in G: if o != f and o.position.distance_to(f.position) < bd: bd = o.position.distance_to(f.position); f.mate = o
			if f.mate: f.chat = true; if f.mate.mate == null: f.mate.mate = f
	if T.is_empty(): return
	var ho := _b(T, ["stable"], 0); if ho.size() and at.distance_to(ho.t.origin) < 22.0: blow -= dt; if blow < 0.0: blow = randf_range(7.0, 22.0); game.sound.one("snort" if randf() < .6 else "step%d" % (randi() % 6), ho.t * Vector3(3.6 if randf() < .5 else -3.6, 1.4, -1.8), -8.0, randf_range(.85, 1.05) if randf() < .6 else .6)
	var sh := _b(T, ["store"], 0); for q in T.b: if q.m == "store" and at.distance_to(q.t.origin) < 9.0: sh = q
	if sh.size():
		var z: float = (sh.t.affine_inverse() * at).z - 5.45; if absf(z) < 1.2 and absf(was_z) < 1.2 and z * was_z < 0.0: game.sound.one("shopbell", sh.t * Vector3(.3, 2.6, 5.3), -7.0)
		was_z = z
	if T.is_empty(): return
	if int(h) != bell_h:
		if bell_h >= 0:
			var ch := _b(T, ["church"], 0); if ch.size() and h >= 6.0 and h < 22.0: game.sound.one("church_bell", ch.t.origin + Vector3(0, 9, 0), 2.0)
			if int(h) in [5, 6]: game.sound.one("rooster", T.base * Vector3(T.x0 - 20.0, 2, T.zs + 14.0), 0.0)
		bell_h = int(h)
func update(dt: float, at: Vector3) -> void:
	if lab == null: lab = Labour.new(); lab.game = game; lab.tf = self; add_child(lab)
	_sounds(dt, at); lab.update(dt, at)
	tick -= dt; var h: float = game.world.hour
	_tread(dt)
	if tick > 0.0: return
	tick = .8; var t: String = game.world.towns.nearest(at, 330.0); if t != town: clear(); town = t; lab.hire(t)
	if t == "" or not game.world.towns.live.has(t): return
	var L := []
	var T0: Dictionary = game.world.towns.town(t); var sa := _b(T0, ["saloon"], hash(t)); if sa.size(): for P in visitors(t, h): L.append([Vector2(sa.t.origin.x - at.x, sa.t.origin.z - at.z).length(), P, [sa.t * Vector3(0, .45, 0), 0.0, true, true, "sal", sa]])
	for P in game.st.life.here(t):
		if int(P.b) > int(game.st.d.day) - 13: continue                # babies stay indoors
		var s := spot(P, h); if s.is_empty(): continue
		L.append([Vector2(s[0].x - at.x, s[0].z - at.z).length(), P, s])
	_chairs(L); L.sort_custom(func(a, b): return a[0] < b[0]); var keep := {}
	for e in L.slice(0, most):
		if e[0] > 130.0: break
		var P: Dictionary = e[1]; keep[P.id] = 1; var f: Folk = nodes.get(P.id)
		var mo := body(P); if f != null and f.who != mo: f.queue_free(); nodes.erase(P.id); f = null
		if f == null:
			if not Folk.ready_for(mo): continue
			f = Folk.make(mo, "idle"); f.pose = (["clasp", "side", "clasp"] if P.s == "f" else ["side", "hip", "side", "clasp"])[absi(hash(P.id)) % 3]; add_child(f); nodes[P.id] = f; f.clear = open_at; _put(f, e[2]); _room(f); f.mood = _mood(P); f.set_meta("s", e[2][0])
			if P.j == "child": f.scale = Vector3.ONE * clampf((.80 + game.st.life.age(P) * .0585) / f.h, .7, 1.16)
			return           # one new face at a time, so nothing stutters
		elif f.get_meta("s").distance_to(e[2][0]) > .6 and game.foot.with != P.id:
			f.set_meta("s", e[2][0]); var far: float = f.position.distance_to(at); var s: Array = e[2]; var D := _door(s); var hid: bool = s[2] or s.size() > 3
			var long: bool = f.position.distance_to(s[0]) > 40.0; var g0: Vector3 = lab.gate(f.position, at) if long else Vector3.INF; var g1: Vector3 = lab.gate(s[0], at) if long and far > 30.0 else Vector3.INF
			if far > 45.0 and s[0].distance_to(at) > 25.0: _put(f, s)
			elif lab.same(f.position, s[0]): f.go([s[0]], _arrive.bind(f, s, false))
			elif g0 != Vector3.INF: f.go([g0], func(): if is_instance_valid(f): _put(f, s))      # home from work: out of the yard, and he is gone
			else:
				if g1 != Vector3.INF: f.position = g1; f.sit = false; f.set_meta("in", false); _ground(f)
				var P0 := []; if f.get_meta("in") or f.sit:       # out through the door on his own feet, when somebody can see it
					var o := _door([f.position]); o.reverse(); f.pose = "side" if f.pose in ["lap", "piano"] else f.pose; f.sit = false; f.set_meta("in", false)
					if o.size() and far < 26.0: P0 = o
					elif o.size(): f.position = o[-1]; f.set_amb(1.0); _ground(f)
				else: f.set_amb(1.0)
				var P2: Array = P0 + _route(P0[-1] if P0.size() else f.position, D[0] if D.size() else s[0]); if D.size(): P2 += D.slice(1); if not hid or s[0].distance_to(at) < 30.0: P2.append(s[0])
				f.go(P2, _arrive.bind(f, s, hid))
	for id in nodes.keys(): if not keep.has(id) and game.foot.with != id: nodes[id].queue_free(); nodes.erase(id)
	# strangers
	var T: Dictionary = game.world.towns.town(t); var want: int = 0 if h < 6.2 or h > 23.0 else clampi(int(game.st.life.D.t[t].pop / 130.0) + 1, 1, maxi(1, most - nodes.size() - 2)); want = mini(want, 5)
	if walkers.size() > want + 1: var w = walkers.pop_back(); w.queue_free()
	elif walkers.size() < want:
		var wm: String = CROWD[(walkers.size() + absi(hash(t))) % CROWD.size()]; for tr in CROWD.size(): if walkers.any(func(q): return q.who == wm): wm = CROWD[(CROWD.find(wm) + 1) % CROWD.size()]
		if not Folk.ready_for(wm): return
		var f := Folk.make(wm, "idle"); f.pose = "clasp" if wm in ["lady", "rose", "grace"] else ("hip" if wm in ["stan", "elias"] else "side"); add_child(f); walkers.append(f); if wm in ["boy", "girl"]: f.scale = Vector3.ONE * 1.12
		f.clear = open_at; f.position = _way(T); f.set_meta("in", false); f.set_tint([Color(1, 1, 1), Color(.8, .84, 1), Color(1, .9, .8), Color(.86, .95, .86)][randi() % 4]); f.speed = randf_range(1.0, 1.45)
		_go(f, T)
func _way(T: Dictionary) -> Vector3:        # somewhere along the street where nothing stands
	var p := Vector3.ZERO
	for k in 12:
		p = T.base * Vector3(lerpf(T.x0, T.x1, randf()), 0, T.zs + (randf_range(1.4, 4.6) * (1 if randf() < .5 else -1))); p.y = game.world.height(p.x, p.z)
		if Solid.hit(p.x, p.z, .5, p.y) == -INF: break
	return p
func _room(f: Folk) -> void:                # nobody stands inside a cart
	if f.sit or f.get_meta("in") or Solid.hit(f.position.x, f.position.z, .35, f.position.y) == -INF or lab.same(f.position, f.position): return
	for i in range(1, 9): for a in 8: var p := f.position + Vector3(cos(a * TAU / 8), 0, sin(a * TAU / 8)) * i * .5; if Solid.hit(p.x, p.z, .35, p.y) == -INF and not game.world.towns.feel(p)[1]: f.position = p; _ground(f); return
func _go(f: Folk, T: Dictionary) -> void:
	f.go([_way(T)], func():
		var w := f.create_tween(); w.tween_interval(randf_range(2.0, 9.0)); w.tween_callback(func(): if is_instance_valid(f): _go(f, T)))
func _mood(P: Dictionary) -> String: return "sad" if P.md < .26 else ("tired" if P.hp < .4 else ("happy" if P.md > .72 else "calm"))
