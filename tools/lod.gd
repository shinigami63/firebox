extends SceneTree
func _init():
	for n in ["tom", "widow", "amos"]:
		var p := ""; for d in ["res://people/", "res://folk/", "res://ppl/", "res://models/"]: if ResourceLoader.exists(d + n + ".glb"): p = d + n + ".glb"
		var s = load(p).instantiate(); for m in s.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count(): var d = RenderingServer.mesh_get_surface(m.mesh.get_rid(), i); print(n, " ", m.name, " surf ", i, " idx ", d.index_count / 3, " lods ", d.get("lods", []).map(func(l): return [snappedf(l.edge_length, .001), l.index_data.size() / (2 if d.vertex_count < 65536 else 4) / 3]), " bs ", m.mesh.get_blend_shape_count())
	quit()
