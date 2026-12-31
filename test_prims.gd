extends Node
# What is all that geometry? Counts triangles with each group hidden.
var g
func count() -> Array:
	for k in 4: await get_tree().process_frame
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)]
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_save.json"; g.start(true, true); await get_tree().create_timer(3.0).timeout; g.hush(); g.world.set_time(10.0, true); var w = g.world; var B = load("res://game/bench.gd").new(); B.g = g; B.w = w
	for sp in OS.get_environment("SP").split(",") if OS.get_environment("SP") != "" else ["platform", "street", "port", "saloon"]:
		if sp == "street": B.at("millbrook", -52, 62, -PI / 2)
		if sp == "port": B.at("port", -60, 62, -PI / 2)
		if sp == "forest": B.at("fern", 60, 30, 1.0)
		if sp == "saloon": B.inside("millbrook", "saloon", Vector3(0, 0, 3.6))
		w.update(1.0, g.foot.wp(), 9999); for i in 40: g.foot.tf.tick = 0.0; await get_tree().process_frame
		var a: Array = await count(); print("== ", sp, " ", a)
		var G := {"people": [g.foot.tf, g.foot.hold], "towns": [w.towns], "train": g.tr.nodes.duplicate(), "land": [w.land], "traffic": [g.traffic], "props": w.prop_nodes, "terrain": w.chunks, "rails": w.rail_nodes, "grass": w.grass_nodes if "grass_nodes" in w else [], "trees": [], "shadow": [], "ltrees": w.land.tcells.values().reduce(func(a, b): return a + b.n, []), "lground": w.land.nodes.values().filter(func(n): return n.has("n") or n.has("mi")).map(func(n): return n.get("mi", n.get("n"))), "lgrass": [w.land.get("grass")]}
		for k in w.trees: G.trees.append_array(w.trees[k].nodes)
		for k in G:
			var vis := []; if k == "shadow": w.sun.shadow_enabled = false
			for n in G[k]: if n and is_instance_valid(n): vis.append([n, n.visible]); n.visible = false
			var b: Array = await count(); print("   without %-8s -%dk tris  -%d draws" % [k, a[0] - b[0], a[1] - b[1]]); for q in vis: q[0].visible = q[1]
			if k == "shadow": w.sun.shadow_enabled = true
	print("DONE"); get_tree().quit()
