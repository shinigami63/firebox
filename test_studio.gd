extends Node3D
# Quick photo studio: loads people straight from a folder and photographs them close and whole. WHO=a,b DIR=/tmp/p2 POSE=clip
func mk(dir: String, n: String) -> Node3D:
	var d := GLTFDocument.new(); var s := GLTFState.new(); d.append_from_file(dir + n + ".glb", s); var g: Node3D = d.generate_scene(s); var m := ShaderMaterial.new(); m.shader = load("res://shaders/person2.gdshader")
	for k in [["tex", ".png"], ["map", "_n.png"]]: var im := Image.load_from_file(dir + n + k[1]); im.generate_mipmaps(); m.set_shader_parameter(k[0], ImageTexture.create_from_image(im))
	var mi: MeshInstance3D = g.find_children("*", "MeshInstance3D", true, false)[0]; mi.material_override = m; add_child(g); Folk._load_clips() if Folk.clips == null else null
	var ap := AnimationPlayer.new(); g.add_child(ap); ap.root_node = NodePath(".."); ap.add_animation_library("", Folk.clips); ap.play(OS.get_environment("POSE") if OS.get_environment("POSE") != "" else "idle2"); ap.advance(4.0); ap.speed_scale = 0.0; return g
func shot(cam: Camera3D, p: Vector3, a: Vector3, f: float) -> Image:
	cam.fov = f; cam.position = p; cam.look_at(a); for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw; return get_viewport().get_texture().get_image()
func _ready():
	var dir := OS.get_environment("DIR"); if dir == "": dir = "/tmp/p2/"
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.42, .47, .52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0, 0, 0); e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_white = 5.0; we.environment = e; add_child(we)
	RenderingServer.global_shader_parameter_set("g_amb", Color(.42, .47, .55, 1))
	var sun := DirectionalLight3D.new(); sun.rotation = Vector3(-.75, .65, 0); sun.light_energy = 1.7; sun.light_color = Color(1, .94, .84); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 8; sun.shadow_normal_bias = .8; add_child(sun)
	var cam := Camera3D.new(); cam.near = .02; add_child(cam); get_viewport().msaa_3d = Viewport.MSAA_4X
	for n in OS.get_environment("WHO").split(","):
		var g := mk(dir, n); var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + n + ".json")); var h: float = info.eye; var mi: MeshInstance3D = g.find_children("*", "MeshInstance3D", true, false)[0]; var L := []
		var sk: Skeleton3D = g.find_children("*", "Skeleton3D", true, false)[0]; for q in 3: await get_tree().process_frame
		var hd := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin + Vector3(0, .06, .05); var fw := (sk.get_bone_global_pose(sk.find_bone("head")).basis * Vector3(0, -1, 0)); fw.y = 0; fw = fw.normalized(); var rt := fw.cross(Vector3.UP)
		L.append(await shot(cam, Vector3(1.2, h * .75, 3.6), Vector3(0, h * .54, 0), 30)); L.append(await shot(cam, hd + fw * 1.0 + rt * -.28 + Vector3(0, .03, 0), hd, 20))
		var i := mi.find_blend_shape_by_name("open"); mi.set_blend_shape_value(i, .6); mi.set_blend_shape_value(mi.find_blend_shape_by_name("smile"), .6); L.append(await shot(cam, hd + fw * .75 + rt * .75 + Vector3(0, .02, 0), hd, 20))
		var o := Image.create(560 * 3, 720, false, Image.FORMAT_RGB8); for k in 3: L[k].convert(Image.FORMAT_RGB8); o.blit_rect(L[k], Rect2i((L[k].get_width() - 560) / 2, 0, 560, 720), Vector2i(560 * k, 0))
		o.save_jpg("/tmp/st_%s.jpg" % n, .92); g.queue_free(); await get_tree().process_frame
	print("STUDIO DONE"); get_tree().quit()
