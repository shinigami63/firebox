extends RefCounted
# Shared materials and model loading.
const MATS := ["paint","black","steel","brass","red","wood","glass","glow","coal","dark","dial","white","brick","roof","stone","plank","iron","leaf","cream","lamp","canvas","sign","pane","uber","fresh","bark","dust","blade","soot","slack","waste"]
# r,g,b, rough, metal, layer, scale
const DEF := {
	"paint":[.035,.12,.07,.30,.0,-1,0], "black":[.028,.029,.032,.38,.25,-1,0], "steel":[.52,.52,.54,.30,.95,-1,0], "brass":[.82,.54,.18,.24,1.,-1,0], "red":[.42,.05,.025,.42,.0,-1,0],
	"wood":[.62,.60,.58,.75,.0,4,.8], "glass":[.05,.075,.085,.06,.0,-1,0], "glow":[.02,.01,.0,1.,.0,-1,0], "coal":[.017,.017,.019,.42,.0,-1,0], "dark":[.03,.03,.032,.7,.0,-1,0], "dial":[1,1,1,.5,0,-1,0],
	"white":[.72,.72,.68,.6,.0,-1,0], "brick":[.62,.6,.6,.92,.0,0,.42], "roof":[.6,.6,.62,.85,.0,1,.36], "stone":[.62,.62,.62,.92,.0,2,.30], "plank":[.62,.62,.62,.9,.0,3,.45], "iron":[.075,.066,.062,.68,.35,-1,0], "leaf":[.1,.2,.05,1,0,-1,0], "cream":[.66,.58,.42,.6,.0,-1,0], "lamp":[.9,.75,.5,.4,.0,-1,0], "canvas":[.20,.12,.07,.8,.0,-1,0], "sign":[.5,.5,.5,.8,0,-1,0], "pane":[.5,.5,.5,.8,0,-1,0], "uber":[.5,.5,.5,.8,0,-1,0],
	"fresh":[.55,.36,.17,.95,.0,-1,0], "bark":[.48,.35,.25,1.,.0,2,3.4], "dust":[.50,.31,.13,1.,.0,-1,0], "blade":[.36,.30,.23,.55,.10,-1,0], "soot":[.032,.029,.027,.85,.0,-1,0], "slack":[.072,.068,.066,.92,.0,2,2.6], "waste":[.40,.34,.27,1.,.0,2,2.0]}      # sawn wood, bark, sawdust, saw steel, sooty iron, coal, waste rock: none of them mirrors the sky, or they turn blue in the shade
static var uber: ShaderMaterial
static var outer: ShaderMaterial      # the cheap version for everything seen only from outside
static var pane: StandardMaterial3D
static var dial: ShaderMaterial
static var cache := {}
static func setup() -> void:
	uber = ShaderMaterial.new(); uber.shader = load("res://shaders/uber.gdshader")
	var pal := []; var prm := []
	for i in 32:
		if i < MATS.size():
			var d: Array = DEF[MATS[i]]; pal.append(Vector4(d[0], d[1], d[2], d[3])); prm.append(Vector4(d[4], d[5], d[6], 0))
		else: pal.append(Vector4(.5, .5, .5, .8)); prm.append(Vector4(0, -1, 1, 0))
	uber.set_shader_parameter("pal", pal); uber.set_shader_parameter("prm", prm)
	uber.set_shader_parameter("tex", load("res://tex/mat_arr.jpg")); uber.set_shader_parameter("grime", load("res://tex/grime.png"))
	outer = uber.duplicate(); outer.shader = load("res://shaders/uber_out.gdshader")
	pane = StandardMaterial3D.new(); pane.albedo_color = Color(.6, .7, .72, .13); pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; pane.roughness = .05; pane.cull_mode = BaseMaterial3D.CULL_DISABLED; pane.metallic_specular = .35; pane.disable_ambient_light = true      # clear glass: no sky in it under the ground or at night
	dial = ShaderMaterial.new(); dial.shader = load("res://shaders/dial.gdshader"); dial.set_shader_parameter("t", load("res://tex/dials.png"))
static func model(name: String) -> Node3D:
	if not cache.has(name): cache[name] = load("res://models/%s.glb" % name)
	var r: Node3D = cache[name].instantiate(); fix(r, name in ["loco", "ten", "deca"]); return r
static func fix(r: Node, full := true) -> void:
	for m in r.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var k: Material = m.mesh.surface_get_material(i); var nm := String(k.resource_name) if k else "uber"
			var o: Material = uber if full or m.name == "inside" else outer
			if nm == "pane": o = pane
			elif nm == "dial": o = dial
			elif nm == "sign": o = null
			if o: m.set_surface_override_material(i, o)
			else: m.set_meta("sign", i)
static func mesh_of(name: String, node := "body") -> Mesh:
	var r := model(name); var m: MeshInstance3D = r.find_child(node, true, false); var me: Mesh = m.mesh.duplicate(); 
	for i in me.get_surface_count(): me.surface_set_material(i, uber)
	r.free(); return me
static func paint(r: Node, livery: Color, body: Color, wear: float) -> void:
	for m in r.find_children("*", "MeshInstance3D", true, false):
		m.set_instance_shader_parameter("livery", livery); m.set_instance_shader_parameter("body", body); m.set_instance_shader_parameter("wear", wear)
static func param(r: Node, k: String, v) -> void:
	for m in r.find_children("*", "MeshInstance3D", true, false): m.set_instance_shader_parameter(k, v)
static func sign_text(r: Node, txt: String, fg := Color(.95, .92, .82), bg := Color(.05, .06, .07), aspect := 4.0) -> void:
	var vp := SubViewport.new(); vp.size = Vector2i(512, int(512 / aspect)); vp.render_target_update_mode = SubViewport.UPDATE_ONCE; vp.disable_3d = true
	var c := ColorRect.new(); c.color = bg; c.size = vp.size; vp.add_child(c); var l := Label.new(); l.text = txt; l.size = vp.size; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", load("res://fonts/slab.woff2")); l.add_theme_color_override("font_color", fg); var fs := mini(96, int(vp.size.y * .86)); 
	while fs > 20 and load("res://fonts/slab.woff2").get_string_size(txt, 0, -1, fs).x > 470: fs -= 4
	l.add_theme_font_size_override("font_size", fs); vp.add_child(l); r.add_child(vp)
	var m := StandardMaterial3D.new(); m.albedo_texture = vp.get_texture(); m.roughness = .6; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	for q in r.find_children("*", "MeshInstance3D", true, false): if q.has_meta("sign"): q.set_surface_override_material(q.get_meta("sign"), m)

const FAR := ["saloon", "store", "hotel", "church", "stable", "smithy", "barn", "shed", "warehouse", "elevator", "farm", "station", "house0", "house1", "house2", "house3", "cottage", "watertower", "coalstage", "mine", "sawmill", "logpile", "boards", "boxcar", "flat", "flatm", "hopper", "coach", "tender", "loco", "ten", "deca"]
static func parts(m: Node) -> Array:       # the moving pieces, without the light versions
	var o := []
	for q in m.find_children("*", "MeshInstance3D", true, false):
		var p: Node = q; var f := false
		while p != m and p != null: f = f or String(p.name).begins_with("far"); p = p.get_parent()
		if not f: o.append(q)
	return o
static func light(m: Node3D, name: String, far := 1500.0, near := 46.0) -> void:      # beyond 46 m a building is its light version, and only the light one throws a shadow
	if not name in FAR: return
	for g in m.find_children("*", "GeometryInstance3D", true, false):
		if g.name in ["inside", "load", "coal"]: continue
		g.visibility_range_end = near; g.visibility_range_end_margin = 3.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 2:
		var f := model(name + "_far"); f.name = "far%d" % k; m.add_child(f)
		for g in f.find_children("*", "GeometryInstance3D", true, false):
			if k == 0: g.visibility_range_begin = near; g.visibility_range_begin_margin = 3.0; g.visibility_range_end = far; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; g.visibility_range_end = 150.0
