extends Node3D
# The hotel alone on a green field, with the sky and light of the game: small enough to look at quickly. WHAT = hours and steps
const Kit = preload("res://game/kit.gd")
const Tf = preload("res://game/townsfolk.gd")
class Ear:
	func one(n: String, _a: Vector3, db := 0.0, _p := 1.0) -> void: print("   sound ", n, " ", db)
var sound := Ear.new()
var W; var T; var q: Dictionary; var cam: Camera3D; var n := 0; var folk := []
func f(k := 1): for i in k: await get_tree().process_frame
func shot(nm: String, a: Vector3, b: Vector3, fov := 64.0):
	cam.position = a + Vector3(0, .45, 0); cam.look_at(b + Vector3(0, .45, 0)); cam.fov = fov; W.cam_pos = cam.position; RenderingServer.global_shader_parameter_set("g_cam", cam.position); RenderingServer.render_loop_enabled = true; await f(4); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/C/lo_%02d.jpg" % n, .92); RenderingServer.render_loop_enabled = false      # needs --fixed-fps
	print("shot ", n, " ", nm, " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " calls ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)); n += 1
func who(L: Array):
	for e in folk: e.queue_free()
	folk = []; var M := ["elias", "rose", "gent", "nora", "silas", "lady", "josef", "grace", "samuel", "clerk", "doc", "lin", "tom"]
	for i in L.size():
		var a: Folk = Folk.make(M[i % M.size()] if L[i] >= 0 else "widow", "idle"); add_child(a); folk.append(a); a.set_amb(.24); if L[i] < 0: a.position = Vector3(Tf.DESK[0], .45, Tf.DESK[1]); a.pose = "counter"; a.top = 1.11; continue
		var c: Array = Tf.HOTEL[L[i]]; a.position = Vector3(c[0], .45, c[1]); a.rotation.y = c[2]; a.sit = true; a.pose = "table" if c[3] != "l" else "lap"; a.top = .775 if c[3] != "l" else .66
	await f(40)
func _ready():
	RenderingServer.render_loop_enabled = false; Kit.setup(); W = load("res://game/world.gd").new(); W._sky(); add_child(W); T = load("res://game/towns.gd").new(); T.world = W; add_child(T); W.set_time(9.0, true); W.sun.directional_shadow_max_distance = 45.0; W.env.fog_height = -14.0; get_viewport().msaa_3d = Viewport.MSAA_2X
	cam = Camera3D.new(); cam.near = .05; cam.far = 900; add_child(cam); cam.make_current(); var gr := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(300, 300); gr.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color(.16, .19, .08); gr.material_override = gm; gr.position.y = -.02; add_child(gr)
	q = {m = "hotel", t = Transform3D(), name = "Railway Hotel", r = 10.0, i = int(OS.get_environment("SHADE")), x = -1}; T._build("test", {nodes = []}, q); RenderingServer.global_shader_parameter_set("g_roomd", Vector3(0, 0, 1)); await f(20)
	for k in OS.get_environment("WHAT").split(" "):
		if k.is_valid_float(): W.hour = float(k); W.set_time(float(k), true); T.doors(.02, []); continue
		match k:
			"front": await shot("front", Vector3(3.5, 1.2, 17), Vector3(0, 3.4, 5)); await shot("before the door", Vector3(0, 1.62, 8.0), Vector3(0, 1.5, 5))
			"door":
				for z in [7.2, 6.4, 6.2, 5.9, 5.4]: for i in 3: T.doors(.033, [Vector3(0, .45, z)])
				await shot("half open", Vector3(0, 1.62, 6.9), Vector3(0, 1.4, 0)); for i in 20: T.doors(.033, [Vector3(0, .45, 6)])
				await shot("open", Vector3(0, 1.62, 6.7), Vector3(.3, 1.3, 0)); await shot("open from inside", Vector3(-1.5, 1.62, 2.2), Vector3(.2, 1.2, 5.6)); for i in 160: T.doors(.033, [])
				await shot("shut from inside", Vector3(.5, 1.62, 2.4), Vector3(0, 1.3, 5.6))
			"room": await shot("from the door", Vector3(0, 1.62, 4.4), Vector3(.5, 1.2, -2)); await shot("from the front right", Vector3(5.6, 1.62, 4.7), Vector3(-2, .9, -.6)); await shot("the fire", Vector3(-1.4, 1.62, 4.6), Vector3(4.2, .9, -1.8)); await shot("from the back left", Vector3(-5.4, 1.62, -.7), Vector3(2, .9, 4)); await shot("dining", Vector3(1.4, 1.62, .3), Vector3(-4.6, .8, 2.6)); await shot("stairs", Vector3(-1.0, 1.62, 1.6), Vector3(-3.4, 1.7, -1.8))
			"up": await shot("up the stairs", Vector3(-.85, 1.62, -1.6), Vector3(-4.4, 3.4, -1.85)); await shot("under the opening", Vector3(-3.95, 1.62, -.75), Vector3(-4.4, 4.0, -2.2))
			"desk": await shot("desk", Vector3(1.2, 1.62, .5), Vector3(1.2, 1.5, -1.8)); await shot("on the desk", Vector3(1.9, 1.62, -.3), Vector3(1.0, 1.05, -1.0), 50.0); await shot("clock", Vector3(1.1, 1.8, -.6), Vector3(1.1, 2.4, -2.4), 40.0)
			"coat": await shot("coats", Vector3(3.2, 1.62, 3.4), Vector3(1.7, 1.1, 5.0), 55.0); await shot("writing table", Vector3(4.0, 1.62, 2.5), Vector3(5.9, .8, 3.8), 55.0)
			"fire": await shot("fireplace", Vector3(3.5, 1.5, .6), Vector3(4.2, .8, -2), 60.0); await shot("chairs", Vector3(5.2, 1.62, 2.4), Vector3(3.6, .5, -.2), 60.0)
			"board": await shot("sideboard", Vector3(-4.6, 1.62, 2.2), Vector3(-6.1, .85, 2.4), 60.0); await shot("table", Vector3(-3.85, 1.55, 2.6), Vector3(-2.75, .72, 3.82), 50.0); await shot("chair", Vector3(-1.4, 1.1, 2.6), Vector3(-2.9, .5, 3.4), 45.0)
			"in": await shot("in at a window", Vector3(5.0, 1.62, 7.6), Vector3(4.2, 1.2, 0)); await shot("in at the other", Vector3(-3.0, 1.62, 7.3), Vector3(-3.6, .9, 1)); await shot("out of a window", Vector3(3.0, 1.62, 3.4), Vector3(3.1, 1.5, 9))
			"wall": await shot("left wall", Vector3(-2.6, 1.62, 1.2), Vector3(-6.3, 1.5, 1.6)); await shot("right wall", Vector3(2.4, 1.62, 1.2), Vector3(6.3, 1.5, .8))
			"meal": await who([-1, 0, 1, 3, 5, 6, 4, 8])
			"rest": await who([-1, 8, 9, 10, 11, 12])
			"close": await shot("at breakfast", Vector3(-3.6, 1.35, 2.9), Vector3(-5.0, .75, 3.9), 50.0); await shot("from the side", Vector3(-1.2, 1.0, 1.0), Vector3(-3.4, .7, .8), 45.0)
			"close2": await shot("sofa", Vector3(4.2, 1.3, -.75), Vector3(4.1, .65, 1.4), 60.0); await shot("armchair", Vector3(4.1, 1.2, 1.0), Vector3(2.6, .65, -.1), 50.0); await shot("armchair side", Vector3(3.9, 1.1, -1.0), Vector3(5.6, .6, -.1), 50.0); await shot("writing", Vector3(4.6, 1.4, 2.6), Vector3(5.6, .8, 3.6), 50.0)
	print("DONE"); RenderingServer.render_loop_enabled = true; get_tree().quit()
