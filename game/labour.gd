extends Node3D
# Places where people work with their hands: the sawmill, the smithy, the mine head. What you bump into there, who stands where, what turns while they are at it, and how it sounds.
const Kit = preload("res://game/kit.gd")
const Solid = preload("res://game/solid.gd")
# floors you can walk on: [x0, z0, x1, z1, height]
const FLOOR := {"sawmill": [[-12.35, -5.35, 12.35, 5.35, .14]], "smithy": [[-4.35, -4.1, 4.35, 4.1, .10]], "mine": [[-1.9, -1.7, 1.9, 1.7, .56]]}
# all that stands in the way: [x0, z0, x1, z1, bottom, top]
const BLOCK := {
	"sawmill": [[-12.1, -5.14, 12.1, -4.92, -.5, 5.0], [-12.08, -5.0, -11.92, -1.9, -.5, 5.0], [11.92, -5.0, 12.08, -1.1, -.5, 5.0], [-5.85, -1.5, 5.85, -.22, -.5, 1.35], [-.8, -2.8, 5.35, -1.5, -.5, 1.2], [-.5, -3.45, 7.6, -2.8, -.5, 2.0], [7.5, -4.65, 11.7, -2.85, -.5, 3.0], [6.6, -4.4, 7.3, -3.3, 0, .7],
		[-5.4, -.22, -1.0, 4.78, -.5, 1.5], [.2, .0, .4, .16, 0, 1.2], [-10.95, -4.85, -7.85, -3.95, 0, 1.1], [-7.6, -4.72, -7.0, -4.1, 0, .95], [10.9, -2.05, 11.5, -1.45, 0, .95], [-.6, -4.9, .85, -3.5, 0, .7], [-1.35, -3.1, -.5, -2.0, 0, .55], [-17.0, -5.2, -13.0, -1.2, -.6, 1.5]],
	"smithy": [[-4.4, -4.1, -4.1, 2.6, -.5, 3.4], [4.1, -4.1, 4.4, 2.6, -.5, 3.4], [-4.3, -4.14, 4.3, -3.86, -.5, 3.4], [-4.32, 3.64, -3.98, 3.96, -.5, 3.4], [3.98, 3.64, 4.32, 3.96, -.5, 3.4], [-3.45, -3.7, -1.25, -1.85, 0, 3.0], [-4.2, -3.6, -3.4, -1.55, 0, 1.4], [.06, -.18, .98, .38, 0, 1.05], [1.41, -2.54, 2.09, -1.86, 0, .95],
		[3.26, -3.25, 4.2, .05, 0, 1.2], [2.65, 1.9, 4.1, 3.2, 0, .55], [-3.75, 1.7, -3.35, 3.0, 0, 1.3], [-4.2, .85, -3.72, 1.45, 0, 1.6]],
	"mine": [[-3.45, -2.85, -2.45, -1.9, -.5, 3], [2.45, -2.85, 3.45, -1.9, -.5, 3], [-3.45, 1.9, -2.45, 2.85, -.5, 3], [2.45, 1.9, 3.45, 2.85, -.5, 3], [-1.25, -1.2, 1.25, 1.12, -.5, 4], [13.9, -3.15, 21.1, 3.15, -1, 6], [17.0, 3.0, 18.8, 4.05, -1, .02],
		[-13.4, 7.7, -12.6, 10.0, -1, 5], [-9.4, 7.7, -8.6, 10.0, -1, 5], [-5.4, 7.7, -4.6, 10.0, -1, 5], [-13.4, 2.0, -12.6, 2.8, -1, 5], [-9.4, 2.0, -8.6, 2.8, -1, 5], [-5.4, 2.0, -4.6, 2.8, -1, 5], [1.8, -17.6, 11.4, -10.1, -1, 4], [5.0, -10.5, 8.2, -6.72, -1, 4],
		[5.95, 3.15, 7.25, 3.5, 0, .6], [5.98, -1.95, 7.22, -.35, 0, 1.3], [8.8, -2.45, 9.8, -.8, 0, 1.5], [.05, -9.3, 3.15, -7.75, -.2, 1.0], [-10.2, -17.2, -1.8, -9.0, -1, 2.6], [10.6, -12.0, 15.8, -7.0, -1, 1.6]]}
# where they stand: [x, z, which way they face, what they do]. The first ones are taken first
const POST := {
	"sawmill": [[.10, .64, PI, "saw"], [5.71, -2.12, -PI / 2, "tail"], [-5.98, .75, PI / 2, "hook"], [15.35, 1.32, PI, "stack"], [-9.4, -3.42, PI, "bench"]],
	"smithy": [[.35, -.50, 0.0, "anvil"], [2.84, -1.35, PI / 2, "bench"]],
	"mine": [[6.6, -2.52, 0.0, "cart"], [.55, 1.50, PI, "gate"], [12.9, -6.45, PI, "dig"], [15.6, 4.1, .3, "stand"], [3.9, -5.6, -1.2, "stand"]]}
const REST := {"sawmill": [[2.2, 6.3, .5], [3.4, 6.6, -.9], [2.6, 7.6, 2.7], [4.4, 7.4, -2.2], [1.4, 7.4, 1.4]], "smithy": [[-1.4, 4.7, .3], [1.2, 4.6, -.3]], "mine": [[4.0, 3.8, .8], [5.2, 4.4, -1.4], [4.2, 5.0, 2.2], [3.0, 4.6, 1.3], [5.0, 5.6, -2.6]]}
const ASK := {"sawmill": [[-1.0, -.2, 7.0, 2.4], [-2.0, 4.4, 2.0, 7.4]], "smithy": [[-1.6, -1.8, 2.6, 2.2], [-1.7, 3.6, 1.7, 6.0]], "mine": [[-2.2, 1.0, 2.2, 4.2], [5.0, -6.7, 8.2, -4.2], [16.4, 3.0, 19.4, 5.6]]}
const TRADE := {"sawmill": ["logger", "carpenter"], "smithy": ["smith", "carpenter"], "mine": ["miner"]}
# stacks outside, each set down on the ground where it lies: [model, x, z, turn, half length, half width, height]
const YARD := {"sawmill": [["logpile", -8.2, 10.2, 0.0, 4.65, 1.95, 1.9], ["logpile", -19.4, 4.6, PI / 2, 4.65, 1.95, 1.9], ["boards", 8.2, 9.4, .04, 2.35, .80, 1.6], ["boards", 16.4, -3.0, 0.0, 2.35, .80, 1.6], ["boards", 16.3, .1, .03, 2.35, .80, 1.6], ["boards", 16.5, 5.0, -.03, 2.35, .80, 1.6]], "smithy": [], "mine": []}
var game; var tf
const WEAR := ["tom", "stan", "hero", "matteo", "eli"]      # nobody saws in his Sunday suit
var S := {}                  # building -> its moving parts and what they are doing
var hum: AudioStreamPlayer3D; var cut: AudioStreamPlayer3D
static func at_work(h: float, m := "sawmill") -> bool: return (h > (7.0 if m != "smithy" else 7.3) and h < 12.0) or (h > 13.0 and h < 17.5)
static func rest(world, t: Transform3D, hl: float, hw: float) -> Transform3D:      # laid on the slope it stands on, and let in where the ground dips
	var g := func(a: float, b: float) -> float: var w := t * Vector3(a * hl, 0, b * hw); return world.height(w.x, w.z)
	var c := [g.call(-1, -1), g.call(1, -1), g.call(-1, 1), g.call(1, 1), g.call(0, 0)]; var sx: float = (c[1] + c[3] - c[0] - c[2]) / (4.0 * hl); var sz: float = (c[2] + c[3] - c[0] - c[1]) / (4.0 * hw); var y: float = (c[0] + c[1] + c[2] + c[3]) * .25; y = lerpf(y, c[4], .5)
	var ux := t.basis.x + Vector3(0, sx, 0); var uz := t.basis.z + Vector3(0, sz, 0); ux = ux.normalized(); uz = (uz - ux * uz.dot(ux)).normalized(); return Transform3D(Basis(ux, uz.cross(ux), uz), Vector3(t.origin.x, y, t.origin.z))
static func solid(key, m: String, t: Transform3D) -> void:
	for k in BLOCK[m]: Solid.add(key, t, k[0], k[1], k[2], k[3], k[4], k[5])
	if m == "sawmill": for i in 7: Solid.add(key, t, -12.16 + 4 * i, 4.84, -11.84 + 4 * i, 5.16, -.5, 5.0)
static func outfit(world, towns, id: String, v: Dictionary, q: Dictionary, m: Node3D) -> void:      # what belongs to the building but stands beside it
	q.node = m
	for y in YARD[q.m]:
		var t: Transform3D = rest(world, q.t * Transform3D(Basis(Vector3.UP, y[3]), Vector3(y[1], 0, y[2])), y[4], y[5]); towns._thing(v, y[0], t, 500.0); Solid.add(id, t, -y[4], -y[5], y[4], y[5], -.6, y[6])
	if q.m == "mine": var c: Node3D = towns._thing(v, "pitcart", q.t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(6.6, .16, -1.15)), 120.0); c.name = "pitcart"
	if q.m == "smithy": _coals(m)
static var coal_m: StandardMaterial3D
static func _coals(m: Node3D) -> void:       # the glowing heart of the forge
	if coal_m == null: coal_m = StandardMaterial3D.new(); coal_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; coal_m.vertex_color_use_as_albedo = true; coal_m.albedo_color = Color(.5, .5, .5)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var r := RandomNumberGenerator.new(); r.seed = 5
	for i in 46:
		var a := r.randf() * TAU; var d := sqrt(r.randf()) * .46; var s := r.randf_range(.045, .10); var b := Basis.from_euler(Vector3(r.randf() * 3, r.randf() * 3, r.randf() * 3)).scaled(Vector3(s, s * .8, s)); var hot := clampf(1.25 - d * 2.4 + r.randf_range(-.25, .2), 0.0, 1.0); var c := Color(.10, .012, .004).lerp(Color(1.0, .20, .02), minf(1.0, hot * 1.6)).lerp(Color(1.0, .62, .16), maxf(0.0, hot * 2.0 - 1.1))
		var o := Vector3(cos(a) * d, .06 * (1.0 - d * 2.0) + r.randf() * .02, sin(a) * d * .8); st.set_color(c)
		for f in [[0, 2, 4], [2, 1, 4], [1, 3, 4], [3, 0, 4], [2, 0, 5], [1, 2, 5], [3, 1, 5], [0, 3, 5]]: for k in f: st.add_vertex(o + b * [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3.UP, Vector3.DOWN][k])
	var g := MeshInstance3D.new(); g.mesh = st.commit(); g.material_override = coal_m; g.position = Vector3(-2.35, .93, -2.75); g.visibility_range_end = 70.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.name = "coals"; m.add_child(g)
	var l := OmniLight3D.new(); l.light_color = Color(1, .45, .14); l.omni_range = 5.2; l.omni_attenuation = 1.3; l.light_energy = 0.0; l.shadow_enabled = false; l.position = Vector3(-2.35, 1.45, -2.2); l.name = "fire"; l.distance_fade_enabled = true; l.distance_fade_begin = 34.0; l.distance_fade_length = 10.0; m.add_child(l)
# ---------- who works here, and where
func works_of(T: Dictionary) -> Array: return T.b.filter(func(q): return FLOOR.has(q.m))
func hire(t: String) -> void:       # a mill needs hands. If the town has too few, somebody new has come for the work
	var L = game.st.life; var T: Dictionary = game.world.towns.town(t); if T.is_empty() or L == null: return
	if T.b.any(func(q): return q.m == "warehouse"): for k in 2 - L.here(t).filter(func(P): return P.j in ["docker", "fisher"]).size(): if L.D.p.size() < 190: var id: String = L._person(t, L.r.randf_range(21.0, 47.0), "m"); L.D.p[id].j = "docker"; L.D.p[id].m = WEAR[k]
	for q in works_of(T):
		var j: String = TRADE[q.m][0]; var n: int = L.here(t).filter(func(P): return P.j == j).size()
		while n < (1 if q.m == "smithy" else 3) and L.D.p.size() < 190: var id: String = L._person(t, L.r.randf_range(21.0, 47.0), "m"); L.D.p[id].j = j; L._look(L.D.p[id]); n += 1
		var i := 0; for P in L.here(t): if P.j == j and P.s == "m" and not P.met: P.m = WEAR[(i + absi(hash(t))) % WEAR.size()]; i += 1
		for P in L.here(t): if TRADE[q.m].has(P.j) and P.m == "lady" and not P.met: P.m = ["nora", "rose", "grace"][absi(hash(P.id)) % 3]
func place(P: Dictionary, T: Dictionary, h: float) -> Array:       # [] = this one does not work at such a place
	for q in works_of(T):
		if not TRADE[q.m].has(P.j): continue
		if q.m == "smithy" and P.j == "carpenter" and T.kind == "wood" and T.b.any(func(b): return b.m == "sawmill"): continue
		var w: Array = game.st.life.here(T.id).filter(func(p): return TRADE[q.m].has(p.j)); w.sort_custom(func(a, b): return a.id < b.id if a.j == b.j else TRADE[q.m].find(a.j) < TRADE[q.m].find(b.j)); var i := w.find(P)
		if i < 0 or i >= POST[q.m].size(): return []
		var y: float = q.t.basis.get_euler().y; if h < 6.8 or h > 17.5: return []
		if at_work(h, q.m) or q.m == "smithy" and h > 12.7:
			var p: Array = POST[q.m][i]; if p[3] == "anvil" and int(Time.get_ticks_msec() / 1000.0 + T.x0) % 74 > 56: p = [-3.18, -1.22, PI, "forge"]
			return [q.t * Vector3(p[0], 0, p[1]), y + p[2], false]
		var r: Array = REST[q.m][i]; return [q.t * Vector3(r[0], 0, r[1]), y + r[2], false]
	return []
func store(P: Dictionary, T: Dictionary, h: float) -> Array:       # the men in the warehouse
	if not P.j in ["docker", "fisher"] or not at_work(h): return []
	var L: Array = T.b.filter(func(q): return q.m == "warehouse"); if L.is_empty(): return []
	var w: Array = game.st.life.here(T.id).filter(func(p): return p.j in ["docker", "fisher"]); w.sort_custom(func(a, b): return a.id < b.id); var i := w.find(P); if i < 0 or i / 3 >= L.size(): return []
	var q: Dictionary = L[i / 3]; var p: Array = [[-5.75, -4.1, -PI / 2], [8.5, 2.25, 0.0], [5.6, -2.5, PI]][i % 3]; return [q.t * Vector3(p[0], .9, p[1]), q.t.basis.get_euler().y + p[2], true]
func same(a: Vector3, b: Vector3) -> bool: var x = game.world.towns.feel(a)[3]; return x != null and FLOOR.has(x.m) and x == game.world.towns.feel(b)[3]
func gate(p: Vector3, at: Vector3) -> Vector3:        # where somebody who comes from far away walks into the yard: on the side away from you
	for q in works_of(game.world.towns.town(tf.town)):
		if q.t.origin.distance_to(p) > 22.0: continue
		var best := Vector3.INF; var bd := -1.0
		for c in ([Vector3(-27, 0, 7), Vector3(27, 0, 7), Vector3(0, 0, -19)] if q.m != "smithy" else [Vector3(-14, 0, 6), Vector3(14, 0, 6)]): var w: Vector3 = q.t * c; if w.distance_to(at) > bd: bd = w.distance_to(at); best = w
		return best
	return Vector3.INF
# ---------- tools in their hands
static var tools := {}
static func _tool(k: String) -> MeshInstance3D:
	if not tools.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var X := Transform3D(); var B := preload("res://game/street.gd")      # +y runs along the handle, away from the hand
		match k:
			"hammer": B.box(st, X, Vector3(0, .13, 0), Vector3(.026, .42, .034), 5.0); B.box(st, X, Vector3(0, .335, .01), Vector3(.048, .055, .13), 16.0); B.box(st, X, Vector3(0, .335, .075), Vector3(.056, .062, .03), 2.0)
			"tongs": B.box(st, X, Vector3(.012, .16, 0), Vector3(.014, .48, .014), 16.0); B.box(st, X, Vector3(-.012, .16, .012), Vector3(.014, .48, .014), 16.0); B.box(st, X, Vector3(0, .44, .005), Vector3(.05, .12, .03), 16.0); B.box(st, X, Vector3(0, .54, .005), Vector3(.032, .20, .022), 16.0)
			"hook": B.box(st, X, Vector3(0, -.25, 0), Vector3(.04, 1.75, .04), 5.0); B.box(st, X, Vector3(0, -1.0, 0), Vector3(.05, .22, .05), 16.0); B.box(st, X, Vector3(0, -.92, .07), Vector3(.022, .05, .13), 16.0); B.box(st, X, Vector3(0, -1.03, .13), Vector3(.022, .22, .025), 16.0)
			"shovel": B.box(st, X, Vector3(0, .15, 0), Vector3(.034, 1.35, .034), 5.0); B.box(st, X, Vector3(0, -.52, 0), Vector3(.15, .035, .035), 5.0); B.box(st, X, Vector3(0, .97, .012), Vector3(.25, .34, .016), 16.0); B.box(st, X, Vector3(-.12, .97, .03), Vector3(.014, .32, .045), 16.0); B.box(st, X, Vector3(.12, .97, .03), Vector3(.014, .32, .045), 16.0)
			"spade": B.box(st, X, Vector3(0, .93, .05), Vector3(.2, .24, .08), 8.0)
		tools[k] = st.commit()
	var m := MeshInstance3D.new(); m.mesh = tools[k]; m.material_override = Kit.outer; m.visibility_range_end = 45.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
static var hot: StandardMaterial3D
func _give(f: Folk, right: String, left: String) -> void:
	var k := right + "/" + left; if f.get_meta("tools", "/") == k: return
	f.set_meta("tools", k); for i in 2:
		if f.tool[i] != null: f.tool[i].queue_free(); f.tool[i] = null
		var n: String = [left, right][i]; if n == "": continue
		var m := _tool(n); f.sk.add_child(m); f.tool[i] = m
		if n == "tongs":
			if hot == null: hot = StandardMaterial3D.new(); hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; hot.albedo_color = Color(1.0, .34, .05)
			var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.034, .13, .024); b.mesh = bm; b.material_override = hot; b.position = Vector3(0, .665, .005); b.visibility_range_end = 45.0; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.add_child(b)
func stop(f: Folk) -> void:
	if f.pose != "work": return
	f.pose = "side"; _give(f, "", "")
# ---------- every frame
var clock := 0.0; var beat := 0; var smoke := {}
func _state(q: Dictionary) -> Dictionary:
	var m: Node3D = q.node; if S.has(m): return S[m]
	var s := {q = q, run = 0.0, t = 0.0, a = 0.0, b = 0.0}; for n in ["swing_saw", "swing_fly", "swing_rod", "swing_carr", "swing_board", "swing_lever", "swing_bel", "swing_sheave", "coals", "fire"]: var c = m.find_child(n, true, false); if c: s[n] = c; s[n + "0"] = c.position
	S[m] = s; return s
func update(dt: float, at: Vector3) -> void:
	clock += dt; for m in S.keys(): if not is_instance_valid(m): S.erase(m)
	var T: Dictionary = game.world.towns.town(tf.town) if tf.town != "" else {}; var h: float = game.world.hour; var mill := {}; var on := {}
	if not T.is_empty() and game.world.towns.live.has(tf.town):
		for q in works_of(T):
			var d: float = q.t.origin.distance_to(at); if not is_instance_valid(q.get("node")): continue
			_smoke(q, d, h); if d > 130.0: continue
			if q.m == "smithy" and q.node.get_node_or_null("coals") == null: continue
			var s := _state(q); s.d = d; var w: bool = at_work(h, q.m); s.run = move_toward(s.run, 1.0 if w else 0.0, dt / (5.0 if d < 60.0 else .1)); on[q.m] = s
			match q.m:
				"sawmill": _mill(s, dt, d); if mill.is_empty() or d < mill.d: mill = s
				"mine": if d < 110.0: _wind(s, dt); if mill.is_empty() or d < mill.d: mill = s
				"smithy": if d < 60.0: _forge(s, dt)
	_people(dt, h, on); _sound(dt, mill)
func _mill(s: Dictionary, dt: float, d: float) -> void:       # the log goes out past the blade, the board lies down on the pile, the carriage runs back
	s.t = fmod(s.t + dt * s.run, 21.0); s.a = fmod(s.a + dt * 5.2 * s.run, TAU); s.b = fmod(s.b + dt * 23.0 * s.run, TAU); if d > 52.0: return
	var t: float = s.t; var x := -3.1; if t > 2.0 and t < 12.0: x = lerpf(-3.1, 3.1, (t - 2.0) / 10.0)
	elif t >= 12.0 and t < 13.6: x = 3.1
	elif t >= 13.6 and t < 18.0: x = lerpf(3.1, -3.1, smoothstep(13.6, 18.0, t))
	s.x = x; s.cut = s.run > .8 and t > 3.4 and t < 11.0; s.swing_carr.position.x = s.swing_carr0.x + x; var b: Node3D = s.swing_board; var o: Vector3 = s.swing_board0
	if t < 12.2: b.position = o + Vector3(x, 0, 0); b.rotation.x = 0.0
	elif t < 20.0: var u := smoothstep(12.2, 13.5, t); b.position = (o + Vector3(3.1, 0, 0)).lerp(Vector3(3.12, 1.135, -2.12), u) + Vector3(0, sin(u * PI) * .16 - .046 * smoothstep(17.0, 20.0, t), 0); b.rotation.x = -PI / 2 * u
	else: b.position = o + Vector3(-3.1, 0, 0); b.rotation.x = 0.0
	var a: float = s.a; s.swing_saw.rotation.z = -s.b; s.swing_fly.rotation.z = -a; var py := sin(-a) * .18; s.swing_rod.position = s.swing_fly0 + Vector3(cos(-a) * .18, py, s.swing_rod0.z - s.swing_fly0.z); s.swing_rod.rotation.z = asin(py / 1.13)
	s.swing_lever.rotation.z = lerpf(s.swing_lever.rotation.z, (-.13 if t > 1.6 and t < 12.0 else (.13 if t > 13.2 and t < 18.0 else 0.0)) * s.run, minf(1.0, dt * 4.0))
func _wind(s: Dictionary, dt: float) -> void:       # up with a full load, a pause, and down again
	s.t = fmod(s.t + dt * s.run, 44.0); var t: float = s.t; var v := smoothstep(0.0, 4.0, t) * (1.0 - smoothstep(14.0, 18.0, t)) - smoothstep(22.0, 26.0, t) * (1.0 - smoothstep(36.0, 40.0, t)); s.v = v * s.run; s.swing_sheave.rotation.z = fmod(s.swing_sheave.rotation.z + v * s.run * dt * 2.6, TAU)
func _forge(s: Dictionary, dt: float) -> void:
	s.b = move_toward(s.b, 1.0 if s.get("pump", false) else 0.0, dt * .8); var fl := .80 + .13 * sin(clock * 11.0) * sin(clock * 7.3 + 1.0) + .09 * sin(clock * 23.0) * sin(clock * 3.1); var up: float = lerpf(.30, 1.0, s.run) * (1.0 + s.b * .35 * (.5 + .5 * sin(clock * 3.4)))
	if coal_m: var k: float = fl * up; coal_m.albedo_color = Color(1.25 * k, 1.1 * k * lerpf(.7, 1.0, s.run), k)
	s.fire.light_energy = fl * up * lerpf(1.1, 2.6, game.world.night); s.swing_bel.rotation.x = -(.10 + .10 * sin(clock * 3.4)) * s.b
func _smoke(q: Dictionary, d: float, h: float) -> void:
	var k: String = q.m + tf.town; var busy: bool = d < 240.0 and at_work(h, q.m)
	if busy and not smoke.has(k): var n: GPUParticles3D = game.tr._puffs(20, 6.0, .62 if q.m == "sawmill" else .42); n.global_position = q.t * {"sawmill": Vector3(11.12, 10.3, -3.85), "smithy": Vector3(-2.35, 7.5, -3.1), "mine": Vector3(19.8, 9.9, -1.6)}[q.m]; var pm: ParticleProcessMaterial = n.process_material; pm.initial_velocity_min = 1.3; pm.initial_velocity_max = 2.3; pm.gravity = Vector3(.55, .5, .25); pm.damping_min = .2; pm.damping_max = .5; smoke[k] = n
	if not smoke.has(k): return
	var p: GPUParticles3D = smoke[k]; if not is_instance_valid(p): smoke.erase(k); return
	if d > 280.0: p.queue_free(); smoke.erase(k); return
	p.emitting = busy; p.visible = d < 260.0; var l := lerpf(1.0, .12, game.world.night); (p.process_material as ParticleProcessMaterial).color = Color(.42 * l, .41 * l, .40 * l, .34)
func _what(f: Folk, q: Dictionary) -> Array:          # is he standing at one of the posts
	var l: Vector3 = q.t.affine_inverse() * f.position; for p in POST[q.m] + ([[-3.18, -1.22, PI, "forge"]] if q.m == "smithy" else []): if absf(l.x - p[0]) < .24 and absf(l.z - p[1]) < .24: return p
	return []
func _people(dt: float, h: float, on: Dictionary) -> void:
	for m in on: on[m].pump = false; on[m].man = null
	for id in tf.nodes:
		var f: Folk = tf.nodes[id]; if f.sit or not f.walk_to.is_empty() or game.foot.with == id or f.get_meta("in"): stop(f); continue
		var done := false
		for m in on:
			var s: Dictionary = on[m]; if s.d > 70.0 or f.position.distance_to(s.q.t.origin) > 21.0: continue
			var p := _what(f, s.q); if p.is_empty() or not at_work(h, m): continue
			done = p[3] != "stand"; if not done: break
			f.rotation.y = lerp_angle(f.rotation.y, s.q.t.basis.get_euler().y + p[2], minf(1.0, dt * 5.0)); _do(f, s, p[3], dt); break
		if not done: stop(f)
func _do(f: Folk, s: Dictionary, w: String, _dt: float) -> void:
	f.pose = "work"; var c := clock + f.h * 9.0; var z := f.scale.y; f.busy = w
	match w:
		"saw": var a: float = s.swing_lever.rotation.z; _give(f, "", ""); f.grip = [null, Vector3(-.20 + sin(a) * 1.02, cos(a) * 1.02, .56) / z]
		"tail": var u: float = smoothstep(12.0, 12.9, s.t) * (1.0 - smoothstep(13.4, 14.6, s.t)); _give(f, "", ""); f.grip = [Vector3(.13, 1.05 + u * .14, .46) / z, Vector3(-.13, 1.05 + u * .14, .46) / z]
		"bench": _give(f, "", ""); var u := sin(c * 2.6) * smoothstep(-.2, .4, sin(c * .31)); f.grip = [Vector3(.17, .97, .42) / z, Vector3(-.13 + u * .05, .985, .40 + u * .07) / z]
		"stack": _give(f, "", ""); var u := maxf(0.0, sin(c * .5)); f.grip = [Vector3(.22, 1.16, .44 + u * .03) / z, Vector3(-.22, 1.16, .44 + u * .03) / z]
		"hook": _give(f, "hook", ""); var u := sin(c * .8) * .03; f.grip = [Vector3(-.10 + u, .93, .34) / z, Vector3(-.12 + u, 1.14, .34) / z]; f.tool_d = [Vector3.UP, Vector3(u, 1, .02)]
		"cart": _give(f, "", ""); var u := sin(c * .6) * .012; f.grip = [Vector3(.22, 1.13, .44 + u) / z, Vector3(-.22, 1.13, .44 + u) / z]
		"gate": _give(f, "", ""); f.grip = [null, Vector3(-.14, 1.16, .46) / z]
		"dig":        # into the heap, lift, throw to the side
			_give(f, "shovel", ""); var u := fmod(c, 3.4) / 3.4; var i := smoothstep(.0, .22, u) * (1.0 - smoothstep(.22, .34, u)); var up := smoothstep(.26, .52, u) * (1.0 - smoothstep(.80, 1.0, u)); var th := smoothstep(.50, .62, u) * (1.0 - smoothstep(.70, .95, u))
			var lo := Vector3(.10 + th * .16, .74 + up * .24, .40 + i * .14 + th * .06); var hi := Vector3(-.16, 1.02 + up * .06 - i * .04, .16 + i * .16); f.grip = [lo / z, hi / z]; var d := (lo - hi).normalized(); f.tool_d = [Vector3.UP, d]
		"forge": _give(f, "tongs", ""); s.pump = true; var u := sin(clock * 3.4) * .06; f.grip = [Vector3(.50, 1.05 + u, .42) / z, Vector3(-.30, 1.02, .42) / z]; f.tool_d = [Vector3.UP, Vector3(-.45, -.10, .9).normalized()]
		"anvil":      # seven blows, then he turns the iron and looks at it
			_give(f, "hammer", "tongs"); var T := 1.06; var n := int(clock / T); var u := fmod(clock, T) / T; var k := n % 10; var hit := k < 7; var up: float
			if hit: up = smoothstep(.0, .5, u) if u < .62 else 1.0 - pow(clampf((u - .62) / .16, 0.0, 1.0), 1.7); up += .10 * sin(clampf((u - .78) / .16, 0.0, 1.0) * PI)
			else: up = .22
			var H := Vector3(-.055, 1.015, .235).lerp(Vector3(-.27, 1.44, .10), up); f.tool_d = [Vector3(-.36, -.10, .93 if hit else .85).normalized(), Vector3(.12, -.03, 1.0).slerp(Vector3(.05, 1.0, -.10).normalized(), up).normalized()]
			f.grip = [Vector3(.20, 1.02 + (0.0 if hit else .12), .10 + (0.0 if hit else -.02)) / z, H / z]; f.bow = lerpf(.10, .02, up) if hit else .05
			if hit and u > .78 and beat != n: beat = n; s.man = f; if s.d < 90.0: game.sound.one("anvil", s.q.t * Vector3(.35, 1.0, .10), -12.0 if k else -14.0, 1.0); _spark(s)
var sp: GPUParticles3D
func _spark(s: Dictionary) -> void:
	if s.d > 24.0: return
	if sp == null:
		sp = GPUParticles3D.new(); sp.amount = 9; sp.lifetime = .42; sp.one_shot = true; sp.explosiveness = 1.0; sp.emitting = false; sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 80; m.initial_velocity_min = 1.0; m.initial_velocity_max = 2.4; m.gravity = Vector3(0, -7, 0); m.color = Color(1, .62, .2); sp.process_material = m
		var b := BoxMesh.new(); b.size = Vector3(.012, .012, .012); var k := StandardMaterial3D.new(); k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(1, .7, .3); b.material = k; sp.draw_pass_1 = b; add_child(sp)
	sp.global_position = s.q.t * Vector3(.35, 1.03, .10); sp.restart(); sp.emitting = true
func _sound(dt: float, s: Dictionary) -> void:
	if hum == null:
		var two := []; for n in ["mill_loop", "sawcut_loop"]: var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = 7.0; p.max_distance = 150.0; p.volume_db = -60.0; p.attenuation_filter_cutoff_hz = 5000; var st: AudioStreamOggVorbis = load("res://audio/%s.ogg" % n).duplicate(); st.loop = true; p.stream = st; add_child(p); two.append(p)
		hum = two[0]; cut = two[1]
	var mill: bool = not s.is_empty() and s.q.m == "sawmill"; var a := -60.0; var b := -60.0
	if not s.is_empty() and s.run > .02:
		if mill: a = lerpf(-34.0, -9.0, s.run); hum.global_position = s.q.t * Vector3(5.0, 1.4, -2.9); hum.pitch_scale = lerpf(.55, 1.0, s.run); cut.global_position = s.q.t * Vector3(0, 1.0, -1.5); b = -10.0 if s.get("cut", false) or (s.d > 52.0 and s.t > 3.4 and s.t < 11.0) else -60.0
		else: var v: float = absf(s.get("v", 0.0)); a = lerpf(-40.0, -15.0, sqrt(v)); hum.global_position = s.q.t * Vector3(14.0, 2.5, 0); hum.pitch_scale = lerpf(.45, .72, v)
	hum.volume_db = lerpf(hum.volume_db, a, minf(1.0, dt * 4.0)); cut.volume_db = lerpf(cut.volume_db, b, minf(1.0, dt * (7.0 if b > -59.0 else 3.0))); cut.pitch_scale = 1.0 + .02 * sin(clock * 1.3)
	for p in [hum, cut]:
		if p.volume_db > -50.0 and not p.playing: p.play(randf() * 6.0)
		elif p.volume_db < -54.0 and p.playing: p.stop()
func clear() -> void:
	S.clear(); for k in smoke: if is_instance_valid(smoke[k]): smoke[k].queue_free()
	smoke.clear(); if hum: hum.stop(); cut.stop(); hum.volume_db = -60.0; cut.volume_db = -60.0
