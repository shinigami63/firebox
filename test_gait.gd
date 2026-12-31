extends Node3D
func _ready():
	for who in ["hero", "tom", "stan"]:
		var f := Folk.make(who, "idle"); add_child(f); f.set_process(false); f.fl = -1; f._stand(0); f.ap.play("walk", 0.0); var a: Animation = f.ap.get_animation("walk"); print(who, " len ", a.length, " tracks ", a.get_track_count(), " sk ", f.sk.transform.basis, " hips rest ", f.sk.get_bone_global_rest(f.sk.find_bone("hips")).origin, " ankle ", f.ankle, " skel scale ", f.sk.scale)
		for i in 25:
			f.ap.seek(a.length * i / 24.0, true); var h: Vector3 = f.sk.get_bone_global_pose(f.sk.find_bone("hips")).origin; var l: Vector3 = f.sk.get_bone_global_pose(f.fl).origin; var r: Vector3 = f.sk.get_bone_global_pose(f.fr).origin
			print("  %2d hip %.3f %.3f %.3f  L %.3f %.3f %.3f  R %.3f %.3f %.3f" % [i, h.x, h.y, h.z, l.x, l.y, l.z, r.x, r.y, r.z])
	print("DONE"); get_tree().quit()
