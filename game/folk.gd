class_name Folk
extends Node3D
# One animated person: a captured walk, a quiet stance that stays on its feet, hands with something to do, lips that follow the words, and a head that turns to whoever is near.
static var clips: AnimationLibrary
static var mats := {}
var who := ""
var sk: Skeleton3D
var mesh: MeshInstance3D
var ap: AnimationPlayer
var look_at_pt = null            # Vector3 or null
var look := Vector2.ZERO
var lw := 0.0
var talking := false
var mouth := 0.0
var blink_t := 1.0
var cur := ""
var h := 1.7
var walk_to: Array = []          # points to walk through, one after the other
var walk_done: Callable
var speed := 1.35
var gest := false; var chat := false; var mate = null      # talking quietly to somebody beside him
var keys := 0.0                  # playing the piano
var clear: Callable               # is this spot free to walk on? asked a few times a second while walking
var gy := -1e9                   # the ground under the feet
var st_t := 0.0; var bend := 0.0; var bend_to := 0.0; var bend_s := 1.0; var way_t := 0.0
var pose := "side"           # what the hands do when nobody talks: side, clasp, hip, counter, lap, table
var grip := [null, null]; var tool := [null, null]; var tool_d := [Vector3.UP, Vector3.UP]; var bow := 0.0; var elbow := Vector3(.8, -.45, -.4); var busy := ""      # pose "work": where the left and the right hand are (across, up, forward), what they hold and which way it points
var top := 1.12               # height of the counter or table under the hands
var words := ""; var at_word := 0.0      # what is being said, and how far along (0 to 1)
var sit := false              # on a chair 45 cm high
var ih := -1; var ineck := -1
var bs := {}
var mood := "calm"            # calm, happy, sad, angry, tired
var ml := {}
const MOODS := {"calm": {}, "happy": {"smile": .65, "squint": .25}, "sad": {"sad": .8}, "angry": {"angry": .85, "press": .3}, "tired": {"squint": .55, "sad": .25}}
var bn := {}
func _seat() -> void:            # the captured upper body on a sitting lower body
	if bn.is_empty(): for b in ["hips", "leg1.L", "leg2.L", "foot.L", "leg1.R", "leg2.R", "foot.R", "arm1.L", "arm1.R", "arm2.L", "arm2.R", "spine1"]: bn[b] = sk.find_bone(b)
	var X := Vector3.RIGHT; var hp := sk.get_bone_pose_position(bn.hips); sk.set_bone_pose_position(bn.hips, Vector3(hp.x * .3, .56, -.10)); sk.set_bone_pose_rotation(bn.hips, Quaternion(X, -PI / 2 - .06))
	for e in [["L", 1.0], ["R", -1.0]]:
		sk.set_bone_pose_rotation(bn["leg1." + e[0]], Quaternion(Vector3(0, 0, 1), e[1] * .10) * Quaternion(X, -1.42)); sk.set_bone_pose_rotation(bn["leg2." + e[0]], Quaternion(X, 1.38)); sk.set_bone_pose_rotation(bn["foot." + e[0]], Quaternion(X, .06))
static var asked := {}
static var keep := {}
static func ready_for(n: String) -> bool:        # load a person in the background first, so nothing stutters
	if keep.has(n): return true
	var F := ["res://people/%s.glb" % n, "res://people/%s.png" % n, "res://people/%s_n.png" % n]
	if not asked.has(n): asked[n] = 1; for f in F: ResourceLoader.load_threaded_request(f)
	for f in F: if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	keep[n] = F.map(func(f): return ResourceLoader.load_threaded_get(f)); return true
static func make(n: String, clip := "idle") -> Folk: return dress(Folk.new(), n, clip)
static func dress(f: Folk, n: String, clip := "idle") -> Folk:
	f.who = n; var g: Node3D = load("res://people/%s.glb" % n).instantiate(); f.add_child(g)
	f.sk = g.find_children("*", "Skeleton3D", true, false)[0]; f.mesh = g.find_children("*", "MeshInstance3D", true, false)[0]
	if not mats.has(n):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/person2.gdshader"); m.set_shader_parameter("tex", load("res://people/%s.png" % n)); m.set_shader_parameter("map", load("res://people/%s_n.png" % n)); mats[n] = m
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://people/%s.json" % n)); f.h = info.height
	f.mesh.material_override = mats[n]; f.mesh.extra_cull_margin = .4
	if clips == null: _load_clips()
	f.ap = AnimationPlayer.new(); g.add_child(f.ap); f.ap.root_node = f.ap.get_path_to(g) if false else NodePath(".."); f.ap.add_animation_library("", clips); f.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	f.ih = f.sk.find_bone("head"); f.ineck = f.sk.find_bone("neck")
	for k in ["open", "smile", "blink", "brow", "round", "wide", "press", "sad", "angry", "squint"]: f.bs[k] = f.mesh.find_blend_shape_by_name(k)
	f.play(clip); f.ap.advance(randf() * 9.0); f.blink_t = randf() * 4.0; return f
static func _load_clips() -> void:
	var c: Node = load("res://people/clips.glb").instantiate(); var a: AnimationPlayer = c.find_children("*", "AnimationPlayer", true, false)[0]; clips = AnimationLibrary.new()
	for l in a.get_animation_library_list():
		for n in a.get_animation_library(l).get_animation_list(): var an: Animation = a.get_animation_library(l).get_animation(n).duplicate(); an.loop_mode = Animation.LOOP_LINEAR; clips.add_animation(String(n).get_slice("_rig", 0), an)
	c.free()
func play(c: String, blend := .45) -> void:      # only walking uses the captured arms; every other mood stands on the quietest captured stance
	if cur == c: return
	cur = c; var b := base_of(c)
	if ap.current_animation != b: ap.play(b, blend)
	ap.speed_scale = speed / (_measure(b)[1] * scale.y) if b == "walk" else .55
static func base_of(c: String) -> String: return "walk" if c == "walk" else "talk"
func set_amb(v: float) -> void: mesh.set_instance_shader_parameter("amb", v); mesh.set_instance_shader_parameter("room", 1.0 if v < .9 else 0.0)
func set_tint(c: Color) -> void: mesh.set_instance_shader_parameter("tint", c)
func shape(k: String, v: float) -> void: if bs[k] >= 0: mesh.set_blend_shape_value(bs[k], v)
func go(pts: Array, done := Callable()) -> void: walk_to = pts.duplicate(); walk_done = done; way_t = 0.0; bend = 0.0; bend_to = 0.0
func _steer(n: Vector3, l: float) -> float:       # the smallest turn that leads past whatever stands in the way. 99 when there is none
	for a in [0.0, .5, -.5, 1.0, -1.0, 1.5, -1.5, 2.1, -2.1]:
		var d: Vector3 = n.rotated(Vector3.UP, a * bend_s); if clear.call(self, position + d * minf(.55, l)) and clear.call(self, position + d * minf(1.15, l)):
			if a != 0.0: bend_s = signf(a * bend_s)
			return a * bend_s if a != 0.0 else 0.0
	return 99.0
var vis := [0.0, 0.0, 0.0, 0.0]      # open, round, wide, closed
static func _lips(two: String) -> Array:          # the shape the mouth makes for these letters
	var c := two[0] if two != "" else " "
	if two in ["th", "sh", "ch"]: return [.16, .15 if two != "th" else 0.0, .2, 0.0]
	if two in ["oo", "ou", "ow"]: return [.30, .85, 0.0, 0.0]
	if c in "a": return [.62, 0.0, .25, 0.0]
	if c in "e": return [.36, 0.0, .45, 0.0]
	if c in "iy": return [.26, 0.0, .55, 0.0]
	if c in "o": return [.48, .60, 0.0, 0.0]
	if c in "uwq": return [.24, .75, 0.0, 0.0]
	if c in "mbp": return [0.0, 0.0, 0.0, .65]
	if c in "fv": return [.07, 0.0, .15, .30]
	if c in "r": return [.20, .35, 0.0, 0.0]
	if c in "ldtnszckghjx": return [.18, 0.0, .25, 0.0]
	return [.05, 0.0, 0.0, .1]
# feet on the ground: the captured body had longer legs than most, so each body is set down by what its own feet do in each movement
var fl := -1; var fr := -1; var lift := 0.0; var lift_set := false
static var gait := {}            # who + movement -> [how far to lift the body, how fast the standing foot travels under it]
func _measure(c: String) -> Array:
	var k := who + c; if gait.has(k): return gait[k]
	fl = sk.find_bone("foot.L"); fr = sk.find_bone("foot.R"); var a: Animation = ap.get_animation(c); var keep_ := []; for i in sk.get_bone_count(): keep_.append([sk.get_bone_pose_position(i), sk.get_bone_pose_rotation(i)])
	var n := 32; var lo := []; var v := []; var pl := Vector3.ZERO; var pr := Vector3.ZERO; var tk := []
	for t in a.get_track_count(): tk.append(sk.find_bone(String(a.track_get_path(t)).get_slice(":", 1)))
	for i in n:
		var at := a.length * i / n
		for t in a.get_track_count():
			if tk[t] < 0: continue
			if a.track_get_type(t) == Animation.TYPE_ROTATION_3D: sk.set_bone_pose_rotation(tk[t], a.rotation_track_interpolate(t, at))
			elif a.track_get_type(t) == Animation.TYPE_POSITION_3D: sk.set_bone_pose_position(tk[t], a.position_track_interpolate(t, at))
		var l := sk.get_bone_global_pose(fl).origin; var r := sk.get_bone_global_pose(fr).origin; lo.append(minf(l.y, r.y))
		if i > 0: v.append(((pl.z - l.z) if l.y < r.y else (pr.z - r.z)) * n / a.length)
		pl = l; pr = r
	for i in keep_.size(): sk.set_bone_pose_position(i, keep_[i][0]); sk.set_bone_pose_rotation(i, keep_[i][1])
	lo.sort(); v.sort(); var ankle := minf(sk.get_bone_global_rest(fl).origin.y, sk.get_bone_global_rest(fr).origin.y); gait[k] = [ankle - lo[2], clampf(v[int(v.size() * .6)], .6, 2.2)]; return gait[k]
func _stand(dt: float) -> void:
	if cur == "": return
	var w: float = _measure(base_of(cur))[0]; lift = lerpf(lift, w, minf(1.0, dt * 6.0)) if lift_set else w; lift_set = true; sk.position.y = lift
# ---------- hands: each one is led to a place, and the elbow follows
# across, down, forward from the shoulder in arm lengths; elbow direction; turn of the palm; bend of the wrist
static var HH := {"side": [Vector3(.12, -.945, .13), Vector3(.35, 0, -1), .05, .06], "hip": [Vector3(.05, -.62, .02), Vector3(1, .1, -.45), .9, .5], "clasp": [Vector3(-.245, -.80, .47), Vector3(.7, -.2, -.6), .55, .20],
	"open": [Vector3(.03, -.50, .68), Vector3(.35, -.75, -.45), -1.05, -.10], "wide": [Vector3(.24, -.50, .62), Vector3(.4, -.75, -.45), -.85, -.12], "small": [Vector3(-.10, -.53, .62), Vector3(.45, -.75, -.4), -.45, .0], "chest": [Vector3(-.24, -.30, .40), Vector3(.8, -.5, -.3), .35, .30]}
var ar := {}                     # side -> bones, lengths, where the hand is now
var ga := ["", ""]; var g_t := 0.0; var beat := 0.0; var beat2 := 0.0; var aw := 1.0; var clock := randf() * 60.0
func _arm(sd: int) -> Dictionary:
	if ar.has(sd): return ar[sd]
	var e: String = ".L" if sd > 0 else ".R"; var b1 := sk.find_bone("arm1" + e); var b2 := sk.find_bone("arm2" + e); var b3 := sk.find_bone("hand" + e); var g1 := sk.get_bone_global_rest(b1); var g2 := sk.get_bone_global_rest(b2); var g3 := sk.get_bone_global_rest(b3)
	ar[sd] = {b1 = b1, b2 = b2, b3 = b3, c = sk.get_bone_parent(b1), l1 = g1.origin.distance_to(g2.origin), l2 = g2.origin.distance_to(g3.origin), d1 = (g2.origin - g1.origin).normalized(), d2 = (g3.origin - g2.origin).normalized(), r1 = g1.basis.orthonormalized(), r2 = g2.basis.orthonormalized(), r3 = g3.basis.orthonormalized(), at = null, vel = Vector3.ZERO, pole = Vector3.BACK, roll = 0.0, flex = 0.0}; return ar[sd]
static func arc(a: Vector3, b: Vector3) -> Basis: return Basis(Quaternion(a, b)) if a.dot(b) > -.999 else Basis()
func _hands(dt: float) -> void:
	aw = move_toward(aw, 0.0 if cur == "walk" else 1.0, dt * 3.0); clock += dt
	# talking: now and then one hand or both come up, say something small, and go back
	beat = lerpf(beat, mouth if talking or chat else 0.0, minf(1.0, dt * 7.0)); beat2 = lerpf(beat2, beat, minf(1.0, dt * 5.0)); g_t -= dt
	if not talking and not chat and not gest or sit and chat and fmod(clock, 5.0) < 2.4: ga = ["", ""]; g_t = minf(g_t, .25)
	elif g_t <= 0.0:
		var k := randf(); var one := randi() % 2; ga = ["", ""]
		if k < .30: ga[one] = "open"; g_t = randf_range(1.3, 2.4)
		elif k < .46: ga[one] = "small"; g_t = randf_range(1.0, 1.9)
		elif k < .62: ga = ["wide", "wide"]; g_t = randf_range(1.2, 2.0)
		elif k < .70: ga[one] = "chest"; g_t = randf_range(1.2, 1.9)
		else: g_t = randf_range(1.2, 2.8)
	if aw < .01: for sd in ar: ar[sd].at = null
	if aw < .01: return
	for q in [[1, 0], [-1, 1]]:
		var sd: int = q[0]; var A := _arm(sd); var L: float = A.l1 + A.l2; var S := sk.get_bone_global_pose(A.c) * sk.get_bone_pose_position(A.b1); var g: String = ga[q[1]]; var u: Array; var T: Vector3
		if g != "" and pose != "counter" or g in ["open", "chest"]: u = HH[g]; T = S + Vector3(sd * u[0].x, u[0].y, u[0].z) * L; T += Vector3(sd * .02 * sin(clock * 1.7 + q[1]), (beat - beat2) * .16 + .012 * sin(clock * 2.3), (beat - beat2) * .10); T.y = maxf(T.y, top / scale.y - sk.position.y + .11) if pose == "counter" else T.y
		elif pose == "piano":      # hands wander over the keys and strike in turn
			var pl := keys; u = [0, Vector3(.75, -.35, -.45), .95, -.18]; var wx := sin(clock * (.9 if sd > 0 else 1.3) + sd) * .10 * pl; var hit := pow(maxf(0.0, sin(clock * (11.0 if sd < 0 else 5.6) + sd)), 3.0) * .035 * pl
			T = Vector3(sd * .17 + wx, (top + .06 - hit) / scale.y - sk.position.y, .47); var df2 := T - S; if df2.length() > L * .985: T = S + df2.normalized() * L * .985
		elif pose == "work" and grip[q[1]] != null:
			u = [0, elbow, .55, .15]; T = grip[q[1]] - Vector3(0, sk.position.y, 0); var df3 := T - S; if df3.length() > L * .985: T = S + df3.normalized() * L * .985
		elif pose in ["counter", "table", "lap"]:
			u = [0, Vector3(.75, -.25, -.45), .75, -.30 if pose != "lap" else .1]; T = Vector3(sd * ((.17 if q[1] else .13) if pose == "counter" else .12), (top + (.045 if pose == "counter" else .0)) / scale.y - sk.position.y, (.40 if q[1] else .36) if pose != "lap" else .30); var df := T - S; if df.length() > L * .985: T = S + df.normalized() * L * .985
		else:
			var pn: String = "side" if pose == "hip" and sd > 0 or pose == "work" else pose; u = HH[pn]; T = S + Vector3(sd * u[0].x, u[0].y, u[0].z) * L; if pn == "side": T += Vector3(0, 0, .008 * sin(clock * .7 + sd))
			if pn == "clasp" and sd < 0: T += Vector3(0, .035, .02)
		if A.at == null: A.at = T; A.vel = Vector3.ZERO; A.pole = u[1]; A.roll = u[2]; A.flex = u[3]
		var kk := minf(1.0, dt * (5.5 if g != "" else 4.0)); var om := 6.5 if g != "" else 5.0; var d1 := minf(dt, .06); if pose == "work" and g == "" and A.at.distance_to(T) < .22: A.at = T; A.vel = Vector3.ZERO
		else: A.vel += ((T - A.at) * om * om - A.vel * 2.0 * om) * d1; A.at += A.vel * d1
		A.pole = A.pole.lerp(u[1], kk); A.roll = lerpf(A.roll, u[2], kk); A.flex = lerpf(A.flex, u[3], kk)
		var to: Vector3 = A.at - S; var d := clampf(to.length(), absf(A.l1 - A.l2) + .02, L * .998); var n := to.normalized(); var x: float = (d * d + A.l1 * A.l1 - A.l2 * A.l2) / (2.0 * d); var hh := sqrt(maxf(0.0, A.l1 * A.l1 - x * x)); var po := Vector3(A.pole.x * sd, A.pole.y, A.pole.z); po = (po - n * po.dot(n)).normalized()
		var E := S + n * x + po * hh; var W := S + n * d; var n1 := (E - S).normalized(); var n2 := (W - E).normalized(); var q1 := arc(A.d1, n1); var B1: Basis = q1 * A.r1; var q2 := arc(q1 * A.d2, n2) * q1; var tw := Basis(n2, A.roll * sd * .5); var B2: Basis = tw * q2 * A.r2
		var side := n2.cross(Vector3.UP).normalized() if absf(n2.y) < .97 else Vector3.RIGHT; var B3: Basis = Basis(side, A.flex) * Basis(n2, A.roll * sd) * q2 * A.r3; var P := sk.get_bone_global_pose(A.c).basis.orthonormalized()
		for e in [[A.b1, P.inverse() * B1], [A.b2, B1.inverse() * B2], [A.b3, B2.inverse() * B3]]: var r_: Quaternion = e[1].orthonormalized().get_rotation_quaternion(); sk.set_bone_pose_rotation(e[0], sk.get_bone_pose_rotation(e[0]).slerp(r_, aw) if aw < 1.0 else r_)
		if tool[q[1]] != null: _hold(tool[q[1]], tool_d[q[1]], W + n2 * .085)
func _hold(m: Node3D, d: Vector3, at: Vector3) -> void: var x := Vector3.RIGHT; x = (x - d * x.dot(d)).normalized(); m.transform = Transform3D(Basis(x, d, x.cross(d)), at)      # a tool in the fist: its handle along d
func _life(dt: float) -> void:            # breath, and weight that shifts a little over planted feet
	if cur == "walk": return
	var br := sin(clock * 1.5); var c := sk.find_bone("chest"); var s1 := sk.find_bone("spine1"); sk.set_bone_pose_rotation(c, sk.get_bone_pose_rotation(c) * Quaternion(Vector3.RIGHT, br * .011)); sk.set_bone_pose_rotation(s1, Quaternion(Vector3.FORWARD, sin(clock * .37 + h) * .018) * Quaternion(Vector3.UP, sin(clock * .23) * .035) * Quaternion(Vector3.RIGHT, .05 if pose == "counter" else (bow if pose == "work" else beat2 * .03)) * sk.get_bone_pose_rotation(s1))
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if not walk_to.is_empty():
		var d: Vector3 = walk_to[0] - position; d.y = 0; var l := d.length()
		way_t += dt; var late: bool = clear.is_valid() and way_t > 6.0 + l * 2.0
		if l < .08 or late:
			walk_to.pop_front(); way_t = 0.0
			if walk_to.is_empty(): play("idle"); if walk_done.is_valid(): walk_done.call()
		else:
			var n := d / l; st_t -= dt
			if clear.is_valid() and st_t <= 0.0: st_t = .14; bend_to = _steer(n, l)
			if bend_to > 9.0: play("idle", .3)
			else:
				bend = lerpf(bend, bend_to, minf(1.0, dt * 9.0)); n = n.rotated(Vector3.UP, bend)
				rotation.y = lerp_angle(rotation.y, atan2(n.x, n.z), minf(1.0, dt * 6.0)); position += n * minf(l, speed * dt); play("walk", .25)
	ap.advance(dt)
	if sit: _seat(); sk.position.y = 0.0
	else: _stand(dt)
	_life(dt); _hands(dt); _head(dt); _face(dt)
func _head(dt: float) -> void:            # head and eyes follow, within what a neck can do
	var want := Vector2.ZERO
	if look_at_pt != null:
		var q: Vector3 = global_transform.affine_inverse() * (look_at_pt as Vector3) - Vector3(0, h - .12, 0); var yw := atan2(q.x, q.z)
		if absf(yw) < 1.9 and q.length() < 9.0: want = Vector2(clampf(yw, -1.05, 1.05), clampf(-atan2(q.y, Vector2(q.x, q.z).length()), -.45, .45))
	look = look.lerp(want, minf(1.0, dt * 3.5)); lw = move_toward(lw, .85 if want != Vector2.ZERO or (look_at_pt != null and walk_to.is_empty()) else 0.0, dt * 1.6)
	if lw > .01:       # neck and head turn toward the target; the captured motion keeps a little of its own life
		var gb := (sk.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized())
		for e in [[ineck, .45], [ih, 1.0]]:
			var pg := sk.get_bone_global_pose(sk.get_bone_parent(e[0])).basis.orthonormalized(); var now := pg * Basis(sk.get_bone_pose_rotation(e[0])); var tg := gb * Basis(Vector3.UP, look.x * e[1]) * Basis(Vector3.RIGHT, look.y * e[1] + (beat - beat2) * .22 + beat2 * .03) * gb.inverse() * sk.get_bone_global_rest(e[0]).basis.orthonormalized()
			sk.set_bone_pose_rotation(e[0], (pg.inverse() * Basis(now.get_rotation_quaternion().slerp(tg.get_rotation_quaternion(), lw))).get_rotation_quaternion())
func _face(dt: float) -> void:
	blink_t -= dt; var b := 0.0
	if blink_t < .16: b = 1.0 - absf(blink_t - .08) / .08
	if blink_t <= 0.0: blink_t = randf_range(1.8, 5.5)
	shape("blink", clampf(b, 0, 1)); var m := 0.0
	if talking: m = clampf((AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Voice"), 0) + 34.0) / 26.0, 0.0, 1.0)
	elif chat: m = clampf(sin(clock * 9.0) * sin(clock * 5.3 + h * 7.0) * 1.3 + .15, 0.0, .8) * (1.0 if fmod(clock + h * 9.0, 4.0) < 2.8 else 0.0)
	mouth = lerpf(mouth, m, minf(1.0, dt * 16.0)); var tm := Time.get_ticks_msec() * .001; var v := [.32, .1, .1, 0.0]
	if talking and words != "": v = _lips(words.substr(clampi(int(at_word * words.length()), 0, maxi(0, words.length() - 2)), 2).to_lower())
	var vk := minf(1.0, dt * 20.0); for k in 4: vis[k] = lerpf(vis[k], v[k] * (clampf(mouth * 1.5, 0.0, 1.0) if k < 3 else (1.0 if talking else 0.0)), vk)
	shape("open", vis[0]); shape("round", vis[1]); shape("wide", vis[2]); var talk_brow: float = clampf(sin(tm * 2.1 + h) - .55, 0, 1) * (.9 if talking else .25)
	var t: Dictionary = MOODS[mood]
	for k in ["smile", "sad", "angry", "squint", "press"]:
		var to: float = t.get(k, 0.0); if k == "smile" and look_at_pt != null and mood == "calm": to = .22
		if k == "press": to = maxf(to * (1.0 - mouth), vis[3])
		ml[k] = lerpf(ml.get(k, 0.0), to, minf(1.0, dt * 3.0)); shape(k, ml[k])
	shape("brow", talk_brow)
