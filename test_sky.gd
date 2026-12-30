extends Node3D
var T := 0.0
var D := []
var B := 0.0
func _acc(y, d): 
	if y < 12: T += d
	else: B += d
func _ready():
	var Kit = load("res://game/kit.gd"); Kit.setup(); var w = load("res://game/world.gd").new(); add_child(w); await w.build(func(a, b): await get_tree().process_frame); w.set_quality(1); var cam = Camera3D.new(); add_child(cam); cam.far = 9500; cam.near = .1; cam.fov = 60; cam.current = true
	var t = w.at_track(330.0, Vector3(0, 9, 14)); var l = w.at_track(420.0, Vector3(0, 6, -10)); cam.look_at_from_position(t.origin, l.origin); w.update(.3, t.origin, 9999); var prev = null; var h := 4.0; var n := 0
	while h < 23.5:
		w.set_time(h); await get_tree().process_frame; await RenderingServer.frame_post_draw; var im = get_viewport().get_texture().get_image(); im.resize(64, 28, Image.INTERPOLATE_LANCZOS)
		if prev != null:
			T = 0.0; B = 0.0
			for y in 28: for x in 64: var a = im.get_pixel(x, y); var b = prev.get_pixel(x, y); _acc(y, absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b))
			D.append([h, T / 768, B / 1024])
		prev = im; if n % 65 == 0: get_viewport().get_texture().get_image().save_jpg("/tmp/k%02d.jpg" % (n / 65), .85)
		h += .02; n += 1
	var bad := 0
	for k in range(1, D.size() - 1):
		for c in [1, 2]: if D[k][c] > .010 and D[k][c] > 1.8 * maxf(D[k - 1][c], D[k + 1][c]): bad += 1; print("jump h %.2f %s %.3f (around %.3f)" % [D[k][0], ["", "sky", "ground"][c], D[k][c], maxf(D[k - 1][c], D[k + 1][c])])
	print("done, jumps: ", bad); get_tree().quit()
