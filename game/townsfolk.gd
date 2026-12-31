extends Node3D
# The people of whatever town you are in, out and about at the right hour: at work, on their porch, in the saloon, asleep.
const Towns = preload("res://game/towns.gd")
const SEATS := [[1.25, 2.36, .16], [.46, 3.45, 1.73], [1.55, 4.24, 3.3], [2.34, 3.15, 4.87], [4.39, .67, 5.3], [3.07, .41, .59], [2.81, 1.73, 2.16], [4.13, 1.99, 3.73], [1.64, -1.84, 6.13], [.56, -1.04, 1.42], [1.36, .04, 2.99], [2.44, -.76, 4.56], [2.76, -3.65, 1.08], [3.15, -2.36, 2.65]]
const PORCH := {"saloon": [[3.4, 7.0, .05], [4.4, 7.1, -.2]], "hotel": [[-4.8, 6.7, .1], [-3.9, 6.7, -.1], [3.6, 6.7, .1], [4.6, 6.7, -.1]], "farm": [[-3.0, 4.5, .1]]}
var game
var nodes := {}              # person id -> Folk
var walkers: Array = []      # people you don't know, going about their business
var town := ""
var tick := 0.0
var most := 9
const CROWD := ["stan", "josef", "matteo", "elias", "samuel", "lady", "gent", "rose", "lin", "grace", "nora", "tom", "boy", "girl", "eli"]
func clear() -> void:
	for f in nodes.values() + walkers: if is_instance_valid(f): f.queue_free()
	nodes.clear(); walkers.clear(); town = ""; for p in au.values(): p.stop()
func _b(T: Dictionary, ms: Array, k: int) -> Dictionary:
	var L: Array = T.b.filter(func(q): return q.m in ms); return L[k % L.size()] if L.size() else {}
func spot(P: Dictionary, h: float) -> Array:         # [place, facing, indoors] or [] when at home behind a closed door
	var T: Dictionary = game.world.towns.town(P.t); if T.is_empty(): return []
	var k := absi(hash(P.id)); var ho = T.b.filter(func(q): return (q.m.begins_with("house") or q.m == "farm") and q.x < 0); var home: Dictionary = ho[k % ho.size()] if ho.size() else {}
	var out := func(q: Dictionary, dx: float, dz := .8) -> Array:
		if q.is_empty(): return []
		var B: Array = Towns.B[q.m]; return [q.t * Vector3(clampf(dx, -B[0] + .6, B[0] - .6), 0, B[1] + maxf(B[3], .0) * .5 + dz * (0.0 if B[3] > 0 else 1.0)), q.t.basis.get_euler().y + (k % 7 - 3) * .16, false]
	var wake: float = 5.6 + (k % 9) * .15; if P.j == "barkeep": wake = 9.0
	if h < wake or h > (23.8 if P.j == "barkeep" else 21.4 + (k % 5) * .3): return []
	var off: float = (k % 100) * .05 - 2.5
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
		var q := _b(T, ["saloon"], k); if q.size(): var c: Array = SEATS[(k + int(game.st.d.day) * 5) % SEATS.size()]; return [q.t * Vector3(c[0], .45, c[1]), q.t.basis.get_euler().y + c[2], true, true]
	return out.call(home, off) if home.size() else []
func _put(f: Folk, s: Array) -> void:
	f.position = s[0]; f.rotation.y = s[1]; f.set_amb(.24 if s[2] else 1.0); f.set_meta("in", s[2]); f.sit = s.size() > 3
	if f.sit: f.pose = "lap"; f.top = .66
	elif f.pose == "lap": f.pose = "side"
	_ground(f)
func _ground(f: Folk) -> void: f.position.y = game.world.towns.feel(f.position)[0]
var au := {}
var bell_h := -1
var tk := 3.0
func _sounds(dt: float, at: Vector3) -> void:       # piano and voices from the saloon, hammering, the bell on the hour, a rooster at dawn
	if au.is_empty():
		for q in [["piano_loop", 5.0, 70.0], ["murmur_loop", 4.0, 34.0]]:
			var p := AudioStreamPlayer3D.new(); var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % q[0]).duplicate(); s.loop = true; p.stream = s; p.bus = "World"; p.unit_size = q[1]; p.max_distance = q[2]; add_child(p); au[q[0]] = p
	var h: float = game.world.hour; var T: Dictionary = game.world.towns.town(town) if town != "" else {}; var S: Dictionary = _b(T, ["saloon"], hash(town)) if not T.is_empty() else {}; var on: bool = not S.is_empty() and h > 17.0 and h < 23.6
	var din: bool = on or (not S.is_empty() and h > 11.0); var inside: bool = game.foot.indoors() and not S.is_empty() and at.distance_to(S.t.origin) < 9.0
	for k in au:
		var p: AudioStreamPlayer3D = au[k]; var play: bool = on if k == "piano_loop" else din
		if play: p.global_position = S.t * (Vector3(4.2, 1.6, -4.9) if k == "piano_loop" else Vector3(2.0, 1.4, 1.0)); p.volume_db = lerpf(p.volume_db, (-9.0 if inside else -17.0) if k == "piano_loop" else ((-13.0 if on else -21.0) if inside else -28.0), minf(1.0, dt * 3.0))
		if play and not p.playing: p.play(randf() * 20.0)
		elif not play and p.playing: p.stop()
	if T.is_empty(): return
	tk -= dt; if tk < 0.0:
		tk = randf_range(.9, 1.3) if h > 7.5 and h < 17.0 else 9.0
		var sm := _b(T, ["smithy"], 0); if h > 7.5 and h < 17.0:
			if randf() < .12: tk = randf_range(5.0, 14.0)
			elif sm.size() and at.distance_to(sm.t.origin) < 90.0: game.sound.one("anvil", sm.t * Vector3(0, 1.0, 1.0), -13.0, 1.0)
			elif T.kind == "wood" and randf() < .5: var sa := _b(T, ["sawmill"], 0); if sa.size() and at.distance_to(sa.t.origin) < 120.0: game.sound.one("saw", sa.t.origin + Vector3(0, 1.5, 0), -8.0)
	if int(h) != bell_h:
		if bell_h >= 0:
			var ch := _b(T, ["church"], 0); if ch.size() and h >= 6.0 and h < 22.0: game.sound.one("church_bell", ch.t.origin + Vector3(0, 9, 0), 2.0)
			if int(h) in [5, 6]: game.sound.one("rooster", T.base * Vector3(T.x0 - 20.0, 2, T.zs + 14.0), 0.0)
		bell_h = int(h)
func update(dt: float, at: Vector3) -> void:
	_sounds(dt, at)
	tick -= dt; var h: float = game.world.hour
	for f in walkers: if f.is_visible_in_tree() and not f.sit: f.position.y = lerpf(f.position.y, game.world.height(f.position.x, f.position.z), minf(1.0, dt * 8.0))
	if tick > 0.0: return
	tick = .8; var t: String = game.world.towns.nearest(at, 330.0); if t != town: clear(); town = t
	if t == "" or not game.world.towns.live.has(t): return
	var L := []
	for P in game.st.life.here(t):
		if int(P.b) > int(game.st.d.day) - 13: continue                # babies stay indoors
		var s := spot(P, h); if s.is_empty(): continue
		L.append([Vector2(s[0].x - at.x, s[0].z - at.z).length(), P, s])
	L.sort_custom(func(a, b): return a[0] < b[0]); var keep := {}
	for e in L.slice(0, most):
		if e[0] > 130.0: break
		var P: Dictionary = e[1]; keep[P.id] = 1; var f: Folk = nodes.get(P.id)
		if f != null and f.who != P.m: f.queue_free(); nodes.erase(P.id); f = null
		if f == null:
			if not Folk.ready_for(P.m): continue
			f = Folk.make(P.m, "idle"); f.pose = (["clasp", "side", "clasp"] if P.s == "f" else ["side", "hip", "side", "clasp"])[absi(hash(P.id)) % 3]; add_child(f); nodes[P.id] = f; _put(f, e[2]); f.mood = _mood(P); f.set_meta("s", e[2][0])
			if P.j == "child": f.scale = Vector3.ONE * clampf(.62 + game.st.life.age(P) * .028, .62, 1.05)
			return           # one new face at a time, so nothing stutters
		elif f.get_meta("s").distance_to(e[2][0]) > .6 and game.foot.with != P.id:
			f.set_meta("s", e[2][0]); var far: float = f.position.distance_to(at); if far > 45.0 or e[2][2] or f.get_meta("in") or f.sit or e[2].size() > 3: _put(f, e[2])
			else: f.set_amb(1.0); f.go([e[2][0]], func(): f.rotation.y = e[2][1]; _ground(f))
	for id in nodes.keys(): if not keep.has(id) and game.foot.with != id: nodes[id].queue_free(); nodes.erase(id)
	# strangers
	var T: Dictionary = game.world.towns.town(t); var want: int = 0 if h < 6.2 or h > 23.0 else clampi(int(game.st.life.D.t[t].pop / 130.0) + 1, 1, maxi(1, most - nodes.size() - 2)); want = mini(want, 5)
	if walkers.size() > want + 1: var w = walkers.pop_back(); w.queue_free()
	elif walkers.size() < want:
		var wm: String = CROWD[(walkers.size() + absi(hash(t))) % CROWD.size()]; for tr in CROWD.size(): if walkers.any(func(q): return q.who == wm): wm = CROWD[(CROWD.find(wm) + 1) % CROWD.size()]
		if not Folk.ready_for(wm): return
		var f := Folk.make(wm, "idle"); f.pose = "clasp" if wm in ["lady", "rose", "grace"] else ("hip" if wm in ["stan", "elias"] else "side"); add_child(f); walkers.append(f); f.position = _way(T); f.set_meta("in", false); f.set_tint([Color(1, 1, 1), Color(.8, .84, 1), Color(1, .9, .8), Color(.86, .95, .86)][randi() % 4]); f.speed = randf_range(1.0, 1.45)
		var sal := _b(T, ["saloon"], hash(t)); if h > 18.2 and sal.size() and walkers.size() < 5: var c: Array = SEATS[(walkers.size() * 4 + int(game.st.d.day)) % SEATS.size()]; f.play("idle2" if walkers.size() % 2 else "talk2"); _put(f, [sal.t * Vector3(c[0], .45, c[1]), sal.t.basis.get_euler().y + c[2], true, true])
		else: _go(f, T)
func _way(T: Dictionary) -> Vector3: var p: Vector3 = T.base * Vector3(lerpf(T.x0, T.x1, randf()), 0, T.zs + (randf_range(3.6, 4.8) * (1 if randf() < .5 else -1))); p.y = game.world.height(p.x, p.z); return p
func _go(f: Folk, T: Dictionary) -> void:
	f.go([_way(T)], func():
		var w := f.create_tween(); w.tween_interval(randf_range(2.0, 9.0)); w.tween_callback(func(): if is_instance_valid(f): _go(f, T)))
func _mood(P: Dictionary) -> String: return "sad" if P.md < .26 else ("tired" if P.hp < .4 else ("happy" if P.md > .72 else "calm"))
