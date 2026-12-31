extends Node3D
# Passengers on the platform: they wait, walk to the coaches, climb in, and others get off.
var game
var base := Transform3D()
var at := ""
var folk: Array = []
const TINT := [Color(1, 1, 1), Color(.62, .66, .85), Color(.75, .55, .42), Color(.55, .70, .58), Color(.95, .82, .62), Color(.50, .46, .50), Color(.88, .60, .62)]
func clear() -> void:
	for f in folk: if is_instance_valid(f): f.queue_free()
	folk.clear(); at = ""
func _spawn(p: Vector3, back := false) -> Folk:
	var f: Folk = Folk.make(["lady", "gent", "lady", "gent", "clerk"][randi() % 5], "idle2" if randf() < .5 else "idle"); add_child(f); f.position = p; f.rotation.y = PI + randf_range(-.7, .7) if not back else randf_range(-.4, .4); f.set_tint(TINT[randi() % TINT.size()]); f.scale = Vector3.ONE * randf_range(.95, 1.04); f.speed = randf_range(1.15, 1.55); folk.append(f); return f
func wait_at(q: Dictionary, n: int) -> void:
	if at == q.id: return
	clear(); at = q.id; base = game.world._level(game.world.at_track(q.s)); global_transform = base * Transform3D(Basis(), Vector3(0, .55, 0))
	for i in n: _spawn(Vector3(randf_range(-26.0, 16.0), 0, [5.4, 6.2, 6.9][i % 3] + randf() * .5))
func doors() -> Array:            # where the coaches stand along this platform
	var o := []; var c = game.tr.con
	for i in c.veh.size(): if c.veh[i].kind == "coach":
		for e in [-6.6, 6.6]: var p: Vector3 = base.affine_inverse() * (game.tr.nodes[i].global_transform * Vector3(e, 0, 0)); if absf(p.x) < 62.0: o.append(p.x)
	return o
func board() -> void:
	var ds := doors(); if ds.is_empty(): return
	for f in folk:
		if not is_instance_valid(f): continue
		var best: float = ds[0]
		for x in ds: if absf(x - f.position.x) < absf(best - f.position.x) + randf() * 3.0: best = x
		var t: Tween = f.create_tween(); t.tween_interval(randf_range(0.0, 1.8)); t.tween_callback(func(): if is_instance_valid(f): f.go([Vector3(best + randf_range(-.4, .4), 0, 3.4), Vector3(best, 0, 2.35)], func(): _climb(f)))
func _climb(f: Folk) -> void: var t := f.create_tween(); t.tween_property(f, "position", f.position + Vector3(0, .55, -.9), .55); t.tween_callback(func(): folk.erase(f); f.queue_free())
func alight(n: int) -> void:
	var ds := doors(); if ds.is_empty(): return
	for i in n:
		var x: float = ds[randi() % ds.size()]; var t := create_tween(); t.tween_interval(i * .55 + randf() * .3)
		t.tween_callback(func(): var f := _spawn(Vector3(x, .5, 1.5), true); f.play("walk", 0.0); var u := f.create_tween(); u.tween_property(f, "position", Vector3(x, 0, 2.5), .6); u.tween_callback(func(): if is_instance_valid(f): var dx: float = -7.6 if x < 4.0 else 20.0; f.go([Vector3(x + randf_range(-1, 1), 0, 4.9), Vector3(dx + randf_range(-.4, .4), 0, 7.6 if dx < 0.0 else 6.6), Vector3(dx, 0, 9.8 if dx < 0.0 else 6.9)], func(): if dx < 0.0: folk.erase(f); f.queue_free())))
