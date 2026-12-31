extends RefCounted
# Lines you design yourself: stakes in the ground become a surveyed line. Finds the bends, slopes, cuttings, banks, bridges and tunnels, says what it costs and where it hurts.
var world
func _init(w) -> void: world = w
func ground(x: float, z: float) -> float: return world.land.ground(x, z)
static func smooth(A: PackedVector2Array, sig: float) -> PackedVector2Array:       # ends stay where they are, and keep their direction
	var n := A.size(); var r := int(sig * 2.6); if r < 1: return A
	var K := PackedFloat32Array(); var s := 0.0
	for i in range(-r, r + 1): var k := exp(-.5 * pow(i / sig, 2.0)); K.append(k); s += k
	var B := PackedVector2Array(); B.resize(n)
	for i in n:
		var v := Vector2.ZERO
		for j in range(-r, r + 1):
			var k := i + j; var q: Vector2 = A[k] if k >= 0 and k < n else (A[0] * 2.0 - A[mini(-k, n - 1)] if k < 0 else A[n - 1] * 2.0 - A[maxi(0, 2 * n - 2 - k)]); v += q * K[j + r]
		B[i] = v / s
	return B
static func resample(A: PackedVector2Array, step: float) -> PackedVector2Array:
	var B := PackedVector2Array([A[0]]); var left := step
	for i in A.size() - 1:
		var a := A[i]; var b := A[i + 1]; var d := a.distance_to(b)
		while d >= left and d > 0.0: a = a.lerp(b, left / d); B.append(a); d = a.distance_to(b); left = step
		left -= d
	if B[B.size() - 1].distance_to(A[A.size() - 1]) > step * .4: B.append(A[A.size() - 1])
	return B
static func bend(A: PackedVector2Array, i: int, k: int, step: float) -> float:
	if i < k or i + k >= A.size(): return 0.0
	return absf((A[i] - A[i - k]).angle_to(A[i + k] - A[i])) / (k * step)
# start: a station on some route. stakes: [[x, z], ...]. grade: the steepest slope allowed, .012 to .035
func plan(from: Dictionary, stakes: Array, grade: float, end_id: String) -> Dictionary:
	var R: Dictionary = world.routes[from.route]; var tr = R.track; var first := Vector2(stakes[0][0], stakes[0][1]); var best := {}
	for d in [1, -1]:            # leave the station whichever way points better
		var js: float = from.s + d * 215.0; if js < 20.0 or js > tr.length - 20.0: continue
		var f: Transform3D = tr.frame(js, d); var v := Vector2(f.basis.x.x, f.basis.x.z).normalized(); var o := Vector2(f.origin.x, f.origin.z); var a := absf(v.angle_to(first - o)); if best.is_empty() or a < best.a: best = {a = a, d = d, s = js, o = o, v = v, y = f.origin.y}
	if best.is_empty(): return {ok = false, why = ["There is no room to leave this station."]}
	var A := PackedVector2Array([best.o, best.o + best.v * 60.0]); var last := Vector2(stakes[-1][0], stakes[-1][1])
	for q in stakes: var p := Vector2(q[0], q[1]); if p.distance_to(A[A.size() - 1]) > 30.0: A.append(p)
	if A.size() < 3: return {ok = false, why = ["Plant a few stakes along the way first."]}
	var pre := (A[A.size() - 1] - A[A.size() - 2]).normalized(); A[A.size() - 1] = last; A.append(last + pre * 190.0)            # room for the station at the end
	var step := 10.0; var B := resample(A, step); var B0 := B.duplicate(); var tight := 0.0; var sig := 5.0
	for it in 4:
		B = smooth(B0, sig); B[0] = best.o; B[1] = best.o + best.v * step; B = resample(B, step); tight = 0.0; for i in range(3, B.size() - 3): tight = maxf(tight, bend(B, i, 3, step))
		if tight < 1.0 / 260.0: break
		sig *= 1.6
	var why := []; var spots := []
	for i in range(3, B.size() - 3): if bend(B, i, 3, step) > 1.0 / 190.0: if spots.is_empty() or spots[-1][1] != "bend" or B[i].distance_to(spots[-1][0]) > 350.0: spots.append([B[i], "bend", "Sharp bend, %d m across" % int(1.0 / bend(B, i, 3, step))])
	# heights: follow the ground, but never steeper than allowed; flat at both stations
	var n := B.size(); var g := PackedFloat32Array(); g.resize(n); var y := PackedFloat32Array(); y.resize(n); for i in n: g[i] = ground(B[i].x, B[i].y)
	var flat := 34; var ye := 0.0; for i in range(n - flat, n): ye += g[i] / flat
	for i in n: y[i] = maxf(g[i], _water(B[i]) + 4.5)
	for i in range(n - flat, n): y[i] = ye + .3
	for i in 5: y[i] = best.y
	var up := y.duplicate(); var lo := y.duplicate(); var m := grade * step
	for i in range(1, n): up[i] = maxf(up[i], up[i - 1] - m); lo[i] = minf(lo[i], lo[i - 1] + m)
	for i in range(n - 2, -1, -1): up[i] = maxf(up[i], up[i + 1] - m); lo[i] = minf(lo[i], lo[i + 1] + m)
	for i in n: y[i] = (up[i] + lo[i]) * .5
	for it in 3:
		for i in 5: y[i] = best.y
		for i in range(n - flat, n): y[i] = ye + .3
		for i in range(1, n): y[i] = clampf(y[i], y[i - 1] - m, y[i - 1] + m)
		if it < 2: for i in range(n - 2, -1, -1): y[i] = clampf(y[i], y[i + 1] - m, y[i + 1] + m)
		var z := y.duplicate(); for i in range(3, n - 3): z[i] = (y[i - 3] + y[i - 2] + y[i - 1] + y[i] + y[i + 1] + y[i + 2] + y[i + 3]) / 7.0
		y = z
	# what it takes
	var c := {track = 0.0, dig = 0.0, bridge = 0.0, tunnel = 0.0, land = 0.0}; var tun := 0.0; var brg := 0.0; var mxg := 0.0; var run := ""; var rl := 0; var L := (n - 1) * step; var climb := 0.0
	for i in n:
		var dh := y[i] - g[i]; var wet: bool = world.land.in_river(B[i].x, B[i].y) > 0.0 or g[i] < -.4; var k := "tunnel" if dh < -15.0 else ("bridge" if dh > 9.0 or wet else "")
		if i > 0: mxg = maxf(mxg, absf(y[i] - y[i - 1]) / step); climb += maxf(0.0, y[i] - y[i - 1])
		if k == "tunnel": c.tunnel += 24.0 * step; tun += step
		elif k == "bridge": c.bridge += (10.0 + absf(dh) * .8) * step; brg += step
		else: c.dig += absf(dh) * (7.0 + absf(dh) * 1.3) * step * .012
		if k != run:
			if run != "" and rl > 3: spots.append([B[i - rl / 2], run, "%s, %d m" % [run.capitalize(), rl * int(step)]])
			run = k; rl = 0
		rl += 1
		if k == "" and absf(dh) > 7.5 and (spots.is_empty() or B[i].distance_to(spots[-1][0]) > 500.0): spots.append([B[i], "cut" if dh < 0 else "bank", "%s, %d m" % ["Deep cutting" if dh < 0 else "High bank", int(absf(dh))]])
	var own := owners(B, step); c.track = L * .42; c.land = 0.0; for o in own: c.land += o.price
	var total := 0.0; for k in c: c[k] = roundf(c[k]); total += c[k]
	if tight > 1.0 / 150.0: why.append("A bend is too sharp. Give it more room.")
	if L < 900.0: why.append("That's hardly a line. It should be at least a kilometre.")
	var P := PackedFloat32Array(); var fine := B; var tot := int(L / 2.0) + 1; P.resize(tot * 3)
	for i in tot:
		var u := i * 2.0 / step; var a := mini(int(u), n - 2); var t := u - a; var p0 := fine[maxi(0, a - 1)]; var p1 := fine[a]; var p2 := fine[a + 1]; var p3 := fine[mini(n - 1, a + 2)]; var q := p1.cubic_interpolate(p2, p0, p3, t); P[i * 3] = q.x; P[i * 3 + 2] = q.y; P[i * 3 + 1] = cubic_interpolate(y[a], y[a + 1], y[maxi(0, a - 1)], y[mini(n - 1, a + 2)], t)
	return {ok = why.is_empty(), why = why, P = P, js = best.s, dir = best.d, cost = c, total = total, spots = spots, L = L, tun = tun, brg = brg, grade = mxg, climb = climb, y = y, g = g, B = B, radius = 1.0 / maxf(tight, .0001), owners = own, days = maxi(1, int(ceilf(L / 1600.0 + tun / 120.0 + brg / 180.0))), from = from.id, route = from.route, end = end_id}
func _water(p: Vector2) -> float:
	var best := -999.0; for q in world.land.rivers.get(world.land.ck(p.x, p.y), []): var d: Vector2 = world.land._seg(p.x, p.y, q[0], q[1], q[2], q[3]); if d.x < q[4] * .5 + 8.0: best = maxf(best, lerpf(q[5], q[6], d.y))
	return best

# whose fields does it cross: real people from the nearest place, and empty government land
func owners(B: PackedVector2Array, step: float) -> Array:
	var life = world.get_parent().st.life; var out := {}
	for i in range(12, B.size() - 20):
		var c := Vector2i(int(floorf(B[i].x / 1700.0)), int(floorf(B[i].y / 1700.0))); if out.has(c): out[c].m += step; continue
		var h := absi(hash(c)); var best := ""; var bd := 1e18
		for q in life.places: var d := Vector2(q.x, q.z).distance_squared_to(B[i]); if d < bd: bd = d; best = q.id
		var L: Array = life.here(best).filter(func(P): return life.age(P) > 21.0); var g: bool = sqrt(bd) > 4200.0 or h % 5 == 0 or L.is_empty()
		out[c] = {m = step, who = "" if g else L[h % L.size()].id, town = best, x = B[i].x, z = B[i].y, price = 0.0, no = false}
	var R := []
	for c in out:
		var o: Dictionary = out[c]; if o.m < 60.0: continue
		if o.who == "": o.price = roundf(o.m * .04)
		else:
			var P: Dictionary = life.D.p[o.who]; var k: float = 1.15 + P.n[3] * .8 - P.n[1] * .3; k *= .0 if P.sp == "me" or "me" in P.par or P.u > 62.0 else (.45 if P.u > 28.0 else (1.0 if P.u > -10.0 else 2.2)); o.price = roundf(o.m * .22 * k); o.no = P.u < -30.0 or (P.n[4] > .86 and P.u < 20.0)
		R.append(o)
	return R
