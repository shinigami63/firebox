class_name Folk
extends Node3D
# One animated person: motion-captured clips, blinking, a moving mouth while talking, and a head that turns to whoever is near.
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
		var a: int = bn["arm1." + e[0]]; sk.set_bone_pose_rotation(a, Quaternion(X, -.42) * sk.get_bone_pose_rotation(a)); var f: int = bn["arm2." + e[0]]; sk.set_bone_pose_rotation(f, Quaternion(X, -.75) * sk.get_bone_pose_rotation(f))
static var asked := {}
static var keep := {}
static func ready_for(n: String) -> bool:        # load a person in the background first, so nothing stutters
	if keep.has(n): return true
	var F := ["res://people/%s.glb" % n, "res://people/%s.png" % n, "res://people/%s_n.png" % n]
	if not asked.has(n): asked[n] = 1; for f in F: ResourceLoader.load_threaded_request(f)
	for f in F: if ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS: return false
	keep[n] = F.map(func(f): return ResourceLoader.load_threaded_get(f)); return true
static func make(n: String, clip := "idle") -> Folk:
	var f := Folk.new(); f.who = n; var g: Node3D = load("res://people/%s.glb" % n).instantiate(); f.add_child(g)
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
func play(c: String, blend := .45) -> void:
	if cur == c or not ap.has_animation(c): return
	cur = c; ap.play(c, blend); ap.speed_scale = 1.0
	if c == "walk": ap.speed_scale = speed / (_measure(c)[1] * scale.y)
func set_amb(v: float) -> void: mesh.set_instance_shader_parameter("amb", v); mesh.set_instance_shader_parameter("room", 1.0 if v < .9 else 0.0)
func set_tint(c: Color) -> void: mesh.set_instance_shader_parameter("tint", c)
func shape(k: String, v: float) -> void: if bs[k] >= 0: mesh.set_blend_shape_value(bs[k], v)
func go(pts: Array, done := Callable()) -> void: walk_to = pts.duplicate(); walk_done = done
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
	var w: float = _measure(cur)[0]; lift = lerpf(lift, w, minf(1.0, dt * 6.0)) if lift_set else w; lift_set = true; sk.position.y = lift
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	if not walk_to.is_empty():
		var d: Vector3 = walk_to[0] - position; d.y = 0; var l := d.length()
		if l < .08:
			walk_to.pop_front()
			if walk_to.is_empty(): play("idle"); if walk_done.is_valid(): walk_done.call()
		else:
			rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), minf(1.0, dt * 6.0)); position += d / l * minf(l, speed * dt); play("walk", .25)
	ap.advance(dt)
	if sit: _seat(); sk.position.y = 0.0
	else: _stand(dt)
	# head and eyes follow, within what a neck can do
	var want := Vector2.ZERO
	if look_at_pt != null:
		var q: Vector3 = global_transform.affine_inverse() * (look_at_pt as Vector3) - Vector3(0, h - .12, 0); var yw := atan2(q.x, q.z)
		if absf(yw) < 1.9 and q.length() < 9.0: want = Vector2(clampf(yw, -1.05, 1.05), clampf(-atan2(q.y, Vector2(q.x, q.z).length()), -.45, .45))
	look = look.lerp(want, minf(1.0, dt * 3.5)); lw = move_toward(lw, .85 if want != Vector2.ZERO or (look_at_pt != null and walk_to.is_empty()) else 0.0, dt * 1.6)
	if lw > .01:       # neck and head turn toward the target; the captured motion keeps a little of its own life
		var gb := (sk.global_transform.basis.orthonormalized().inverse() * global_transform.basis.orthonormalized())
		for e in [[ineck, .45], [ih, 1.0]]:
			var pg := sk.get_bone_global_pose(sk.get_bone_parent(e[0])).basis.orthonormalized(); var now := pg * Basis(sk.get_bone_pose_rotation(e[0])); var tg := gb * Basis(Vector3.UP, look.x * e[1]) * Basis(Vector3.RIGHT, look.y * e[1]) * gb.inverse() * sk.get_bone_global_rest(e[0]).basis.orthonormalized()
			sk.set_bone_pose_rotation(e[0], (pg.inverse() * Basis(now.get_rotation_quaternion().slerp(tg.get_rotation_quaternion(), lw))).get_rotation_quaternion())
	# face
	blink_t -= dt; var b := 0.0
	if blink_t < .16: b = 1.0 - absf(blink_t - .08) / .08
	if blink_t <= 0.0: blink_t = randf_range(1.8, 5.5)
	shape("blink", clampf(b, 0, 1)); var m := 0.0
	if talking: m = clampf((AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("Voice"), 0) + 34.0) / 26.0, 0.0, 1.0)
	mouth = lerpf(mouth, m, minf(1.0, dt * 18.0)); var tm := Time.get_ticks_msec() * .001; var vow := sin(tm * 9.0 + h * 7.0) * .5 + sin(tm * 14.3) * .5
	shape("open", mouth * lerpf(.25, .6, vow * .5 + .5)); shape("round", clampf(vow, 0, .7) * mouth); shape("wide", clampf(-vow, 0, .7) * mouth * .8); var talk_brow: float = clampf(sin(tm * 2.1 + h) - .55, 0, 1) * (.9 if talking else .25)
	var t: Dictionary = MOODS[mood]
	for k in ["smile", "sad", "angry", "squint", "press"]:
		var to: float = t.get(k, 0.0); if k == "smile" and look_at_pt != null and mood == "calm": to = .22
		if k == "press": to *= 1.0 - mouth
		ml[k] = lerpf(ml.get(k, 0.0), to, minf(1.0, dt * 3.0)); shape(k, ml[k])
	shape("brow", talk_brow)
