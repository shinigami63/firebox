extends Node
# Presses everything, everywhere, at random, to find what breaks.
var g; var r := RandomNumberGenerator.new(); var seen := {}; var n := 0
func buttons() -> Array:
	var o := []
	for c in [g.ui.root]: for b in c.find_children("*", "BaseButton", true, false): if b.is_visible_in_tree() and not b.disabled: o.append(b)
	return o
func label(b) -> String:
	if b is Button and b.text != "": return b.text
	var l = b.find_children("*", "Label", true, false); return l[0].text if l.size() else b.get_class()
func _ready():
	r.seed = int(OS.get_environment("SEED")); seed(r.seed); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://monkey_%d.json" % r.seed; g.start(true, r.seed % 2 == 0); await get_tree().create_timer(1.0).timeout; var T0 := Time.get_ticks_msec(); var lim := int(OS.get_environment("SECS")) * 1000
	while Time.get_ticks_msec() - T0 < lim:
		n += 1; g.st.d.cash = maxf(g.st.d.cash, 300.0 if r.randf() < .7 else 30000.0); if r.randf() < .02: g.st.d.own = true
		if g.mode == "foot" and not g.modal:
			var T: Dictionary = g.world.towns.T[g.world.towns.T.keys()[r.randi() % g.world.towns.T.size()]] if r.randf() < .4 else g.world.towns.town(g.foot.here()); if T.is_empty(): T = g.world.towns.town("millbrook")
			var q: Dictionary = T.b[r.randi() % T.b.size()]; var w: Vector3 = q.t * Vector3(0, 0, 2.0); g.foot.pos = g.foot._loc(w); g.foot.gy = g.foot.floor_at(g.foot.pos)[0]; g.world.update(1.0, w, 9999); for i in 4: await get_tree().process_frame
			var k: int = r.randi() % 9; g.foot.under = g.foot.floor_at(g.foot.pos); g.foot.door = q; print("@ ", n, " ", T.id, " ", q.m, " act ", k)
			match k:
				0, 1, 2, 3: g.pages.place(q.m)
				4: var L = g.st.life.here(T.id); if L.size(): var id: String = L[r.randi() % L.size()].id; g.foot.with = id; g.pages.meet(id)
				5: g.pages.notebook(["you", "people", "news", "book"][r.randi() % 4])
				6: g.pages.map()
				7: g.foot.with = ["clerk", "master", "banker", "mech"][r.randi() % 4]; g.ui.solo = g.foot.with; g.ui.office(["jobs", "contracts", "bank", "garage", "trains", "books"][r.randi() % 6])
				8: g._pass(r.randf_range(1.0, 9.0)); if r.randf() < .3: g.pages.fish()
		elif g.mode == "drive": g.st.d.job = null; g._stand(); g.enter_office()
		await get_tree().process_frame
		for j in r.randi_range(1, 7):
			var B := buttons(); if B.is_empty(): break
			var b = B[r.randi() % B.size()]; var t := label(b); if t.contains("title") or t.begins_with("Become") or t == "New game": continue
			seen[t.left(22)] = int(seen.get(t.left(22), 0)) + 1; print("   press ", t.left(60)); b.pressed.emit(); for i in 3: await get_tree().process_frame
			if not is_inside_tree(): return
		if g.modal and r.randf() < .8 and g.mode != "title": g.foot.leave() if g.foot.with != "" else g.ui.close()
		if g.mode == "title": g.start(false); await get_tree().create_timer(1.0).timeout
	g.st.save(); print("load ", g.st.load_(), " rounds ", n, " kinds ", seen.size(), " day ", g.st.d.day, " me ", g.st.d.me.f, " wed ", g.st.d.me.sp, " kids ", g.st.d.me.kids.size(), " biz ", g.st.d.biz.size(), " lines ", g.st.d.lines.size()); print("DONE"); get_tree().quit()
