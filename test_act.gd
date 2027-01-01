extends Node
# What other pages call: Myself.act for every kind, with and without a place, and the portrait. He must be back where he was, and every call must come back
const Myself = preload("res://game/myself.gd")
var calls := 0
func _back() -> void: calls += 1
func _ready():
	seed(4); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://act.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; var F = g.foot; g.hush(); var n := 0; var bad := 0
	for m in ["hero", "nora"]:
		g.st.d.me.model = m; await get_tree().create_timer(.3).timeout
		for k in ["eat", "drink", "sleep", "wash", "sit"]:
			for at in [null, Transform3D(Basis(Vector3.UP, 1.0), F.wp() + Vector3(0, .0, .8)), Transform3D(Basis(Vector3.UP, 1.0), F.wp() + Vector3(4, 0, 0))]:
				var p: Vector3 = F.me.global_position; var pos: Vector2 = F.pos; n += 1; Myself.act(k, at, 2.0, _back); F.stick = Vector2(0, -1); await get_tree().create_timer(1.0).timeout; if F.me.doing != k or F.pos.distance_to(pos) > .01: bad += 1; print("  not doing ", k, " ", at)
				F.stick = Vector2.ZERO; await get_tree().create_timer(1.6).timeout; if F.me.doing != "" or F.me.global_position.distance_to(p) > .05 or absf(F.me.global_basis.y.y - 1.0) > .001: bad += 1; print("  not back after ", k, " ", at, " ", F.me.global_position, " ", p)
	print("OK   " if bad == 0 and calls == n else "BAD  ", n, " things done, called back ", calls, ", wrong ", bad); var pg = Myself.portrait(Vector2i(300, 460)); add_child(pg); await get_tree().create_timer(1.0).timeout; print("OK   portrait ", pg.size, " ", pg.f.who); pg.queue_free()
	g.accept(g.st.d.jobs[0]); await get_tree().create_timer(2.5).timeout; F.board(); await get_tree().create_timer(2.5).timeout; calls = 0; Myself.act("eat", null, 1.0, _back); await get_tree().create_timer(1.5).timeout; print("OK   " if calls == 1 else "BAD  ", "called back in the cab, mode ", g.mode)
	for v in 5: g.view = v; g._press("shovel"); await get_tree().create_timer(1.2).timeout
	print("OK   all views in the cab"); print("DONE"); get_tree().quit()
