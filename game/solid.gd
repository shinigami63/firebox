extends RefCounted
# What you can't walk through: carts, posts, barrels, wagons on the siding, tree trunks, rocks. And the shape of a station platform.
static var C := {}           # 8 m cell -> [[x, z, ux, uz, half length, half width, bottom, top, solid all the way up]]
static var own := {}         # who put it there -> its entries, so it can be taken away again
static func clear() -> void: C.clear(); own.clear(); raw.clear(); idx.clear()
static func add(key, t: Transform3D, x0: float, z0: float, x1: float, z1: float, y0: float, y1: float, hard := true) -> void:
	var c := t * Vector3((x0 + x1) * .5, 0, (z0 + z1) * .5); var u := Vector2(t.basis.x.x, t.basis.x.z).normalized(); var e := [c.x, c.z, u.x, u.y, absf(x1 - x0) * .5, absf(z1 - z0) * .5, c.y + y0, c.y + y1, hard]
	var R := Vector2(e[4], e[5]).length() + .6; var L: Array = own.get(key, [])
	for i in range(int(floorf((c.x - R) / 8.0)), int(floorf((c.x + R) / 8.0)) + 1): for j in range(int(floorf((c.z - R) / 8.0)), int(floorf((c.z + R) / 8.0)) + 1):
		var k := Vector2i(i, j); if not C.has(k): C[k] = []
		C[k].append(e); L.append([k, e])
	own[key] = L
static func drop(key) -> void:
	for q in own.get(key, []): if C.has(q[0]): C[q[0]].erase(q[1])
	own.erase(key)
static func hit(x: float, z: float, r: float, y: float) -> float:        # INF = no way through, otherwise the height of what you would stand on, or -INF for nothing there
	var top := -INF
	for e in C.get(Vector2i(int(floorf(x / 8.0)), int(floorf(z / 8.0))), []):
		if e[6] > y + 1.7 or e[7] < y - .6: continue
		var dx: float = x - e[0]; var dz: float = z - e[1]; var a := maxf(0.0, absf(dx * e[2] + dz * e[3]) - e[4]); var b := maxf(0.0, absf(-dx * e[3] + dz * e[2]) - e[5]); if a * a + b * b > r * r: continue
		if e[8]:
			if e[7] > y + .12: return INF
		else: top = maxf(top, e[7])
	return INF if trunk(x, z, r) else top
# ---------- trees and rocks, sorted into small squares the first time you walk near them
static var raw := {}         # 128 m square -> {kind -> instance buffer, 16 numbers a tree}
static var idx := {}         # 128 m square -> {4 m cell -> [x, z, radius, ...]}
static func plant(k: Vector2i, f: String, B: PackedFloat32Array) -> void:
	if not raw.has(k): raw[k] = {}
	raw[k][f] = B; idx.erase(k)
static func fell(k: Vector2i) -> void: raw.erase(k); idx.erase(k)
static func trunk(x: float, z: float, r: float) -> bool:
	var k := Vector2i(int(floorf(x / 128.0)), int(floorf(z / 128.0))); if not raw.has(k): return false
	if not idx.has(k):
		var I := {}
		for f in raw[k]:
			var B: PackedFloat32Array = raw[k][f]; var w := 12 if f == "rock" else 16
			for o in range(0, B.size(), w):
				var hh := B[o + 5]; var rr := clampf(hh * .019, .13, .36)
				if f == "rock": rr = sqrt(B[o] * B[o] + B[o + 8] * B[o + 8]) * rock_r; if rr < .35: continue
				elif hh < 3.6: continue
				var c := Vector2i(int(floorf(B[o + 3] / 4.0)), int(floorf(B[o + 11] / 4.0))); if not I.has(c): I[c] = []
				I[c].append(Vector3(B[o + 3], B[o + 11], rr))
		idx[k] = I
	var I2: Dictionary = idx[k]; var cx := int(floorf(x / 4.0)); var cz := int(floorf(z / 4.0))
	for i in range(cx - 1, cx + 2): for j in range(cz - 1, cz + 2):
		for t in I2.get(Vector2i(i, j), []): var a: float = t.x - x; var b: float = t.y - z; var q: float = t.z + r; if a * a + b * b < q * q: return true
	return false
static var rock_r := .85
# ---------- a platform: height above the rails at this point, or -INF where there is only ground
const STEPS := [13.0, -18.5]     # the two flights of steps down the back
static func plat(l: Vector3) -> float:
	var x := absf(l.x); if x > 71.2 or l.z < 1.72 or l.z > 11.2: return -INF
	if l.z < 8.95: return .57 if x <= 65.0 else (lerpf(.57, -.72, (x - 65.0) / 6.2) if l.z > 1.8 else -INF)
	for s in STEPS: if absf(l.x - s) < 1.5: return .57 - ceilf((l.z - 8.9) / .30) * .186
	return -INF
const POSTS := [[-49.6, 7.05], [-46.4, 7.05], [38.4, 7.05], [41.6, 7.05]]
const BLOCKS := [[20.7, 5.0, 28.3, 7.9], [30.2, 4.9, 33.8, 7.4]]
static func clutter(p: Vector2) -> bool:         # columns, lamps, benches, crates and the sign on it
	for q in POSTS: if p.distance_to(Vector2(q[0], q[1])) < .42: return true
	for i in 9: if p.distance_to(Vector2(-22.0 + i * 4.0, 4.15)) < .40: return true
	for x in [-58, -40, -28, 16, 28, 46, 58]: if p.distance_to(Vector2(x, 4.05)) < .40: return true
	for x in [-20, -14, 2, 8]: if absf(p.x - x) < 1.15 and p.y > 7.5: return true
	for b in BLOCKS: if p.x > b[0] and p.x < b[2] and p.y > b[1] and p.y < b[3]: return true
	return false
