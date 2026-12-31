extends Node3D
# All sound follows the simulation: chuffs come from the wheels, clacks from real rail joints.
var tr
var world
var loops := {}
var chuffs: Array = []
var clacks: Array = []
var pool: Array = []
var ci := 0
var ki := 0
var pi_ := 0
var joints := {}
var queue: Array = []
var was_whistle := false
var was_door := 0.0
var pour := ""
var duck := 0.0              # the train steps back while Amos talks
var cab := true
var bell_side := 0
var amb := {}
var wl := 0.0
static var S := {}
static func snd(n: String) -> AudioStream:
	if not S.has(n): S[n] = load("res://audio/%s.ogg" % n)
	return S[n]
func setup(t, w) -> void:
	tr = t; world = w; AudioServer.set_bus_mute(AudioServer.get_bus_index("World"), true)
	if AudioServer.get_bus_effect_count(0) == 0: var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -1.0; AudioServer.add_bus_effect(0, lim)
	for n in ["roll_loop", "boiler_loop", "hiss_loop", "safety_loop", "brake_loop", "whistle_loop", "inj", "squeal"]:
		var p := AudioStreamPlayer3D.new(); var st: AudioStreamOggVorbis = snd({"inj": "hiss_loop", "squeal": "brake_loop"}.get(n, n)).duplicate(); st.loop = true; p.stream = st; p.bus = "World"; p.unit_size = 14.0; p.max_distance = 900.0; p.volume_db = -80; p.attenuation_filter_cutoff_hz = 9000; add_child(p); p.play(); loops[n] = p
	loops.whistle_loop.unit_size = 60.0; loops.whistle_loop.max_distance = 3000.0; loops.inj.pitch_scale = 1.7
	for i in 8: chuffs.append(_p3(26.0, 1600.0)); clacks.append(_p3(9.0, 260.0))
	for i in 6: pool.append(_p3(12.0, 500.0))
	for n in ["birds_loop", "crickets_loop", "wind_loop", "river_loop"]:
		var p := AudioStreamPlayer.new(); var st: AudioStreamOggVorbis = snd(n).duplicate(); st.loop = true; p.stream = st; p.bus = "World"; p.volume_db = -80; add_child(p); p.play(); amb[n] = p
func _p3(u: float, m: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = "World"; p.unit_size = u; p.max_distance = m; p.attenuation_filter_cutoff_hz = 7000; p.attenuation_filter_db = -14; add_child(p); return p
func one(n: String, at: Vector3, db := 0.0, pitch := 1.0) -> void:
	var p: AudioStreamPlayer3D = pool[pi_]; pi_ = (pi_ + 1) % pool.size(); p.stream = snd(n); p.global_position = at; p.volume_db = db; p.pitch_scale = pitch * randf_range(.97, 1.03); p.play()
func ui(n: String, db := -6.0) -> void:
	var p := AudioStreamPlayer.new(); p.stream = snd(n); p.bus = "UI"; p.volume_db = db; add_child(p); p.play(); p.finished.connect(p.queue_free)
func foot(kind: String) -> void:
	var p := AudioStreamPlayer.new(); p.stream = snd("step%d" % (randi() % 6)); p.bus = "World"; p.volume_db = -13.0; p.pitch_scale = randf_range(.92, 1.08) * (1.0 if kind == "wood" else 1.25); add_child(p); p.play(); p.finished.connect(p.queue_free)
func lv(p, lin: float, dt: float) -> void:
	var c := db_to_linear(p.volume_db); p.volume_db = linear_to_db(maxf(lerpf(c, lin, clampf(dt * 7.0, 0, 1)), .00005))
var hold := 6                # a new 3D player sounds at full volume for a moment, so the bus stays shut for the first few frames
var rise := 0.0             # the world fades in after loading, it never starts at full volume
func still() -> void:        # nothing the game does while it loads may be heard
	was_whistle = false; wl = 0.0; was_door = tr.door_open; rise = 0.0; queue.clear(); joints.clear()
	for k in loops: loops[k].volume_db = -80.0
	for k in amb: amb[k].volume_db = -80.0
	for p in pool + chuffs + clacks: p.stop()
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("World"), -60.0)
func update(dt: float) -> void:
	if tr.nodes.is_empty(): return
	if hold > 0: hold -= 1; still(); AudioServer.set_bus_mute(AudioServer.get_bus_index("World"), hold > 0); return
	var st = tr.steam; var v: float = absf(tr.con.speed()); var t: Transform3D = tr.loco_tf(); var tn: float = tr.tunnel
	if tr.beat:
		var ex: float = st.exhaust; var rate: float = (v + st.slip) / (TAU * .7) * 4.0
		if st.parts.wheels < .55 and v > 2.0 and tr.last_beat % 4 == 0: one("clack%d" % (randi() % 4), t * Vector3(0, .6, 0), lerpf(2.0, -14.0, st.parts.wheels / .55), .42)
		if ex > .02 or st.chest > 6.0:
			var p: AudioStreamPlayer3D = chuffs[ci]; ci = (ci + 1) % chuffs.size(); p.stream = snd("chuff%d" % ([0, 1, 3, 4, 2, 5, 6, 7][(tr.last_beat + (randi() % 2) * 4) % 8])); p.global_position = t * Vector3(3.9, 4.8, 0); p.pitch_scale = float(st.TYPES[st.kind].tone) * lerpf(.80, 1.06, clampf(rate / 14.0, 0, 1)) * randf_range(.97, 1.03) * [1.0, .965, 1.02, .98][tr.last_beat % 4]; p.volume_db = linear_to_db(clampf(.10 + ex * 1.05, .03, 1.2)) + [0.0, -1.4, -.3, -1.0][tr.last_beat % 4] - clampf(rate - 9.0, 0, 9) * .55 + 2.0 - (1.0 - st.parts.valves) * [0.0, 14.0, 2.0, 9.0][tr.last_beat % 4]; p.play()
		elif v > .4 and tr.last_beat % 2 == 0: one("clack%d" % (randi() % 4), t * Vector3(0, .7, 0), -24.0, .62)
	if tr.beat2 and tr.steam2 and (tr.steam2.exhaust > .02):
		var p2: AudioStreamPlayer3D = chuffs[ci]; ci = (ci + 1) % chuffs.size(); p2.stream = snd("chuff%d" % (randi() % 8)); p2.global_position = tr.nodes[2].global_transform * Vector3(3.9, 4.8, 0); p2.pitch_scale = randf_range(.88, .95); p2.volume_db = linear_to_db(clampf(.08 + tr.steam2.exhaust * .8, .03, 1.0)) - 3.0; p2.play()
	# rail joints every 11.9 m, one for each truck
	var n: int = mini(tr.con.veh.size(), 6)
	for i in n:
		var q: Dictionary = tr.con.veh[i]; var h: float = tr.HALF[q.kind]
		for e in [h, -h]:
			var key := i * 2 + (1 if e > 0 else 0); var j := int(floor((q.s + e) / 11.9))
			if joints.get(key, j) != j and v > .3:
				var at: Vector3 = tr.nodes[i].global_transform * Vector3(e * tr.con.dir, .1, 0); queue.append([0.0, at, i]); queue.append([1.76 / maxf(v, .5), at, i])
			joints[key] = j
	for k in range(queue.size() - 1, -1, -1):
		queue[k][0] -= dt
		if queue[k][0] <= 0.0:
			var p: AudioStreamPlayer3D = clacks[ki]; ki = (ki + 1) % clacks.size(); p.stream = snd("clack%d" % (randi() % 4)); p.global_position = queue[k][1]; p.volume_db = lerpf(-15.0, -4.0, clampf(v / 15.0, 0, 1)); p.pitch_scale = randf_range(.92, 1.06); p.play(); queue.remove_at(k)
	for k in loops: loops[k].global_position = t * (Vector3(-2, 2.6, 0) if k != "roll_loop" else Vector3(-6, .4, 0))
	lv(loops.roll_loop, pow(clampf(v / 17.0, 0, 1), .8) * .9, dt); loops.roll_loop.pitch_scale = lerpf(.62, 1.15, clampf(v / 20.0, 0, 1)); lv(loops.boiler_loop, .16 + st.heat * .16, dt)
	lv(loops.hiss_loop, tr.cocks_open * .55 + (st.regulator * .06 if st.chest > 5.0 else 0.0) + clampf(st.brake_cyl - st.brake, 0, 1) * .5 + st.leak * 1.5, dt); lv(loops.safety_loop, .8 if st.safety else 0.0, dt); lv(loops.inj, .22 if st.injector and st.tender_water > 1 else 0.0, dt)
	lv(loops.brake_loop, st.brake_cyl * clampf(v / 1.5, 0, 1) * clampf(1.0 - (v - 3.0) / 9.0, 0, 1) * .5, dt); loops.brake_loop.pitch_scale = lerpf(.8, 1.02, clampf(v / 6.0, 0, 1)); var sq: float = maxf(get_parent().squeal, clampf(st.hot - .3, 0, .7) * .8 * clampf(v / 3.0, 0, 1)); lv(loops.squeal, sq * .42 * (.75 + .25 * sin(Time.get_ticks_msec() * .0023)), dt); loops.squeal.pitch_scale = 1.32 + .1 * sin(Time.get_ticks_msec() * .0011)
	var wh: bool = tr.whistle and st.psi > 20.0; if wh and not was_whistle: one("whistle_start", t * Vector3(-1, 4, 0), 6.0, float({"ten": 1.18, "deca": .80}.get(st.kind, 1.0)) * lerpf(.86, 1.0, clampf(st.psi / 150.0, 0, 1)))
	if was_whistle and not wh: one("whistle_end", t * Vector3(-1, 4, 0), 3.0)
	was_whistle = wh; wl = move_toward(wl, 1.0 if wh else 0.0, dt * (1.6 if wh else 9.0)); loops.whistle_loop.volume_db = linear_to_db(maxf(wl * 1.3, .00005)); loops.whistle_loop.pitch_scale = float({"ten": 1.18, "deca": .80}.get(st.kind, 1.0)) * lerpf(.86, 1.0, clampf(st.psi / 150.0, 0, 1))
	if tr.bell_on: 
		var sd := int(tr.bell_ph / PI); if sd != bell_side: bell_side = sd; one("bell", t * Vector3(1.7, 3.8, 0), -2.0)
	if tr.door_open > .3 and was_door <= .3: one("door", t * Vector3(-2.9, 2.1, 0), -5.0)
	if tr.door_open < .1 and was_door >= .1: one("door", t * Vector3(-2.9, 2.1, 0), -9.0, 1.15)
	was_door = tr.door_open
	if tr.con.clank > .09: one("clack%d" % (randi() % 4), tr.nodes[mini(2, tr.nodes.size() - 1)].global_position, clampf(linear_to_db(tr.con.clank) + 6.0, -26, 4), .55); 
	var d: float = 1.0 - world.night; var win: bool = world.season() == 3; var y: float = t.origin.y; var quiet := 1.0 - tn
	lv(amb.birds_loop, d * quiet * (.0 if win else .55) * clampf(1.2 - v / 14.0, .25, 1) * (1.0 - world.rain), dt); lv(amb.crickets_loop, world.night * quiet * (0.0 if win else .6), dt); lv(amb.wind_loop, quiet * clampf((y - 60.0) / 260.0 + v / 30.0 + world.rain * .4, .06, .8), dt)
	var rv := 0.0; if world.cam_pos.distance_to(Vector3(850, 55, 930)) < 260.0: rv = clampf(1.0 - world.cam_pos.distance_to(Vector3(850, 55, 930)) / 260.0, 0, 1) * .55
	lv(amb.river_loop, maxf(rv, .8 if pour == "water" else 0.0), dt)
	if pour == "coal" and randf() < dt * 3.0: one("shovel%d" % (randi() % 3), t * Vector3(-10, 3, 0), -4.0, .8)
	duck = lerpf(duck, 1.0 if get_parent().saying != "" else 0.0, clampf(dt * (6.0 if get_parent().saying != "" else 1.6), 0, 1))
	var bus := AudioServer.get_bus_index("World"); rise = move_toward(rise, 1.0, dt / 2.5); AudioServer.set_bus_volume_db(bus, -13.0 * duck + linear_to_db(maxf(rise * rise, .001))); var rb: AudioEffectReverb = AudioServer.get_bus_effect(bus, 0); rb.wet = lerpf(rb.wet, tn * .42 + .035, clampf(dt * 3, 0, 1)); var lp: AudioEffectLowPassFilter = AudioServer.get_bus_effect(bus, 1); lp.cutoff_hz = lerpf(lp.cutoff_hz, 6200.0 if cab else 18000.0, clampf(dt * 6, 0, 1))
