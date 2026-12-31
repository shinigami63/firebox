extends RefCounted
# Longitudinal train dynamics: every vehicle is its own mass joined by slack couplers.
const GAP := 0.045
const K := 3.6e6
const C := 1.5e5
var veh: Array = []          # {kind,len,mass,s,v,front,rear,brake}
var dir := 1
var track                    # object with grade_at(s), length
var jolt := 0.0
var clank := 0.0
var max_force := 0.0
var drag := 0.0
var te2 := 0.0               # pull of a second engine, third vehicle in the train

func setup(kinds: Array, s_front: float, d: int, specs: Dictionary) -> void:
	veh.clear(); dir = d; var s := s_front; var i := 0
	for k in kinds:
		var q: Dictionary = specs[k.kind]
		if i == 0: s -= dir * float(q.front)
		else: s -= dir * (float(veh[i - 1].rear) + float(q.front))
		veh.append({kind = k.kind, mass = float(q.tare) + float(k.get("load", 0.0)), load = float(k.get("load", 0.0)), s = s, v = 0.0, front = float(q.front), rear = float(q.rear), ext = 0.0, sag = 0.0, g = k.get("g", ""), eng = k.get("eng", "loco")}); if k.kind == "loco": veh[-1].mass = float(load("res://game/steam.gd").TYPES.get(k.get("eng", "loco"), {mass = q.tare}).mass)
		i += 1

func speed() -> float: return veh[0].v if veh.size() else 0.0
func total_mass() -> float:
	var m := 0.0
	for q in veh: m += q.mass
	return m

func step(dt: float, te: float, brake: float, brake_k: float, hand := false) -> void:
	var n := veh.size(); if n == 0: return
	var sub := maxi(1, int(ceil(dt * 240.0))); var h := dt / sub
	var base := PackedFloat32Array(); base.resize(n)
	for i in n:
		var q: Dictionary = veh[i]
		base[i] = -q.mass * 9.81 * track.grade_at(q.s) * dir
	var v0: float = veh[0].v
	clank = 0.0; max_force = 0.0
	for _s in sub:
		var f := base.duplicate()
		f[0] += te
		if te2 != 0.0 and n > 3: f[2] += te2
		for i in range(1, n):
			var a: Dictionary = veh[i - 1]; var b: Dictionary = veh[i]
			var ext: float = b.ext; var rel: float = a.v - b.v
			ext += rel * h
			var fc := 0.0
			if ext > GAP: fc = K * (ext - GAP) + C * rel; fc = maxf(fc, 0.0)
			elif ext < -GAP: fc = K * (ext + GAP) + C * rel; fc = minf(fc, 0.0)
			var was: float = b.ext
			if (absf(was) <= GAP) and absf(ext) > GAP and absf(rel) > 0.03: clank = maxf(clank, absf(rel))
			b.ext = ext; f[i - 1] -= fc; f[i] += fc; max_force = maxf(max_force, absf(fc))
		for i in n:
			var q: Dictionary = veh[i]; var v: float = q.v; var m: float = q.mass; var t := m / 1000.0
			var res: float = t * (16.0 + 0.22 * absf(v) + track.curve_at(q.s) * 7000.0 * 9.81 / 10.0) + (2.6 if i == 0 else 0.55) * v * v
			if i == 0: res += 900.0 + drag
			res += brake * m * 9.81 * (0.115 if i > 0 else 0.095) * brake_k * lerpf(1.18, 0.9, clampf(absf(v) / 18.0, 0.0, 1.0))
			if hand: res += m * 0.6
			if absf(v) < 0.02 and absf(f[i]) <= res * 1.15 and absf(f[i]) < 1.0e9:
				q.v = move_toward(v, 0.0, h * 2.0)
			else:
				var nv: float = v + f[i] / m * h
				var dv: float = res / m * h
				q.v = nv - signf(nv) * minf(absf(nv), dv)
	for q in veh: q.s += dir * q.v * dt
	jolt = lerpf(jolt, (veh[0].v - v0) / maxf(dt, 0.001), 0.3)
