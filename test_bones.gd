extends Node3D
func _ready():
	var h := Horse.make("bay"); add_child(h); h.set_process(false); var ms: Mesh = h.mesh.mesh; var sk: Skin = h.mesh.skin
	for s in ms.get_surface_count():
		var a := ms.surface_get_arrays(s); var V: PackedVector3Array = a[0]; var U: PackedVector2Array = a[4]; var B = a[10]; var W = a[11]; var k: int = B.size() / V.size(); var lo := Vector3(9, 9, 9); var hi := -lo; var rl := {}; var iron := 0
		for i in V.size():
			var tack: bool = U[i].y > .5 and U[i].x > .125; if not tack: continue
			var v := V[i]
			if v.x > .28 and v.y < 1.0 and v.z > -1.4 and v.z < -.4: lo = lo.min(v); hi = hi.max(v); iron += 1
			if v.y > 1.5 and v.z > -.75 and v.z < .3 and absf(v.x) < .30:
				var bb := ""; for q in k: if W[i * k + q] > .05: bb += "%s %.2f  " % [sk.get_bind_name(B[i * k + q]) if sk.get_bind_name(B[i * k + q]) != &"" else h.sk.get_bone_name(sk.get_bind_bone(B[i * k + q])), W[i * k + q]]
				var key := "%.1f %s" % [v.z, bb]; if not rl.has(key): rl[key] = v
		print("surface ", s, " low tack ", iron, " ", lo, " ", hi); var ks := rl.keys(); ks.sort(); for q in ks.slice(0, 40): print("   ", q, " ", rl[q])
	print("DONE"); get_tree().quit()
