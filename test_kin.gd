extends Node
# Marries, waits for children, buys a business, trades, then goes on as the grown child. No drawing.
var g
func _ready():
	g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await get_tree().process_frame
	g.st.path = "user://test_kin.json"; seed(4); g.start(true, true); await get_tree().create_timer(2.0).timeout; var L = g.st.life; var w := ""
	for P in L.D.p.values(): if P.s == "f" and P.sp == "" and L.age(P) > 19 and L.age(P) < 28 and P.t == "millbrook": w = P.id; break
	if w == "": w = L._person("millbrook", 22.0, "f")
	print("she is ", L.full(L.D.p[w]), " chem ", g.pages.chem(L.D.p[w])); g.pages.pid = w; g.pages.meet(w); g.pages.talk("mind"); g.pages.talk("father"); print("father told ", g.st.d.father.told)
	print("ambition ", L.D.p[w].n[0]); L.D.p[w].n[0] = .5; L.D.p[w].love = "me"; L.D.p[w].u = 80.0; g.pages.person(); g.pages.marry(); print("married: ", g.st.d.me.sp, " ", L.D.p[w].l); g.foot.leave()
	g.st.d.cash = 9000.0; g.foot.pos = Vector2(0, 62); g.world.update(1.0, g.foot.wp(), 9999); var T: Dictionary = g.world.towns.town("millbrook")
	for q in T.b: if q.m == "saloon": g.foot.under = [0, false, true, q]; g.pages.saloon("x"); g.st.d.biz["millbrook/%d" % int(q.i)] = {m = "saloon", t = "millbrook", earned = 0.0}; break
	g.st.d.biz["w"] = {m = "warehouse", t = "millbrook", earned = 0.0}; print("saloon a day ", g.pages.biz_income("millbrook", "saloon"), " mine highcrag ", g.pages.biz_income("highcrag", "mine"), " sawmill ", g.pages.biz_income("pinegate", "sawmill"))
	for i in 3: g.pages.trade("millbrook", "grain", 20.0)
	print("held ", g.st.d.stock, " cash ", g.st.d.cash, " price now ", L.price("grain", "millbrook")); g.pages.trade("millbrook", "grain", -30.0); print("after sale ", g.st.d.stock, " ", g.st.d.cash)
	for q in T.b: if q.m == "house0" or q.m == "house1": g.pages.house("millbrook", q); g.st.d.houses["millbrook/%d" % int(q.i)] = {comfort = 1, t = "millbrook"}; g.pages.house("millbrook", q); break
	g.pages.notebook(); g.pages.notebook("people"); g.pages.notebook("book"); g.pages.market("millbrook", "x"); g.pages.stable(); g.pages.store("s"); g.pages.hotel("h"); g.pages.church("millbrook"); g.pages.cards(2.0); g.pages.show_cards(); g.pages.rumour(); g.ui.close()
	var t0 := Time.get_ticks_msec()
	for d in 130:
		g.st.d.day = int(g.st.d.day); g.world.day += 1; g.st.d.day = g.world.day - 1; g.st.new_day(); g.st.d.day = g.world.day; g.st.d.me.ate = g.st.d.day; if g.st.d.cash < 100: g.st.d.cash = 500.0
		if d % 26 == 25: print("day ", g.st.d.day, " me ", int(g.pages.age()), " kids ", g.st.d.me.kids.map(func(k): return "%s %d %s" % [L.D.p[k].f, int(L.age(L.D.p[k])), L.D.p[k].j]), " wife u ", int(L.D.p[g.st.d.me.sp].u) if g.st.d.me.sp != "" else -1, " cash ", int(g.st.d.cash), " saloon ", g.st.d.biz.values()[0].earned)
	print("ms a day ", (Time.get_ticks_msec() - t0) / 130.0, " save kB ", JSON.stringify(g.st.d).length() / 1024); g.st.save(); print("load ", g.st.load_()); g.st.begin_life(); L = g.st.life; print("after load age ", g.pages.age(), " people ", L.D.p.size())
	var H: Array = g.pages.heirs(); print("heirs ", H.map(func(k): return "%s %d %s" % [L.D.p[k].f, int(L.age(L.D.p[k])), g.pages.rel(L.D.p[k])])); var k: String = ""; for h in H: if "me" in L.D.p[h].par: k = h
	if k != "": g.pages.become(k); await get_tree().create_timer(3.0).timeout; print("now ", g.st.d.me.f, " ", g.st.d.me.l, " ", int(g.pages.age()), " cash ", int(g.st.d.cash), " own ", g.st.d.own, " father ", L.D.p.values().filter(func(p): return p.f == "Jack" and p.l == "Harlan").map(func(p): return [p.j, int(L.age(p)), p.u, p.kid])); g.pages.notebook(); for d in 5: g.world.day += 1; g.st.d.day = g.world.day - 1; g.st.new_day(); g.st.d.day = g.world.day
	print("DONE"); get_tree().quit()
