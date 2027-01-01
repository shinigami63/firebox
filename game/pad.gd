extends Control
# Touch controls while on foot: left thumb walks, right thumb looks.
const D = preload("res://game/draw.gd")
var foot
var look := Vector2.ZERO
var stick_id := -1
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var looks := {}
var F5: Font = load("res://fonts/b5.woff2")
var F7: Font = load("res://fonts/b7.woff2")
func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func act_rect() -> Rect2: return Rect2(size.x * .5 - 190, size.y - 150, 380, 74)
func btns() -> Dictionary: var W := size.x; return {"pause": Vector2(W - 76, 46), "phone": Vector2(W - 154, 46), "list": Vector2(W - 232, 46), "view": Vector2(W - 310, 46)}.merged({"stake": Vector2(W - 388, 46)} if foot.game.pages.bag("stakes") > 0 and not foot.indoors() else {})
func jump_at() -> Vector2: return Vector2(size.x - 128, size.y - 118)
func vit_rect() -> Rect2: return Rect2(size.x - 46 - 262, 136, 262, 54)
func board_rect() -> Rect2: return Rect2(size.x - 46 - 262, 198, 262, 54)
func tin_rect() -> Rect2: return Rect2(size.x - 46 - 262, 258 if foot.game.st.d.job != null else 198, 262, 50)
func hungry() -> bool: return foot.game.needs.val("food") < .30 and foot.game.needs.kinds(foot.game.st.d.grub, false).size() > 0
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or foot == null or foot.game.modal or foot.with != "": return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			if foot.act != "" and act_rect().has_point(p): foot.do_act(); get_viewport().set_input_as_handled(); return
			if foot.game.st.d.job != null and board_rect().has_point(p): foot.board(); get_viewport().set_input_as_handled(); return
			if vit_rect().has_point(p): foot.game.pages.notebook(); get_viewport().set_input_as_handled(); return
			if hungry() and tin_rect().has_point(p): foot.game.home.tin(); get_viewport().set_input_as_handled(); return
			for k in btns():
				if btns()[k].distance_to(p) < 42:
					match k:
						"pause": foot.game.ui.pause()
						"phone": foot.game.pages.notebook()
						"list": foot.game.pages.map()
						"stake": foot.plant()
						"view": foot.next_view()
					get_viewport().set_input_as_handled(); return
			if not foot.riding and jump_at().distance_to(p) < 62: foot.jump(); get_viewport().set_input_as_handled(); return
			if p.x < size.x * .45 and stick_id < 0: stick_id = e.index; origin = p; knob = Vector2.ZERO
			else: looks[e.index] = true
		else:
			if e.index == stick_id: stick_id = -1; knob = Vector2.ZERO; foot.stick = Vector2.ZERO
			looks.erase(e.index)
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == stick_id:
			knob = p - origin
			if knob.length() > 92.0: origin += knob.normalized() * (knob.length() - 92.0); knob = p - origin
			var v := knob / 88.0; foot.stick = v.limit_length(1.0) if v.length() > .12 else Vector2.ZERO
		elif looks.has(e.index): look += e.relative
func _process(_d: float) -> void: queue_redraw()
func txt(p: Vector2, s: String, fs: int, c: Color, al := 0, f: Font = null) -> void: var ff := f if f else F7; var w := ff.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(ff, p - Vector2(w * [0.0, .5, 1.0][al], 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
func panel(r: Rect2, c := D.PANEL, rad := 14) -> void: var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(rad); s.border_color = D.LINE; s.set_border_width_all(1); draw_style_box(s, r)
func _draw() -> void:
	if foot == null or foot.with != "" or (foot.game.modal and foot.game.ui.kind == "office"): return
	var g = foot.game; var W := size.x; var H := size.y; var d: Dictionary = g.st.d
	panel(Rect2(46, 18, 470, 62)); txt(Vector2(64, 45), (foot.at().name if foot.here() in ["", foot.game.st.d.at] and foot.pos.length() < 900.0 else (foot.game.st.life.nm(foot.here()) if foot.here() != "" else "Open country")), 25, D.CREAM); var goal: String = foot.game.goal(); txt(Vector2(64, 69), goal, 18, D.BRASS if d.job != null else D.DIM, 0, F5)
	panel(Rect2(W - 46 - 262, 86, 262, 44)); var hh := int(g.world.hour); txt(Vector2(W - 60, 115), "%02d:%02d   Day %d   $%d" % [hh, int((g.world.hour - hh) * 60), int(d.day), int(d.cash)], 22, D.CREAM, 2)
	D.vitals(self, vit_rect(), g.needs, 19.0, Time.get_ticks_msec() * .001)
	if hungry(): var tr := tin_rect(); panel(tr, Color(.20, .175, .15, .95), 12); D.icon(self, "tin", tr.position + Vector2(30, 25), 13, D.BRASS); txt(tr.get_center() + Vector2(18, 8), "Open the lunch tin", 21, D.CREAM, 1)
	if d.job != null: var br := board_rect(); panel(br, D.BRASS, 12); txt(br.get_center() + Vector2(0, 8), "Go straight to the cab", 22, D.INK, 1)
	for k in btns(): var c: Vector2 = btns()[k]; draw_circle(c, 32, D.PANEL, true, -1, true); draw_arc(c, 32, 0, TAU, 36, D.LINE, 2, true); D.icon(self, {"pause": "pause", "phone": "book", "list": "map", "stake": "stake", "view": "eye"}[k], c, 16, D.CREAM)
	# thumb stick
	var o := origin if stick_id >= 0 else Vector2(170, H - 170); var a := .5 if stick_id >= 0 else .22
	draw_circle(o, 92, Color(0, 0, 0, a * .45), true, -1, true); draw_arc(o, 92, 0, TAU, 56, Color(D.CREAM, a), 3, true); draw_circle(o + knob.limit_length(92), 36, Color(D.CREAM, a + .15), true, -1, true)
	if stick_id < 0: txt(o + Vector2(0, 122), "walk", 17, D.DIM, 1, F5)
	if not foot.riding: var j := jump_at(); draw_circle(j, 46, Color(0, 0, 0, .22), true, -1, true); draw_arc(j, 46, 0, TAU, 44, Color(D.CREAM, .34), 2.5, true); for k in 2: draw_polyline([j + Vector2(-13, 5 - k * 13), j + Vector2(0, -8 - k * 13), j + Vector2(13, 5 - k * 13)], Color(D.CREAM, .75), 3.5, true)
	if not foot.riding: txt(jump_at() + Vector2(0, 27), "jump", 16, Color(D.CREAM, .7), 1, F5)
	if foot.act != "": var r := act_rect(); panel(r, D.BRASS, 16); txt(r.get_center() + Vector2(0, 10), foot.act, 28, D.INK, 1)
	var hw: float = g.home.way(); if hw > 9.0 and hw < 420.0 and not foot.indoors() and g.home.calls(): _home(hw)
	# names over people nearby, and an arrow to where you should go next
	var cam := get_viewport().get_camera_3d(); var sc := get_viewport_rect().size / Vector2(cam.get_viewport().get_visible_rect().size)
	for k in foot.folk:
		var f = foot.folk[k]; if foot.label(k) == "" or not f.visible or not foot.same_room(k): continue
		var p: Vector3 = f.global_position + Vector3(0, f.h + .22, 0); var ds: float = foot.wp().distance_to(Vector3(p.x, foot.wp().y, p.z)); if ds > 9.0 or cam.is_position_behind(p): continue
		var s: Vector2 = cam.unproject_position(p) * sc; var al := clampf((9.0 - ds) / 3.0, 0, 1); txt(s, foot.label(k), 22, Color(D.CREAM, al), 1); txt(s + Vector2(0, 20), foot.PEOPLE[k].role, 17, Color(D.BRASS, al), 1, F5)
	var tg: Vector3 = foot.base * (Vector3(foot.cab_point().x, 2.6, 1.6) if d.job != null else (Vector3(-7.6, 3.6, 8.3) if foot.pos.y < 8.4 else Vector3(-6, 2.8, 13.6)))
	if foot.pos.length() < 140.0 and not foot.indoors() and not foot.riding and not cam.is_position_behind(tg) and foot.wp().distance_to(Vector3(tg.x, foot.wp().y, tg.z)) > 3.0:
		var s: Vector2 = cam.unproject_position(tg) * sc + Vector2(0, sin(Time.get_ticks_msec() * .004) * 5.0 - 18.0); if s.x < -40.0 or s.y < -40.0 or s.x > W + 40.0 or s.y > H + 40.0: return
		draw_colored_polygon(PackedVector2Array([s + Vector2(0, 12), s + Vector2(-13, -9), s + Vector2(13, -9)]), D.EMBER); txt(s + Vector2(0, -18), "%d m" % int(foot.wp().distance_to(Vector3(tg.x, foot.wp().y, tg.z))), 17, D.CREAM, 1, F5)
func _home(far: float) -> void:          # a small house over your own roof, as long as you have a reason to go there
	var k: Dictionary = foot.game.home.bld(); var cam := get_viewport().get_camera_3d(); if k.is_empty() or cam == null: return
	var w: Vector3 = k.t * Vector3(0, 5.6, 1.0); if cam.is_position_behind(w): return
	var s: Vector2 = cam.unproject_position(w) * (get_viewport_rect().size / Vector2(cam.get_viewport().get_visible_rect().size)); if s.x < 30.0 or s.x > size.x - 30.0 or s.y < 96.0 or s.y > size.y - 160.0: return
	draw_circle(s, 21, D.PANEL, true, -1, true); draw_arc(s, 21, 0, TAU, 30, D.LINE, 2, true); D.icon(self, "home", s, 12, D.BRASS); var t := "Home, %d m" % int(far); var tw := F5.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x; panel(Rect2(s.x - tw * .5 - 9, s.y + 25, tw + 18, 27), D.PANEL, 9); txt(s + Vector2(0, 45), t, 18, D.CREAM, 1, F5)
