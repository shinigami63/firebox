extends Node3D
func _ready():
	for who in ["hero", "lady", "clerk"]:
		var f := Folk.make(who, "talk"); add_child(f); f.set_process(false); f.ap.seek(0.0, true)
		for b in ["chest", "clav.L", "arm1.L", "arm2.L", "hand.L", "head"]: var i: int = f.sk.find_bone(b); print(who, " ", b, " rest ", f.sk.get_bone_global_rest(i).origin, " local ", f.sk.get_bone_rest(i).origin, " talk ", f.sk.get_bone_global_pose(i).origin, " basis x ", f.sk.get_bone_global_pose(i).basis.x, " y ", f.sk.get_bone_global_pose(i).basis.y)
	print("DONE"); get_tree().quit()
