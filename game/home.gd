extends RefCounted
# A place to live: the cottage your father rented, and what you do in any place you can call yours for a night. Everything here takes a "place", a small dictionary that says how good it is:
# {id, kind: cot / house / hotel / bunk / cab, name, bed 0..1, comfort 0..6, stove, wash, larder (a list, or null), at: where the body goes for each thing, back: the page to return to}.
# A living wagon only has to make one of these, place("wagon", {name = .., bed = .., stove = true, wash = true, larder = its list, at = its spots, back = its page}), and show it with rows().
const D = preload("res://game/draw.gd")
const N = preload("res://game/needs.gd")
const Kit = preload("res://game/kit.gd")
const RENT := .5             # a week. The cottage belongs to the railway, so no bank could take it for his debts
const DEED := 160.0
const UP := {"bed": ["A proper bed", 4.5, "A wool mattress, two pillows and a quilt. You sleep better."], "chair": ["An armchair", 3.0, "For the corner by the window."], "rug": ["A rug", 1.5, "So the floor isn't the first cold thing of the day."], "lamp": ["A hanging lamp", 1.2, "Light to read by."], "pics": ["Two framed pictures", .9, "Something to look at besides the wall."], "curtain": ["Curtains", .8, "So the whole yard doesn't watch you eat."]}
const PARTS := {"bed": ["swing_bed1", "swing_bed0"], "chair": ["swing_chair", "swing_crate"], "rug": ["swing_rug"], "lamp": ["swing_lamp"], "pics": ["swing_pic"], "curtain": ["swing_cur"]}      # shown once you have it, and what stood there before
# what you can walk up to in the cottage: x0, z0, x1, z1, the words, where the body goes and which way it faces
const SPOT := {"bed": [-3.0, -2.6, -1.95, -.62, "Go to bed", Vector3(-2.46, .82, -1.6), PI], "trunk": [-2.95, -.50, -2.05, .02, "Open the trunk", Vector3(-1.6, .3, -.24), PI / 2], "stove": [.78, -2.62, 1.72, -1.78, "Cook", Vector3(1.25, .3, -1.35), 0.0], "table": [1.6, .12, 2.64, .88, "Sit down and eat", Vector3(1.55, .3, .5), -PI / 2], "wash": [-3.04, 1.28, -2.5, 2.05, "Wash", Vector3(-2.1, .3, 1.66), PI / 2], "larder": [2.1, -2.64, 3.04, -2.2, "Open the cupboard", Vector3(2.5, .3, -1.75), 0.0]}
var game
var ui
var pg
var n                        # the needs
var q := {}                  # the cottage among the buildings of its town
var fire_p: AudioStreamPlayer3D
var tick_t := 0.0
func setup(g) -> void: game = g; ui = g.ui; pg = g.pages; n = g.needs
func d() -> Dictionary: return game.st.d
func cot() -> Dictionary:
	if typeof(d().get("cot")) != TYPE_DICTIONARY: d().cot = {}
	var c: Dictionary = d().cot; if c.has("food") and c.has("up"): return c
	c.merge({mine = true, own = false, seen = false, up = [], fire = -1.0, t = "millbrook", food = [["bread", 1, int(d().day)], ["oats", 2, 1], ["potato", 2, int(d().day)], ["beans", 1, 1], ["coffee", 1, 1]]}); return c
func now() -> float: return float(game.world.day) * 24.0 + float(game.world.hour)
func lit() -> bool: return float(cot().fire) > now()
# ---------- places
func place(kind: String, o := {}) -> Dictionary:
	var p := {id = kind, kind = kind, name = "", bed = .7, comfort = 0, stove = false, wash = false, larder = null}
	match kind:
		"cot": var c := cot(); p.merge({name = "Your cottage", bed = (.95 if c.up.has("bed") else .87) - (.14 if n.winter() and not lit() else 0.0), comfort = c.up.size(), stove = true, wash = true, larder = c.food}, true)
		"house":
			var H: Dictionary = d().houses.get(o.get("key", ""), {}); if not H.has("food"): H.food = []
			p.merge({name = "Your house", bed = minf(1.0, .88 + .03 * float(H.get("comfort", 0))), comfort = 2 + int(H.get("comfort", 0)), stove = true, wash = true, larder = H.food}, true)
		"hotel": p.merge({name = "Your room", bed = .97, comfort = 4, wash = true}, true)
		"bunk": p.merge({name = "The crew room", bed = .74, comfort = 0, wash = true}, true)
		"cab": p.merge({name = "The cab", bed = .55}, true)
	p.merge(o, true); return p
func around() -> Dictionary:             # where you are right now, as far as it does you good
	if game.mode != "foot" or game.foot == null or game.foot.under.size() < 4 or not game.foot.under[2] or game.foot.under[3] == null: return {}
	match game.foot.under[3].m:
		"cottage": return {kind = "cot", comfort = cot().up.size()}
		"saloon": return {kind = "saloon", comfort = 0}
		"hotel": return {kind = "hotel", comfort = 3}
	return {}
func at_home() -> bool: return around().get("kind", "") == "cot"
func bld() -> Dictionary:
	if q.is_empty(): for k in game.world.towns.town(cot().t).get("b", []): if k.m == "cottage": q = k
	return q
func way() -> float:                     # how far it is to your own door, or -1
	var k := bld(); if k.is_empty() or not cot().mine: return -1.0
	var w: Vector3 = game.foot.wp(); var o: Vector3 = k.t.origin; return Vector2(w.x - o.x, w.z - o.z).length()
func calls() -> bool: return not cot().seen or n.val("rest") < .28 or (n.val("food") < .28 and cot().food.size() > 0) or n.ill()      # should the way home be shown
func body_at(what: String, p := {}) -> Transform3D:      # a place may bring its own spots, in world metres: {at = {"bed": Transform3D, ...}}
	if p.get("at", {}) is Dictionary and p.get("at", {}).has(what): return p.at[what]
	var k := bld(); var s: Array = SPOT.get(what, SPOT.table); return k.t * Transform3D(Basis(Vector3.UP, s[6] + PI), s[5]) if not k.is_empty() and at_home() and SPOT.has(what) else Transform3D(Basis(Vector3.UP, game.foot.me.rotation.y if game.foot.me != null and is_instance_valid(game.foot.me) else 0.0), Vector3(game.foot.wp().x, game.foot.gy, game.foot.wp().z))
# ---------- how the cottage looks: what you have bought stands in it, and the stove burns or it doesn't
func build(m: Node3D, k: Dictionary, ins: MeshInstance3D) -> void:
	q = k; var T = game.world.towns; ins.set_instance_shader_parameter("livery", Color(.62, .58, .46)); ins.set_instance_shader_parameter("body", Color(.44, .12, .09)); ins.set_instance_shader_parameter("wear", .0)
	for g in m.find_children("swing*", "MeshInstance3D", true, false):
		if g.name == "swing1": g.set_instance_shader_parameter("amb", .7)
		else: g.set_instance_shader_parameter("room", 1.0); g.set_instance_shader_parameter("amb", .22); g.visibility_range_end = 34.0; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.set_instance_shader_parameter("livery", Color(.20, .31, .25)); g.set_instance_shader_parameter("body", Color(.44, .12, .09)); for i in g.mesh.get_surface_count(): if g.get_surface_override_material(i) == Kit.outer: g.set_surface_override_material(i, Kit.uber)
	T.hinged = T.hinged.filter(func(s): return is_instance_valid(s[1])); T.hinged.append([k, m.find_child("swing1", true, false), null, 0.0, 0.0, 0.0, cot().t])
	var ph := StandardMaterial3D.new(); ph.albedo_texture = load("res://tex/pics.jpg"); ph.uv1_scale = Vector3(.235, .44, 1); ph.uv1_offset = Vector3(.055, .53, 0); ph.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; ph.albedo_color = Color(.70, .60, .46); T._pic(m, Vector3(-2.996, 1.92, -.24), Vector2(.36, .48), 3, PI / 2); m.get_child(m.get_child_count() - 1).material_override = ph      # he and his engine
	for e in [["swing_pic", Vector3(-2.998, 1.92, -1.60), Vector2(.84, .58), 2, PI / 2], ["swing_pic", Vector3(2.998, 1.85, 1.72), Vector2(.39, .51), 4, -PI / 2]]: T._pic(m, e[1], e[2], e[3], e[4]); m.get_child(m.get_child_count() - 1).name = "pic_up"; m.get_child(m.get_child_count() - 1).set_meta("up", 1)
	if T.fmat == null: T.fmat = ShaderMaterial.new(); T.fmat.shader = load("res://shaders/flame.gdshader")
	var f: MeshInstance3D = m.find_child("swing_f", true, false); f.material_override = T.fmat; for i in f.mesh.get_surface_count(): f.set_surface_override_material(i, null)
	for l in [["fire_l", Vector3(1.04, .80, -1.55), Color(1, .50, .20), 3.2], ["lamp_l", Vector3(2.0, 1.55, .30), Color(1, .74, .44), 5.2]]: var o := OmniLight3D.new(); o.name = l[0]; o.light_color = l[2]; o.light_energy = 0.0; o.omni_range = l[3]; o.omni_attenuation = 1.3; o.shadow_enabled = false; o.light_specular = .2; o.distance_fade_enabled = true; o.distance_fade_begin = 14.0; o.distance_fade_length = 5.0; o.position = l[1]; m.add_child(o)
	fire_p = AudioStreamPlayer3D.new(); fire_p.bus = "World"; fire_p.unit_size = 1.4; fire_p.max_distance = 9.0; fire_p.volume_db = -11.0; var s: AudioStreamOggVorbis = load("res://audio/fire_loop.ogg").duplicate(); s.loop = true; fire_p.stream = s; fire_p.position = Vector3(1.05, .7, -2.1); m.add_child(fire_p); dress()
func dress() -> void:
	var k := bld(); game.world.towns.shut_out = not cot().mine; if k.is_empty() or not is_instance_valid(k.get("node")): return
	var m: Node3D = k.node; var u: Array = cot().up
	for e in PARTS: for i in PARTS[e].size(): var g := m.find_child(PARTS[e][i], true, false); if g: g.visible = u.has(e) == (i == 0)
	for g in m.get_children(): if g.has_meta("up"): g.visible = u.has("pics")
	var f := m.find_child("swing_f", true, false); if f: f.visible = lit()
func tick(dt: float) -> void:            # the stove and the lamp, while you are about
	tick_t -= dt; if tick_t > 0.0: return
	tick_t = .25; var k := bld(); if k.is_empty() or not is_instance_valid(k.get("node")) or way() > 60.0: return
	var m: Node3D = k.node; var on := lit(); var f := m.get_node_or_null("fire_l"); var l := m.get_node_or_null("lamp_l"); var fl := m.find_child("swing_f", true, false); if fl and fl.visible != on: fl.visible = on
	if f: f.light_energy = randf_range(.75, .95) if on else 0.0
	if l: l.light_energy = game.world.night * (1.25 if cot().up.has("lamp") else .8) * (1.0 if at_home() else .7); l.position = Vector3(.35, 2.0, -.25) if cot().up.has("lamp") else Vector3(2.35, 1.5, .42)
	if is_instance_valid(fire_p):
		if on and not fire_p.playing and way() < 9.0: fire_p.play(randf() * 8.0)
		elif fire_p.playing and (not on or way() > 12.0): fire_p.stop()
	if at_home() and not cot().seen: cot().seen = true; d().book.append([int(d().day), "house", "You came home to your father's cottage. His coat still hung on its peg.", ""]); ui.toast("Your father's cottage. The railway lets you keep it, $0.50 a week")
# ---------- in the cottage: what are you standing before
func near(l: Vector3, fw: Vector2) -> Array:
	var best := ""; var bv := .0
	for k in SPOT:
		var s: Array = SPOT[k]; var p := Vector2(clampf(l.x, s[0], s[2]), clampf(l.z, s[1], s[3])) - Vector2(l.x, l.z); var c := Vector2((s[0] + s[2]) * .5, (s[1] + s[3]) * .5) - Vector2(l.x, l.z); var dist := p.length(); if dist > 1.25: continue
		var v := fw.dot(c.normalized()) * 1.5 - dist * .6; if fw.dot(c.normalized()) > .55 and v > bv: bv = v; best = k
	if best == "": return []
	var t: String = SPOT[best][4]; if best == "stove" and not lit(): t = "Light the stove"
	return [t, "home_" + best]
func use(k: String) -> void:
	var p := place("cot")
	match k:
		"bed": bed(p)
		"stove":
			if not lit(): light(p)
			else: stove(p)
		"table": table(p)
		"wash": wash(p)
		"larder": larder(p)
		"trunk": trunk(p)
func light(p: Dictionary) -> void:
	if p.kind == "cot": cot().fire = now() + 10.0
	game.sound.ui("shovel1", -8.0); dress(); tick_t = 0.0; ui.toast("The stove is lit. It burns till tomorrow if you sleep by it"); if p.kind != "cot": stove(p)
func back(p: Dictionary) -> Callable: return p.back if p.has("back") else Callable()
func head(p: Dictionary, t: String, sub: String) -> void: pg.open("home", t, sub, "Back" if p.has("back") else "Leave", back(p)); pg.body.add_child(strip())
func strip() -> Control:                 # the four of them in a row, on every page where they matter
	var h: HBoxContainer = ui.hb(18); for k in ["food", "rest", "hp", "mood", "clean"]: var m := Meter.new(); m.v = n.val(k); m.t = n.word(k); m.i = N.ICON[k]; m.custom_minimum_size = Vector2(0, 48); m.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(m)
	return h
# ---------- bed
func wake(h: float) -> String: var t: float = fposmod(game.world.hour + h, 24.0); return "%d:%02d" % [int(t), int(fposmod(t, 1.0) * 60.0)]
func night() -> float: var h: float = game.world.hour; var k: float = (30.0 - h) if h > 6.0 else 6.0 - h; return k if k > 6.5 else 7.5      # until six, or a fair night if it has got late
func bed(p: Dictionary) -> void:
	head(p, "Bed", p.name); var k := night(); pg.offer("Sleep until morning", "You wake at %s." % wake(k) + (" The stove is out and it's winter. You'd sleep cold." if p.kind == "cot" and n.winter() and not lit() else ""), "Sleep", func(): rest(p, k), true, game.world.hour > 17.0 or game.world.hour < 5.0)
	pg.offer("A nap", "Two hours with your boots off.", "Nap", func(): rest(p, 2.0), true, game.world.hour <= 17.0 and game.world.hour >= 5.0); if n.val("food") < .3: pg.text("You'd sleep better with something in your stomach.")
func rest(p: Dictionary, h: float) -> void:
	if p.kind == "cot" and lit(): cot().fire = now() + h + 1.5      # banked up for the night
	await n.act("sleep", body_at("bed", p), 3.6, func(): n.sleep(h, p.bed, p.comfort); game._keep())
	cur_off(); ui.toast(("Day %d, %s. %s" % [int(d().day), game.st.SEASONS[game.st.season()].to_lower(), n.word("rest")]) if h > 4.0 else "You feel better for that")
func cur_off() -> void: pg.cur = ""; game.foot.with = ""
# ---------- stove
func has_what(p: Dictionary) -> Array: return p.larder if p.larder is Array else []
func stove(p: Dictionary) -> void:
	head(p, "Stove", "What you cook feeds you better than what you buy"); var L := has_what(p); var B: Array = d().grub; var any := false
	var R: Array = N.COOK.filter(func(r): return n.can_cook(L, B, r)) + N.COOK.filter(func(r): return not n.can_cook(L, B, r))
	for r in R:
		var w := ", ".join(r[1].keys().map(func(k): return ("%d " % r[1][k] if r[1][k] > 1 else "") + String(N.FOOD[k][0]).to_lower())); var ok: bool = n.can_cook(L, B, r); any = any or ok
		pg.offer(r[0], w.capitalize().left(1) + w.substr(1) + ("." if int(r[2]) < 2 else (". A cup now and a flask to take along." if r[1].has("coffee") else ". One plate now, one in the lunch tin.")), "Cook" if ok else "Missing", func(): cook(p, r), ok, ok)
	if not any: pg.text("Nothing here to cook. The store has oats, potatoes, eggs, bacon and coffee for a few cents.")
func cook(p: Dictionary, r: Array) -> void:
	if not n.can_cook(has_what(p), d().grub, r): return
	await n.act("eat", body_at("table", p), 5.0, func(): game._pass(.15 if r[1].has("coffee") or r[1].has("oats") else .5); n.cook(has_what(p), d().grub, r); game._keep())
	game.sound.ui("cutlery0", -10.0); cur_off(); ui.toast("%s. %s" % [r[0], n.word("food")]); if p.has("back"): n.then(p.back)
# ---------- table, cupboard, washstand, trunk
func table(p: Dictionary) -> void:
	head(p, "Table", "From the cupboard and from your bag"); var any := false
	for s in [["In the cupboard", has_what(p)], ["In your bag", d().grub]]: any = foods(s[0], s[1], "Eat", func(k): munch(s[1], k, func(): table(p))) or any
	if not any: pg.text("Nothing that can be eaten as it is." if n.kinds(d().grub).size() + n.kinds(has_what(p)).size() > 0 else "Nothing to eat in the house.")
	pg.offer("A glass of water", "From the pump outside.", "Drink", _water, true, false)
func _water() -> void:
	if n.val("rest") < .9: n.fill(.0, .0, .01)
	ui.toast("Cold and clean")
func foods(t: String, L: Array, b: String, cb: Callable, raw = false) -> bool:
	var K: Array = n.kinds(L, raw); if K.is_empty(): return false
	pg.head(t); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); pg.body.add_child(g)
	for k in K: g.add_child(slim("%s, %d" % [N.FOOD[k][0], n.count(L, k)], about(L, k), b, cb.bind(k)))
	return true
func about(L: Array, k: String) -> String:
	var o: int = n.keeps(L, k, 1.6 if L != d().grub else 1.0); var F: Array = N.FOOD[k]; return ("For the pan" if F[4] else ("Wakes you up" if k == "flask" else ("A meal" if F[2] > .5 else ("Filling" if F[2] >= .24 else "A bite")))) + ("" if o < 0 else (". Good for %d days" % o if o > 1 else (". Use it by tomorrow" if o == 1 else ". Use it today")))
func slim(t: String, w: String, b: String, cb: Callable, on := true, first := false) -> PanelContainer:
	var r: PanelContainer = ui.row(); r.add_theme_stylebox_override("panel", ui.box(Color(.17, .15, .13), 12, 1, D.LINE, 10)); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var h: HBoxContainer = ui.hb(8); r.add_child(h); var a: VBoxContainer = ui.vb(-2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(ui.lab(t, 22, D.CREAM, ui.F7)); if w != "": a.add_child(ui.wrapl(ui.lab(w, 18, D.DIM)))
	var bt: Button = ui.btn(b, cb, first, on); bt.custom_minimum_size = Vector2(92, 54); h.add_child(bt); return r
func munch(L: Array, k: String, then: Callable) -> void:
	if n.val("food") > .97 and k != "flask": ui.toast("You couldn't eat another bite"); return
	if n.body() != null and at_home(): await n.act("drink" if k == "flask" else "eat", body_at("table"), 4.0)
	if n.eat(L, k): game.sound.ui("cutlery%d" % (randi() % 3) if game.mode != "drive" else "clack3", -14.0); then.call() if game.modal else n.then(then); ui.toast("%s. %s" % [N.FOOD[k][0], n.word("food")])
func larder(p: Dictionary) -> void:
	head(p, "Cupboard", "Food keeps longer here than in a bag"); var L := has_what(p); var B: Array = d().grub
	var x := foods("In the cupboard", L, "Take", func(k): _move(p, L, B, k), null); var y := foods("In your bag", B, "Put away", func(k): _move(p, B, L, k), null)
	if not x and not y: pg.text("A mouse would starve here. The store sells groceries.")
func _move(p: Dictionary, a: Array, b: Array, k: String) -> void:
	var dd: int = n.take(a, k); if dd >= 0: n.add(b, k, 1, dd)
	larder(p)
func wash(p: Dictionary) -> void:
	await n.act("wash", body_at("wash", p), 3.6, func(): game._pass(.2); n.me().clean = 1.0; n.up("mood", .03)); ui.toast("Clean hands, clean face"); if p.has("back"): n.then(p.back)
func trunk(p: Dictionary) -> void:
	head(p, "His trunk", "And what the place still wants"); var c := cot(); pg.text("Old timetables, a watch that stopped in 1879, letters he never showed you." if not c.own else "Old timetables, a watch that stopped in 1879, and now the deed to the house.", D.CREAM)
	for k in UP: if c.up.has(k): var h: HBoxContainer = ui.hb(12); pg.body.add_child(h); var l: Label = ui.lab(UP[k][0], 24, D.CREAM, ui.F7); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(ui.lab("Yours", 22, D.GREEN, ui.F7))
	var miss: Array = UP.keys().filter(func(k): return not c.up.has(k)); if miss.size(): pg.text("It could use %s. The general store sells them and sends a boy round." % ", ".join(miss.map(func(k): return String(UP[k][0]).to_lower().replace("a proper bed", "a proper bed"))))
	if not c.own: pg.offer("Buy the cottage", "It belongs to the railway. You pay $0.50 a week for it, as your father did.", pg.cash(DEED), func(): if pg.pay(DEED, "Bought the cottage"): c.own = true; d().book.append([int(d().day), "house", "You bought your father's cottage from the railway.", ""]); trunk(p), d().cash >= DEED, false)
# ---------- a house you bought, a room, a bunk: everything on one page, because you don't walk through them
func rows(p: Dictionary) -> void:
	pg.body.add_child(strip()); var k := night(); pg.offer("Go to bed", "You wake at %s." % wake(k), "Sleep", func(): rest(p, k)); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); pg.body.add_child(g)
	var add := func(t: String, cb: Callable): var b: Button = ui.btn(t, cb); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 60; g.add_child(b)
	add.call("Nap two hours", func(): rest(p, 2.0))
	if p.stove: add.call("Cook", func(): stove(p))
	add.call("Eat", func(): table(p))
	if p.larder is Array: add.call("Cupboard", func(): larder(p))
	if p.wash: add.call("Wash", func(): wash(p))
func bunk() -> void:                     # for the crews, at every station
	if pg.pay(.15, "A bunk in the crew room"): var p := place("bunk"); rest(p, night())
# ---------- the shop
func groceries(t: String, again: Callable) -> void:
	pg.head("Groceries"); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); pg.body.add_child(g); var B: Array = d().grub
	for k in N.SHOP:
		var F: Array = N.FOOD[k]; var c: float = n.price(F[1] * clampf(game.st.life.price(F[7], t), .8, 1.8)); var h: int = n.count(B, k)
		g.add_child(slim(F[0], ("For the pan" if F[4] else ("Filling" if F[2] >= .24 else "A bite")) + (", keeps" if int(F[3]) == 0 else ", %d days" % int(F[3])) + (". You have %d" % h if h > 0 else ""), pg.cash(c), func(): if pg.pay(c, F[0]): n.add(B, k); n.learn("trade", .2); again.call(), d().cash >= c, k in ["bread", "cheese", "beans"]))
func wares(m: float, again: Callable) -> void:
	if not n.me().coat: var c: float = n.price(4.5 * m); pg.offer("A winter coat", "Thick wool, two rows of buttons. Without one the cold wears you down.", pg.cash(c), func(): if pg.pay(c, "A winter coat"): n.me().coat = true; n.up("mood", .04); again.call(), d().cash >= c, n.winter())
	var C := cot(); if not C.mine: return
	var L: Array = UP.keys().filter(func(k): return not C.up.has(k)); if L.is_empty(): return
	pg.head("For your cottage"); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); pg.body.add_child(g)
	for k in L: var c: float = n.price(UP[k][1] * m); g.add_child(slim(UP[k][0], UP[k][2], pg.cash(c), func(): if pg.pay(c, UP[k][0]): C.up.append(k); n.learn("trade", .4); dress(); ui.toast("A boy takes it round to your cottage"); again.call(), d().cash >= c))
# ---------- the lunch tin: on foot, at the throttle, anywhere. It stops the clock while you choose
func tin() -> void:
	var v: VBoxContainer = ui.sheet("tin", "Lunch tin", 900); v.add_child(strip()); var B: Array = d().grub; var K: Array = n.kinds(B, false); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8)
	if K.size(): v.add_child(g)
	for k in K.slice(0, 8): g.add_child(slim("%s, %d" % [N.FOOD[k][0], n.count(B, k)], about(B, k), "Eat" if k != "flask" else "Drink", func(): munch(B, k, tin), true, N.FOOD[k][2] >= .5))
	if K.is_empty(): v.add_child(ui.wrapl(ui.lab("Empty. Bread, cheese and beans cost a few cents at any store, and the saloon has a hot meal.", 22, D.DIM)))
	var h: HBoxContainer = ui.hb(10); v.add_child(h)
	if game.mode == "drive":
		var still: bool = absf(game.tr.con.speed()) < .1; for e in [[1.0, "Nap an hour"], [2.0, "Nap two hours"]]: var b: Button = ui.btn(e[1] if still else "Stop the train to nap", func(): nap(e[0]), false, still); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b); if not still: break
	var c: Button = ui.btn("Back to the cab" if game.mode == "drive" else "Carry on", func(): ui.close(), true); c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(c)
func nap(h: float) -> void:              # on the fireman's seat, brake hard on. Worse than any bed
	if game.mode != "drive" or absf(game.tr.con.speed()) > .1: return
	ui.close(); var s = game.tr.steam; s.regulator = 0.0; s.brake = 1.0; s.brake_cyl = 1.0
	await game._fade(_napped.bind(h, s))
	game.hud.say("You slept with your boots on. The fire has burned low", 4.0)
func _napped(h: float, s) -> void:
	n.sleep(h, place("cab").bed, 0.0); s.fire = maxf(95.0, s.fire - 40.0 * h); s.psi = maxf(85.0, s.psi - 14.0 * h); if d().job != null: d().job.left = maxf(0.0, float(d().job.left) - h * 6.0)
	game._keep()
# ---------- who you are, the first page of the notebook
func you() -> void:
	var m: Dictionary = n.me(); var h: HBoxContainer = ui.hb(20); pg.body.add_child(h); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", ui.box(Color(.10, .09, .08), 12, 1, D.LINE, 6)); pc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(pc); pc.add_child(face()); var v: VBoxContainer = ui.vb(9); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v)
	v.add_child(ui.wrapl(ui.lab("%d years old. %s" % [int(pg.age()), "You run your own engine." if d().own else "You drive for wages."], 22, D.DIM)))
	for k in N.KEYS: var b := Meter.new(); b.wide = true; b.v = n.val(k); b.t = n.word(k); b.nm = N.NAME[k]; b.i = N.ICON[k]; b.custom_minimum_size = Vector2(0, 38); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(b)
	var hint := ""; if n.val("food") < .3: hint = "Eat from your bag, in a saloon, or cook at home."
	elif n.val("rest") < .28: hint = "Sleep at home, in a hotel, or on a bunk at the station."
	elif n.ill(): hint = "Eat and sleep well, and see a doctor."
	elif n.val("mood") < .3: hint = "Talk to somebody, hear the piano, eat well, go home."
	elif n.val("clean") < .2: hint = "There's a washstand at home."
	if hint != "": v.add_child(ui.wrapl(ui.lab(hint, 20, D.BRASS)))
	if n.val("hp") < .6 and game.mode == "foot" and game.foot.here() != "": pg.offer("Send for the doctor", "He comes within the hour.", "$3", func(): if pg.pay(3.0, "The doctor"): await n.act("sit", body_at("none"), 1.0, func(): game._pass(1.0); n.doctor()); n.then(func(): pg.notebook("you")), d().cash >= 3.0)
	pg.head("What you have learned"); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 8); pg.body.add_child(g)
	for k in N.SK:
		var r: PanelContainer = ui.row(); r.add_theme_stylebox_override("panel", ui.box(Color(.17, .15, .13), 12, 1, D.LINE, 10)); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; g.add_child(r); var a: VBoxContainer = ui.vb(3); r.add_child(a); var t: HBoxContainer = ui.hb(8); a.add_child(t); var l: Label = ui.lab(N.SK[k], 22, D.CREAM, ui.F7); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; t.add_child(l); t.add_child(ui.lab(str(n.lv(k)), 24, D.BRASS, ui.F7))
		var b := Meter.new(); b.bare = true; b.v = n.part(k); b.custom_minimum_size = Vector2(0, 9); a.add_child(b); a.add_child(ui.wrapl(ui.lab(n.gives(k) if n.lv(k) > 1 else {"drive": "Grows with every kilometre", "fire": "Grows with every shovel of coal", "strong": "Grows with hard work and walking", "charm": "Grows when you talk to people", "trade": "Grows when you haggle and buy", "ride": "Grows on horseback"}[k], 17, D.DIM)))
	pg.head("On you"); pg.text(("A warm winter coat." if m.coat else "No coat. Winter is hard without one.") + "  " + _stuff(), D.CREAM)
	if n.kinds(d().grub, false).size(): foods("In the lunch tin", d().grub, "Eat", func(k): munch(d().grub, k, func(): pg.notebook("you")))
	var R: Array = n.kinds(d().grub, true); if R.size(): pg.text("For the pan: " + ", ".join(R.map(func(k): return "%s %d" % [String(N.FOOD[k][0]).to_lower(), n.count(d().grub, k)])) + ".")
	if cot().mine: pg.head("Home"); pg.text(("Your father's cottage in %s, by the engine shed. " % game.st.life.nm(cot().t)) + ("It's yours." if cot().own else "Rent is $0.50 a week.") + (" %d of 6 things to make it a home." % cot().up.size()), D.CREAM)
func _stuff() -> String:
	var o := []; for k in pg.GIFTS: if pg.bag(k) > 0: o.append("%s%s" % [String(pg.GIFTS[k][0]).to_lower(), " (%d)" % pg.bag(k) if pg.bag(k) > 1 else ""])
	if pg.bag("stakes") > 0: o.append("%d survey stakes" % pg.bag("stakes"))
	return "Your pockets are empty." if o.is_empty() else "In your bag: %s." % ", ".join(o)
func face() -> Control:                  # himself, alive, if the body is there. The painted portrait until then
	var s := Vector2(210, 300)
	if ResourceLoader.exists("res://game/myself.gd"):
		var c = load("res://game/myself.gd"); if c is GDScript and c.get_script_method_list().any(func(f): return f.name == "portrait"):
			var o = c.portrait(Vector2i(420, 640)); if o is Control: o.custom_minimum_size = s; return o
			if o is Texture2D: var t := TextureRect.new(); t.texture = o; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = s; return t
	var p: TextureRect = pg.pic(n.me().get("model", "hero"), 210.0); p.custom_minimum_size = Vector2(210, 250); return p
class Meter extends Control:             # one need or one skill as a bar
	const DD = preload("res://game/draw.gd")
	var v := .5; var t := ""; var nm := ""; var i := ""; var wide := false; var bare := false
	func _bar(r: Rect2, c: Color) -> void:
		var s := StyleBoxFlat.new(); s.bg_color = Color(1, 1, 1, .11); s.set_corner_radius_all(int(r.size.y * .5)); draw_style_box(s, r); if v <= .004: return
		var f := StyleBoxFlat.new(); f.bg_color = c; f.set_corner_radius_all(int(r.size.y * .5)); draw_style_box(f, Rect2(r.position, Vector2(maxf(r.size.y, r.size.x * v), r.size.y)))
	func _draw() -> void:
		var F5: Font = load("res://fonts/b5.woff2"); var F7: Font = load("res://fonts/b7.woff2"); var c := DD.need(v)
		if bare: _bar(Rect2(0, 0, size.x, size.y), DD.BRASS); return
		if wide:
			DD.icon(self, i, Vector2(15, size.y * .5), 13, c); draw_string(F7, Vector2(40, size.y * .5 + 8), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, DD.CREAM); _bar(Rect2(128, size.y * .5 - 7, size.x - 128 - 132, 14), c); draw_string(F5, Vector2(size.x - 120, size.y * .5 + 7), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c if v < .28 else DD.DIM); return
		DD.icon(self, i, Vector2(13, 14), 12, c); draw_string(F5, Vector2(33, 21), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, c if v < .28 else DD.CREAM); _bar(Rect2(0, 34, size.x, 9), c)
