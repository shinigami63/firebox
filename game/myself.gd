extends Folk
# The player's own body. The feet are planted on the ground and stay there until they are lifted, at any speed and in any direction; the knees follow. The upper body is the captured one.
# Use it with: const Myself = preload("res://game/myself.gd")      (no class_name: a name that is new in an update is not known on phones with an older app)
# Myself.act("eat"|"drink"|"sleep"|"wash"|"sit", at, secs, done): at = where. For sit and eat the floor under the chair, for drink and wash the floor to stand on, +z is where he faces; for sleep the middle of the mattress top, +z from the pillow to the feet. null = where he is
# Myself.portrait(size): him on a turntable, for a page
static var me                    # the one in the world now, or null
const Street = preload("res://game/street.gd")
const Kit = preload("res://game/kit.gd")
var mode := "foot"               # foot, ride, cab, still
var B := {}                      # bone name -> index
var lg := []                     # both legs: bones, lengths, resting frames
var hipr := Transform3D(); var hipy := .94; var ak := .08; var LL := .86      # resting hips, height of the ankle, length of a leg
var fe := [{}, {}]               # both feet: pos (world, on the ground under the ankle), yaw (world), up, q, from, fy, pitch
var ph := 0.0                    # where in the stride: 0 = the left heel comes down
var sp := 0.0; var vs := Vector3.ZERO; var last_p := Vector3.INF; var moving := false; var rest_t := 0.0
var ground: Callable             # height of the floor at a point of the world
var H := 0.0; var run := 0.0; var mw := 0.0; var it := randf() * 9.0; var lean := 0.0; var twist := 0.0; var bankx := 0.0; var last_yaw := 0.0
var air := false; var air_t := 0.0; var vy := 0.0; var squash := 0.0; var squash_to := 0.0; var crouch := 0.0
var loc := [Vector3.ZERO, Vector3.ZERO]; var lyaw := [0.0, 0.0]; var lpit := [0.0, 0.0]; var lknee := [0.0, 0.0]      # where the feet really are now, seen from the body
var want := []                   # when he doesn't walk: [left ankle, right ankle, height of the hips, hips forward, knees apart, pitch of the feet]
var wk := 1.0                    # how quickly he gets into it
var tk_i := {}; var tk_w := {}; var ci: Animation; var cw: Animation
var climb := {}                  # t, edge (world), n (world), up
var doing := ""; var do_t := 0.0; var do_s := 0.0; var do_cb: Callable; var do_at = null; var do_from := Transform3D(); var things := []; var do_cut := false      # do_cut: the place is further off, so he is simply there
var gait_arm := 1.0              # 0 when the hands hold something while walking
var glance := 0.0; var glance_t := 6.0; var nod := 0.0
var rider                        # the horse under him
var mount_t := 1.0; var mount_from := Transform3D(); var mount_side := 1.0; var getting := 0      # 1 up, -1 down
var cab = null                   # the train he drives
static func of(n: String):
	if not ResourceLoader.exists("res://people/%s.glb" % n): n = "hero"
	var f = new(); dress(f, n, "idle"); f._bones(); return f
func _bones() -> void:
	for i in sk.get_bone_count(): B[sk.get_bone_name(i)] = i
	hipr = sk.get_bone_global_rest(B.hips); hipy = hipr.origin.y; ak = minf(sk.get_bone_global_rest(B["foot.L"]).origin.y, sk.get_bone_global_rest(B["foot.R"]).origin.y); H = hipy
	for e in [".L", ".R"]:
		var b1: int = B["leg1" + e]; var b2: int = B["leg2" + e]; var b3: int = B["foot" + e]; var g1 := sk.get_bone_global_rest(b1); var g2 := sk.get_bone_global_rest(b2); var g3 := sk.get_bone_global_rest(b3); var d1 := (g2.origin - g1.origin).normalized(); var d2 := (g3.origin - g2.origin).normalized()
		lg.append({b1 = b1, b2 = b2, b3 = b3, o = hipr.affine_inverse() * g1.origin, l1 = g1.origin.distance_to(g2.origin), l2 = g2.origin.distance_to(g3.origin), k1 = _fr(d1, Vector3.BACK).inverse() * g1.basis.orthonormalized(), k2 = _fr(d2, Vector3.BACK).inverse() * g2.basis.orthonormalized(), r3 = g3.basis.orthonormalized(), x = absf(g1.origin.x)})
	LL = lg[0].l1 + lg[0].l2; skirt = 1.0 if who in SKIRTS else 0.0; ci = ap.get_animation("talk"); cw = ap.get_animation("walk")
	for q in [[ci, tk_i], [cw, tk_w]]:
		for t in q[0].get_track_count(): if q[0].track_get_type(t) == Animation.TYPE_ROTATION_3D: var b := sk.find_bone(String(q[0].track_get_path(t)).get_slice(":", 1)); if b >= 0: q[1][b] = t
	for i in 2: fe[i] = {pos = Vector3.ZERO, yaw = 0.0, up = false, q = 0.0, from = Vector3.ZERO, fy = 0.0, to = Vector3.ZERO, pitch = 0.0, t = 0.0}
	for b in sk.get_bone_count(): sk.set_bone_pose_position(b, sk.get_bone_rest(b).origin)
static func _fr(d: Vector3, p: Vector3) -> Basis: var z := (p - d * p.dot(d)).normalized(); return Basis(d.cross(z), d, z)
func lat() -> float: return lg[0].x * lerpf(.86, .45, run)
func fwd() -> Vector3: return Vector3(sin(rotation.y), 0, cos(rotation.y))
func home(i: int) -> Vector3: var s := 1.0 if i == 0 else -1.0; var r := Vector3(cos(rotation.y), 0, -sin(rotation.y)); return global_position + r * s * (lat() + .012) + fwd() * (.035 if i == 0 else -.03)
func stand_here() -> void:       # put down somewhere: both feet where they belong
	for i in 2: fe[i].pos = _floor(home(i)); fe[i].yaw = rotation.y + (.11 if i == 0 else -.11); fe[i].up = false; fe[i].pitch = 0.0; fe[i].q = 0.0
	last_p = global_position; vs = Vector3.ZERO; sp = 0.0; moving = false; air = false; H = hipy - .02
func _floor(p: Vector3) -> Vector3:
	var y := global_position.y; if ground.is_valid(): var g: float = ground.call(p); if absf(g - y) < .48: y = g
	return Vector3(p.x, y, p.z)
static func toe(p: float, D: float, r: float, k: float) -> float:       # how the foot is tipped through the stride. Toes up is positive
	var th := lerpf(.36, .10, r) * k; var to := lerpf(-.84, -1.0, r) * k
	if p < D: var s := p / D; return lerpf(th, 0.0, smoothstep(0.0, .20, s)) if s < .3 else lerpf(0.0, to, pow(smoothstep(lerpf(.60, .45, r), 1.06, s), 1.15) / pow(smoothstep(lerpf(.60, .45, r), 1.06, 1.0), 1.15))
	var q := (p - D) / (1.0 - D); return lerpf(to, th, smoothstep(.0, lerpf(.86, .95, r), q))
func roll(pitch: float, i: int) -> Vector3:      # from the spot on the ground to the ankle: over the heel, or over the ball of the foot
	var c := -.050 if pitch > 0.0 else .125 * LL / .86; var z := -c; var y := ak; return Vector3(0, z * sin(pitch) + y * cos(pitch), z * cos(pitch) - y * sin(pitch) + c)
func _walk_feet(dt: float) -> void:
	var P := global_position; var dv := P - last_p; dv.y = 0.0; var fast := last_p == Vector3.INF or dv.length() > maxf(.9, dt * 14.0) or absf(P.y - last_p.y) > 1.6
	if fast: stand_here(); dv = Vector3.ZERO
	last_p = P; var d1 := maxf(dt, .001); vs = vs.lerp(dv / d1, 1.0 - exp(-dt * 16.0)); sp = vs.length(); var was := moving; moving = sp > (.10 if moving else .16) and not air
	run = lerpf(run, smoothstep(2.15, 2.9, sp) if not air else run, minf(1.0, dt * 9.0)); var S := lerpf(.46 + .66 * sp - .06 * sp * sp, 1.05 + .43 * sp, run) * LL / .86; S = maxf(S * (1.0 - .16 * skirt * run), .40); var D := lerpf(lerpf(.66, .59, clampf(sp / 2.0, 0, 1)), .37, run); var dir := vs / maxf(sp, .001); var back := dir.dot(fwd()) < -.35; if back: S *= .8
	var k := clampf(sp / 1.25, .25, 1.0)
	if moving and not was:       # the foot that is further behind goes first
		var i := 0 if (fe[0].pos - fe[1].pos).dot(dir) < 0.0 else 1; if fe[0].up: i = 0
		elif fe[1].up: i = 1
		ph = fposmod(D + .5 * i, 1.0)
	if moving: ph = fposmod(ph + dv.length() / S, 1.0)
	var r := Vector3(cos(rotation.y), 0, -sin(rotation.y)); var any: bool = fe[0].up or fe[1].up
	for i in 2:
		var F: Dictionary = fe[i]; var s := 1.0 if i == 0 else -1.0; var p := fposmod(ph + .5 * i, 1.0); var tp := 0.0; var ty: float = rotation.y + s * lerpf(.10, .02, run)
		if moving:
			tp = toe(p, D, run, k * (1.0 - .35 * skirt * run)); if back: tp *= -.5 if p < D else .6
			if p < D and F.up and F.q > .55: F.up = false; F.pos = F.to; F.yaw = ty
			elif p < D and F.up:
				F.q = minf(1.0, F.q + dt * 5.0); if F.q > .97: F.up = false; F.pos = F.to
			elif p >= D:
				if not F.up: F.up = true; F.q = 0.0; F.from = F.pos; F.fy = F.yaw; F.t = 0.0; F.to = F.pos
				var q := (p - D) / (1.0 - D); F.q = maxf(F.q, q) if q > F.q - .5 else 1.0; var left: float = (1.0 - F.q) * (1.0 - D) * S / sp
				if F.q < .92: F.to = _floor(P + vs * left + dir * D * S * lerpf(.455, .40, run) + r * s * lat())
			elif not F.up:      # a foot left too far behind by a sharp turn comes along early
				var o: Vector3 = F.pos - P; o.y = 0.0; if o.length() > maxf(S * D * .5, .24) + .12 and not fe[1 - i].up: F.up = true; F.q = 0.0; F.from = F.pos; F.fy = F.yaw; F.to = _floor(home(i))
		elif F.up:
			F.q = minf(1.0, F.q + dt / .30); if F.q < .8: F.to = _floor(home(i))
			tp = F.pitch * .6 if F.q < .4 else 0.0
			if F.q >= 1.0: F.up = false; F.pos = F.to; F.yaw = ty
		elif not any:
			var e: float = Vector2(F.pos.x - home(i).x, F.pos.z - home(i).z).length() + absf(angle_difference(F.yaw, ty)) * .22; var o: Dictionary = fe[1 - i]; var e2: float = Vector2(o.pos.x - home(1 - i).x, o.pos.z - home(1 - i).z).length() + absf(angle_difference(o.yaw, rotation.y - s * .10)) * .22
			if e > .10 and e >= e2: F.up = true; F.q = 0.0; F.from = F.pos; F.fy = F.yaw; F.to = home(i); any = true
		F.pitch = lerpf(F.pitch, tp, 1.0 - exp(-dt * 38.0))
		var w: Vector3 = F.pos; var y: float = F.yaw; var up := 0.0
		if F.up:
			var q: float = F.q; var e := q * q * (3.0 - 2.0 * q); w = F.from.lerp(F.to, e); var hi: float = F.to.y - F.from.y; w.y = F.from.y + hi * (smoothstep(.05, .55, q) if hi > 0.0 else smoothstep(.45, .97, q)); up = pow(sin(pow(q, .82) * PI), 1.0) * (lerpf(.045, .05, k) if moving else .05) + run * lerpf(.24, .075, skirt) * sin(pow(q, .72) * PI) * (1.0 - .35 * q) + (.06 * sin(q * PI) if absf(hi) > .08 else 0.0); y = lerp_angle(F.fy, ty, smoothstep(0.0, .8, q)); F.yaw = y if q >= 1.0 else F.yaw
		elif absf(angle_difference(y, rotation.y)) > .8:      # turned further than an ankle goes: he pivots on the ball of the foot
			F.yaw = lerp_angle(y, ty, minf(1.0, dt * 6.0)); var bl := Vector3(0, 0, .125 * LL / .86); F.pos += Basis(Vector3.UP, y) * bl - Basis(Vector3.UP, F.yaw) * bl; w = F.pos; y = F.yaw
		var ry := angle_difference(rotation.y, y); var o2: Vector3 = Basis(Vector3.UP, y) * roll(F.pitch, i); var a: Vector3 = Basis(Vector3.UP, -rotation.y) * (w + o2 + Vector3(0, up, 0) - P); if not F.up and Vector2(a.x - s * lg[i].x, a.z).length() > LL * .78:      # out of reach: lift it now
			F.up = true; F.q = .12; F.from = F.pos; F.fy = F.yaw; F.to = _floor(home(i))
		loc[i] = a; lyaw[i] = ry; lpit[i] = F.pitch; lknee[i] = ry * .6 + s * .03
func _air_feet(dt: float) -> void:       # off the ground: one knee up, the other leg trailing, then both reach for the ground
	air_t += dt; last_p = global_position; var f := clampf(-vy / 3.2, 0.0, 1.0); var k := minf(1.0, dt * (11.0 if air_t < .25 else 8.0)); var go := clampf(sp / 2.5, .15, 1.0)
	for i in 2:
		var s := 1.0 if i == 0 else -1.0; var t := Vector3(s * lat(), ak + lerpf(.24 if i == 0 else .15, .03, f), lerpf(.20 if i == 0 else -.24, .10 if i == 0 else -.07, f) * go)
		loc[i] = loc[i].lerp(t, k); lyaw[i] = lerpf(lyaw[i], s * .06, k); lpit[i] = lerpf(lpit[i], lerpf(-.15 if i == 0 else -.75, -.28, f), k); lknee[i] = s * .04
func land() -> void:
	air = false; squash_to = clampf(-vy * .038, .03, .20); for i in 2:
		var w: Vector3 = global_position + Basis(Vector3.UP, rotation.y) * Vector3(loc[i].x, 0, loc[i].z); fe[i].pos = _floor(w); fe[i].yaw = rotation.y + lyaw[i]; fe[i].up = false; fe[i].pitch = lpit[i] * .5
	last_p = global_position; if sp > .6: ph = .06; moving = true
func _climb_feet(dt: float) -> void:     # hands on the edge, one knee up on it, and the other leg after
	var t: float = climb.t; var hgt: float = climb.h; last_p = global_position; var inv := global_transform.affine_inverse(); var ed: Vector3 = inv * climb.edge; var top: Vector3 = inv * (climb.edge + climb.n * .20); var k := minf(1.0, dt * 24.0)
	var low: float = (inv * Vector3(global_position.x, climb.y0, global_position.z)).y + ak; var z0: float = minf(ed.z - .24, 0.0); var up: float = top.y + ak      # a foot goes over the edge only when it is higher than the edge, and no knee is pulled up past the hip
	var ay: float = minf(lerpf(low, up + .06 * (1.0 - smoothstep(.70, .80, t)), smoothstep(.03, .42, t)), H - .40); var by: float = minf(lerpf(low, up + .07 * (1.0 - smoothstep(.90, 1.0, t)), smoothstep(.50, .80, t)), H - .34)
	var a := Vector3(.12, ay, lerpf(z0, top.z + .06, smoothstep(up - .03, up + .03, ay) * smoothstep(.34, .66, t))); var b := Vector3(-.11, by, lerpf(z0 - .05, top.z, smoothstep(up - .03, up + .03, by) * smoothstep(.72, .96, t)))
	loc[0] = loc[0].lerp(a, k); loc[1] = loc[1].lerp(b, k); lpit[0] = lerpf(lpit[0], 0.0, k); lpit[1] = lerpf(lpit[1], -.7 * (1.0 - smoothstep(.7, 1.0, t)), k); lyaw[0] = lerpf(lyaw[0], .1, k); lyaw[1] = lerpf(lyaw[1], -.1, k); lknee[0] = .12; lknee[1] = -.05
func _leg(i: int, HP: Transform3D) -> void:
	var A: Dictionary = lg[i]; var S: Vector3 = HP * A.o; var to: Vector3 = loc[i] - S; var d := clampf(to.length(), absf(A.l1 - A.l2) + .03, (A.l1 + A.l2) * .9992); var n := to.normalized(); var ky: float = lknee[i]; var po := Vector3(sin(ky), .0, cos(ky)); if n.y > -.5: po = Vector3(sin(ky), .55, cos(ky) * .8).normalized()
	po = (po - n * po.dot(n)).normalized(); var x: float = (d * d + A.l1 * A.l1 - A.l2 * A.l2) / (2.0 * d); var hh := sqrt(maxf(0.0, A.l1 * A.l1 - x * x)); var K := S + n * x + po * hh; var W := S + n * d; var n1 := (K - S).normalized(); var n2 := (W - K).normalized()
	var B1: Basis = _fr(n1, po) * A.k1; var B2: Basis = _fr(n2, po) * A.k2; var B3: Basis = Basis(Vector3.UP, lyaw[i]) * Basis(Vector3.RIGHT, -lpit[i]) * A.r3
	sk.set_bone_pose_rotation(A.b1, (HP.basis.inverse() * B1).get_rotation_quaternion()); sk.set_bone_pose_rotation(A.b2, (B1.inverse() * B2).get_rotation_quaternion()); sk.set_bone_pose_rotation(A.b3, (B2.inverse() * B3).get_rotation_quaternion())
const LEGS := ["leg1.L", "leg2.L", "foot.L", "leg1.R", "leg2.R", "foot.R", "hips"]
func _torso(dt: float) -> void:          # the captured upper body: quiet when he stands, swinging when he walks
	it = fposmod(it + dt * .55, ci.length); var back := vs.dot(fwd()) < -.1; var wt := fposmod((-ph if back else ph) + .93, 1.0) * cw.length; var on := mode == "foot" and moving and not air and climb.is_empty(); mw = move_toward(mw, clampf(sp / 1.15, .35, 1.0) * gait_arm if on else 0.0, dt * (4.5 if on else 3.2)); var m := mw * mw * (3.0 - 2.0 * mw)
	for b in tk_i:
		var q := ci.rotation_track_interpolate(tk_i[b], it); if m > .001 and tk_w.has(b): q = q.slerp(cw.rotation_track_interpolate(tk_w[b], wt), m)
		sk.set_bone_pose_rotation(b, q)
func tick(dt: float) -> void:
	if B.is_empty() or not is_inside_tree(): return
	dt = minf(dt, .1); squash = lerpf(squash, squash_to, 1.0 - exp(-dt * 26.0)); squash_to = lerpf(squash_to, 0.0, 1.0 - exp(-dt * 7.0)); _doing(dt); _torso(dt); var bowd := 0.0; var hz := 0.0; var hx := 0.0; var tall := hipy - .006; var kn := LL * .996
	var yr := angle_difference(last_yaw, rotation.y) / maxf(dt, .001); last_yaw = rotation.y
	if not climb.is_empty(): _climb_feet(dt); cur = "idle"; var t: float = climb.t; bowd = .62 * smoothstep(0.0, .25, t) * (1.0 - smoothstep(.55, 1.0, t)); tall = hipy - .05 - .20 * smoothstep(.30, .55, t) * (1.0 - smoothstep(.62, 1.0, t)); hz = .05
	elif mode == "foot" and air: _air_feet(dt); cur = "walk"; tall = hipy - .05; bowd = .10
	elif mode == "foot":
		_walk_feet(dt); cur = "walk" if moving else "idle"; var c := ph * TAU * 2.0; var D := .37
		tall -= lerpf(.012, .045, run) * mw + squash + crouch * .20; if moving: tall += run * -.034 * cos(c - D * TAU) ; kn = LL * lerpf(.992, .975, run)
		bowd = run * .15 + crouch * .38 + squash * 1.5 + clampf(sp, 0.0, 2.0) * .012; hx = sin(it * .8 + 1.0) * .016 * (1.0 - mw) - .018 * sin(ph * TAU + .5) * mw * (1.0 - run); hz = -.02 * crouch - squash * .35
		bankx = lerpf(bankx, clampf(yr * sp * .012, -.14, .14), minf(1.0, dt * 6.0))
	elif want.size():
		cur = "idle"; var kk := 1.0 - exp(-dt * 9.0 * wk); last_p = Vector3.INF; for i in 2: loc[i] = loc[i].lerp(want[i], kk); var s := 1.0 if i == 0 else -1.0; lyaw[i] = lerpf(lyaw[i], s * want[4] * (.6 if mode != "ride" else .35), kk); lpit[i] = lerpf(lpit[i], want[5], kk); lknee[i] = lerpf(lknee[i], s * want[4], kk)
		tall = want[2]; hz = want[3]; bankx = lerpf(bankx, 0.0, kk)
	# the hips hang as high as the legs on the ground allow
	var hp := Vector3(hx, tall, hz); var HQ := Basis(hipr.basis)
	if mode == "foot" and not air:
		for i in 2:
			var up: bool = fe[i].up and climb.is_empty(); var w := 1.0 if not up else smoothstep(.55, 1.0, float(fe[i].q)); if not climb.is_empty(): w = 1.0
			var o: Vector3 = HQ * lg[i].o; var a: Vector3 = loc[i]; var hd := Vector2(a.x - hp.x - o.x, a.z - hp.z - o.z).length(); hd = minf(hd, kn * .9); hp.y = minf(hp.y, lerpf(tall, a.y + sqrt(kn * kn - hd * hd) - o.y, w))
		H = lerpf(H, hp.y, 1.0 - exp(-dt * 24.0)); hp.y = H
	elif mode == "foot" or not want.is_empty(): H = lerpf(H, hp.y, 1.0 - exp(-dt * 11.0 * wk)); hp.y = H
	# the hips turn and tip a little with every step
	var st := mw * (1.0 if climb.is_empty() else 0.0); var py := -.13 * cos(ph * TAU) * st * lerpf(1.0, 1.2, run); var pr := .050 * sin(ph * TAU + .2) * st * (1.0 - run * .5) + hx * .9 * (1.0 - st); var pt := bowd * .30 + run * .05
	HQ = Basis(Vector3.UP, py) * Basis(Vector3.BACK, pr - bankx * .5) * Basis(Vector3.RIGHT, pt) * HQ; sk.position.y = 0.0; lift = 0.0; lift_set = true; sk.set_bone_pose_position(B.hips, hp); sk.set_bone_pose_rotation(B.hips, HQ.get_rotation_quaternion())
	lean = lerpf(lean, bowd * .70, 1.0 - exp(-dt * 14.0)); var s1: int = B.spine1; var ch: int = B.chest
	sk.set_bone_pose_rotation(s1, Quaternion(Vector3.BACK, -py * .8 + twist * .5) * Quaternion(Vector3.UP, pr * .8 + bankx * .3) * Quaternion(Vector3.RIGHT, lean) * sk.get_bone_pose_rotation(s1))
	if run > .01: sk.set_bone_pose_rotation(ch, Quaternion(Vector3.BACK, .16 * cos(ph * TAU) * run * st) * sk.get_bone_pose_rotation(ch))
	var HP := Transform3D(HQ, hp); for i in 2: _leg(i, HP)
	_life(dt); if run * st > .02 or not climb.is_empty() or air: _run_arms(dt)
	_hands(dt); _looks(dt); _head(dt); _face(dt); _after(dt)
func _run_arms(_dt: float) -> void:      # elbows bent, fists from the hip to the chest; in the air out to the sides; on a ledge both hands on the edge
	for q in [[1, 0], [-1, 1]]:
		var sd: int = q[0]; var A := _arm(sd); var L: float = A.l1 + A.l2; var S := sk.get_bone_global_pose(A.c) * sk.get_bone_pose_position(A.b1); var T: Vector3; var po := Vector3(.5, -.25, -1.0); var w := run * mw; var ro := .35; var fx := .1
		if not climb.is_empty():
			var inv := global_transform.affine_inverse(); var t: float = climb.t; T = inv * (climb.edge + climb.n * .08) + Vector3(sd * .24, .05, 0); w = smoothstep(0.0, .16, t) * (1.0 - smoothstep(.62, .86, t)); po = Vector3(.9, .1, -.6); ro = 1.2; fx = -.7
		elif air: T = S + Vector3(sd * .42, -.52, .18 if sd < 0 else .02) * L; w = maxf(.0, minf(1.0, air_t * 5.0)) * .85; po = Vector3(.6, -.1, -.8)
		else: var c := cos(ph * TAU + (PI if sd > 0 else 0.0)); var f := c * .5 + .5; T = S + Vector3(sd * lerpf(.17, -.12, f), lerpf(-.56, -.38, f), lerpf(-.16, .56, f)) * L
		if w > .01: _reach(A, sd, S, T, po, ro, fx, w)
func _reach(A: Dictionary, sd: int, S: Vector3, T: Vector3, pole: Vector3, ro: float, fx: float, w: float) -> void:
	var L: float = A.l1 + A.l2; var to := T - S; var d := clampf(to.length(), absf(A.l1 - A.l2) + .03, L * .998); var n := to.normalized(); var x: float = (d * d + A.l1 * A.l1 - A.l2 * A.l2) / (2.0 * d); var hh := sqrt(maxf(0.0, A.l1 * A.l1 - x * x)); var po := Vector3(pole.x * sd, pole.y, pole.z); po = (po - n * po.dot(n)).normalized()
	var E := S + n * x + po * hh; var W := S + n * d; var n1 := (E - S).normalized(); var n2 := (W - E).normalized(); var q1 := arc(A.d1, n1); var B1: Basis = q1 * A.r1; var q2 := arc(q1 * A.d2, n2) * q1; var B2: Basis = Basis(n2, ro * sd * .5) * q2 * A.r2; var side := n2.cross(Vector3.UP).normalized() if absf(n2.y) < .97 else Vector3.RIGHT
	var B3: Basis = Basis(side, fx) * Basis(n2, ro * sd) * q2 * A.r3; var P := sk.get_bone_global_pose(A.c).basis.orthonormalized(); for e in [[A.b1, P.inverse() * B1], [A.b2, B1.inverse() * B2], [A.b3, B2.inverse() * B3]]: sk.set_bone_pose_rotation(e[0], sk.get_bone_pose_rotation(e[0]).slerp(e[1].orthonormalized().get_rotation_quaternion(), w))
func _looks(dt: float) -> void:          # after a while of standing he looks around
	if moving or doing != "" or look_at_pt != null: glance_t = randf_range(4.0, 8.0)
	else: glance_t -= dt
	if glance_t < 0.0: glance_t = randf_range(2.2, 4.5); glance = [0.0, .55, -.5, .25, 0.0, -.8][randi() % 6] if glance == 0.0 else 0.0
	if moving: glance = 0.0
	twist = lerpf(twist, glance * .35, minf(1.0, dt * 2.0)); if look_at_pt == null and doing != "sleep": look_at_pt = global_transform * Vector3(sin(glance) * 4.0, h - .16, cos(glance) * 4.0); set_meta("own", 1)
func _after(_dt: float) -> void:
	if has_meta("own"): remove_meta("own"); look_at_pt = null
	if doing == "sleep": shape("blink", smoothstep(.3, 1.6, do_t) * (1.0 - smoothstep(do_s - .7, do_s - .1, do_t)))
	elif doing in ["eat", "drink"] and nod > 0.0: shape("open", maxf(vis[0], nod))
const SKIRTS := ["nora", "rose", "grace", "lady", "widow", "lin", "clerk", "girl", "girl2"]
var skirt := 0.0                 # a long skirt: shorter steps, and the heels stay low
var auto := false                 # moves by itself (on a page). In the world foot.gd and main.gd call tick, after they have put him where he is
func _process(dt: float) -> void: if auto and is_visible_in_tree(): tick(dt)
# ---------- on a horse: p and the feet are points in the frame of the horse
const SEAT := Vector3(0, 1.685, -.93)
func stirrup(i: int) -> Vector3: var s := 1.0 if i == 0 else -1.0; var far_ := .425; var d := LL * .935; return Vector3(s * far_, SEAT.y - .01 - sqrt(d * d - pow(far_ - lg[i].x, 2.0) - .0036), SEAT.z + .06)
func ride(dt: float, hrs, from: Vector3) -> void:       # from = where he stands on the ground before he gets up, or after he has got off
	if B.is_empty() or not is_instance_valid(hrs): return
	mode = "ride"; climb = {}; air = false; rider = hrs; hrs.set_process(false); hrs._process(dt)      # first the horse, then the man on it, in the same picture
	if getting != 0: mount_t = clampf(mount_t + dt / 1.35 * getting, 0.0, 1.0)
	else: mount_t = 1.0
	var t := mount_t; if getting > 0 and t >= 1.0: getting = 0
	var HT: Transform3D = hrs.global_transform; var D: Transform3D = hrs.sk.get_bone_global_pose(hrs.B.spine) * hrs.sk.get_bone_global_rest(hrs.B.spine).affine_inverse(); var g: int = hrs.gait(); var post := 0.0
	if g == 2: post = maxf(0.0, sin(hrs.ph * TAU)) * .055
	elif g == 3: post = .045 + .02 * sin(hrs.ph * TAU + 1.4)
	hrs.idle = fmod(hrs.idle, 16.0); hrs.mesh.set_instance_shader_parameter("stir", stirrup(0).y - ak - .01 - .668)      # he does not graze with somebody on his back, and the stirrups are buckled to the length of the leg
	ride_up = lerpf(ride_up, post, 1.0 - exp(-dt * 20.0)); ride_go = lerpf(ride_go, [0.0, .03, .10, .34][g], 1.0 - exp(-dt * 4.0)); var seat: Vector3 = D * SEAT + Vector3(0, ride_up, 0)
	var s := mount_side; var near := 0 if s > 0.0 else 1; var P0: Vector3 = HT.affine_inverse() * from; var P1 := Vector3(s * .66, 0, -1.02); P1.y = P0.y; var P2 := Vector3(s * .40, stirrup(near).y - ak + .01, -.98); var P3: Vector3 = seat - Vector3(0, hipy, 0); var root := P3
	if t < 1.0: root = P0.lerp(P1, smoothstep(.0, .22, t)).lerp(P2, smoothstep(.26, .60, t)).lerp(P3, smoothstep(.60, .97, t))
	var b := HT.basis.orthonormalized(); var body := b.slerp((HT.basis * D.basis).orthonormalized(), .6) if t >= 1.0 else b; var fy: float = mount_yaw; if t < .22: body = body * Basis(Vector3.UP, fy * (1.0 - smoothstep(.0, .2, t)))
	global_transform = Transform3D(body, HT * root); var inv := global_transform.affine_inverse() * HT; want = [Vector3.ZERO, Vector3.ZERO, hipy, 0.0, .80 * smoothstep(.62, .95, t) + .06, .12 * smoothstep(.7, 1.0, t)]; wk = 9.0
	for i in 2:
		var st: Vector3 = D * stirrup(i) + Vector3(0, ride_up * .15, 0); var q := st
		if t < 1.0:
			var gr := Vector3(P1.x + (1.0 if i == 0 else -1.0) * lat(), P0.y + ak, P1.z); if t < .24: gr.x += root.x - P1.x; gr.z += root.z - P1.z
			if i == near: q = gr.lerp(st, smoothstep(.14, .32, t)) + Vector3(s * .05, .12, .0) * sin(clampf((t - .14) / .18, 0, 1) * PI)
			else:
				var a := smoothstep(.30, .56, t); var c := smoothstep(.56, .78, t); var e := smoothstep(.76, .97, t); var lift_ := Vector3(s * .34, root.y + .30, -1.35); var over := Vector3(0, 1.86, -1.62); var off := Vector3(-s * .46, 1.25, -1.05); q = gr.lerp(lift_, a).lerp(over, c); q = q.lerp(off, smoothstep(.72, .86, t)).lerp(st, e)
		want[i] = inv * q
	pose = "work"; bow = ride_go + (.34 * sin(clampf((t - .2) / .6, 0, 1) * PI) if t < 1.0 else 0.0); cur = "idle"
	var nk: Transform3D = hrs.sk.get_bone_global_pose(hrs.B.neck1) * hrs.sk.get_bone_global_rest(hrs.B.neck1).affine_inverse(); var rein: Vector3 = nk * Vector3(0, 1.755, -.735); rein = rein.lerp(Vector3(0, 1.79, -.66), .35); rein.y = clampf(rein.y, 1.74, 1.95); var rl: Vector3 = inv * rein; grip = [rl + Vector3(.050, .012, 0), rl + Vector3(-.045, 0, -.01)]
	if t < .92: var horn: Vector3 = inv * Vector3(0, 1.74, -.70); var can: Vector3 = inv * Vector3(0, 1.70, -1.12); var on := smoothstep(.06, .22, t); var hl := horn if s > 0.0 else can; var hr := can if s > 0.0 else horn; grip = [Vector3(.24, hipy - .05, .05).lerp(hl, on), Vector3(-.24, hipy - .05, .05).lerp(hr, on)]
	tick(dt)
var ride_up := 0.0; var ride_go := 0.0; var mount_yaw := 0.0
func off() -> void:
	if rider != null and is_instance_valid(rider): rider.set_process(true)
	mode = "foot"; want = []; pose = "side"; grip = [null, null]; bow = 0.0; getting = 0; rider = null; rotation = Vector3(0, global_rotation.y, 0); stand_here()
# ---------- at his place in the cab: left hand on the throttle, right hand on the brake, or both on the shovel
var shov := -1.0; var cab_y := 0.0; var was_shov := 0.0
func drive(dt: float, tr, look) -> void:
	if B.is_empty() or tr.nodes.is_empty() or not tr.L.has("regulator"): return
	mode = "cab"; climb = {}; air = false; var T: Transform3D = tr.loco_tf(); if tr.shovel_t > was_shov + .1: shov = 0.0
	was_shov = tr.shovel_t; var turn := 0.0; var k := 0.0
	if shov >= 0.0: shov += dt / 1.5; k = smoothstep(.0, .14, shov) * (1.0 - smoothstep(.86, 1.0, shov)); turn = lerpf(0.0, -2.2, smoothstep(.0, .24, shov)) * (1.0 - smoothstep(.42, .66, shov)) + .55 * smoothstep(.42, .66, shov) * (1.0 - smoothstep(.84, 1.0, shov)); if shov >= 1.0: shov = -1.0
	var at := Vector3(CAB.x, CAB.y, CAB.z).lerp(Vector3(-3.95, CAB.y, .35), k); global_transform = T * Transform3D(Basis(Vector3.UP, PI / 2 + turn), at); var x: float = lg[0].x; want = [Vector3(x + .02, ak, .06), Vector3(-x - .03, ak, -.05), hipy - .02 - .10 * k, 0.0, .12, 0.0]; wk = 2.0; pose = "work"; cur = "idle"; var inv := global_transform.affine_inverse()
	if k > .01:
		if tool[1] == null: things = [_thing("shovel")]; sk.add_child(things[0]); tool = [null, things[0]]
		var dig := smoothstep(.24, .32, shov) * (1.0 - smoothstep(.34, .44, shov)); var thr := smoothstep(.64, .74, shov) * (1.0 - smoothstep(.78, .88, shov)); var d := Vector3(.10, -.52 + .30 * thr, .85).normalized(); var r := Vector3(-.17, .98 - .16 * dig + .05 * thr, .16 + .16 * dig + .26 * thr); grip = [r + d * .46, r]; tool_d = [Vector3.UP, d]; bow = .30 + .26 * dig + .10 * thr; look_at_pt = global_transform * Vector3(.1, .5, 1.6)
	else:
		if things.size(): for q in things: q.queue_free()
		things = []; tool = [null, null]; bow = .03; var rg: Node3D = tr.L["regulator"]; var br: Node3D = tr.L["brake"]; grip = [inv * (rg.global_transform * Vector3(-.06, .03, .52)), inv * (br.global_transform * Vector3(-.24, .04, 0))]; look_at_pt = look
	tick(dt)
const CAB := Vector3(-3.46, 1.62, .86)
func cut() -> void: if doing != "": _end_act(true)
func no_tools() -> void:
	for q in things: if q != null and is_instance_valid(q): q.queue_free()
	things = []; tool = [null, null]; shov = -1.0
var lit := [-1.0, -1.0]
func shade(a: float, room: float, hide_sun := false) -> void:      # the light where he is: outside 1, in a room .24, deep in a tunnel .12
	if absf(lit[0] - a) < .01 and lit[1] == room: return
	lit = [a, room]; mesh.set_instance_shader_parameter("amb", a); mesh.set_instance_shader_parameter("room", room); mesh.layers = 2 if hide_sun else 1
# ---------- things he does for a while
static func act(what: String, at = null, secs := 3.0, done := Callable()) -> void:
	if me == null or not is_instance_valid(me) or not me.is_inside_tree():
		if done.is_valid(): done.call()
		return
	if not me.walks or me.mode == "ride":      # not on foot: the time passes, and that is all
		var tm: SceneTreeTimer = me.get_tree().create_timer(secs); if done.is_valid(): tm.timeout.connect(done)
		return
	me.begin_act(what, at, secs, done)
func begin_act(what: String, at, secs: float, done: Callable) -> void:
	if doing != "": _end_act(true)
	no_tools(); doing = what; do_cut = at is Transform3D and global_position.distance_to(at.origin) > 1.3; do_t = 0.0; do_s = maxf(secs, .8); do_cb = done; chair = false; soft = false; do_at = at if at is Transform3D else null; do_from = global_transform; grip = [null, null]; sit = false; look_at_pt = null
	var X := Transform3D(); match what:
		"eat": things = [_thing("fork"), null]; pose = "work"; top = .775
		"drink": things = [_thing("mug"), null]; pose = "work"
		"wash", "sleep": pose = "work"
		"sit": pose = "lap"; top = .62
	if things.size(): sk.add_child(things[0]); things[0].transform = X; things[0].visible = false; tool = [null, things[0]]
var walks := false; var chair := false; var soft := false      # a drink on a chair; stops as soon as he is wanted elsewhere
func seated() -> bool: return (doing in ["eat", "sit"] or doing == "drink" and chair) and do_at != null
func _end_act(cut := false) -> void:
	for t in things: if t != null and is_instance_valid(t): t.queue_free()
	things = []; tool = [null, null]; grip = [null, null]; bow = 0.0; pose = "side"; elbow = Vector3(.8, -.45, -.4); doing = ""; nod = 0.0; want = []; mode = "foot"; global_transform = do_from; stand_here(); var cb := do_cb; do_cb = Callable(); if cb.is_valid() and not cut: cb.call()
	elif cb.is_valid(): cb.call()
static func _bed(at: Transform3D, tall_: float) -> Transform3D: var b := at.basis.orthonormalized(); return Transform3D(Basis(b.x, -b.z, b.y), at.origin + b.z * tall_ * .5 + b.y * .115)
func _doing(dt: float) -> void:
	if doing == "": return
	do_t += dt; if do_t >= do_s: _end_act(); return
	var t := do_t; var inn := smoothstep(0.0, .45, t); var out := 1.0 - smoothstep(do_s - .45, do_s, t); var on := minf(inn, out); if do_cut: on = 1.0; inn = 1.0; out = 1.0
	mode = "still"; wk = 1.6; elbow = Vector3(.45, -.85, -.25) if doing in ["eat", "drink", "wash"] else Vector3(.8, -.45, -.4)
	if do_at != null: var to: Transform3D = do_at if doing != "sleep" else _bed(do_at, h); to.basis = to.basis.orthonormalized(); global_transform = do_from.interpolate_with(to, on) if doing != "sleep" and not do_cut else to
	var x: float = lg[0].x; want = [Vector3(x, ak, .03), Vector3(-x, ak, -.02), hipy - .015, 0.0, .1, 0.0]
	if seated(): want = [Vector3(.115, ak, .30), Vector3(-.12, ak, .26), lerpf(hipy - .02, .57, inn * out), lerpf(0.0, -.10, on), .16, 0.0]
	match doing:
		"eat":      # from the plate to the mouth, and chew
			var hi: float = .775 if do_at != null else 1.02; var c := fposmod(t - .7, 3.4) / 3.4; var up := smoothstep(.12, .34, c) * (1.0 - smoothstep(.46, .66, c)) if t > .7 and t < do_s - .8 else 0.0; var mo := _mouth(); var pl := Vector3(-.10, hi + .10, .42 if do_at != null else .34); pl += Vector3(sin(t * 5.0) * .012, .012 * sin(t * 7.0), 0) * (1.0 - up)
			grip = [Vector3(.16, hi + .05, .34), pl.lerp(mo + Vector3(-.060, -.105, .090), up)]; bow = .10 + .10 * sin(up * PI * .5); tool[1] = things[0]; things[0].visible = on > .6; tool_d[1] = Vector3(.25, -.35, .9).normalized().slerp(Vector3(.35, .28, -.88).normalized(), up); nod = .42 * smoothstep(.75, 1.0, up) + (.10 + .08 * sin(t * 9.0)) * (1.0 if c > .5 and c < .98 and t > 1.5 else 0.0); shape("wide", 0.0); look_at_pt = global_transform * Vector3(0, hi - .15 + .5 * up, .95)
		"drink":
			var c := fposmod(t - .6, 3.0) / 3.0; var up := smoothstep(.10, .34, c) * (1.0 - smoothstep(.64, .86, c)) if t > .6 and t < do_s - .5 else 0.0; var mo := _mouth(); grip = [Vector3(.16, .82, .34) if chair else null, Vector3(-.16, 1.06 if not chair else .86, .33).lerp(mo + Vector3(-.045, -.115, .060), up)]
			things[0].visible = on > .5; tool_d[1] = Vector3.UP.slerp(Vector3(.1, .55, -.85).normalized(), smoothstep(.75, 1.0, up) * .75); nod = .16 * smoothstep(.8, 1.0, up); look_at_pt = global_transform * Vector3(0, h - .15 + 1.0 * up, 2.4)
		"wash":     # water from the bowl, both hands over the face
			var c := fposmod(t - .5, 2.6) / 2.6; var up := smoothstep(.18, .40, c) * (1.0 - smoothstep(.72, .92, c)) if t > .5 and t < do_s - .6 else 0.0; var mo := _mouth(); var rub := sin(t * 11.0) * .022 * up; bow = .42 * on; grip = []
			for sd in [1.0, -1.0]: grip.append(Vector3(sd * .085 + .02 * sin(t * 8.0) * (1.0 - up), .90, .46).lerp(mo + Vector3(sd * .060, -.105 + rub * sd, .050), up))
			shape("blink", up); look_at_pt = global_transform * Vector3(0, .8, .8)
		"sleep": want = [Vector3(x + .05, ak * .6, .02), Vector3(-x - .04, ak * .6, .0), hipy, .0, .30, -.25]; wk = 30.0; grip = [Vector3(.10, hipy + .12, .15), Vector3(-.27, hipy - .06, .07)]; look_at_pt = null
func _mouth() -> Vector3: var q := sk.get_bone_global_pose(ih); return q.origin + q.basis.orthonormalized() * (sk.get_bone_global_rest(ih).basis.orthonormalized().inverse() * Vector3(0, -.030 * h / 1.75, .095))
static var made := {}
static func _thing(k: String) -> MeshInstance3D:
	if not made.has(k):
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var X := Transform3D()
		match k:
			"fork": Street.box(st, X, Vector3(0, .03, 0), Vector3(.011, .13, .005), 16.0); Street.box(st, X, Vector3(0, .115, 0), Vector3(.022, .05, .005), 16.0)
			"shovel": Street.box(st, X, Vector3(0, .12, 0), Vector3(.034, .96, .034), 5.0); Street.box(st, X, Vector3(0, -.37, 0), Vector3(.13, .035, .035), 5.0); Street.box(st, X, Vector3(0, .74, .015), Vector3(.25, .34, .02), 16.0); Street.box(st, X, Vector3(.125, .74, .035), Vector3(.012, .34, .05), 16.0); Street.box(st, X, Vector3(-.125, .74, .035), Vector3(.012, .34, .05), 16.0)
		made[k] = st.commit() if k != "mug" else null
	var m := MeshInstance3D.new()
	if k == "mug": var c := CylinderMesh.new(); c.top_radius = .038; c.bottom_radius = .034; c.height = .105; c.radial_segments = 14; var mt := StandardMaterial3D.new(); mt.albedo_color = Color(.55, .56, .58); mt.metallic = .6; mt.roughness = .45; m.mesh = c; m.material_override = mt
	else: m.mesh = made[k]; m.material_override = Kit.uber
	return m
# ---------- him on a page: turn him with a finger
static func portrait(size: Vector2i, model := "") -> Control: var p := Page.new(); p.make(size, model if model != "" else (String(me.who) if me != null and is_instance_valid(me) else "hero")); return p
class Page extends SubViewportContainer:
	var v: SubViewport; var f; var table: Node3D; var turn := 0.35; var spin := 0.0; var held := false
	func make(size_: Vector2i, n: String) -> void:
		custom_minimum_size = Vector2(size_); stretch = true; mouse_filter = Control.MOUSE_FILTER_STOP; v = SubViewport.new(); v.size = size_; v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_2X; v.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE; add_child(v)
		var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0, 0, 0, 0); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(.9, .86, .8); en.ambient_light_energy = .35; en.tonemap_mode = Environment.TONE_MAPPER_FILMIC; e.environment = en; v.add_child(e)
		for q in [[Vector3(-.5, -.6, -.9), 1.7, Color(1, .93, .82)], [Vector3(.9, -.25, .5), .8, Color(.70, .80, 1)]]: var l := DirectionalLight3D.new(); l.light_color = q[2]; l.light_energy = q[1]; l.shadow_enabled = false; v.add_child(l); l.look_at_from_position(Vector3.ZERO, q[0], Vector3.UP)
		table = Node3D.new(); v.add_child(table); f = load("res://game/myself.gd").of(n); table.add_child(f); f.auto = true; f.mode = "still"; var x: float = f.lg[0].x; f.want = [Vector3(x, f.ak, .04), Vector3(-x, f.ak, -.03), f.hipy - .006, 0.0, .10, 0.0]; f.wk = 40.0; f.set_amb(1.0); var hh: float = f.h
		var c := Camera3D.new(); c.fov = 24.0; c.near = .1; c.far = 20.0; v.add_child(c); var asp: float = float(size_.x) / maxf(1.0, size_.y); var d := (hh * .5 + .10) / tan(deg_to_rad(12.0)) * maxf(1.0, .52 / maxf(asp, .1)); c.look_at_from_position(Vector3(0, hh * .56, d), Vector3(0, hh * .5, 0), Vector3.UP); c.current = true
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventScreenDrag or (e is InputEventMouseMotion and e.button_mask & 1): turn += e.relative.x * .010; spin = e.relative.x * .30; held = true; accept_event()
		elif e is InputEventScreenTouch or e is InputEventMouseButton: held = e.pressed; accept_event()
	func _process(dt: float) -> void:
		if table == null or not is_visible_in_tree(): return
		if not held: turn += spin * dt; spin = lerpf(spin, 0.0, minf(1.0, dt * 4.0))
		table.rotation.y = turn
