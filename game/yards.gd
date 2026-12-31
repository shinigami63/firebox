extends RefCounted
# What people have behind and beside their houses: gardens with a fence, stacked firewood, washing on a line, a little house at the back, the well, and the board with the name of the place where the road comes in.
const Street = preload("res://game/street.gd")
const Kit = preload("res://game/kit.gd")
const Solid = preload("res://game/solid.gd")
static func bar(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, id: float, ao := .9) -> void:      # a plank from here to there
	var x := (b - a); var L := x.length(); x /= L; var z := x.cross(Vector3.UP).normalized(); Street.box(st, Transform3D(Basis(x, z.cross(x), z), (a + b) * .5), Vector3.ZERO, Vector3(L, h, w), id, ao)
static func logs(st: SurfaceTool, a: Vector3, b: Vector3, r: float, ends: float) -> void:      # a round log, sawn ends lighter
	var x := (b - a).normalized(); var u := x.cross(Vector3.UP).normalized(); var v := u.cross(x)
	for k in 6:
		var c := u * cos(k * TAU / 6) + v * sin(k * TAU / 6); var d := u * cos((k + 1) * TAU / 6) + v * sin((k + 1) * TAU / 6); st.set_color(Color(.8, 20.5 / 32.0, 0)); st.set_normal((c + d).normalized()); for q in [a + c * r, a + d * r, b + c * r, a + d * r, b + d * r, b + c * r]: st.add_vertex(q)
		st.set_color(Color(.66, (ends + .5) / 32.0, 0)); st.set_normal(-x); for q in [a, a + d * r, a + c * r]: st.add_vertex(q)
		st.set_normal(x); for q in [b, b + c * r, b + d * r]: st.add_vertex(q)
static func plant(st: SurfaceTool, p: Vector3, r: float, h: float, id: float) -> void:      # a cabbage or a potato bush
	st.set_color(Color(.8, (id + .5) / 32.0, 0)); for k in 5: var a := Vector3(cos(k * TAU / 5) * r, h * .45, sin(k * TAU / 5) * r); var b := Vector3(cos((k + 1) * TAU / 5) * r, h * .45, sin((k + 1) * TAU / 5) * r); st.set_normal((a + b + Vector3(0, h * 1.6, 0)).normalized()); for q in [a, b, Vector3(0, h, 0), a, Vector3.ZERO, b]: st.add_vertex(p + q)
static func make(world, id: String, t: Dictionary, B: Dictionary, rng: RandomNumberGenerator, stands: Callable, S: Dictionary, step: int) -> Array:      # S.at = which house comes next, S.taken = where something stands already
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var sm := SurfaceTool.new(); sm.begin(Mesh.PRIMITIVE_TRIANGLES); var out := []; var inv: Transform3D = t.base.affine_inverse(); var zs: float = t.zs; var L := []; var taken: Array = S.taken; var from: int = S.at; S.at += step
	for q in t.b: if stands.call(q): L.append(q)
	var gr := func(f: Transform3D, x: float, z: float) -> Vector3: var w := f * Vector3(x, 0, z); w.y = world.height(w.x, w.z); return w
	var free := func(w: Vector3, me, m: float) -> bool:      # nothing built here, no road, no yard of the railway
		var l := inv * w; if absf(l.z - zs) < 6.4 or (t.rail and (l.z < 34.0 or absf(l.x) < 5.0)): return false
		for q in L: if q != me: var k: Vector3 = q.t.affine_inverse() * w; if absf(k.x) < B[q.m][0] + m and k.z > -B[q.m][1] - m and k.z < B[q.m][1] + B[q.m][3] + m: return false
		for q in taken: if Vector2(q.x - w.x, q.z - w.z).length() < 1.2: return false
		return not Solid.trunk(w.x, w.z, .3) and not world.wet(w.x, w.z)
	for q in t.b.slice(from, from + step):
		if not stands.call(q): continue
		if not String(q.m).begins_with("house") and q.m != "farm": continue
		var hw: float = B[q.m][0]; var hd: float = B[q.m][1]; var f: Transform3D = q.t; var home: bool = String(q.m).begins_with("house") or q.m == "farm"; var y0: float = f.origin.y; var ok := true; var hi := -1e9; var lo := 1e9
		for a in 4: for b in 4: var w: Vector3 = gr.call(f, lerpf(-hw, hw, a / 3.0), -hd - .6 - b * 2.2); hi = maxf(hi, w.y); lo = minf(lo, w.y); ok = ok and free.call(w, q, .8)
		if not ok or hi - lo > 3.2: continue
		for a in 4: for b in 4: taken.append(gr.call(f, lerpf(-hw, hw, a / 3.0), -hd - .6 - b * 2.2))
		# firewood against the back wall
		var wx := -hw + .9; var n := 7 + rng.randi() % 5; var rows := 3 + rng.randi() % 3; var g0: float = minf((gr.call(f, wx, -hd - .4) as Vector3).y, (gr.call(f, wx + n * .19, -hd - .4) as Vector3).y) - .06
		for j in rows: for i in n - j % 2: var o := f * Vector3(wx + (i + (j % 2) * .5) * .19, 0, -hd - .16 - rng.randf() * .05); o.y = g0 + .1 + j * .165; logs(sm, o, o - f.basis.z * .46, .085 + rng.randf() * .012, 18.0)
		Solid.add(id, Transform3D(f.basis, Vector3(f.origin.x, g0, f.origin.z)), wx - .1, -hd - .66, wx + n * .19, -hd - .05, 0, rows * .165 + .1, false)
		var kind := rng.randi() % 3
		if home and kind < 2:      # a kitchen garden, fenced
			var x0 := -hw + .2; var x1 := hw - .2; var z0 := -hd - 1.9; var z1 := -hd - 7.0; var C := [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1), Vector2(x1, z0), Vector2(x0 + 1.3, z0)]
			for s in 4:
				var a: Vector2 = C[s]; var b: Vector2 = C[s + 1]; var m := maxi(1, int(roundf(a.distance_to(b) / 1.7)))
				for k in m:
					var p: Vector3 = gr.call(f, lerpf(a.x, b.x, float(k) / m), lerpf(a.y, b.y, float(k) / m)); var r: Vector3 = gr.call(f, lerpf(a.x, b.x, (k + 1.0) / m), lerpf(a.y, b.y, (k + 1.0) / m)); Street.post(st, Transform3D(), p - Vector3(0, .3, 0), 1.35, .055, 5.0)
					for h in [.42, .86]: bar(st, p + Vector3(0, h, 0), r + Vector3(0, h, 0), .035, .11, 15.0)
					if k == m - 1 and s == 3: Street.post(st, Transform3D(), r - Vector3(0, .3, 0), 1.35, .055, 5.0)
				var c := (a + b) * .5; var w: Vector3 = gr.call(f, c.x, c.y); Solid.add(id, Transform3D(f.basis, Vector3(f.origin.x, w.y, f.origin.z)), minf(a.x, b.x) - .06, minf(a.y, b.y) - .06, maxf(a.x, b.x) + .06, maxf(a.y, b.y) + .06, -.8, 1.0)
			for i in 4:
				var z := z0 - .8 - i * 1.1; var crop := rng.randi() % 3
				for k in 4: var a: Vector3 = gr.call(f, lerpf(x0 + .7, x1 - .7, k * .25), z); var b: Vector3 = gr.call(f, lerpf(x0 + .7, x1 - .7, (k + 1) * .25), z); bar(sm, a + Vector3(0, .03, 0), b + Vector3(0, .03, 0), .55, .16, 20.0, .8)
				var x := x0 + 1.0
				while x < x1 - .8:
					if rng.randf() < .88: plant(sm, (gr.call(f, x, z + rng.randf_range(-.07, .07)) as Vector3) + Vector3(0, .09, 0), [.2, .17, .11][crop] * rng.randf_range(.8, 1.2), [.24, .36, .5][crop] * rng.randf_range(.8, 1.15), 17.0)
					x += [.5, .45, .3][crop]
		elif home:      # washing day
			var a: Vector3 = gr.call(f, -hw + .7, -hd - 3.4); var b: Vector3 = gr.call(f, hw - .7, -hd - 3.4)
			for p in [a, b]: Street.post(st, Transform3D(), p - Vector3(0, .3, 0), 2.35, .055, 5.0); bar(st, p + Vector3(0, 1.98, 0) - f.basis.z * .45, p + Vector3(0, 1.98, 0) + f.basis.z * .45, .06, .07, 5.0); Solid.add(id, Transform3D(f.basis, p), -.08, -.08, .08, .08, -.3, 2.0)
			for e in [-.38, .38]:
				var u: Vector3 = a + Vector3(0, 1.98, 0) + f.basis.z * e; var v: Vector3 = b + Vector3(0, 1.98, 0) + f.basis.z * e; var mid := (u + v) * .5 - Vector3(0, .07, 0); bar(sm, u, mid, .012, .012, 18.0); bar(sm, mid, v, .012, .012, 18.0); var s := .10
				while s < .84:
					var wd := rng.randf_range(.45, 1.1); var hh := rng.randf_range(.5, 1.0); var L2 := u.distance_to(v); var s2 := s + wd / L2; if s2 > .92: break
					var at := func(k: float) -> Vector3: return u.lerp(mid, k * 2.0) if k < .5 else mid.lerp(v, k * 2.0 - 1.0)
					if rng.randf() < .8: bar(sm, at.call(s) - Vector3(0, hh * .5, 0), at.call(s2) - Vector3(0, hh * .5, 0), .014, hh, [11.0, 11.0, 18.0, 4.0, 0.0][rng.randi() % 5])
					s = s2 + .12 / L2 + rng.randf() * .05
		if home and hw > 4.0 and kind != 0:      # the little house at the end of the yard
			var p: Vector3 = gr.call(f, hw - 1.0, -hd - 8.3)
			if free.call(p, q, 1.2):
				var o := Transform3D(f.basis, p - Vector3(0, .15, 0)); Street.box(st, o, Vector3(0, 1.1, 0), Vector3(1.2, 2.2, 1.25), 15.0); var ro := o * Transform3D(Basis(Vector3.RIGHT, .16), Vector3(0, 2.27, 0)); Street.box(st, ro, Vector3.ZERO, Vector3(1.5, .08, 1.6), 13.0); Street.box(st, o, Vector3(0, 1.0, .64), Vector3(.72, 1.75, .05), 5.0, .7); Street.box(st, o, Vector3(.26, 1.0, .68), Vector3(.05, .12, .04), 16.0); Street.box(st, o, Vector3(0, 1.62, .67), Vector3(.16, .16, .02), 9.0); Solid.add(id, o, -.62, -.65, .62, .65, -.2, 2.3); taken.append(p)
	# the well: small places have one by the road
	var end: bool = S.at >= t.b.size(); if t.size < 2 and end:
		for k in 16:
			var w: Vector3 = gr.call(t.base, lerpf(t.x0 - 2.0, t.x1 + 2.0, rng.randf()), zs + (7.8 if k % 2 else -7.8)); if not free.call(w, null, 1.7): continue
			var o := Transform3D(t.base.basis, w)
			for i in 10: var a := i * TAU / 10.0; Street.box(st, o * Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * .82, .32, sin(a) * .82)), Vector3.ZERO, Vector3(.24, 1.0, .56), 14.0)
			Street.box(st, o, Vector3(0, .5, 0), Vector3(1.4, .02, 1.4), 9.0, .4)
			for e in [-1.0, 1.0]: Street.post(st, o, Vector3(e * .98, -.2, 0), 2.35, .06, 5.0); Street.box(st, o * Transform3D(Basis(Vector3.RIGHT, e * .62), Vector3(0, 2.28, e * .42)), Vector3.ZERO, Vector3(2.5, .05, 1.06), 13.0)
			logs(st, o * Vector3(-.95, 1.35, 0), o * Vector3(.95, 1.35, 0), .09, 18.0); bar(sm, o * Vector3(.1, 1.35, .09), o * Vector3(.1, .95, .095), .02, .02, 18.0); bar(sm, o * Vector3(1.02, 1.35, 0), o * Vector3(1.22, 1.35, 0), .03, .03, 16.0); Street.box(sm, o, Vector3(1.22, 1.2, 0), Vector3(.03, .33, .03), 16.0); Street.post(sm, o, Vector3(.1, .68, .1), .28, .12, 5.0); Solid.add(id, o, -1.0, -.95, 1.0, .95, -.3, 1.9); taken.append(w); break
	# the board with the name, where the road comes in
	for e in ([-1.0, 1.0] if end else []):
		var x: float = (t.x0 - 11.0) if e < 0 else (t.x1 + 13.0); var z: float = zs - 5.6 * e; var w: Vector3 = gr.call(t.base, x, z); if L.any(func(q): var k: Vector3 = q.t.affine_inverse() * w; return absf(k.x) < B[q.m][0] + 1.5 and absf(k.z) < B[q.m][1] + B[q.m][3] + 1.5) or Solid.trunk(w.x, w.z, .8): continue
		var o := Transform3D(t.base.basis * Basis(Vector3.UP, PI / 2 * e), w); var nm: String = String(t.name); var wd := clampf(nm.length() * .215 + .75, 1.8, 3.6)
		for s in [-1.0, 1.0]: Street.post(st, o, Vector3(s * (wd * .5 - .12), -.3, 0), 2.45, .06, 5.0)
		Street.box(st, o, Vector3(0, 1.72, .0), Vector3(wd, .52, .07), 18.0); for y in [1.44, 2.0]: Street.box(st, o, Vector3(0, y, 0), Vector3(wd + .06, .06, .10), 5.0)
		Solid.add(id, o, -wd * .5, -.08, wd * .5, .08, -.3, 2.1)
		for s in 2: var lb := Label3D.new(); lb.text = nm.to_upper(); lb.font = load("res://fonts/slab.woff2"); lb.font_size = 64; lb.outline_size = 0; lb.modulate = Color(.13, .07, .04); lb.shaded = true; lb.double_sided = false; lb.pixel_size = minf(.0042, (wd - .55) / maxf(1.0, lb.font.get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)); lb.transform = o * Transform3D(Basis(Vector3.UP, PI * s), Vector3(0, 1.72, .04 if s == 0 else -.04)); lb.visibility_range_end = 60.0; lb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; out.append(lb)
	for q in [[st, 190.0], [sm, 80.0]]:
		var me: ArrayMesh = q[0].commit(); if me == null or me.get_surface_count() == 0: continue
		var m := MeshInstance3D.new(); m.mesh = me; m.material_override = Kit.outer; m.visibility_range_end = q[1] + me.get_aabb().size.length() * .4; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.set_instance_shader_parameter("lit", 1.0); m.set_instance_shader_parameter("body", Color(.44, .12, .10)); m.set_instance_shader_parameter("livery", Color(.24, .34, .46)); out.append(m)
	return out
