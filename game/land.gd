extends Node3D
# The country beyond the home valley: real ground everywhere, made in pieces around you by worker threads.
# Heights = country map + fine detail + rivers cut in + railway beds (cuttings, banks) + the player's own changes.
const Towns = preload("res://game/towns.gd")
const Solid = preload("res://game/solid.gd")
const RAIL_W := 1300.0
var world
var W := 0; var H := 0; var M := 41.6667; var CX := 0.0; var CY := 0.0
var base: PackedFloat32Array
var kinds: Image
var info: Dictionary
var n1 := FastNoiseLite.new(); var n2 := FastNoiseLite.new(); var nf := FastNoiseLite.new(); var nm := FastNoiseLite.new()
var rivers := {}             # cell -> [x0,z0,x1,z1,w,y0,y1]
var lines := {}              # id -> {P, n, off, tunnels, bridges, stations}
var rail_cells := {}         # cell -> [[line id, point index], ...]
var flats := {}              # cell -> a town with a station: the whole place is graded to the level of its platform, with slopes around it
var pads := {}               # cell -> [x, z, radius, y]     level ground under houses and yards
var nodes := {}              # key -> chunk record
var want := []
var busy := {}
var done: Array = []
var lock := Mutex.new()
var mat: ShaderMaterial
var root: Array = []
var idx := {}
var tcells := {}             # tree cells
var rcells := {}             # rail pieces
var tick := 0.0
var stamp := 0
var cam := Vector3.ZERO
var water := {}
var sea: MeshInstance3D
const CELL := 1024.0
func ck(x: float, z: float) -> Vector2i: return Vector2i(int(floorf(x / CELL)), int(floorf(z / CELL)))
func setup(w) -> void:
	world = w; info = JSON.parse_string(FileAccess.get_file_as_string("res://world/land.json")); W = int(info.w); H = int(info.h); M = info.m; CX = info.cx; CY = info.cy
	base = FileAccess.get_file_as_bytes("res://world/land_h.bin").to_float32_array(); kinds = load("res://world/land_k.png").get_image(); if kinds.is_compressed(): kinds.decompress()
	n1.seed = 5; n1.frequency = 1.0 / 210.0; n1.fractal_octaves = 4; n1.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n2.seed = 8; n2.frequency = 1.0 / 330.0; n2.fractal_type = FastNoiseLite.FRACTAL_RIDGED; n2.fractal_octaves = 5; nf.seed = 21; nf.frequency = 1.0 / 380.0; nf.fractal_octaves = 3; nm.seed = 3; nm.frequency = 1.0 / 45.0; nm.fractal_octaves = 2
	var rb := FileAccess.get_file_as_bytes("res://world/land_r.bin").to_float32_array()
	for r in info.rivers:
		for i in range(int(r[0]), int(r[0] + r[1]) - 1):
			var a := i * 4; var b := a + 4; var q := [rb[a], rb[a + 2], rb[b], rb[b + 2], (rb[a + 3] + rb[b + 3]) * .5, rb[a + 1], rb[b + 1]]; _bucket(rivers, q, minf(q[0], q[2]) - 140, minf(q[1], q[3]) - 140, maxf(q[0], q[2]) + 140, maxf(q[1], q[3]) + 140)
	mat = ShaderMaterial.new(); mat.shader = load("res://shaders/land.gdshader")
	for k in [["tex", "res://tex/terrain_arr.jpg"], ["ngrass", "res://tex/n_grass.png"], ["nrock", "res://tex/n_rock.png"]]: mat.set_shader_parameter(k[0], load(k[1]))
	for j in range(-6, 6): for i in range(-5, 7): root.append([i * 8192.0, j * 8192.0])
	sea = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(90000, 120000); sea.mesh = pm; sea.position = Vector3(-60000, -.6, 0); var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/sea.gdshader"); wm.set_shader_parameter("n", load("res://tex/n_rock.png")); sea.material_override = wm; sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(sea)
func _bucket(d: Dictionary, q, x0: float, z0: float, x1: float, z1: float) -> void:
	var a := ck(x0, z0); var b := ck(x1, z1)
	for j in range(a.y, b.y + 1): for i in range(a.x, b.x + 1):
		var k := Vector2i(i, j)
		if not d.has(k): d[k] = [q]
		elif shared: d[k] = d[k] + [q]      # a thread may be reading the old list
		else: d[k].append(q)
	old = true
# The worker threads never look at the lists themselves, only at a frozen copy taken on the main thread. A new copy is made after a change.
var shared := false
var old := true
var snap := {}
func shot() -> Dictionary:
	if old:
		var L := {}; for id in lines: L[id] = lines[id].duplicate()
		snap = {rails = rail_cells.duplicate(), pads = pads.duplicate(), flats = flats.duplicate(), lines = L}; shared = true; old = false
	return snap

# ---------- a railway line laid through the country
func add_line(id: String, P: PackedFloat32Array, opt := {}) -> Dictionary:
	var n := P.size() / 3; var L := {P = P, n = n, tunnels = opt.get("tunnels", []), bridges = opt.get("bridges", []), stops = opt.get("stops", []), w = PackedFloat32Array(), id = id}; L.w.resize(n); L.w.fill(1.0); lines[id] = L; old = true
	for s in L.stops: var c := int(s.s / 2.0); for i in range(maxi(0, c - 130), mini(n, c + 131)): L.w[i] = maxf(L.w[i], 1.0 + 3.6 * exp(-pow((i - c) / 88.0, 4.0)))
	if not opt.has("tunnels"): _find_works(L)
	for i in range(0, n - 8, 8): var x := P[i * 3]; var z := P[i * 3 + 2]; _bucket(rail_cells, [id, i], x - 110, z - 110, x + 110, z + 110)
	return L
func _find_works(L: Dictionary) -> void:      # where the ground is far above: a tunnel; far below or water: a bridge
	var P: PackedFloat32Array = L.P; var st := {t = -1, b = -1}; var off := PackedFloat32Array(); off.resize(L.n / 4 + 1); var wet := PackedByteArray(); wet.resize(off.size())
	for k in off.size(): var i := mini(k * 4, L.n - 1); var x := P[i * 3]; var z := P[i * 3 + 2]; off[k] = P[i * 3 + 1] - ground(x, z); wet[k] = 1 if in_river(x, z) > 0.0 else 0
	for q in [["tunnels", func(k): return off[k] < -15.0, 12, 10], ["bridges", func(k): return off[k] > 9.0 or wet[k] == 1, 3, 4]]:
		var a := -1; var last := -99
		for k in off.size() + 1:
			var yes: bool = k < off.size() and q[1].call(k)
			if yes and a < 0: a = k
			if yes: last = k
			if a >= 0 and (k - last > q[3] or k == off.size()):
				var e := 1 if q[0] == "bridges" else 0
				if last - a >= q[2] or e == 1: L[q[0]].append([(a - e) * 8.0, (last + e) * 8.0])
				a = -1
	# a bridge inside or right beside a tunnel makes no sense
	L.bridges = L.bridges.filter(func(b): return not L.tunnels.any(func(t): return b[0] < t[1] + 30 and b[1] > t[0] - 30))
func in_river(x: float, z: float) -> float:
	var best := -99.0
	for q in rivers.get(ck(x, z), []): var d := _seg(x, z, q[0], q[1], q[2], q[3]); best = maxf(best, q[4] * .5 + 3.0 - d.x)
	return best
func _seg(x: float, z: float, ax: float, az: float, bx: float, bz: float) -> Vector2:
	var dx := bx - ax; var dz := bz - az; var t := clampf(((x - ax) * dx + (z - az) * dz) / maxf(dx * dx + dz * dz, .001), 0.0, 1.0); var ex := ax + dx * t - x; var ez := az + dz * t - z; return Vector2(sqrt(ex * ex + ez * ez), t)

# ---------- heights
func _cub(a: float, b: float, c: float, d: float, t: float) -> float: return b + .5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)))
func _at(i: int, j: int) -> float: return base[clampi(j, 0, H - 1) * W + clampi(i, 0, W - 1)]
func coarse(x: float, z: float) -> float:
	var u := x / M + CX; var v := z / M + CY; var i := int(floorf(u)); var j := int(floorf(v)); var f := u - i; var g := v - j
	return _cub(_cub(_at(i - 1, j - 1), _at(i, j - 1), _at(i + 1, j - 1), _at(i + 2, j - 1), f), _cub(_at(i - 1, j), _at(i, j), _at(i + 1, j), _at(i + 2, j), f), _cub(_at(i - 1, j + 1), _at(i, j + 1), _at(i + 1, j + 1), _at(i + 2, j + 1), f), _cub(_at(i - 1, j + 2), _at(i, j + 2), _at(i + 1, j + 2), _at(i + 2, j + 2), f), g)
func kind(x: float, z: float) -> Color: return kinds.get_pixel(clampi(int((x / M + CX) / 4.0), 0, kinds.get_width() - 1), clampi(int((z / M + CY) / 4.0), 0, kinds.get_height() - 1))     # r forest, g desert, b plains, a mountains
func detail(x: float, z: float, h: float, mt: float, ds: float, pl: float) -> float:
	var d := maxf(absf(x), absf(z)) - 2048.0; var k := clampf(d / 220.0, 0.0, 1.0) * clampf((h - .3) * .35, 0.0, 1.0)
	if k <= 0.0: return 0.0
	return k * (n1.get_noise_2d(x, z) * (5.5 + 9.0 * mt + 4.0 * ds - 3.5 * pl) + (n2.get_noise_2d(x, z) * .5 + .25) * (mt * 120.0 + ds * 22.0) + nm.get_noise_2d(x, z) * .5)
func ground(x: float, z: float) -> float:      # natural ground, no rails or rivers
	if absf(x) < 2047.9 and absf(z) < 2047.9: return world.height(x, z)
	var c := coarse(x, z); var k := kind(x, z); return c + detail(x, z, c, k.a, k.g, k.b)
var jobs: Array = []
func _task(c: Callable) -> void:
	for j in jobs.duplicate(): if WorkerThreadPool.is_task_completed(j): WorkerThreadPool.wait_for_task_completion(j); jobs.erase(j)
	jobs.append(WorkerThreadPool.add_task(c))
func _exit_tree() -> void: for j in jobs: WorkerThreadPool.wait_for_task_completion(j)
func height(x: float, z: float) -> float:      # the ground you stand on
	if absf(x) < 2047.9 and absf(z) < 2047.9: return world.height(x, z)
	var c := Vector2i(int(floorf(x / 256.0)), int(floorf(z / 256.0))); var r = nodes.get(Vector3i(c.x, c.y, 256)); 
	if r != null and r.has("h"):
		var u := (x - c.x * 256.0) / 4.0; var v := (z - c.y * 256.0) / 4.0; var i := mini(int(u), 63); var j := mini(int(v), 63); var f := u - i; var g := v - j; var q: PackedFloat32Array = r.h; var o := (j + 1) * 67 + i + 1
		if (i + j) % 2 == 0: return q[o] + (q[o + 1] - q[o]) * f + (q[o + 67] - q[o]) * g if f + g < 1.0 else q[o + 68] + (q[o + 67] - q[o + 68]) * (1.0 - f) + (q[o + 1] - q[o + 68]) * (1.0 - g)      # the very triangles that are drawn
		return q[o] + (q[o + 1] - q[o]) * f + (q[o + 68] - q[o + 1]) * g if f > g else q[o] + (q[o + 68] - q[o + 67]) * f + (q[o + 67] - q[o]) * g
	var a := PackedFloat32Array([ground(x, z)]); var g := PackedByteArray([0]); _carve(a, g, x, z, 1.0, 1, shot()); return a[0]

func firm(t: Dictionary) -> bool:      # is the fine ground under this whole town there, and not about to change? before that nothing can be laid on it
	var a := {}; for x in range(int(t.x0) - (78 if t.kind in ["wood", "coal", "ore", "copper", "salt"] else 24), int(t.x1) + 64, 40): for z in ([0.0, 40.0, 84.0] if t.rail else [-24.0, 0.0, 24.0]): var w: Vector3 = t.base * Vector3(minf(x, t.x1 + 24.0), 0, z); if absf(w.x) >= 2047.9 or absf(w.z) >= 2047.9: a[Vector3i(int(floorf(w.x / 256.0)), int(floorf(w.z / 256.0)), 256)] = 1
	return a.keys().all(func(k): return nodes.has(k) and nodes[k].has("h") and not busy.has(k))
static func yard_w(u: float) -> float: return 7.0 + 25.2 * exp(-pow(u / 176.0, 4.0))      # how far from the rails a station yard is level (add_line makes it so)
static func graded(f: Dictionary, x: float, z: float, h: float) -> float:      # the ground of a town: gently uneven inside, sloping up or down to the country outside
	var dx: float = x - f.o.x; var dz: float = z - f.o.z; var u: float = dx * f.ux.x + dz * f.ux.y; var v: float = -dx * f.ux.y + dz * f.ux.x
	var d := Vector2(maxf(0.0, maxf(f.x0 - u, u - f.x1)), maxf(0.0, maxf(f.z0 - v, v - f.z1))).length(); if d > 70.0: return h
	var k := clampf((u - f.s0) / 8.0, 0.0, f.p.size() - 1.001); var i := int(k); var st: float = lerpf(f.p[i], f.p[i + 1], k - i); var y := lerpf(f.y0, st, smoothstep(yard_w(u), f.zs - 8.0, v)); var sl := .35 + d * .5
	return lerpf(clampf(h, y - sl, y + sl), h, smoothstep(45.0, 70.0, d))
# rivers and railway beds, cut into a grid of heights (n x n points, first at x0,z0)
func _carve(h: PackedFloat32Array, yard: PackedByteArray, x0: float, z0: float, c: float, n: int, S: Dictionary, wet := true) -> void:
	var x1 := x0 + c * (n - 1); var z1 := z0 + c * (n - 1); var ka := ck(x0, z0); var kb := ck(x1, z1); var seen := {}; var wide := c > 40.0
	if wet: for kj in range(ka.y, kb.y + 1): for ki in range(ka.x, kb.x + 1):
		for q in rivers.get(Vector2i(ki, kj), []):
			var hw: float = q[4] * .5; var R := hw + 26.0; if c > 20.0: R = maxf(R, c * .8); hw = maxf(hw, c * .45)
			var ia := maxi(0, int(ceilf((minf(q[0], q[2]) - R - x0) / c))); var ib := mini(n - 1, int(floorf((maxf(q[0], q[2]) + R - x0) / c))); var ja := maxi(0, int(ceilf((minf(q[1], q[3]) - R - z0) / c))); var jb := mini(n - 1, int(floorf((maxf(q[1], q[3]) + R - z0) / c)))
			if ia > ib or ja > jb: continue
			for j in range(ja, jb + 1): for i in range(ia, ib + 1):
				var d := _seg(x0 + i * c, z0 + j * c, q[0], q[1], q[2], q[3]); if d.x > R: continue
				var y := lerpf(q[5], q[6], d.y); var o := j * n + i; var bed := y - 2.6 + maxf(0.0, d.x - hw * .72) * .40; if bed < h[o]: h[o] = lerpf(bed, h[o], smoothstep(R - 9.0, R, d.x))
	if wide and c > 100.0: return
	var bd := PackedFloat32Array(); var by := PackedFloat32Array(); var bw := PackedFloat32Array(); var any := false; var cd := PackedFloat32Array(); var cy := PackedFloat32Array(); var cl := PackedFloat32Array(); var hill := false
	for kj in range(ka.y, kb.y + 1): for ki in range(ka.x, kb.x + 1):
		for q in S.rails.get(Vector2i(ki, kj), []):
			if seen.has(q): continue
			seen[q] = 1; var L: Dictionary = S.lines[q[0]]; var P: PackedFloat32Array = L.P; var a: int = q[1]; var b := mini(a + 8, L.n - 1); var s := a * 2.0; var se := b * 2.0; var parts := []; var at := s; var skip := false      # the piece of line, cut exactly where a tunnel begins or ends
			for t in L.tunnels:
				if t[1] <= s or t[0] >= se: continue
				if t[0] > at: parts.append([at, t[0], INF, INF])
				parts.append([maxf(at, t[0]), minf(se, t[1]), t[0], t[1]]); at = minf(se, t[1])
			if at < se: parts.append([at, se, INF, INF])
			for t in L.bridges: if s > t[0] - 2.0 and s + 16.0 < t[1] + 2.0: skip = true
			for k in parts:
				var tn: bool = k[2] != INF; if skip and not tn: continue
				var A := _pt(L, k[0]); var B := _pt(L, k[1]); var wd: float = L.w[a]; var R := 36.0 if tn else 7.0 * wd + 58.0
				var ia := maxi(0, int(ceilf((minf(A.x, B.x) - R - x0) / c))); var ib := mini(n - 1, int(floorf((maxf(A.x, B.x) + R - x0) / c))); var ja := maxi(0, int(ceilf((minf(A.z, B.z) - R - z0) / c))); var jb := mini(n - 1, int(floorf((maxf(A.z, B.z) + R - z0) / c)))
				if ia > ib or ja > jb: continue
				if not any: any = true; bd.resize(n * n); bd.fill(1e9); by.resize(n * n); bw.resize(n * n)
				if tn and not hill: hill = true; cd.resize(n * n); cd.fill(1e9); cy.resize(n * n); cl.resize(n * n)
				for j in range(ja, jb + 1): for i in range(ia, ib + 1):
					var d := _seg(x0 + i * c, z0 + j * c, A.x, A.z, B.x, B.z); var o := j * n + i
					if tn:
						if d.x < cd[o]: cd[o] = d.x; cy[o] = lerpf(A.y, B.y, d.y); var u: float = lerpf(k[0], k[1], d.y); cl[o] = minf(u - k[2], k[3] - u)
					elif d.x < bd[o]: bd[o] = d.x; by[o] = lerpf(A.y, B.y, d.y) - .75; bw[o] = lerpf(wd, L.w[b], d.y)
	if any:
		for o in n * n:
			if hill and cd[o] < bd[o]:      # over a tunnel: always enough ground above the lining, rising gently behind the top of the portal
				var lat := maxf(0.0, cd[o] - 9.5); if cd[o] < 36.0: h[o] = clampf(h[o], cy[o] + 9.0 - lat * .6, cy[o] + 9.2 + maxf(0.0, cl[o] - 3.0) * .9 + lat * .62)
				continue
			var d := bd[o]; if d > 90.0: continue
			var w0 := 7.0 * bw[o]; var y := by[o]
			if d <= w0: h[o] = y; yard[o] = 255 if d < 3.6 else (int(lerpf(105.0, 215.0, clampf((bw[o] - 1.0) / 2.0, 0.0, 1.0) * clampf(1.6 - d / 16.0, 0.0, 1.0))))
			else:
				var sl := (d - w0) * .62; var y2 := clampf(h[o], y - sl, y + sl)
				if absf(h[o] - y2) > .3: yard[o] = maxi(yard[o], 60)
				h[o] = y2
	var got := {}
	for kj in range(ka.y, kb.y + 1): for ki in range(ka.x, kb.x + 1):
		for f in S.flats.get(Vector2i(ki, kj), []):
			if got.has(f.id): continue
			got[f.id] = 1
			for j in n: for i in n:
				var o := j * n + i; if any and bd[o] <= 7.0 * bw[o] or hill and cd[o] < minf(bd[o], 14.0): continue
				h[o] = graded(f, x0 + i * c, z0 + j * c, h[o])
	var pw := PackedFloat32Array(); var py := PackedFloat32Array(); var pd := PackedFloat32Array(); var done_ := {}
	for kj in range(ka.y, kb.y + 1): for ki in range(ka.x, kb.x + 1):
		for q in S.pads.get(Vector2i(ki, kj), []):
			var id := Vector2i(int(q[0] * 8.0), int(q[1] * 8.0)); if done_.has(id): continue
			done_[id] = 1; var R: float = q[2] + 11.0; var ia := maxi(0, int(ceilf((q[0] - R - x0) / c))); var ib := mini(n - 1, int(floorf((q[0] + R - x0) / c))); var ja := maxi(0, int(ceilf((q[1] - R - z0) / c))); var jb := mini(n - 1, int(floorf((q[1] + R - z0) / c)))
			if ia > ib or ja > jb: continue
			if pw.is_empty(): pw.resize(n * n); py.resize(n * n); pd.resize(n * n); pd.fill(99.0)
			for j in range(ja, jb + 1): for i in range(ia, ib + 1):
				var d: float = Towns.pad_d(q, x0 + i * c, z0 + j * c); if d > 10.0: continue
				var o := j * n + i; var w := pow(d + .3, -4.0); pw[o] += w; py[o] += w * q[3]; pd[o] = minf(pd[o], d); if d < 1.2: yard[o] = maxi(yard[o], 150 if q.size() > 5 else 155)
	for o in pw.size(): if pd[o] < 10.0: h[o] = lerpf(py[o] / pw[o], h[o], smoothstep(1.0, 10.0, pd[o]))

func dig(P: PackedFloat32Array, tunnels: Array, bridges: Array, hts: PackedFloat32Array, N: int) -> void:      # cut a railway into the one fixed piece of ground of the home valley, the same way as everywhere else
	var L := {P = P, n = P.size() / 3, tunnels = tunnels, bridges = bridges, w = PackedFloat32Array()}; L.w.resize(L.n); L.w.fill(1.0); var R := {}; var B := {}
	for i in range(0, L.n - 1, 8):
		var x := P[i * 3]; var z := P[i * 3 + 2]; if absf(x) > 2160.0 or absf(z) > 2160.0: continue
		var a := ck(x - 110, z - 110); var b := ck(x + 110, z + 110); for j in range(a.y, b.y + 1): for k in range(a.x, b.x + 1): var c := Vector2i(k, j); if not R.has(c): R[c] = []
		for j in range(a.y, b.y + 1): for k in range(a.x, b.x + 1): R[Vector2i(k, j)].append(["cut", i])
		for dz in [-90, 0, 90]: for dx in [-90, 0, 90]: var bx := int(floorf((x + dx + 2048.0) / 128.0)); var bz := int(floorf((z + dz + 2048.0) / 128.0)); if bx >= 0 and bz >= 0 and bx < 32 and bz < 32: B[Vector2i(bx, bz)] = 1
	var S := {rails = R, lines = {"cut": L}, pads = {}, flats = {}}
	for b in B:
		var h := PackedFloat32Array(); h.resize(33 * 33); var y := PackedByteArray(); y.resize(33 * 33); for j in 33: for i in 33: h[j * 33 + i] = hts[mini(b.y * 32 + j, N - 1) * N + mini(b.x * 32 + i, N - 1)]
		_carve(h, y, b.x * 128.0 - 2048.0, b.y * 128.0 - 2048.0, 4.0, 33, S, false)
		for j in 32: for i in 32: hts[(b.y * 32 + j) * N + b.x * 32 + i] = h[j * 33 + i]
	himg = null; gkey = Vector2i(99999, 0)

# ---------- pieces of ground (made in a thread)
func _index(n: int) -> PackedInt32Array:
	if idx.has(n): return idx[n]
	var ix := PackedInt32Array(); var m := n + 1
	for j in n: for i in n:
		var a := j * m + i
		if (i + j) % 2 == 0: ix.append_array([a, a + 1, a + m, a + 1, a + m + 1, a + m])
		else: ix.append_array([a, a + 1, a + m + 1, a, a + m + 1, a + m])
	var o := m * m
	for e in 4 * n:      # a skirt all round hides the joints between fine and coarse pieces
		var k := e % n; var a: int; var b: int
		match e / n:
			0: a = k; b = k + 1
			1: a = k * m + n; b = (k + 1) * m + n
			2: a = n * m + n - k; b = n * m + n - k - 1
			_: a = (n - k) * m; b = (n - k - 1) * m
		ix.append_array([a, o + e * 2, b, b, o + e * 2, o + e * 2 + 1])
	idx[n] = ix; return ix
func _make(key: Vector3i, S: Dictionary, ver: int) -> void:
	var size := float(key.z); var n := 64 if key.z <= 512 else 32; var c := size / n; var x0 := key.x * size; var z0 := key.y * size; var m := n + 3; var h := PackedFloat32Array(); h.resize(m * m); var yard := PackedByteArray(); yard.resize(m * m)
	# country height, four rows at a time
	var sx := x0 - c; var sz := z0 - c; var K := []      # kinds at 5 x 5 points, blended between
	for q in 5: for p in 5: K.append(kind(x0 + size * p * .25, z0 + size * q * .25))
	var ka := PackedFloat32Array(); var kg := PackedFloat32Array(); var kb := PackedFloat32Array(); var kf := PackedFloat32Array(); for a in [ka, kg, kb, kf]: a.resize(m * m)
	var ui := PackedInt32Array(); var uf := PackedFloat32Array(); ui.resize(m); uf.resize(m)
	for i in m: var u := (sx + i * c) / M + CX; ui[i] = int(floorf(u)); uf[i] = u - ui[i]
	var j0 := int(floorf(sz / M + CY)) - 1; var j1 := int(floorf((sz + (m - 1) * c) / M + CY)) + 3; var rows := PackedFloat32Array(); rows.resize((j1 - j0) * m)
	for j in range(j0, j1):
		var ro := clampi(j, 0, H - 1) * W; var o := (j - j0) * m
		for i in m: var k := clampi(ui[i], 1, W - 3); rows[o + i] = _cub(base[ro + k - 1], base[ro + k], base[ro + k + 1], base[ro + k + 2], uf[i])
	for j in m:
		var z := sz + j * c; var v := z / M + CY; var jj := int(floorf(v)); var g := v - jj; var o0 := (jj - 1 - j0) * m; var kv := clampf((j - 1.0) / n * 4.0, 0.0, 3.999); var kj := int(kv); var kg2 := kv - kj
		for i in m:
			var x := sx + i * c; var o := j * m + i; var hv := _cub(rows[o0 + i], rows[o0 + m + i], rows[o0 + 2 * m + i], rows[o0 + 3 * m + i], g); var ku := clampf((i - 1.0) / n * 4.0, 0.0, 3.999); var ki := int(ku); var kc: Color = K[kj * 5 + ki].lerp(K[kj * 5 + ki + 1], ku - ki).lerp(K[kj * 5 + ki + 5].lerp(K[kj * 5 + ki + 6], ku - ki), kg2)
			if absf(x) < 2048.01 and absf(z) < 2048.01: hv = world.home(x, z)
			else: hv += detail(x, z, hv, kc.a, kc.g, kc.b)
			h[o] = hv; ka[o] = kc.a; kg[o] = kc.g; kb[o] = kc.b; kf[o] = kc.r
	_carve(h, yard, sx, sz, c, m, S)
	var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var w := n + 1; V.resize(w * w + 8 * n); N.resize(V.size()); C.resize(V.size()); U.resize(V.size()); var lo := 1e9; var hi := -1e9
	for j in w: for i in w:
		var o := (j + 1) * m + i + 1; var y := h[o]; var p := j * w + i; lo = minf(lo, y); hi = maxf(hi, y); V[p] = Vector3(i * c, y, j * c); var nn := Vector3(h[o - 1] - h[o + 1], 2.0 * c, h[o - m] - h[o + m]).normalized(); N[p] = nn; var x := x0 + i * c; var z := z0 + j * c; var steep := 1.0 - nn.y; var fo := forest(x, z, y, steep, kf[o], kg[o], kb[o], ka[o]); var yd := yard[o] / 255.0
		C[p] = Color(fo * (1.0 - minf(1.0, yd * 2.0)), yd, clampf((steep - lerpf(.17, .10, clampf(c / 60.0, 0, 1))) * 6.0, 0, 1), kg[o]); U[p] = Vector2(kb[o], ka[o])
	var dn := maxf(6.0, c * 1.2); var o2 := w * w
	for e in 4 * n:
		var k := e % n; var a: int; var b: int
		match e / n:
			0: a = k; b = k + 1
			1: a = k * w + n; b = (k + 1) * w + n
			2: a = n * w + n - k; b = n * w + n - k - 1
			_: a = (n - k) * w; b = (n - k - 1) * w
		var t := o2 + e * 2; V[t] = V[a] - Vector3(0, dn, 0); N[t] = N[a]; C[t] = C[a]; U[t] = U[a]; t += 1; V[t] = V[b] - Vector3(0, dn, 0); N[t] = N[b]; C[t] = C[b]; U[t] = U[b]
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = _index(n); var me := ArrayMesh.new(); me.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var im: Image = null; var sp: Image = null
	if key.z == 256:
		im = Image.create_from_data(m, m, false, Image.FORMAT_RF, h.to_byte_array()); var sb := PackedByteArray(); sb.resize(w * w * 3)
		for p in w * w: sb[p * 3] = C[p].r8; sb[p * 3 + 1] = maxi(C[p].g8, int(smoothstep(.45, .7, C[p].a + .1) * 255.0) if C[p].a > .3 else 0); sb[p * 3 + 2] = C[p].b8
		sp = Image.create_from_data(w, w, false, Image.FORMAT_RGB8, sb)
	var wa = _water(x0, z0, size, (c - 4.0) * .05) if key.z <= 1024 else null
	lock.lock(); done.append({key = key, mesh = me, h = h if key.z == 256 else null, lo = lo, hi = hi, water = wa, img = im, spl = sp, ver = ver}); lock.unlock()
func forest(x: float, z: float, y: float, steep: float, f: float, ds: float, pl: float, mt: float) -> float:
	var k := nf.get_noise_2d(x, z) * 1.5 + .10 + (f - .42) * 2.1 - ds * 2.2 - pl * .55; return clampf(k * 2.4 + .25, 0.0, 1.0) * (1.0 - smoothstep(.20, .34, steep)) * (1.0 - smoothstep(560.0, 700.0, y)) * clampf((y - 1.5) * .5, 0, 1)
func _water(x0: float, z0: float, size: float, up: float):
	var st: SurfaceTool = null; var ka := ck(x0, z0); var kb := ck(x0 + size - 1, z0 + size - 1); var seen := {}
	for kj in range(ka.y, kb.y + 1): for ki in range(ka.x, kb.x + 1): for q in rivers.get(Vector2i(ki, kj), []):
		if seen.has(q): continue
		seen[q] = 1; var mx: float = (q[0] + q[2]) * .5; var mz: float = (q[1] + q[3]) * .5; if mx < x0 or mz < z0 or mx >= x0 + size or mz >= z0 + size: continue
		if st == null: st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(q[0] - x0, q[5] + up, q[1] - z0); var b := Vector3(q[2] - x0, q[6] + up, q[3] - z0); var d := (b - a); d.y = 0; var s: Vector3 = d.normalized().cross(Vector3.UP) * (q[4] * .5 + 3.0); var e := d.normalized() * 2.5; var l: float = fposmod(q[0] * .7 + q[1] * .4, 64.0)
		for p in [[a - e - s, 0, l], [b + e - s, 0, l + 6.0], [a - e + s, 1, l], [a - e + s, 1, l], [b + e - s, 0, l + 6.0], [b + e + s, 1, l + 6.0]]: st.set_normal(Vector3.UP); st.set_uv(Vector2(p[1], p[2])); st.add_vertex(p[0])
	return st.commit() if st != null else null

# ---------- choosing what to show
func _inside(x: float, z: float, s: float) -> bool: return x >= -2048.0 and z >= -2048.0 and x + s <= 2048.0 and z + s <= 2048.0
func _touch(x: float, z: float, s: float) -> bool: return x < 2048.0 and z < 2048.0 and x + s > -2048.0 and z + s > -2048.0
func _dist(x: float, z: float, s: float) -> float: return Vector2(maxf(maxf(x - cam.x, cam.x - x - s), 0.0), maxf(maxf(z - cam.z, cam.z - z - s), 0.0)).length()
func _pick(x: float, z: float, s: float, show: Dictionary) -> bool:      # true when this square is fully covered
	if near_home and _inside(x, z, s): return true
	var key := Vector3i(int(x / s), int(z / s), int(s)); var d := _dist(x, z, s); var split: bool = s > 256.0 and (d < s * detail_k or (near_home and _touch(x, z, s) and s > 512.0))
	if d > 21000.0: return true
	if split:
		var h := s * .5; var sub := {}; var ok := true
		for q in [[x, z], [x + h, z], [x, z + h], [x + h, z + h]]: ok = _pick(q[0], q[1], h, sub) and ok
		if ok or not nodes.has(key): show.merge(sub)
		else: show[key] = 1; nodes[key].t = stamp
		if not ok and not (near_home and _touch(x, z, s)): _need(key, d + s * .2)
		return ok or nodes.has(key)
	if nodes.has(key) and nodes[key].has("mi"): show[key] = 1; nodes[key].t = stamp; return true
	_need(key, d); return false
var near_home := true
var detail_k := 1.05
func _need(key: Vector3i, d: float) -> void: if not busy.has(key) and not nodes.has(key): want.append([d, key])
func ready_near() -> bool:       # is the ground close to the camera there yet?
	for off in [Vector2(-90, -90), Vector2(90, -90), Vector2(-90, 90), Vector2(90, 90)]:
		var x: float = cam.x + off.x; var z: float = cam.z + off.y; if absf(x) < 2048.0 and absf(z) < 2048.0: continue
		if not nodes.has(Vector3i(int(floorf(x / 256.0)), int(floorf(z / 256.0)), 256)): return false
	return true
func update(dt: float, c: Vector3, fast := false) -> void:
	cam = c; stamp = Time.get_ticks_msec()
	lock.lock(); var got := done; done = []; lock.unlock()
	var lim := 99 if fast else 2
	while not got.is_empty() and lim > 0:
		var r: Dictionary = got.pop_front(); lim -= 1; if busy.get(r.key, -1) != r.ver: continue
		busy.erase(r.key); _install(r)
	if not got.is_empty(): lock.lock(); done = got + done; lock.unlock()
	tick -= dt; if tick > 0.0 and not fast: return
	tick = .2; near_home = maxf(absf(cam.x), absf(cam.z)) < 7000.0; want.clear(); var show := {}
	for q in root: _pick(q[0], q[1], 8192.0, show)
	for k in nodes:
		var r: Dictionary = nodes[k]; r.mi.visible = show.has(k)
		if r.wm: r.wm.visible = show.has(k)
	want.sort_custom(func(a, b): return a[0] < b[0]); var room: int = (6 if fast else maxi(1, OS.get_processor_count() / 2 - 1)) - busy.size()
	for q in want:
		if room <= 0: break
		room -= 1; busy[q[1]] = stamp; _index(64); _index(32); _task(_make.bind(q[1], shot(), stamp))
	if nodes.size() > 230:
		for k in nodes.keys(): if stamp - int(nodes[k].t) > 15000: _drop(k)
	_rails(); _trees(fast); _turf()
var gkey := Vector2i(99999, 0)
var gh: ImageTexture
var gs: ImageTexture
func _turf() -> void:        # the grass around you needs the ground under it: a small picture of the heights nearby
	var m: ShaderMaterial = world.grass_mat; var out := maxf(absf(cam.x), absf(cam.z)) > 1985.0; m.set_shader_parameter("near_on", 1.0 if out else 0.0); if not out: return
	var c := Vector2i(int(floorf(cam.x / 256.0)), int(floorf(cam.z / 256.0))); if c == gkey: return
	var a := Image.create(193, 193, false, Image.FORMAT_RF); var b := Image.create(193, 193, false, Image.FORMAT_RGB8); a.fill(Color(-500, 0, 0)); b.fill(Color(1, 1, 1))
	for j in 3: for i in 3:
		var x := c.x + i - 1; var z := c.y + j - 1; var to := Vector2i(i * 64, j * 64)
		if x >= -8 and x < 8 and z >= -8 and z < 8:
			if himg == null: himg = Image.create_from_data(world.N, world.N, false, Image.FORMAT_RF, world.hts.to_byte_array())
			a.blit_rect(himg, Rect2i((x + 8) * 64, (z + 8) * 64, 65, 65), to); b.fill_rect(Rect2i(to, Vector2i(65, 65)), Color(0, 0, 0))
		else:
			var r = nodes.get(Vector3i(x, z, 256))
			if r != null and r.get("img") != null: a.blit_rect(r.img, Rect2i(1, 1, 65, 65), to); b.blit_rect(r.spl, Rect2i(0, 0, 65, 65), to)
	gkey = c; gh = ImageTexture.create_from_image(a); gs = ImageTexture.create_from_image(b); m.set_shader_parameter("nearh", gh); m.set_shader_parameter("nears", gs); m.set_shader_parameter("nearo", Vector2((c.x - 1) * 256.0, (c.y - 1) * 256.0))
var himg: Image
func _install(r: Dictionary) -> void:
	if nodes.has(r.key): _drop(r.key)
	var s := float(r.key.z); var mi := MeshInstance3D.new(); mi.mesh = r.mesh; mi.material_override = _mat_for(r.key); mi.position = Vector3(r.key.x * s, 0, r.key.y * s); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if r.key.z == 256 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visible = false; add_child(mi); var wm: MeshInstance3D = null
	if r.water:
		wm = MeshInstance3D.new(); wm.mesh = r.water; wm.material_override = world.water_mi.material_override; wm.position = mi.position; wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; wm.visible = false; add_child(wm)
	var rec := {mi = mi, wm = wm, t = stamp}
	if r.h != null: rec.h = r.h; rec.img = r.img; rec.spl = r.spl; gkey = Vector2i(99999, 0)
	nodes[r.key] = rec
func _drop(k) -> void:
	nodes[k].mi.queue_free()
	if nodes[k].wm: nodes[k].wm.queue_free()
	nodes.erase(k)
func _mat_for(key: Vector3i) -> Material:      # pieces with a tunnel mouth get a hole cut for it
	var s := float(key.z); var x := key.x * s; var z := key.y * s; var P := []
	for id in lines: for t in lines[id].tunnels: for e in 2:
		var f := frame(id, t[e]); var o := f.origin; var d := f.basis.x * (1.0 if e == 0 else -1.0)
		if o.x > x - 20 and o.z > z - 20 and o.x < x + s + 20 and o.z < z + s + 20: P.append(Vector4(o.x, o.y, o.z, atan2(d.z, d.x)))
	if P.is_empty(): return mat
	while P.size() < 4: P.append(Vector4(0, -9999, 0, 0))
	var m: ShaderMaterial = mat.duplicate(); m.shader = load("res://shaders/land_portal.gdshader"); m.set_shader_parameter("portal", P.slice(0, 4)); return m
func refresh(x0: float, z0: float, x1: float, z1: float) -> void:      # the ground here has changed: make it again
	for k in nodes.keys():
		var s := float(k.z)
		if k.x * s < x1 and k.y * s < z1 and (k.x + 1) * s > x0 and (k.y + 1) * s > z0 and k.z <= 2048: busy[k] = Time.get_ticks_msec(); _task(_make.bind(k, shot(), busy[k]))
	for k in tcells.keys():
		var tx: float = k.x * 128.0; var tz: float = k.y * 128.0
		if tx < x1 and tz < z1 and tx + 128 > x0 and tz + 128 > z0: _fell(k)
func _fell(k) -> void:
	for q in tcells[k].n: q.queue_free()
	tcells.erase(k); Solid.fell(k)

# ---------- rails, laid in 60 m pieces near you
func frame(id: String, s: float, half := 1.2) -> Transform3D:
	var L: Dictionary = lines[id]; var a := _pt(L, s + half); var b := _pt(L, s - half); var x := (a - b).normalized(); var z := x.cross(Vector3.UP).normalized(); return Transform3D(Basis(x, z.cross(x), z), (a + b) * .5)
func _pt(L: Dictionary, s: float) -> Vector3:
	var u := clampf(s / 2.0, 0.0, L.n - 1.001); var i := int(u); var f := u - i; var P: PackedFloat32Array = L.P; var a := i * 3; return Vector3(lerpf(P[a], P[a + 3], f), lerpf(P[a + 1], P[a + 4], f), lerpf(P[a + 2], P[a + 5], f))
func _rails() -> void:
	var made := 0
	for id in lines:
		var L: Dictionary = lines[id]; var P: PackedFloat32Array = L.P; var last := int(L.n * 2.0 / 60.0)
		for k in last + 1:
			var i := mini(k * 30 + 15, L.n - 1); var dx := P[i * 3] - cam.x; var dz := P[i * 3 + 2] - cam.z; var near := dx * dx + dz * dz < RAIL_W * RAIL_W; var key := [id, k]
			if near and not rcells.has(key) and made < 24:
				made += 1; var c := 25 if k < last else int((L.n * 2.0 - k * 60.0) / 2.4); if c < 1: continue
				var B := PackedFloat32Array(); B.resize(c * 12)
				for q in c: var t := frame(id, k * 60.0 + (q + .5) * 2.4); var o := q * 12; for r in 3: B[o + r * 4] = t.basis.x[r]; B[o + r * 4 + 1] = t.basis.y[r]; B[o + r * 4 + 2] = t.basis.z[r]; B[o + r * 4 + 3] = t.origin[r]
				var N := []
				for lod in 2:
					var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = world.rail_mesh[lod]; mm.instance_count = c; mm.buffer = B; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_begin = 0.0 if lod == 0 else 190.0; mi.visibility_range_end = 190.0 if lod == 0 else RAIL_W; add_child(mi); N.append(mi)
				rcells[key] = N
			elif not near and rcells.has(key) and dx * dx + dz * dz > RAIL_W * RAIL_W * 1.3:
				for q in rcells[key]: q.queue_free()
				rcells.erase(key)

# ---------- trees, in 128 m squares, the same scanned trees as the home valley
var tdone: Array = []
var tbusy := {}
func _trees(fast: bool) -> void:
	lock.lock(); var got := tdone; tdone = []; lock.unlock()
	for r in got: tbusy.erase(r.key); _plant(r)
	var R: float = [650.0, 1000.0, 1500.0][world.quality]; var cx := int(floorf(cam.x / 128.0)); var cz := int(floorf(cam.z / 128.0)); var rr := int(R / 128.0) + 1; var room: int = (40 if fast else 5) - tbusy.size(); var L := []
	for j in range(-rr, rr + 1): for i in range(-rr, rr + 1):
		var k := Vector2i(cx + i, cz + j); var d := Vector2(maxf(absf(k.x * 128.0 + 64 - cam.x) - 64, 0), maxf(absf(k.y * 128.0 + 64 - cam.z) - 64, 0)).length(); if d > R or (k.x >= -16 and k.x < 16 and k.y >= -16 and k.y < 16): continue
		if tcells.has(k): _tune(tcells[k], d, R)
		elif not tbusy.has(k): L.append([d, k])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for q in L:
		if room <= 0: break
		room -= 1; tbusy[q[1]] = 1; _task(_grow.bind(q[1], shot()))
	for k in tcells.keys(): if Vector2(k.x * 128.0 + 64 - cam.x, k.y * 128.0 + 64 - cam.z).length() > R + 420.0: _fell(k)
func _tune(t: Dictionary, d: float, R: float) -> void:
	var frac := clampf((1.02 - (d - 20.0) / R) / .72, .04, 1.0); frac = ceilf(frac * 8.0) / 8.0; var fl := d > 48.0; var sh: bool = d < 70.0 and world.quality > 0
	if t.fl != fl:
		t.fl = fl
		for q in t.n: q.multimesh = q.get_meta("far" if fl else "near")
	if t.fr == frac and t.sh == sh: return
	t.fr = frac; t.sh = sh
	for q in t.n: var fm: MultiMesh = q.get_meta("far"); fm.visible_instance_count = -1 if frac >= 1.0 else maxi(1, int(ceilf(fm.instance_count * frac))); q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func clear_of(x: float, z: float, S: Dictionary) -> bool:      # no trees on rails, in rivers, or in yards
	if in_river(x, z) > -5.0: return false
	for q in S.rails.get(ck(x, z), []):
		var L: Dictionary = S.lines[q[0]]; var a: int = q[1]; var b := mini(a + 8, L.n - 1); var P: PackedFloat32Array = L.P; var d := _seg(x, z, P[a * 3], P[a * 3 + 2], P[b * 3], P[b * 3 + 2]); var tn := false
		if d.x < 7.0 * L.w[a] + 6.0:
			for t in L.tunnels: if a * 2.0 > t[0] + 25 and a * 2.0 < t[1] - 25: tn = true
			if not tn: return false
	for q in S.pads.get(ck(x, z), []): if Towns.pad_d(q, x, z) < 3.0: return false
	return true
func _grow(k: Vector2i, S: Dictionary) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = hash(k); var g := 7.6; var n := int(128.0 / g); var out := {firs = PackedFloat32Array(), leaf = PackedFloat32Array()}; var lo := 1e9; var hi := -1e9
	for j in n: for i in n:
		var x := k.x * 128.0 + (i + .5 + rng.randf_range(-.46, .46)) * g; var z := k.y * 128.0 + (j + .5 + rng.randf_range(-.46, .46)) * g; var r := rng.randf(); var r2 := rng.randf(); var r3 := rng.randf(); var r4 := rng.randf(); var kc := kind(x, z); var c := coarse(x, z); if c < 1.5: continue
		var f := forest(x, z, c, 0.0, kc.r, kc.g, kc.b, kc.a); var dry: bool = kc.g > .42; var lone: bool = r > (.985 if dry else .9925) and f < .3
		if not lone and r > pow(f, 1.3) * .93: continue
		var y := c + detail(x, z, c, kc.a, kc.g, kc.b); var y2 := coarse(x + 5, z) + detail(x + 5, z, c, kc.a, kc.g, kc.b); var y3 := coarse(x, z + 5) + detail(x, z + 5, c, kc.a, kc.g, kc.b); if absf(y2 - y) + absf(y3 - y) > 5.6 or not clear_of(x, z, S): continue
		var cut := false; for fl in S.flats.get(ck(x, z), []): if absf(graded(fl, x, z, y) - y) > .4: cut = true
		if cut: continue
		var fir := r2 < clampf(.30 + (y - 90.0) / 260.0 + kc.a * .5 + (kc.r - .5) * .5 + clampf(-z / 26000.0, -.3, .5), .06, .97) and not lone and not dry; var a := r3 * TAU; var B: PackedFloat32Array = out.firs if fir else out.leaf; var w: float; var hh: float; var c0: float; var c1: float; var kd := 0
		if dry: kd = 1; var sc := rng.randf_range(.14, .42); hh = 11.5 * sc; w = hh * 1.2; c0 = .5; c1 = .75; fir = false
		elif fir: kd = 0 if r4 < .5 else (1 if r4 < .8 else 2); var sc := rng.randf_range(.62, 1.18); w = [9.66, 7.18, 7.42][kd] * sc; hh = [19.33, 14.38, 14.84][kd] * sc; c0 = kd * .25; c1 = c0 + .125
		else: kd = 0 if r4 < .8 else 1; var sc := rng.randf_range(.75, 1.25); hh = (16.0 if kd == 0 else 11.5) * sc; w = hh; c0 = kd * .5; c1 = c0 + .25
		B.append_array([cos(a) * w, 0, -sin(a) * w, x, 0, hh, 0, y - .3, sin(a) * w, 0, cos(a) * w, z, c0, c1, rng.randf(), 0.0]); lo = minf(lo, y); hi = maxf(hi, y + hh)
		if fir: out.firs = B
		else: out.leaf = B
	for f in out:
		var B: PackedFloat32Array = out[f]; var c := B.size() / 16
		for i in c: B[i * 16 + 15] = (i + .5) / c
		out[f] = B
	lock.lock(); tdone.append({key = k, b = out, lo = lo, hi = hi}); lock.unlock()
func _plant(r: Dictionary) -> void:
	var N := []
	for f in r.b:
		var B: PackedFloat32Array = r.b[f]; if B.is_empty(): continue
		Solid.plant(r.key, f, B)
		var mi := MultiMeshInstance3D.new()
		for q in ["near", "far"]: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = world.far_mesh[f] if q == "near" else world.flat_mesh[f]; mm.instance_count = B.size() / 16; mm.buffer = B; mi.set_meta(q, mm)
		mi.multimesh = mi.get_meta("far"); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3(r.key.x * 128.0 - 14, r.lo - 2, r.key.y * 128.0 - 14), Vector3(156, r.hi - r.lo + 6, 156)); add_child(mi); N.append(mi)
	tcells[r.key] = {n = N, fl = true, fr = -1.0, sh = null}
