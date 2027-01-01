extends RefCounted
# The inside of a railway tunnel: stone lining with ribs, a gravel floor, drains, lamps, and the mouths with their names. The same for the old tunnels and for those you build.
const Kit = preload("res://game/kit.gd")
const RW := 2.72; const SPR := 3.1; const RISE := 2.86; const LOW := -.72; const STEP := 36.0      # half width, height where the arch begins, arch, floor, metres between lamps
static var mats := {}
static func lining(len: float, s0: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); if not mats.has("sh"): mats.sh = load("res://shaders/bore.gdshader")
	m.shader = mats.sh; m.set_shader_parameter("tex", load("res://tex/mat_arr.jpg")); m.set_shader_parameter("grime", load("res://tex/grime.png")); m.set_shader_parameter("len", len); m.set_shader_parameter("gap", STEP); m.set_shader_parameter("first", s0); return m
static func first_lamp(len: float) -> float: return fposmod(len * .5, STEP)      # evenly placed about the middle
static func build(fr: Callable, a: float, b: float, w: Array, name: String) -> Array:      # fr(s) -> the rails at s; the piece a..b of the tunnel w
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var seg := 14; var prof := [Vector2(RW, LOW)]; for i in seg + 1: prof.append(Vector2(cos(PI * i / seg) * RW, SPR + sin(PI * i / seg) * RISE))
	prof.append(Vector2(-RW, LOW)); var k := maxi(2, int((b - a) / 4.0)); var len: float = w[1] - w[0]; var m := prof.size()
	for i in k + 1:
		var s: float = lerpf(a, b, float(i) / k); var t: Transform3D = fr.call(s); var v := 0.0; var in_: float = s - w[0]
		for j in m:
			var q: Vector2 = prof[j]; if j > 0: v += q.distance_to(prof[j - 1])
			var n: Vector2 = (Vector2(0, 2.4) - q).normalized(); if q.y <= SPR: n = Vector2(-signf(q.x), 0)
			st.set_color(Color(0, 0, 0)); st.set_normal(t.basis * Vector3(0, n.y, n.x)); st.set_uv(Vector2(in_, v)); st.set_uv2(q); st.add_vertex(t * Vector3(0, q.y, q.x))
		for z in [-RW, -1.9, 1.9, RW]: st.set_color(Color(1, 0, 0)); st.set_normal(t.basis.y); st.set_uv(Vector2(in_, z)); st.set_uv2(Vector2(z, LOW)); st.add_vertex(t * Vector3(0, LOW + (.10 if absf(z) < 2.0 else 0.0), z))
	var r := m + 4
	for i in k:
		for j in m - 1: var o := i * r + j; for q in [o, o + r, o + 1, o + 1, o + r, o + r + 1]: st.add_index(q)
		for j in 3: var o := i * r + m + j; for q in [o, o + r, o + 1, o + 1, o + r, o + r + 1]: st.add_index(q)
	# ribs: a ring of bigger stones that stands out of the wall
	var base := (k + 1) * r; var s1: float = w[0] + 1.4
	while s1 < b:
		if s1 >= a:
			var R := [fr.call(s1 - .32), fr.call(s1 + .32)]; var d := .17
			for j in m:
				var q: Vector2 = prof[j]; var n: Vector2 = (Vector2(0, 2.4) - q).normalized(); if q.y <= SPR: n = Vector2(-signf(q.x), 0)
				var q2: Vector2 = q + n * d
				for e in 2: var t: Transform3D = R[e]; var ax: Vector3 = t.basis.x * (-1.0 if e == 0 else 1.0); for h in [[q, ax], [q2, ax], [q2, t.basis * Vector3(0, n.y, n.x)]]: st.set_color(Color(0, 1, 0)); st.set_normal(h[1]); st.set_uv(Vector2(s1 - w[0] + (.32 if e == 1 else -.32), j * .62 + (d if h[0] == q2 else 0.0))); st.set_uv2(h[0]); st.add_vertex(t * Vector3(0, h[0].y, h[0].x))
			for j in m - 1: for f in [[0, 1], [2, 5], [4, 3]]: var o: int = base + j * 6 + f[0]; var p: int = base + j * 6 + f[1]; for q in [o, p, o + 6, o + 6, p, p + 6]: st.add_index(q)
			base += m * 6
		s1 += 12.0
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 900.0; var l0 := first_lamp(len); mi.material_override = lining(len, l0); var out := [mi]
	# lamps on the wall
	var L := SurfaceTool.new(); L.begin(Mesh.PRIMITIVE_TRIANGLES); var any := false; var s: float = w[0] + l0
	while s < b:
		if s >= a: any = true; var t: Transform3D = fr.call(s); _lamp(L, t * Transform3D(Basis(), Vector3(0, 2.55, RW - .16)))
		s += STEP
	if any: var lm := MeshInstance3D.new(); lm.mesh = L.commit(); lm.material_override = _glow(); lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; lm.visibility_range_end = 500.0; out.append(lm)
	for e in [[a <= w[0] + 1.01, w[0], 1.0], [b >= w[1] - 1.01, w[1], -1.0]]:
		if not e[0]: continue
		var t: Transform3D = fr.call(e[1]); var x: Vector3 = Vector3(t.basis.x.x, 0, t.basis.x.z).normalized() * e[2]; var z := x.cross(Vector3.UP).normalized()
		var p := Kit.model("portal"); p.transform = Transform3D(Basis(x, Vector3.UP, z), t.origin); Kit.sign_text(p, name, Color(.13, .11, .09), Color(.52, .47, .38), 3.0 / .9); out.append(p)
		for g in p.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 1100.0
	return out
static func _glow() -> Material:
	if not mats.has("lamp"): var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.emission_enabled = true; m.emission = Color(1, .62, .28); m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY; m.emission_energy_multiplier = 2.6; m.roughness = .9; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mats.lamp = m
	return mats.lamp
static func _lamp(st: SurfaceTool, t: Transform3D) -> void:      # a bracket, a tin roof and the burning glass
	for q in [[Vector3(0, .24, .10), Vector3(.05, .05, .30), Color(.05, .045, .04)], [Vector3(0, .19, 0), Vector3(.22, .05, .22), Color(.05, .045, .04)], [Vector3(0, .03, 0), Vector3(.13, .25, .13), Color(1, .80, .46)], [Vector3(0, -.12, 0), Vector3(.18, .05, .18), Color(.05, .045, .04)]]:
		for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
			for c in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]: st.set_color(q[2]); st.set_normal(t.basis * f[0]); st.add_vertex(t * (q[0] + (f[0] + f[1] * c[1] + f[2] * c[0]) * q[1] * .5))
