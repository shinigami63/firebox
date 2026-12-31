extends Node3D
# Tunnels and timber trestles on every line outside the old valley works, built as you come near.
const Kit = preload("res://game/kit.gd")
var world
var live := {}
var tick := 0.0
func update(dt: float, cam: Vector3, fast := false) -> void:
	tick -= dt; if tick > 0.0 and not fast: return
	tick = .4; var made := 0
	for id in world.land.lines:
		var L: Dictionary = world.land.lines[id]
		for kind in ["tunnels", "bridges"]:
			for w in L[kind]:
				var s: float = w[0]
				while s < w[1]:
					var e: float = minf(s + 240.0, w[1]); if w[1] - e < 60.0: e = w[1]
					var key := [id, kind, int(s)]; var p: Vector3 = world.land.frame(id, (s + e) * .5).origin; var d := Vector2(p.x - cam.x, p.z - cam.z).length(); var R: float = 700.0 if kind == "tunnels" else 1600.0
					if d < R and not live.has(key) and (made < 1 or fast): made += 1; live[key] = _tube(id, s, e, w) if kind == "tunnels" else _trestle(id, s, e)
					elif d > R + 300.0 and live.has(key): for n in live[key]: n.queue_free()
					if d > R + 300.0: live.erase(key)
					s = e
func drop(id: String) -> void:
	for k in live.keys(): if k[0] == id: for n in live[k]: n.queue_free()
	for k in live.keys(): if k[0] == id: live.erase(k)
func _show(st: SurfaceTool, far: float) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = Kit.outer; m.visibility_range_end = far; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON; add_child(m); return m
func _tube(id: String, a: float, b: float, w: Array) -> Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := maxi(2, int((b - a) / 5.0)); var seg := 14; var prof := [Vector2(2.72, -.75)]; for i in seg + 1: prof.append(Vector2(cos(PI * i / seg) * 2.72, 3.1 + sin(PI * i / seg) * 2.86))
	prof.append(Vector2(-2.72, -.75)); st.set_color(Color(.55, 14.5 / 32.0, 0)); var a1: float = a + (1.0 if a == w[0] else 0.0); var b1: float = b - (1.0 if b == w[1] else 0.0)
	for i in k + 1:
		var t: Transform3D = world.land.frame(id, a1 + (b1 - a1) * i / k)
		var v := 0.0
		for j in prof.size():
			var q: Vector2 = prof[j]; if j > 0: v += q.distance_to(prof[j - 1])
			var n: Vector2 = (Vector2(0, 2.4) - q).normalized(); st.set_normal(t.basis * Vector3(0, n.y, n.x)); st.set_uv(Vector2((a1 + (b1 - a1) * i / k - w[0]) * .22, v * .22)); st.add_vertex(t * Vector3(0, q.y, q.x))
	var m := prof.size(); for i in k: for j in m - 1: var o := i * m + j; for q in [o, o + m, o + 1, o + 1, o + m, o + m + 1]: st.add_index(q)
	var out := [_show(st, 900.0)]; var mt: ShaderMaterial = world.tun_mat.duplicate(); mt.set_shader_parameter("rng", Vector2(0, (w[1] - w[0]) * .22)); out[0].material_override = mt; out[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in [[a == w[0], a, 1.0], [b == w[1], b, -1.0]]:
		if not e[0]: continue
		var t: Transform3D = world._level(world.land.frame(id, e[1])); if e[2] < 0: t.basis = Basis(-t.basis.x, Vector3.UP, -t.basis.z)
		var p := Kit.model("portal"); p.transform = t; add_child(p); out.append(p); for g in p.find_children("*", "GeometryInstance3D", true, false): g.visibility_range_end = 1100.0
	return out
func _box(st: SurfaceTool, a: Vector3, b: Vector3, w: float, h: float, up := Vector3.UP) -> void:       # a beam from a to b
	var x := (b - a).normalized(); var z := x.cross(up).normalized() if absf(x.dot(up)) < .98 else x.cross(Vector3.RIGHT).normalized(); var y := z.cross(x)
	for f in [[y, z, h, w], [-y, -z, h, w], [z, -y, w, h], [-z, y, w, h]]:
		var o: Vector3 = f[0] * f[2] * .5; var s: Vector3 = f[1] * f[3] * .5; st.set_normal(f[0]); for q in [a + o - s, a + o + s, b + o + s, a + o - s, b + o + s, b + o - s]: st.add_vertex(q)
func _trestle(id: String, a: float, b: float) -> Array:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_color(Color(.85, 15.5 / 32.0, 0)); var n := maxi(1, int(roundf((b - a) / 6.0))); var pr := []
	for i in n + 1:
		var t: Transform3D = world._level(world.land.frame(id, a + (b - a) * i / n)); var top: float = t.origin.y - .95; var foot := []
		for z in [-3.6, -1.1, 1.1, 3.6]:
			var g: float = world.height(t.origin.x + t.basis.z.x * z, t.origin.z + t.basis.z.z * z) - .8; var h := maxf(.4, top - g); var lean: float = (h * .11) * signf(z) if absf(z) > 2.0 else 0.0
			var u: Vector3 = t * Vector3(0, -.95, z * .62); var d: Vector3 = t * Vector3(0, -.95 - h, z * .62 + lean); if i % 2 == 0 or h < 14.0 or true: _box(st, u, d, .34, .34, t.basis.x)
			foot.append([u, d, h])
		_box(st, t * Vector3(0, -.78, -2.9), t * Vector3(0, -.78, 2.9), .36, .36); var hh: float = foot[0][2]; var lv := int(hh / 6.0)
		for k in range(1, lv + 1): var f: float = k * 6.0 / hh; _box(st, foot[0][0].lerp(foot[0][1], f), foot[3][0].lerp(foot[3][1], minf(1.0, k * 6.0 / foot[3][2])), .22, .26)
		for k in lv: var f0: float = k * 6.0 / hh; var f1: float = (k + 1) * 6.0 / hh; _box(st, foot[0][0].lerp(foot[0][1], f0), foot[3][0].lerp(foot[3][1], f1), .10, .24, t.basis.x); _box(st, foot[3][0].lerp(foot[3][1], f0), foot[0][0].lerp(foot[0][1], f1), .10, .24, t.basis.x)
		if pr.size():
			var p: Transform3D = pr[0]; for z in [-1.7, -.75, .75, 1.7]: _box(st, p * Vector3(0, -.42, z), t * Vector3(0, -.42, z), .30, .42)
			for z in [-2.6, 2.6]: _box(st, p * Vector3(0, .95, z), t * Vector3(0, .95, z), .10, .12); _box(st, t * Vector3(0, -.2, z), t * Vector3(0, .98, z), .11, .11, t.basis.x)
			for j in 8: var c := p.interpolate_with(t, (j + .5) / 8.0); _box(st, c * Vector3(0, -.17, -2.75), c * Vector3(0, -.17, 2.75), .66, .08)
			if i % 2 == 0 and pr[1][0][2] > 7.0 and foot[0][2] > 7.0: for z in [0, 3]: _box(st, pr[1][z][0], foot[z][0].lerp(foot[z][1], 6.0 / foot[z][2]), .1, .24, t.basis.z); _box(st, pr[1][z][0].lerp(pr[1][z][1], 6.0 / pr[1][z][2]), foot[z][0], .1, .24, t.basis.z)
		pr = [t, foot]
	return [_show(st, 1900.0)]
