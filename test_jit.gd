extends Node3D
func _ready():
	for who in ["hero", "lady", "clerk", "mech"]:
		for ps in ["side", "clasp", "hip", "counter", "lap"]:
			var f := Folk.make(who, "idle"); add_child(f); f.set_process(false); f.pose = ps; f.sit = ps == "lap"; f.top = .66 if ps == "lap" else 1.12; var hv := 0.0; var ev := 0.0; var bad := 0; var last := {}; var hipm := Vector3.ZERO; var hip0 = null; var low := 9.0; var hi := -9.0
			for i in 1800:
				f.talking = (i / 300) % 2 == 1; f.words = "Good morning, I have two loads today and one of them pays rather well."; f.at_word = fmod(i / 150.0, 1.0); f._process(1 / 30.0)
				for b in ["hand.L", "hand.R", "arm2.L", "arm2.R"]:
					var p: Vector3 = f.sk.get_bone_global_pose(f.sk.find_bone(b)).origin
					if last.has(b) and i > 40:
						var v: float = p.distance_to(last[b]) * 30.0; if v > 2.2: bad += 1
						if b.begins_with("hand"): hv = maxf(hv, v)
						else: ev = maxf(ev, v)
					last[b] = p; if b.begins_with("hand"): low = minf(low, p.y); hi = maxf(hi, p.y)
				var hp: Vector3 = f.sk.get_bone_global_pose(f.sk.find_bone("hips")).origin; if hip0 == null: hip0 = hp
				hipm = Vector3(maxf(hipm.x, absf(hp.x - hip0.x)), 0, maxf(hipm.z, absf(hp.z - hip0.z)))
			print("%s %s hand max %.2f m/s elbow %.2f jumps %d hands height %.2f to %.2f body drift %.3f %.3f" % [who, ps, hv, ev, bad, low, hi, hipm.x, hipm.z]); f.free()
	print("DONE"); get_tree().quit()
