extends Node3D
# A derailment, worked out by the physics engine: every vehicle becomes a real heavy body with couplings that can snap.
signal finished(info: Dictionary)
const BOX := { # size and centre of the two hulls of each vehicle: running gear, then body
	"loco": [Vector3(10.4, 1.5, 1.7), Vector3(.3, .86, 0), Vector3(10.0, 2.3, 2.3), Vector3(.0, 2.8, 0)], "tender": [Vector3(7.2, 1.1, 1.7), Vector3(0, .66, 0), Vector3(6.9, 2.0, 2.8), Vector3(0, 2.2, 0)],
	"boxcar": [Vector3(10.8, 1.0, 1.7), Vector3(0, .62, 0), Vector3(10.6, 2.6, 2.86), Vector3(0, 2.5, 0)], "flat": [Vector3(11.0, 1.1, 1.7), Vector3(0, .68, 0), Vector3(10.8, .3, 2.8), Vector3(0, 1.2, 0)],
	"hopper": [Vector3(9.4, 1.0, 1.7), Vector3(0, .62, 0), Vector3(9.2, 2.0, 2.9), Vector3(0, 2.25, 0)], "coach": [Vector3(16.0, 1.0, 1.7), Vector3(0, .62, 0), Vector3(15.8, 2.7, 2.86), Vector3(0, 2.55, 0)]}
var g; var tr; var world; var track
var bodies: Array = []; var data: Array = []; var bits: Array = []; var dust: Array = []; var joints: Array = []
var t := 0.0; var side := 1.0; var v0 := 0.0; var still := 0.0; var over := false; var boom := false; var dir := 1; var s0 := 0.0
var scrape: AudioStreamPlayer3D; var hiss: AudioStreamPlayer3D; var focus := Vector3.ZERO; var cam_at := Vector3.ZERO; var hit_t := 0.0; var y0 := 0.0
func begin(game, sgn: float, burst := false) -> void:
	g = game; tr = game.tr; world = game.world; track = world.track; side = sgn; boom = burst; dir = tr.dir(); s0 = tr.s_front(); v0 = maxf(tr.con.speed(), 0.6 if not burst else tr.con.speed()); y0 = track.pos(s0).y
	tr.wreck = true; Engine.physics_ticks_per_second = 90; _ground(); var mat := PhysicsMaterial.new(); mat.friction = .42; mat.bounce = .04; var slick := PhysicsMaterial.new(); slick.friction = .03
	for i in tr.nodes.size():
		var q: Dictionary = tr.con.veh[i]; var b := RigidBody3D.new(); b.mass = q.mass; b.physics_material_override = mat if i == 0 else slick; b.continuous_cd = true; b.angular_damp = .35; b.linear_damp = .02; b.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; b.center_of_mass = Vector3(0, 1.75 if q.kind in ["loco", "coach"] else 1.6, 0)
		var B: Array = BOX[q.kind]; for k in 2: var c := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = B[k * 2]; sh.margin = .03; c.shape = sh; c.position = B[k * 2 + 1]; b.add_child(c)
		add_child(b); b.global_transform = tr.nodes[i].global_transform.translated(Vector3(0, .06, 0)); b.linear_velocity = b.global_transform.basis.x * tr.con.speed(); b.contact_monitor = true; b.max_contacts_reported = 4; b.body_entered.connect(_hit.bind(i)); bodies.append(b); data.append({on = i > 0, at = .30 + .30 * i + randf() * .2, s = q.s, kind = q.kind, load = q.load, g = q.g})
	for i in range(1, bodies.size()):
		var p := PinJoint3D.new(); add_child(p); p.global_position = bodies[i].global_transform * Vector3(float(tr.SPEC[data[i].kind].front) - .3, .95, 0); p.node_a = bodies[i - 1].get_path(); p.node_b = bodies[i].get_path(); joints.append([p, randf_range(.5, 1.6) if v0 > 11.0 or burst else 99.0])
	var L: RigidBody3D = bodies[0]; var B0 := L.global_transform.basis; var hard := clampf((v0 - 6.0) / 16.0, 0.0, 1.0)
	L.linear_velocity += B0.z * side * (1.9 + v0 * .16); L.angular_velocity = B0.y * -side * (.10 + hard * .42) + B0.x * side * (.12 + hard * 1.15)
	if boom:
		L.linear_velocity += Vector3.UP * 5.5 + B0.z * side * 2.5; L.angular_velocity += B0.x * side * 1.3 + B0.z * .5
		for k in 14: _bit("iron", L.global_transform * Vector3(randf_range(-2.0, 3.0), 3.0, randf_range(-.6, .6)), Vector3(randf_range(-9, 9), randf_range(8, 19), randf_range(-9, 9)), Vector3(randf_range(.2, .9), randf_range(.04, .3), randf_range(.2, .8)))
	for i in mini(4, bodies.size()): var d: GPUParticles3D = tr._puffs(60, 3.0, .95); var m: ParticleProcessMaterial = d.process_material; m.spread = 60; m.gravity = Vector3(0, -.6, 0); dust.append(d); d.emitting = false
	var st: GPUParticles3D = tr._puffs(110, 3.6, 1.0); st.set_meta("steam", 1); dust.append(st); var sm: ParticleProcessMaterial = st.process_material; sm.spread = 38 if not boom else 80
	scrape = _loop("brake_loop", .44); hiss = _loop("hiss_loop", .8)
	focus = L.global_transform * Vector3(0, 2, 0); var F: Transform3D = track.frame(clampf(s0 + dir * (10.0 + v0 * 1.1), 5, track.length - 5), dir); var away := -side; cam_at = F.origin + F.basis.z * away * (11.0 + v0 * .22) + Vector3(0, 3.4, 0)
	if world.in_tunnel(s0) > 0: cam_at = F.origin + Vector3(0, 3.6, 0)
	cam_at.y = maxf(cam_at.y, world.height(cam_at.x, cam_at.z) + 2.0); _bang(3.0, .30)
func _loop(n: String, pitch: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.stream = g.sound.loops[n].stream; p.bus = "World"; p.unit_size = 22; p.max_distance = 900; p.pitch_scale = pitch; p.volume_db = -60; add_child(p); p.play(); return p
func _ground() -> void:
	# a strip of solid ground along the line, with the track bed, tunnel walls and bridge edges in it
	var W := [-46.0, -32.0, -22.0, -15.0, -10.0, -7.0, -5.0, -3.6, -2.9, -1.7, 0.0, 1.7, 2.9, 3.6, 5.0, 7.0, 10.0, 15.0, 22.0, 32.0, 46.0]; var B := {-2.9: -.95, -1.7: -.235, 0.0: -.215, 1.7: -.235, 2.9: -.95}; var rows := []; var a: float = tr.con.veh[-1].s - dir * 12.0; var n := int((absf(a - s0) + 110.0) / 2.5)
	for i in n:
		var s: float = a + dir * i * 2.5; var f: Transform3D; var past := 0.0; if s < 2.0 or s > track.length - 2.0: past = absf(s - clampf(s, 2.0, track.length - 2.0))
		f = track.frame(clampf(s, 2.0, track.length - 2.0), 1); f.origin += f.basis.x * past * (1.0 if s > 2.0 else -1.0); var r := []; var tn: bool = world.in_tunnel(s) > 0.02; var br: bool = world.info.bridges.any(func(w): return s > w[0] and s < w[1])
		for w in W:
			var p: Vector3 = f.origin + f.basis.z * w; var h: float = world.height(p.x, p.z)
			if B.has(w): h = f.origin.y + B[w] if (br or tn) else maxf(h, f.origin.y + B[w])
			elif tn: h = f.origin.y + (7.0 if absf(w) > 3.0 else -.3)
			r.append(Vector3(p.x, h, p.z))
		rows.append(r)
	var F := PackedVector3Array()
	for i in rows.size() - 1: for j in W.size() - 1:
		var q: Array = [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i + 1][j]]; F.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var sh := ConcavePolygonShape3D.new(); sh.backface_collision = true; sh.set_faces(F); var c := CollisionShape3D.new(); c.shape = sh; var b := StaticBody3D.new(); b.add_child(c); var m := PhysicsMaterial.new(); m.friction = 1.0; b.physics_material_override = m; add_child(b)
func _bang(db: float, pitch: float) -> void: g.sound.one("clack%d" % (randi() % 4), bodies[0].global_position, db + 4.0, pitch); g.sound.one("clack%d" % (randi() % 4), bodies[0].global_position, db, pitch * .62)
func _hit(_o, i: int) -> void:
	var v: float = bodies[i].linear_velocity.length(); if hit_t > 0.0 or v < 1.6: return
	hit_t = .10; g.sound.one("clack%d" % (randi() % 4), bodies[i].global_position, clampf(v * .8 - 2.0, -8, 10), randf_range(.24, .5)); g.shake = maxf(g.shake, minf(1.6, v * .08))
func _bit(mat: String, at: Vector3, vel: Vector3, sz: Vector3, round_ := false) -> void:
	var b := RigidBody3D.new(); b.mass = maxf(20.0, sz.x * sz.y * sz.z * 900.0); var c := CollisionShape3D.new(); var mi := MeshInstance3D.new(); var me := SurfaceTool.new()
	var k: int = load("res://game/kit.gd").MATS.find(mat); me.begin(Mesh.PRIMITIVE_TRIANGLES); me.set_color(Color(1, (k + .5) / 32.0, 0)); var bm: PrimitiveMesh
	if round_: var cy := CylinderMesh.new(); cy.top_radius = sz.y; cy.bottom_radius = sz.y; cy.height = sz.x; cy.radial_segments = 12; cy.rings = 1; bm = cy; var cs := CylinderShape3D.new(); cs.radius = sz.y; cs.height = sz.x; c.shape = cs
	else: var bx := BoxMesh.new(); bx.size = sz; bm = bx; var bs := BoxShape3D.new(); bs.size = sz; c.shape = bs
	var ar := bm.get_mesh_arrays(); var col := PackedColorArray(); col.resize(ar[Mesh.ARRAY_VERTEX].size()); col.fill(Color(1, (k + .5) / 32.0, 0)); ar[Mesh.ARRAY_COLOR] = col; var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar); am.surface_set_material(0, load("res://game/kit.gd").uber); mi.mesh = am; b.add_child(c); b.add_child(mi); add_child(b); b.global_position = at; b.linear_velocity = vel; b.angular_velocity = Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)); bits.append(b)
func _spill(i: int) -> void:
	var q: Dictionary = data[i]; if q.load <= 0.0 or q.get("spilt", false): return
	q.spilt = true; var b: RigidBody3D = bodies[i]; var ld: Node3D = tr.nodes[i].find_child("load", true, false)
	if q.kind == "flat" and ld:
		var crate: bool = q.g == "tools"; ld.visible = false
		for k in (12 if not crate else 6):
			var at: Vector3 = b.global_transform * (Vector3(randf_range(-.2, .2), 1.55 + (k / 4) * .42, -.75 + (k % 4) * .5) if not crate else Vector3(-4.0 + (k % 3) * 4.0, 1.9 + (k / 3) * 1.1, randf_range(-.3, .3))); _bit("wood" if not crate else "plank", at, b.linear_velocity + Vector3(0, 1.0, 0), Vector3(9.4, .2, .2) if not crate else Vector3(1.7, 1.0, 1.5), not crate)
			if not crate: bits[-1].global_basis = b.global_basis * Basis(Vector3.BACK, PI / 2)
	elif q.kind == "hopper":
		if ld: ld.visible = false
		for k in 26: _bit("coal", b.global_transform * Vector3(randf_range(-3.8, 3.8), 3.3, randf_range(-1, 1)), b.linear_velocity + Vector3(0, 1, 0), Vector3.ONE * randf_range(.22, .5))
	elif q.kind == "boxcar": for k in 5: _bit("red", b.global_transform * Vector3(randf_range(-4, 4), 2.6, side * 1.7), b.linear_velocity * .8 + b.global_basis.z * side * 2.0, Vector3(randf_range(.8, 2.2), .05, .22))
func _physics_process(dt: float) -> void:
	if bodies.is_empty(): return
	t += dt; hit_t -= dt; var vmax := 0.0; var L: RigidBody3D = bodies[0]
	Engine.time_scale = move_toward(Engine.time_scale, .32 if t > .22 and t < 1.05 and v0 > 8.0 else 1.0, dt * 5.0)
	for i in bodies.size():
		var b: RigidBody3D = bodies[i]; var q: Dictionary = data[i]; var v: float = b.linear_velocity.length(); vmax = maxf(vmax, v)
		if q.on: # still held by the rails until its turn comes
			q.s += dir * b.linear_velocity.dot(b.global_basis.x) * dt; var f: Transform3D = track.frame(clampf(q.s, 3, track.length - 3), dir); var off: float = (b.global_position - f.origin).dot(f.basis.z); b.apply_central_force(f.basis.z * (-off * 60.0 - b.linear_velocity.dot(f.basis.z) * 11.0) * b.mass); var ya: float = b.global_basis.x.cross(f.basis.x).y; b.apply_torque(Vector3.UP * (ya * 70.0 - b.angular_velocity.y * 14.0) * b.mass)
			if t > q.at * (14.0 / maxf(v0, 7.0)) or absf(off) > .7:
				q.on = false; var pm := PhysicsMaterial.new(); pm.friction = .8; b.physics_material_override = pm; var z := side * (1.0 if i % 2 == 0 else -1.0); var h := clampf((v - 5.0) / 16.0, 0, 1)
				b.apply_central_impulse(b.global_basis.z * z * b.mass * (.4 + v * .15)); b.angular_velocity += b.global_basis.x * z * (.12 + h * 1.0) - Vector3.UP * z * h * .55
		if b.global_basis.y.y < .72: _spill(i)
		tr.nodes[i].global_transform = b.global_transform
	for j in joints: if j[0] and t > j[1]: j[0].queue_free(); j[0] = null
	focus = focus.lerp(L.global_transform * Vector3(-4.0, 1.4, 0), clampf(dt * 5.0, 0, 1))
	if t > .75 and not data[0].get("dug", false): data[0].dug = true; var pm := PhysicsMaterial.new(); pm.friction = .9; L.physics_material_override = pm
	# the camera walks in towards the wreck
	var cd := cam_at - focus; var want := 15.0 if t < 3.0 else 12.5; if cd.length() > want: cam_at = cam_at.lerp(focus + cd.normalized() * want + Vector3(0, 1.0, 0), clampf(dt * 1.1, 0, 1)); cam_at.y = maxf(cam_at.y, world.height(cam_at.x, cam_at.z) + 1.7)
	var lum: Color = tr._lum()
	for i in dust.size():
		var d: GPUParticles3D = dust[i]; var m: ParticleProcessMaterial = d.process_material
		if d.has_meta("steam"): var k := clampf(1.0 - t / (9.0 if not boom else 14.0), 0, 1); d.emitting = k > .02 and (v0 > 7.0 or boom); d.amount_ratio = clampf(k, .05, 1); d.global_position = L.global_transform * Vector3(1.6, 2.4, 0); m.direction = Vector3.UP; m.initial_velocity_min = 3.0 + 9.0 * k; m.initial_velocity_max = 5.0 + 15.0 * k; m.color = Color(lum.r * .95, lum.g * .95, lum.b * .96, .75)
		else: var b: RigidBody3D = bodies[i]; var v: float = b.linear_velocity.length(); d.emitting = v > 1.2 and not data[i].on; d.amount_ratio = clampf(v / 9.0, .1, 1); d.global_position = b.global_transform * Vector3(randf_range(-4, 4), .7, 0); m.direction = (Vector3.UP + b.linear_velocity * .08).normalized(); m.initial_velocity_min = 1.0; m.initial_velocity_max = 2.0 + v * .4; m.color = Color(.46 * lum.r, .37 * lum.g, .27 * lum.b, .7)
	scrape.global_position = L.global_position; scrape.volume_db = linear_to_db(clampf(vmax / 12.0, .0005, 1.1)) + 3.0; scrape.pitch_scale = lerpf(.3, .55, clampf(vmax / 16.0, 0, 1)); hiss.global_position = L.global_position; hiss.volume_db = linear_to_db(clampf(1.2 - t / 9.0, .0005, 1.0)) if v0 > 7.0 or boom else -60.0
	still = still + dt if vmax < .5 else 0.0
	if not over and ((still > 1.3 and t > 3.5) or t > 13.0):
		over = true; Engine.time_scale = 1.0; var up: float = L.global_basis.y.y; var fell: float = y0 - L.global_position.y; var off := 0
		for b in bodies: if b.global_basis.y.y < .8: off += 1
		finished.emit({up = up, fell = fell, tipped = off, v = v0, boom = boom, cars = bodies.size() - 2})
func camera(cam: Camera3D, dt: float, shake: float) -> void:
	cam.fov = lerpf(cam.fov, 58.0, clampf(dt * 4, 0, 1)); var p := cam_at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * shake * .05; if p.distance_to(focus) > 1.0: cam.look_at_from_position(p, focus)
func _exit_tree() -> void: Engine.time_scale = 1.0; Engine.physics_ticks_per_second = 30; tr.wreck = false; for d in dust: d.queue_free()
