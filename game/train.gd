extends Node3D
# Draws the train: vehicles on the rails, moving rods, gauges, smoke and lights.
const Kit = preload("res://game/kit.gd")
const Steam = preload("res://game/steam.gd")
const Consist = preload("res://game/consist.gd")
const SPEC := {"loco": {front = 5.95, rear = 5.10, tare = LOCO}, "tender": {front = 3.75, rear = 3.98, tare = 30000.0}, "boxcar": {front = 5.78, rear = 5.78, tare = 15000.0}, "flat": {front = 5.98, rear = 5.98, tare = 13000.0}, "hopper": {front = 5.18, rear = 5.18, tare = 16000.0}, "coach": {front = 8.48, rear = 8.48, tare = 26000.0}}
const LOCO := 62000.0
const HALF := {"loco": 2.3, "tender": 2.15, "boxcar": 3.6, "flat": 3.8, "hopper": 3.2, "coach": 5.6}
const CR := 0.33
const LR := 2.95
const AX2 := -0.65
var steam := Steam.new()
var con := Consist.new()
var track
var world
var nodes: Array = []
var L := {}                 # loco parts by name
var base := {}
var smoke: GPUParticles3D
var cocks: Array = []
var safe: GPUParticles3D
var wsteam: GPUParticles3D
var fire_light: OmniLight3D
var head: SpotLight3D
var coal_node: Node3D
var coal_y := 0.0
var livery := Color(.055, .20, .105)
var door_open := 0.0
var door_t := 0.0
var valve := [0.0, 0.0, 0.0, 0.0]
var shovel_t := 0.0
var bell_on := false
var bell_ph := 0.0
var whistle := false
var pulse := 0.0
var last_beat := 0
var beat := false
var tunnel := 0.0
var hidden_kinds := []
var tsmoke: GPUParticles3D; var tsteam: GPUParticles3D      # smoke and steam that roll along the roof of a tunnel
var smoke_dark := 0.0
var cocks_open := 0.0
var wreck := false          # the crash moves the vehicles, not the track
var wisp: GPUParticles3D
var hotsmoke: GPUParticles3D
var steam2 = null            # the second engine, worked by its own crew
var L2 := {}
var base2 := {}
var smoke2: GPUParticles3D
var liv2 := Color(.05, .05, .06)
var lag := 0.0
var beat2 := false
var lb2 := 0
var crew_t := 0.0

func setup(w) -> void:
	world = w; track = w.track; con.track = track
	smoke = _puffs(150, 4.2, 1.0); wsteam = _puffs(26, .9, .35); safe = _puffs(40, 1.5, .5)
	tsmoke = _roll(120, 6.5); tsteam = _roll(40, 3.0)
	for i in 2: cocks.append(_puffs(30, 1.1, .45))
	wisp = _puffs(22, 1.0, .28); hotsmoke = _puffs(26, 1.8, .22)
	fire_light = OmniLight3D.new(); fire_light.light_color = Color(1, .42, .12); fire_light.omni_range = 5.5; fire_light.omni_attenuation = 1.3; fire_light.light_specular = .2; add_child(fire_light)
	head = SpotLight3D.new(); head.light_color = Color(1, .86, .62); head.spot_range = 150; head.spot_angle = 17; head.spot_attenuation = .7; head.light_energy = 0; add_child(head)

func _puffs(n: int, life: float, sc: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; p.randomness = .3; p.fixed_fps = 0; p.visibility_aabb = AABB(Vector3(-90, -20, -90), Vector3(180, 90, 180)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.draw_order = GPUParticles3D.DRAW_ORDER_REVERSE_LIFETIME
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 9; m.initial_velocity_min = 5; m.initial_velocity_max = 8; m.gravity = Vector3(.5, 1.1, .3); m.damping_min = 1.6; m.damping_max = 2.6; m.angle_min = -180; m.angle_max = 180; m.angular_velocity_min = -18; m.angular_velocity_max = 18; m.scale_min = .8 * sc; m.scale_max = 1.3 * sc
	var c := Curve.new(); c.add_point(Vector2(0, .12)); c.add_point(Vector2(.18, .42)); c.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(.04, Color(1, 1, 1, .85)); g.add_point(.35, Color(1, 1, 1, .5)); var gt := GradientTexture1D.new(); gt.gradient = g; m.color_ramp = gt; m.anim_offset_max = 1.0; p.process_material = m
	var q := QuadMesh.new(); q.size = Vector2(6.2, 6.2); var t := StandardMaterial3D.new(); t.albedo_texture = load("res://tex/smoke.png"); t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; t.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; t.vertex_color_use_as_albedo = true; t.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; t.billboard_keep_scale = true; t.particles_anim_h_frames = 2; t.particles_anim_v_frames = 2; t.particles_anim_loop = false; t.disable_receive_shadows = true; q.material = t; p.draw_pass_1 = q; add_child(p); return p

func _roll(n: int, life: float) -> GPUParticles3D:      # it hits the lining, spreads out and hangs there
	var p := _puffs(n, life, 1.0); var m: ParticleProcessMaterial = p.process_material; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = Vector3(.35, .05, .35); m.direction = Vector3.UP; m.spread = 62; m.initial_velocity_min = 1.0; m.initial_velocity_max = 2.4; m.gravity = Vector3(0, -.10, 0); m.damping_min = .9; m.damping_max = 1.7; m.scale_min = .44; m.scale_max = .70; var c := Curve.new(); c.add_point(Vector2(0, .16)); c.add_point(Vector2(.10, .62)); c.add_point(Vector2(1, 1)); var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	var q: QuadMesh = p.draw_pass_1; var t: StandardMaterial3D = q.material.duplicate(); t.proximity_fade_enabled = true; t.proximity_fade_distance = 1.3; t.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; t.distance_fade_min_distance = .5; t.distance_fade_max_distance = 3.2; var q2: QuadMesh = q.duplicate(); q2.material = t; p.draw_pass_1 = q2; p.emitting = false; return p
func make(kinds: Array, s: float, d: int) -> void:
	for n in nodes: n.queue_free()
	nodes.clear(); con.setup(kinds, s, d, SPEC)
	for q in con.veh:
		var mn: String = "flatm" if q.g == "tools" and q.kind == "flat" else (q.eng if q.kind == "loco" else q.kind); var m := Kit.model(mn); Kit.light(m, mn, 2600.0); add_child(m); nodes.append(m)
		if q.kind == "boxcar": Kit.sign_text(m, "F.B. & CO", Color(.92, .9, .84), Color(.26, .045, .03))
		var ld := m.find_child("load", true, false); if ld: ld.visible = q.load > 0.0
	L.clear(); base.clear()
	for n in Kit.parts(nodes[0]): L[String(n.name)] = n; base[String(n.name)] = n.position; n.set_instance_shader_parameter("org", n.position); n.set_instance_shader_parameter("cab", 1.0)
	coal_node = nodes[1].find_child("coal", true, false); coal_y = coal_node.position.y
	L2.clear(); base2.clear()
	if double():
		for n in Kit.parts(nodes[2]): L2[String(n.name)] = n; base2[String(n.name)] = n.position; n.set_instance_shader_parameter("org", n.position); n.set_instance_shader_parameter("cab", 1.0)
		if smoke2 == null: smoke2 = _puffs(90, 3.6, .95)
	else: steam2 = null
	if smoke2: smoke2.visible = double()
	repaint(); place()
func double() -> bool: return con.veh.size() > 3 and con.veh[2].kind == "loco"
func set_second(cond: float, col: Color) -> void:
	steam2 = Steam.new(); steam2.become(con.veh[2].eng); liv2 = col; for k in steam2.parts: steam2.parts[k] = cond
	steam2.fire = 210.0; steam2.heat = .7; steam2.psi = 142.0; steam2.water = .7; steam2.tender_coal = steam2.coal_cap; steam2.tender_water = steam2.water_cap; lag = 0.0; repaint()
func _crew(dt: float, v: float, wet: float) -> void:      # the second crew follows your lead, a moment behind
	var a = steam2; lag = lerpf(lag, steam.regulator if steam.brake_cyl < .25 else 0.0, clampf(dt * .9, 0, 1)); a.regulator = 0.0 if lag < .04 else lag; a.reverser = signf(steam.reverser) * clampf(.78 - absf(v) * .045, .30, .78) if absf(steam.reverser) > .05 else 0.0; a.sand = steam.sand; a.injector = a.water < .62 or (a.injector and a.water < .74); a.blower = a.psi < 110.0 and a.draft < .4
	crew_t -= dt; if crew_t <= 0.0 and a.fire + a.fresh < 225.0 and a.fresh < 20.0: a.shovel(); crew_t = 1.6
	a.step(dt, v, wet, 0.0)
func repaint() -> void:
	for i in nodes.size():
		var k: String = con.veh[i].kind; var w := lerpf(.75, .12, steam.condition) if i < 2 else .38
		Kit.paint(nodes[i], livery if k != "coach" else {"first": Color(.05, .10, .27), "second": Color(.06, .19, .10)}.get(con.veh[i].g, Color(.27, .06, .04)), Color(.42, .05, .025), w)
		if double() and i in [2, 3]: Kit.paint(nodes[i], liv2, Color(.42, .05, .025), lerpf(.75, .15, steam2.condition if steam2 else .6))
	Kit.param(nodes[0], "lit", 0.0)
	for i in nodes.size(): if con.veh[i].kind == "coach": Kit.param(nodes[i], "lit", 1.0)

func s_front() -> float: return con.veh[0].s
func dir() -> int: return con.dir
func loco_tf() -> Transform3D: return nodes[0].global_transform

func place() -> void:
	for i in nodes.size():
		var q: Dictionary = con.veh[i]; var t: Transform3D = track.frame(q.s, con.dir, HALF[q.kind]); var sp: float = absf(q.v); var tm := Time.get_ticks_msec() * .001
		var am := clampf(sp / 16.0, 0.0, 1.0); t.origin.y += sin(q.s * .52 + i) * .006 * am; t.basis = t.basis * Basis(Vector3.RIGHT, (sin(tm * 5.1 + i * 1.7) * .0035 + sin(q.s * .21 + i) * .004) * am)
		nodes[i].transform = t
		var tn: float = world.in_tunnel(q.s); if absf(tn - float(q.get("tn", -1.0))) > .02: q.tn = tn; Kit.param(nodes[i], "amb", lerpf(1.0, .05, tn)); for m in nodes[i].find_children("*", "MeshInstance3D", true, false): m.layers = 1 if tn < .6 else 2

func physics(dt: float, wet: float, helper := 0.0) -> void:
	var v := con.speed(); steam.step(dt, v, wet, 1.0 if world.season() == 3 else 0.0); con.drag = steam.drag
	if double() and steam2: _crew(dt, v, wet); con.te2 = steam2.te
	else: con.te2 = 0.0
	con.step(dt, steam.te + helper, steam.brake_cyl, steam.brake_power())

func animate(dt: float) -> void:
	if nodes.is_empty(): return
	if not wreck: place()
	var ph := steam.phase; var v := con.speed()
	rods(L, base, ph, con.veh[0].s * con.dir)
	if double() and steam2:
		rods(L2, base2, steam2.phase, con.veh[2].s * con.dir); var t2: Transform3D = nodes[2].global_transform; var b2 := int(steam2.phase / (PI / 2)); beat2 = b2 != lb2 and absf(v) > .05; lb2 = b2
		var p2: ParticleProcessMaterial = smoke2.process_material; var e2: float = steam2.exhaust * clampf(absf(v), 0, 1); smoke2.global_position = t2 * Vector3(3.92, 4.66, 0); var j3 := Vector3.UP * lerpf(1.6, 10.0, e2) + t2.basis.x * v * .75; p2.direction = j3.normalized(); p2.initial_velocity_min = j3.length() * .85; p2.initial_velocity_max = j3.length() * 1.1; smoke2.amount_ratio = clampf(.13 + e2 * .8, 0, 1); var l2 := _lum(); p2.color = Color(.62 * l2.r, .62 * l2.g, .63 * l2.b, clampf(.30 + e2 * .5, 0, .9)); smoke2.emitting = tunnel < .12
	# cab instruments and levers
	var jit := sin(Time.get_ticks_msec() * .043) * .006 * clampf(v, 0, 1)
	L["ndl_press"].rotation.x = deg_to_rad(-135 + 270 * clampf(steam.psi / 200.0 + jit, 0, 1)); L["ndl_chest"].rotation.x = deg_to_rad(-135 + 270 * clampf(steam.chest / 200.0 + jit, 0, 1)); L["ndl_brk"].rotation.x = deg_to_rad(-135 + 270 * clampf(steam.brake_cyl * .55, 0, 1))
	L["regulator"].rotation.x = lerpf(.38, -.62, steam.regulator); L["reverser"].rotation.z = -steam.reverser * .75; L["brake"].rotation.y = lerpf(.5, -1.2, steam.brake); var sl := sin(Time.get_ticks_msec() * .004) * .015 * clampf(absf(v) * .3, 0, 1); L["wfill"].scale.y = clampf(steam.water + sl, .02, 1.0)
	door_t = maxf(0.0, door_t - dt); door_open = move_toward(door_open, 1.0 if door_t > 0 else 0.0, dt * (4.0 if door_t > 0 else 2.2)); steam.door = door_open; L["door"].rotation.y = smoothstep(0.0, 1.0, door_open) * 1.7
	if bell_on: bell_ph += dt * 6.2
	else: bell_ph = lerpf(bell_ph, roundf(bell_ph / PI) * PI, clampf(dt * 3, 0, 1))
	var vo := [steam.injector, steam.blower, steam.sand, cocks_open > .3]
	for i in 4: valve[i] = move_toward(valve[i], 1.0 if vo[i] else 0.0, dt * 1.8); L["valve%d" % i].rotation.x = smoothstep(0.0, 1.0, valve[i]) * 7.3
	L["bell"].rotation.z = sin(bell_ph) * .75
	if coal_node: coal_node.position.y = coal_y - lerpf(.85, 0.0, clampf(steam.tender_coal / steam.coal_cap, 0, 1))
	RenderingServer.global_shader_parameter_set("g_fwd", loco_tf().basis.x); RenderingServer.global_shader_parameter_set("g_fire", clampf(steam.heat, 0, 1))
	# exhaust beats: four per wheel turn
	var bt := int(ph / (PI / 2)); beat = bt != last_beat and absf(v) + steam.slip > .05; last_beat = bt
	if beat: pulse = 1.0
	pulse = maxf(0.0, pulse - dt * 4.5)
	var t := loco_tf(); var fw := t.basis.x * v; var lum := _lum(); tunnel = world.in_tunnel(con.veh[0].s)
	smoke_dark = lerpf(smoke_dark, clampf(steam.fresh / 30.0, 0, 1), dt * .8)
	smoke.global_position = t * Vector3(3.92, 4.66, 0); var pm: ParticleProcessMaterial = smoke.process_material; var ex2 := steam.exhaust * clampf(absf(v) + steam.slip, 0, 1)
	var jet := lerpf(1.6, 11.0, ex2) * lerpf(.75, 1.25, pulse); pm.direction = (Vector3.UP * jet + fw * .75).normalized(); var j2 := (Vector3.UP * jet + fw * .75).length(); pm.initial_velocity_min = j2 * .85; pm.initial_velocity_max = j2 * 1.1; smoke.amount_ratio = clampf(.13 + steam.draft * .25 + ex2 * (.25 + pulse * .75), 0, 1); pm.scale_max = lerpf(.8, 1.4, ex2); pm.scale_min = pm.scale_max * .6
	var sc := Color(.93, .93, .95).lerp(Color(.13, .125, .12), clampf(smoke_dark * .85 + steam.draft * .12 + .12, 0, .9)); pm.color = Color(sc.r * lum.r, sc.g * lum.g, sc.b * lum.b, clampf(.32 + ex2 * .5 + smoke_dark * .3, 0, .92)); var quiet: bool = has_meta("nosmoke") and get_meta("nosmoke"); smoke.visible = not quiet; tsmoke.visible = not quiet; smoke.emitting = steam.fire > 5.0 and tunnel < .12
	var top := t * Vector3(3.92, 5.0, 0); var tl: float = .16 + .80 * world.lamp_at(top) if tunnel > 0.0 else 1.0; tsmoke.emitting = steam.fire > 5.0 and tunnel >= .12; tsmoke.global_position = top; tsmoke.amount_ratio = clampf(.10 + ex2 * .75 + steam.draft * .2, 0, 1)
	var tm: ParticleProcessMaterial = tsmoke.process_material; var pj := Vector3.UP * 1.5 + fw * .72; tm.direction = pj.normalized(); tm.spread = lerpf(50.0, 14.0, clampf(absf(v) / 8.0, 0, 1)); tm.initial_velocity_min = pj.length() * .7; tm.initial_velocity_max = pj.length() * 1.05; tm.color = Color(sc.r * tl, sc.g * tl * .84, sc.b * tl * .68, clampf(.34 + ex2 * .42 + smoke_dark * .2, 0, .85))
	tsteam.emitting = tunnel >= .12 and (steam.safety or whistle and steam.psi > 20); tsteam.global_position = t * (Vector3(-.55, 4.6, 0) if steam.safety else Vector3(-1.05, 4.7, 0)); var ts: ParticleProcessMaterial = tsteam.process_material; ts.direction = tm.direction; ts.spread = tm.spread; ts.initial_velocity_min = tm.initial_velocity_min; ts.initial_velocity_max = tm.initial_velocity_max; ts.color = Color(.95 * tl, .84 * tl, .72 * tl, .42)
	cocks_open = move_toward(cocks_open, 1.0 if steam.chest > 12.0 and absf(v) < 2.2 and absf(steam.reverser) > .05 else 0.0, dt * 2.0)
	for i in 2: _jet(cocks[i], t * Vector3(4.5, .45, (1.1 if i == 0 else -1.1)), (t.basis * Vector3(.5, -.1, 1.0 if i == 0 else -1.0)).normalized(), 5.0 * cocks_open + .1, cocks_open > .1, lum, fw)
	_jet(wisp, t * Vector3(3.6, 1.6, 1.0), (t.basis * Vector3(.3, .5, 1.0)).normalized(), 1.5 + steam.leak * 14.0, steam.leak > .05 and steam.psi > 25.0, lum, fw)
	hotsmoke.emitting = steam.hot > .35 and not wreck; if hotsmoke.emitting: hotsmoke.global_position = t * Vector3(-1.4, .75, 1.05); var hm: ParticleProcessMaterial = hotsmoke.process_material; hm.direction = (Vector3.UP * 1.4 + fw * .5).normalized(); hm.initial_velocity_min = 1.0 + v * .4; hm.initial_velocity_max = 1.6 + v * .5; hm.color = Color(.30 * lum.r, .29 * lum.g, .28 * lum.b, clampf(steam.hot, 0, .8))
	_jet(safe, t * Vector3(-.55, 3.9, 0), Vector3.UP, 13.0, steam.safety and tunnel < .12, lum, fw); _jet(wsteam, t * Vector3(-1.05, 4.1, 0), Vector3.UP, 8.0, whistle and steam.psi > 20 and tunnel < .12, lum, fw)
	# lights
	var ft := Time.get_ticks_msec() * .001; var fl := 1.0 + .07 * sin(ft * 5.1) + .05 * sin(ft * 8.7 + 1.3); RenderingServer.global_shader_parameter_set("g_door", smoothstep(0.0, 1.0, door_open) * fl); fire_light.global_position = t * Vector3(-3.15, 2.1, 0); fire_light.light_energy = steam.heat * smoothstep(0.0, 1.0, door_open) * 1.1 * fl; fire_light.visible = door_open > .02
	var dk := maxf(world.night, tunnel); head.global_transform = Transform3D(Basis.looking_at(t.basis.x - Vector3(0, .035, 0), Vector3.UP), t * Vector3(4.95, 3.84, 0)); head.light_energy = dk * 7.0; head.visible = dk > .03

func rods(P: Dictionary, B: Dictionary, ph: float, roll: float) -> void:
	for i in 5: if P.has("drv%d" % i): P["drv%d" % i].rotation.z = -ph
	for n in ["pilotw", "pilotw2"]: if P.has(n): P[n].rotation.z = -fposmod(roll / B[n].y, TAU)
	for sd in ["L", "R"]:
		var th := (0.0 if sd == "L" else PI / 2) - ph; var px := cos(th) * CR; var py := sin(th) * CR
		P["side" + sd].position = B["side" + sd] + Vector3(px, py, 0); P["main" + sd].position = B["main" + sd] + Vector3(px, py, 0); P["main" + sd].rotation.z = asin(-py / LR)
		P["cross" + sd].position = B["cross" + sd] + Vector3(px + sqrt(LR * LR - py * py) - LR, 0, 0)
		var ex := cos(th) * .15; var ey := sin(th) * .15; P["ecc" + sd].position = B["ecc" + sd] + Vector3(ex, ey, 0); P["ecc" + sd].rotation.z = atan2(.42 - ey, 1.5 - ex)

func _lum() -> Color:
	var s: DirectionalLight3D = world.sun; var a: Color = world.env.fog_light_color * .75; var c := a + s.light_color * clampf(s.light_energy, 0, 2) * .42; c = c.lerp(Color(.16, .11, .07), tunnel); return Color(minf(c.r, 1.1), minf(c.g, 1.1), minf(c.b, 1.1))
func _jet(p: GPUParticles3D, at: Vector3, d: Vector3, sp: float, on: bool, lum: Color, fw: Vector3) -> void:
	p.emitting = on; p.global_position = at; var m: ParticleProcessMaterial = p.process_material; var v := d * sp + fw * .8; m.direction = v.normalized(); m.initial_velocity_min = v.length() * .8; m.initial_velocity_max = v.length() * 1.1; m.color = Color(lum.r * .97, lum.g * .97, lum.b, .6)
func shovel() -> bool:
	if shovel_t > 0.0: return false
	if not steam.shovel(): return false
	shovel_t = .75; door_t = 1.15; return true
