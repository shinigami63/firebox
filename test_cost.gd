extends Node
# What the people of a town cost each frame, in microseconds, without drawing: the busy saloon at eight in the evening against the empty platform.
var g; var F
func f(n := 1): for i in n: await get_tree().process_frame
func t(n: String, k: int, cb: Callable) -> void:
	var L := []; for i in k: var a := Time.get_ticks_usec(); cb.call(); L.append(Time.get_ticks_usec() - a)
	L.sort(); print("   %-34s %6d us, one in twenty %6d" % [n, L[k / 2], L[k * 19 / 20]])      # the middle one: other work on the machine doesn't count
func round_(nm: String) -> void:
	var tf = F.tf; print(nm, ": ", tf.nodes.size(), " people, ", tf.walkers.size(), " walkers, sitting ", tf.nodes.values().filter(func(q): return q.sit).size(), ", place ", F.under[3].m if F.under.size() > 3 and F.under[3] else "outside"); var dt := 1 / 45.0; var h: float = g.world.hour; var w: Vector3 = F.wp(); var T: String = tf.town
	t("foot.update, whole", 900, func(): F.update(dt)); t("townsfolk.update, whole", 900, func(): tf.update(dt, w)); tf.tick = 1e9; t("  between looks round", 900, func(): tf.update(dt, w)); t("  the look round, once in .8 s", 60, func(): tf.tick = 0.0; tf.update(dt, w)); tf.tick = 0.0
	t("  sounds", 900, func(): tf._sounds(dt, w)); t("  feet on the ground", 900, func(): tf._tread(dt)); t("towns.feel", 900, func(): g.world.towns.feel(w)); t("Solid.hit", 900, func(): F.Solid.hit(w.x, w.z, .3, w.y)); t("floor_at", 900, func(): F.floor_at(F.pos)); t("_near", 900, func(): F._near())
	var ppl := [w]; for q in tf.nodes.values() + tf.walkers: ppl.append(q.position)
	t("doors", 900, func(): g.world.towns.doors(dt, ppl)); if T != "": t("visitors", 300, func(): tf.visitors(T, h)); t("pianist", 900, func(): tf.pianist(T))
func _ready():
	seed(3); g = load("res://game/main.tscn").instantiate(); add_child(g); while g.mode != "title": await f(1)
	g.st.path = "user://cost.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; F = g.foot; g.set_process(false); g.set_physics_process(false); g.hush(); g.world.set_time(20.0); var T: Dictionary = g.world.towns.town("millbrook")
	F.pos = Vector2(20, 5); F.gy = F.floor_at(F.pos)[0]; g.world.update(1.0, F.wp(), 9999); for i in 60: F.tf.tick = 0.0; F.update(.03); await f(1)
	round_("platform")
	for q in T.b: if q.m == "saloon": F.pos = F._loc(q.t * Vector3(0, 0, 2.5)); F.gy = q.t.origin.y + .45; break
	g.world.update(1.0, F.wp(), 9999); for i in 120: F.tf.tick = 0.0; F.update(.03); await f(1)
	F.under = F.floor_at(F.pos); round_("saloon"); F.pos = Vector2(4, T.zs); F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos); g.world.set_time(12.0); for i in 90: F.tf.tick = 0.0; F.update(.03); await f(1)
	round_("street at noon"); var W = g.world; W.water_at(0, 0); var off := 0; var some := 0
	for i in 20000:       # the quick look-up must say the same as going through the whole river
		var k: int = (randi() % int(W.riv.size() / 12)) * 12; var x: float = W.riv[k] + randf_range(-90, 90); var z: float = W.riv[k + 2] + randf_range(-90, 90); if i % 40: continue
		var b := 1e9; var y := -999.0
		for q in range(0, W.riv.size(), 12): var d: float = absf(W.riv[q] - x) + absf(W.riv[q + 2] - z); if d < b: b = d; y = W.riv[q + 1]
		if b >= 60.0: y = -999.0
		some += 1; if absf(y - W.water_at(x, z)) > .001: off += 1
	print("OK   " if off == 0 else "BAD  ", "river height, ", some, " places, different ", off); print("DONE"); get_tree().quit()
