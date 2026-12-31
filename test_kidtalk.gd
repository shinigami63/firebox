extends Node
var g
func _ready():
	seed(4); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://see.json"; g.start(true, true); await get_tree().create_timer(1.5).timeout; g.hush(); var F = g.foot; g.world.set_time(9.0); var T = g.world.towns.town("millbrook"); F.pos = Vector2(4, T.zs); for i in 3000: F.tf.tick = 0.0; await get_tree().process_frame; if F.tf.nodes.size() >= 9: break
	print("nodes ", F.tf.nodes.size()); var cnt := {}; for id in g.st.life.D.p: for q in 30: var P = g.st.life.D.p[id]; var l: String = g.speech.mind(P, g.st.life, g.st.d.me); cnt[l.rstrip("0123456789")] = int(cnt.get(l.rstrip("0123456789"), 0)) + 1; if g.speech.stream(g.speech.voice_of(P), l) == null and not g.speech.knows(g.speech.voice_of(P)).is_empty(): cnt["MUTE " + l] = 1
	print(cnt)
	for id in F.tf.nodes:
		var p = g.st.life.D.p[id]; F.with = id; g.pages.meet(id); await get_tree().create_timer(.4).timeout; print(p.j, " saying ", g.saying, " text '", g.ui.sub.text, "' bubble ", g.ui.bubble.visible, " ", g.ui.bubble.position, " ", g.ui.bubble.size, " z ", g.ui.bubble.get_parent().name, " playing ", g.voice.playing, " len ", g.voice.stream.get_length() if g.voice.stream else 0)
		g.pages.talk("mind"); await get_tree().create_timer(.5).timeout; print("   mind: ", g.saying, " '", g.ui.sub.text.left(50), "' ", g.ui.bubble.visible, " ", g.ui.bubble.position); F.leave(); g.hush(); await get_tree().process_frame
	print("DONE"); get_tree().quit()
