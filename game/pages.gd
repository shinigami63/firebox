extends RefCounted
# Everything you can do on foot that isn't the railway office: meeting people, the saloon, the shop, the stable, the hotel, houses, your father's shed, your notebook.
const D = preload("res://game/draw.gd")
var game
var ui
var body: VBoxContainer
var cur := ""                # what is open
var pid := ""
var card := {}
const GIFTS := {"book": ["A book", 1.5], "flowers": ["Flowers", .5], "cloth": ["A length of good cloth", 3.0], "sweets": ["A bag of sweets", .3], "tool": ["A new saw", 2.5], "medicine": ["Medicine", 4.0]}
const SHED := {"tubes": ["New boiler tubes", 420, 9.0], "valves": ["Cylinders and valves", 310, 7.0], "rods": ["Rods and bearings", 240, 5.0], "bricks": ["Firebox and brick arch", 190, 5.0], "tender": ["Tender and tank", 180, 4.0], "brakes": ["Brakes", 160, 3.0]}
func setup(g) -> void: game = g; ui = g.ui
func st(): return game.st
func life(): return game.st.life
func me() -> Dictionary: return game.st.d.me
func P(id: String) -> Dictionary: return life().D.p.get(id, {})
func open(k: String, title: String, sub := "", close_t := "Leave", cb := Callable()) -> void:
	cur = k; ui._open("office"); var p := PanelContainer.new(); p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); p.offset_left = ui.root.size.x * .40; p.offset_top = 14; p.offset_right = -46; p.offset_bottom = -14; ui.root.add_child(p); var v: VBoxContainer = ui.vb(12); p.add_child(v)
	var top: HBoxContainer = ui.hb(18); v.add_child(top); var nv: VBoxContainer = ui.vb(-4); nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(nv); nv.add_child(ui.lab(title, 36, D.CREAM, ui.FS)); if sub != "": nv.add_child(ui.lab(sub, 20, D.BRASS))
	top.add_child(ui.lab(cash(st().d.cash), 32, D.GREEN if st().d.cash >= 0 else D.RED, ui.F7)); var b: Button = ui.btn(close_t, cb if cb.is_valid() else shut); b.custom_minimum_size = Vector2(108, 52); top.add_child(b)
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; sc.scroll_deadzone = 12; v.add_child(sc); body = ui.vb(10); body.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(body)
func cash(v: float) -> String: return ("$%.2f" % v) if absf(v) < 20.0 and absf(v - roundf(v)) > .004 else ui.money(v)
func shut() -> void: cur = ""; game.foot.leave() if game.foot.with != "" else ui.close()
func text(t: String, c := D.DIM, fs := 22) -> void: body.add_child(ui.wrapl(ui.lab(t, fs, c)))
func head(t: String) -> void: body.add_child(ui.lab(t, 24, D.CREAM, ui.F7))
func offer(n: String, w: String, b: String, cb: Callable, on := true, first := true) -> void:
	var r: PanelContainer = ui.row(); body.add_child(r); var h: HBoxContainer = ui.hb(16); r.add_child(h); var a: VBoxContainer = ui.vb(2); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); a.add_child(ui.lab(n, 25, D.CREAM, ui.F7)); if w != "": a.add_child(ui.wrapl(ui.lab(w, 20, D.DIM)))
	var bt: Button = ui.btn(b, cb, first, on); bt.custom_minimum_size = Vector2(140, 62); h.add_child(bt)
func pay(v: float, what: String) -> bool:
	if st().d.cash < v: ui.toast("You can't afford that"); return false
	st().money(-v, what); game.sound.ui("coin", -9.0); return true
func bag(k: String) -> int: return int(st().d.bag.get(k, 0))
func put(k: String, n: int) -> void: st().d.bag[k] = maxi(0, bag(k) + n)
# ---------- people
func rel(p: Dictionary) -> String:
	if "me" in p.par: return "Your %s" % ("son" if p.s == "m" else "daughter")
	if p.sp == "me": return "Your %s" % ("husband" if p.s == "m" else "wife")
	if p.get("love", "") == "me": return "In love with you"
	return "Can't stand you" if p.u < -30 else ("Doesn't care for you" if p.u < -8 else ("You hardly know each other" if p.u < 10 else ("Friendly" if p.u < 30 else ("A friend" if p.u < 60 else "A close friend"))))
func meet(id: String) -> void:
	var p := P(id); if p.is_empty(): shut(); return
	pid = id; game.greet_person(id, game.speech.hello(p, life(), me(), game.world.hour)); if not p.met: p.met = true; p.u += 2.0; st().d.book.append([int(st().d.day), "met", "You met %s, %s in %s." % [life().full(p), job(p), life().nm(p.t)], p.m])
	person()
func job(p: Dictionary) -> String: return "hotel keeper" if game.foot.tf.hosts(game.foot.here()).has(p.id) else "saloon keeper" if game.foot.tf.tends(game.foot.here()).has(p.id) else life().JOBS[p.j][0]
func bye(id: String) -> void: var p := P(id); if not p.is_empty() and p.j != "child" and game.speaker != "" and randf() < .8: game.greet_person(id, game.speech.pick(p, "bye_" + ("love" if p.get("love", "") == "me" or p.sp == "me" else ("high" if p.u > 34 else ("low" if p.u < -8 else "mid")))))
func fresh_talk(p: Dictionary) -> int:       # how often you have already talked today
	if int(p.get("td", -1)) != int(st().d.day): p.td = int(st().d.day); p.tn = 0
	return int(p.tn)
func chem(p: Dictionary) -> float: return fposmod(float(absi(hash(p.id + str(life().D.seed)))) * .00137, 1.0) * .7 + p.n[1] * .3
func person() -> void:
	var p := P(pid); if p.is_empty(): shut(); return
	var a := int(life().age(p)); var kid: bool = p.j == "child"; var own: bool = p.sp == "me" or "me" in p.par
	open("person", life().full(p) if p.met else "Stranger", "%s, %d.  %s" % [job(p).capitalize(), a, rel(p)], "Leave"); var n := fresh_talk(p)
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 10); g.add_theme_constant_override("v_separation", 10); body.add_child(g)
	var add := func(t: String, cb: Callable, first := false, on := true): var b: Button = ui.btn(t, cb, first, on); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 62; g.add_child(b)
	add.call("How are things?", func(): talk("mind"), true)
	if not kid:
		if a > 32 and st().d.get("father") != null: add.call("Ask about your father", func(): talk("father"))
		if p.u > -20: add.call("Go for a walk", func(): together("walk"))
		if p.u > -10: add.call("Buy %s a meal, $1" % ("her" if p.s == "f" else "him"), func(): together("meal"), false, st().d.cash >= 1.0)
	add.call("Give something", func(): give())
	if not kid and not own and st().d.own: add.call("Offer work", func(): hire())
	if not kid and p.sp == "" and me().sp == "" and p.get("love", "") == "me": add.call("Say what you feel", func(): talk("love")); add.call("Ask to marry", func(): marry(), true)
	elif not kid and not own and p.u > 45 and p.get("love", "") != "me" and a > 18 and me().sp == "": add.call("Say what you feel", func(): court())
	if p.c < -2.0 and not kid: add.call("Give $10. Money is short here", func(): helpm(10.0), false, st().d.cash >= 10.0)
	if p.hp < .42: add.call("Fetch the doctor, $6", func(): doctor(), false, st().d.cash >= 6.0)
	var tf = game.foot.tf; if pid == tf.pi_id and tf.nodes.has(pid) and tf.nodes[pid].pose == "piano": add.call("Ask for another tune, $0.25", func(): if pay(.25, "The piano player"): p.u = minf(100, p.u + 1.0); tf.next_tune(game.world.hour); game.greet_person(pid, game.speech.pick(p, "piano_tip_")); ui.toast(tf.TUNES[tf.tune]); person(), false, st().d.cash >= .25)
	if p.sp == "me": add.call("Household money, $5", func(): house_money(), false, st().d.cash >= 5.0)
	var facts := []; if kid and not own: var pa: Array = p.par.filter(func(k): return not P(k).is_empty()).map(func(k): return P(k).f); if pa.size(): facts.append("%s of %s %s." % ["Son" if p.s == "m" else "Daughter", " and ".join(pa), p.l])
	if p.met:
		if p.sp != "" and p.sp != "me" and not P(p.sp).is_empty(): facts.append("Married to %s." % life().full(P(p.sp)))
		var ks: Array = p.kid.filter(func(k): return not P(k).is_empty()).map(func(k): return P(k).f); if ks.size(): facts.append("Children: %s." % ", ".join(ks))
		for k in p.tie: if absf(float(p.tie[k])) > 48 and k != p.sp and not k in p.kid and not k in p.par and P(k).get("met", false) and p.u > 12: facts.append("%s %s." % ["Close to" if float(p.tie[k]) > 0 else "On bad terms with", life().full(P(k))])
	if p.met and p.u > 20:
		var N := [["easy-going", "ambitious"], ["hard", "kind"], ["careful", "fearless"], ["generous", "thrifty"], ["modest", "proud"]]; var w := []
		for i in 5: if absf(p.n[i] - .5) > .22: w.append(N[i][1 if p.n[i] > .5 else 0])
		if w.size(): facts.append("%s is %s." % [p.f, ", ".join(w)])
	if p.t != game.foot.here() and game.foot.here() != "" and not own: facts.push_front("From %s. Only here for the day." % life().nm(p.t))
	if facts.size(): text("  ".join(facts))
func talk(k: String) -> void:
	var p := P(pid); var n := fresh_talk(p); var l := ""
	match k:
		"mind": l = game.speech.mind(p, life(), me())
		"father":
			var F: Dictionary = st().d.father; var left := range(1, 11).filter(func(i): return not F.told.has(float(i)) and not F.told.has(i)); if left.is_empty(): l = game.speech.pick(p, "fa")
			else: var i: int = left[absi(hash(p.id)) % left.size()] if int(p.get("fa", 0)) == 0 else 0; l = "fa%d" % i if i > 0 else game.speech.mind(p, life(), me()); if i > 0: F.told.append(i); p.fa = i; st().d.book.append([int(st().d.day), "father", "%s on your father: \"%s\"" % [life().full(p), game.speech.L[l]], p.m])
		"love": l = game.speech.pick(p, "love_a"); if n < 3: p.u = minf(100, p.u + 2.0)
	p.tn = n + 1; if n < 3: p.u = clampf(p.u + 1.6 * (1.3 if p.n[1] > .5 else .8) * (1.5 if me().get("gift", "") == "people" else 1.0) * game.needs.warm_to(), -100, 100); game.needs.learn("charm", 1.0); game.needs.up("mood", .012)
	game.greet_person(pid, l); person()
func together(k: String) -> void:
	var p := P(pid); var wk: String = "tog"; if int(p.get(wk, -9)) == int(st().d.day): ui.toast("You've already spent time together today"); return
	if (p.u < 6 and p.n[1] < .5) or (k == "walk" and p.u < 2 and p.n[2] < .4): game.greet_person(pid, game.speech.pick(p, "walk_no")); return
	if k == "meal" and not pay(1.0, "A meal with %s" % p.f): return
	p[wk] = int(st().d.day); game.greet_person(pid, game.speech.pick(p, k + "_yes")); var like := chem(p); p.u = clampf(p.u + 5.0 + like * 6.0, -100, 100); p.md = minf(1.0, p.md + .12); me().mood = minf(1.0, me().mood + .10); game.needs.learn("charm", 2.5)
	if k == "meal": game.needs.fill(.62, .03, .04)
	if p.get("love", "") in ["", "me"] and p.sp == "" and me().sp == "" and p.u > 24 and like > .42 and life().age(p) > 18.5 and absf(life().age(p) - age()) < 16 and p.get("love", "") == "": p.love = "me"; st().d.book.append([int(st().d.day), "love", "Something changed between you and %s." % p.f, p.m])
	ui.close(); await game._fade(func(): game._pass(1.4)); game.greet_person(pid, game.speech.pick(p, k + "_end")); person()
func give() -> void:
	var p := P(pid); open("give", "Give something", "To %s" % p.f, "Back", person); var any := false
	for k in GIFTS: if bag(k) > 0: any = true; offer("%s (%d)" % [GIFTS[k][0], bag(k)], "", "Give", func(): gift(k))
	if not any: text("Your pockets are empty. The shop sells books, cloth, flowers and more.")
func gift(k: String) -> void:
	var p := P(pid); put(k, -1); var v := 2.0; game.needs.learn("charm", 1.5)
	match k:
		"book": v = 9.0 if p.w == "learn" or p.n[0] > .6 else 3.0; p.sk["book"] = float(p.sk.get("book", 0)) + .12; life().remember(p, "helped_by", "me", 1.5)
		"flowers": v = 8.0 if p.get("love", "") == "me" or p.sp == "me" else 3.0
		"cloth": v = 7.0 if p.j == "seamstress" or p.c < 10 else 4.0
		"sweets": v = 9.0 if p.j == "child" else 2.0
		"tool": v = 8.0 if p.j in ["carpenter", "farmer", "logger", "smith"] else 1.0
		"medicine": v = 14.0 if p.hp < .5 else 1.0; p.hp = minf(1.0, p.hp + .3)
	if p.u < -25: game.greet_person(pid, game.speech.pick(p, "gift_no" if p.j != "child" else "ch_")); put(k, 1)
	else: p.u = minf(100, p.u + v * (.4 if int(p.get("gd", -9)) == int(st().d.day) else 1.0)); p.gd = int(st().d.day); game.greet_person(pid, game.speech.pick(p, "gift_good" if v > 5 else "gift_ok") if p.j != "child" else game.speech.pick(p, "ch_"))
	person()
func helpm(v: float) -> void:
	var p := P(pid); if not pay(v, "Helped %s" % life().full(p)): return
	p.c += v; p.u = clampf(p.u + (16.0 - p.n[4] * 14.0), -100, 100); life().remember(p, "helped_by", "me", 3.0); game.greet_person(pid, game.speech.pick(p, "trouble_thanks" if p.n[4] < .7 else "gift_no")); person()
func doctor() -> void:
	var p := P(pid); if not pay(6.0, "Doctor for %s" % p.f): return
	p.hp = minf(1.0, p.hp + .5); p.u = minf(100, p.u + 12.0); life().remember(p, "helped_by", "me", 3.5); game.greet_person(pid, game.speech.pick(p, "trouble_thanks" if p.j != "child" else "ch_")); person()
func house_money() -> void: if pay(5.0, "Household"): var p := P(pid); p.c += 5.0; p.u = minf(100, p.u + 2.0); p.md = minf(1, p.md + .05); game.greet_person(pid, game.speech.pick(p, "sp_money")); person()
func hire() -> void:
	var p := P(pid); var W: Array = st().d.staff; if W.any(func(q): return q.id == pid): ui.toast("%s already works for you" % p.f); return
	var wage: float = maxf(2.0, life().JOBS[p.j][1] * 1.25); if (p.u < 4 and p.j != "idle") or p.u < -8: game.greet_person(pid, game.speech.pick(p, "hire_no")); return
	W.append({id = pid, wage = snappedf(wage, .1), what = "station", at = p.t}); p.boss = "me"; p.u += 6.0; game.greet_person(pid, game.speech.pick(p, "hire_yes")); st().d.book.append([int(st().d.day), "hired", "%s came to work for you." % life().full(p), p.m])
	if p.j in ["idle", "fireman"] and not st().d.fireman: st().d.fireman = true
	person()
func court() -> void:
	var p := P(pid); if p.sp != "" or p.get("love", "") != "": game.greet_person(pid, game.speech.pick(p, "love_no")); return
	if chem(p) > .5 and absf(life().age(p) - age()) < 18: p.love = "me"; game.greet_person(pid, game.speech.pick(p, "love_a")); p.u = minf(100, p.u + 8.0)
	else: game.greet_person(pid, game.speech.pick(p, "love_no" if chem(p) < .35 else "love_early")); p.u -= 3.0
	person()
func marry() -> void:
	var p := P(pid)
	if p.u < 58: game.greet_person(pid, game.speech.pick(p, "marry_wait") if p.u > 30 else game.speech.pick(p, "marry_no")); return
	if p.n[0] > .85 and st().d.trips < 6: game.greet_person(pid, game.speech.pick(p, "marry_no")); return
	game.greet_person(pid, game.speech.pick(p, "marry_yes")); p.sp = "me"; me().sp = pid; p.maiden = p.l; p.love = ""; game.first("f_wed"); if p.s == "f" and me().s == "m": p.l = me().l
	p.u = minf(100, p.u + 20.0); life().remember(p, "married", "me", 4.0); life().ev("married", pid, "", p.t); st().d.book.append([int(st().d.day), "married", "You married %s." % p.f, p.m]); person()
func age() -> float: return (float(st().d.day) - float(me().b)) / life().YEAR
# ---------- places
func say_as(j: String, line: String) -> void:         # the keeper of the place speaks, whoever that is today
	var t: String = game.foot.here(); for q in life().here(t): if q.j == j: game.greet_person(q.id, line); return
	game.greet_person("", line, {"id": "x" + j + t, "s": "f" if absi(hash(j + t)) % 3 == 0 else "m", "m": "stan", "b": st().d.day - 190.0})
func one(t: String) -> String:
	var A: Array = game.speech.G.get(t, []); return A[randi() % A.size()] if A.size() > 0 else ""
func bld(k: String) -> Dictionary:       # the building you are in or in front of
	var q = game.foot.under[3] if game.foot.under.size() > 3 else null; return q if q != null and (q.m == k or game.foot.door.get("m", "") != k) else game.foot.door
func place(k: String) -> void:
	var t: String = game.foot.here(); var T: Dictionary = game.world.towns.town(t); var q = bld(k); var nm: String = q.get("name", ""); if t == "": return
	match k:
		"saloon": say_as("barkeep", one("bar_")); saloon(nm)
		"store": say_as("keeper", one("store_")); store(nm)
		"stable": say_as("stable", one("stab_")); stable()
		"shed":
			if t == "millbrook": shed()
			else:
				var O = st().d.get("order"); if st().d.said.has("f_works"): say_as("smith", one("works_") if O == null or O.at != t else ("works_wait1" if int(O.ready) > int(st().d.day) else "works_done1"))
				works()
		"hotel":
			var id: String = game.foot.tf.host_of(t, q); game.sound.one("deskbell", q.t * Vector3(1.5, 1.6, -.88), -4.0); hotel(nm); await game.get_tree().create_timer(.55).timeout
			if cur != "hotel": return
			if P(id).is_empty(): say_as("nurse", one("hotel_"))
			else: game.greet_person(id, one("hotel_"))
		"house0", "house1", "house2", "house3", "farm": house(t, q)
		"church": church(t)
		_: market(t, nm if nm != "" else k.capitalize())
func saloon(nm: String) -> void:
	open("saloon", nm, "Open until late"); offer("A hot meal", "Stew, bread and a drink. Fills you for most of the day.", "$0.25", func(): if pay(.25, "Meal"): game._pass(.6); game.needs.fill(.68, .05, .06); game.sound.ui("cutlery1", -10.0); say_as("barkeep", one("bar_")); saloon(nm))
	offer("Buy a round and listen", "People talk when their hands are full.", "$1.50", func(): if pay(1.5, "A round of drinks"): game._pass(.8); rumour())
	own_row(game.foot.here(), bld("saloon"), func(): saloon(nm)); head("Cards tonight"); for s in [2.0, 10.0, 50.0]: offer("Sit in for %s" % cash(s), ["Farmhands and small coins.", "People who count cards badly.", "Quiet men with clean hands."][[2.0, 10.0, 50.0].find(s)], "Play", func(): cards(s), st().d.cash >= s, false)
func rumour() -> void:
	var t: String = game.foot.here(); var L := []
	for q in life().places:
		var T: Dictionary = life().D.t[q.id]
		if T.short != "" and q.id != t: L.append("%s is out of %s. They'd pay well." % [q.name, st().GOODS[T.short].name.to_lower()])
		elif T.good > .62: L.append("There's money in %s these days, and work." % q.name)
		elif not life().rail.has(q.id) and T.pop > 150: L.append("%s has no railway, and %d people who want one." % [q.name, int(T.pop)])
	open("rumour", "What people say", "", "Back", func(): place("saloon")); L.shuffle(); for l in L.slice(0, 4): text(l, D.CREAM, 24); st().note(l)
	for e in life().D.news.slice(0, 5): var s := headline(e); if s != "": text(s)
func headline(e: Array) -> String:
	var a: String = e[5]; var b: String = e[6]; var t: String = life().nm(e[4])
	return {"married": "%s and %s got married in %s." % [a, b, t] if b != "" else "", "born": "A baby was born in %s: %s." % [t, a], "died_old": "%s of %s died of old age." % [a, t], "died_ill": "%s of %s died after an illness." % [a, t], "courting": "%s and %s are seen together a lot." % [a, b], "shop": "%s opened a shop in %s." % [a, t], "moved_better": "%s left %s for %s." % [a, t, b], "quarrel": "%s and %s are not speaking." % [a, b], "trouble": "There is bad blood between %s and %s." % [a, b], "hurt": "%s was hurt at work in %s." % [a, t], "ship": "A ship with %s newcomers landed at Port Merrow." % e[2], "learned": "%s has become a teacher." % a}.get(e[1], "")
func cards(s: float) -> void:        # draw poker in one decision: hold or change, then see who had more nerve
	if st().d.cash < s: ui.toast("You can't cover that"); return
	card = {s = s, h = [], o = []}; for i in 5: card.h.append(randi() % 13)
	for i in 5: card.o.append(randi() % 13)
	card.keep = []; _cards()
func hand(h: Array) -> Array:
	var c := {}; for x in h: c[x] = int(c.get(x, 0)) + 1
	var v := c.values(); v.sort(); v.reverse(); var hi := 0; for x in c: if c[x] == v[0]: hi = maxi(hi, x)
	var r: int = 6 if v[0] >= 4 else (5 if v[0] == 3 and v[1] == 2 else (3 if v[0] == 3 else (2 if v[0] == 2 and v[1] == 2 else (1 if v[0] == 2 else 0)))); return [r * 20 + hi, ["Nothing", "A pair", "Two pairs", "Three of a kind", "", "Full house", "Four of a kind"][r]]
func _keep_card(i: int) -> void:
	if card.keep.has(i): card.keep.erase(i)
	else: card.keep.append(i)
	_cards()
func _cards() -> void:
	const N := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]; open("cards", "Cards for %s" % cash(card.s), "Tap the ones you keep, then change the rest", "Fold", func(): st().money(-card.s, "Folded at cards"); place("saloon"))
	var h: HBoxContainer = ui.hb(12); body.add_child(h)
	for i in 5: var b: Button = ui.btn(N[card.h[i]], _keep_card.bind(i), card.keep.has(i)); b.custom_minimum_size = Vector2(96, 132); b.add_theme_font_size_override("font_size", 46); h.add_child(b)
	text("You hold: %s" % hand(card.h)[1], D.CREAM, 24); body.add_child(ui.btn("Change the others and show", func(): show_cards(), true))
func show_cards() -> void:
	for i in 5: if not card.keep.has(i): card.h[i] = randi() % 13
	var oh := hand(card.o); var c := {}; for x in card.o: c[x] = card.o.count(x)
	for i in 5: if c[card.o[i]] < 2: card.o[i] = randi() % 13
	var a := hand(card.h); var b := hand(card.o); const N := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]; var win: bool = a[0] >= b[0]; st().money(card.s if win else -card.s, "Won at cards" if win else "Lost at cards"); game._pass(.3); say_as("barkeep", one("card_lose" if not win else "card_win"))
	open("cards", "You win %s" % cash(card.s) if win else "You lose %s" % cash(card.s), "", "Back", func(): place("saloon")); text("Yours: %s   (%s)" % ["  ".join(card.h.map(func(x): return N[x])), a[1]], D.CREAM, 26); text("Theirs: %s   (%s)" % ["  ".join(card.o.map(func(x): return N[x])), b[1]], D.CREAM, 26); body.add_child(ui.btn("Another hand", func(): cards(card.s), true, st().d.cash >= card.s))
func store(nm: String) -> void:
	var t: String = game.foot.here(); var m: float = clampf(life().price("goods", t), .8, 2.2) if t != "" else 1.0; open("store", nm, "Prices follow what's on the shelves"); m = game.needs.price(m * 100.0) / 100.0; var bare: bool = life().D.t[t].short == "goods"
	if bare: text("The shelves are nearly bare. A wagon of shop goods would change that.", D.EMBER)
	game.home.groceries(t, func(): store(nm)); game.home.wares(m, func(): store(nm)); head("Everything else")
	offer("Survey stakes, bundle of 20", "To mark out a line of your own. You have %d." % bag("stakes"), cash(6.0 * m), func(): if pay(6.0 * m, "Survey stakes"): put("stakes", 20); store(nm), true, false)
	offer("Food for three days", "Bread, beans, coffee, bacon. You have %d days." % bag("food"), cash(1.2 * clampf(life().price("grain", t), .7, 2.4)), func(): if pay(1.2 * clampf(life().price("grain", t), .7, 2.4), "Food"): put("food", 3); store(nm))
	for k in GIFTS: offer(GIFTS[k][0], "You have %d." % bag(k), cash(GIFTS[k][1] * m), func(): if pay(GIFTS[k][1] * m, GIFTS[k][0]): put(k, 1); store(nm), not (bare and k != "flowers"), false)
	own_row(t, bld("store"), func(): store(nm))
func stable() -> void:
	var H = st().d.get("horse"); var t: String = game.foot.here(); open("stable", "Livery stable", "Horses for hire and for sale"); own_row(t, bld("stable"), stable)
	if H != null:
		offer("Your %s, %s" % [H.coat, H.name], "Hired until the end of day %d." % int(H.until) if not H.own else "She's yours. Fed and stabled wherever you leave her.", "Sell " + cash(H.price * .7) if H.own else "Hand back", _hand_back)
		if H.own == false: offer("Buy her", "She knows you by now.", cash(H.price), func(): if pay(H.price, "Bought %s" % H.name): H.own = true; stable(), st().d.cash >= H.price)
		if game.foot.horse and game.foot._loc(game.foot.horse.position).distance_to(game.foot.pos) > 200.0: offer("Send for her", "She's not here. A boy can bring her.", "$1", func(): if pay(1.0, "Horse fetched"): _bring(); stable())
		return
	var r := RandomNumberGenerator.new(); r.seed = hash(t) + int(st().d.day) / 3; const N := ["Biscuit", "Duchess", "Pepper", "Juno", "Clover", "Belle", "Captain", "Smoke", "Dusty", "Ruby"]
	for i in 3:
		var c: String = ["chestnut", "bay", "black", "grey", "dun"][(r.randi()) % 5]; var pr := roundf(r.randf_range(90, 210) / 5.0) * 5.0; var n: String = N[r.randi() % 10]; var q := {coat = c, name = n, price = pr, fast = .8 + pr / 700.0}
		offer("%s, a %s" % [n, c], ["Old and kind.", "Steady all day.", "Fast, and knows it."][clampi(int((pr - 90) / 40.0), 0, 2)], "Hire $2 a day", func(): if pay(2.0, "Hired %s" % n): q.own = false; q.until = int(st().d.day); st().d.horse = q; _bring(); stable())
		offer("Buy %s" % n, "", cash(pr), func(): if pay(pr, "Bought %s" % n): q.own = true; q.until = 0; st().d.horse = q; _bring(); stable(), st().d.cash >= pr, false)
func _hand_back() -> void:
	var H: Dictionary = st().d.horse; if H.own: st().money(H.price * .7, "Sold %s" % H.name)
	st().d.horse = null; if game.foot.horse: game.foot.horse.queue_free(); game.foot.horse = null
	stable()
func _bring() -> void:
	var H: Dictionary = st().d.horse; var T: Dictionary = game.world.towns.town(game.foot.here()); var w: Vector3 = game.foot.wp()
	for q in T.b: if q.m == "stable": w = q.t * Vector3(3.2, 0, 11.5); H.yaw = q.t.basis.get_euler().y + PI / 2
	H.x = w.x; H.z = w.z; if not H.has("yaw"): H.yaw = 0.0
	game.foot._horse()
func hotel(nm: String) -> void:
	open("hotel", nm, "Rooms by the night"); own_row(game.foot.here(), game.foot.under[3], func(): hotel(nm)); offer("A room until morning", "A real bed, clean sheets. You wake at %s." % game.home.wake(game.home.night()), "$1", func(): if pay(1.0, "A night at the %s" % nm): room(nm))
	offer("Dinner in the dining room", "Roast, potatoes, pie and coffee on a white cloth.", "$0.50", func(): if pay(.5, "Dinner at the %s" % nm): dine(nm)); offer("A hot bath", "You won't know the water afterwards.", "$0.20", func(): if pay(.2, "A bath"): bath(nm), true, false)
	if game.foot.pos.length() > 700.0: offer("The mail coach back to your train", "%s, %d km." % [game.station(st().d.at).name, int(game.foot.pos.length() / 1000.0)], "$2", func(): if pay(2.0, "Mail coach"): coach())
	var id: String = game.foot.tf.host_of(game.foot.here(), game.foot.under[3]); if game.foot.tf.nodes.has(id): offer("Talk to %s" % (life().full(P(id)) if P(id).met else "the keeper"), "Behind the desk, and never far from it.", "Talk", func(): game.foot.with = id; game.foot.ease = 0.0; meet(id))
func room(nm: String) -> void: var p: Dictionary = game.home.place("hotel", {name = nm}); await game.home.rest(p, game.home.night())
func dine(nm: String) -> void: await game.needs.act("eat", Transform3D(Basis(), game.foot.wp()), 2.5, func(): game._pass(.8); game.needs.fill(.9, .09, .05)); game.sound.ui("cutlery2", -10.0); hotel(nm)
func bath(nm: String) -> void: await game.needs.act("wash", Transform3D(Basis(), game.foot.wp()), 2.5, func(): game._pass(.5); me().clean = 1.0; game.needs.up("mood", .08); game.needs.up("rest", .03)); hotel(nm)
func coach() -> void: ui.close(); game._fade(func(): game._pass(game.foot.pos.length() / 9000.0); game.foot._tie_up() if game.foot.horse else null; game.foot.pos = Vector2(game.foot.cab_point().x, 6.0); game.foot.gy = game.foot.floor_at(game.foot.pos)[0]; game.world.update(1.0, game.foot.wp(), 9999))
func house(t: String, q: Dictionary) -> void:
	if q.is_empty(): shut(); return
	var key := "%s/%d" % [t, int(q.i)]; var O: Dictionary = st().d.houses; var pr: float = roundf({"house0": 380.0, "house1": 620.0, "house2": 240.0, "house3": 880.0, "farm": 760.0}.get(q.m, 620.0) * clampf(.55 + life().D.t[t].good, .6, 1.4) / 10.0) * 10.0
	if O.has(key):
		var H: Dictionary = O[key]; open("house", "Your house", life().nm(t)); game.home.rows(game.home.place("house", {key = key, back = func(): house(t, q)}))
		var U := {0: ["A proper stove and coal store", 60], 1: ["Good beds, curtains and lamps", 110], 2: ["A pump and a bath", 180], 3: ["A garden and a porch swing", 240]}; if U.has(int(H.comfort)): var u: Array = U[int(H.comfort)]; offer(u[0], "Makes it a home. You rest better, and so does everyone in it.", cash(u[1]), func(): if pay(u[1], u[0]): H.comfort = int(H.comfort) + 1; house(t, q), st().d.cash >= u[1], false)
		if me().sp != "" and not P(me().sp).is_empty() and P(me().sp).t != t: offer("Make this the family home", "%s and the children move here." % P(me().sp).f, "Move in", func(): _family_to(t); house(t, q))
		me().home = key; offer("Sell it", "", cash(pr * .85), func(): _sell(key, pr * .85); house(t, q), true, false); return
	var L: Array = life().here(t).filter(func(p): return _home_of(t, p) == int(q.i)); var up: Array = L.filter(func(p): return p.j != "child")
	if up.size():
		open("house", "%s's house" % (up[0].l), life().nm(t))
		for p in L: offer(life().full(p) if p.met else ("A child" if p.j == "child" else "Someone"), "%s, %d" % [job(p).capitalize(), int(life().age(p))], "Talk", func(): visit(p.id))
	else: open("house", "Nobody lives here", life().nm(t)); text("The door sticks, the roof holds. The bank in Millbrook has the key.")
	if up.is_empty(): offer("Buy it", "A place of your own to sleep in, and to come home to.", cash(pr), func(): if pay(pr, "Bought a house in %s" % life().nm(t)): O[key] = {comfort = 0, t = t}; me().home = key; st().d.book.append([int(st().d.day), "house", "You bought a house in %s." % life().nm(t), ""]); house(t, q), st().d.cash >= pr)
func _sell(key: String, v: float) -> void:
	st().d.houses.erase(key); st().money(v, "Sold a house"); if me().home == key: me().home = ""
func _home_of(t: String, p: Dictionary) -> int:
	var ho: Array = game.world.towns.town(t).b.filter(func(q): return (q.m.begins_with("house") or q.m == "farm") and q.x < 0); var k: String = p.id; if p.sp != "" and p.sp != "me": k = p.id if p.id < p.sp else p.sp
	elif p.j == "child" and p.par.size(): var a: String = p.par[0]; if a != "me" and not P(a).is_empty(): k = P(a).sp if P(a).sp != "" and P(a).sp != "me" and P(a).sp < a else a
	return int(ho[absi(hash(k)) % ho.size()].i) if ho.size() else -1
func _family_to(t: String) -> void:
	var s := P(me().sp); s.t = t; for k in s.kid: if not P(k).is_empty() and life().age(P(k)) < 17: P(k).t = t
func visit(id: String) -> void:          # they come to the door
	var p := P(id); var f: Folk = game.foot.tf.nodes.get(id); if f == null: f = Folk.make(game.foot.tf.body(p), "idle"); game.foot.tf.add_child(f); game.foot.tf.nodes[id] = f; f.set_meta("in", false); f.set_meta("s", Vector3.ZERO); if p.j == "child": f.scale = Vector3.ONE * clampf(.62 + life().age(p) * .028, .62, 1.05)
	var q: Dictionary = game.foot.door; var B: Array = game.world.towns.B[q.m]; f.walk_to.clear(); f.sit = false; f.chat = false; f.mate = null; f.pose = "side" if f.pose in ["lap", "piano"] else f.pose; f.position = q.t * Vector3(0, 0, B[1] + .5); f.position.y = game.world.towns.feel(f.position)[0]; f.rotation.y = q.t.basis.get_euler().y; f.set_amb(1.0); f.set_meta("s", f.position); game.foot.with = id; game.foot.ease = 0.0; meet(id)
func church(t: String) -> void:
	open("church", "The church", life().nm(t)); say_as("preacher", "job_preacher1"); offer("Put something in the box", "It buys coal for whoever is short this winter.", "$2", func(): _box(t))
	for e in life().D.news.slice(0, 20):
		var s := headline(e); if e[4] == t and s != "": text(s)
func _box(t: String) -> void:
	if not pay(2.0, "Church box"): return
	life().D.t[t].u = minf(100, float(life().D.t[t].u) + 2.0); church(t)
	for p in life().here(t): p.u += .6
func market(t: String, nm: String) -> void:
	open("market", nm, "%s, %d people" % [life().nm(t), int(life().D.t[t].pop)]); own_row(t, game.foot.door, func(): market(t, nm)); var T: Dictionary = life().D.t[t]; text(["People are leaving.", "Times are hard here.", "They get by.", "Business is good.", "The place is booming."][clampi(int(T.good * 6.0), 0, 4)], D.CREAM, 24); var L := []
	for g in life().EATS.keys() + ["logs", "ore", "copper"]:
		var n: float = life()._need(t, g); var mk: float = float(life().MAKES[life().kind(t)].get(g, 0.0)); if n > .3 or mk > 0: L.append([g, n, mk, float(T.stock.get(g, 0.0)), life().price(g, t)])
	L.sort_custom(func(a, b): return a[4] > b[4])
	for e in L:
		var h: HBoxContainer = ui.hb(12); body.add_child(h); var l: Label = ui.lab(st().GOODS[e[0]].name, 22, D.CREAM, ui.F7); l.custom_minimum_size.x = 190; h.add_child(l)
		var w: Label = ui.lab(("makes %d t a day, " % int(e[2]) if e[2] > 0 else "") + "%d t in store" % int(e[3]) + (", %d days" % int(e[3] / e[1]) if e[1] > .3 and e[2] < e[1] else ""), 20, D.DIM); w.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(w)
		h.add_child(ui.lab("%d%%" % int(e[4] * 100), 22, D.GREEN if e[4] > 1.15 else (D.RED if e[4] < .8 else D.CREAM), ui.F7))
		if (has_store(t) or held(t, e[0]) > 0.0) and VALUE.has(e[0]):
			var h2: HBoxContainer = ui.hb(8); body.add_child(h2); var l2: Label = ui.lab("%s a ton. You hold %d t" % [cash(ton(e[0], t)), int(held(t, e[0]))], 20, D.BRASS if held(t, e[0]) > 0 else D.DIM); l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h2.add_child(l2)
			for q in [[-20.0, "Sell 20"], [20.0, "Buy 20"]]: var bb: Button = ui.btn(q[1], func(): trade(t, e[0], q[0]); market(t, nm), false, held(t, e[0]) > 0 if q[0] < 0 else (e[3] > 1.0 and has_store(t))); bb.custom_minimum_size = Vector2(110, 48); h2.add_child(bb)
	text("100% is the usual price.")
# ---------- owning things: a business in town, a warehouse, and trade of your own
const VALUE := {"grain": 9.0, "goods": 60.0, "tools": 110.0, "logs": 4.0, "lumber": 14.0, "coal": 3.2, "ore": 4.0, "cattle": 45.0, "fish": 50.0, "copper": 22.0, "salt": 8.0, "imports": 90.0}      # dollars a ton at the usual price
const BIZ := {"saloon": 1800.0, "store": 2400.0, "stable": 1300.0, "hotel": 3600.0, "smithy": 1100.0, "warehouse": 900.0, "sawmill": 5200.0, "mine": 11000.0, "elevator": 2600.0}
func ton(g: String, t: String) -> float: return VALUE.get(g, 10.0) * life().price(g, t)
func biz_income(t: String, m: String) -> float:       # a day, after wages
	var T: Dictionary = life().D.t[t]; var k: float = T.pop / 330.0
	match m:
		"saloon": return 26.0 * k * (T.good * 1.7 - .25)
		"store": return 34.0 * k * (T.good * 1.6 - .2) * (.2 if T.short == "goods" else 1.0)
		"stable": return 15.0 * k * (.4 + T.good)
		"hotel": return 46.0 * k * (T.good * 1.7 - .35) * (1.0 if life().rail.has(t) else .3)
		"smithy": return 14.0 * k * (.3 + T.good) * (.5 if T.short in ["coal", "tools"] else 1.0)
		"sawmill", "mine": return float(T.made) * (95.0 if m == "sawmill" else 190.0) * (T.good * 1.9 - .45)
		"elevator": return 30.0 * k * T.good
	return 0.0
func own_row(t: String, q, back: Callable) -> void:       # the line on every page of a place that can be bought
	if q == null or q.is_empty() or not BIZ.has(q.m): return
	var k := "%s/%d" % [t, int(q.i)]; var O: Dictionary = st().d.biz; var pr: float = roundf(BIZ[q.m] * clampf(.5 + life().D.t[t].good, .6, 1.5) / 50.0) * 50.0; var inc := biz_income(t, q.m); var what := "About %s a day after wages, as things are now." % cash(roundf(inc)) if q.m != "warehouse" else "Room for 400 tons of your own goods. Buy when it's cheap, sell when it's short."
	if O.has(k): offer("This is yours", what if q.m == "warehouse" else what + " It has made you %s." % cash(roundf(O[k].earned)), "Sell %s" % cash(pr * .85), func(): O.erase(k); st().money(pr * .85, "Sold the %s in %s" % [q.m, life().nm(t)]); back.call(), true, false)
	else: offer("Buy the %s" % q.m, what, cash(pr), func(): if pay(pr, "Bought the %s in %s" % [q.m, life().nm(t)]): O[k] = {m = q.m, t = t, earned = 0.0}; st().d.book.append([int(st().d.day), "biz", "You bought the %s in %s." % [q.m, life().nm(t)], ""]); back.call(), st().d.cash >= pr, false)
func has_store(t: String) -> bool: return st().d.biz.values().any(func(b): return b.t == t and b.m in ["warehouse", "elevator"])
func held(t: String, g := "") -> float:
	var S: Dictionary = st().d.stock.get(t, {}); if g != "": return float(S.get(g, 0.0))
	var a := 0.0; for k in S: a += float(S[k])
	return a
func trade(t: String, g: String, tons: float) -> void:       # positive buys from the town, negative sells to it. The price moves as you go
	var S: Dictionary = st().d.stock.get(t, {}); var p := ton(g, t)
	if tons > 0:
		tons = minf(tons, float(life().D.t[t].stock.get(g, 0.0))); if tons < 1.0: ui.toast("There's none to buy"); return
		if held(t) + tons > 400.0: ui.toast("Your warehouse is full"); return
		if not pay(tons * p * 1.05, "%d t of %s" % [int(tons), st().GOODS[g].name.to_lower()]): return
		life().take(g, t, tons); S[g] = held(t, g) + tons
	else:
		tons = minf(-tons, held(t, g)); if tons <= 0.0: return
		life().deliver(g, t, tons); st().money(tons * (p + ton(g, t)) * .5 * .97, "Sold %d t of %s" % [int(tons), st().GOODS[g].name.to_lower()]); game.sound.ui("coin", -9.0); S[g] = held(t, g) - tons; if S[g] < .5: S.erase(g)
	st().d.stock[t] = S
# ---------- fishing
var fish_t := 0.0
func fish() -> void:
	open("fish", "Fishing", "Pull when she bites", "Pack up"); text("The line lies still. You can hear the water, and nothing else.", D.CREAM, 24); var b: Button = ui.btn("Wait for it", func(): _strike()); b.custom_minimum_size.y = 120; body.add_child(b); fish_t = 0.0
	await ui.get_tree().create_timer(randf_range(2.5, 8.0)).timeout; if cur != "fish" or not is_instance_valid(b): return
	fish_t = Time.get_ticks_msec(); b.text = "Pull!"; b.add_theme_stylebox_override("normal", ui.box(D.EMBER, 12)); Input.vibrate_handheld(120); game.sound.ui("clack0", -8.0)
	await ui.get_tree().create_timer(1.1).timeout; if cur == "fish" and is_instance_valid(b) and fish_t > 0.0: _fished("It got away. It's still laughing.")
func _strike() -> void:
	if fish_t <= 0.0: _fished("Too early. You pulled the hook right out of its mouth."); return
	var k := randf(); fish_t = 0.0; game.needs.add(st().d.grub, "fish", 3 if k >= .9 else 1); me().mood = minf(1.0, me().mood + .05); _fished(["A small one. It counts.", "A good trout. Supper is settled.", "A big one! People will not believe you."][0 if k < .45 else (1 if k < .9 else 2)])
func _fished(t: String) -> void:
	game._pass(.4); open("fishd", "Fishing", "%d fish in your bag" % game.needs.count(st().d.grub, "fish"), "Pack up"); text(t, D.CREAM, 26); body.add_child(ui.btn("Throw the line again", fish, true)); if game.needs.count(st().d.grub, "fish") > 0: body.add_child(ui.btn("Eat one by the water", func(): game.needs.take(st().d.grub, "fish"); game.needs.fill(.5, .05, .03); _fished("Salt would have helped. It's still the best thing you've eaten this week.")))
# ---------- the engine works: choose a type, shape her, and wait while she is built
const ENG := [["ten", 5200.0, 4, "Big wheels and a long stride. Runs fast and light on coal. Slips on steep, wet rail with a heavy train."], ["loco", 3900.0, 3, "Eight driving wheels. Does everything well and nothing best. The engine you know, new."], ["deca", 6900.0, 6, "Ten small wheels, a huge boiler. Pulls half as much again up a mountain. Slow, thirsty, and nothing moves her once she's in a hurry to stop."]]
const FIT := [["press", "Boiler pressure", ["150 psi", "170 psi, +$420", "195 psi, +$1,300"], [0.0, 420.0, 1300.0]], ["tend", "Tender", ["Standard", "Long-run tender, +$380"], [0.0, 380.0]], ["steam", "Steam", ["Ordinary", "Superheated, +$900"], [0.0, 900.0]]]
var want := {k = 0, press = 0, tend = 0, steam = 0, liv = 3, nm = 0}
const ENAMES := ["Meridian", "Clementine", "Iron Duke", "Evening Star", "Constance", "Old Thunder", "Marigold", "Pathfinder", "Queen of the Pass", "Sarah Jane"]
func works() -> void:
	game.first("f_works")
	var t: String = game.foot.here(); var d: Dictionary = st().d; var O = d.get("order"); open("works", "Engine works", "Built to order in %s" % life().nm(t)); var S = load("res://game/steam.gd")
	if O != null:
		var q: Dictionary = S.TYPES[O.eng]; var left: int = int(O.ready) - int(d.day)
		text("%s, a %s %s." % [O.name, q.name, q.wheels], D.CREAM, 26)
		if O.at != t: text("She's being built in %s." % life().nm(O.at)); return
		if left > 0: text(["The boiler is in the shop. Riveters start at six.", "She has wheels. She has no idea what for, yet.", "They're setting the valves. Ready tomorrow."][clampi(3 - left, 0, 2)] + " %d %s to go." % [left, "day" if left == 1 else "days"], D.CREAM); return
		text("She's on the track outside, painted and in steam. Nobody has ever driven her."); offer("Take her out", ("%s goes to your other engines and stays at %s." % [d.get("ename", "Your engine"), life().nm(d.at)]) if d.own else "She's yours. You'll run your own company now.", "Pay " + cash(O.due), _collect, d.cash >= O.due); return
	for i in ENG.size():
		var q: Dictionary = S.TYPES[ENG[i][0]]; offer("%s, %s" % [q.name, q.wheels], ENG[i][3], cash(ENG[i][1]), func(): want.k = i; works(), true, want.k == i)
	var pr: float = ENG[want.k][1]
	for f in FIT:
		pr += f[3][want[f[0]]]; offer(f[1], f[2][want[f[0]]], "Change", func(): want[f[0]] = (want[f[0]] + 1) % f[2].size(); works(), true, false)
	var h: HBoxContainer = ui.hb(10); body.add_child(h); var pl: Label = ui.lab("Paint", 24, D.CREAM, ui.F7); pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(pl)
	for i in game.LIVERY.size(): var b := Button.new(); b.custom_minimum_size = Vector2(62, 54); b.add_theme_stylebox_override("normal", ui.box(game.LIVERY[i].linear_to_srgb().lightened(.08), 10, 4 if want.liv == i else 1, D.CREAM if want.liv == i else D.LINE)); b.pressed.connect(func(): want.liv = i; works()); h.add_child(b)
	offer("Name: %s" % ENAMES[want.nm], "It goes on a brass plate.", "Another", func(): want.nm = (want.nm + 1) % ENAMES.size(); works(), true, false)
	offer("Order her, %s" % cash(pr), "Half now, half when you take her out. About %d days." % ENG[want.k][2], "Pay " + cash(pr * .5), func(): if pay(pr * .5, "Engine ordered in %s" % life().nm(t)): d.order = {eng = ENG[want.k][0], press = want.press, tend = want.tend, steam = want.steam, liv = want.liv, name = ENAMES[want.nm], ready = int(d.day) + ENG[want.k][2], at = t, due = pr * .5}; d.book.append([int(d.day), "engine", "You ordered %s." % ENAMES[want.nm], ""]); game.sound.ui("coin", -4); game._keep(); works(), d.cash >= pr * .5)
	if d.cash < pr * .5: text("Half of her is %s. You have %s." % [cash(pr * .5), cash(d.cash)])
func _collect() -> void:
	var d: Dictionary = st().d; var O: Dictionary = d.order; if not pay(O.due, "Collected %s" % O.name): return
	game._keep(); if d.own: d.fleet.append(_parked())
	d.own = true; d.eng = O.eng; d.ename = O.name; d.ups = (["tubes"] if O.press >= 1 else []) + (["high"] if O.press == 2 else []) + (["tender"] if O.tend else []) + (["super"] if O.steam else []); for k in d.parts: d.parts[k] = 1.0
	d.livery = O.liv; d.at = O.at; d.oil = 1.0; d.order = null; d.coal = 5000.0; d.water = 19000.0; d.credit = maxf(d.credit, 3000.0); _climb("You took %s out of the works." % O.name)
func _parked() -> Dictionary:       # the engine you leave behind joins the others
	var d: Dictionary = st().d; var c := 0.0; for k in d.parts: c += float(d.parts[k]) / d.parts.size()
	return {name = d.get("ename", "Old Faithful"), eng = d.get("eng", "loco"), ups = d.ups.duplicate(), cond = c, at = d.at, livery = int(d.livery), crew = "", on = false, a = d.at, b = "millbrook", trips = 0, earned = 0.0}
func swap(e: Dictionary) -> void:     # climb onto another engine of yours that stands here
	var d: Dictionary = st().d; game._keep(); var mine := _parked(); mine.trips = e.trips; d.fleet[d.fleet.find(e)] = mine; d.eng = e.get("eng", "loco"); d.ename = e.name; d.ups = e.get("ups", []); d.livery = e.livery; for k in d.parts: d.parts[k] = clampf(e.cond, .05, 1.0)
	_climb("")
func _climb(line: String) -> void:
	var d: Dictionary = st().d; var s = game.tr.steam; st().apply(s); s.broken = false; s.fault = ""; s.fire = 170.0; s.psi = 125.0; s.water = .7; s.heat = .5; game.tr.livery = game.LIVERY[int(d.livery)]; if line != "": d.book.append([int(d.day), "engine", line, ""])
	st().make_jobs(game.world.reach(d.at)); st().save(); game.sound.ui("whistle_start", -6.0); ui.close(); game._fade(func(): game.foot.end(); game._stand(); game.enter_office())
# ---------- your father's engine
func shed() -> void:
	var F = st().d.get("father"); open("shed", "Rosalind", "Your father's engine"); if F == null: text("Dust, a workbench, and a lot of quiet."); return
	if F.done: text("She's out on the line now, where she belongs. The shed smells of oil again."); return
	if not F.seen: F.seen = true; say_as("smith", "shed_1"); st().d.book.append([int(st().d.day), "father", "You opened your father's shed. She was still there.", ""])
	text("He never sold her, whatever he owed. She hasn't had a fire in six years. Put her right and she's yours to drive.", D.CREAM, 23); var left := 0
	for k in SHED:
		var ok: bool = F.parts.has(k); if not ok: left += 1
		if not ok: offer(SHED[k][0], "Sully helps in the evenings. About %d hours." % int(SHED[k][2]), cash(SHED[k][1]), func(): fix(k), st().d.cash >= SHED[k][1])
		else:
			var h: HBoxContainer = ui.hb(12); body.add_child(h); var l: Label = ui.lab(SHED[k][0], 24, D.CREAM, ui.F7); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); h.add_child(ui.lab("Done", 22, D.GREEN, ui.F7))
	if left == 0: body.add_child(ui.btn("Light the fire", func(): light(), true))
func fix(k: String) -> void:
	if not pay(SHED[k][1], SHED[k][0]): return
	st().d.father.parts.append(k); game.sound.ui("clack2"); ui.close(); await game._fade(func(): game._pass(SHED[k][2])); me().rest = maxf(.1, me().rest - .2); game.needs.learn("strong", 5.0); game.needs.learn("fire", 2.0); shed()
func light() -> void:
	var d: Dictionary = st().d; d.father.done = true; game.world.towns.redo("millbrook"); d.own = true; d.eng = "loco"; d.ename = "Rosalind"; d.credit = 1500.0 + d.rep * 90.0; d.ups = []; for k in d.parts: d.parts[k] = randf_range(.74, .86)
	d.oil = .9; st().apply(game.tr.steam); game.say_line("shed_2"); st().make_jobs(game.world.info.stations); d.book.append([int(d.day), "engine", "Rosalind ran again.", ""]); game.sound.ui("whistle_start", -6.0); game._keep(); ui.close(); ui.toast("Rosalind is yours. You run your own loads now")
# ---------- notebook
func notebook(tab := "you") -> void:
	open("note", "%s %s" % [me().f, me().l], "Notebook", "Close", func(): cur = ""; ui.close()); var tabs: HBoxContainer = ui.hb(8); body.add_child(tabs)
	for q in [["you", "You"], ["people", "People"], ["news", "News"], ["book", "Family book"], ["books", "Accounts"]]: var b: Button = ui.btn(q[1], func(): (ui.office("books") if q[0] == "books" else notebook(q[0])), tab == q[0]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; tabs.add_child(b)
	match tab:
		"you":
			var m := me(); game.home.you()
			if st().d.houses.size() or m.sp != "" or m.kids.size() or st().d.biz.size() or st().d.staff.size() or st().d.get("father") != null: head("Your affairs")
			if m.sp != "" and not P(m.sp).is_empty(): text("Married to %s, in %s." % [P(m.sp).f, life().nm(P(m.sp).t)], D.CREAM, 23)
			for id in m.kids: if not P(id).is_empty(): text("%s, %d, %s in %s." % [P(id).f, int(life().age(P(id))), job(P(id)), life().nm(P(id).t)], D.CREAM, 23)
			for k in st().d.houses: text("A house in %s." % life().nm(st().d.houses[k].t))
			var F = st().d.get("father"); if F != null and not F.done: text("Your father's engine stands in the shed beside Millbrook station. %d of 6 repairs done. He left a debt of %s at the bank." % [F.parts.size(), cash(st().d.loan)], D.BRASS)
			for k in st().d.biz: text("The %s in %s, %s so far." % [st().d.biz[k].m, life().nm(st().d.biz[k].t), cash(roundf(st().d.biz[k].earned))])
			for w in st().d.staff: if not P(w.id).is_empty(): text("%s works for you, %s a day." % [life().full(P(w.id)), cash(w.wage)])
			if heirs().size():
				head("Go on as somebody else"); text("One way only. The life you leave goes on without you: you stay in the world as somebody they know.")
				for id in heirs(): _heir(id)
		"people":
			var L: Array = life().D.p.values().filter(func(p): return p.met); L.sort_custom(func(a, b): return a.u > b.u); if L.is_empty(): text("You haven't met anyone yet. Towns are full of them.")
			for p in L:
				var r: PanelContainer = ui.row(); body.add_child(r); var h: HBoxContainer = ui.hb(14); r.add_child(h); h.add_child(pic(p.m, 74)); var a: VBoxContainer = ui.vb(0); h.add_child(a); a.add_child(ui.lab(life().full(p), 25, D.CREAM, ui.F7)); a.add_child(ui.lab("%s, %d, %s.  %s" % [job(p).capitalize(), int(life().age(p)), life().nm(p.t), rel(p)], 20, D.DIM))
		"news":
			if not life().D.news.any(func(e): return headline(e) != ""): text("Nothing worth printing yet.")
			for e in life().D.news.slice(0, 24):
				var s := headline(e); if s != "": text("Day %d.  %s" % [int(e[0]), s], D.CREAM, 22)
		"book":
			var B: Array = st().d.book.duplicate(); B.reverse(); if B.is_empty(): text("The first page is empty.")
			for e in B.slice(0, 40):
				var h: HBoxContainer = ui.hb(14); body.add_child(h); if e[3] != "": h.add_child(pic(e[3], 64))
				h.add_child(ui.wrapl(ui.lab("Day %d.  %s" % [int(e[0]), e[2]], 22, D.CREAM)))
func _heir(id: String) -> void:
	var p := P(id); var go := func(): ui.confirm("Become %s?" % p.f, "You leave %s behind for good. A third of the money goes with you if you are family, a tenth if you are not. There is no way back." % me().f, "Become %s" % p.f, func(): become(id))
	offer("%s, %d" % [life().full(p), int(life().age(p))], "%s. %s in %s." % [rel(p), job(p).capitalize(), life().nm(p.t)], "Become", go, true, false)
func pic(m: String, s: float) -> TextureRect:
	var tx := TextureRect.new(); if ResourceLoader.exists("res://ui/p_%s.jpg" % m): tx.texture = load("res://ui/p_%s.jpg" % m)
	tx.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tx.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; tx.custom_minimum_size = Vector2(s, s); return tx
func heirs() -> Array: return life().D.p.values().filter(func(p): return p.met and life().age(p) >= 18.0 and life().age(p) < 60.0 and ("me" in p.par or p.u > 40 or p.sp == "me")).map(func(p): return p.id)
func become(id: String) -> void:         # the world stays; you see it through somebody else's eyes
	var d: Dictionary = st().d; var m := me(); var p := P(id); var L = life(); var fam: bool = "me" in p.par or p.sp == "me"; var share: float = maxf(0.0, d.cash) * (.34 if fam else .10); var old := {id = "", f = m.f, l = m.l, s = m.s, b = m.b, t = d.at, j = "owner" if d.own else "driver", m = m.model, c = d.cash - share, n = [.7, .6, .7, .5, .5], sk = {}, w = "rest", ws = int(d.day), mem = [], tie = {}, sp = m.sp, kid = m.kids.duplicate(), par = [], hp = m.hp, md = .6, u = maxf(45.0, p.u), met = true, from = 0, book = 0}
	L.D.n = int(L.D.n) + 1; var oid := "p%d" % int(L.D.n); old.id = oid; L.D.p[oid] = old
	for q in L.D.p.values():
		if q.id == oid: continue
		if q.sp == "me": q.sp = oid
		if q.get("love", "") == "me": q.erase("love")
		for i in q.par.size(): if q.par[i] == "me": q.par[i] = oid
		if q.u != 0.0: q.tie[oid] = q.u; old.tie[q.id] = q.u
		q.u = clampf(float(p.tie.get(q.id, 0)), -100, 100); q.met = q.id == oid or q.u != 0.0 or q.id in p.kid or q.id == p.sp or q.id in p.par
	var kids: Array = p.kid.duplicate(); d.me = {f = p.f, l = p.l, s = p.s, b = p.b, model = p.m, rest = .8, hp = p.hp, mood = p.md, sp = p.sp, kids = kids, home = "", ate = int(d.day), away = 0, son = false, food = .7, clean = .7, starve = 0.0, coat = false, sk = {"drive": 0.0}}; d.grub = []; if not fam: d.cot = {mine = false, own = false, seen = true, up = [], food = [], fire = -1.0, t = "millbrook"}; game.home.dress()
	for q in L.D.p.values():
		if q.sp == id: q.sp = "me"; q.u = maxf(q.u, 60)
		for i in q.par.size(): if q.par[i] == id: q.par[i] = "me"
		q.tie.erase(id)
	L.D.p.erase(id); var home: Dictionary = {}; if fam and m.home != "" and d.houses.has(m.home): home[m.home] = d.houses[m.home]; d.me.home = m.home
	if not fam: d.own = false; d.loan = 0.0; d.fleet = []; d.crew = []; d.staff = []; d.contract = null; d.cars = {"third": 0, "second": 0, "first": 0}; d.father = null; d.horse = null
	d.houses = home if fam else {}; d.cash = share + maxf(0.0, p.c); d.me.job = p.j; d.book.append([int(d.day), "new", "The story goes on with %s %s." % [p.f, p.l], p.m]); st().apply(game.tr.steam); st().make_jobs(game.world.info.stations); game.traffic.sync(); game.foot.tf.vi_key = ""; game.foot.tf.pi_key = ""; game._keep(); ui.close(); game._fade(func(): game._stand(); game.enter_office())

func map() -> void: cur = "map"; ui._open("map"); var m: Control = load("res://game/map.gd").new(); ui.root.add_child(m); m.open(game)
func sleep(_q := .9) -> void: await game.home.rest(game.home.place("hotel"), game.home.night())
