extends RefCounted
var P: PackedFloat32Array
var n := 0
var length := 0.0
func _init(path: String) -> void:
	if path != "": set_points(FileAccess.get_file_as_bytes(path).to_float32_array())
func set_points(p: PackedFloat32Array) -> void: P = p; n = P.size() / 3; length = (n - 1) * 2.0
func pos(s: float) -> Vector3:
	var u := clampf(s / 2.0, 0.0, n - 1.001); var i := int(u); var f := u - i; var a := i * 3
	return Vector3(lerpf(P[a], P[a + 3], f), lerpf(P[a + 1], P[a + 4], f), lerpf(P[a + 2], P[a + 5], f))
func frame(s: float, d := 1, half := 2.4) -> Transform3D:
	var a := pos(s + half * d); var b := pos(s - half * d)
	var x := (a - b).normalized(); var z := x.cross(Vector3.UP).normalized(); var y := z.cross(x)
	return Transform3D(Basis(x, y, z), pos(s) * 0.5 + (a + b) * 0.25)
func grade_at(s: float) -> float: return (pos(s + 6.0).y - pos(s - 6.0).y) / 12.0
func curve_at(s: float) -> float:
	var a := pos(s - 20.0); var b := pos(s); var c := pos(s + 20.0)
	return absf(Vector2(b.x - a.x, b.z - a.z).angle_to(Vector2(c.x - b.x, c.z - b.z))) / 20.0
func nearest(p: Vector3) -> float:
	var best := 1e18; var k := 0
	for i in range(0, n, 6):
		var d := Vector2(P[i * 3] - p.x, P[i * 3 + 2] - p.z).length_squared()
		if d < best: best = d; k = i
	return k * 2.0
