extends Node
func _ready():
	var U := "user://save.json"; var had := FileAccess.file_exists(U); var keep := FileAccess.get_file_as_bytes(U) if had else PackedByteArray()
	var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.ui.you = {face = 7, f = "Nell", l = "Marsh", gift = "people"}; g.st.fresh(); g.st.begin_life(); g._shape(); g._begin_as(true); g.st.d.begin = 1; g.st.save(); g.queue_free(); await get_tree().create_timer(.5).timeout
	g = load("res://game/main.tscn").instantiate(); add_child(g); await get_tree().create_timer(12.0).timeout
	print("mode ", g.mode, " me ", g.st.d.me.f, " ", g.st.d.me.model, " ", g.st.d.me.s, " cash ", g.st.d.cash, " loan ", g.st.d.loan, " father ", g.st.d.father, " own ", g.st.d.own, " saying ", g.saying, " begin ", g.st.d.has("begin"), " jobs ", g.st.d.jobs.size(), " day ", g.st.d.day)
	if had: var f := FileAccess.open(U, FileAccess.WRITE); f.store_buffer(keep); f.close()
	print("DONE"); get_tree().quit()
