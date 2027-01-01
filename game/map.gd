extends Control
# The country on paper: towns, lines, your horse and train, your stakes. Drag to move, pinch or buttons to zoom, tap a town for news, tap the ground to mark a stake.
const D = preload("res://game/draw.gd")
var game
var tex: Texture2D = load("res://ui/country.jpg")
var c := Vector2.ZERO        # map point in the middle, world metres
var z := .045                # pixels per metre
var touches := {}
var moved := 0.0
var pinch := 0.0
var sel := ""
var plan := {}
var law := {}                # owners you go to court against
var info: VBoxContainer
var grade := .022
var from_id := ""
var F5: Font = load("res://fonts/b5.woff2")
var F7: Font = load("res://fonts/b7.woff2")
func open(g) -> void:
	game = g; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; var w: Vector3 = game.foot.wp(); c = Vector2(w.x, w.z); clip_contents = true
	var p := PanelContainer.new(); p.theme = game.ui.th; add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); p.offset_left = -486; p.offset_right = -14; p.offset_top = 14; p.offset_bottom = -14
	var sc := ScrollContainer.new(); sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; p.add_child(sc); info = game.ui.vb(9); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; var mg := MarginContainer.new(); mg.add_theme_constant_override("margin_right", 16); mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(mg); mg.add_child(info); side()
func S() -> Array: return game.st.d.stakes
func to_px(x: float, y: float) -> Vector2: return (Vector2(x, y) - c) * z + Vector2(size.x * .5 - 230.0, size.y * .5)
func to_w(p: Vector2) -> Vector2: return (p - Vector2(size.x * .5 - 230.0, size.y * .5)) / z + c
func lab(t: String, fs := 21, col := D.DIM, f: Font = null) -> void: info.add_child(game.ui.wrapl(game.ui.lab(t, fs, col, f)))
func btn(t: String, cb: Callable, first := false, on := true) -> void: info.add_child(game.ui.btn(t, cb, first, on))
func side() -> void:
	for q in info.get_children(): q.queue_free()
	var h: HBoxContainer = game.ui.hb(8); info.add_child(h); for q in [["-", func(): z = maxf(.009, z / 1.5)], ["+", func(): z = minf(.6, z * 1.5)], ["Me", func(): var w: Vector3 = game.foot.wp(); c = Vector2(w.x, w.z)], ["Close", func(): game.ui.close()]]: var b: Button = game.ui.btn(q[0], q[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b)
	var L = game.st.life
	if sel != "":
		var T: Dictionary = L.D.t[sel]; lab(L.nm(sel), 32, D.CREAM, game.ui.FS); lab("%s, %d people. %s" % [{"farm": "Farm village", "wood": "Logging village", "coal": "Coal mine", "ore": "Ore mine", "copper": "Copper mine", "salt": "Salt works", "oil": "Oil wells", "grain": "Grain town", "cattle": "Cattle town", "fish": "Fishing village", "port": "Port", "market": "Market town", "rest": "Quiet village"}[L.kind(sel)], int(T.pop), ["People are leaving.", "Hard times.", "They get by.", "Business is good.", "Booming."][clampi(int(T.good * 6.0), 0, 4)]], 21, D.CREAM)
		lab(("On the railway." if L.rail.has(sel) else "No railway.") + (" They've run out of %s." % game.st.GOODS[T.short].name.to_lower() if T.short != "" else ""), 21, D.EMBER if T.short != "" else D.DIM)
	lab("Your own line", 27, D.CREAM, F7)
	if game.st.d.get("building") != null: var q: Dictionary = game.st.d.building; lab("%d men are laying the line to %s. Finished in %d days." % [18, L.nm(q.end), maxi(1, int(q.ready) - int(game.st.d.day))]); return
	if S().is_empty(): lab("Buy stakes at a shop, ride out, and plant them where the line should pass. Or tap the map and a man will plant one for you, for a dollar. The last stake must stand beside the village you want to reach.")
	else: lab("%d stakes in the ground, %d in your bag." % [S().size(), game.pages.bag("stakes")])
	if S().size() > 0:
		var h2: HBoxContainer = game.ui.hb(8); info.add_child(h2); for q in [["Undo", func(): S().pop_back(); game.pages.put("stakes", 1); game.foot.stakes(); plan = {}; side()], ["Pull all", func(): game.pages.put("stakes", S().size()); S().clear(); game.foot.stakes(); plan = {}; side()]]: var b: Button = game.ui.btn(q[0], q[1]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(b)
	if S().size() >= 2:
		lab("Steepest slope you allow"); var h3: HBoxContainer = game.ui.hb(6); info.add_child(h3)
		for q in [[.014, "1.4%"], [.022, "2.2%"], [.032, "3.2%"]]: var b: Button = game.ui.btn(q[1], func(): grade = q[0]; plan = {}; side(), grade == q[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h3.add_child(b)
		btn("Ask Amos what it takes", ask, plan.is_empty())
	if not plan.is_empty(): show_plan()
func ask() -> void:
	law.clear()
	var f: Dictionary = start(); var e := end(); if f.is_empty(): plan = {}; return
	var p: Dictionary = load("res://game/survey.gd").new(game.world).plan(f, S(), grade, e); if e == "" and p.has("P"): p.ok = false; p.why.append("The last stake has to stand within a kilometre of a village without a railway.")
	plan = p; side(); game.say("f_ok" if p.ok and p.tun + p.brg < 300 else ("f_tight" if p.get("radius", 999.0) < 150.0 else ("f_steep" if p.get("tun", 0.0) > 200.0 else "f_surv1")), true)
func start() -> Dictionary:               # the station nearest to the first stake
	var best := {}; var bd := 1e18; var p := Vector2(S()[0][0], S()[0][1])
	for r in game.world.routes: for q in game.world.routes[r].stations: var o: Vector3 = q.base.origin; var d := p.distance_squared_to(Vector2(o.x, o.z)); if d < bd - 1.0: bd = d; best = q
	return best
func end() -> String:
	var p := Vector2(S()[-1][0], S()[-1][1]); for q in game.world.land.info.places: if not game.st.life.rail.has(q.id): var o: Vector3 = game.world.towns.T[q.id].mid; if p.distance_to(Vector2(o.x, o.z)) < 1000.0: return q.id
	return ""
func show_plan() -> void:
	if not plan.has("P"): for w in plan.why: lab(w, 22, D.EMBER)
	if not plan.has("P"): return
	lab("%s to %s, %.1f km" % [game.st.life.nm(plan.from), game.st.life.nm(plan.end) if plan.end != "" else "nowhere yet", plan.L / 1000.0], 24, D.CREAM, F7); var pr := Profile.new(); pr.p = plan; pr.custom_minimum_size = Vector2(0, 120); info.add_child(pr); lab("Steepest %.1f%%, sharpest bend %d m, climbs %d m." % [plan.grade * 100.0, int(minf(plan.radius, 2000.0)), int(plan.climb)])
	for s in plan.spots.slice(0, 7): btn(s[2], func(): c = s[0]; z = maxf(z, .12))
	for q in [["track", "Rails and sleepers"], ["dig", "Digging and banks"], ["bridge", "Bridges"], ["tunnel", "Tunnels"], ["land", "Land"]]: if plan.cost[q[0]] > 0: var h: HBoxContainer = game.ui.hb(8); info.add_child(h); var l: Label = game.ui.lab(q[1], 20, D.DIM); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(game.ui.lab(game.ui.money(plan.cost[q[0]]), 21, D.CREAM, F7))
	if plan.owners.size(): lab("Whose land it crosses", 23, D.CREAM, F7)
	for o in plan.owners:
		var P: Dictionary = game.st.life.D.p.get(o.who, {}); var nm: String = "Government land" if o.who == "" else "%s, %s" % [game.st.life.full(P) if P.met else ("A " + game.pages.job(P)), game.st.life.nm(P.t)]; var forced: bool = law.has(o.who)
		var h: HBoxContainer = game.ui.hb(8); info.add_child(h); var l: Label = game.ui.wrapl(game.ui.lab("%s, %d m" % [nm, int(o.m)], 20, D.EMBER if o.no and not forced else D.DIM)); h.add_child(l); h.add_child(game.ui.lab("by law" if forced else ("won't sell" if o.no else (game.ui.money(o.price) if o.price > 0 else "free")), 21, D.CREAM, F7))
		if o.no and not forced: btn("Take it by law, $150", func(): law[o.who] = 1; _law(); side())
	if plan.owners.any(func(o): return o.no and not law.has(o.who)): plan.ok = false; lab("Somebody won't have a railway on his land. Win him over, go around, or use the law. The village will remember which.", 21, D.EMBER)
	for w in plan.why: lab(w, 22, D.EMBER)
	var d: Dictionary = game.st.d; var can: bool = plan.ok and d.own and d.cash + maxf(0.0, d.credit - d.loan) >= plan.total; btn("Build it, %s" % game.ui.money(plan.total), build, true, can)
	if not d.own: lab("You need your own engine first. Nobody builds a railway for a hired driver.")
	elif plan.ok and not can: lab("You have %s, and the bank would lend %s." % [game.ui.money(d.cash), game.ui.money(maxf(0.0, d.credit - d.loan))])
	lab("Takes about %d days." % plan.days)
func _law() -> void: plan.total += 150.0; plan.cost.land += 150.0; plan.ok = plan.why.is_empty()
func build() -> void:
	var said_ := false
	for o in plan.owners:
		var P: Dictionary = game.st.life.D.p.get(o.who, {}); if P.is_empty(): continue
		if law.has(o.who): P.u = -80.0; game.st.life.remember(P, "wronged", "me", 5.0); game.st.life.D.t[P.t].u = float(game.st.life.D.t[P.t].u) - 15.0; for q in game.st.life.here(P.t): q.u -= 6.0
		else: P.c += o.price; P.u = minf(100, P.u + 5.0)
		if not said_ and P.met: said_ = true; game.greet_person(o.who, game.speech.pick(P, "law_" if law.has(o.who) else "land_yes"))
	var d: Dictionary = game.st.d; game.st.charge(plan.total, "Railway to %s" % game.st.life.nm(plan.end)); var sl: float = plan.L - 130.0
	d.building = {id = "p%d" % (d.lines.size() + 1), P = Array(plan.P), route = plan.route, js = plan.js, dir = plan.dir, end = plan.end, stops = [{id = plan.end, name = game.st.life.nm(plan.end), s = sl}], ready = int(d.day) + plan.days, cost = plan.total}; game.st.note("Work has started on your line to %s." % game.st.life.nm(plan.end)); d.book.append([int(d.day), "line", "You started a railway to %s." % game.st.life.nm(plan.end), ""]); plan = {}; d.stakes = []; game.foot.stakes(); game.sound.ui("coin", -4.0); game._keep(); side()
class Profile extends Control:
	var p := {}
	func _draw() -> void:
		var n: int = p.y.size(); var lo := 1e9; var hi := -1e9; for i in n: lo = minf(lo, minf(p.y[i], p.g[i])); hi = maxf(hi, maxf(p.y[i], p.g[i]))
		var sy := (size.y - 12.0) / maxf(20.0, hi - lo); var a := PackedVector2Array(); var b := PackedVector2Array(); for i in n: a.append(Vector2(size.x * i / (n - 1), size.y - 6 - (p.g[i] - lo) * sy)); b.append(Vector2(size.x * i / (n - 1), size.y - 6 - (p.y[i] - lo) * sy))
		var f := a.duplicate(); f.append(size); f.append(Vector2(0, size.y)); draw_colored_polygon(f, Color(.36, .30, .20)); draw_polyline(b, Color(.95, .78, .42), 3.0, true)
func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed: touches[e.index] = e.position; moved = 0.0 if touches.size() == 1 else 99.0; pinch = 0.0
		else:
			if touches.size() == 1 and moved < 14.0: tap(e.position)
			touches.erase(e.index)
		accept_event()
	elif e is InputEventScreenDrag and touches.has(e.index):
		touches[e.index] = e.position; moved += e.relative.length()
		if touches.size() == 1: c -= e.relative / z
		elif touches.size() == 2:
			var k: Array = touches.values(); var d: float = k[0].distance_to(k[1]); if pinch > 0.0: z = clampf(z * d / pinch, .009, .6)
			pinch = d
		accept_event()
func tap(p: Vector2) -> void:
	var w := to_w(p); for q in game.world.land.info.places: if to_px(q.x, q.z).distance_to(p) < 30.0: sel = q.id; side(); return
	if z < .03: z = .07; c = w; return
	if game.st.d.get("building") != null or game.pages.bag("stakes") < 1: game.ui.toast("You have no stakes. Shops sell them" if game.st.d.get("building") == null else "One line at a time"); return
	if not game.pages.pay(1.0, "A man to plant a stake"): return
	game.pages.put("stakes", -1); S().append([w.x, w.y]); plan = {}; game.foot.stakes(); side()
func _process(_d: float) -> void: queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.47, .56, .56)); var I: Dictionary = game.world.land.info; var m: float = I.m; draw_texture_rect(tex, Rect2(to_px(-I.cx * m, -I.cy * m), Vector2(I.w, I.h) * m * z), false)
	for id in game.world.land.lines: var L: Dictionary = game.world.land.lines[id]; _line(L.P, 0, L.n, D.INK if not id.begins_with("p") else Color(.62, .16, .08))
	var T = game.world.routes.main.track; _line(T.P, int(game.world.off / 2.0), int(game.world.off / 2.0) + 6100, D.INK)
	if game.st.d.get("building") != null: var B: Array = game.st.d.building.P; for i in range(0, B.size() / 3 - 30, 40): draw_line(to_px(B[i * 3], B[i * 3 + 2]), to_px(B[(i + 20) * 3], B[(i + 20) * 3 + 2]), Color(.62, .16, .08), 3.0, true)
	if plan.has("B"): for i in range(0, plan.B.size() - 4, 3): draw_line(to_px(plan.B[i].x, plan.B[i].y), to_px(plan.B[i + 3].x, plan.B[i + 3].y), Color(.75, .22, .08), 3.5, true)
	for s in plan.get("spots", []): draw_circle(to_px(s[0].x, s[0].y), 8, D.EMBER, true, -1, true)
	var pr := Vector2.INF
	for q in S():
		var p := to_px(q[0], q[1]); if pr != Vector2.INF and not plan.has("B"): draw_dashed_line(pr, p, Color(.6, .2, .1, .7), 2.0, 8.0)
		pr = p; draw_circle(p, 5, Color(.75, .15, .08), true, -1, true); draw_circle(p, 2, D.CREAM, true, -1, true)
	for q in I.places:
		var p := to_px(q.x, q.z); if p.x < -80 or p.y < -40 or p.x > size.x or p.y > size.y + 40: continue
		var on: bool = game.st.life.rail.has(q.id); var big: bool = q.kind in ["port", "market"]; draw_circle(p, 8 if big else 6, D.INK, true, -1, true); draw_circle(p, 5 if big else 3.5, D.CREAM if on else Color(.75, .62, .42), true, -1, true)
		if z > .013 or big or q.id == sel: var fs := 21 if big else 18; var w := F7.get_string_size(q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string_outline(F7, p + Vector2(-w * .5, -13), q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(.93, .88, .74, .85)); draw_string(F7, p + Vector2(-w * .5, -13), q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(.15, .10, .07))
		if game.st.life.D.t[q.id].short != "": draw_circle(p + Vector2(11, 0), 4, D.EMBER, true, -1, true)
	var hk: Dictionary = game.home.bld(); if not hk.is_empty() and game.home.cot().mine and z > .02: var hp2 := to_px(hk.t.origin.x, hk.t.origin.z) + (Vector2(0, 0) if z > .09 else Vector2(17, 13)); draw_circle(hp2, 12, Color(.93, .88, .74, .9), true, -1, true); D.icon(self, "home", hp2, 9, Color(.50, .16, .08)); if z > .05: draw_string_outline(F7, hp2 + Vector2(16, 6), "Home", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(.93, .88, .74, .85)); draw_string(F7, hp2 + Vector2(16, 6), "Home", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(.50, .16, .08))
	var me: Vector3 = game.foot.wp(); var mp := to_px(me.x, me.z); var a: float = -game.foot.base.basis.get_euler().y - game.foot.yaw; var f := Vector2(0, -1).rotated(a); draw_colored_polygon(PackedVector2Array([mp + f * 17, mp + f.rotated(2.5) * 12, mp + f.rotated(-2.5) * 12]), D.EMBER)
	if game.foot.horse and not game.foot.riding: var hp: Vector3 = game.foot.horse.position; draw_circle(to_px(hp.x, hp.z), 6, Color(.35, .2, .1), true, -1, true)
	draw_string(F5, Vector2(24, size.y - 22), "%.0f km across" % ((size.x - 480.0) / z / 1000.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, D.INK)
func _line(P: PackedFloat32Array, a: int, b: int, col: Color) -> void:
	var st: int = maxi(3, int(7.0 / z / 2.0)); var pts := PackedVector2Array(); var i := a
	while i < b: pts.append(to_px(P[i * 3], P[i * 3 + 2])); i += st
	pts.append(to_px(P[(b - 1) * 3], P[(b - 1) * 3 + 2])); if pts.size() > 1: draw_polyline(pts, col, 3.0, true)
