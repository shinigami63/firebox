extends Node
func _ready():
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://old_save.json"; print("load ", g.st.load_(), " cash ", g.st.d.cash, " me ", g.st.d.get("me", {}).get("f"), " people ", g.st.life.D.get("p", {}).size() if g.st.life else -1)
	g.start(false); await get_tree().create_timer(3.0).timeout; print("mode ", g.mode, " at ", g.st.d.at, " jobs ", g.st.d.jobs.size(), " goal ", g.goal() if g.has_method("goal") else "", " eng ", g.tr.steam.kind)
	for i in 30: g._day()
	g.pages.notebook(); g.pages.notebook("family"); g.st.save(); print("again ", g.st.load_(), " day ", g.st.d.day); print("DONE"); get_tree().quit()
