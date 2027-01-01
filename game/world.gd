extends Node3D
const Bore = preload("res://game/bore.gd")
const Track = preload("res://game/track.gd")
const Kit = preload("res://game/kit.gd")
const Solid = preload("res://game/solid.gd")
const N := 1025
const HALF := 2048.0
var info: Dictionary
var scat: Dictionary
var track: Track
var hts: PackedFloat32Array
var cam_pos := Vector3.ZERO
var chunks: Array = []
var grids: Array = []
var trees := {}              # key -> {firs, leaf, near}
var tree_idx := {}
var bufs := {}
var far_mesh := {}
var flat_mesh := {}
var fir_mesh: ArrayMesh
var grass: MultiMeshInstance3D
var grass_mat: ShaderMaterial
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var hour := 8.2
var day := 1
var night := 0.0
var rain := 0.0
var quality := 1             # 0 low, 1 medium, 2 high
var spouts := {}
var rail_nodes: Array = []
var far_node: MeshInstance3D
var prop_nodes: Array = []
var signals: Array = []
var water_mi: MeshInstance3D
var tex_h: ImageTexture
var tick := 0.0
var sky_key := ""
var skies := {}
var sky_h := -9.0
var lamps: Array = []
var ring: Array = []
var tmat: Array = []
var tport: Array = []
var pending := false
var last_cam := Vector3(9e9, 0, 0)
var again := false
var az_over := 99.0
var land: Node3D             # the country beyond the home valley
var rail_mesh: Array = []
var off := 0.0               # where the home line starts on the long main line
var home_on := true
var towns: Node3D            # every town and village
var splat: Texture2D
const KINDS := {"millbrook": "farm", "pinegate": "wood", "highcrag": "coal"}

func height(x: float, z: float) -> float:
	if land and (absf(x) > 2047.95 or absf(z) > 2047.95): return land.height(x, z)
	return home(x, z)
func home(x: float, z: float) -> float:      # the home valley only; the threads that make the ground outside use it at the seam
	var u := clampf((x + HALF) / 4.0, 0.0, N - 1.001); var v := clampf((z + HALF) / 4.0, 0.0, N - 1.001); var i := int(u); var j := int(v); var f := u - i; var g := v - j
	var a := hts[j * N + i]; var b := hts[j * N + i + 1]; var c := hts[(j + 1) * N + i]; var d := hts[(j + 1) * N + i + 1]
	return a + (b - a) * f + (c - a) * g if f + g < 1.0 else d + (c - d) * (1.0 - f) + (b - d) * (1.0 - g)      # the same two triangles that are drawn

func build(progress: Callable) -> void:
	Solid.clear()
	info = JSON.parse_string(FileAccess.get_file_as_string("res://world/world.json")); scat = JSON.parse_string(FileAccess.get_file_as_string("res://world/scatter.json"))
	track = Track.new("res://world/track.bin"); var hb := FileAccess.get_file_as_bytes("res://world/height.bin"); hts = hb.to_float32_array()
	towns = load("res://game/towns.gd").new(); towns.world = self; add_child(towns); _home_towns(); tex_h = ImageTexture.create_from_image(Image.create_from_data(N, N, false, Image.FORMAT_RF, hts.to_byte_array()))
	_sky(); await progress.call("Surveying the valley", .15)
	_terrain(); await progress.call("Laying track", .3)
	_rails(); _river(); await progress.call("Planting forests", .45)
	_forest(); _grass(); await progress.call("Building stations", .7)
	_props(); await progress.call("Opening the country", .8)
	_country(); await progress.call("Raising steam", .9)
	set_time(hour, true)

func _home_towns() -> void:     # level the ground under the three home towns before anything is built on it
	for q in info.stations: towns.plan(q.id, q.name, KINDS[q.id], 2 if q.id == "millbrook" else 1, _level(at_track(q.s)), true, func(x, z): return height(x, z))
	var im: Image = load("res://world/splat.png").get_image(); im.convert(Image.FORMAT_RGB8)
	var sw := {}
	for q in towns.home_pads:          # every point takes the height of the level places near it, the nearest one counting most
		var R: float = q[2] + 11.0
		for j in range(maxi(0, int((q[1] - R + HALF) / 4.0)), mini(N - 1, int((q[1] + R + HALF) / 4.0) + 1) + 1):
			for i in range(maxi(0, int((q[0] - R + HALF) / 4.0)), mini(N - 1, int((q[0] + R + HALF) / 4.0) + 1) + 1):
				var d: float = towns.pad_d(q, i * 4.0 - HALF, j * 4.0 - HALF); if d > 10.0: continue
				var o := j * N + i; var e: Array = sw.get(o, [0.0, 0.0, 99.0]); var w := pow(d + .3, -4.0); e[0] += w; e[1] += w * q[3]; e[2] = minf(e[2], d); sw[o] = e
				if d < 1.5 and i < 1025 and j < 1025: var c := im.get_pixel(i, j); im.set_pixel(i, j, Color(0, .55 if d < .01 else maxf(c.g, .35), c.b * .3) if q.size() > 5 else Color(0, .55, .0))
	for o in sw: var e: Array = sw[o]; hts[o] = lerpf(e[1] / e[0], hts[o], smoothstep(1.0, 10.0, e[2]))
	im.generate_mipmaps(); splat = ImageTexture.create_from_image(im); home_pads = towns.home_pads.duplicate()
var home_pads: Array = []
func _clear_trees(B: PackedFloat32Array, wd := 16) -> PackedFloat32Array:     # no trees standing in houses and streets
	for k in B.size() / wd:
		var o := k * wd; var x := B[o + 3]; var z := B[o + 11]
		for q in home_pads: if absf(q[0] - x) < q[2] + 2.0 and absf(q[1] - z) < q[2] + 2.0: B[o] = 0; B[o + 2] = 0; B[o + 5] = 0; B[o + 8] = 0; B[o + 10] = 0; break
	return B
func wet(x: float, z: float) -> bool:      # too deep to wade
	if absf(x) < 2047.0 and absf(z) < 2047.0: return height(x, z) < water_at(x, z) - .7
	return land.in_river(x, z) > 2.5 or land.height(x, z) < -1.1
func water_at(x: float, z: float) -> float:
	if riv.is_empty(): riv = FileAccess.get_file_as_bytes("res://world/river.bin").to_float32_array()
	if riv_c.is_empty():
		for i in range(0, riv.size(), 12):
			var k := Vector2i(int(floorf(riv[i] / 60.0)), int(floorf(riv[i + 2] / 60.0))); if not riv_c.has(k): riv_c[k] = []
			riv_c[k].append(i)
	var b := 60.0; var y := -999.0; var cx := int(floorf(x / 60.0)); var cz := int(floorf(z / 60.0))      # only the river points in the squares around you, asked many times a frame
	for u in range(cx - 1, cx + 2): for v in range(cz - 1, cz + 2): for i in riv_c.get(Vector2i(u, v), []): var d: float = absf(riv[i] - x) + absf(riv[i + 2] - z); if d < b: b = d; y = riv[i + 1]
	return y
var riv: PackedFloat32Array
var riv_c := {}
var routes := {}
var route := "main"
func use(id: String) -> void:             # trains run on one route at a time; the world is the same
	var R: Dictionary = routes[id]; route = id; track = R.track; info.stations = R.stations; info.tunnels = R.tunnels; info.bridges = R.bridges; info.tunnel = R.tunnel; info.bridge = R.bridge
func compose(id: String, on: String, js: float, dir: int, line: String, stops: Array) -> void:     # an existing route up to a junction, then a line of its own. dir: which way trains run along the old route towards the junction
	var A: Dictionary = routes[on]; var P := PackedFloat32Array(); var p0: PackedFloat32Array = A.track.P; var j := clampi(int(js / 2.0), 0, A.track.n - 1); var cut := 0
	if dir > 0: P = p0.slice(0, j * 3)
	else:
		for i in range(A.track.n - 1, j, -1): P.append(p0[i * 3]); P.append(p0[i * 3 + 1]); P.append(p0[i * 3 + 2])
	cut = P.size() / 3; P.append_array(land.lines[line].P); var T := Track.new(""); T.set_points(P); var o := cut * 2.0; var full: float = A.track.length; var S := []; var tn := []; var br := []
	for q in A.stations: if (q.s < js if dir > 0 else q.s > js): var c: Dictionary = q.duplicate(); c.s = q.s if dir > 0 else full - q.s; c.f = q.f * dir; c.route = id; S.append(c)
	for e in [[A.tunnels, tn], [A.bridges, br]]: for w in e[0]: if (w[1] < js if dir > 0 else w[0] > js): e[1].append([w[0], w[1]] if dir > 0 else [full - w[1], full - w[0]])
	if dir < 0: S.reverse()
	for q in stops: S.append({id = q.id, name = q.name, s = float(q.s) + o, f = 1, route = id, base = towns.T[q.id].get("sbase", towns.T[q.id].base)})
	for w in land.lines[line].tunnels: tn.append([w[0] + o, w[1] + o])
	for w in land.lines[line].bridges: br.append([w[0] + o, w[1] + o])
	routes[id] = {id = id, track = T, stations = S, tunnels = tn, bridges = br, tunnel = A.tunnel if dir > 0 and A.tunnel[1] < js else ([full - A.tunnel[1], full - A.tunnel[0]] if dir < 0 and A.tunnel[0] > js else [-9e6, -9e6]), bridge = [-9e6, -9e6], off = -1e9}
func reach(id: String) -> Array:          # every station a train can go to from here without changing lines
	var out := []; var seen := {}
	for r in routes:
		for h in routes[r].stations:
			if h.id != id: continue
			for q in routes[r].stations: if not seen.has(q.id): seen[q.id] = 1; var c: Dictionary = q.duplicate(); c.s = q.s - h.s; c.route = r; out.append(c)
	return out
func built(L: Dictionary) -> void:        # a line you paid for: rails, ground, station, and trains can run
	var P := PackedFloat32Array(L.P); land.add_line(L.id, P, {stops = L.stops}); var x0 := 1e9; var x1 := -1e9; var z0 := 1e9; var z1 := -1e9
	for i in P.size() / 3: x0 = minf(x0, P[i * 3]); x1 = maxf(x1, P[i * 3]); z0 = minf(z0, P[i * 3 + 2]); z1 = maxf(z1, P[i * 3 + 2])
	for q in L.stops:
		var t: Dictionary = towns.T[q.id]; var b := _level(land.frame(L.id, float(q.s))); if (t.mid - b.origin).dot(b.basis.z) < 0.0: b = Transform3D(Basis(-b.basis.x, Vector3.UP, -b.basis.z), b.origin)
		t.sbase = b; t.sline = [L.id, float(q.s)]; t.erase("nope")
		for k in range(-7, 8): for m in 2: var w := b * Vector3(k * 9.0, 0, 6.0 + m * 9.0); land._bucket(land.pads, [w.x, w.z, 9.0, b.origin.y], w.x - 20, w.z - 20, w.x + 20, w.z + 20)
		towns.redo(q.id)
	_carve_home(P, land.lines[L.id].tunnels, land.lines[L.id].bridges); for q in land.lines[L.id].tunnels: _mouth(land.frame(L.id, q[0]), 1.0); _mouth(land.frame(L.id, q[1]), -1.0)
	bores.clear(); land.refresh(x0 - 90, z0 - 90, x1 + 90, z1 + 90); compose(L.id, L.route, L.js, int(L.dir), L.id, L.stops)
var mouths: Array = []
var mouth_n := 2
func _mouth(t: Transform3D, d: float) -> void:       # the hole where a tunnel goes into the hillside
	if absf(t.origin.x) > 2047.0 or absf(t.origin.z) > 2047.0 or mouth_n > 11: return
	mouths[mouth_n] = Vector4(t.origin.x, t.origin.y, t.origin.z, atan2(t.basis.x.z * d, t.basis.x.x * d)); mouth_n += 1; for q in tport: q.set_shader_parameter("portal", mouths)
	for c in chunks: if absf(t.origin.x - c.position.x) < 160 and absf(t.origin.z - c.position.z) < 160: c.set_meta("portal", 1); c.material_override = tport[maxi(0, grids.find(c.mesh))]
func _carve_home(P: PackedFloat32Array, tn := [], br := []) -> void:     # the home valley is one fixed piece of ground, so cut the new line into it directly
	var any := false; var n0 := home_pads.size()
	for i in range(0, P.size() / 3, 4):
		var x := P[i * 3]; var z := P[i * 3 + 2]; if absf(x) > 2046.0 or absf(z) > 2046.0: continue
		if (tn + br).any(func(t): return i * 2.0 > t[0] + 1.0 and i * 2.0 < t[1] - 1.0): continue
		any = true; var y := P[i * 3 + 1] - .55; home_pads.append([x, z, 6.0 + absf(height(x, z) - y) * 1.5, y])
	if any or tn.size() > 0: land.dig(P, tn, br, hts, N)
	if not any: return
	tex_h.update(Image.create_from_data(N, N, false, Image.FORMAT_RF, hts.to_byte_array()))
	var all := home_pads; home_pads = all.slice(n0)
	for k in trees:
		var kx: float = (k % 64) * 128.0 - HALF + 64.0; var kz: float = (k / 64) * 128.0 - HALF + 64.0
		if not home_pads.any(func(q): return absf(q[0] - kx) < 82.0 and absf(q[1] - kz) < 82.0): continue
		for q in trees[k].nodes: for mm in [q.get_meta("near", null), q.get_meta("far", null)]: if mm: mm.buffer = _clear_trees(mm.buffer)
		var sk := Vector2i(k % 64 - 16, k / 64 - 16); if Solid.raw.has(sk): for f in Solid.raw[sk].keys(): Solid.plant(sk, f, _clear_trees(Solid.raw[sk][f]) if f != "rock" else Solid.raw[sk][f])
	home_pads = all
func _country() -> void:
	far_node.queue_free(); far_node = null; land = load("res://game/land.gd").new(); add_child(land); land.setup(self); var rd := func(n): return FileAccess.get_file_as_bytes("res://world/line_%s.bin" % n).to_float32_array()
	var S: PackedFloat32Array = rd.call("south"); var NN: PackedFloat32Array = rd.call("north"); var E: PackedFloat32Array = rd.call("east"); NN = NN.slice(0, 18255 * 3); var J: Dictionary = land.info.lines
	land.add_line("south", S, {stops = J.south}); land.add_line("north", NN, {stops = J.north}); land.add_line("east", E, {stops = J.east})
	var hp: int = towns.home_pads.size(); var seen := {}; var KD := {}; var NMS := {}
	for q in land.info.places: KD[q.id] = q.kind; NMS[q.id] = q
	for id in ["south", "north", "east"]: for q in J[id]: seen[q.id] = 1; towns.plan(q.id, q.name, KD[q.id], 3 if q.id == "port" else (2 if q.id in ["cen", "ship", "red"] else 1), _level(land.frame(id, float(q.s))), true, land.ground)
	for q in land.info.places: if not seen.has(q.id) and not KINDS.has(q.id): towns.plan(q.id, q.name, q.kind, 0 if hash(q.id) % 3 else 1, Transform3D(Basis(Vector3.UP, float(hash(q.id) % 628) * .01), Vector3(q.x, land.ground(q.x, q.z), q.z)), false, land.ground)
	for f in towns.flats: var m: Vector3 = towns.T[f.id].base * Vector3((f.x0 + f.x1) * .5, 0, (f.z0 + f.z1) * .5); var R: float = Vector2(f.x1 - f.x0, f.z1 - f.z0).length() * .5 + 72.0; land._bucket(land.flats, f, m.x - R, m.z - R, m.x + R, m.z + R)
	for q in towns.home_pads.slice(hp): land._bucket(land.pads, q, q[0] - q[2] - 10, q[1] - q[2] - 10, q[0] + q[2] + 10, q[1] + q[2] + 10)
	works = load("res://game/works.gd").new(); works.world = self; add_child(works)
	# one long main line: the sea, the home valley, the mountains
	off = (S.size() / 3) * 2.0; var P := S.duplicate(); P.append_array(track.P); P.append_array(NN); var home_len: float = track.length + 2.0; track.set_points(P)
	info.tunnel = [info.tunnel[0] + off, info.tunnel[1] + off]; info.bridge = [info.bridge[0] + off, info.bridge[1] + off]; info.home = info.stations; var st := []
	for q in info.stations: q.s += off; q.home = true
	for q in signals: q.s += off
	for q in J.south: st.append({id = q.id, name = q.name, s = float(q.s)})
	st.append_array(info.stations)
	for q in J.north: st.append({id = q.id, name = q.name, s = float(q.s) + off + home_len})
	var W := []
	for id in ["south", "north"]: for k in ["tunnels", "bridges"]: for t in land.lines[id][k]: var o := 0.0 if id == "south" else off + home_len; W.append([k, t[0] + o, t[1] + o])
	var KO := {}; for q in land.info.places: KO[q.id] = q.kind
	_place("buffer", at_track(6.0, Vector3.ZERO)); _place("buffer", at_track(track.length - 6.0, Vector3.ZERO, true))
	for q in st: q.base = towns.T[q.id].base; q.f = 1; q.route = "main"
	var tn := [info.tunnel]; var br := [info.bridge]; for w in W: (tn if w[0] == "tunnels" else br).append([w[1], w[2]])
	routes = {"main": {id = "main", track = track, stations = st, tunnels = tn, bridges = br, tunnel = info.tunnel, bridge = info.bridge, off = off}}
	for w in W:      # the long lines run into the valley through tunnels: dig their way out into the open, and cut the holes
		if w[0] != "tunnels": continue
		for e in [[w[1], -1.0], [w[2], 1.0]]:
			var o: Vector3 = at_track(e[0]).origin; if absf(o.x) > 2040.0 or absf(o.z) > 2040.0: continue
			var k := 0.0; while k < 900.0: var f := at_track(e[0] + e[1] * k).origin; k += 10.0; if k > 60.0 and height(f.x, f.z) < f.y + .2: break
			var s0: float = (e[0] - 160.0 if e[1] > 0 else e[0] - k); var Q := PackedFloat32Array(); var m := int((160.0 + k) / 2.0); for q in m + 1: var f := at_track(s0 + q * 2.0).origin; Q.append_array([f.x, f.y, f.z])
			_carve_home(Q, [[0.0, 160.0] if e[1] > 0 else [k, k + 160.0]]); _mouth(at_track(e[0]), 1.0 if e[1] < 0 else -1.0)
	# the desert line leaves the main line south of Orchard End, so its trains start from Millbrook
	compose("east", "main", 7664.0, -1, "east", J.east); use("main")
	load("res://game/state.gd").kind_of = KO

func _sky() -> void:
	env = Environment.new(); var sky := Sky.new(); sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader"); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.tonemap_white = 5.0; env.glow_enabled = false; env.glow_intensity = .35; env.glow_strength = .9; env.glow_bloom = .02; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_density = .00042; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = .55; env.fog_sun_scatter = .22; env.fog_height = 48.0; env.fog_height_density = .012
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_max_distance = 120.0; sun.directional_shadow_split_1 = .14; sun.shadow_bias = .06; sun.shadow_opacity = .84; sun.shadow_normal_bias = 1.6; sun.directional_shadow_fade_start = .8; sun.light_angular_distance = 0.0; add_child(sun)

func _grid(cells: int, cell: float) -> ArrayMesh:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var n := cells + 1; var o := cells * cell * .5
	for j in n: for i in n: v.append(Vector3(i * cell - o, 0, j * cell - o))
	for j in cells: for i in cells:
		var a := j * n + i; ix.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var rim := []
	for i in cells: rim.append([i, i + 1])
	for j in cells: rim.append([j * n + cells, (j + 1) * n + cells])
	for i in cells: rim.append([cells * n + cells - i, cells * n + cells - i - 1])
	for j in cells: rim.append([(cells - j) * n, (cells - j - 1) * n])
	for e in rim:
		var b := v.size(); var p: Vector3 = v[e[0]]; var q: Vector3 = v[e[1]]; v.append_array([p, q, p - Vector3(0, 14, 0), q - Vector3(0, 14, 0)]); ix.append_array([b, b + 2, b + 1, b + 1, b + 2, b + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

func _terrain() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/terrain.gdshader"); m.set_shader_parameter("hmap", tex_h); m.set_shader_parameter("nmap", load("res://world/normal.png")); m.set_shader_parameter("splat", splat); m.set_shader_parameter("tex", load("res://tex/terrain_arr.jpg")); m.set_shader_parameter("ngrass", load("res://tex/n_grass.png")); m.set_shader_parameter("nrock", load("res://tex/n_rock.png"))
	var a := track.frame(info.tunnel[0]); var b := track.frame(info.tunnel[1]); mouths = [Vector4(a.origin.x, a.origin.y, a.origin.z, atan2(a.basis.x.z, a.basis.x.x)), Vector4(b.origin.x, b.origin.y, b.origin.z, atan2(-b.basis.x.z, -b.basis.x.x))]; for q in 10: mouths.append(Vector4(1e7, 1e7, 1e7, 0))
	m.set_shader_parameter("portal", mouths)
	for c in [[64, 4.0], [32, 8.0], [16, 16.0], [8, 32.0]]: grids.append(_grid(c[0], c[1]))
	for i in 4: var tm: ShaderMaterial = m.duplicate(); tm.set_shader_parameter("cell", [4.0, 8.0, 16.0, 32.0][i]); tmat.append(tm); var tp: ShaderMaterial = tm.duplicate(); tp.shader = load("res://shaders/terrain_portal.gdshader"); tport.append(tp)
	for j in 16: for i in 16:
		var mi := MeshInstance3D.new(); mi.mesh = grids[3]; mi.material_override = tmat[3]; mi.position = Vector3(i * 256 - HALF + 128, 0, j * 256 - HALF + 128)
		var lo := 1e9; var hi := -1e9
		for q in range(0, 65, 2): for p in range(0, 65, 2):
			var h := hts[mini(j * 64 + q, 1024) * N + mini(i * 64 + p, 1024)]; lo = minf(lo, h); hi = maxf(hi, h)
		mi.custom_aabb = AABB(Vector3(-128, lo - 16, -128), Vector3(256, hi - lo + 24, 256)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(mi); chunks.append(mi)
		for q in [a.origin, b.origin]: if absf(q.x - mi.position.x) < 160 and absf(q.z - mi.position.z) < 160: mi.set_meta("portal", 1); mi.material_override = tport[3]
	# distant hills beyond the playable map
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ns := FastNoiseLite.new(); ns.seed = 4; ns.frequency = .00042; ns.fractal_type = FastNoiseLite.FRACTAL_RIDGED; ns.fractal_octaves = 7; ns.fractal_gain = .47
	var rings := 44; var seg := 420
	for r in rings + 1:
		for k in seg + 1:
			var an := TAU * k / seg; var c2 := cos(an); var s2 := sin(an); var sq := 1.0 / maxf(absf(c2), absf(s2)); var rad: float = lerpf(HALF * sq * .998, 9000.0, pow(float(r) / rings, 1.5)); var x := c2 * rad; var z := s2 * rad; var edge := height(clampf(x, -HALF, HALF - 1), clampf(z, -HALF, HALF - 1)); var t := clampf((rad - HALF * sq) / 1400.0, 0, 1)
			var nn := maxf(0.0, ns.get_noise_2d(x, z) * .5 + .5); var hh := lerpf(edge, 40.0 + nn * nn * lerpf(330.0, 900.0, clampf(-z / 6000.0 + .4, 0, 1)), t); if r == 0: hh = edge - 3.0
			var fcol := Color(.13, .17, .09).lerp(Color(.27, .27, .27), clampf((hh - 330.0) / 160.0, 0, 1)).lerp(Color(.8, .84, .9), clampf((hh - 470.0) / 60.0, 0, 1)); st.set_color(fcol); st.add_vertex(Vector3(x, hh, z))
	for r in rings: for k in seg:
		var a0 := r * (seg + 1) + k; for q in [a0, a0 + seg + 1, a0 + 1, a0 + 1, a0 + seg + 1, a0 + seg + 2]: st.add_index(q)
	st.generate_normals(); var far := MeshInstance3D.new(); far.mesh = st.commit(); var fm := ShaderMaterial.new(); fm.shader = load("res://shaders/far.gdshader"); fm.set_shader_parameter("tex", load("res://tex/terrain_arr.jpg")); fm.set_shader_parameter("nrock", load("res://tex/n_rock.png")); far.material_override = fm; far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(far); far_node = far

func _box(st: SurfaceTool, c: Vector3, d: Vector3, col: Color, u := 1.0, ends := true) -> void:
	var h := d * .5
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		if not ends and absf(f[0].x) > .5: continue
		var n: Vector3 = f[0]; var a: Vector3 = f[1] * h; var b: Vector3 = f[2] * h; var o := c + n * h
		var p := [o - a - b, o + a - b, o + a + b, o - a + b]
		for q in [0, 2, 1, 0, 3, 2]: st.set_normal(n); st.set_color(col); st.set_uv(Vector2(p[q].x + p[q].y, p[q].z + p[q].y) * u); st.set_uv2(Vector2(0 if ends else 1, 0)); st.add_vertex(p[q])

func _rails() -> void:
	# one 2.4 m panel of real track, repeated along the line
	var near := ArrayMesh.new(); var fr := ArrayMesh.new()
	for L in 2:
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sd in [-1.0, 1.0]:
			var z: float = sd * .755
			_box(st, Vector3(0, -.02, z), Vector3(2.402, .04, .07), Color(.62, .6, .58), 1.0, false)
			if L == 0: _box(st, Vector3(0, -.085, z), Vector3(2.402, .10, .02), Color(.10, .06, .04), 1.0, false); _box(st, Vector3(0, -.148, z), Vector3(2.402, .025, .13), Color(.10, .06, .04), 1.0, false)
			else: _box(st, Vector3(0, -.10, z), Vector3(2.402, .12, .05), Color(.10, .06, .04), 1.0, false)
		var k := 4
		for i in k:
			var x := -1.2 + 2.4 * (i + .5) / k; var wob := sin(i * 12.9) * .02; var c := .125 + .03 * sin(i * 7.1)
			if L == 0: _box(st, Vector3(x + wob, -.225, sin(i * 4.) * .03), Vector3(.23, .14, 2.55), Color(c * 1.05, c * .86, c * .68))
			elif i % 1 == 0:
				for q in [Vector3(x - .115, -.157, -1.27), Vector3(x + .115, -.157, -1.27), Vector3(x + .115, -.157, 1.27), Vector3(x - .115, -.157, -1.27), Vector3(x + .115, -.157, 1.27), Vector3(x - .115, -.157, 1.27)]: st.set_normal(Vector3.UP); st.set_color(Color(c, c * .84, c * .68)); st.set_uv(Vector2.ZERO); st.set_uv2(Vector2.ZERO); st.add_vertex(q)
		(near if L == 0 else fr).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		var b := SurfaceTool.new(); b.begin(Mesh.PRIMITIVE_TRIANGLES); var pr := [Vector2(-2.9, -.95), Vector2(-1.7, -.235), Vector2(-.78, -.215), Vector2(.78, -.215), Vector2(1.7, -.235), Vector2(2.9, -.95)]
		for i in 5:
			var p: Vector2 = pr[i]; var q: Vector2 = pr[i + 1]; var nn := Vector3(0, q.x - p.x, p.y - q.y).normalized()
			for w in [[-1.21, p], [1.21, p], [1.21, q], [-1.21, p], [1.21, q], [-1.21, q]]: b.set_normal(nn); b.set_uv(Vector2(w[0], w[1].x)); b.add_vertex(Vector3(w[0], w[1].y, w[1].x))
		(near if L == 0 else fr).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b.commit_to_arrays())
	var rm := ShaderMaterial.new(); rm.shader = load("res://shaders/rail.gdshader"); rm.set_shader_parameter("tex", load("res://tex/mat_arr.jpg"))
	var bm := ShaderMaterial.new(); var sh := Shader.new(); sh.code = "shader_type spatial; uniform sampler2D t : source_color, filter_linear_mipmap_anisotropic, repeat_enable; global uniform float g_snow; global uniform float g_wet; varying vec3 w; void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; } void fragment(){ vec3 c = texture(t, w.xz * 0.42).rgb; vec3 d = texture(t, w.zx * 0.11).rgb; float m = abs(UV.y); c = c * (0.55 + d * 1.1) * mix(vec3(0.72, 0.62, 0.52), vec3(1.0), smoothstep(0.3, 1.3, abs(m - 0.75))); c = mix(c, vec3(0.58, 0.63, 0.71), g_snow * smoothstep(0.9, 1.6, m) * 0.9); ALBEDO = c * mix(0.9, 0.55, g_wet); ROUGHNESS = mix(0.95, 0.5, g_wet); }"; bm.shader = sh; bm.set_shader_parameter("t", load("res://tex/t_gravel.jpg"))
	for m in [near, fr]: m.surface_set_material(0, rm); m.surface_set_material(1, bm)
	rail_mesh = [near, fr]
	for f in ["panels", "sidings"]:
		var d := FileAccess.get_file_as_bytes("res://world/%s.bin" % f).to_float32_array(); var n := d.size() / 12; var per := 25; var i := 0
		while i < n:
			var c := mini(per, n - i); var sub := d.slice(i * 12, (i + c) * 12)
			for L in 2:
				var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = near if L == 0 else fr; mm.instance_count = c; mm.buffer = sub; var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if L == 0: mi.visibility_range_end = 190.0
				else: mi.visibility_range_begin = 190.0; mi.visibility_range_end = 1300.0
				add_child(mi); rail_nodes.append(mi)
			i += c

func _river() -> void:
	var d := FileAccess.get_file_as_bytes("res://world/river.bin").to_float32_array(); var n := d.size() / 3; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var l := 0.0; var pp := Vector3.ZERO
	for i in n:
		var p := Vector3(d[i * 3], d[i * 3 + 1] - .6, d[i * 3 + 2]); var a := mini(i + 1, n - 1); var b := maxi(i - 1, 0); var t := Vector3(d[a * 3] - d[b * 3], 0, d[a * 3 + 2] - d[b * 3 + 2]).normalized(); var s := t.cross(Vector3.UP); if i > 0: l += p.distance_to(pp)
		pp = p
		for q in [-1.0, 1.0]: st.set_normal(Vector3.UP); st.set_uv(Vector2(q * .5 + .5, l / 4.0)); st.add_vertex(p + s * q * 17.0)
	for i in n - 1: for q in [0, 2, 1, 1, 2, 3]: st.add_index(i * 2 + q)
	water_mi = MeshInstance3D.new(); water_mi.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/water.gdshader"); m.set_shader_parameter("n", load("res://tex/n_rock.png")); water_mi.material_override = m; water_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water_mi)

func _cards(planes: int) -> ArrayMesh:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	for p in planes:
		var a := PI * p / planes; var x := Vector3(cos(a), 0, sin(a)); var b := v.size()
		for r in 2: for c in 2: v.append(x * (c - .5) + Vector3(0, r, 0)); nn.append(Vector3(-sin(a), 0, cos(a))); uv.append(Vector2(c, 1 - r)); uv2.append(Vector2(p % 2, a))
		ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

# tree cards cut to the outline of the tree (the shader knows each outline): UV.x = side, UV.y = height, UV2.x = image, UV2.y = angle, NORMAL.x = outline row
func _tree_cards(planes: int, bands: int, first: int) -> ArrayMesh:
	var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var uv2 := PackedVector2Array(); var ix := PackedInt32Array()
	for p in planes:
		var a := PI * p / planes; var b := v.size()
		for r in bands + 1: for c in 2: v.append(Vector3((c - .5) * .9, 1.0 - float(r) / bands, (c - .5) * .4)); nn.append(Vector3(0, 1, 0)); uv.append(Vector2(c, float(r) / bands)); uv2.append(Vector2((p % 2) * 32 + first + r, a))
		for r in bands: var q := b + r * 2; ix.append_array([q, q + 1, q + 2, q + 1, q + 3, q + 2])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = nn; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_TEX_UV2] = uv2; arr[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return m

func _forest() -> void:
	var exts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://world/tree_ext.json"))
	for f in ["firs", "leaf"]:
		bufs[f] = FileAccess.get_file_as_bytes("res://world/%s.bin" % f).to_float32_array(); bufs[f + "_n"] = FileAccess.get_file_as_bytes("res://world/%s_n.bin" % f).to_float32_array(); var m := _tree_cards(3, 7, 0); var mt := ShaderMaterial.new(); mt.shader = load("res://shaders/tree.gdshader"); mt.set_shader_parameter("atlas", load("res://tex/trees.png")); mt.set_shader_parameter("cell", Vector2(.125, .5) if f == "firs" else Vector2(.25, .5)); mt.set_shader_parameter("row", 0.0 if f == "firs" else .5); mt.set_shader_parameter("leaf", 0.0 if f == "firs" else 1.0); var ea := PackedVector2Array(); for q in range(0, exts[f].size(), 2): ea.append(Vector2(exts[f][q], exts[f][q + 1])); mt.set_shader_parameter("ext", ea); m.surface_set_material(0, mt); far_mesh[f] = m; var m1 := _tree_cards(1, 3, 8); m1.surface_set_material(0, mt); flat_mesh[f] = m1
		for e in scat[f]:
			var key := int(e[0]); if not tree_idx.has(key): tree_idx[key] = {}
			tree_idx[key][f] = e
	for key in tree_idx:
		var nodes := []
		for f in tree_idx[key]: var n := _tree_chunk(key, f); n.visible = false; nodes.append(n)
		trees[key] = {nodes = nodes, vis = false, keys = tree_idx[key].keys()}
	bufs.clear()
	# rocks
	var rb := _clear_trees(FileAccess.get_file_as_bytes("res://world/rocks.bin").to_float32_array(), 12); var rk := Kit.mesh_of("rock")
	var rbk := {}
	for o in range(0, rb.size(), 12):
		var kk := Vector2i(int(floorf(rb[o + 3] / 128.0)), int(floorf(rb[o + 11] / 128.0))); var pa: PackedFloat32Array = rbk.get(kk, PackedFloat32Array()); pa.append_array(rb.slice(o, o + 12)); rbk[kk] = pa
	for kk in rbk: Solid.plant(kk, "rock", rbk[kk])
	for e in scat.rocks:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = rk; mm.instance_count = int(e[2]); mm.buffer = rb.slice(int(e[1]) * 12, int(e[1] + e[2]) * 12); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.visibility_range_end = 420.0; add_child(mi)

func _tree_chunk(key: int, f: String) -> MultiMeshInstance3D:
	var e: Array = tree_idx[key][f]; var kx := (key % 64) * 128.0 - HALF + 64.0; var kz := (key / 64) * 128.0 - HALF + 64.0; var cl: bool = home_pads.any(func(q): return absf(q[0] - kx) < 90.0 and absf(q[1] - kz) < 90.0); var ba: PackedFloat32Array = bufs[f].slice(int(e[1]) * 16, int(e[1] + e[2]) * 16); var bn: PackedFloat32Array = bufs[f + "_n"].slice(int(e[1]) * 16, int(e[1] + e[2]) * 16); if cl: ba = _clear_trees(ba); bn = _clear_trees(bn)
	Solid.plant(Vector2i(key % 64 - 16, key / 64 - 16), f, bn)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = far_mesh[f]; mm.instance_count = int(e[2]); mm.buffer = ba
	var mn := MultiMesh.new(); mn.transform_format = MultiMesh.TRANSFORM_3D; mn.use_custom_data = true; mn.mesh = far_mesh[f]; mn.instance_count = int(e[2]); mn.buffer = bn; mm.mesh = flat_mesh[f]
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mn; mi.set_meta("near", mn); mi.set_meta("far", mm); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.custom_aabb = AABB(Vector3((key % 64) * 128 - HALF - 14, e[3] - 2, (key / 64) * 128 - HALF - 14), Vector3(156, e[4] - e[3] + 6, 156)); add_child(mi); return mi

func _grass() -> void:
	grass_mat = ShaderMaterial.new(); grass_mat.shader = load("res://shaders/grass.gdshader"); grass_mat.set_shader_parameter("card", load("res://tex/grass.png")); grass_mat.set_shader_parameter("hmap", tex_h); grass_mat.set_shader_parameter("tex", load("res://tex/terrain_arr.jpg")); grass_mat.set_shader_parameter("splat", splat)
	grass = MultiMeshInstance3D.new(); grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; grass.custom_aabb = AABB(Vector3(-60, -400, -60), Vector3(120, 1100, 120)); add_child(grass); _grass_q()

func _grass_q() -> void:
	var sp: float = [1.0, .66, .52][quality]; var ex: float = [28.0, 40.0, 50.0][quality]; var k := int(ex / sp); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = _cards(2); mm.mesh.surface_set_material(0, grass_mat); mm.instance_count = (2 * k + 1) * (2 * k + 1); var i := 0
	var cells := []; for a in range(-k, k + 1): for b in range(-k, k + 1): cells.append(Vector2i(a, b))
	cells.sort_custom(func(p, q): return p.length_squared() < q.length_squared())
	for c in cells: mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c.x * sp, 0, c.y * sp))); i += 1
	grass.multimesh = mm; grass_mat.set_shader_parameter("spacing", sp); grass_mat.set_shader_parameter("extent", ex); grass.set_meta("sp", sp)

func at_track(s: float, off := Vector3.ZERO, flip := false) -> Transform3D:
	var t := track.frame(s, -1 if flip else 1, 2.0); t.origin += t.basis * off; return t

func _place(name: String, t: Transform3D, wear := .3, livery := Color(.05, .14, .10)) -> Node3D:
	var m := Kit.model(name); m.transform = t; add_child(m)
	for g in m.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 1600.0 if name in ["bridge", "mine", "station", "sawmill"] else 1100.0
	Kit.light(m, name, 1600.0 if name in ["mine", "station"] else 1100.0); prop_nodes.append(m); Kit.paint(m, livery, Color(.34, .06, .03), wear); return m

func _level(t: Transform3D) -> Transform3D:
	var x := Vector3(t.basis.x.x, 0, t.basis.x.z).normalized(); return Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), t.origin)

func _lit(n: Node3D) -> void: Kit.param(n, "lit", 1.0)

func _props() -> void:
	# station platform sits on the right-hand side going up the line (+Z local); sidings are on the other side
	for q in info.stations:
		var t := _level(at_track(q.s)); var m := _place("station", t); _lit(m); var ins: MeshInstance3D = m.find_child("inside", true, false); ins.set_instance_shader_parameter("room", 1.0); ins.set_instance_shader_parameter("amb", .22); ins.visibility_range_end = 38.0; ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; Kit.sign_text(m, String(q.name).to_upper())
		var w := _place("watertower", _level(at_track(q.s + 92.0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)); spouts[q.id] = w.find_child("spout", true, false)
		_place("coalstage", _level(at_track(q.s - 82.0)) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)); Solid.add("yard", w.transform, -2.4, -6.9, 2.4, -1.9, -1, 9); Solid.add("yard", prop_nodes[-1].transform, -3.7, -7.6, 8.2, -2.1, -1, 9)
		for sd in [-1, 1]:
			var g := _place("signal", _level(at_track(q.s + sd * 150.0, Vector3(0, 0, 2.9 * sd), sd < 0))); signals.append({node = g.find_child("arm", true, false), s = q.s + sd * 150.0, sd = sd, red = false})
	var cars := {"millbrook": ["boxcar", "boxcar", "coach", "flat"], "pinegate": ["flat", "flat", "boxcar", "flat"], "highcrag": ["hopper", "hopper", "hopper", "boxcar"]}
	for i in info.sidings.size():
		if i % 2 == 0: continue        # the first track is a passing loop, kept clear; the second has a few wagons at its far end
		var sd: Dictionary = info.sidings[i]; var pts: Array = sd.pts; var list: Array = cars[sd.st]; var j := 23
		for k in 2:
			var a: Array = pts[mini(j, pts.size() - 2)]; var b: Array = pts[mini(j + 1, pts.size() - 1)]; var o := Vector3(a[0], a[1], a[2]); var x := (Vector3(b[0], b[1], b[2]) - o).normalized(); var kind: String = list[(k + i) % list.size()]
			var c := _place(kind, Transform3D(Basis(x, x.cross(Vector3.UP).normalized().cross(x), x.cross(Vector3.UP).normalized()), o), .55, Color(.10, .05, .04)); if kind == "boxcar": Kit.sign_text(c, "F.B. & CO", Color(.92, .9, .84), Color(.26, .045, .03))
			var ld := c.find_child("load", true, false); if ld and (k + i) % 3 == 1: ld.visible = false
			for n in c.find_children("*", "GeometryInstance3D", true, false): n.visibility_range_end = 700.0
			Solid.add("yard", c.transform, -6.2, -1.45, 6.2, 1.45, -.5, 4.0)
			j += 2 if kind != "coach" else 3
	_tunnel()
	var bo: Array = JSON.parse_string(FileAccess.get_file_as_string("res://world/bridge.json")); _place("bridge", Transform3D(Basis(), Vector3(bo[0], bo[1], bo[2])), .2)
	# telegraph line and fences
	for f in [["pole", 48.0, 6.2, 420.0], ["fence", 4.0, 12.5, 150.0]]:
		var mesh := Kit.mesh_of(f[0]); var xs: Array = []; var s: float = 30.0
		while s < track.length - 30.0:
			var skip: bool = (s > info.tunnel[0] - 12 and s < info.tunnel[1] + 12) or (s > info.bridge[0] - 14 and s < info.bridge[1] + 14)
			for q in info.stations: if absf(s - q.s) < 175.0: skip = true
			if f[0] == "fence" and (s > info.stations[1].s - 200 or fmod(s, 700.0) > 430.0): skip = true
			if not skip:
				var t := _level(at_track(s, Vector3(0, 0, f[2]))); t.origin.y = height(t.origin.x, t.origin.z); xs.append(t)
			if skip or xs.size() >= 40 or s + f[1] >= track.length - 30.0:
				if xs.size() > 0:
					var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = xs.size(); for i in xs.size(): mm.set_instance_transform(i, xs[i])
					var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; add_child(mi); if f[0] == "fence": mi.visibility_range_end = 260.0
					else: _wires(xs)
				xs = []
			s += f[1]

func _wires(xs: Array) -> void:
	# thin ribbons the shader keeps about two pixels wide, so they never break into dots
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var any := false
	for i in xs.size() - 1:
		for z in [-1.0, -.6, .6, 1.0]:
			var a: Vector3 = xs[i] * Vector3(0, 7.08, z); var b: Vector3 = xs[i + 1] * Vector3(0, 7.08, z)
			if a.distance_to(b) > 60.0: continue
			var P := []; for k in 9: var u := k / 8.0; P.append(a.lerp(b, u) - Vector3(0, 4.0 * u * (1.0 - u) * .9, 0))
			for k in 8:
				var q: Array = [[P[k], P[k + 1] - P[k], -1.0], [P[k], P[k + 1] - P[k], 1.0], [P[k + 1], P[k + 1] - P[k], 1.0], [P[k + 1], P[k + 1] - P[k], -1.0]]
				for w in [0, 1, 2, 0, 2, 3]: st.set_normal(q[w][1].normalized()); st.set_uv(Vector2(q[w][2], 0)); st.add_vertex(q[w][0]); any = true
	if not any: return
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/wire.gdshader"); mi.material_override = m; mi.visibility_range_end = 330.0; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)

var works: Node3D
func _tunnel() -> void:
	for m in Bore.build(func(s): return track.frame(s, 1, 1.0), info.tunnel[0] + 1.0, info.tunnel[1] - 1.0, info.tunnel, "MILLBROOK TUNNEL  1874"): add_child(m)

func in_tunnel(s: float) -> float:
	var r := clampf(minf(s - info.tunnel[0], info.tunnel[1] - s) / 14.0, 0.0, 1.0)
	for t in info.get("tunnels", []): r = maxf(r, clampf(minf(s - t[0], t[1] - s) / 14.0, 0.0, 1.0))
	return r

func season() -> int: return int((day - 1) / 6) % 4       # spring, summer, autumn, winter
func set_time(h: float, force := false) -> void:
	hour = fposmod(h, 24.0)
	if has_meta("freeze") and get_meta("freeze"): return
	# keyframes: hour, sky a, sky b(next), sun elevation, sun colour, energy, sky energy, night
	var K := [[0.0, "dusk", 40.0, Color(.55, .65, 1.0), .75, .10, 1.0], [4.6, "dusk", 35.0, Color(.55, .65, 1.0), .70, .12, .96], [5.6, "gold", 6.0, Color(1.0, .55, .32), .5, .55, .25], [6.6, "over", 12.0, Color(1.0, .78, .55), 1.9, 1.0, 0.0], [9.0, "day", 36.0, Color(1.0, .94, .84), 2.7, 1.15, 0.0], [13.0, "day", 52.0, Color(1.0, .97, .92), 2.9, 1.2, 0.0], [16.0, "over", 28.0, Color(1.0, .88, .70), 2.6, 1.1, 0.0], [18.2, "over", 11.0, Color(1.0, .70, .42), 2.2, 1.0, 0.0], [19.3, "gold", 4.5, Color(1.0, .48, .24), 1.3, .85, .05], [20.3, "dusk", 6.0, Color(.8, .5, .5), .35, .45, .35], [21.3, "dusk", 30.0, Color(.55, .65, 1.0), .70, .14, .95], [24.0, "dusk", 40.0, Color(.55, .65, 1.0), .75, .10, 1.0]]
	var i := 0; while i < K.size() - 2 and hour >= K[i + 1][0]: i += 1
	var a: Array = K[i]; var b: Array = K[i + 1]; var f: float = clampf((hour - a[0]) / (b[0] - a[0]), 0, 1); f = f * f * (3 - 2 * f)
	var key: String = a[1] + b[1]
	if skies.is_empty(): for q in ["day", "over", "gold", "dusk"]: skies[q] = load("res://tex/sky_%s.webp" % q)
	if key != sky_key: sky_key = key; sky_mat.set_shader_parameter("a", skies[a[1]]); sky_mat.set_shader_parameter("b", skies[b[1]])
	var el: float = deg_to_rad(lerpf(a[2], b[2], f)); var az := .62 + sin((hour - 12.0) / 24.0 * TAU) * .8; if az_over < 90.0: az = az_over
	var sc: Color = a[3].lerp(b[3], f); var se: float = lerpf(a[4], b[4], f) * (1.0 - rain * .8); night = lerpf(a[6], b[6], f)
	var to_sun := Vector3(cos(el) * cos(az), sin(el), cos(el) * sin(az)); sun.look_at_from_position(Vector3.ZERO, -to_sun, Vector3.UP); sun.light_color = sc; sun.light_energy = se * .62
	# the visible sky changes smoothly every frame; only its reflection on metal is refreshed now and then
	RenderingServer.global_shader_parameter_set("g_sky", Vector4(f, lerpf(a[5], b[5], f) * (1.0 - rain * .35), night, az / TAU)); RenderingServer.global_shader_parameter_set("g_over", rain)
	if force or absf(hour - sky_h) > .08: sky_h = hour; sky_mat.set_shader_parameter("stamp", hour)
	var fc := {"day": Color(.50, .57, .68), "over": Color(.62, .60, .60), "gold": Color(.78, .55, .40), "dusk": Color(.42, .36, .42)}; var c: Color = fc[a[1]].lerp(fc[b[1]], f); c = c.lerp(Color(.55, .58, .62), rain).lerp(Color(.035, .05, .085), night); env.fog_light_color = c; env.fog_light_energy = lerpf(lerpf(a[5], b[5], f), 1.0, smoothstep(.15, .95, night)); fogd = lerpf(.00040, .0016, rain); env.tonemap_exposure = lerpf(1.0, 1.25, night)
	RenderingServer.global_shader_parameter_set("g_night", clampf(night * 1.15, 0, 1)); RenderingServer.global_shader_parameter_set("g_wet", rain); var su := sc * (se * .62); var am := c.lerp(Color(.42, .52, .68), .35 * (1.0 - night)) * lerpf(.62, 2.0, pow(night, .7)) * env.fog_light_energy; RenderingServer.global_shader_parameter_set("g_sun", su); RenderingServer.global_shader_parameter_set("g_amb", am); var gl := am * lerpf(1.62, 2.7, pow(night, .6)); gl.a = 1.0; env.ambient_light_color = gl; env.ambient_light_energy = 1.0; RenderingServer.global_shader_parameter_set("g_sund", to_sun)
	var dl := lerpf(1.0, .05, night) * lerpf(.45, 1.0, clampf(se / 2.4, 0, 1)); RenderingServer.global_shader_parameter_set("g_room", Vector4(.66 * dl + .60 * (1.0 - dl), .60 * dl + .39 * (1.0 - dl), .50 * dl + .20 * (1.0 - dl), 1.0))
	var se2 := season(); RenderingServer.global_shader_parameter_set("g_autumn", 1.0 if se2 == 2 else 0.0); RenderingServer.global_shader_parameter_set("g_snow", .85 if se2 == 3 else 0.0)

func set_quality(q: int) -> void:
	quality = q; sun.directional_shadow_max_distance = [45.0, 68.0, 150.0][q]; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; env.glow_enabled = q > 1; grass.visible = q > 0; _grass_q(); tick = 0.0
	again = true; last_cam = Vector3(9e9, 0, 0)

# ---------- inside a tunnel: which one is near, how deep the eye is in it, and its lamps
var cave := 0.0; var bores: Array = []; var bore: Dictionary = {}; var bore_t := 0.0; var fogd := .0004; var bulbs: Array = []; var blaze := 0.0
func _bores() -> void:
	bores.clear(); var add := func(fr: Callable, t: Array):
		var P := PackedVector3Array(); var n := maxi(2, int((t[1] - t[0]) / 6.0)); for i in n + 1: P.append(fr.call(lerpf(t[0], t[1], float(i) / n)).origin)
		var a: Transform3D = fr.call(t[0]); var b: Transform3D = fr.call(t[1]); var L := PackedVector3Array(); var s: float = Bore.first_lamp(t[1] - t[0]); while s < t[1] - t[0]: L.append(fr.call(t[0] + s) * Vector3(0, 2.55, Bore.RW - .45)); s += Bore.STEP
		bores.append({p = P, lamps = L, m0 = Vector4(a.origin.x, a.origin.y, a.origin.z, atan2(a.basis.x.z, a.basis.x.x)), m1 = Vector4(b.origin.x, b.origin.y, b.origin.z, atan2(-b.basis.x.z, -b.basis.x.x))})
	if routes.has("main"): var M: Track = routes.main.track; add.call(func(s): return M.frame(s, 1, 1.0), routes.main.tunnel)
	if land: for id in land.lines: for t in land.lines[id].tunnels: add.call(func(s): return land.frame(id, s), t)
func _in(m: Vector4, p: Vector3) -> float: return (p.x - m.x) * cos(m.w) + (p.z - m.z) * sin(m.w)      # metres behind the mouth
func _cave(dt: float, cam: Vector3) -> void:
	bore_t -= dt
	if bore_t < 0.0:
		bore_t = .35; if bores.is_empty(): _bores()
		var best := 900.0; var was := bore; bore = {}
		for b in bores:
			for i in range(0, b.p.size(), 8): var d: float = b.p[i].distance_to(cam); if d < best: best = d; bore = b
		if bore != was: RenderingServer.global_shader_parameter_set("g_m0", bore.get("m0", Vector4(1e7, 1e7, 1e7, 0))); RenderingServer.global_shader_parameter_set("g_m1", bore.get("m1", Vector4(1e7, 1e7, 1e7, 0)))
	var want := 0.0
	if not bore.is_empty():
		var q := INF; var at := Vector3.ZERO; for p in bore.p: var d: float = p.distance_squared_to(cam); if d < q: q = d; at = p
		if q < 40.0 and cam.y > at.y - 1.5 and cam.y < at.y + 6.3: want = clampf(minf(_in(bore.m0, cam), _in(bore.m1, cam)) / 9.0, 0.0, 1.0)
	cave = want if absf(want - cave) < .3 else move_toward(cave, want, dt * 3.0)
	env.fog_density = fogd * (1.0 - cave); env.fog_height_density = .012 * (1.0 - cave)
	if bulbs.is_empty(): for i in 2: var l := OmniLight3D.new(); l.light_color = Color(1, .62, .30); l.omni_range = 11.0; l.omni_attenuation = 1.1; l.light_energy = 0.0; l.light_specular = .4; l.visible = false; add_child(l); bulbs.append(l)
	var near := []; if cave > 0.0: for p in bore.lamps: near.append([p.distance_squared_to(cam), p])
	near.sort_custom(func(a, b): return a[0] < b[0]); for i in 2: bulbs[i].visible = near.size() > i; if near.size() > i: bulbs[i].position = near[i][1]; bulbs[i].light_energy = 1.5 * cave
func inside(w: Vector3, y: float) -> Array:       # on foot or on a horse in a tunnel: [height of the floor, blocked]. Empty when you are not in one, or stand on the hill above it
	if bore.is_empty(): return []
	var a := _in(bore.m0, w); var b := _in(bore.m1, w); if minf(a, b) < -7.0: return []
	var q := INF; var k := 0; for i in bore.p.size(): var d: float = Vector2(bore.p[i].x - w.x, bore.p[i].z - w.z).length_squared(); if d < q: q = d; k = i
	if q > 220.0: return []
	var A: Vector3 = bore.p[maxi(0, k - 1)]; var B: Vector3 = bore.p[mini(bore.p.size() - 1, k + 1)]; var x := Vector2(B.x - A.x, B.z - A.z); var l := x.length(); x /= l; var r := Vector2(w.x - A.x, w.z - A.z); var side := absf(r.x * x.y - r.y * x.x); var f := lerpf(A.y, B.y, clampf(r.dot(x) / l, 0.0, 1.0)) + Bore.LOW + (.10 if side < 1.9 else .02)
	if absf(y - f) > 2.6: return []
	if minf(a, b) < -.25: return [f, false] if side < 8.6 else []      # the gravel in front of the mouth
	return [f, side > Bore.RW - .47] if side < 9.0 else []
func lamp_at(p: Vector3) -> float:        # how brightly the lamps of the tunnel light this place
	if bore.is_empty(): return 0.0
	var d := 1e9; for q in bore.lamps: d = minf(d, q.distance_squared_to(p))
	return 1.0 / (1.0 + d * .05)
func update(dt: float, cam: Vector3, budget := 2) -> void:
	_cave(dt, cam)
	pending = false
	cam_pos = cam; RenderingServer.global_shader_parameter_set("g_cam", cam); var sp: float = grass.get_meta("sp"); var o := Vector2(roundf(cam.x / sp) * sp, roundf(cam.z / sp) * sp); grass.position = Vector3(o.x, 0, o.y); grass_mat.set_shader_parameter("origin", Vector2.ZERO)
	for g in signals:
		var clear: bool = not g.red; g.node.rotation.x = lerpf(g.node.rotation.x, (.75 if clear else 0.0), clampf(dt * 2, 0, 1))
	env.fog_height = lerpf(env.fog_height, (land.height(cam.x, cam.z) if land else 40.0) - 14.0, 1.0 if dt > .5 else dt * .6)
	if land: land.update(dt, cam, budget > 100); towns.update(dt, cam, budget > 100); works.update(dt, cam, budget > 100)
	tick -= dt; if tick > 0.0 and cam.distance_to(last_cam) < 9.0: return
	tick = .12
	var hv := maxf(absf(cam.x), absf(cam.z)) < 7000.0 or land == null
	if hv != home_on:
		home_on = hv; for c in chunks: c.visible = hv
		water_mi.visible = hv
	if cam.distance_to(last_cam) < 4.0 and budget < 100 and not again: return
	last_cam = cam; again = false
	var lm: float = [.7, 1.0, 1.5][quality]; for i in 3: tmat[i].set_shader_parameter("mend", [110.0, 380.0, 900.0][i] * lm - 14.0); tport[i].set_shader_parameter("mend", [110.0, 380.0, 900.0][i] * lm - 14.0)
	for i in chunks.size():
		var c: MeshInstance3D = chunks[i]; var d := Vector2(maxf(absf(c.position.x - cam.x) - 128, 0), maxf(absf(c.position.z - cam.z) - 128, 0)).length(); var L := 0 if d < 110 * lm else (1 if d < 380 * lm else (2 if d < 900 * lm else 3)); if c.mesh != grids[L]: c.mesh = grids[L]; c.material_override = (tport if c.has_meta("portal") else tmat)[L]
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 100 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var R: float = [650.0, 1000.0, 1700.0][quality]; for f in far_mesh: far_mesh[f].surface_get_material(0).set_shader_parameter("far", R)
	var cx := int((cam.x + HALF) / 128.0); var cz := int((cam.z + HALF) / 128.0); var rr := int(R / 128.0) + 1; var seen := {}
	if ring.is_empty():
		for j in range(-15, 16): for i in range(-15, 16): ring.append(Vector2i(i, j))
		ring.sort_custom(func(a, b): return a.length_squared() < b.length_squared())
	for off in ring:
		if off.length_squared() > (rr + 1) * (rr + 1): break
		var i: int = cx + off.x; var j: int = cz + off.y; if i < 0 or j < 0 or i > 31 or j > 31: continue
		var key := j * 64 + i; if not tree_idx.has(key): continue
		var ddx := maxf(absf(i * 128 + 64 - HALF - cam.x) - 64, 0); var ddz := maxf(absf(j * 128 + 64 - HALF - cam.z) - 64, 0); var d := sqrt(ddx * ddx + ddz * ddz); if d > R + 30.0: continue
		seen[key] = true; var t: Dictionary = trees.get(key, {})
		if t.get("vis", false) == false:
			t.vis = true
			for n in t.nodes: n.visible = true
		# trees shrink away one by one with distance (in the shader); only skip those already invisible
		var frac := clampf((1.02 - (d - 20.0) / R) / .72, 0.04, 1.0); frac = ceilf(frac * 8.0) / 8.0; var sh: bool = d < 70 and quality > 0
		var fl: bool = d > 48.0
		if t.get("fl", false) != fl:
			t.fl = fl
			for n in t.nodes: n.multimesh = n.get_meta("far" if fl else "near") # near ones are stored front to back, seen from the line
		if t.get("fr", -1.0) != frac or t.get("sh", null) != sh:
			t.fr = frac; t.sh = sh
			for n in t.nodes: var fm: MultiMesh = n.get_meta("far"); fm.visible_instance_count = -1 if frac >= 1.0 else maxi(1, int(ceil(fm.instance_count * frac))); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in trees: if trees[k].vis and not seen.has(k):
		trees[k].vis = false
		for n in trees[k].nodes: n.visible = false
