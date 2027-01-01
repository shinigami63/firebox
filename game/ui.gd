extends CanvasLayer
# Office, garage, bank, advisor, phone, pause and result screens.
const D = preload("res://game/draw.gd")
var game
var root: Control
var body: VBoxContainer
var th: Theme
var tab := "jobs"
var sub: Label
var face: TextureRect
var bubble: PanelContainer
var kind := ""
var face_of := ""
var solo := ""               # who we are talking to; empty shows the full office
var tst: Label
var shade: ColorRect
var F5: Font = load("res://fonts/b5.woff2")
var F7: Font = load("res://fonts/b7.woff2")
var FS: Font = load("res://fonts/slab.woff2")
class Icon extends Control:
	var n := ""; var c := Color.WHITE
	func _draw() -> void: preload("res://game/draw.gd").icon(self, n, size * .5, minf(size.x, size.y) * .46, c)
func box(c: Color, r := 12, bw := 0, bc := Color.TRANSPARENT, pad := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(bw); s.border_color = bc; s.set_content_margin_all(pad); return s
func _ready() -> void:
	layer = 5; th = Theme.new(); th.default_font = F5; th.default_font_size = 23
	th.set_stylebox("normal", "Button", box(Color(.20, .175, .15), 12, 1, D.LINE, 14)); th.set_stylebox("hover", "Button", box(Color(.23, .2, .17), 12, 1, D.LINE, 14)); th.set_stylebox("pressed", "Button", box(D.BRASS, 12, 0, D.LINE, 14)); th.set_stylebox("disabled", "Button", box(Color(.13, .118, .105), 12, 1, Color(1, 1, 1, .06), 14)); th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", D.CREAM); th.set_color("font_pressed_color", "Button", D.INK); th.set_color("font_disabled_color", "Button", Color(D.CREAM, .38)); th.set_font("font", "Button", F7); th.set_color("font_color", "Label", D.CREAM); th.set_stylebox("panel", "PanelContainer", box(Color(.125, .112, .10, .97), 16, 1, D.LINE, 18))
	root = Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.theme = th; root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	# advisor caption, shown over everything
	bubble = PanelContainer.new(); bubble.theme = th; bubble.mouse_filter = Control.MOUSE_FILTER_STOP; bubble.add_theme_stylebox_override("panel", box(Color(.085, .075, .065, .95), 16, 1, D.LINE, 12)); add_child(bubble); bubble.visible = false
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); bubble.add_child(h)
	face = TextureRect.new(); var at := AtlasTexture.new(); at.atlas = load("res://ui/advisor.jpg"); at.region = Rect2(270, 60, 400, 400); face.texture = at; face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; face.custom_minimum_size = Vector2(84, 84); face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; h.add_child(face)
	sub = Label.new(); sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sub.custom_minimum_size = Vector2(560, 0); sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; sub.add_theme_font_size_override("font_size", 22); h.add_child(sub); bubble.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: game.hush())
var read_till := 0             # words stay up long enough to be read, even when they were said quickly
func caption(t: String, now := false) -> void:
	if t == "":
		var left := read_till - Time.get_ticks_msec(); if left > 60 and not now and bubble.visible:
			var was := sub.text; await get_tree().create_timer(left / 1000.0).timeout; if sub.text != was or game.saying != "": return
		bubble.visible = false; sub.text = ""; return
	if t != sub.text: read_till = Time.get_ticks_msec() + 1400 + t.length() * 48
	var pre: String = game.saying.get_slice("_", 0) if game else ""; var at := AtlasTexture.new(); at.atlas = load("res://ui/p_%s.jpg" % face_of) if pre.begins_with("~") and ResourceLoader.exists("res://ui/p_%s.jpg" % face_of) else load("res://ui/%s.jpg" % {"c": "p_clerk", "m": "p_master", "b": "p_banker", "k": "p_mech"}.get(pre, "advisor")); at.region = Rect2(0, 0, at.atlas.get_width(), at.atlas.get_height()) if pre in ["c", "m", "b", "k"] or pre.begins_with("~") else Rect2(270, 60, 400, 400); face.texture = at
	bubble.visible = t != ""; sub.text = t; bubble.reset_size(); await get_tree().process_frame; bubble.reset_size(); var W := root.size.x; var off := kind in ["office", "map"]; var side := kind in ["crash", "result"]; sub.custom_minimum_size.x = W * .36 - 190 if off else (240.0 if side else 560.0); bubble.reset_size(); await get_tree().process_frame; bubble.reset_size(); bubble.position = Vector2(40 if off else 22, root.size.y - bubble.size.y - 16) if off or side else Vector2((W - bubble.size.x) * .5, 92 if kind == "" else root.size.y - bubble.size.y - 14)
func lab(t: String, fs := 23, c := D.CREAM, f: Font = null) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", fs); l.add_theme_color_override("font_color", c); if f: l.add_theme_font_override("font", f)
	return l
func wrapl(l: Label) -> Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return l
func btn(t: String, cb: Callable, primary := false, on := true) -> Button:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(0, 58); b.disabled = not on; if primary and on: b.add_theme_stylebox_override("normal", box(D.BRASS, 12)); b.add_theme_stylebox_override("hover", box(D.BRASS.lightened(.08), 12)); b.add_theme_color_override("font_color", D.INK); b.add_theme_color_override("font_hover_color", D.INK)
	b.pressed.connect(func(): game.sound.ui("clack0", -14.0); Input.vibrate_handheld(10); cb.call()); return b
func ic(n: String, s: float, c := D.CREAM) -> Control: var i := Icon.new(); i.n = n; i.c = c; i.custom_minimum_size = Vector2(s, s); i.mouse_filter = Control.MOUSE_FILTER_IGNORE; return i
func close() -> void:
	kind = ""; game.modal = false
	for c in root.get_children(): c.queue_free()
func _open(k: String, dim := .0) -> void:
	close(); kind = k; game.modal = true; if bubble and bubble.visible: caption.call_deferred(sub.text)
	if dim > 0: var c := ColorRect.new(); c.color = Color(.03, .025, .02, dim); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(c)
func money(v: float) -> String: 
	var s := str(int(absf(roundf(v)))); var o := ""; for i in s.length(): o += ("," if i > 0 and (s.length() - i) % 3 == 0 else "") + s[i]
	return ("-$" if v < 0 else "$") + o
func hb(sep := 12) -> HBoxContainer: var h := HBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h
func vb(sep := 10) -> VBoxContainer: var h := VBoxContainer.new(); h.add_theme_constant_override("separation", sep); return h
func row() -> PanelContainer: var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(Color(.17, .15, .13), 12, 1, D.LINE, 14)); p.mouse_filter = Control.MOUSE_FILTER_PASS; return p

# ---------- title
func title(has_save: bool) -> void:
	_open("title"); var gr := GradientTexture2D.new(); var g := Gradient.new(); g.set_color(0, Color(.04, .035, .03, .82)); g.set_color(1, Color(.04, .035, .03, 0)); gr.gradient = g; var bg := TextureRect.new(); bg.texture = gr; bg.stretch_mode = TextureRect.STRETCH_SCALE; bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; root.add_child(bg); bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); bg.anchor_right = .62; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := vb(12); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); v.position = Vector2(80, -210); v.custom_minimum_size = Vector2(420, 0); root.add_child(v)
	v.add_child(lab("Firebox", 118, D.CREAM, FS)); v.add_child(lab("Drive the engine. Run the railway.", 28, D.CREAM)); var sp := Control.new(); sp.custom_minimum_size = Vector2(0, 18); v.add_child(sp)
	if has_save: v.add_child(btn("Continue", func(): game.start(false), true))
	v.add_child(btn("New game", func(): begin(has_save), not has_save))
	var ver := lab(game.version_text(), 18, D.DIM); v.add_child(ver)
func begin(has_save: bool) -> void:
	var c := ColorRect.new(); c.color = Color(0, 0, 0, .66); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(980, 0); c.add_child(p); var v := vb(14); p.add_child(v); v.add_child(lab("How do you want to start?", 36, D.CREAM, FS))
	if has_save: v.add_child(lab("This replaces your current game.", 21, D.EMBER))
	var h := hb(14); v.add_child(h)
	for q in [["The driver's child", "Your father died owing money. He left you his name, a debt, and a dead engine in a shed. You drive for wages, get to know people, and bring her back.", "$18 in your pocket, $900 owed", true], ["The owner", "You've inherited one tired engine and a debt at the bank. Every dollar is yours, and so is every repair.", "$600, and $2,400 owed", false]]:
		var r := row(); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(r); var a := vb(10); r.add_child(a); a.add_child(lab(q[0], 30, D.CREAM, F7)); var w := wrapl(lab(q[1], 22, D.DIM)); w.custom_minimum_size = Vector2(400, 116); a.add_child(w); a.add_child(lab(q[2], 21, D.BRASS)); a.add_child(btn("Start here", func(): c.queue_free(); who(q[3]), true))
	v.add_child(btn("Back", func(): c.queue_free())); await get_tree().process_frame; p.position = (root.size - p.size) * .5
# who you are: a face, a name, and one thing you have always been good at
const FACES := [["hero", "m"], ["tom", "m"], ["matteo", "m"], ["samuel", "m"], ["stan", "m"], ["mech", "m"], ["rose", "f"], ["nora", "f"], ["grace", "f"], ["lin", "f"]]
const FN := {"m": ["Jack", "Daniel", "Will", "Sam", "Luke", "Henry", "Frank", "Leo"], "f": ["Kate", "Alice", "June", "Marian", "Ellen", "Vera", "Ruth", "Ida"]}
const LN := ["Harlan", "Reed", "Calloway", "Marsh", "Doyle", "Whitlock", "Bell", "Sorrel"]
const GIFTS := [["engines", "A feel for engines", "Your engine wears a quarter less."], ["people", "Easy to talk to", "People warm to you faster."], ["strong", "Strong as a horse", "You tire a third slower."], ["numbers", "Good with numbers", "Every job pays 6% more."]]
var you := {face = 0, f = "Jack", l = "Harlan", gift = "engines"}
func who(hired: bool) -> void:
	var c := ColorRect.new(); c.color = Color(.05, .045, .04, 1.0); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(c); var H := hb(40); H.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); H.offset_left = 90; H.offset_right = -90; H.offset_top = 40; H.offset_bottom = -40; c.add_child(H)
	var L := vb(12); L.size_flags_horizontal = Control.SIZE_EXPAND_FILL; H.add_child(L); L.add_child(lab("Who are you?", 46, D.CREAM, FS)); var g := GridContainer.new(); g.columns = 5; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); L.add_child(g); var names := []
	for i in FACES.size():
		var b := TextureButton.new(); b.texture_normal = load("res://ui/p_%s.jpg" % FACES[i][0]); b.ignore_texture_size = true; b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_COVERED; b.custom_minimum_size = Vector2(132, 132); b.modulate = Color.WHITE if you.face == i else Color(.45, .43, .40); g.add_child(b)
		b.pressed.connect(_face.bind(i, g, names))
	var nh := hb(12); L.add_child(nh)
	for k in 2:
		var e := LineEdit.new(); e.text = [you.f, you.l][k]; e.max_length = 14; e.custom_minimum_size = Vector2(250, 62); e.add_theme_font_override("font", F7); e.add_theme_font_size_override("font_size", 28); e.add_theme_color_override("font_color", D.CREAM); e.add_theme_stylebox_override("normal", box(Color(.12, .10, .085), 10, 2, D.LINE)); e.add_theme_stylebox_override("focus", box(Color(.14, .12, .10), 10, 2, D.BRASS)); nh.add_child(e); names.append(e)
		e.text_changed.connect(func(t: String): you[["f", "l"][k]] = t)
	var dice := btn("Another name", func(): you.f = FN[FACES[you.face][1]][randi() % 8]; you.l = LN[randi() % 8]; names[0].text = you.f; names[1].text = you.l); nh.add_child(dice)
	var R := vb(10); R.custom_minimum_size.x = 620; H.add_child(R); R.add_child(lab("What you are good at", 30, D.CREAM, F7)); var gb := []
	for q in GIFTS:
		var b := Button.new(); b.custom_minimum_size = Vector2(0, 92); R.add_child(b); gb.append(b); var v := vb(0); v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); v.offset_left = 20; v.offset_top = 12; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(v); v.add_child(lab(q[1], 27, D.CREAM, F7)); v.add_child(lab(q[2], 21, D.DIM)); for w in v.get_children(): w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.pressed.connect(func(): you.gift = q[0]; _mark(gb))
	_mark(gb); var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; R.add_child(sp); var go := hb(12); R.add_child(go); var bk := btn("Back", func(): c.queue_free()); go.add_child(bk)
	var st := btn("Begin", func(): c.queue_free(); game.start(true, hired), true); st.size_flags_horizontal = Control.SIZE_EXPAND_FILL; st.custom_minimum_size.y = 74; go.add_child(st)
func _face(i: int, g: Node, names: Array) -> void:
	if FACES[i][1] != FACES[you.face][1]: you.f = FN[FACES[i][1]][randi() % 8]; names[0].text = you.f
	you.face = i
	for k in g.get_child_count(): g.get_child(k).modulate = Color.WHITE if k == i else Color(.45, .43, .40)
func _mark(gb: Array) -> void:
	for i in gb.size(): var on: bool = GIFTS[i][0] == you.gift; for s in ["normal", "hover", "pressed"]: gb[i].add_theme_stylebox_override(s, box(Color(.24, .18, .11) if on else Color(.12, .10, .085), 12, 3 if on else 1, D.BRASS if on else D.LINE))
func confirm(t: String, m: String, yes: String, cb: Callable) -> void:
	var c := ColorRect.new(); c.color = Color(0, 0, 0, .6); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.add_child(c); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(520, 0); c.add_child(p); var v := vb(14); p.add_child(v); v.add_child(lab(t, 32, D.CREAM, F7)); v.add_child(wrapl(lab(m, 23, D.DIM))); var h := hb(); v.add_child(h)
	var a := btn("Cancel", func(): c.queue_free()); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); var b := btn(yes, func(): c.queue_free(); cb.call(), true); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(b); await get_tree().process_frame; p.position = (root.size - p.size) * .5

# ---------- office
func office(t := "") -> void:
	if t != "": tab = t
	_open("office"); var d: Dictionary = game.st.d; var P := PanelContainer.new(); P.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); P.offset_left = root.size.x * .36; P.offset_top = 14; P.offset_right = -46; P.offset_bottom = -14; root.add_child(P); var v := vb(12); P.add_child(v)
	var top := hb(18); v.add_child(top); var nv := vb(-4); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nv); nv.add_child(lab(game.station(d.at).name if solo == "" else game.foot.PEOPLE[solo].name, 36, D.CREAM, FS)); if solo != "": nv.add_child(lab(game.foot.PEOPLE[solo].role, 20, D.BRASS))
	var c := lab(money(d.cash), 34, D.GREEN if d.cash >= 0 else D.RED, F7); top.add_child(c); top.add_child(lab("Day %d, %s" % [int(d.day), game.st.SEASONS[game.st.season()]], 22, D.DIM))
	if game.foot.on: var lv := btn("Leave" if solo != "" else "Close", func(): game.foot.leave()); lv.custom_minimum_size = Vector2(108, 52); top.add_child(lv)
	var tabs := hb(8); if solo in ["", "clerk"]: v.add_child(tabs)
	for q in [["jobs", "Jobs"], ["trains", "Trains"]] if solo == "clerk" else [["jobs", "Jobs"], ["trains", "Trains"], ["contracts", "Contracts"], ["garage", "Garage"], ["bank", "Bank"], ["books", "Books"], ["advisor", "Advisor"]]:
		var b := btn(q[1], func(): office(q[0]), tab == q[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 52; b.add_theme_font_size_override("font_size", 21); tabs.add_child(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.scroll_deadzone = 12; v.add_child(sc); body = vb(10); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(body)
	call("_" + tab)
func _jobs() -> void:
	var d: Dictionary = game.st.d; var ce: int = game.st.can_couple(); if ce != int(d.couple) and int(d.couple) >= 0: d.couple = -1
	var lim: int = int(game.st.pull_limit() * (1.0 + game.st.second_pull(int(d.couple))))
	body.add_child(lab(("Your engine can haul about %d tonnes up the mountain." % lim) if d.own else ("You drive for wages. The company's engine hauls about %d tonnes uphill." % lim), 21, D.DIM))
	if d.own and game.tr.steam.condition < .5: body.add_child(lab("She needs work. Look in the garage before you take a heavy job.", 21, D.EMBER))
	if d.job != null: body.add_child(wrapl(lab("Your train for %s is made up and waiting at the platform." % d.job.toname, 23, D.CREAM))); body.add_child(btn("Go to the cab", func(): close(); game.board(), true)); return
	if ce >= 0:
		var cr := row(); body.add_child(cr); var ch := hb(14); cr.add_child(ch); var cl := wrapl(lab("%s is here. Couple her on to pull %d%% more. $48 for the crew and coal." % [d.fleet[ce].name, int(game.st.second_pull(ce) * 100)], 21, D.CREAM)); ch.add_child(cl); ch.add_child(btn("Coupled" if int(d.couple) == ce else "Couple", func(): d.couple = ce if int(d.couple) != ce else -1; game.sound.ui("clack0", -6.0); office(), int(d.couple) == ce))
	if game.st.coaches() > 0:
		var fr := row(); body.add_child(fr); var fv := vb(4); fr.add_child(fv); fv.add_child(lab("Your ticket prices", 23, D.CREAM, F7))
		for c in game.st.CLASS:
			if int(d.cars[c]) == 0: continue
			var C: Dictionary = game.st.CLASS[c]; var fh := hb(10); fv.add_child(fh); var fl := lab("%s   expect %d%% full" % [C.name, int(game.st.fill(c) * 100)], 20, D.DIM); fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; fh.add_child(fl)
			for st_ in [[-.1, "-"], [0, ""], [.1, "+"]]:
				if st_[1] == "": var pl := lab("$%.2f to Highcrag" % (C.fare * 11.0 * d.fares[c]) if d.at == "millbrook" else "$%.2f for 11 km" % (C.fare * 11.0 * d.fares[c]), 21, D.CREAM, F7); pl.custom_minimum_size.x = 190; pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; fh.add_child(pl)
				else: var fb := btn(st_[1], func(): d.fares[c] = clampf(float(d.fares[c]) + st_[0], .5, 1.8); game.st.make_people(game.world.reach(d.at)); office(), false, (st_[0] < 0 and d.fares[c] > .55) or (st_[0] > 0 and d.fares[c] < 1.75)); fb.custom_minimum_size = Vector2(56, 46); fh.add_child(fb)
	var mine: Dictionary = d.stock.get(d.at, {})
	if d.own and not mine.is_empty():
		body.add_child(lab("Your own goods, waiting here", 23, D.CREAM, F7))
		for g in mine:
			var r := row(); body.add_child(r); var v := vb(8); r.add_child(v); v.add_child(lab("%d t of %s" % [int(mine[g]), game.st.GOODS[g].name.to_lower()], 25, D.CREAM, F7)); var fl := HFlowContainer.new(); fl.add_theme_constant_override("h_separation", 8); fl.add_theme_constant_override("v_separation", 8); v.add_child(fl); var R: Array = game.world.reach(d.at); var h0: Dictionary = R.filter(func(q): return q.id == d.at)[0]
			if game.st.life._need(d.at, g) > .4: fl.add_child(btn("Sell here  $%.1f a ton" % game.pages.ton(g, d.at), func(): game.pages.trade(d.at, g, -400.0); office(), true))
			for q in R:
				if q.id == d.at or (game.st.life._need(q.id, g) < .4 and not game.pages.has_store(q.id)): continue
				fl.add_child(btn("%s  $%.1f a ton" % [q.name, game.pages.ton(g, q.id)], func(): game.ship_own(g, h0, q)))
	for j in d.jobs:
		var G: Dictionary = game.st.GOODS[j.g]; var tare: float = game.tare(G.car); var tn: float = j.cars * (j.t + tare); var hard: bool = j.up and tn > lim; var no: bool = j.g == "people" and game.st.coaches() < 1
		var r := row(); body.add_child(r); var h := hb(16); r.add_child(h); var a := vb(2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a)
		var l1 := hb(10); a.add_child(l1); l1.add_child(lab("%s to %s" % [G.name, j.toname], 27, D.CREAM, F7)); if j.get("contract", false): l1.add_child(lab("Contract", 19, D.BRASS, F7))
		var ar: int = game.st.arrow(j.g, j.to); l1.add_child(ic(["down", "flat", "up"][ar + 1], 22, [D.RED, D.DIM, D.GREEN][ar + 1]))
		if j.g == "people":
			var pt := []; for c in game.st.CLASS: if int(j.pax[c]) > 0: pt.append("%d %s" % [int(j.pax[c]), c])
			a.add_child(lab("Tickets sold: %s of %d seats%s" % [", ".join(pt), int(j.pax.seats), "   stops at " + game.station(j.stops[0]).name if j.stops.size() > 0 else ""], 20, D.CREAM))
		a.add_child(lab("%d %s   %d t   %.1f km %s   bonus %s inside %d min" % [j.cars, "wagon" if j.cars == 1 and j.g != "people" else ("coaches" if j.g == "people" else "wagons"), int(tn), j.km, "uphill" if j.up else "downhill", money(j.bonus), j.mins], 20, D.DIM))
		a.add_child(lab(("Too heavy for this engine right now. You will need the helper engine." if hard else game.st.why(j.g, j.to)), 19, D.EMBER if hard else Color(D.CREAM, .5)))
		if solo == "clerk" and not no and not j.get("contract", false): var hg := btn("Asked" if j.get("asked", false) else "Ask for more", func(): game.haggle(j), false, not j.get("asked", false)); hg.add_theme_font_size_override("font_size", 19); hg.custom_minimum_size = Vector2(118, 58); h.add_child(hg)
		var b := btn(money(j.pay), func(): game.accept(j), true, not no); b.custom_minimum_size = Vector2(130, 74); b.add_theme_font_size_override("font_size", 28); h.add_child(b)
	if game.foot.on: body.add_child(game.home.slim("A bunk in the crew room", "For the crews, at every station. Hard, but out of the rain. You wake at %s." % game.home.wake(game.home.night()), "$0.15", func(): game.home.bunk(), d.cash >= .15))
	var w := hb(10); body.add_child(w); w.add_child(btn("Wait for new jobs (6 hours)", func(): game.wait_jobs())); if d.own: w.add_child(btn("Fill coal and water  " + money(game.fill_cost()), func(): game.fill_up(), false, game.fill_cost() > 1))
func _trains() -> void:
	var d: Dictionary = game.st.d; if not d.own: body.add_child(wrapl(lab("You need your own company first. Then you can buy more engines and put other drivers on them.", 22, D.DIM))); return
	game.st.look_for_drivers(); const RT := ["millbrook", "pinegate", "highcrag"]
	if d.fleet.is_empty(): body.add_child(wrapl(lab("A second engine can pull together with yours on a heavy train, or run its own loads with a driver you hire.", 22, D.DIM)))
	for e in d.fleet:
		var r := row(); body.add_child(r); var v := vb(8); r.add_child(v); var h := hb(12); v.add_child(h); var c: Dictionary = game.st.crew(e.crew); var nm := lab(e.name, 27, D.CREAM, F7); h.add_child(nm); var ag = null
		for a in game.traffic.ag: if a.own and game.traffic.fleet(a) == e: ag = a
		var where: String = "at %s" % game.station(e.at).name if ag == null else ("on the way to %s" % game.traffic.S(ag.to).name if ag.mode in ["run", "back"] else ("broken down on the line" if ag.mode == "broken" else "loading at %s" % game.traffic.S(ag.at).name)); var wl := lab(where, 21, D.EMBER if ag != null and ag.mode == "broken" else D.DIM); wl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(wl)
		if ag == null and e.at == d.at and not e.on: h.add_child(btn("Drive her", func(): game.pages.swap(e)))
		var fc := roundf((1.0 - e.cond) * 620.0); h.add_child(btn("Repair " + money(fc) if e.cond < .97 else "Good", func(): game.fleet_fix(e), false, e.cond < .97 and d.cash >= fc and (ag == null or not ag.mode in ["run", "back"])))
		var pb := ProgressBar.new(); pb.max_value = 1.0; pb.value = e.cond; pb.show_percentage = false; pb.custom_minimum_size = Vector2(0, 10); var col: Color = D.GREEN if e.cond > .6 else (D.BRASS if e.cond > .35 else D.RED); pb.add_theme_stylebox_override("fill", box(col, 5, 0, col, 0)); pb.add_theme_stylebox_override("background", box(Color(0, 0, 0, .4), 5, 0, col, 0)); v.add_child(pb)
		var h2 := hb(10); v.add_child(h2); var tl := wrapl(lab(("%s drives. " % c.name if e.crew != "" else "No driver. Hire one below. ") + ("%d trips, %s earned" % [int(e.trips), money(e.earned)] if int(e.trips) > 0 else ""), 20, D.DIM)); h2.add_child(tl)
		if not e.at in RT: h2.add_child(btn("Have her brought to Millbrook, $40", func(): game.st.money(-40, "%s brought home" % e.name); e.at = "millbrook"; office(), false, d.cash >= 40))
		elif e.crew != "":
			if not e.on:
				var o := []; for q in RT: if q != e.at: o.append(q)
				if not o.has(e.b): e.b = o[0]
				for q in o: h2.add_child(btn("To " + game.station(q).name, func(): e.b = q; office(), e.b == q))
				h2.add_child(btn("Start", func(): game.fleet_run(e, true), true))
			else: h2.add_child(lab("%s and %s" % [game.station(e.a).name, game.station(e.b).name], 21, D.BRASS)); h2.add_child(btn("Stop", func(): game.fleet_run(e, false), false, ag == null or not ag.mode in ["run", "back", "broken"]))
	if d.fleet.size() < 2: _buy("Another engine", "Second-hand. Couple her to yours, or hire a driver and let her earn.", 1700, func(): game.buy_second(), d.cash + maxf(0.0, d.credit - d.loan) >= 1700.0)
	if d.crew.size() > 0:
		body.add_child(lab("Your drivers", 24, D.CREAM, F7))
		for c in d.crew: _driver(c, true)
	if d.crew.size() < d.fleet.size():
		body.add_child(lab("Looking for work today", 24, D.CREAM, F7))
		for c in d.looking: _driver(c, false)
	if d.news.size() > 0:
		body.add_child(lab("Telegrams", 24, D.CREAM, F7))
		for n in d.news.slice(0, 6): body.add_child(wrapl(lab("Day %d.  %s" % [int(n[0]), n[1]], 20, D.DIM)))
func _driver(c: Dictionary, mine: bool) -> void:
	var r := row(); body.add_child(r); var h := hb(16); r.add_child(h); var a := vb(2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(lab(c.name, 25, D.CREAM, F7)); var w := ["poor", "fair", "good", "very good", "excellent"]
	a.add_child(lab("Driving: %s.  Care of the engine: %s.  $%d a day" % [w[clampi(int(c.skill * 5.0), 0, 4)], w[clampi(int(c.care * 5.0), 0, 4)], int(c.wage)], 20, D.DIM)); h.add_child(btn("Let go" if mine else "Hire", (func(): confirm("Let %s go?" % c.name, "The engine stops where it is until you find somebody else.", "Let go", func(): game.fire_driver(c))) if mine else (func(): game.hire(c)), not mine))
func _contracts() -> void:
	var d: Dictionary = game.st.d; var o = d.get("contract")
	if not d.own: body.add_child(wrapl(lab("Contracts are for people who own their engine. Good, on-time work as a driver raises your name until you can buy one.", 22, D.DIM))); return
	if o != null:
		var r := row(); body.add_child(r); var v := vb(6); r.add_child(v); v.add_child(lab("%d loads of %s to %s" % [int(o.n), game.st.GOODS[o.g].name.to_lower(), o.toname], 28, D.CREAM, F7)); var pb := ProgressBar.new(); pb.max_value = float(o.n); pb.value = float(o.done); pb.show_percentage = false; pb.custom_minimum_size = Vector2(0, 16); pb.add_theme_stylebox_override("fill", box(D.BRASS, 8, 0, D.BRASS, 0)); pb.add_theme_stylebox_override("background", box(Color(0, 0, 0, .4), 8, 0, D.BRASS, 0)); v.add_child(pb)
		v.add_child(lab("%d delivered. %d wagons each time, %s a load. Due by the end of day %d." % [int(o.done), int(o.cars), money(o.pay), int(o.due)], 21, D.DIM)); v.add_child(wrapl(lab("The loads leave from %s. Pick the one marked Contract at the ticket counter there." % o.fromname, 21, D.DIM))); return
	o = d.get("offer")
	if o == null or int(o.patience) < 0: body.add_child(wrapl(lab("Nothing on his desk today. New offers come in every day, and better ones to people who deliver on time.", 22, D.DIM))); return
	var r := row(); body.add_child(r); var v := vb(8); r.add_child(v); v.add_child(lab("%d loads of %s to %s" % [int(o.n), game.st.GOODS[o.g].name.to_lower(), o.toname], 28, D.CREAM, F7)); v.add_child(lab("%d wagons each time, %d tonnes with the wagons" % [int(o.cars), int(o.cars * (game.st.GOODS[o.g].t + game.tare(game.st.GOODS[o.g].car)))], 21, D.DIM))
	var g := hb(34); v.add_child(g)
	for q in [["Each load", money(o.pay)], ["All together", money(o.pay * o.n)], ["Finish within", "%d days" % int(o.days)], ["Paid up front", money(o.adv) if o.adv > 0 else "Nothing"]]: var c := vb(0); g.add_child(c); c.add_child(lab(q[1], 28, D.CREAM, F7)); c.add_child(lab(q[0], 18, D.DIM))
	v.add_child(wrapl(lab("Deliver them all and he adds 15%. Miss the date and you pay a quarter of what's missing, and your name suffers.", 20, D.DIM)))
	var m := int(o.patience); body.add_child(lab(["He won't move any further.", "He's losing patience.", "He's listening.", "He's in good humour."][clampi(m, 0, 3)], 21, [D.RED, D.EMBER, D.BRASS, D.GREEN][clampi(m, 0, 3)]))
	var h := hb(8); body.add_child(h)
	for q in [["price", "Better price"], ["time", "More time"], ["adv", "Money up front"]]: var b := btn(q[1], func(): game.ask(q[0]), false, int(o.asked.get(q[0], 0)) < 2 and not (q[0] == "adv" and o.adv > 0)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 21); h.add_child(b)
	body.add_child(btn("Sign the contract", func(): game.sign_contract(), true))
var tst_tw: Tween
func toast(t: String) -> void:
	if tst == null: tst = Label.new(); tst.theme = th; tst.add_theme_font_override("font", F7); tst.add_theme_font_size_override("font_size", 25); tst.add_theme_stylebox_override("normal", box(Color(.09, .08, .07, .94), 14, 1, D.LINE, 14)); add_child(tst)
	tst.text = t; tst.modulate.a = 1.0; tst.reset_size(); tst.position = Vector2((root.size.x - tst.size.x) * .5, 150); if tst_tw: tst_tw.kill()      # the last message must not take this one away with it
	tst_tw = create_tween(); tst_tw.tween_interval(2.6); tst_tw.tween_property(tst, "modulate:a", 0.0, .5)
func _garage() -> void:
	var d: Dictionary = game.st.d; var s = game.tr.steam
	if not d.own:
		body.add_child(wrapl(lab("You drive for the Northern Valley Railway. It's their engine, their coal and their repairs, and you get a driver's share of each job.", 22, D.DIM)))
		_buy("Your own engine", "Second-hand and tired, but yours. You keep the whole payment and pay for everything.", 1500, func(): game.buy_engine(), d.cash + maxf(0.0, d.credit - d.loan) >= 1500.0)
		if d.cash < 1500: body.add_child(lab("The bank would lend you up to %s towards it." % money(maxf(0.0, d.credit - d.loan)), 20, D.DIM))
		return
	var r := row(); body.add_child(r); var v := vb(8); r.add_child(v); var top := hb(12); v.add_child(top); var tl := lab("The engine", 27, D.CREAM, F7); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(tl); var rc: float = game.repair_cost(); top.add_child(btn("Repair everything " + money(rc), func(): game.repair(), true, rc > 4 and d.cash >= rc))
	var tell := {"boiler": ["Tight and safe", "Losing heat", "Tired. Keep the pressure down", "Dangerous. It could burst"], "pipes": ["No leaks", "Small leaks", "Hissing steam away", "About to give out"], "valves": ["Beating evenly", "A little uneven", "Limping, weak on hills", "Could fail any time"], "bearings": ["Running cool", "Fair", "Runs hot at speed", "Will seize if pushed"], "wheels": ["Round and true", "Slightly worn", "Flat spots, slips easily", "Badly worn, poor grip"], "brakes": ["Strong", "Fair", "Thin. Long stopping distance", "Almost gone"]}
	for k in s.PARTS:
		var p: float = s.parts[k]; var h := hb(14); v.add_child(h); var n := lab(s.PARTS[k], 23, D.CREAM, F7); n.custom_minimum_size.x = 128; h.add_child(n); var bar := ProgressBar.new(); bar.show_percentage = false; bar.max_value = 1.0; bar.value = p; bar.custom_minimum_size = Vector2(120, 14); bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; var col: Color = D.GREEN if p > .6 else (D.BRASS if p > .35 else D.RED); bar.add_theme_stylebox_override("fill", box(col, 7, 0, col, 0)); bar.add_theme_stylebox_override("background", box(Color(0, 0, 0, .4), 7, 0, col, 0)); h.add_child(bar)
		var w := lab(tell[k][0 if p > .75 else (1 if p > .55 else (2 if p > .32 else 3))], 20, D.DIM if p > .35 else D.EMBER); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; w.clip_text = true; h.add_child(w); var c: float = game.part_cost(k); var b := btn("Good" if p > .985 else money(c), func(): game.repair(k), false, p <= .985 and d.cash >= c); b.custom_minimum_size = Vector2(96, 44); b.add_theme_font_size_override("font_size", 20); h.add_child(b)
	var oh := hb(14); v.add_child(oh); var ol := lab("Oil in the boxes: %d%%. A dry bearing wears six times faster." % int(s.oil * 100), 20, D.DIM if s.oil > .3 else D.EMBER); ol.size_flags_horizontal = Control.SIZE_EXPAND_FILL; oh.add_child(ol); oh.add_child(btn("Oil her round (free, 40 min)", func(): game.oil_round(), s.oil < .3, s.oil < .95))
	if int(d.tom_back) > int(d.day): body.add_child(lab("Tom is recovering until day %d. You shovel your own coal." % int(d.tom_back), 21, D.EMBER))
	if not d.fireman: _buy("Hire Tom, a fireman", "He shovels coal and minds the water for you. $24 a trip.", 120, func(): game.buy("fireman", 120))
	else: body.add_child(lab("Tom the fireman is on the crew. $24 a trip.", 21, D.GREEN))
	for u in game.st.UP:
		if game.st.has(u.id): continue
		if u.has("need") and not game.st.has(u.need): continue
		_buy(u.name, u.what, u.cost, func(): game.buy(u.id, u.cost))
	if game.st.coaches() < 5:
		for c in game.st.CLASS: var C: Dictionary = game.st.CLASS[c]; _buy("%s coach (%d owned)" % [C.name, int(d.cars[c])], {"third": "56 wooden seats at a low price. People always need these.", "second": "44 padded seats. Shopkeepers and clerks.", "first": "24 velvet armchairs. Few buyers, high fares, and they notice every jolt."}[c], C.cost, func(): game.buy("coach_" + c, C.cost))
	var p := row(); body.add_child(p); var ph := hb(12); p.add_child(ph); var pl := lab("Paint", 27, D.CREAM, F7); pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ph.add_child(pl)
	for i in game.LIVERY.size():
		var b := Button.new(); b.custom_minimum_size = Vector2(62, 54); var col: Color = game.LIVERY[i]; b.add_theme_stylebox_override("normal", box(col.linear_to_srgb().lightened(.08), 10, 4 if int(d.livery) == i else 1, D.CREAM if int(d.livery) == i else D.LINE)); b.pressed.connect(func(): game.paint(i)); ph.add_child(b)
	if game.st.d.ups.size() > 0: var o := []; for u in game.st.UP: if game.st.has(u.id): o.append(u.name)
	body.add_child(wrapl(lab("New engines are built to order at the works in Port Merrow, Crossfield and Iron Gate.", 19, Color(D.CREAM, .45))))
func _buy(n: String, w: String, c: float, cb: Callable, ok = null) -> void:
	var r := row(); body.add_child(r); var h := hb(16); r.add_child(h); var a := vb(2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(lab(n, 27, D.CREAM, F7)); a.add_child(wrapl(lab(w, 20, D.DIM))); h.add_child(btn(money(c), cb, true, game.st.d.cash >= c if ok == null else ok))
func _bank() -> void:
	var d: Dictionary = game.st.d; var r := row(); body.add_child(r); var v := vb(6); r.add_child(v); v.add_child(lab("You owe %s" % money(d.loan), 34, D.CREAM, F7)); v.add_child(lab("Interest %s a day. Your credit limit is %s." % [money(d.loan * .012), money(d.credit)], 21, D.DIM)); v.add_child(wrapl(lab("The limit grows as you deliver on time and pay back what you owe.", 20, D.DIM)))
	var h := hb(10); body.add_child(h)
	for q in [250.0, 1000.0]: h.add_child(btn("Pay back " + money(q), func(): game.loan(-q), true, d.cash >= q and d.loan >= q))
	h.add_child(btn("Pay all", func(): game.loan(-d.loan), false, d.loan > 0 and d.cash >= d.loan))
	var g := hb(10); body.add_child(g); for q in [500.0, 1500.0]: g.add_child(btn("Borrow " + money(q), func(): game.loan(q), false, d.loan + q <= d.credit))
	if not d.own: body.add_child(wrapl(lab("On a driver's wage the bank only lends a little. Good, on-time work raises the limit.", 20, D.DIM))); return
	var ir := row(); body.add_child(ir); var ih := hb(16); ir.add_child(ih); var iv := vb(2); iv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ih.add_child(iv); iv.add_child(lab("Accident insurance" + (": active" if d.insured else ""), 27, D.CREAM, F7)); iv.add_child(wrapl(lab("$12 a day. Pays three quarters of the crane, the wagons and the lost load if you wreck.", 20, D.DIM))); ih.add_child(btn("Cancel" if d.insured else "Take it", func(): game.insure(), not d.insured))
func _books() -> void:
	var d: Dictionary = game.st.d; var r := row(); body.add_child(r); var g := hb(34); r.add_child(g)
	for q in [["Company worth" if d.own else "Savings", money(d.cash - d.loan + (int(500 + 2200 * game.tr.steam.condition) if d.own else 0) + d.ups.size() * 400 + game.st.coaches() * 800)], ["Trips", str(int(d.trips))], ["Distance", "%d km" % int(d.km)], ["Total earned", money(d.earned)], ["Reputation", "%d%%" % int(d.rep)]]: var v := vb(0); g.add_child(v); v.add_child(lab(q[1], 30, D.CREAM, F7)); v.add_child(lab(q[0], 18, D.DIM))
	for e in d.log.slice(0, 24):
		var h := hb(12); body.add_child(h); h.add_child(lab("Day %d" % int(e[0]), 20, D.DIM)); var l := lab(str(e[1]), 21); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(lab(("+" if e[2] > 0 else "") + money(e[2]), 22, D.GREEN if e[2] > 0 else D.CREAM, F7))
	if d.log.is_empty(): body.add_child(lab("Nothing yet. Deliver a load and it shows up here.", 21, D.DIM))
func _advisor() -> void:
	var h := hb(20); body.add_child(h); var t := TextureRect.new(); t.texture = load("res://ui/advisor.jpg"); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; t.custom_minimum_size = Vector2(290, 400); h.add_child(t); var v := vb(8); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(v); v.add_child(lab("Amos Whitlock", 30, D.CREAM, F7)); v.add_child(lab("Tap a question and he will tell you.", 21, D.DIM))
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); g.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(g)
	for q in [["t_money", "How do I make money?"], ["t_prices", "Why do prices change?"], ["t_loan", "Should I borrow?"], ["t_hill", "How do I climb hills?"], ["t_fire", "How does the fire work?"], ["t_boiler", "What about the water?"], ["t_reverser", "What is the reverser?"], ["t_brake", "How do I stop?"], ["t_parts", "What wears out?"], ["t_repair", "When do I repair?"], ["t_curves", "How fast in bends?"], ["t_insure", "Do I need insurance?"], ["t_traffic", "Who else is on the line?"], ["t_crew", "How do I pick a driver?"], ["t_staff", "Can I hire people?"], ["t_people", "Can I carry people?"], ["t_fares", "What should tickets cost?"]]:
		var b := btn(q[1], func(): game.say(q[0], true)); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 54; b.add_theme_font_size_override("font_size", 21); g.add_child(b)

# ---------- pop-ups
func sheet(k: String, t: String, w := 640.0) -> VBoxContainer:
	_open(k, .55); var p := PanelContainer.new(); p.custom_minimum_size = Vector2(w, 0); root.add_child(p); var v := vb(12); p.add_child(v); var h := hb(); v.add_child(h); var l := lab(t, 36, D.CREAM, FS); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); p.resized.connect(func(): p.position = Vector2((root.size.x - p.size.x) * .5, maxf(12, (root.size.y - p.size.y) * .5))); _fit(p); return v
func _fit(p: Control) -> void:      # wrapped text measures too tall at first, so settle the panel once it knows its width
	for i in 3: await get_tree().process_frame; if is_instance_valid(p): p.size = Vector2(p.size.x, 0)
func phone() -> void:
	var v := sheet("phone", "Emergency call", 720); v.add_child(wrapl(lab("Help costs money and time. If you cannot pay, it goes on the loan, so you are never stuck for good.", 21, D.DIM)))
	for q in game.rescues():
		var r := row(); v.add_child(r); var h := hb(14); r.add_child(h); var a := vb(2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(lab(q.name, 26, D.CREAM, F7)); a.add_child(wrapl(lab(q.what, 20, D.DIM))); h.add_child(btn(money(q.cost), func(): game.rescue(q), true, q.on))
	v.add_child(btn("Hang up", func(): close()))
func pause() -> void:
	var v := sheet("pause", "Paused", 620); v.add_child(btn("Back to the cab" if game.mode == "drive" else "Carry on", func(): close(), true)); var h := hb(8); v.add_child(h); var l := lab("Graphics", 23); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); for i in 3: h.add_child(btn(["Low", "Medium", "High"][i], func(): game.quality(i); pause(), int(game.st.d.quality) == i))
	var h2 := hb(8); v.add_child(h2); var l2 := lab("Voice advice while driving", 23); l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(l2); var on: bool = game.st.d.get("tips", true); h2.add_child(btn("On" if on else "Off", func(): game.st.d.tips = not on; pause(), on))
	if game.st.d.job != null: v.add_child(btn("Give up this job (reputation drops)", func(): confirm("Give up this job?", "You are towed back and lose reputation.", "Give up", func(): game.give_up())))
	v.add_child(btn("Save and go to the title", func(): game.to_title())); v.add_child(btn("Credits", credits)); v.add_child(lab(game.version_text(), 18, D.DIM))
func credits() -> void:
	var v := sheet("credits", "Credits", 900); var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 560); v.add_child(sc); var b := vb(10); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(b)
	for l in FileAccess.get_file_as_string("res://CREDITS.md").split("\n"): if l != "" and l[0] != "#": b.add_child(wrapl(lab(l.trim_prefix("- "), 21, D.CREAM)))
	v.add_child(btn("Close", func(): close(); if game.has_method("resume"): game.resume()))
func result(L: Array, total: float, note: String) -> void:
	var v := sheet("result", "Delivered", 640); v.add_child(wrapl(lab(note, 22, D.DIM)))
	for e in L: var h := hb(); v.add_child(h); var l := lab(e[0], 24); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(lab(("+" if e[1] > 0 else "") + money(e[1]), 25, D.GREEN if e[1] > 0 else D.CREAM, F7))
	v.add_child(HSeparator.new()); var h := hb(); v.add_child(h); var l := lab("You keep", 28, D.CREAM, F7); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(lab(money(total), 36, D.GREEN if total >= 0 else D.RED, F7)); v.add_child(btn("To the office", func(): game.enter_office(), true))
func crash(t: String, m: String, b: String, cb: Callable) -> void: var v := sheet("crash", t, 620); v.add_child(wrapl(lab(m, 23, D.DIM))); v.add_child(btn(b, func(): close(); cb.call(), true))

func wreck(t: String, note: String, L: Array, total: bool) -> void:
	var d: Dictionary = game.st.d; var v := sheet("crash", t, 700); v.add_child(wrapl(lab(note, 23, D.DIM)))
	var sum := 0.0
	for e in L: sum += e[1]; var h := hb(); v.add_child(h); var l := lab(e[0], 23); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(lab(("+" if e[1] > 0 else "") + money(e[1]), 24, D.GREEN if e[1] > 0 else D.CREAM, F7))
	v.add_child(HSeparator.new()); var s := hb(); v.add_child(s); var sl := lab("It cost you", 26, D.CREAM, F7); sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(sl); s.add_child(lab(money(sum), 32, D.RED, F7))
	if total:
		v.add_child(lab("You have %s and owe %s." % [money(d.cash), money(d.loan)], 21, D.DIM)); var can: bool = d.cash + maxf(0.0, d.credit - d.loan) >= 1500.0
		v.add_child(btn("Buy a second-hand engine, $1,500", func(): game.after_wreck("used"), true, can)); v.add_child(btn("Drive for wages until you can afford one", func(): game.after_wreck("wages"), not can))
	else: v.add_child(btn("Back to %s" % game.station(d.at).name, func(): game.after_wreck(), true))
