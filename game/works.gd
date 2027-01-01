extends Node3D
# Tunnels and timber trestles on every line outside the old valley works, built as you come near.
const Kit = preload("res://game/kit.gd")
const Bore = preload("res://game/bore.gd")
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
	var L: Dictionary = world.land.lines[id]; var nm: String = Bore_name(id, w); var out: Array = Bore.build(func(s): return world.land.frame(id, s), a + (1.0 if a == w[0] else 0.0), b - (1.0 if b == w[1] else 0.0), w, nm); for m in out: add_child(m)
	return out
func Bore_name(id: String, w: Array) -> String:      # your own carry your name, the old ones the place they lead to
	var L: Dictionary = world.land.lines[id]; var yr: int = 1871 + absi(hash(id + str(int(w[0])))) % 11
	if not id in ["south", "north", "east"]: return "%s TUNNEL" % String(world.get_meta("me", "HARLAN")).to_upper()
	var nn := ""; var best := 1e9; for q in L.stops: var d: float = absf(float(q.s) - (w[0] + w[1]) * .5); if d < best: best = d; nn = String(q.get("name", "")) if q.has("name") else String(world.towns.T.get(q.id, {}).get("name", ""))
	return ("%s TUNNEL  %d" % [nn.to_upper(), yr]).strip_edges()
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
