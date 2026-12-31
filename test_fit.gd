extends Node
# Measures every place without pictures: houses in one another or on the rails, planks over or under the ground, cliffs in the street, things standing in one another, trees on the road, water in the town.
const Solid = preload("res://game/solid.gd")
var g
func rect(b: Transform3D, q: Dictionary, B: Array) -> PackedVector2Array:
	var inv := b.affine_inverse(); var o := PackedVector2Array(); for c in [[-1, 0], [1, 0], [1, 1], [-1, 1]]: var l: Vector3 = inv * (q.t * Vector3(c[0] * B[0], 0, (B[1] + B[3]) if c[1] else -B[1])); o.append(Vector2(l.x, l.z))
	return o
func area(p: PackedVector2Array) -> float:
	var a := 0.0; for i in p.size(): a += p[i].cross(p[(i + 1) % p.size()]) * .5
	return absf(a)
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://fit.json"; g.start(true, true); await get_tree().create_timer(1.0).timeout; var W = g.world; var TT = W.towns; var ids: Array = TT.T.keys(); if OS.get_environment("WHAT") != "": ids = Array(OS.get_environment("WHAT").split(" "))
	for id in ids:
		var t: Dictionary = TT.T[id]; var b: Transform3D = t.base; var inv := b.affine_inverse(); var zs: float = t.zs; var c := b * Vector3((t.x0 + t.x1) * .5, 0, zs); var say := []
		for k in 500:
			W.update(.6, c, 2); await get_tree().process_frame
			if TT.live.has(id) and not TT.live[id].extra and W.land.ready_near() and W.land.busy.is_empty(): break
		if not TT.live.has(id) or TT.live[id].extra: print(id, " NOT BUILT")
		var H := func(x: float, z: float) -> float: var w := b * Vector3(x, 0, z); return W.height(w.x, w.z)
		var R := []; for q in t.b: R.append(rect(b, q, TT.B[q.m]))
		for i in t.b.size(): for j in range(i + 1, t.b.size()):
			if (t.b[i].x >= 0 and TT.on_line(t.b[i], t.b)) or (t.b[j].x >= 0 and TT.on_line(t.b[j], t.b)): continue
			for p in Geometry2D.intersect_polygons(R[i], R[j]): if area(p) > .3: say.append("%s x%d in %s x%d %.1f m2" % [t.b[i].m, t.b[i].x, t.b[j].m, t.b[j].x, area(p)])
		for i in t.b.size():
			var q: Dictionary = t.b[i]; var B: Array = TT.B[q.m]; if q.x >= 0 and TT.on_line(q, t.b): continue
			var near := 1e9
			for cc in [[-1, -1], [1, -1], [1, 1], [-1, 1], [0, -1], [0, 1], [-1, 0], [1, 0]]:
				var w: Vector3 = q.t * Vector3(cc[0] * B[0], 0, cc[1] * B[1])
				if absf(w.x) < 2040 and absf(w.z) < 2040: continue
				for e in W.land.rail_cells.get(W.land.ck(w.x, w.z), []): var L: Dictionary = W.land.lines[e[0]]; var a: int = e[1]; var bb := mini(a + 8, L.n - 1); near = minf(near, W.land._seg(w.x, w.z, L.P[a * 3], L.P[a * 3 + 2], L.P[bb * 3], L.P[bb * 3 + 2]).x)
				if W.wet(w.x, w.z): say.append("%s x%d stands in water" % [q.m, q.x])
			if near < 5.5 and q.m != "elevator": say.append("%s x%d is %.1f m from the rails" % [q.m, q.x, near])
			var f: Vector3 = q.t * Vector3(0, 0, B[1] + B[3] + 1.2); var up: float = q.t.origin.y - maxf(W.height(f.x, f.z), TT.feel(f + Vector3(0, .1, 0))[0]); if up > .7 or up < -.35: say.append("%s x%d ground in front %.2f below its foot" % [q.m, q.x, up])
		for w in t.get("walks", []):
			var gap := 0.0; var poke := 0.0
			for a in 7: for z in [-1.0, 1.0]: var d: float = w[4] + w[5] * lerpf(-w[2], w[2], a / 6.0) - H.call(w[0] + lerpf(-w[2], w[2], a / 6.0), w[1] + z * w[3]); gap = maxf(gap, d); poke = maxf(poke, -d)
			if gap > .62 or poke > .04: say.append("walk x %.0f gap %.2f ground over it %.2f" % [w[0], gap, poke])
		var x: float = t.x0 - 24.0; var worst := 0.0; var wx := 0.0; var lift := 0.0
		while x < t.x1 + 28.0:
			for z in [-5.0, -2.5, 0.0, 2.5, 5.0]: var d := absf(H.call(x, zs + z) - H.call(x + 2.0, zs + z)); if d > worst: worst = d; wx = x
			x += 2.0
		if worst > .5: say.append("street climbs %.2f m in 2 m at x %.0f (street %.0f to %.0f)" % [worst, wx, t.x0, t.x1])
		if t.rail: for zz in range(12, int(zs), 2): var d: float = absf(H.call(0, zz) - H.call(0, zz + 2)); if d > .55: say.append("lane climbs %.2f at z %d" % [d, zz])
		var S := {}; for e in Solid.own.get(id, []): S[e[1]] = 1
		var L := S.keys()
		for i in L.size():
			var e: Array = L[i]
			for j in range(i + 1, L.size()):
				var f: Array = L[j]; if j == i + 1 and minf(e[4], f[4]) * minf(e[5], f[5]) < 0.2 and maxf(e[4], f[4]) < 2.0 or (minf(e[4], e[5]) < .07 and minf(f[4], f[5]) < .07): continue      # a cart and its own shaft, two sides of a fence
				if Vector2(e[0] - f[0], e[1] - f[1]).length() > 9.0 or e[6] > f[7] or f[6] > e[7]: continue
				var P := []; for q in [e, f]: var u := Vector2(q[2], q[3]); var v := Vector2(-q[3], q[2]); var o := Vector2(q[0] - e[0], q[1] - e[1]); P.append(PackedVector2Array([o - u * q[4] - v * q[5], o + u * q[4] - v * q[5], o + u * q[4] + v * q[5], o - u * q[4] + v * q[5]]))
				for p in Geometry2D.intersect_polygons(P[0], P[1]): if area(p) > .06: var l := inv * Vector3(e[0], 0, e[1]); say.append("things in one another at %.0f %.0f  %.2f m2 (%.1fx%.1f, %.1fx%.1f)" % [l.x, l.z - zs, area(p), e[4] * 2, e[5] * 2, f[4] * 2, f[5] * 2])
			var o := Vector3(e[0], 0, e[1]); var lo := inv * o
			for q in (t.b if absf(lo.z - zs) < 40.0 and lo.z > 16.0 or not t.rail else []):
				if not TT.stands(id, q): continue
				var l: Vector3 = q.t.affine_inverse() * o; var B: Array = TT.B[q.m]; if q.m in ["shed", "windpump", "mine"]: continue
				if absf(l.x) < B[0] - .1 and l.z > -B[1] and l.z < B[1] + B[3] - .3: say.append("thing inside %s (%.1f %.1f)" % [q.m, l.x, l.z])
				elif absf(l.x) < .7 and l.z > 0 and l.z < B[1] + B[3] + 1.5 and l.z > B[1]: say.append("thing before the door of %s (%.1f %.1f)" % [q.m, l.x, l.z])
		var pk := 0; var pm := 0.0; var hv := 0.0; var cnt := 0; var where := Vector3.ZERO      # does the ground come through the road, or does the road hang over it
		for nd in TT.live[id].nodes:
			if not (is_instance_valid(nd) and nd is MeshInstance3D and nd.material_override == load("res://game/street.gd").mat): continue
			var fc: PackedVector3Array = nd.mesh.get_faces()
			for i in range(0, fc.size(), 3): for q in [(fc[i] + fc[i + 1] + fc[i + 2]) / 3.0, (fc[i] + fc[i + 1]) * .5, (fc[i + 2] + fc[i + 1]) * .5]:
				var d: float = W.height(q.x, q.z) - q.y; cnt += 1; pk += 1 if d > .01 else 0; hv = maxf(hv, -d); if d > pm: pm = d; where = inv * q
		if pm > .03 or hv > .25: say.append("ground through the road at %d of %d points, most %.2f at %.0f %.0f; road over the ground at most %.2f" % [pk, cnt, pm, where.x, where.z - zs, hv])
		x = t.x0 - 6.0; var tr := 0
		while x < t.x1 + 6.0:
			for z in [-5.0, -2.5, 0.0, 2.5, 5.0]: var w := b * Vector3(x, 0, zs + z); if Solid.trunk(w.x, w.z, .2): tr += 1
			x += .7
		if tr: say.append("trees or rocks on the road %d" % tr)
		var tw := ""; var bt := 0; for q in t.b: if TT.stands(id, q): for a in 9: for z in 9: var w: Vector3 = q.t * Vector3(lerpf(-1.1, 1.1, a / 8.0) * TT.B[q.m][0], 0, lerpf(-1.1, 1.1, z / 8.0) * TT.B[q.m][1]); if Solid.trunk(w.x, w.z, .6): bt += 1; tw = "%s x%d %s" % [q.m, q.x, Vector2(lerpf(-1.1, 1.1, a / 8.0), lerpf(-1.1, 1.1, z / 8.0)).snapped(Vector2(.1, .1))]
		if bt: say.append("trees or rocks in houses %d %s" % [bt, tw])
		print("== ", id, " ", t.kind, t.size, " rail " if t.rail else " ", "houses ", t.b.filter(func(q): return TT.stands(id, q)).size(), "/", t.b.size(), "  climbs ", snappedf(H.call(t.x1, zs) - H.call(t.x0, zs), .1), " m", "" if say.is_empty() else "\n     " + "\n     ".join(say))
	print("DONE"); get_tree().quit()
