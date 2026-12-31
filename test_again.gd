extends Node
# A second new game after you have built a line starts the whole scene afresh; this follows it through, the way the title screen does it. Also a save with half its things missing.
var g
func f(n := 1): for i in n: await get_tree().process_frame
func main_(): 
	for i in 4000: 
		await f(1); var c = get_tree().current_scene; if c != null and c.get("mode") in ["title", "foot"] and c.get("pages") != null: g = c; return
func _ready():
	if get_parent() == get_tree().root and get_tree().current_scene == self: var t: Node = get_script().new(); t.set_meta("go", 1); get_tree().root.add_child.call_deferred(t); return
	DirAccess.remove_absolute("user://save.json"); get_tree().change_scene_to_file.call_deferred("res://game/main.tscn"); await f(3); await main_(); print("title, mode ", g.mode, " has save ", g.st.has_save())
	g._notification(NOTIFICATION_APPLICATION_PAUSED); print("OK   " if not g.st.has_save() else "BAD  ", "leaving the app on the title writes no save")
	g.start(true, true); await f(60); print("mode ", g.mode, " cash ", g.st.d.cash)
	var P := PackedFloat32Array(); var h: Dictionary = g.station("highcrag"); g.st.d.own = true; g.st.d.cash = 90000.0; var a: Vector3 = h.base.origin; var v: Vector3 = g.world.towns.T.fern.mid; g.st.d.stakes = [[v.x, v.z]]; g.pages.map(); var m = g.ui.root.get_children()[-1]; m.grade = .032; m.ask(); print("plan ", m.plan.get("ok"), " ", m.plan.get("why")); m.build(); g.ui.close(); for i in 40: g._pass(24.0)
	print("lines ", g.st.d.lines.size(), " routes ", g.world.routes.keys()); g.st.save()
	g.to_title(); await f(30); var old = g; g.start(true, false); await f(5); await main_(); await f(120); print("OK   " if g != old and g.mode == "foot" and g.st.d.lines.is_empty() and g.st.d.cash == 600.0 and g.world.routes.size() == 2 else "BAD  ", "second new game: mode ", g.mode, " cash ", g.st.d.cash, " lines ", g.st.d.lines.size(), " routes ", g.world.routes.keys())
	g.pages.notebook(); await f(3); g.ui.close(); g._pass(30.0); await f(30)
	# an old save: people, towns and yourself lack what came later
	var d: Dictionary = g.st.d; for k in ["bag", "biz", "stock", "staff", "book", "stakes", "horse", "looking", "news"]: d.erase(k)
	for k in ["away", "son", "mood", "home"]: d.me.erase(k)
	d.life.t.erase("fern"); d.life.t.port.erase("short"); var n := 0
	for id in d.life.p: n += 1; for k in [["md", "hp"], ["tie", "mem"], ["kid", "par"], ["sk", "w"]][n % 4]: d.life.p[id].erase(k)
	d.life.p.values()[0].t = "atlantis"; d.father = {told = [], parts = []}; g.st.save(); get_tree().reload_current_scene(); g = null; await f(5); await main_(); g.start(false); await f(90); print("OK   " if g.mode == "foot" else "BAD  ", "half a save goes on: mode ", g.mode, " towns ", g.st.life.D.t.size())
	for t in ["you", "people", "news", "book"]: g.pages.notebook(t); await f(2)
	g.pages.map(); await f(2); g.ui.close(); for i in 5: g._pass(20.0); await f(10)
	print("DONE"); get_tree().quit()
