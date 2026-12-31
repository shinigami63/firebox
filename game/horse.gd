class_name Horse
extends Node3D
# A horse with real legs: every hoof is planted on the ground and lifted in the order horses do it, at walk, trot and gallop.
const COATS := {"chestnut": Color(1, 1, 1), "bay": Color(.62, .50, .44), "black": Color(.20, .19, .20), "grey": Color(1.25, 1.35, 1.5), "dun": Color(1.25, 1.12, .82)}
static var base: ShaderMaterial
var sk: Skeleton3D
var mesh: MeshInstance3D
var B := {}
var speed := 0.0             # metres per second, forward
var ph := 0.0
var turn := 0.0
var idle := 0.0
var graze := 0.0
var rest := {}
var bob := 0.0
var step_cb: Callable
var last := [0, 0, 0, 0]
static func make(coat := "chestnut", saddle := true) -> Horse:
	var h := Horse.new(); var g: Node3D = load("res://people/horse.glb").instantiate(); h.add_child(g); h.sk = g.find_children("*", "Skeleton3D", true, false)[0]; h.mesh = g.find_children("*", "MeshInstance3D", true, false)[0]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/horse.gdshader"); m.set_shader_parameter("tex", load("res://people/horse.png")); m.set_shader_parameter("map", load("res://people/horse_n.png")); m.set_shader_parameter("saddle", 1.0 if saddle else 0.0); m.set_shader_parameter("coat", COATS[coat]); m.set_shader_parameter("grey", 1.0 if coat in ["grey", "black"] else 0.0); h.mesh.material_override = m; h.mesh.extra_cull_margin = .6
	for i in h.sk.get_bone_count(): h.B[h.sk.get_bone_name(i)] = i
	h.idle = randf() * 9.0; return h
func _rot(b: String, a: float, y := 0.0) -> void: sk.set_bone_pose_rotation(B[b], (Basis(Vector3(0, 0, 1), y) * Basis(Vector3.RIGHT, a)).get_rotation_quaternion() if b != "hips" else (Basis(Vector3.RIGHT, -PI / 2) * Basis(Vector3(0, 0, 1), y) * Basis(Vector3.RIGHT, a)).get_rotation_quaternion())
func gait() -> int: return 0 if absf(speed) < .1 else (1 if absf(speed) < 2.6 else (2 if speed < 6.0 else 3))
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var g := gait(); idle += dt; var v := absf(speed); var stance: float = [1.0, .62, .46, .34][g]; var stride: float = [1.0, 1.55, 2.5, 4.4][g]; if g == 2: stride = lerpf(2.0, 2.9, (v - 2.6) / 3.4)
	if g == 3: stride = lerpf(3.6, 5.2, clampf((v - 6.0) / 6.0, 0, 1))
	if g > 0: ph = fposmod(ph + speed * dt / stride, 1.0)
	var off: Array = [[0, .5, .25, .75], [.25, .75, .0, .5], [0, .5, .5, 0], [.55, .70, .0, .12]][g]      # front left, front right, hind left, hind right
	var reach := stride * stance * .5; var lift: float = [.0, .10, .17, .26][g]; var k := clampf(v / .5, 0, 1)
	bob = 0.0
	if g == 1: bob = sin(ph * TAU * 2.0) * .012
	elif g == 2: bob = absf(sin(ph * TAU)) * .055 - .02
	elif g == 3: bob = sin(ph * TAU + .6) * .085
	var pitch: float = sin(ph * TAU + 2.2) * .085 if g == 3 else (sin(ph * TAU * 2.0 + .7) * .012 if g == 1 else 0.0)
	sk.set_bone_pose_position(B.hips, Vector3(0, 1.32 + bob - .01 * graze, -1.45)); _rot("hips", pitch); _rot("spine", -pitch * .3); _rot("chest", -pitch * .25)
	var nod = sin(ph * TAU * (2.0 if g == 1 else 1.0) + .4) * [.0, .055, .02, .10][g]; var br := sin(idle * 1.3) * .010; graze = move_toward(graze, 0.0 if g > 0 else (1.0 if fmod(idle, 26.0) > 17.0 else 0.0), dt * .45); var gz := graze * graze * (3.0 - 2.0 * graze); var up: float = [-.10, -.08, -.20, -.02][g] * (1.0 - gz)
	_rot("neck1", up + nod + br + gz * .92, -turn * .35); _rot("neck2", up * .8 + nod * .4 + gz * .62, -turn * .3 + sin(idle * .37) * .05 * (1.0 - k)); _rot("head", -up * 1.1 - nod * .8 - gz * .55 + (sin(idle * 3.1) * .05 * gz), sin(idle * .53) * .08 * (1.0 - k))
	_rot("tail1", .14 * k + (.75 if g == 3 else 0.0) + sin(idle * 1.1) * .03, sin(idle * 2.3) * .16 * (1.0 if fmod(idle, 7.0) > 4.5 else .25)); _rot("tail2", .06 * k - (.25 if g == 3 else 0.0), sin(idle * 2.3 - .8) * .22)
	var body := Transform2D(0, Vector2.ZERO)
	for i in 4:
		var f := i < 2; var s := "L" if i % 2 == 0 else "R"; var p := fposmod(ph + off[i], 1.0); var z: float; var y := 0.0; var air := 0.0
		if g == 0: z = 0.0
		elif p < stance: z = lerpf(reach, -reach, p / stance)
		else: var q := (p - stance) / (1.0 - stance); air = sin(q * PI); z = lerpf(-reach, reach, q * q * (3.0 - 2.0 * q)); y = lift * air * (1.0 if f else .8)
		if g > 0 and p < last[i] and step_cb.is_valid(): step_cb.call(g)
		last[i] = p
		_leg(f, s, z, y, air, g, pitch)
func _leg(f: bool, s: String, z: float, y: float, air: float, g: int, pitch: float) -> void:
	# plane of the leg: z forward, y up. shoulder or hip swings a little, then two bones reach for the fetlock
	var U: Vector2; var L: Vector2; var C: Vector2; var H: Vector2
	if f: U = Vector2(-.27, 1.12); L = Vector2(-.40, .86); C = Vector2(-.50, .52); H = Vector2(-.60, .19)
	else: U = Vector2(-1.42, 1.20); L = Vector2(-1.44, .93); C = Vector2(-1.56, .60); H = Vector2(-1.49, .21)
	var pv := Vector2(-1.45, 1.32); var sw := clampf(z * (.30 if f else .42), -.34, .34)
	var mv := func(p: Vector2) -> Vector2: var d := p - pv; var a := -pitch * (.45 if f else 1.0); return pv + Vector2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a)) + Vector2(0, bob)
	var u: Vector2 = mv.call(U); var l0: Vector2 = mv.call(L); var l := u + (l0 - u).rotated(sw)
	var tgt := H + Vector2(z, y); var a1 := (C - L).length(); var a2 := (H - C).length(); var d := tgt - l; var D := clampf(d.length(), .12, a1 + a2 - .004); d = d.normalized() * D
	var ca := clampf((a1 * a1 + D * D - a2 * a2) / (2.0 * a1 * D), -1, 1); var bend := acos(ca) * (1.0 if f else -1.0); var c := l + d.normalized().rotated(bend) * a1; var h := l + d
	var ang := func(p: Vector2, q: Vector2, p0: Vector2, q0: Vector2) -> float: return -angle_difference((q0 - p0).angle(), (q - p).angle())
	var par := (pitch * .45 if f else pitch); var rU: float = -sw; var gL: float = ang.call(l, c, L, C); var gC: float = ang.call(c, h, C, H); var gU: float = rU + (pitch * (.45 if f else 1.0)); var hoof: float = lerpf(0.0, .95 if f else .8, air) + clampf(-z * .9, -.1, .55) * (1.0 if y <= 0.0 else .4)
	var P := "f" if f else "h"; _rot(P + "U" + s, gU - par); _rot(P + "L" + s, gL - gU); _rot(P + "C" + s, gC - gL); _rot(P + "H" + s, hoof - gC)
