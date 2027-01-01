extends Control
# Driving controls. One control handles every finger itself so levers and buttons work together.
const D = preload("res://game/draw.gd")
signal pressed(id: String)
var tr
var world
var game
var F5: Font = load("res://fonts/b5.woff2")
var F7: Font = load("res://fonts/b7.woff2")
var touch := {}              # finger -> {id, start, val}
var look := Vector2.ZERO
var rects := {}
var lever := {}              # id -> Rect2
var hint := ""
var hint_ids: Array = []
var held := {}
var show_ctl := true
var pinch := 0.0
var glow := 0.0
var toast := ""
var toast_t := 0.0
var cur_limit := 60
var next_limit := 0
var nudge: Array = []        # a pulsing ring on the control that needs attention
var sig_d := 0.0            # metres to a signal at stop, 0 if none
var nudge_b := false         # rolling back: the brake flashes
var next_dist := 0.0
func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func layout() -> void:
	var W := size.x; var H := size.y; var m := 46.0; rects.clear(); lever.clear()
	lever["regulator"] = Rect2(m, H - 372, 92, 330); lever["reverser"] = Rect2(m + 112, H - 372, 92, 330); lever["brake"] = Rect2(W - m - 92, H - 372, 92, 330)
	var bx := W - m - 92 - 74.0
	rects["whistle"] = [Vector2(bx, H - 92), 50.0]; rects["bell"] = [Vector2(bx, H - 210), 42.0]; rects["sand"] = [Vector2(bx, H - 318), 42.0]
	rects["shovel"] = [Vector2(m + 112 + 92 + 82, H - 92), 56.0]; rects["injector"] = [Vector2(m + 112 + 92 + 72, H - 216), 42.0]; rects["blower"] = [Vector2(m + 112 + 92 + 72, H - 324), 42.0]
	rects["pause"] = [Vector2(W - m - 30, 46), 32.0]; rects["phone"] = [Vector2(W - m - 108, 46), 32.0]; rects["view"] = [Vector2(W - m - 186, 46), 32.0]
	if game.action != "": rects["action"] = [Vector2(W * .5, H - 218), 0.0]
func vit_rect() -> Rect2: return Rect2(size.x - 46 - 262, 200 if game.st.d.job != null and game.st.d.job.g == "people" else (154 if game.st.d.job != null else 130), 262, 42)
func tin_rect() -> Rect2: var r := vit_rect(); return Rect2(r.position.x, r.end.y + 6, 262, 42)
func hungry() -> bool: return game.needs.val("food") < .30 and game.needs.kinds(game.st.d.grub, false).size() > 0
func _hit(p: Vector2) -> String:
	if vit_rect().has_point(p) or (hungry() and tin_rect().has_point(p)): return "tin"
	if show_ctl: for k in lever: if lever[k].grow_individual(14, 26, 8, 30).has_point(p): return k
	if game.action != "" and Rect2(size.x * .5 - 170, size.y - 252, 340, 68).has_point(p): return "action"
	for k in rects:
		if k == "action" or (not show_ctl and not k in ["pause", "phone", "view"]): continue
		if rects[k][0].distance_to(p) < rects[k][1] + 14.0: return k
	return ""
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or game.modal: return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			var id := _hit(p); touch[e.index] = {id = id, start = p, t = Time.get_ticks_msec()}
			if id != "" and not lever.has(id): _down(id)
			elif lever.has(id): _set_lever(id, p)
			if id != "": get_viewport().set_input_as_handled()
		elif touch.has(e.index):
			var id: String = touch[e.index].id; if id == "" and Time.get_ticks_msec() - int(touch[e.index].t) < 280 and p.distance_to(touch[e.index].start) < 22.0 and game.view == 0: _tap(e.position)
			touch.erase(e.index); held.erase(id); if id == "whistle": tr.whistle = false
	elif e is InputEventScreenDrag and touch.has(e.index):
		var q: Dictionary = touch[e.index]; var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if lever.has(q.id): _set_lever(q.id, p)
		elif q.id == "":
			var free := []; for k in touch: if touch[k].id == "": free.append(k)
			if free.size() >= 2: pinch += e.relative.y * .5
			else: look += e.relative
func _set_lever(id: String, p: Vector2) -> void:
	var r: Rect2 = lever[id]; var v := clampf(1.0 - (p.y - r.position.y - 30.0) / (r.size.y - 60.0), 0.0, 1.0); var st = tr.steam
	match id:
		"regulator": st.regulator = 0.0 if v < .04 else v
		"brake": st.brake = 0.0 if v < .05 else v
		"reverser":
			var x := v * 2.0 - 1.0; st.reverser = 0.0 if absf(x) < .09 else signf(x) * lerpf(.12, .80, (absf(x) - .09) / .91)
# tap the real thing in the cab: wheels turn, dials and levers tell you what they show
const THINGS := {"ndl_press": 60.0, "ndl_chest": 45.0, "ndl_brk": 45.0, "wfill": 45.0, "valve0": 34.0, "valve1": 34.0, "valve2": 34.0, "valve3": 34.0, "regulator": 60.0, "reverser": 60.0, "brake": 55.0, "door": 80.0}
func _tap(at: Vector2) -> void:
	var cam := get_viewport().get_camera_3d(); var best := ""; var bd := 1.0; var k := get_viewport_rect().size.y / 720.0; var pt := at
	for n in THINGS:
		var w: Vector3 = tr.L[n].global_position; if n == "wfill": w += Vector3(0, .17, 0)
		if cam.is_position_behind(w): continue
		var d: float = cam.unproject_position(w).distance_to(pt) / (THINGS[n] * k); if d < bd: bd = d; best = n
	var s = tr.steam
	match best:
		"valve0": _down("injector"); held.erase("injector"); say("Injector %s. It pushes water into the boiler" % ("open" if s.injector else "shut"))
		"valve1": _down("blower"); held.erase("blower"); say("Blower %s. It draws the fire when you're standing" % ("open" if s.blower else "shut"))
		"valve2": _down("sand"); held.erase("sand"); say("Sand %s. Grip for wet rails and hills" % ("on" if s.sand else "off"))
		"valve3": say("Drain cocks. They open by themselves when you start off")
		"ndl_press": say("Boiler pressure: %d psi. The safety valve lifts at %d" % [int(s.psi), int(s.max_psi)])
		"ndl_chest": say("Steam chest: %d psi. What actually reaches the cylinders" % int(s.chest))
		"ndl_brk": say("Brake: %d psi. The higher it is, the harder she brakes" % int(s.brake_cyl * 66.0))
		"wfill": say("Water glass: %d%%. Never let it run empty" % int(s.water * 100))
		"regulator": say("Regulator, your throttle: %d%% open" % int(s.regulator * 100))
		"reverser": say("Reverser: %d%% %s. Far for power, near the middle to save steam" % [int(absf(s.reverser) * 100), "forward" if s.reverser >= 0 else "back"])
		"brake": say("Brake handle: %d%% on" % int(s.brake * 100))
		"door": pressed.emit("shovel")
func _down(id: String) -> void:
	held[id] = true; Input.vibrate_handheld(12)
	match id:
		"whistle": tr.whistle = true
		"bell": tr.bell_on = not tr.bell_on
		"sand": tr.steam.sand = not tr.steam.sand
		"injector": tr.steam.injector = not tr.steam.injector
		"blower": tr.steam.blower = not tr.steam.blower
		_: pressed.emit(id)
var cost := 0
var odd := false
func _process(dt: float) -> void:
	glow += dt; toast_t = maxf(0, toast_t - dt); odd = not odd
	if odd or not touch.is_empty(): queue_redraw()        # every second frame is plenty, unless a finger is on it
func say(t: String, s := 3.0) -> void: toast = t; toast_t = s
func txt(p: Vector2, s: String, fs: int, c: Color, al := 0, f: Font = null) -> void:
	var ff := f if f else F7; var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(ff, p - Vector2(w * [0.0, .5, 1.0][al], 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
func panel(r: Rect2, c := D.PANEL, rad := 14) -> void:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.border_color = D.LINE; s.set_border_width_all(1); s.anti_aliasing_size = .8; draw_style_box(s, r)
func _hl(id: String) -> bool: return hint_ids.has(id)
func _lever(id: String, label: String, top: String, bot: String, v: float, col: Color) -> void:
	var r: Rect2 = lever[id]; panel(r); var x := r.position.x + r.size.x * .5; var y0 := r.position.y + 30; var y1 := r.end.y - 30
	if _hl(id) or (id == "brake" and nudge_b): var s := StyleBoxFlat.new(); s.draw_center = false; s.border_color = Color(D.BRASS, .55 + .45 * sin(glow * 6)); s.set_border_width_all(4); s.set_corner_radius_all(17); draw_style_box(s, r.grow(5))
	draw_line(Vector2(x, y0), Vector2(x, y1), Color(1, 1, 1, .13), 8, true)
	var y := lerpf(y1, y0, v)
	if id == "reverser": var ym := (y0 + y1) * .5; draw_line(Vector2(x, ym), Vector2(x, y), col, 8, true); draw_line(Vector2(x - 20, ym), Vector2(x + 20, ym), D.DIM, 2)
	else: draw_line(Vector2(x, y1), Vector2(x, y), col, 8, true)
	for k in 5: var yy := lerpf(y1, y0, k / 4.0); draw_line(Vector2(r.position.x + 9, yy), Vector2(r.position.x + 19, yy), Color(1, 1, 1, .25), 2)
	var h := StyleBoxFlat.new(); h.bg_color = Color(.80, .76, .68); h.set_corner_radius_all(9); h.border_color = Color(.25, .2, .15); h.border_width_bottom = 5; draw_style_box(h, Rect2(x - 34, y - 19, 68, 38)); draw_line(Vector2(x - 20, y - 2), Vector2(x + 20, y - 2), Color(.3, .25, .2, .6), 3)
	txt(Vector2(x, r.position.y - 12), label, 22, D.CREAM, 1); if v < .93: txt(Vector2(x, r.position.y + 20), top, 15, D.DIM, 1, F5)
	if v > .07: txt(Vector2(x, r.end.y - 8), bot, 15, D.DIM, 1, F5)
func _btn(id: String, ic: String, label: String, on := false, col := D.CREAM) -> void:
	var p: Vector2 = rects[id][0]; var r: float = rects[id][1]; var dn: bool = held.has(id)
	draw_circle(p, r, Color(D.BRASS, .95) if on else (Color(.3, .26, .2, .95) if dn else D.PANEL), true, -1, true); draw_arc(p, r, 0, TAU, 40, D.LINE if not _hl(id) else Color(D.BRASS, .55 + .45 * sin(glow * 6)), 2.0 if not _hl(id) else 6.0, true)
	if nudge.has(id) and not _hl(id): draw_arc(p, r + 5, -PI / 2, -PI / 2 + TAU, 40, Color(D.EMBER, .45 + .45 * sin(glow * 5)), 5.0, true)
	D.icon(self, ic, p, r * .5, D.INK if on else col); if label != "": txt(p + Vector2(0, r + 19), label, 17, D.CREAM, 1, F5)
func _trend(c: Vector2, rate: float, dead: float) -> void:      # rising or falling, bigger when it moves faster
	if absf(rate) < dead: return
	var u := -1.0 if rate > 0 else 1.0; var k := clampf(absf(rate) / dead / 4.0, .55, 1.0); var p := c + Vector2(34, 2); var col := D.GREEN if rate > 0 else D.EMBER
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, 11 * u) * k, p + Vector2(-9, -6 * u) * k, p + Vector2(9, -6 * u) * k]), col)
func _gauge(c: Vector2, r: float, v: float, col: Color, ic: String, big: String, sub: String, lo := 0.0, hi := 1.0) -> void:
	draw_circle(c, r + 7, D.PANEL, true, -1, true); draw_arc(c, r - 5, deg_to_rad(135), deg_to_rad(405), 48, Color(1, 1, 1, .12), 8, true)
	if hi > lo: draw_arc(c, r - 5, deg_to_rad(135 + 270 * lo), deg_to_rad(135 + 270 * hi), 32, Color(D.GREEN, .35), 8, true)
	draw_arc(c, r - 5, deg_to_rad(135), deg_to_rad(135 + 270 * clampf(v, .003, 1)), 48, col, 8, true); txt(c + Vector2(0, 9), big, int(r * .62), D.CREAM, 1); D.icon(self, ic, c + Vector2(0, -r * .5), r * .16, col); txt(c + Vector2(0, r - 1), sub, 15, D.DIM, 1, F5)
func _draw() -> void: var c0 := Time.get_ticks_usec(); _paint(); cost += Time.get_ticks_usec() - c0
func _paint() -> void:
	if tr == null or tr.nodes.is_empty(): return
	layout(); var W := size.x; var H := size.y; var st = tr.steam; var v: float = tr.con.speed(); var kmh := absf(v) * 3.6; var s: float = tr.s_front()
	# top strip: where next, limit, grade, money
	var nx: Dictionary = game.next_station(); var gr: float = world.track.grade_at(s) * tr.dir() * 100.0
	panel(Rect2(46, 18, 470, 62)); txt(Vector2(64, 45), nx.name, 25, D.CREAM); txt(Vector2(64, 69), "%s to the platform" % ("%.1f km" % (nx.dist / 1000.0) if nx.dist > 950 else "%d m" % (int(maxf(nx.dist, 0) / 10) * 10)) if nx.dist > 45 else "At the platform", 18, D.DIM, 0, F5)
	var gx := 330.0; txt(Vector2(gx, 45), "%.1f%%" % absf(gr), 25, D.EMBER if gr > 1.4 else D.CREAM); txt(Vector2(gx, 69), "climbing" if gr > .15 else ("downhill" if gr < -.15 else "level"), 18, D.DIM, 0, F5)
	var lim := cur_limit; var lp := Vector2(462, 49); draw_circle(lp, 25, D.CREAM, true, -1, true); draw_arc(lp, 22, 0, TAU, 32, D.RED, 5, true); txt(lp + Vector2(0, 9), str(lim), 24, D.INK, 1)
	if next_limit > 0: # the next, lower limit
		var np := Vector2(462, 108); panel(Rect2(np.x - 122, np.y - 22, 146, 44)); draw_circle(np, 17, D.CREAM, true, -1, true); draw_arc(np, 15, 0, TAU, 28, D.RED, 3.5, true); txt(np + Vector2(0, 6), str(next_limit), 16, D.INK, 1); txt(np + Vector2(-26, 6), "in %d m" % int(next_dist), 17, D.CREAM, 2)
	if sig_d > 0.0: # a semaphore at stop ahead
		var sp := Vector2(66, 108); panel(Rect2(46, 86, 226, 44), Color(.24, .06, .04, .93)); draw_rect(Rect2(sp.x, sp.y - 15, 4, 30), D.CREAM); draw_rect(Rect2(sp.x - 2, sp.y - 14, 24, 8), D.RED); txt(Vector2(sp.x + 34, sp.y + 7), "Stop signal  %d m" % int(sig_d), 20, D.CREAM)
	if game.st.d.job != null and game.st.d.job.g == "people":
		var cp := Rect2(W - 46 - 262, 154, 262, 40); panel(cp); var cf: float = game.comfort; txt(Vector2(cp.position.x + 14, cp.position.y + 27), "Comfort %d%%" % int(cf), 20, D.GREEN if cf > 85 else (D.BRASS if cf > 62 else D.RED)); txt(Vector2(cp.end.x - 14, cp.position.y + 27), "%d aboard" % int(game.st.d.job.pax.n), 19, D.DIM, 2, F5)
	D.vitals(self, vit_rect(), game.needs, 15.0, glow)
	if hungry(): var tn := tin_rect(); panel(tn, Color(.20, .175, .15, .95), 12); D.icon(self, "tin", tn.position + Vector2(28, 21), 11, D.BRASS); txt(tn.get_center() + Vector2(16, 7), "Open the lunch tin", 19, D.CREAM, 1)
	# route strip
	var rs := Rect2(536, 18, W - 536 - 306, 62); panel(rs); var a := rs.position.x + 40; var b := rs.end.x - 40; var ry := rs.position.y + 40; var lo := s; var hi := s; var j = game.st.d.job      # only the part of the line this trip is about
	var L: Array = world.info.stations; if j != null: var q: Dictionary = game.station(j.to); lo = minf(lo, q.s); hi = maxf(hi, q.s); q = game.station(j.from); lo = minf(lo, q.s); hi = maxf(hi, q.s)
	var pad := maxf(900.0, (hi - lo) * .08); lo -= pad; hi += pad; draw_line(Vector2(rs.position.x + 12, ry), Vector2(rs.end.x - 12, ry), Color(1, 1, 1, .25), 4, true); var lx := -1e9
	for q in L:
		if q.s < lo or q.s > hi: continue
		var x := remap(q.s, lo, hi, a, b); var tgt: bool = j != null and j.to == q.id; draw_circle(Vector2(x, ry), 7, D.EMBER if tgt else D.CREAM, true, -1, true); var w := F5.get_string_size(q.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x * .5
		if x - w > lx + 8.0 or tgt: txt(Vector2(clampf(x, rs.position.x + w + 8, rs.end.x - w - 8), ry - 14), q.name, 17, D.CREAM if tgt else D.DIM, 1, F5); lx = x + w
	if world.route == "main":
		for q in game.traffic.ag:
			var qs: float = q.s if q.mode in ["run", "back", "broken"] else game.traffic.S(q.at).s; if qs > lo and qs < hi: draw_circle(Vector2(remap(qs, lo, hi, a, b), ry + (0 if q.mode == "run" else 11)), 5, D.GREEN if q.own else D.RED, true, -1, true)
	var tx := remap(s, lo, hi, a, b); var dd := float(tr.dir()); draw_colored_polygon(PackedVector2Array([Vector2(tx + 13 * dd, ry), Vector2(tx - 9 * dd, ry - 10), Vector2(tx - 9 * dd, ry + 10)]), D.BRASS)
	_btn("pause", "pause", ""); _btn("phone", "phone", "", false, D.CREAM if not game.trouble else D.RED); _btn("view", "cam", "")
	panel(Rect2(W - 46 - 262, 86, 262, 62 if game.st.d.job != null else 38)); var hh := int(world.hour); txt(Vector2(W - 60, 113), "%02d:%02d   Day %d   $%d" % [hh, int((world.hour - hh) * 60), int(game.st.d.day), int(game.st.d.cash)], 22, D.CREAM, 2)
	if game.st.d.job != null:
		var left: float = game.st.d.job.get("left", 0.0); txt(Vector2(W - 60, 138), "Bonus until %d min" % int(left) if left > 0 else "Bonus missed", 19, D.DIM if left > 6 else D.EMBER, 2, F5)
	if toast_t > 0.0: var ww := F7.get_string_size(toast, 0, -1, 26).x; panel(Rect2(W * .5 - ww * .5 - 24, 98, ww + 48, 50), Color(.09, .08, .07, .92)); txt(Vector2(W * .5, 132), toast, 26, D.CREAM, 1)
	if not show_ctl: return
	_lever("regulator", "Throttle", "open", "shut", st.regulator, D.BRASS); var rv := 0.0; if absf(st.reverser) > .05: rv = signf(st.reverser) * (.09 + .91 * (absf(st.reverser) - .12) / .68)
	_lever("reverser", "Reverser", "forward", "back", rv * .5 + .5, D.BRASS); _lever("brake", "Brake", "on", "off", st.brake, D.RED)
	var ra := absf(st.reverser); var rr: Rect2 = lever.reverser; txt(Vector2(rr.get_center().x, rr.end.y + 24), "neutral" if ra < .08 else ("saves steam" if ra < .45 else ("balanced" if ra < .62 else "strong pull")), 17, D.BRASS if ra >= .08 else D.DIM, 1, F5)
	_btn("whistle", "whistle", "Whistle"); _btn("bell", "bell", "Bell", tr.bell_on); _btn("sand", "sand", "Sand %d%%" % int(st.sand_left * 100), st.sand); _btn("shovel", "shovel", "Coal"); _btn("injector", "drop", "Injector: water", st.injector); _btn("blower", "blower", "Blower: air", st.blower)
	# main instruments
	var c := Vector2(W * .5, H - 74); var R := 62.0; var hot: float = clampf((st.fire + st.fresh) / 420.0, 0, 1)
	_gauge(c + Vector2(-236, 10), 54, st.psi / 200.0, D.RED if st.psi < 70 else D.CREAM, "whistle", str(int(st.psi)), "steam psi", .5, st.max_psi / 200.0); _trend(c + Vector2(-236, 10), st.psi_rate, 6.0)
	_gauge(c + Vector2(-110, 10), 54, st.water, D.RED if st.water < .25 else D.BLUE, "drop", str(int(st.water * 100)), "boiler water %", .45, .8); _trend(c + Vector2(-110, 10), st.water_rate, .006)
	_gauge(c + Vector2(110, 10), 54, hot, D.RED if hot < .25 or st.choked() else D.EMBER, "fire", ("%d" % int(st.heat * 100)), "too much coal" if st.choked() else "fire heat", .42, .78)
	_gauge(c + Vector2(236, 10), 54, kmh / 80.0, D.RED if kmh > lim + 3 else D.CREAM, "up" if v >= -.05 else "down", str(int(kmh)), "km/h", 0, minf(1, lim / 80.0))
	var y2 := H - 8; txt(Vector2(W * .5, H - 14), "", 10, D.DIM, 1); panel(Rect2(W * .5 - 45, H - 138, 90, 128), D.PANEL, 12)
	for q in [[-22.0, st.tender_water / st.water_cap, D.BLUE, "Tank"], [22.0, st.tender_coal / st.coal_cap, Color(.70, .63, .55), "Coal"]]:
		var low: bool = q[1] < .2; _tank(Rect2(W * .5 + q[0] - 8, H - 112, 16, 74), q[1], D.RED if low else q[2]); txt(Vector2(W * .5 + q[0], H - 119), "%d%%" % int(q[1] * 100), 15, D.RED if low else D.CREAM, 1); txt(Vector2(W * .5 + q[0], H - 19), q[3], 15, D.DIM, 1, F5)
	if game.action != "": var ar := Rect2(W * .5 - 170, H - 252, 340, 68); var pb := StyleBoxFlat.new(); pb.bg_color = D.BRASS if not held.has("action") else D.CREAM; pb.set_corner_radius_all(16); draw_style_box(pb, ar); txt(ar.get_center() + Vector2(0, 10), game.action, 29, D.INK, 1)
func _tank(r: Rect2, v: float, c: Color) -> void: draw_rect(r, Color(1, 1, 1, .13)); draw_rect(Rect2(r.position.x, r.end.y - r.size.y * clampf(v, 0, 1), r.size.x, r.size.y * clampf(v, 0, 1)), c)
