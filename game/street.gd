extends RefCounted
# Streets of a place: packed earth with ruts, plank walks along the fronts, troughs, benches, posts and shop boards.
const Kit = preload("res://game/kit.gd")
const Solid = preload("res://game/solid.gd")
static var mat: ShaderMaterial
static func ribbon(world, pts: Array, hw: float, ends := false) -> MeshInstance3D:      # pts = world points along the middle. ends = a road out into the country: it narrows to a track and wears away in the grass
	if mat == null: mat = ShaderMaterial.new(); mat.shader = load("res://shaders/road.gdshader"); mat.set_shader_parameter("tex", load("res://tex/terrain_arr.jpg")); mat.set_shader_parameter("grime", load("res://tex/grime.png"))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 9; var s := 0.0; var P := []
	for i in pts.size() - 1:
		var L: float = Vector2(pts[i + 1].x - pts[i].x, pts[i + 1].z - pts[i].z).length(); var k := maxi(1, int(roundf(L / 2.0))); for j in k: P.append(pts[i].lerp(pts[i + 1], float(j) / k))
	P.append(pts[-1]); var tot := 0.0; var hw0 := hw; for i in range(1, P.size()): tot += Vector2(P[i].x - P[i - 1].x, P[i].z - P[i - 1].z).length()
	var W := []; var Y := PackedFloat32Array()
	for i in P.size():      # where every point lies, and how high the ground is there
		var d: Vector3 = P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]; d.y = 0; d = d.normalized(); var sd := Vector3(-d.z, 0, d.x); var h2 := lerpf(2.9, hw0, smoothstep(0.0, 20.0, minf(i, P.size() - 1 - i) * 2.0)) if ends else hw0
		for j in n: var p: Vector3 = P[i] + sd * lerpf(-h2, h2, j / float(n - 1)); W.append(p); Y.append(world.height(p.x, p.z))
	var U := Y.duplicate()
	for i in P.size() - 1: for j in n - 1:      # where the ground bulges up between them, lift the road over it
		var a := i * n + j; var b := a + n + 1; var m: Vector3 = (W[a] + W[b]) * .5; var up: float = world.height(m.x, m.z) - (Y[a + 1] + Y[a + n]) * .5; if up > .02: up = minf(up, .4); for q in [a, a + 1, a + n, b]: U[q] = maxf(U[q], Y[q] + up)
		m = (W[a] + W[a + n]) * .5; up = world.height(m.x, m.z) - (Y[a] + Y[a + n]) * .5; if up > .02: up = minf(up, .4); for q in [a, a + n]: U[q] = maxf(U[q], Y[q] + up)
	for i in P.size():
		if ends: hw = lerpf(2.9, hw0, smoothstep(0.0, 20.0, minf(i, P.size() - 1 - i) * 2.0))
		var d: Vector3 = P[mini(i + 1, P.size() - 1)] - P[maxi(i - 1, 0)]; d.y = 0; d = d.normalized(); var sd := Vector3(-d.z, 0, d.x); if i > 0: s += Vector2(P[i].x - P[i - 1].x, P[i].z - P[i - 1].z).length()
		for j in n:
			var o := lerpf(-hw, hw, j / float(n - 1)); var p: Vector3 = P[i] + sd * o; p.y = U[i * n + j] + .035
			st.set_color(Color(hw / 16.0, minf(minf(s, tot - s) / 16.0, 1.0) if ends else 1.0, 0)); st.set_uv(Vector2(s, o)); st.set_normal(Vector3.UP); st.set_tangent(Plane(d.x, d.y, d.z, 1.0)); st.add_vertex(p)
	for i in P.size() - 1: for j in n - 1: var a := i * n + j; for q in [a, a + n, a + 1, a + 1, a + n, a + n + 1]: st.add_index(q)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 700.0; if ends: m.set_meta("u", U)
	return m
static func box(st: SurfaceTool, t: Transform3D, c: Vector3, s: Vector3, id: float, ao := .9) -> void:
	st.set_color(Color(ao, (id + .5) / 32.0, 0))
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var o: Vector3 = c + f[0] * s * .5; var u: Vector3 = f[1] * s * .5; var v: Vector3 = f[2] * s * .5; st.set_normal(t.basis * f[0]); for q in [o - u - v, o + u + v, o + u - v, o - u - v, o - u + v, o + u + v]: st.add_vertex(t * q)
static func post(st: SurfaceTool, t: Transform3D, a: Vector3, h: float, r: float, id: float) -> void:
	st.set_color(Color(.9, (id + .5) / 32.0, 0))
	for k in 6:
		var p := Vector3(cos(k * TAU / 6) * r, 0, sin(k * TAU / 6) * r); var q := Vector3(cos((k + 1) * TAU / 6) * r, 0, sin((k + 1) * TAU / 6) * r); st.set_normal(t.basis * (p + q).normalized())
		for w in [a + p, a + q, a + p + Vector3(0, h, 0), a + q, a + q + Vector3(0, h, 0), a + p + Vector3(0, h, 0)]: st.add_vertex(t * w)
# everything along the street of town t; returns nodes, and leaves the plank walks in t.walks
static func furnish(world, id: String, t: Dictionary, B: Dictionary, rng: RandomNumberGenerator, stands: Callable) -> Array:
	var inv0: Transform3D = t.base.affine_inverse(); var out := []; var zs: float = t.zs; var line := []; var x: float = t.x0 - 4.0
	var x1: float = t.x1 + 6.0; for q in t.b: if q.x >= 0 and stands.call(q): var qx: float = (t.base.affine_inverse() * q.t.origin).x; x = minf(x, qx - 6.0); x1 = maxf(x1, qx + 6.0)      # as far as the last house that stands
	var slope := func(a: float) -> float: var u: Vector3 = t.base * Vector3(a - 2.0, 0, zs); var v: Vector3 = t.base * Vector3(a + 2.0, 0, zs); return absf(world.height(u.x, u.z) - world.height(v.x, v.z)) * .25
	for k in 9: if slope.call(x - 2.0) < .24: x -= 2.0      # out of town, but not down a cliff
	for k in 12: if slope.call(x1 + 2.0) < .24: x1 += 2.0
	while x < x1: line.append(t.base * Vector3(x, 0, zs)); x += 6.0
	out.append(ribbon(world, line, 5.6, true)); t.road = [(inv0 * (line[0] as Vector3)).x, out[-1].get_meta("u")]
	if t.rail: for sx in Solid.STEPS: out.append(ribbon(world, [t.base * Vector3(sx, 0, 11.0), t.base * Vector3(sx, 0, 14.0), t.base * Vector3(sx * .72, 0, 18.6), t.base * Vector3(0, 0, 20.5)], 1.5))
	if t.rail: out.append(ribbon(world, [t.base * Vector3(0, 0, 16.5), t.base * Vector3(0, 0, zs * .5 + 8.0), t.base * Vector3(0, 0, zs - 2.0)], 3.1))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var sm := SurfaceTool.new(); sm.begin(Mesh.PRIMITIVE_TRIANGLES); t.walks = []
	var inv: Transform3D = t.base.affine_inverse(); var lamps := []
	for q in t.b:
		var l: Vector3 = inv * q.t.origin; var d: Array = B[q.m]; if absf(l.z - zs) > 26.0 or l.z - zs == 0 or not stands.call(q): continue
		var side := signf(l.z - zs); var front: float = absf(l.z - zs) - d[1] - d[3]; if front < 4.0 or front > 9.5 or q.m in ["barn", "windpump", "farm", "mine", "elevator", "warehouse", "sawmill", "shed"]: continue
		var shop: bool = q.m in ["saloon", "store", "hotel", "smithy", "stable"]; var gy: float = q.t.origin.y; var hx: float = d[0] + .5
		var z0 := front + .05; var z1 := front - 1.55; var f := Transform3D(t.base.basis, t.base * Vector3(l.x, 0, zs)); f.origin.y = 0.0
		var hy := func(xx: float, zz: float) -> float: var w := f * Vector3(xx, 0, zz); return world.height(w.x, w.z)
		var hs := []; for k in 5: hs.append(maxf(maxf(hy.call(hx * (k * .5 - 1.0), side * z0), hy.call(hx * (k * .5 - 1.0), side * z1)), hy.call(hx * (k * .5 - 1.0), side * (z0 + z1) * .5)))      # the planks lie along the ground, up or down with the street
		var ta: float = hs[0]; var tb: float = hs[4]; var up := 0.0; for k in 5: up = maxf(up, hs[k] - lerpf(ta, tb, k * .25))
		var top: float = maxf((ta + tb) * .5 + up + .09, gy + .13 if absf(tb - ta) < .12 else -1e9); var sl: float = (tb - ta) / (hx * 2.0); var fw := Transform3D(Basis(f.basis.x + Vector3(0, sl, 0), f.basis.y, f.basis.z), f.origin)
		if q.m != "stable":
			box(st, fw, Vector3(0, top - .06, side * (z0 + z1) * .5), Vector3(hx * 2, .12, z0 - z1), 15.0); box(st, fw, Vector3(0, top - .48, side * z1), Vector3(hx * 2, .82, .08), 15.0, .55); t.walks.append([l.x, zs + side * (z0 + z1) * .5, hx, (z0 - z1) * .5, top, sl])
			for k in 2: box(st, fw, Vector3((k * 2 - 1) * (hx - .04), top - .48, side * (z0 + z1) * .5), Vector3(.08, .82, z0 - z1), 15.0, .55)
		if shop:       # a lamp post at the corner, a trough for the horses
			var lx: float = hx - .5; var lz: float = side * (z1 - .25); var g0: float = hy.call(lx, lz); post(st, f, Vector3(lx, g0 - .2, lz), 3.3, .055, 16.0); post(st, f, Vector3(lx, g0 - .2, lz), .9, .10, 16.0); box(st, f, Vector3(lx, g0 + 3.12, lz), Vector3(.5, .04, .04), 16.0); box(st, f, Vector3(lx, g0 + 3.34, lz), Vector3(.24, .36, .24), 19.0); box(st, f, Vector3(lx, g0 + 3.55, lz), Vector3(.34, .06, .34), 16.0); box(st, f, Vector3(lx, g0 + 3.62, lz), Vector3(.12, .1, .12), 16.0); lamps.append(f * Vector3(lx, g0 + 3.3, lz)); Solid.add(id, f, lx - .1, lz - .1, lx + .1, lz + .1, g0 - .3, g0 + 3.0)
			if q.m in ["hotel", "stable"]:
				var tx: float = -hx + 1.6; var tz: float = side * (z1 - .75); var g1: float = hy.call(tx, tz); for k in 2: box(sm, f, Vector3(tx, g1 + .3, tz + (k * 2 - 1) * .3), Vector3(1.9, .5, .07), 15.0, .8); box(sm, f, Vector3(tx + (k * 2 - 1) * .92, g1 + .3, tz), Vector3(.07, .5, .6), 15.0, .8); box(sm, f, Vector3(tx + (k * 2 - 1) * .65, g1 + .04, tz), Vector3(.14, .16, .74), 5.0, .8)
				box(sm, f, Vector3(tx, g1 + .44, tz), Vector3(1.8, .02, .54), 6.0); Solid.add(id, f, tx - .97, tz - .35, tx + .97, tz + .35, g1 - .2, g1 + .55)
			var by: float = side * (z0 - .32); if q.m in ["store", "smithy"]:      # a bench by the door
				var tl: float = top + sl * (-hx + 1.7); Solid.add(id, f, -hx + .95, by - .18, -hx + 2.45, by + .18, tl, tl + .47, false)
				box(sm, fw, Vector3(-hx + 1.7, top + .45, by), Vector3(1.5, .05, .36), 15.0); for k in 2: box(sm, fw, Vector3(-hx + 1.7 + (k * 2 - 1) * .62, top + .22, by), Vector3(.07, .44, .32), 5.0)
		elif rng.randf() < .6:     # a private house: fence, gate posts and flowers in front
			for k in 3: var fx: float = (rng.randf() - .5) * hx * 1.6; box(sm, fw, Vector3(fx, top + .14, side * (z0 - .22)), Vector3(.7, .26, .26), 5.0); for j in 7: var c := Vector3(fx + (rng.randf() - .5) * .6, top + .33 + rng.randf() * .1, side * (z0 - .22) + (rng.randf() - .5) * .18); box(sm, fw, c, Vector3(.11, .11, .11), [4.0, 18.0, 17.0, 17.0, 4.0][rng.randi() % 5])
	for q in [[st, 420.0], [sm, 90.0]]:
		var me: ArrayMesh = q[0].commit(); if me == null or me.get_surface_count() == 0: continue
		var m := MeshInstance3D.new(); m.mesh = me; m.material_override = Kit.outer; m.visibility_range_end = q[1]; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_instance_shader_parameter("lit", 1.0); m.set_instance_shader_parameter("body", Color(.5, .08, .07)); out.append(m)
	return out
static func on_road(t: Dictionary, p: Vector3) -> float:       # height of the street as it is drawn, or -1e9
	if not t.has("road"): return -1e9
	var l: Vector3 = t.base.affine_inverse() * p; var o: float = l.z - t.zs; if absf(o) > 5.4: return -1e9
	var U: PackedFloat32Array = t.road[1]; var rows := U.size() / 9; var u: float = (l.x - t.road[0]) * .5; if u < 0.0 or u > rows - 1.01: return -1e9
	var hw := lerpf(2.9, 5.6, smoothstep(0.0, 20.0, minf(u, rows - 1 - u) * 2.0)); if absf(o) > hw - .6: return -1e9
	var i := int(u); var v := clampf((o + hw) / hw * 4.0, 0.0, 7.999); var j := int(v); var f := u - i; var g := v - j; var a := i * 9 + j
	return .035 + (U[a] + (U[a + 9] - U[a]) * f + (U[a + 1] - U[a]) * g if f + g < 1.0 else U[a + 10] + (U[a + 1] - U[a + 10]) * (1.0 - f) + (U[a + 9] - U[a + 10]) * (1.0 - g))
static func on_walk(t: Dictionary, p: Vector3) -> float:       # height of the planks under you, or -1e9
	if not t.has("walks"): return -1e9
	var l: Vector3 = t.base.affine_inverse() * p
	for w in t.walks: if absf(l.x - w[0]) < w[2] and absf(l.z - w[1]) < w[3]: return w[4] + w[5] * (l.x - w[0])
	return -1e9

static func steps(b: Transform3D) -> MeshInstance3D:       # wooden steps down the back of a platform, with a rail on each side
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var I := Transform3D()
	for s in Solid.STEPS:
		for k in 7: var y: float = .57 - (k + 1) * .186; if y > -.74: box(st, I, Vector3(s, y - .03, 8.9 + k * .30 + .16), Vector3(3.0, .06, .36), 15.0); box(st, I, Vector3(s, y - .13, 8.9 + k * .30 + .02), Vector3(2.96, .16, .04), 15.0, .5)
		for e in [-1.0, 1.0]:
			var x: float = s + e * 1.52; for k in 3: post(st, I, Vector3(x, .45 - k * .60, 8.95 + k * .92), 1.05, .045, 15.0)
			var a := Vector3(x, 1.50, 8.95); var c := Vector3(x, .30, 10.79); var n := 6
			for k in n: var p := a.lerp(c, (k + .5) / n); box(st, I, p, Vector3(.07, .24, 1.84 / n + .02), 15.0); box(st, I, p - Vector3(0, .98, 0), Vector3(.06, .34, 1.84 / n + .02), 15.0, .7)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.transform = b; m.material_override = Kit.outer; m.visibility_range_end = 260.0; m.set_instance_shader_parameter("lit", 1.0); m.set_instance_shader_parameter("body", Color(.5, .08, .07)); return m
const STONE := 14.0
static func footing(t: Dictionary, B: Dictionary, stands: Callable, world, back: float) -> MeshInstance3D:       # stone under every building, down into the slope it stands on
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in t.b:
		if q.m in ["windpump", "mine"] or not stands.call(q): continue
		var d: Array = B[q.m]; box(st, q.t, Vector3(0, -1.17, 0), Vector3(d[0] * 2 - .16, 2.4, d[1] * 2 - .16), STONE, .8); if d[3] > 0.0: box(st, q.t, Vector3(0, -.72, d[1] + d[3] * .5), Vector3(d[0] * 2 - .3, 1.3, d[3] - .2), STONE, .6)
		if q.m == "stable":      # boards from the back door down to the yard
			var e: Vector3 = q.t * Vector3(0, 0, -d[1] - back); var top: float = d[2]; var low: float = world.height(e.x, e.z) - q.t.origin.y; var sl: float = (top - low) / back; var f: Transform3D = q.t * Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3(0, sl, 1)), Vector3(0, low, -d[1] - back))
			for k in 9: box(st, f, Vector3(0, -.04, (k + .5) * back / 9.0), Vector3(3.9, .08, back / 9.0 - .015), 15.0, .8 + .06 * (k % 3))
			box(st, f, Vector3(0, -.6, back * .5), Vector3(3.7, 1.04, back - .06), STONE, .6)
	var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Kit.outer; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.visibility_range_end = 700.0; m.set_instance_shader_parameter("lit", 1.0); return m
