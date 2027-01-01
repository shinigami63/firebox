extends Node3D
# The people of whatever town you are in, out and about at the right hour: at work, on their porch, in the saloon, asleep.
const Towns = preload("res://game/towns.gd")
const Solid = preload("res://game/solid.gd")
const Labour = preload("res://game/labour.gd")
const SEATS := [[1.25, 2.36, .16], [.46, 3.45, 1.73], [1.55, 4.24, 3.3], [2.34, 3.15, 4.87], [4.39, .67, 5.3], [3.07, .41, .59], [2.81, 1.73, 2.16], [4.13, 1.99, 3.73], [1.64, -1.84, 6.13], [.56, -1.04, 1.42], [1.36, .04, 2.99], [2.44, -.76, 4.56], [2.76, -3.65, 1.08], [3.15, -2.36, 2.65]]
const BAR := [[-2.22, -1.05], [-2.22, -2.35], [-2.22, -3.65]]      # standing at the bar, between the stools
# the hotel: x, z, facing, what the seat is for (d a meal, l the fire, w writing), and the way there from the door, the last point beside the chair
const HOTEL := [[-4.72, 4.58, PI, "d", [[-1.6, 2.29], [-3.85, 2.29], [-3.85, 4.4]]], [-4.72, 3.06, 0.0, "d", [[-1.6, 2.29], [-3.85, 2.29], [-3.85, 3.0]]], [-2.75, 4.58, PI, "d", [[-1.75, 4.4]]], [-2.75, 3.06, 0.0, "d", [[-1.75, 3.2]]], [-3.95, 1.63, PI, "d", [[-1.6, 2.29], [-3.95, 2.29]]], [-3.07, .75, -PI / 2, "d", [[-1.6, 1.6], [-2.3, .75]]], [-3.95, -.13, 0.0, "d", [[-1.6, -.6], [-3.95, -.8]]], [-4.83, .75, PI / 2, "d", [[-1.6, -.6], [-5.44, -.8], [-5.44, .6]]],
	[3.815, 1.42, PI, "l", [[2.6, 1.5], [3.4, .71]]], [4.485, 1.42, PI, "l", [[2.6, 2.4], [5.5, 2.3], [5.0, .72]]], [2.62, -.12, 1.99, "l", [[2.4, .78]]], [5.62, -.12, -1.99, "l", [[2.6, 2.4], [5.6, 2.3], [5.6, .75]]], [5.42, 3.60, PI / 2, "w", [[2.6, 3.4], [4.6, 3.6]]]]
const DESK := [1.20, -1.62]      # where the keeper of the hotel stands
const STAY := [[[6.6, 8.4, "d"], [8.4, 10.6, "l"], [18.0, 19.6, "d"], [19.6, 22.4, "l"]], [[7.0, 8.9, "d"], [12.1, 13.3, "d"], [18.4, 20.1, "d"]], [[7.3, 9.4, "d"], [13.9, 16.8, "l"], [20.0, 22.6, "l"]], [[6.7, 7.9, "d"], [10.3, 12.0, "l"], [12.0, 13.6, "d"], [18.2, 20.4, "d"]], [[8.0, 9.5, "d"], [15.0, 18.1, "w"], [18.6, 20.2, "d"], [20.2, 21.9, "l"]], [[7.6, 9.3, "d"], [12.2, 13.9, "d"], [16.0, 18.0, "l"], [18.9, 20.5, "d"]], [[6.9, 8.5, "d"], [9.0, 11.0, "w"], [18.0, 19.8, "d"], [20.5, 22.9, "l"]]]      # the day of each guest who sleeps here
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
		if Towns.ROOM.has(q.m) and absf(dx) < 1.4: dx = 1.7 if dx >= 0.0 else -1.7      # not in the doorway
		var B: Array = Towns.B[q.m]; return [q.t * Vector3(clampf(dx, -B[0] + .6, B[0] - .6), 0, B[1] + maxf(B[3], .0) * .5 + dz * (0.0 if B[3] > 0 else 1.0)), q.t.basis.get_euler().y + (k % 7 - 3) * .16, false]
	var mi := minds(P.t).find(P.id); if mi >= 0 and h >= 6.8 and h < 20.0: var S: Array = T.b.filter(func(q): return q.m == "store"); if mi < S.size(): return [S[mi].t * Vector3(-.9, .45, -4.65), S[mi].t.basis.get_euler().y, true]
	var bi := tends(P.t).find(P.id); if bi >= 0: return behind(T, bi) if h > 6.3 and h < 23.8 else []
	var hi := hosts(P.t).find(P.id); if hi >= 0 and h > 5.7 and h < 23.6: var q: Dictionary = T.b.filter(func(z): return z.m == "hotel" and z.x < 0)[hi]; return [q.t * Vector3(DESK[0], .45, DESK[1]), q.t.basis.get_euler().y, true, true, "desk"]
	if hi >= 0: return []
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
	var hot := _b(T, ["hotel"], k); if hot.size() and P.j != "child" and P.j != "barkeep":      # and those who can afford it eat at the hotel
		var eat := ""; if P.j in ["teacher", "doctor", "nurse", "preacher", "seamstress", "baker", "clerk", "owner", "driver"] and h > 12.0 and h < 13.2 and (k + dd * 2) % 3 == 0: eat = "d"
		elif (k + dd * 7) % 5 == 3 and h > 18.1 and h < 21.2: eat = "d" if h < 19.7 else "l"
		if eat != "": return [hot.t * Vector3(0, .45, 0), 0.0, true, true, "hot", hot, eat]
	if lab:
		var wk: Array = lab.place(P, T, h); if wk.is_empty(): wk = lab.store(P, T, h)
		if wk.size(): return wk
	if h < 17.5 + (k % 5) * .2 or P.j == "barkeep":
		match P.j:
			"clerk": var q := _b(T, ["store"], k); if q.size() and h > 7.0: return [q.t * Vector3(1.1, .45, -4.65), q.t.basis.get_euler().y, true]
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
	for P in game.st.life.here(t): if P.j not in ["child", "barkeep", "keeper", "old"] and not hosts(t).has(P.id) and not tends(t).has(P.id) and not minds(t).has(P.id): var v := absi(hash(P.id + "piano")) + ((1 << 36) if P.j in ["smith", "logger", "miner"] else 0); if v < bv: bv = v; pi_id = P.id      # somebody with time in the morning, if there is one
	return pi_id
var pi_key := ""; var pi_id := ""
var mi_key := ""; var mi_ids: Array = []
func minds(t: String) -> Array:            # who stands behind the counter of every shop, from seven until eight in the evening
	var key := t + str(int(game.st.d.day) / 6); if key == mi_key: return mi_ids
	mi_key = key; mi_ids = []; var n: int = game.world.towns.town(t).get("b", []).filter(func(q): return q.m == "store").size(); if n == 0: return mi_ids
	var B := tends(t) + hosts(t); var J := ["keeper", "clerk", "idle", "seamstress", "owner", "hand", "baker", "farmer", "docker", "logger", "miner"]
	var L: Array = game.st.life.here(t).filter(func(P): return P.sp != "me" and not P.id in B and P.j in J and game.st.life.age(P) >= 17); var rank := func(P) -> int: return J.find(P.j) * 1000 + absi(hash(P.id + "shop")) % 1000
	L.sort_custom(func(a, b): return rank.call(a) < rank.call(b)); for P in L.slice(0, n): mi_ids.append(P.id)
	return mi_ids
var ba_key := ""; var ba_ids: Array = []
func behind(T: Dictionary, i: int) -> Array:            # his place behind his own bar
	var L: Array = T.b.filter(func(q): return q.m == "saloon"); var a: int = L.find(_b(T, ["saloon"], hash(T.id))); if L.is_empty(): return []
	var q: Dictionary = L[(a + i) % L.size()]; return [q.t * Vector3(-4.05, .45, -1.9), q.t.basis.get_euler().y + PI / 2, true, true, "desk"]
func tends(t: String) -> Array:            # who stands behind the bars of a town: the saloon keepers, or somebody hired to
	var key := t + str(int(game.st.d.day) / 6); if key == ba_key: return ba_ids
	ba_key = key; ba_ids = []; var n: int = game.world.towns.town(t).get("b", []).filter(func(q): return q.m == "saloon").size(); if n == 0: return ba_ids
	for P in game.st.life.here(t): if P.j == "barkeep" and ba_ids.size() < n: ba_ids.append(P.id)
	if ba_ids.size() < n:
		var L: Array = game.st.life.here(t).filter(func(P): return P.sp != "me" and P.j in ["idle", "owner", "hand", "clerk", "baker", "farmer", "docker", "miner", "logger"] and game.st.life.age(P) >= 20); var rank := func(P) -> int: return ["idle", "owner", "clerk", "hand", "baker", "farmer", "docker", "miner", "logger"].find(P.j) * 1000 + absi(hash(P.id + "bar")) % 1000
		L.sort_custom(func(a, b): return rank.call(a) < rank.call(b)); for P in L.slice(0, n - ba_ids.size()): ba_ids.append(P.id)
	return ba_ids
var ho_key := ""; var ho_ids: Array = []
func hosts(t: String) -> Array:            # who keeps the hotels of a town: one of its own people, or somebody who came for the work
	var key := t + str(int(game.st.d.day) / 6); if key == ho_key: return ho_ids
	ho_key = key; ho_ids = []; var n: int = game.world.towns.town(t).get("b", []).filter(func(q): return q.m == "hotel" and q.x < 0).size(); if n == 0: return ho_ids
	var L: Array = game.st.life.here(t).filter(func(P): return P.sp != "me" and P.j in ["wife", "owner", "seamstress", "baker", "clerk", "nurse", "idle", "teacher"] and game.st.life.age(P) >= 20); var rank := func(P) -> int: return ["wife", "owner", "seamstress", "baker", "clerk", "idle", "nurse", "teacher"].find(P.j) * 1000 + absi(hash(P.id + "desk")) % 1000
	L = L.filter(func(P): return not tends(t).has(P.id) and not minds(t).has(P.id))
	if L.size() < n: L = game.st.life.D.p.values().filter(func(P): return P.sp != "me" and not tends(t).has(P.id) and (P.t == t or not game.world.towns.town(P.t).get("rail", false)) and P.j not in ["child", "old", "barkeep", "keeper", "preacher", "doctor"] and game.st.life.age(P) >= 20); rank = func(P) -> int: return (0 if P.t == t else 100000) + absi(hash(P.id + t)) % 100000
	L.sort_custom(func(a, b): return rank.call(a) < rank.call(b)); for P in L.slice(0, n): ho_ids.append(P.id)
	return ho_ids
func host_of(t: String, q) -> String:      # the keeper of this very hotel
	var L: Array = game.world.towns.town(t).get("b", []).filter(func(z): return z.m == "hotel" and z.x < 0); var i := L.find(q); var H := hosts(t); return H[i] if i >= 0 and i < H.size() else ""
func playing(h: float) -> bool: return (h > 7.7 and h < 10.2) or (h > 11.6 and h < 13.6) or (h > 17.3 and h < 23.4)
func visitors(t: String, h: float) -> Array:       # people from other places who happen to be here today. You never know who
	var key := t + str(int(game.st.d.day)); if key != vi_key:
		vi_key = key; vi = []; stay = []; var all: Array = game.st.life.D.p.values(); var rng := RandomNumberGenerator.new(); rng.seed = hash(key) + 5
		var beds: int = 7 * game.world.towns.town(t).get("b", []).filter(func(q): return q.m == "hotel" and q.x < 0).size(); for i in 40 + beds * 6:
			if (vi.size() >= 7 and stay.size() >= beds) or all.is_empty(): break
			var P: Dictionary = all[rng.randi() % all.size()]; if P.t == t or P.sp == "me" or P.j in ["child", "old", "barkeep", "keeper"] or game.st.life.age(P) < 18 or hosts(t).has(P.id) or tends(t).has(P.id) or minds(t).has(P.id) or (vi + stay).any(func(q): return q.id == P.id): continue
			if vi.size() < 7: vi.append(P)
			else: stay.append(P)      # those who have a room at the hotel
	var W := [[6.5, 12.4], [10.8, 18.4], [15.5, 23.0], [7.1, 11.0], [11.6, 14.4], [17.8, 23.6], [18.6, 23.2]]; var o := []; for i in vi.size(): if h > W[i][0] and h < W[i][1]: o.append(vi[i])
	return o
var vi_key := ""; var vi := []; var stay := []
func lodgers(t: String, h: float) -> Array:      # [person, which hotel, what for] of everybody who stays the night and is downstairs now
	visitors(t, h); var H: Array = game.world.towns.town(t).b.filter(func(q): return q.m == "hotel" and q.x < 0); var o := []
	for i in stay.size(): for w in STAY[i % 7]: if h > w[0] and h < w[1] and i / 7 < H.size(): o.append([stay[i], H[i / 7], w[2]])
	return o
var bed := {}                # person id -> [which hotel, which seat, what for]
func _tables(L: Array) -> void:             # and so does everybody in the hotel. Who finds no seat stays upstairs
	var here := {}; for e in L: if e[2].size() > 6: here[e[1].id] = [int(e[2][5].i), e[2][6]]
	for id in bed.keys(): if not here.has(id) or here[id][0] != bed[id][0] or here[id][1] != bed[id][2]: bed.erase(id)
	for e in L.duplicate():
		if e[2].size() < 7: continue
		var id: String = e[1].id; var S: Dictionary = e[2][5]; var n := HOTEL.size(); var kind: String = e[2][6]
		if not bed.has(id):
			var k := absi(hash(id + str(int(game.st.d.day)))) % n; var used := {}; for b in bed.values(): if b[0] == int(S.i): used[b[1]] = 1
			for want in [kind, "l", "w"] if kind != "d" else ["d"]:
				for i in n: var c := (k + i * 5) % n; if not used.has(c) and HOTEL[c][3] == want: bed[id] = [int(S.i), c, kind]; break
				if bed.has(id): break
			if not bed.has(id): L.erase(e); continue
		var q: Array = HOTEL[bed[id][1]]; e[2] = [S.t * Vector3(q[0], .45, q[1]), S.t.basis.get_euler().y + q[2], true, true, "table" if q[3] != "l" else "chair"]
func _chairs(L: Array) -> void:             # everybody in the saloon gets a place of his own
	var here := {}; for e in L: if e[2].size() == 6: here[e[1].id] = 1
	for id in seat.keys(): if not here.has(id): seat.erase(id)
	for e in L:
		if e[2].size() != 6: continue
		var id: String = e[1].id; var S: Dictionary = e[2][5]; var n := SEATS.size() + BAR.size()
		if not seat.has(id):
			var k := absi(hash(id + str(int(game.st.d.day)))) % n; var used: Array = seat.values(); for i in n: if not used.has((k + i * 5) % n): seat[id] = (k + i * 5) % n; break
			if not seat.has(id): seat[id] = k
		var c: int = seat[id]; var y: float = S.t.basis.get_euler().y
		if c < SEATS.size(): e[2] = [S.t * Vector3(SEATS[c][0], .45, SEATS[c][1]), y + SEATS[c][2], true, true]
		else: var b: Array = BAR[c - SEATS.size()]; e[2] = [S.t * Vector3(b[0], .45, b[1]), y - PI / 2, true]
func body(P: Dictionary) -> String: return P.m + "2" if P.j == "child" and P.m in ["boy", "girl"] and game.st.life.age(P) >= 8.6 else P.m
func _put(f: Folk, s: Array) -> void:
	f.position = s[0]; f.rotation.y = s[1]; f.set_amb(.24 if s[2] else 1.0); f.set_meta("in", s[2]); var how: String = s[4] if s.size() > 4 and s[4] is String else ""; f.sit = s.size() > 3 and how != "desk"
	if f.sit: f.pose = how if how in ["piano", "table"] else "lap"; f.top = .66 if f.pose == "lap" else (.80 if f.pose == "piano" else .775)
	elif how == "desk": f.pose = "counter"; f.top = 1.11
	elif f.pose in ["lap", "piano", "table", "counter"]: f.pose = "side"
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
	if q.m == "hotel" and s.size() > 0 and (q.t.affine_inverse() * s[0]).z < 5.3:      # in at the door and round the furniture to the chair
		var l: Vector3 = q.t.affine_inverse() * s[0]; var o := [q.t * Vector3(0, 0, 9.0), q.t * Vector3(0, 0, 6.3), q.t * Vector3(0, 0, 4.0)]; var way: Array = [[-.75, .3], [-.75, -1.4]] if l.z < -1.3 else []
		for c in HOTEL: if absf(c[0] - l.x) < .3 and absf(c[1] - l.z) < .3: way = c[4]
		for w in way: o.append(q.t * Vector3(w[0], 0, w[1]))
		return o
	if q.m == "saloon" and (q.t.affine_inverse() * s[0]).x < -3.6: return [q.t * Vector3(0, 0, 9.4), q.t * Vector3(0, 0, 6.8), q.t * Vector3(0, 0, 4.4), q.t * Vector3(-2.4, 0, 1.4), q.t * Vector3(-4.05, 0, 1.2)]      # round the end of the bar
	var B: Array = Towns.B[q.m]; if Towns.ROOM.has(q.m) and Towns.ROOM[q.m].r[3] > 5.0 and q.m != "shed": var n: float = Towns.ROOM[q.m].r[3]; return [q.t * Vector3(0, 0, B[1] + maxf(B[3], 0.0) + .7), q.t * Vector3(0, 0, B[1] + .7), q.t * Vector3(0, 0, n - 1.4)]
	return [q.t * Vector3(0, 0, B[1] + maxf(B[3], 0.0) + .7)] + ([q.t * Vector3(0, 0, B[1] + B[3] * .5)] if B[3] > 0.0 else [])
var au := {}
var in_h := 0.0; var fork := 3.0
func _hotel_sounds(dt: float, at: Vector3, T: Dictionary, h: float) -> void:       # clock, fire, low talk and cutlery at meals
	if not au.has("h_talk"):
		for q in [["h_talk", "murmur_loop", 4.0, 26.0], ["h_fire", "fire_loop", 1.6, 12.0], ["h_clock", "room_loop", 1.8, 11.0]]:
			var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = q[2]; p.max_distance = q[3]; p.volume_db = -60.0; p.attenuation_filter_cutoff_hz = 9000.0; add_child(p); au[q[0]] = p; var s: AudioStreamOggVorbis = load("res://audio/%s.ogg" % q[1]).duplicate(); s.loop = true; p.stream = s
	var S := {}; if not T.is_empty(): for q in T.b: if q.m == "hotel" and q.x < 0 and at.distance_to(q.t.origin) < 34.0: S = q; break
	var l: Vector3 = S.t.affine_inverse() * at if not S.is_empty() else Vector3(99, 0, 99); var inside: bool = absf(l.x) < 6.4 and l.z > -2.5 and l.z < 5.4; in_h = move_toward(in_h, 1.0 if inside else 0.0, dt * 2.2); var n := 0; var eat := 0
	if not S.is_empty(): for id in bed: if bed[id][0] == int(S.i) and nodes.has(id) and nodes[id].sit: n += 1; eat += 1 if HOTEL[bed[id][1]][3] == "d" else 0
	for q in [["h_talk", Vector3(-3.5, 1.5, 2.5) if eat > 1 else Vector3(4.1, 1.5, .6), lerpf(-30.0, -21.0, clampf(n / 7.0, 0, 1)) + lerpf(-9.0, 0.0, in_h), n > 1], ["h_fire", Vector3(4.15, .7, -1.9), lerpf(-20.0, -10.0, in_h), true], ["h_clock", Vector3(1.12, 3.0, -2.2), lerpf(-24.0, -13.0, in_h), true]]:
		var p: AudioStreamPlayer3D = au[q[0]]; var on: bool = q[3] and not S.is_empty(); if on: p.global_position = S.t * q[1]
		p.volume_db = lerpf(p.volume_db, q[2] if on else -60.0, minf(1.0, dt * 2.2))
		if on and not p.playing: p.play(randf() * 12.0)
		elif not on and p.playing and p.volume_db < -52.0: p.stop()
	if eat > 0: fork -= dt * (.5 + eat * .22); if fork < 0.0: fork = randf_range(1.6, 5.0); var c: Array = bed.values().filter(func(b): return b[0] == int(S.i) and HOTEL[b[1]][3] == "d").pick_random(); var e: Array = HOTEL[c[1]]; game.sound.one("cutlery%d" % (randi() % 3), S.t * Vector3(e[0] + sin(e[2]) * .5, 1.25, e[1] + cos(e[2]) * .5), lerpf(-24.0, -14.0, in_h), randf_range(.94, 1.08))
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
	_hotel_sounds(dt, at, T, h)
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
	for e in lodgers(t, h): var q: Dictionary = e[1]; L.append([Vector2(q.t.origin.x - at.x, q.t.origin.z - at.z).length(), e[0], [q.t * Vector3(0, .45, 0), 0.0, true, true, "hot", q, e[2]]])
	for i in hosts(t).size():      # a keeper who came from elsewhere is not on the list of the town
		var P: Dictionary = game.st.life.D.p.get(hosts(t)[i], {}); if P.is_empty() or P.t == t or h <= 5.7 or h >= 23.6: continue
		var q: Dictionary = T0.b.filter(func(z): return z.m == "hotel" and z.x < 0)[i]; var w: Vector3 = q.t * Vector3(DESK[0], .45, DESK[1]); L.append([Vector2(w.x - at.x, w.z - at.z).length(), P, [w, q.t.basis.get_euler().y, true, true, "desk"]])
	_chairs(L); _tables(L); L.sort_custom(func(a, b): return a[0] < b[0]); var keep := {}
	for e in L.slice(0, most):
		if e[0] > 130.0: break
		var P: Dictionary = e[1]; keep[P.id] = 1; var f: Folk = nodes.get(P.id)
		var mo := body(P); if f != null and f.who != mo: f.queue_free(); nodes.erase(P.id); f = null
		if f == null:
			if not Folk.ready_for(mo): continue
			f = Folk.make(mo, "idle"); f.pose = (["clasp", "side", "clasp"] if P.s == "f" else ["side", "hip", "side", "clasp"])[absi(hash(P.id)) % 3]; add_child(f); nodes[P.id] = f; f.clear = open_at; _put(f, e[2]); _room(f); f.mood = _mood(P); f.set_meta("s", e[2][0])
			if P.j == "child": f.scale = Vector3.ONE * clampf((.80 + game.st.life.age(P) * .0585) / f.h, .7, 1.16)
			return           # one new face at a time, so nothing stutters
		elif f.position.distance_to(e[2][0]) < .7 and f.walk_to.is_empty() and game.foot.with != P.id and e[2][2]:      # still where he belongs: after a talk he turns back to what he did
			if f.get_meta("s") != e[2][0]: f.set_meta("s", e[2][0]); _put(f, e[2])
		elif f.get_meta("s").distance_to(e[2][0]) > .6 and game.foot.with != P.id:
			f.set_meta("s", e[2][0]); var far: float = f.position.distance_to(at); var s: Array = e[2]; var D := _door(s); var hid: bool = s[2] or s.size() > 3
			var long: bool = f.position.distance_to(s[0]) > 40.0; var g0: Vector3 = lab.gate(f.position, at) if long else Vector3.INF; var g1: Vector3 = lab.gate(s[0], at) if long and far > 30.0 else Vector3.INF
			if far > 45.0 and s[0].distance_to(at) > 25.0: _put(f, s)
			elif lab.same(f.position, s[0]): f.go([s[0]], _arrive.bind(f, s, false))
			elif g0 != Vector3.INF: f.go([g0], func(): if is_instance_valid(f): _put(f, s))      # home from work: out of the yard, and he is gone
			else:
				if g1 != Vector3.INF: f.position = g1; f.sit = false; f.set_meta("in", false); _ground(f)
				var P0 := []
				if f.get_meta("in") or f.sit:       # out through the door on his own feet, when somebody can see it
					var o := _door([f.position]); o.reverse(); f.pose = "side" if f.pose in ["lap", "piano", "table", "counter"] else f.pose; f.sit = false; f.set_meta("in", false)
					if o.size() > 2 and D.size() > 2 and o[-1].distance_to(D[0]) < .1: P0 = o.slice(0, -2); D = D.slice(3)      # from one chair to another in the same house
					elif o.size() and far < 26.0: P0 = o
					elif o.size(): f.position = o[-1]; _ground(f)
				f.set_amb(1.0); var P2: Array = P0 + _route(P0[-1] if P0.size() else f.position, D[0] if D.size() else s[0]); if D.size(): P2 += D.slice(1); if not hid or s[0].distance_to(at) < 30.0: P2.append(s[0])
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
