extends Node3D
# Every town and village: where each building stands, and putting them up around you as you come near.
const Kit = preload("res://game/kit.gd")
const Street = preload("res://game/street.gd")
const Solid = preload("res://game/solid.gd")
const Yards = preload("res://game/yards.gd")
const Labour = preload("res://game/labour.gd")
# half width, half depth (front faces +z), floor height, how far a porch reaches out in front
const B := {"saloon": [5.6, 6.1, .45, 2.6], "store": [4.6, 5.6, .45, 2.4], "stable": [6.1, 8.1, .1, 0], "church": [4.1, 7.1, .4, 0], "hotel": [6.6, 5.6, .45, 2.8], "smithy": [4.4, 4.1, .1, 0], "barn": [5.2, 7.2, .1, 0], "shed": [4.2, 11.6, .0, 0], "warehouse": [11.2, 5.6, .9, 2.6], "elevator": [4.4, 4.4, .2, 0], "windpump": [1.6, 1.6, 0, 0], "farm": [4.8, 3.6, .4, 2.2], "house0": [4.2, 3.2, .15, 2.0], "house1": [4.7, 3.4, .15, 0], "house2": [3.7, 3.0, .15, 2.0], "house3": [5.7, 3.7, .15, 0], "cottage": [3.25, 2.85, .3, 1.6], "sawmill": [12.35, 5.4, .14, 0], "mine": [10.0, 8.0, .2, 0], "factory": [14.0, 9.0, .2, 0]}
const PAD := {"sawmill": [24.0, 13.4], "mine": [21.0, 14.5]}      # stacks and heaps around these need level ground too
# parts of the works that stand outside their walls: log piles, stacks of boards, the engine house
const PARTS := {"cottage": [[-2.75, 2.92, -1.45, 3.28, .77], [2.58, 2.92, 3.12, 3.44]], "elevator": [[4.2, -2.55, 5.3, 2.55], [10.2, -2.55, 10.8, 2.55], [4.2, -2.55, 10.7, 2.55, .21]], "warehouse": [[-10.4, 5.75, -8.6, 6.75], [8.75, 5.75, 10.4, 6.75], [4.2, 5.85, 5.0, 6.7], [-5.25, 5.75, -3.3, 6.45], [-1.2, 8.1, 1.2, 8.42, .60], [-1.2, 8.1, 1.2, 8.75, .34]]}
static func parts(key, m: String, t: Transform3D) -> void: for k in PARTS.get(m, []): Solid.add(key, t, k[0], k[1], k[2], k[3], -.5, k[4] if k.size() > 4 else 2.6, k.size() < 5)      # a fifth number: a floor of that height to step on
const RAILS := {"saloon": .84, "hotel": .72, "farm": 1.30}      # the opening in the porch railing, to each side of the door
# rooms you can walk into: [x0, z0, x1, z1], the door [x0, x1], and what stands in the way
const ROOM := {
	"saloon": {r = [-5.2, -5.7, 5.2, 5.85], door = [-.85, .85], block = [[-5.2, -5.4, -2.75, .5], [.75, 2.65, 2.05, 3.95], [2.95, .55, 4.25, 1.85], [.85, -1.55, 2.15, -.25], [2.95, -3.85, 4.25, -2.55], [-1.05, -5.05, -.15, -4.15], [3.3, -5.7, 5.2, -4.8]]},
	"hotel": {r = [-6.335, -2.4, 6.335, 5.35], door = [-.62, .62], block = [[-6.4, -2.4, -1.33, -1.22], [-.20, -2.4, 2.55, -.60], [2.55, -2.4, 6.34, -1.55], [3.34, 1.0, 4.96, 1.88], [2.20, -.62, 3.04, .40], [5.20, -.62, 6.04, .40], [3.78, -.32, 4.52, .42], [-4.96, 2.76, -4.48, 4.88], [-5.21, 3.35, -4.23, 4.29], [-2.99, 2.76, -2.51, 4.88], [-3.24, 3.35, -2.26, 4.29], [-4.19, -.34, -3.71, 1.84], [-5.04, .51, -2.86, .99], [-4.52, .18, -3.38, 1.32], [-6.4, 1.70, -5.80, 3.10], [5.10, 3.02, 6.4, 4.18], [5.75, 4.70, 6.4, 5.4], [-6.4, 4.70, -5.75, 5.4], [1.42, 4.82, 1.82, 5.4], [-.98, 4.62, -.76, 5.4], [.76, 4.62, .98, 5.4]]},
	"cottage": {r = [-3.035, -2.635, 3.035, 2.6], door = [-.38, .38], block = [[-3.04, -2.64, -1.95, -.60], [-2.95, -.50, -2.05, .02], [-3.04, 1.28, -2.5, 2.05], [.78, -2.64, 1.72, -1.78], [1.76, -2.5, 2.1, -2.18], [2.1, -2.64, 3.04, -2.2], [1.6, .12, 2.64, .88], [1.85, -.40, 2.29, .12], [1.9, .92, 2.36, 1.42], [-.92, -2.64, .32, -2.25], [-1.85, -2.64, -1.0, -2.3], [1.98, 1.55, 2.95, 2.5]]},
	"store": {r = [-3.72, -5.2, 3.72, 5.35], door = [-.5, .5], block = [[-2.5, -4.1, 2.5, -3.1], [-2.4, .7, -1.2, 1.8], [1.1, 1.0, 2.7, 2.0], [1.4, -.8, 2.1, 0.0], [-2.1, -1.2, -1.4, -.5]]},
	"warehouse": {r = [-10.75, -5.3, 10.75, 5.35], door = [-1.25, 1.25], block = [[-10.4, -5.1, -6.4, -3.1], [-10.3, 3.6, -7.1, 4.75], [9.2, -5.0, 10.6, -1.8], [7.3, 2.75, 9.9, 3.65], [4.95, -4.3, 6.25, -3.1], [1.1, -5.1, 2.5, -4.7], [-7.35, -.15, -7.05, .15], [-3.75, -.15, -3.45, .15], [3.45, -.15, 3.75, .15], [7.05, -.15, 7.35, .15]]},
	"stable": {r = [-2.55, -7.7, 2.55, 7.9], door = [-1.9, 1.9], back = [-1.9, 1.9], block = []},
	"shed": {r = [-3.7, -11.2, 3.7, 11.3], door = [-2.5, 2.5], block = [[-1.6, -9.4, 1.6, 9.5], [2.8, -7.2, 3.7, -1.9], [-3.7, 4.8, -2.9, 6.5], [-3.7, 3.4, -2.9, 4.4]]}}
const BACK := 2.6
var in_q = null      # the building you are in
func shut(q: Dictionary) -> bool: return q.m == "store" and (world.hour < 7.0 or world.hour >= 20.0)      # the shop keeps hours
const NAMES := {"saloon": ["The Iron Horse", "The Silver Spur", "Red Lantern", "The Last Chance", "Golden Bell", "The Blue Door"], "store": ["General Store", "Dry Goods", "Trading Post"], "stable": ["Livery Stable"], "hotel": ["Grand Hotel", "Railway Hotel", "Union House"], "smithy": ["Blacksmith"], "warehouse": ["Harbour Company", "Import and Export", "Customs"], "elevator": ["Grain"], "sawmill": ["Saw Mill"]}
var world
var T := {}                  # id -> town {id, name, kind, size, base: Transform3D, b: [ {m, t, name} ], rail}
var live := {}               # id -> {nodes, left}
var home_pads: Array = []
var flats: Array = []
var tick := 0.0
func town(id: String) -> Dictionary: return T.get(id, {})
func on_line(q: Dictionary, out: Array) -> bool: return out.any(func(o):
	if PAD.has(o.m) and o.x < 0: var l: Vector3 = o.t.affine_inverse() * q.t.origin; return absf(l.x) < PAD[o.m][0] + q.r - 2.0 and absf(l.z) < PAD[o.m][1] + q.r - 2.0      # nor in the yard of the mine or the mill
	return o.x < 0 and Vector2(o.t.origin.x - q.t.origin.x, o.t.origin.z - q.t.origin.z).length() < o.r + q.r - 3.0)
func stands(id: String, q: Dictionary) -> bool:       # is this house built yet
	if q.x < 0: return true
	var g = world.get_parent().get("st"); return g != null and g.life != null and q.x < g.life.houses(id) and not on_line(q, T[id].b)
func nearest(p: Vector3, lim := 400.0) -> String:
	var best := ""; var bd := lim
	for id in T: var o: Vector3 = T[id].mid; var d := Vector2(o.x - p.x, o.z - p.z).length(); if d < bd: bd = d; best = id
	return best
# ---------- planning: decide once, the same every time
func plan(id: String, nm: String, kind: String, size: int, base: Transform3D, rail: bool, ground: Callable) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + 7; var L := []; var zs := 62.0 if rail else 0.0; var row := [[], []]
	var main = [["store"], ["saloon", "store", "stable", "smithy"], ["saloon", "store", "hotel", "stable", "smithy", "saloon"], ["hotel", "saloon", "store", "stable", "smithy", "saloon", "hotel", "store"]][size]; var k := 0
	for m in main: row[k % 2].append(m); k += 1
	for i in [2, 5, 9, 15][size]: row[k % 2].append("house%d" % rng.randi_range(0, 3)); k += 1
	var street := []; var ends := [0.0, 0.0]
	for side in 2:
		var xs := {1: 2.0, -1: -2.0}; var n := 0
		for m in row[side]:
			var d: Array = B[m]; var s: int = 1 if n % 2 == 0 else -1; n += 1; var x: float = xs[s] + s * (d[0] + rng.randf_range(1.6, 3.6)); if m == "smithy" and id == "pinegate": x += s * 2.6; xs[s] = x + s * 2.6      # steep there: a level floor needs room to the neighbours
			xs[s] = (xs[s] if m == "smithy" and id == "pinegate" else x) + s * d[0]; ends[0] = minf(ends[0], x - d[0]); ends[1] = maxf(ends[1], x + d[0])
			var z: float = zs + (1 if side else -1) * (6.5 + d[3] + d[1] + rng.randf_range(0, 1.2)); L.append([m, x, z, PI if side else 0.0, d])
	var L2 := []        # room to grow: houses that stand only when enough people live here
	for i in 14:
		var side := i % 2; var m := "house%d" % rng.randi_range(0, 3); var d: Array = B[m]; var s: int = 1 if (i / 2) % 2 == 0 else -1; var e: float = ends[1] if s > 0 else ends[0]; var x: float = e + s * (30.0 + (i / 4) * 15.0 + rng.randf_range(0, 3)); L2.append([m, x, zs + (1 if side else -1) * (6.5 + d[3] + d[1] + rng.randf_range(0, 2.0)), PI if side else 0.0, d, i])
	if size > 0 or rng.randf() < .5: var cx: float = ends[1] + 16.0; L.append(["church", cx, zs + 16.0, PI, B.church]); ends[1] = cx + 4.0
	# what the place lives from
	var wx: float = ends[0] - 22.0; var ex: float = ends[1] + 26.0
	match kind:
		"farm", "rest", "market": for i in 3: L.append([["barn", "farm", "windpump"][i], wx - i * 17.0, zs + 14.5 + (i % 2) * 14.0, [PI, PI, 0.0][i], B[["barn", "farm", "windpump"][i]]])
		"cattle": for i in 4: L.append([["barn", "windpump", "barn", "farm"][i], wx - i * 17.0, zs + 14.5 + (i % 2) * 16.0, PI, B[["barn", "windpump", "barn", "farm"][i]]])
		"grain": L.append(["elevator", ex if not rail else 78.0, 14.0 if rail else zs + 14.0, 0.0, B.elevator]); L.append(["elevator", ex + 20.0 if not rail else 98.0, 14.0 if rail else zs + 14.0, 0.0, B.elevator]); L.append(["windpump", wx, zs + 14.0, 0.0, B.windpump]); L.append(["barn", wx - 18.0, zs + 14.5, PI, B.barn])
		"wood": L.append(["sawmill", wx - 14.0, zs + 21.5, PI, B.sawmill] if id != "pinegate" else ["sawmill", 20.0, -34.0, 0.0, B.sawmill])      # at Pinegate it stands across the line from the station, where the boards are loaded
		"coal", "ore", "copper", "salt": L.append(["mine", wx - 14.0, zs + 19.0, PI, B.mine] if id != "highcrag" else ["mine", 39.0, -18.6, 0.0, B.mine])      # at Highcrag the coal falls straight into the wagons
		"oil": L.append(["warehouse", wx - 14.0, zs + 15.0, PI, B.warehouse])
		"port": for i in 3: L.append(["warehouse", wx - 16.0 - i * 27.0, zs - 15.0, 0.0, B.warehouse])
		"fish": L.append(["barn", wx, zs + 14.5, PI, B.barn])
	if id == "millbrook": L.append(["shed", 128.0, 40.0, -PI / 2, B.shed])
	if id in ["port", "cen", "iron"]: L.append(["shed", maxf(128.0, ends[1] + 26.0), 40.0, -PI / 2, B.shed])
	var y0 := base.origin.y - .75; var prof := func(x: float) -> float:       # the height of the street at this point, evened out
		var a := 0.0; for kk in 9: var w := base * Vector3(x + (kk - 4) * 9.0, 0, zs); a += ground.call(w.x, w.z) / 9.0
		return clampf(a, y0 - 1.8 - absf(x) * .06, y0 + 1.8 + absf(x) * .06) if rail else a      # a town with a station keeps to the level of its platform
	var flat := {}
	if rail and not world.KINDS.has(id):
		var xa: float = minf(ends[0], -60.0); var xb: float = maxf(ends[1], 60.0); for q in L: xa = minf(xa, q[1] - q[4][0]); xb = maxf(xb, q[1] + q[4][0])
		var P := PackedFloat32Array(); var s0: float = xa - 60.0
		while s0 < xb + 72.0: P.append(prof.call(s0)); s0 += 8.0
		flat = {id = id, o = base.origin, ux = Vector2(base.basis.x.x, base.basis.x.z).normalized(), x0 = xa - 26.0, x1 = xb + 36.0, z0 = 2.0, z1 = zs + 24.0, s0 = xa - 60.0, p = P, y0 = y0, zs = zs}; flats.append(flat)
	var lie := func(x: float, z: float) -> float: var gg: float = ground.call(x, z); return gg if flat.is_empty() else load("res://game/land.gd").graded(flat, x, z, gg)
	var out := []; var i := 0
	var L3 := [["cottage", 91.0, 29.0, PI, B.cottage]] if id == "millbrook" else []      # your father's, between the platform and the engine shed. Last in the list, so that the numbers of all the others stay as they are
	for q in L + L2 + L3:
		var t := base * Transform3D(Basis(Vector3.UP, q[3]), Vector3(q[1], 0, q[2])); var hw: float = q[4][0]; var hd: float = q[4][1]; var ys := []
		for c in [[0, 0], [hw, hd], [-hw, hd], [hw, -hd], [-hw, -hd]]: var w := t * Vector3(c[0], 0, c[1]); ys.append(lie.call(w.x, w.z))
		ys.sort(); if ys[4] - ys[0] > (16.0 if PAD.has(q[0]) else 9.0) and q[0] != "shed": continue        # too steep to build
		t.origin.y = (lerpf(ys[2], y0, .9) if rail and absf(q[1]) < 125.0 else ys[2]) if absf(q[2] - zs) > 30.0 else clampf(lerpf(ys[2], prof.call(q[1]), .8), prof.call(q[1]) - .2, prof.call(q[1]) + .3); var nmx := ""; if NAMES.has(q[0]): nmx = NAMES[q[0]][(hash(id) + i) % NAMES[q[0]].size()]
		out.append({m = q[0], t = t, name = nmx, r = Vector2(q[4][0], q[4][1]).length() + 2.0, i = i, x = q[5] if q.size() > 5 else -1}); i += 1
	var S := []; var x0: float = ends[0] - 22.0
	while x0 < ends[1] + 30.0: var w := base * Vector3(x0, 0, zs); S.append(Vector3(w.x, lerpf(prof.call(x0), lie.call(w.x, w.z), smoothstep(4.0, 20.0, maxf(ends[0] - x0, x0 - ends[1] - 8.0))), w.z)); x0 += 8.0      # out at the ends it comes down to the country
	var n_main := S.size()
	if rail:       # the way from the station up to the street
		var z := 20.0
		while z < zs - 5.0: var w := base * Vector3(0, 0, z); S.append(Vector3(w.x, lerpf(y0, prof.call(0.0), smoothstep(32.0, zs - 8.0, z)), w.z)); z += 8.0
	for j in 2: for a in range(1, S.size() - 1): if absf(S[a].x - S[a - 1].x) + absf(S[a].z - S[a - 1].z) < 20 and absf(S[a].x - S[a + 1].x) + absf(S[a].z - S[a + 1].z) < 20: S[a].y = (S[a - 1].y + S[a].y * 2.0 + S[a + 1].y) * .25
	for q in out:      # a house stands at the height of the street before its own door
		var l: Vector3 = base.affine_inverse() * q.t.origin; if PAD.has(q.m) and n_main > 0: q.t.origin.y = clampf(q.t.origin.y, S[0].y - 1.0, S[0].y + 1.0)      # the works at the end of the road, not on a bank over it
		if absf(l.z - zs) > 30.0 or n_main < 2 or l.x < ends[0] - 5.0 or l.x > ends[1] + 5.0: continue
		var at := func(x: float) -> float: var u := clampf((x - (ends[0] - 22.0)) / 8.0, 0.0, n_main - 1.001); return lerpf(S[int(u)].y, S[int(u) + 1].y, u - int(u))
		var sy: float = at.call(l.x); var lo := sy - .15; if B[q.m][2] < .2: lo = maxf(lo, maxf(at.call(l.x - B[q.m][0]), at.call(l.x + B[q.m][0])) - (.12 if q.m == "stable" else (-.1 if q.m == "smithy" else .3)))      # a floor near the ground: no earth coming in at the uphill corner
		q.t.origin.y = clampf(q.t.origin.y, lo, maxf(lo, sy + .3))
	T[id] = {id = id, name = nm, kind = kind, size = size, base = base, b = out, rail = rail, street = S, mid = base * Vector3(0, 0, zs * .6), x0 = ends[0], x1 = ends[1], zs = zs}
	for j in S.size(): home_pads.append([S[j].x, S[j].z, (5.5 if j > 1 and j < n_main - 3 else 3.2) if j < n_main else 2.9, S[j].y])      # the lane from the station is narrow, houses stand close beside it
	for q in out: if q.x < 0 or not on_line(q, out): var B_: Array = B[q.m] if not PAD.has(q.m) else PAD[q.m] + [0.0, 0.0]; home_pads.append([q.t.origin.x, q.t.origin.z, maxf(q.r, Vector2(B_[0], B_[1]).length()), q.t.origin.y - (.2 if q.m == "smithy" else .06), B_[0] + .8, B_[1] + .8 + B_[3] * .5, q.t.basis.x.x, q.t.basis.x.z, B_[3] * .5])
# ---------- putting up what is near
func update(dt: float, cam: Vector3, fast := false) -> void:
	tick -= dt
	if tick <= 0.0 or fast:
		tick = .5
		for id in T:
			var o: Vector3 = T[id].mid; var d := Vector2(o.x - cam.x, o.z - cam.z).length()
			if d < 1700.0 and not live.has(id): live[id] = {nodes = [], left = T[id].b.filter(func(q): return stands(id, q)), extra = true}
			elif d > 2500.0 and live.has(id):
				for n in live[id].nodes: n.queue_free()
				Solid.drop(id); live.erase(id); if not world.KINDS.has(id): world.spouts.erase(id)
	for id in live:
		var v: Dictionary = live[id]; var n := 99 if fast else 1
		while n > 0 and (not v.left.is_empty() or v.extra):
			n -= 1
			if v.left.is_empty():
				if not v.get("st", false): v.st = true; _station(id, v)
				v.wait = v.get("wait", 0) + 1; if world.land != null and not world.KINDS.has(id) and ((v.wait % 12 != 0 and not fast) or not world.land.firm(T[id])): n += 1; break      # the street is laid when the ground is there
				if not v.get("laid", false): v.laid = true; _extras(id, v)
				elif _yards(id, v): v.extra = false
				break
			_build(id, v, v.left.pop_front())
		if not fast and n <= 0: break
func redo(id: String) -> void:
	if live.has(id): for n in live[id].nodes: n.queue_free()
	Solid.drop(id); live.erase(id); if not world.KINDS.has(id): world.spouts.erase(id)
func _build(id: String, v: Dictionary, q: Dictionary) -> void:
	parts(id, q.m, q.t); if Labour.BLOCK.has(q.m): Labour.solid(id, q.m, q.t)
	var m := Kit.model(q.m); m.transform = q.t; add_child(m); v.nodes.append(m); q.node = m; var h := hash(id + str(q.i)); var reds := [Color(.40, .10, .07), Color(.34, .23, .13), Color(.20, .30, .33), Color(.44, .33, .15), Color(.32, .17, .19)]; var greens := [Color(.30, .42, .34), Color(.33, .43, .52), Color(.52, .36, .22), Color(.50, .50, .30)]
	Kit.paint(m, greens[h % 4], reds[(h / 7) % 5], .3); Kit.param(m, "lit", 1.0)
	for g in m.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 1500.0
	Kit.light(m, q.m); Kit.paint(m, greens[h % 4], reds[(h / 7) % 5], .3); Kit.param(m, "lit", 1.0); Kit.param(m, "wetdust", 2.0)
	if q.name != "": Kit.sign_text(m, String(q.name).to_upper(), Color(.16, .07, .04), Color(.80, .74, .58), 7.0 if q.m != "elevator" else 4.7)
	var ins: MeshInstance3D = m.find_child("inside", true, false)
	if ins: ins.set_instance_shader_parameter("room", 1.0); ins.set_instance_shader_parameter("amb", .22); ins.visibility_range_end = 34.0; ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if q.m == "shed" and id != "millbrook" and world.get_parent().get("st") != null:      # the works: an engine on the floor, yours if you ordered one here
		var O = world.get_parent().st.d.get("order"); var mine: bool = O != null and O.at == id; var fresh: bool = mine and int(O.ready) <= int(world.day)
		if not fresh:
			var r := Kit.model(O.eng if mine else ["ten", "deca", "loco"][h % 3]); m.add_child(r); Kit.light(r, O.eng if mine else ["ten", "deca", "loco"][h % 3], 90.0, 22.0); r.transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0, .02, .6)); Kit.paint(r, world.get_parent().LIVERY[int(O.liv)] if mine and int(O.ready) - int(world.day) < 2 else Color(.12, .11, .10), Color(.20, .07, .05), .05 if mine else .3)
	if q.m == "shed" and id == "millbrook" and world.get_parent().get("st") != null and world.get_parent().st.d.get("father") != null and not world.get_parent().st.d.father.done:      # Rosalind, cold for six years
		for e in [["loco", 3.4], ["tender", -5.5]]:
			var r := Kit.model(e[0]); m.add_child(r); r.transform = Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0, .02, e[1])); Kit.paint(r, Color(.10, .12, .10), Color(.16, .10, .07), 1.0); r.name = "rosalind"; for g in r.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 90.0
	if q.m == "saloon":
		var lv := m.find_child("swing1", true, false); var rv := m.find_child("swing3", true, false); swings = swings.filter(func(s): return is_instance_valid(s[1])); if lv and rv: swings.append([q, lv, rv, 0.0, 0.0, 0.0, id])
		_pic(m, Vector3(5.258, 2.45, 0), Vector2(1.26, .76), h % 3 * 2 % 3); _pic(m, Vector3(5.258, 2.45, -3.4), Vector2(.66, .86), 1)
		if mirror == null: mirror = ShaderMaterial.new(); mirror.shader = load("res://shaders/mirror.gdshader"); if ResourceLoader.exists("res://tex/barroom.jpg"): mirror.set_shader_parameter("room", load("res://tex/barroom.jpg"))
		_pic(m, Vector3(-5.215, 2.4, -2.4), Vector2(3.0, 1.35), 0, PI / 2); var gl: MeshInstance3D = m.get_child(m.get_child_count() - 1); gl.material_override = mirror; gl.name = "mirror"; gl.visibility_range_end = 34.0
	if q.m == "store" and m.find_child("swing1", true, false): hinged = hinged.filter(func(s): return is_instance_valid(s[1])); hinged.append([q, m.find_child("swing1", true, false), null, 0.0, 0.0, 0.0, id])
	if q.m == "hotel": _lobby(m, q, id, ins, h)
	if q.m == "cottage" and world.get_parent().get("home") != null: world.get_parent().home.build(m, q, ins)
	if q.m == "store": _pic(m, Vector3(3.62, 2.35, 4.6), Vector2(.62, .8), 3, -PI / 2)
	if q.m == "windpump": var fan := m.find_child("fan", true, false); var tw := fan.create_tween().set_loops(); tw.tween_property(fan, "rotation:z", TAU, 5.0).from(0.0)
static var pmat: Array = []
static var mirror: ShaderMaterial
func _pic(m: Node3D, at: Vector3, sz: Vector2, k: int, turn := -PI / 2) -> void:       # a painting or a poster, one of six on a sheet
	if pmat.is_empty(): for i in 6: var t := StandardMaterial3D.new(); t.albedo_texture = load("res://tex/pics.jpg"); t.uv1_scale = Vector3(1 / 3.0, .5, 1); t.uv1_offset = Vector3((i % 3) / 3.0, (i / 3) * .5, 0); t.roughness = .5; t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.albedo_color = Color(.62, .56, .48); pmat.append(t)
	var q := MeshInstance3D.new(); var me := QuadMesh.new(); me.size = sz; q.mesh = me; q.material_override = pmat[k]; q.position = at; q.rotation.y = turn; q.visibility_range_end = 24.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(q)
const PAPER := [Color(.42, .49, .36), Color(.55, .34, .28), Color(.35, .44, .50), Color(.60, .49, .29)]      # wallpaper
const CLOTH := [Color(.42, .09, .08), Color(.16, .30, .22), Color(.44, .12, .07), Color(.18, .21, .36)]      # chairs, curtains and rugs
static var fmat: ShaderMaterial
func _lobby(m: Node3D, q: Dictionary, id: String, ins: MeshInstance3D, h: int) -> void:       # the hotel downstairs: its door, pictures, a clock that keeps time and a fire
	ins.set_instance_shader_parameter("livery", PAPER[h % 4]); ins.set_instance_shader_parameter("body", CLOTH[h % 4]); ins.set_instance_shader_parameter("wear", .0)
	hinged = hinged.filter(func(s): return is_instance_valid(s[1])); hinged.append([q, m.find_child("swing1", true, false), m.find_child("swing3", true, false), 0.0, 0.0, 0.0, id]); clocks = clocks.filter(func(s): return is_instance_valid(s[0])); clocks.append([m.find_child("swing_h", true, false), m.find_child("swing_m", true, false)])
	for k in ["swing1", "swing3"]: var d: MeshInstance3D = m.find_child(k, true, false); d.set_instance_shader_parameter("amb", .7); for i in d.mesh.get_surface_count(): if d.get_surface_override_material(i) == Kit.outer: d.set_surface_override_material(i, Kit.uber)
	_pic(m, Vector3(4.15, 2.47, -2.058), Vector2(.92, .68), [0, 2, 4][h % 3], 0.0); _pic(m, Vector3(6.284, 2.35, -.55), Vector2(.60, .80), 1); _pic(m, Vector3(-6.284, 2.35, -.35), Vector2(.82, .56), [2, 0, 3][h % 3], PI / 2)
	if fmat == null: fmat = ShaderMaterial.new(); fmat.shader = load("res://shaders/flame.gdshader")
	var f: MeshInstance3D = m.find_child("swing_f", true, false); f.material_override = fmat; f.visibility_range_end = 24.0; for k in f.mesh.get_surface_count(): f.set_surface_override_material(k, null)
	var l := OmniLight3D.new(); l.light_color = Color(1, .56, .24); l.light_energy = .8; l.omni_range = 3.6; l.omni_attenuation = 1.4; l.shadow_enabled = false; l.light_specular = .2; l.distance_fade_enabled = true; l.distance_fade_begin = 11.0; l.distance_fade_length = 4.0; l.position = Vector3(4.15, .95, -1.35); m.add_child(l)
func _thing(v: Dictionary, n: String, t: Transform3D, far := 260.0) -> Node3D:
	var m := Kit.model(n); m.transform = t; add_child(m); v.nodes.append(m); Kit.paint(m, Color(.11, .19, .15), Color(.30, .07, .05), .3)
	for g in m.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = far
	Kit.light(m, n, far); m.set_meta("k", n); return m
static func pad_d(q: Array, x: float, z: float) -> float:      # how far outside the level place, 0 when on it
	var dx: float = x - q[0]; var dz: float = z - q[1]; if q.size() < 6: return maxf(0.0, sqrt(dx * dx + dz * dz) - q[2])
	var u: float = dx * q[6] + dz * q[7]; var v: float = -dx * q[7] + dz * q[6]; return Vector2(maxf(0.0, absf(u) - q[4]), maxf(0.0, absf(v - q[8]) - q[5])).length()
static var ext := {}
static var real := {}      # the true size, point by point: the ready-made box of the wagon was 20 cm too deep and it hung in the air
static func prop(n: String) -> Node3D:        # models made by others, brought to life size
	if not ext.has(n): ext[n] = load("res://props/%s.glb" % n)
	var g: Node3D = ext[n].instantiate(); var h := Node3D.new(); h.add_child(g); var bb := AABB(); var first := true
	for m in g.find_children("*", "MeshInstance3D", true, false):
		var x: Transform3D = m.transform; var p := m.get_parent()
		while p != h and p is Node3D: x = p.transform * x; p = p.get_parent()
		if not real.has(n):
			for s in m.mesh.get_surface_count(): for q in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]: var w: Vector3 = x * q; bb = AABB(w, Vector3.ZERO) if first else bb.expand(w); first = false
	if real.has(n): bb = real[n]
	real[n] = bb; var want: float = {"cow": 1.45, "wagon": 2.7, "carriage": 2.3}[n]; var s := want / bb.size.y; h.set_meta("k", n); h.set_meta("box", AABB(Vector3.ZERO, bb.size * s)); g.scale *= s; g.position = Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z) * s; return h
func land_frame(id: String, o: float) -> Transform3D:
	if T[id].has("sline"): return world.land.frame(T[id].sline[0], T[id].sline[1] + o)
	for l in world.land.info.lines: for q in world.land.info.lines[l]: if q.id == id: return world.land.frame(l, float(q.s) + o)
	return T[id].base
func _harbour(id: String, v: Dictionary) -> void:      # the pier and a ship, wherever the sea is nearest
	var o: Vector3 = T[id].base.origin; var best := Vector2.ZERO; var bd := 1e9
	for a in 48: for r in range(60, 1500, 20):
		var d := Vector2.from_angle(a * TAU / 48.0); var p := Vector2(o.x, o.z) + d * r
		if world.land.coarse(p.x, p.y) < -1.0: if r < bd: bd = r; best = d
		if world.land.coarse(p.x, p.y) < -1.0: break
	if bd > 1400.0: return
	var c := Vector2(o.x, o.z) + best * (bd - 14.0); var x := Vector3(best.x, 0, best.y); var b := Basis(x, Vector3.UP, x.cross(Vector3.UP)); _thing(v, "pier", Transform3D(b, Vector3(c.x, 1.2, c.y)), 1500.0); var s := Vector2(o.x, o.z) + best * (bd + 46.0) + Vector2(-best.y, best.x) * 16.0; _thing(v, "ship", Transform3D(b, Vector3(s.x, -.9, s.y)), 2600.0)
func _station(id: String, v: Dictionary) -> void:      # seen from far off, so it does not wait for the street
	var t: Dictionary = T[id]
	if (t.rail or t.has("sbase")) and not world.KINDS.has(id):       # the station itself
		var b: Transform3D = t.get("sbase", t.base); var st := _thing(v, "station", b, 1600.0); Kit.param(st, "lit", 1.0); Kit.sign_text(st, String(t.name).to_upper()); var ins: MeshInstance3D = st.find_child("inside", true, false); ins.set_instance_shader_parameter("room", 1.0); ins.set_instance_shader_parameter("amb", .22); ins.visibility_range_end = 38.0; ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var tf := func(o: float) -> Transform3D: return world._level(land_frame(id, o)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		var wt := _thing(v, "watertower", tf.call(92.0), 1100.0); world.spouts[id] = wt.find_child("spout", true, false); _thing(v, "coalstage", tf.call(-82.0), 1100.0); Solid.add(id, tf.call(92.0), -2.4, -6.9, 2.4, -1.9, -1, 9); Solid.add(id, tf.call(-82.0), -3.7, -7.6, 8.2, -2.1, -1, 9)
		if t.kind == "port": _harbour(id, v)
func _yards(id: String, v: Dictionary) -> bool:      # five houses a frame, so that nothing stutters as you ride in. true when all is done
	var t: Dictionary = T[id]; if not v.has("yd"): v.yd = {at = 0, taken = []}
	var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + 11 + v.yd.at; var end: bool = v.yd.at + 5 >= t.b.size()
	for q in Yards.make(world, id, t, B, rng, func(q): return stands(id, q), v.yd, 5): add_child(q); v.nodes.append(q)
	if not end: return false
	var used := []
	if t.kind in ["farm", "cattle", "rest", "market"]: for i in (9 if t.kind == "cattle" else 4):
		var cx: float = t.x0 - 30.0 - rng.randf() * 44.0; var cz: float = t.zs + 32.0 + rng.randf() * 34.0; if used.any(func(u): return Vector2(u[0] - cx, u[1] - cz).length() < 3.4): continue
		var cw: Vector3 = t.base * Vector3(cx, 0, cz); if Solid.hit(cw.x, cw.z, 1.6, world.height(cw.x, cw.z)) != -INF: continue
		used.append([cx, cz, 1.6]); var c := prop("cow"); c.transform = Transform3D(t.base.basis * Basis(Vector3.UP, rng.randf() * TAU), Vector3(cw.x, world.height(cw.x, cw.z), cw.z)); add_child(c); v.nodes.append(c); var bb: AABB = c.get_meta("box"); Solid.add(id, c.transform, -bb.size.x * .4, -bb.size.z * .45, bb.size.x * .4, bb.size.z * .45, 0, 1.45)
	for n in v.nodes: for q in n.find_children("*", "GeometryInstance3D", true, false): if q.visibility_range_end == 0.0: q.visibility_range_end = 420.0
	return true
func _extras(id: String, v: Dictionary) -> void:
	var t: Dictionary = T[id]; var rng := RandomNumberGenerator.new(); rng.seed = hash(id) + 3; var g := func(x: float, z: float, r: float) -> Transform3D: var w: Vector3 = t.base * Vector3(x, 0, z); return Transform3D(t.base.basis * Basis(Vector3.UP, r), Vector3(w.x, maxf(world.height(w.x, w.z), Street.on_road(t, w)), w.z))
	for q in t.b: if Labour.BLOCK.has(q.m) and is_instance_valid(q.get("node")): Labour.outfit(world, self, id, v, q, q.node)
	var used := []
	for q in t.b: if q.m in ["saloon", "store"]: var o: Transform3D = q.t * Transform3D(Basis(), Vector3(3.2 if q.m == "saloon" else 2.4, 0, B[q.m][1] + B[q.m][3] + 2.15)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO); o.origin.y = world.height(o.origin.x, o.origin.z); _thing(v, "hitch", o); Solid.add(id, o, -1.8, -.09, 1.8, .07, 0, 1.2); Solid.add(id, o, -1.32, -1.3, 1.32, -.7, 0, .55); used.append([(t.base.affine_inverse() * o.origin).x, (t.base.affine_inverse() * o.origin).z, 1.9])
	var lie := func(x: float, z: float, r: float, hl: float, hw: float) -> Transform3D:      # on the slope it stands on, not over it
		var q: Transform3D = g.call(x, z, r); var ux := q.basis.x; var uz := q.basis.z; var hh := func(a: float, b: float) -> float: var w := q.origin + ux * a + uz * b; return maxf(world.height(w.x, w.z), Street.on_road(t, w) - .035)
		var a0: float = hh.call(-hl, 0); var a1: float = hh.call(hl, 0); var b0: float = hh.call(0, -hw); var b1: float = hh.call(0, hw); var nx := Vector3(ux.x * 2 * hl, a1 - a0, ux.z * 2 * hl).normalized(); var nz := Vector3(uz.x * 2 * hw, b1 - b0, uz.z * 2 * hw).normalized(); var ny := nz.cross(nx).normalized(); return Transform3D(Basis(nx, ny, nx.cross(ny)), Vector3(q.origin.x, (a0 + a1 + b0 + b1) * .25 + .035, q.origin.z))
	var room := func(x: float, z: float, r: float) -> bool:      # not on top of one another, and not where people come out of a door
		if used.any(func(u): return Vector2(u[0] - x, u[1] - z).length() < u[2] + r) or (t.rail and absf(x) < 4.5): return false
		for q in t.b: var l: Vector3 = t.base.affine_inverse() * q.t.origin; if ROOM.has(q.m) and absf(l.x - x) < 2.2 + r * .5: return false
		var w: Vector3 = t.base * Vector3(x, 0, z); if Solid.hit(w.x, w.z, r * .5, world.height(w.x, w.z)) != -INF: return false      # a trough, a lamp post
		return true
	var place := func(z0: float, z1: float, r: float) -> Vector2:
		for k in 24: var x := rng.randf_range(t.x0, t.x1); var z: float = t.zs + rng.randf_range(z0, z1) * (1 if rng.randf() < .5 else -1); if room.call(x, z, r): used.append([x, z, r]); return Vector2(x, z)
		return Vector2.INF
	for q in Street.furnish(world, id, t, B, rng, func(q): return stands(id, q)): add_child(q); v.nodes.append(q)
	for i in 1 + t.size:
		var c: Vector2 = place.call(2.6, 3.4, 2.8); if c == Vector2.INF: continue
		var m: Transform3D = lie.call(c.x, c.y, rng.randf_range(-.12, .12) + (PI if i % 2 else 0.0), 1.2, .7); _thing(v, "cart", m); Solid.add(id, m, -1.68, -.94, 1.75, .94, 0, 1.78); Solid.add(id, m, 1.75, -.10, 3.9, .10, 0, .9)
	for i in 2 + t.size * 2:
		var c: Vector2 = place.call(4.3, 4.9, .6); if c == Vector2.INF: continue
		var n: String = ["barrel", "crate", "sacks"][rng.randi() % 3]; var m: Transform3D = g.call(c.x, c.y, rng.randf() * 6.0); _thing(v, n, m, 120.0); if n == "barrel": Solid.add(id, m, -.26, -.26, .26, .26, 0, .8, false)
		elif n == "crate": Solid.add(id, m, -.4, -.4, .4, .4, 0, .72, false)
		else: Solid.add(id, m, -.36, -.7, .44, .22, 0, .5, false)
	for k in (2 if t.size > 1 else 1):
		var n: String = ["wagon", "carriage"][k]; var c: Vector2 = place.call(2.8, 3.4, 3.2); if c == Vector2.INF: continue
		var w := prop(n); w.transform = lie.call(c.x, c.y, PI / 2, .7, 1.2); add_child(w); v.nodes.append(w); var bb: AABB = w.get_meta("box"); Solid.add(id, w.transform, -bb.size.x * .46, -bb.size.z * .48, bb.size.x * .46, bb.size.z * .48, 0, bb.size.y)
	var fs := Street.footing(t, B, func(q): return stands(id, q), world, BACK); add_child(fs); v.nodes.append(fs)
	for q in t.b: if q.m == "stable": for k in 2:      # somebody's horses in the stalls
		var ho := Horse.make(["bay", "grey", "chestnut", "black"][(hash(id) + k * 3) % 4] if Horse.COATS.has("bay") else Horse.COATS.keys()[k], false); add_child(ho); v.nodes.append(ho); var sd := 1.0 if k else -1.0; ho.transform = q.t * Transform3D(Basis(Vector3.UP, -sd * PI / 2), Vector3(sd * 3.62, .1, [.72, -2.93][k])); ho.idle = k * 11.0; ho.mesh.visibility_range_end = 40.0
	if id == "millbrook": var pth := Street.ribbon(world, [t.base * Vector3(75.5, 0, 6.5), t.base * Vector3(82, 0, 13.0), t.base * Vector3(89.0, 0, 18.5), t.base * Vector3(91, 0, 23.6)], .95); add_child(pth); v.nodes.append(pth)      # trodden by one man going to work and coming home
	if t.rail or t.has("sbase"): var sp := Street.steps(t.get("sbase", t.base)); add_child(sp); v.nodes.append(sp)
# ---------- the saloon's swing doors: pushed open by whoever walks through, then they swing to and fro until they hang still
var swings: Array = []       # [building, left leaf, right leaf, angle, speed, side it was pushed from, town]
# ordinary doors on hinges open into the room before whoever comes up to them, wait until he is through, and fall shut behind him
const HUNG := {"store": [5.42, 1.15, 1.6, 1.5], "hotel": [5.42, 1.25, 1.75, 1.52], "cottage": [2.72, 1.2, 1.35, 1.60]}      # where the door is, from how near it opens outside and inside, how far it turns
var shut_out := false        # the cottage belongs to somebody else now
var hinged: Array = []       # [building, left leaf, right leaf (or null), angle, speed, how long it still waits, town]
var clocks: Array = []       # [hour hand, minute hand]
func _hung(dt: float, who: Array) -> void:
	for s in hinged:
		if not is_instance_valid(s[1]): continue
		var me: Vector3 = s[0].t.affine_inverse() * who[0] if who.size() else Vector3(99, 0, 99); var lit: float = 1.0 if absf(me.x) < B[s[0].m][0] - .1 and absf(me.z) < HUNG[s[0].m][0] else 0.0; if s[1].get_meta("lit", -1.0) != lit: s[1].set_meta("lit", lit); for d in [s[1], s[2]]: if d: d.set_instance_shader_parameter("room", lit)      # the light of the room is on the side you see
		var H: Array = HUNG[s[0].m]; var inv: Transform3D = s[0].t.affine_inverse(); var at: Vector3 = s[0].t * Vector3(0, 1.5, H[0])
		if s[0].m == "store":      # after eight it stays shut and dark
			var dark: bool = shut(s[0]); if s[1].get_meta("dark", null) != dark: s[1].set_meta("dark", dark); var n = s[0].get("node"); var ins = n.find_child("inside", true, false) if n != null and is_instance_valid(n) else null; if ins: ins.set_instance_shader_parameter("room", .10 if dark else 1.0)
		for p in ([] if shut(s[0]) and in_q != s[0] or shut_out and s[0].m == "cottage" else who): var l: Vector3 = inv * p; if absf(l.x) < 1.05 and l.z - H[0] < H[1] and H[0] - l.z < H[2] and absf(l.y - .45) < 1.6: s[5] = .7; break
		var want: float = H[3] if s[5] > 0.0 else 0.0; s[5] -= dt; if s[3] == 0.0 and want == 0.0: continue
		if want > 0.0 and s[3] < .02 and s[4] <= 0.0: world.get_parent().sound.one("hinge0", at, -7.0); s[4] = .6
		var k: float = 90.0 if want > 0.0 else 15.0; s[4] += ((want - s[3]) * k - s[4] * 2.0 * sqrt(k) * (.95 if want > 0.0 else .72)) * dt; s[3] = minf(s[3] + s[4] * dt, H[3] + .04)
		if want == 0.0 and s[3] <= .012: s[3] = 0.0; s[4] = 0.0; world.get_parent().sound.one("hinge1", at, -8.0)
		s[1].rotation.y = s[3]; if s[2]: s[2].rotation.y = -s[3]
	for c in clocks: if is_instance_valid(c[0]): c[0].rotation.z = -fposmod(world.hour, 12.0) / 12.0 * TAU; c[1].rotation.z = -fposmod(world.hour, 1.0) * TAU
func doors(dt: float, who: Array) -> void:        # who = where people stand near here
	_hung(dt, who)
	for s in swings:
		if not is_instance_valid(s[1]) or (s[3] == 0.0 and s[4] == 0.0 and s[5] == 0.0 and (who.is_empty() or absf(s[0].t.origin.x - who[0].x) > 200.0 or absf(s[0].t.origin.z - who[0].z) > 200.0)): continue
		var inv: Transform3D = s[0].t.affine_inverse(); var want := 0.0; var push := false
		for p in who:
			var l: Vector3 = inv * p; if absf(l.x) > 1.0 or absf(l.z - 5.9) > 1.1 or absf(l.y - .45) > 1.6: continue
			var dz: float = l.z - 5.9; if s[5] == 0.0: s[5] = signf(dz) if dz != 0.0 else 1.0
			var a := asin(clampf((.50 - dz * s[5]) / .88, 0.0, .985)); if dz * s[5] > .50 or dz * s[5] < -1.0: continue
			push = true; want = -s[5] * maxf(absf(want), a)
		if push and (want * s[3] < 0.0 or absf(want) > absf(s[3])):
			if absf(s[3]) < .12 and absf(want) > .12: world.get_parent().sound.one("swing0", s[0].t * Vector3(0, 1.6, 5.9), -7.0)
			s[4] = 0.0; s[3] = move_toward(s[3], want, dt * 9.0)
		elif push: s[4] = 0.0      # held open while somebody stands in it
		else:
			if s[5] != 0.0: s[5] = 0.0; world.get_parent().sound.one("swing1", s[0].t * Vector3(0, 1.6, 5.9), -9.0)
			s[4] += (-26.0 * s[3] - 1.9 * s[4]) * dt; s[3] += s[4] * dt; if absf(s[3]) < .004 and absf(s[4]) < .03: s[3] = 0.0; s[4] = 0.0
		s[1].rotation.y = -s[3]; s[2].rotation.y = s[3]
# ---------- walking: how high the floor is, and what blocks the way. returns [height, blocked, inside, building]
func feel(p: Vector3) -> Array:
	var gy: float = world.height(p.x, p.z)
	for id in live:
		var o: Vector3 = T[id].mid; if absf(o.x - p.x) > 260 or absf(o.z - p.z) > 260: continue
		gy = maxf(gy, maxf(Street.on_walk(T[id], p), Street.on_road(T[id], p)))
		if T[id].rail or T[id].has("sbase"):       # its station
			var sb: Transform3D = T[id].get("sbase", T[id].base); var l: Vector3 = sb.affine_inverse() * p; if l.x > -15.3 and l.x < 9.4 and l.z > 8.0 and l.z < 15.7: return [sb.origin.y, true, false, null]
			var h := Solid.plat(l); if h > -9.0: return [maxf(gy, sb.origin.y + h), l.z < 8.95 and absf(l.x) < 65.0 and Solid.clutter(Vector2(l.x, l.z)), false, null]
		for q in T[id].b:
			if absf(q.t.origin.x - p.x) > q.r + 3.0 or absf(q.t.origin.z - p.z) > q.r + 3.0 or not stands(id, q): continue
			var l: Vector3 = q.t.affine_inverse() * p; var d: Array = B[q.m]; var top: float = q.t.origin.y + d[2]
			if Labour.FLOOR.has(q.m):      # an open shed: the floor, and what stands on it is solid by itself
				for k in Labour.FLOOR[q.m]: if l.x > k[0] and l.x < k[2] and l.z > k[1] and l.z < k[3]: return [maxf(gy, q.t.origin.y + k[4]), false, false, q]
				continue
			if absf(l.x) < d[0] + .3 and l.z > d[1] - .1 and l.z < d[1] + d[3] + .1 and d[3] > 0.0: # porch
				if l.z < d[1] + .28 and not (ROOM.has(q.m) and l.x > ROOM[q.m].door[0] and l.x < ROOM[q.m].door[1]): return [top, true, false, q]
				if q.m in RAILS and l.z > d[1] + d[3] - .30 and l.z < d[1] + d[3] + .05 and absf(l.x) > RAILS[q.m]: return [top, true, false, q]
				return [top, false, false, q]
			if ROOM.has(q.m) and ROOM[q.m].has("back") and absf(l.x) < 2.1 and l.z < -d[1] and l.z > -d[1] - BACK:      # boards down to the yard
				var e: Vector3 = q.t * Vector3(0, 0, -d[1] - BACK); return [maxf(gy, lerpf(top, world.height(e.x, e.z), clampf((-l.z - d[1] - .1) / (BACK - .1), 0.0, 1.0))), false, false, q]
			if absf(l.x) < d[0] + .28 and absf(l.z) < d[1] + .28:
				if not ROOM.has(q.m): return [gy, (q.m != "windpump" or absf(l.x) < 1.2), false, q]
				if shut(q) and in_q != q: return [top, true, false, q]
				var R: Dictionary = ROOM[q.m]; if l.z > R.r[3] - .3: return [top, (shut_out and q.m == "cottage") or not (l.x > R.door[0] and l.x < R.door[1]), false, q]
				if R.has("back") and l.z < R.r[1] + .3: return [top, not (l.x > R.back[0] and l.x < R.back[1]), l.z > R.r[1], q]      # open at the back too
				if l.x < R.r[0] + .25 or l.x > R.r[2] - .25 or l.z < R.r[1] + .25: return [top, true, true, q]
				for k in R.block: if l.x > k[0] - .22 and l.x < k[2] + .22 and l.z > k[1] - .22 and l.z < k[3] + .22: return [top, true, true, q]
				return [top, false, true, q]
	return [gy, false, false, null]
