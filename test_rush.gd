extends Node
# The ground threads under stress: the camera jumps about the country while new level pads and line pieces are added.
func _ready():
	seed(int(OS.get_environment("SEED"))); var g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	var w = g.world; var l = w.land; var c := Vector3.ZERO; var t0 := Time.get_ticks_msec(); var n := 0
	while Time.get_ticks_msec() - t0 < 100000:
		if n % 25 == 0: c = Vector3(randf_range(-30000, 30000), 0, randf_range(-30000, 30000)) if randf() < .7 else Vector3(randf_range(-2600, 2600), 0, randf_range(-2600, 2600))
		l.update(1.0, c + Vector3(n % 25 * 9.0, 0, 0), n % 3 == 0); for i in 5: var x := c.x + randf_range(-1500, 1500); var z := c.z + randf_range(-1500, 1500); l._bucket(l.pads, [x, z, 5.0, 60.0], x - 20, z - 20, x + 20, z + 20)
		n += 1; await get_tree().process_frame
	print("OK   ", n, " frames of rushing about"); print("DONE"); get_tree().quit()
