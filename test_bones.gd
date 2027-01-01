extends Node3D
const Myself = preload("res://game/myself.gd")
func _ready():
	var m = Myself.of("hero"); add_child(m); m.ground = func(p): return 0.0; m.stand_here(); print("LL ", m.LL, " hipy ", m.hipy, " ak ", m.ak, " lat ", m.lat())
	for i in 75:
		m.position.z += 1.4 / 30; m.tick(1.0 / 30)
		if i > 50:
			var o := "%d ph %.2f H %.3f " % [i, m.ph, m.H]
			for k in 2: var g: Vector3 = (m.sk.get_bone_global_pose(m.lg[k].b3)).origin; o += " | up %s q %.2f rel z %.3f loc %s got %s pitch %.2f" % [m.fe[k].up, m.fe[k].q, m.fe[k].pos.z - m.position.z, m.loc[k].snapped(Vector3.ONE * .001), g.snapped(Vector3.ONE * .001), m.fe[k].pitch]
			print(o)
	print("DONE"); get_tree().quit()
