extends RefCounted
# Company books: money, loan, market, jobs, upgrades. Pure data, saved as JSON.
const GOODS := {
	"grain": {name = "Grain", car = "boxcar", t = 22.0, rate = .74, from = ["millbrook"], season = [.95, .9, 1.35, 1.05]},
	"goods": {name = "Shop goods", car = "boxcar", t = 14.0, rate = 1.10, from = ["millbrook"], season = [1.0, 1.0, 1.05, 1.2]},
	"tools": {name = "Machinery", car = "flat", t = 18.0, rate = 1.05, from = ["millbrook"], season = [1.15, 1.0, .95, .95]},
	"logs": {name = "Logs", car = "flat", t = 26.0, rate = .72, from = ["pinegate"], season = [1.0, 1.05, 1.0, 1.1]},
	"lumber": {name = "Sawn lumber", car = "boxcar", t = 20.0, rate = .86, from = ["pinegate"], season = [1.25, 1.15, 1.0, .8]},
	"coal": {name = "Coal", car = "hopper", t = 32.0, rate = .44, from = ["highcrag"], season = [.9, .8, 1.1, 1.5]},
	"ore": {name = "Iron ore", car = "hopper", t = 36.0, rate = .46, from = ["highcrag"], season = [1.05, 1.05, 1.0, .95]},
	"cattle": {name = "Cattle", car = "boxcar", t = 12.0, rate = 1.25, from = [], season = [.95, 1.0, 1.25, .9]},
	"fish": {name = "Salted fish", car = "boxcar", t = 11.0, rate = 1.30, from = [], season = [1.0, .95, 1.0, 1.2]},
	"copper": {name = "Copper ore", car = "hopper", t = 34.0, rate = .58, from = [], season = [1.0, 1.0, 1.0, 1.0]},
	"salt": {name = "Salt", car = "boxcar", t = 20.0, rate = .70, from = [], season = [.95, 1.15, 1.2, .9]},
	"imports": {name = "Goods from overseas", car = "boxcar", t = 14.0, rate = 1.25, from = [], season = [1.0, 1.0, 1.05, 1.25]},
	"mail": {name = "Mail", car = "boxcar", t = 5.0, rate = 3.0, from = ["millbrook", "pinegate", "highcrag"], season = [1.0, 1.0, 1.0, 1.4]},
	"people": {name = "Passengers", car = "coach", t = 5.0, rate = 6.4, from = ["millbrook", "pinegate", "highcrag"], season = [1.1, 1.45, 1.0, .85]}}
# what each kind of place sends out, and what it is always short of
const OUT := {"farm": ["grain", "goods", "tools"], "wood": ["logs", "lumber"], "coal": ["coal", "ore"], "ore": ["ore"], "copper": ["copper"], "salt": ["salt"], "oil": ["goods"], "grain": ["grain"], "cattle": ["cattle"], "fish": ["fish"], "port": ["imports", "tools", "fish"], "market": ["goods", "tools", "grain"], "rest": ["goods", "lumber"]}
const NEED := {"port": ["grain", "lumber", "copper", "ore", "cattle", "coal", "salt"], "market": ["lumber", "coal", "cattle", "imports", "salt", "fish"], "farm": ["tools", "lumber", "coal", "imports"], "wood": ["tools", "grain", "cattle", "goods"], "coal": ["lumber", "grain", "cattle", "tools", "logs"], "ore": ["coal", "grain", "lumber", "cattle"], "copper": ["coal", "lumber", "grain", "fish"], "salt": ["lumber", "grain", "goods"], "oil": ["lumber", "tools", "grain"], "grain": ["tools", "lumber", "coal", "goods"], "cattle": ["salt", "lumber", "tools", "grain"], "fish": ["salt", "lumber", "goods"], "rest": ["fish", "cattle", "imports", "coal"]}
static var kind_of := {}         # place -> what it lives from, filled in by the world
func out(id: String) -> Array: return OUT.get(kind_of.get(id, "farm"), ["goods"]).filter(func(g): return not d.get("shut", {}).has(id + g))
func mk(g: String, t: String) -> float:
	if life != null: return life.price(g, t)
	if not d.market.has(g): d.market[g] = {}
	if not d.market[g].has(t): d.market[g][t] = 1.12 if NEED.get(kind_of.get(t, "farm"), []).has(g) else .92
	return float(d.market[g][t])
const UP := [
	{id = "sand", name = "Bigger sandbox", cost = 180, what = "Twice the sand, for wet rails and steep starts."},
	{id = "brake", name = "Air brake overhaul", cost = 420, what = "25% stronger brakes. You can brake later and run faster downhill."},
	{id = "tubes", name = "New boiler tubes", cost = 650, what = "Raises boiler pressure to 170 psi. More pull at every speed."},
	{id = "grate", name = "Wide firebox grate", cost = 900, what = "Burns 25% more coal at once, so steam keeps up on long climbs."},
	{id = "super", name = "Superheater", cost = 1250, need = "tubes", what = "Dry, hot steam. 14% more pull from the same coal."},
	{id = "tender", name = "Long-range tender", cost = 700, what = "Carries 60% more water and coal."},
	{id = "high", name = "High-pressure boiler", cost = 2400, need = "super", what = "195 psi. Turns her into a true mountain engine."}]
var path := "user://save.json"      # tests use their own file, never the player's
var d := {}
var biz_income: Callable
var life = null              # the living country
static var places: Array = []
static var railed: Array = []
func begin_life() -> void:
	if places.is_empty(): return
	life = load("res://game/life.gd").new(); life.setup(places, railed + d.lines.map(func(l): return l.stops.map(func(q): return q.id)).reduce(func(a, b): return a + b, []))
	if d.life.is_empty(): d.life = life.fresh(); d.life.day = d.day
	else: life.D = d.life; life.mend()
func fresh() -> void:
	d = {v = 1, cash = 600.0, loan = 2400.0, credit = 3900.0, day = 1, hour = 7.6, at = "millbrook", rep = 10.0, parts = {"boiler": .80, "pipes": .64, "valves": .68, "bearings": .72, "wheels": .82, "brakes": .80}, oil = .7, own = true, insured = false, tom_back = 0, loadkm = 0.0, coal = 2400.0, water = 8500.0, sand = 1.0, ups = [], coaches = 0, cars = {"third": 0, "second": 0, "first": 0}, fares = {"third": 1.0, "second": 1.0, "first": 1.0}, trust = 50.0, fireman = false, livery = 0, market = {}, trips = 0, km = 0.0, earned = 0.0, tut = 0, said = {}, log = [], job = null, jobs = [], contract = null, offer = null, met = {}, last_done = "", fleet = [], crew = [], looking = [], looked = 0, couple = -1, news = [], hist = [], quality = 1, stats = {best = 0.0}}
	d.merge({life = {}, me = {f = "Jack", l = "Harlan", s = "m", b = 1.0 - 21.0 * 4.8, model = "hero", rest = .9, hp = 1.0, mood = .7, sp = "", kids = [], home = "", ate = 1, away = 0, son = true, food = .78, clean = .7, starve = 0.0, coat = false, sk = {}}, grub = [["bread", 1, 1], ["apple", 2, 1]], cot = {}, bag = {}, houses = {}, staff = [], book = [], horse = null, father = null, lines = [], stakes = [], biz = {}, stock = {}}, true)
	for g in GOODS: d.market[g] = {"millbrook": 1.0, "pinegate": 1.0, "highcrag": 1.0} if not GOODS[g].from.is_empty() else {}
func has_save() -> bool: return FileAccess.file_exists(path)
func load_() -> bool:
	if not has_save(): return false
	var raw := FileAccess.get_file_as_bytes(path); var j = JSON.parse_string(raw.get_string_from_utf8()) if raw.size() > 0 and raw[0] == 123 else bytes_to_var(raw); if typeof(j) != TYPE_DICTIONARY or not j.has("cash"): return false
	fresh(); var F := d.duplicate(true); for k in j: d[k] = j[k]
	for k in ["parts", "cars", "fares", "me", "stats"]:       # what older games did not write down yet
		if d[k] is Dictionary: d[k].merge(F[k])
		else: d[k] = F[k]
	if d.father is Dictionary: d.father.merge({told = [], parts = [], seen = false, done = false})
	if j.has("cond") and not j.has("parts"): for k in d.parts: d.parts[k] = clampf(float(j.cond) + randf_range(-.08, .08), .1, 1.0)
	d.erase("cond")
	if int(d.coaches) > 0 and coaches() == 0: d.cars.third = int(d.coaches)
	var old: Array = d.jobs.duplicate(); if d.job != null: old.append(d.job)
	for q in old: if q.g == "people" and not q.has("pax"): q.pax = {n = 40, seats = 56, third = 40, second = 0, first = 0, pay = q.pay}; q.stops = []
	for g in GOODS: if not d.market.has(g): d.market[g] = {}
	return true
func save() -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE); if f == null: return
	f.store_buffer(var_to_bytes(d)); f.close(); DirAccess.rename_absolute(path + ".tmp", path)
func has(u: String) -> bool: return d.ups.has(u)
func apply(st) -> void:
	st.become(d.get("eng", "loco")); st.care = .75 if d.me.get("gift", "") == "engines" else 1.0
	for k in d.parts: st.parts[k] = float(d.parts[k])
	st.oil = float(d.oil); st.max_psi = 195.0 if has("high") else (170.0 if has("tubes") else 150.0); st.grate = 1.25 if has("grate") else 1.0; st.cyl = 1.14 if has("super") else 1.0; st.brake_k = 1.25 if has("brake") else 1.0; st.water_cap = 19000.0 if has("tender") else 12000.0; st.coal_cap = 5000.0 if has("tender") else 3000.0
	st.tender_coal = minf(d.coal, st.coal_cap); st.tender_water = minf(d.water, st.water_cap); st.sand_left = d.sand
const FIRST := ["Walt", "Eli", "Henry", "Joe", "Silas", "Martin", "Clara", "Otto", "Ben", "Ruth", "Amon", "Peter", "Nell", "Gus"]
const LAST := ["Harker", "Boyle", "Lindgren", "Moss", "Tanner", "Quill", "Rourke", "Vance", "Abbott", "Dunn", "Keller", "Shaw"]
func crew(id: String) -> Dictionary:
	for c in d.crew: if c.id == id: return c
	return {id = "", name = "Nobody", skill = .5, care = .5, wage = 0, trips = 0}
func look_for_drivers() -> void:      # who is asking for work today
	if int(d.looked) == int(d.day): return
	d.looked = int(d.day); d.looking = []
	for i in 3: var sk := randf_range(.25, .95); var ca := randf_range(.25, .95); d.looking.append({id = "%d_%d_%d" % [int(d.day), i, randi() % 999], name = "%s %s" % [FIRST[randi() % FIRST.size()], LAST[randi() % LAST.size()]], skill = sk, care = ca, wage = int(roundf(7.0 + sk * 9.0 + ca * 7.0 + randf_range(-2, 2))), trips = 0})
func fleet_job(e: Dictionary, here: Dictionary, to: Dictionary, _a: String) -> Dictionary:
	var c := crew(e.crew); var pool := []; pool = out(here.id)
	var best: String = pool[0]; var bv := -1.0
	for g in pool: var v: float = GOODS[g].rate * GOODS[g].t * price(g, to.id) * randf_range(.9, 1.1); if v > bv: bv = v; best = g
	var r := RandomNumberGenerator.new(); r.randomize(); var j := _job(best, here, to, r); var lim: float = 150.0 * lerpf(.75, 1.05, e.cond) * lerpf(.8, 1.05, c.skill); var n := clampi(int(lim / (GOODS[best].t + 14.0)) if j.up else 4, 1, 5); j.pay = roundf(j.pay * n / maxf(j.cars, 1.0) / 5.0) * 5.0; j.cars = n; return j
func second_pull(i: int) -> float: return .85 * {"ten": .8, "deca": 1.35}.get(d.fleet[i].get("eng", "loco") if i >= 0 and i < d.fleet.size() else "", 1.0) * lerpf(.75, 1.0, float(d.fleet[i].cond)) if i >= 0 and i < d.fleet.size() else 0.0
func can_couple() -> int:             # an engine of yours standing here without work
	for i in d.fleet.size(): if d.fleet[i].at == d.at and not (d.fleet[i].on and d.fleet[i].crew != ""): return i
	return -1
func note(t: String) -> void: d.news.push_front([int(d.day), t]); if d.news.size() > 12: d.news.resize(12)
# ---------- passengers
const CLASS := {"third": {name = "Third class", seats = 56, fare = .32, cost = 980, base = .74, el = .85}, "second": {name = "Second class", seats = 44, fare = .55, cost = 1290, base = .62, el = .75}, "first": {name = "First class", seats = 24, fare = 1.10, cost = 1900, base = .42, el = .55}}
func coaches() -> int: return int(d.cars.third) + int(d.cars.second) + int(d.cars.first)
func fill(c: String) -> float:         # how full a class gets at your ticket price
	var C: Dictionary = CLASS[c]; var f: float = C.base * (1.0 + C.el * (1.0 - float(d.fares[c])) * 1.35) * lerpf(.62, 1.30, d.trust / 100.0) * float(GOODS["people"].season[season()]) * (.8 if d.hour > 21.0 or d.hour < 5.5 else 1.0); return clampf(f, 0.0, 1.0)
func tickets(km: float, share := 1.0) -> Dictionary:      # who buys, and what they pay
	var o := {pay = 0.0, n = 0, seats = 0}
	for c in CLASS: var s: int = int(d.cars[c]) * int(CLASS[c].seats); var k := int(s * clampf(fill(c) * randf_range(.88, 1.10), 0.0, 1.0) * share); o[c] = k; o.n += k; o.seats += s; o.pay += k * CLASS[c].fare * km * float(d.fares[c])
	return o
func pull_limit() -> int: # honest estimate of tonnes she can lift to Highcrag
	var p: float = (195.0 if has("high") else (170.0 if has("tubes") else 150.0)) * (1.14 if has("super") else 1.0) * lerpf(.74, 1.0, d.parts.valves) * lerpf(.86, 1.0, d.parts.pipes) * lerpf(.9, 1.0, d.parts.wheels) * 1.09 * (1.10 if has("grate") else 1.0); return int((p * 1.12 - 6.0) * {"ten": .82, "deca": 1.42}.get(d.get("eng", "loco"), 1.0))
func season() -> int: return int((int(d.day) - 1) / 6) % 4
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
func price(g: String, to: String) -> float: return mk(g, to) * (float(GOODS[g].season[season()]) if life == null or g in ["mail", "people"] else 1.0)
func arrow(g: String, to: String) -> int: var p := price(g, to); return 1 if p > 1.08 else (-1 if p < .92 else 0)
func why(g: String, to: String) -> String:
	var m: float = mk(g, to); var s: float = GOODS[g].season[season()]; var a := []
	if m < .92: a.append("They have plenty in stock")
	elif m > 1.08: a.append("They are running short")
	if s > 1.08: a.append("%s demand is high" % SEASONS[season()])
	elif s < .92: a.append("%s demand is low" % SEASONS[season()])
	return ". ".join(a) + "." if a.size() else "Normal price today."
func make_jobs(st: Array, seedv := -1) -> void:
	var r := RandomNumberGenerator.new(); if seedv >= 0: r.seed = seedv
	else: r.randomize()
	d.jobs = []; var here := {}; var others := []
	for q in st: if q.id == d.at: here = q
	for q in st: if q.id != d.at: others.append(q)
	var pool := []; pool = out(d.at); pool.append("mail")
	var used := {}; var tries := 0
	while d.jobs.size() < 4 and tries < 40:
		tries += 1; var g: String = pool[r.randi() % pool.size()]; var to: Dictionary = _far(others, here, r, d.jobs.size() < 2, g); if used.has(g + to.id): continue
		used[g + to.id] = true; d.jobs.append(_job(g, here, to, r))
	if coaches() > 0:
		var L := others.duplicate(); L.sort_custom(func(a, b): return absf(a.s - here.s) < absf(b.s - here.s))
		for to in L.slice(0, 4):
			var j := _job("people", here, to, r); j.cars = coaches(); var via := []
			for q in st: if q.get("route", "main") == to.get("route", "main") and q.s > minf(here.s, to.s) + 10.0 and q.s < maxf(here.s, to.s) - 10.0: via.append(q.id)
			var tk := tickets(j.km); j.pax = tk; j.stops = via; j.pay = roundf(tk.pay * (1.0 if d.get("own", true) else .27)); j.bonus = roundf(j.pay * .15 / 5.0) * 5.0; j.mins += 3 * via.size(); d.jobs.insert(0, j)
	d.jobs.sort_custom(func(a, b): return a.cars * a.t < b.cars * b.t)
	var c = d.get("contract")
	if c != null and c.from == d.at:       # the next load of a signed contract waits here, at the agreed price
		for q in others: if q.id == c.to: var j := _job(c.g, here, q, r); j.cars = c.cars; j.pay = c.pay; j.bonus = 0.0; j.contract = true; j.mins = int(j.mins * 1.25); d.jobs.push_front(j)
func _far(others: Array, here: Dictionary, r: RandomNumberGenerator, near: bool, g := "") -> Dictionary:     # mostly the neighbours, sometimes the other end of the country
	var L := others.duplicate(); if life != null and g != "" and g != "mail": var U := L.filter(func(q): return life._need(q.id, g) > .4 and price(g, q.id) > .7); if U.size(): L = U
	L.sort_custom(func(a, b): return absf(a.s - here.s) < absf(b.s - here.s)); return L[r.randi() % (mini(3, L.size()) if near else L.size())]
func own_job(g: String, tons: float, here: Dictionary, to: Dictionary) -> Dictionary:      # your own goods on your own train: no freight, but the load is yours to sell
	var r := RandomNumberGenerator.new(); r.randomize(); var j := _job(g, here, to, r); j.cars = clampi(int(ceilf(tons / j.t)), 1, 7); j.t = minf(j.t, tons / j.cars); j.pay = 0.0; j.bonus = 0.0; j.mine = true; j.mins = int(j.mins * 1.4); return j
func make_people(st: Array) -> void:      # new ticket prices, new sales
	d.jobs = d.jobs.filter(func(j): return j.g != "people"); var keep: Array = d.jobs; make_jobs(st); d.jobs = d.jobs.filter(func(j): return j.g == "people") + keep
func make_offer(st: Array) -> void:      # a shipper wants a run of loads
	var r := RandomNumberGenerator.new(); r.randomize(); var here := {}; var others := []
	for q in st: if q.id == d.at: here = q
	for q in st: if q.id != d.at: others.append(q)
	var pool := []; pool = out(d.at)
	var g: String = pool[r.randi() % pool.size()]; var to: Dictionary = _far(others, here, r, true, g); var j := _job(g, here, to, r); var lim := float(pull_limit()); var tare := 13.0
	j.cars = clampi(int(lim * .82 / (j.t + tare)), 1, 5) if j.up else clampi(int(j.cars), 2, 6); var n := r.randi_range(3, 4 + int(d.rep / 25.0)); var one: float = (45.0 + GOODS[g].rate * j.t * j.cars * j.km * .56) * (1.18 if j.up else 1.0)
	d.offer = {g = g, from = here.id, to = to.id, toname = to.name, fromname = here.name, cars = j.cars, n = n, done = 0, pay = roundf(one * r.randf_range(1.0, 1.12) / 5.0) * 5.0, days = n + r.randi_range(1, 2), adv = 0.0, patience = 3, day = int(d.day), asked = {}}
func _job(g: String, a: Dictionary, b: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var up: bool = b.s > a.s; var km: float = absf(b.s - a.s) / 1000.0; var top := 2 + int(d.rep / 18.0) + (0 if up else 1); var cars := r.randi_range(2, clampi(top + 1, 3, 7)); if g == "mail": cars = 1
	if g == "people": cars = coaches()
	var G: Dictionary = GOODS[g]; var p := price(g, b.id); var pay: float = (45.0 + G.rate * G.t * cars * (km if km < 14.0 else km * 1.12) * .56) * p * r.randf_range(.94, 1.1) * (1.18 if up else 1.0) * (1.0 + d.rep / 400.0) * (1.06 if d.me.get("gift", "") == "numbers" else 1.0)
	if not d.get("own", true): pay *= .27
	var mins := int((km * (1.85 if up else 1.55) + 4.0) * r.randf_range(1.0, 1.2) - (0.0 if g != "mail" else 1.0))
	return {route = b.get("route", "main"), g = g, from = a.id, to = b.id, toname = b.name, cars = cars, t = G.t, pay = roundf(pay / 5.0) * 5.0, mins = maxi(mins, 7), bonus = roundf(pay * (.35 if g in ["mail", "people"] else .2) / 5.0) * 5.0, km = km, up = up}
func deliver(j: Dictionary) -> void:
	if j.get("mine", false):
		var S: Dictionary = d.stock.get(j.to, {}); S[j.g] = float(S.get(j.g, 0.0)) + j.cars * j.t; d.stock[j.to] = S; note("%d t of your %s reached %s." % [int(j.cars * j.t), GOODS[j.g].name.to_lower(), j.toname]); return
	if life != null:
		if not j.g in ["mail", "people"]:
			var bare: bool = life.D.t.has(j.to) and life.D.t[j.to].short == j.g; life.take(j.g, j.from, j.cars * j.t); life.deliver(j.g, j.to, j.cars * j.t)
			if bare: life.D.t[j.to].u = minf(100, float(life.D.t[j.to].u) + 6.0); d.saved = j.to; note("%s had run out of %s. They won't forget who brought it." % [j.toname, GOODS[j.g].name.to_lower()])
			if bare: for P in life.here(j.to): P.u = minf(100, P.u + 3.0)
		return
	d.market[j.g][j.to] = maxf(.55, mk(j.g, j.to) - .055 * j.cars); for g in GOODS: for t in d.market[g]: if not (g == j.g and t == j.to): d.market[g][t] = minf(1.45, d.market[g][t] + .018)
func money(v: float, what: String) -> void:
	d.cash += v; d.log.push_front([int(d.day), what, v]); if d.log.size() > 60: d.log.resize(60)
	if v > 0: d.earned += v
func charge(v: float, what: String) -> void:   # may go on the loan so the player is never stuck
	if d.cash >= v: money(-v, what)
	else:
		var o: float = v - maxf(d.cash, 0.0); if d.cash > 0: money(-d.cash, what)
		d.loan += o; d.log.push_front([int(d.day), what + " (on the loan)", 0.0])
func new_day() -> float:
	d.day = int(d.day) + 1; if d.get("insured", false): charge(12, "Insurance")
	for c in d.crew: charge(c.wage, "Wages: %s" % c.name)
	var i: float = roundf(d.loan * .012); if i > 0: charge(i, "Bank interest")
	if life != null: _lives()
	for g in GOODS: for t in d.market[g]: d.market[g][t] = lerpf(d.market[g][t], 1.14 if NEED.get(kind_of.get(t, "farm"), []).has(g) else .98, .10) + randf_range(-.03, .03)
	d.hist.append(d.cash - d.loan); if d.hist.size() > 40: d.hist.pop_front()
	return i

func P(id: String) -> Dictionary: return life.D.p.get(id, {})
func _lives() -> void:                   # one day for everybody, and for your own household
	life.D.day = int(d.day) - 1; life.tick(); var m: Dictionary = d.me; var here: String = d.at
	for w in d.staff.duplicate():
		if P(w.id).is_empty(): d.staff.erase(w)
		else: charge(w.wage, "Wages: %s" % life.full(P(w.id))); P(w.id).c += w.wage; P(w.id).u = minf(100, P(w.id).u + .3)
	if biz_income.is_valid():
		for k in d.biz:
			var b: Dictionary = d.biz[k]; var inc: float = roundf(biz_income.call(b.t, b.m)); if inc != 0.0: money(inc, "The %s in %s" % [b.m, life.nm(b.t)]); b.earned = float(b.earned) + inc
	if d.horse != null and not d.horse.own:
		if d.cash >= 2.0: money(-2.0, "Horse hire")
		else: d.horse = null; note("The stable took the hired horse back.")
	if d.get("cot") is Dictionary and d.cot.get("mine", false) and not d.cot.get("own", false) and int(d.day) % 7 == 0: charge(.5, "Rent for the cottage")
	for id in life.D.p: var p: Dictionary = life.D.p[id]; if p.met and p.sp != "me" and not "me" in p.par: p.u = lerpf(p.u, 0.0, .008)
	if m.sp != "" and P(m.sp).is_empty(): d.book.append([int(d.day), "lost", "You lost the one you married.", ""]); m.sp = ""; m.mood = .1
	if m.sp != "":
		var s := P(m.sp); m.away = 0 if s.t == here else int(m.away) + 1; s.u = clampf(s.u + (.8 if s.t == here else -.9), -100, 100); if s.c < 2.0 and d.cash > 20: money(-3.0, "Household"); s.c += 3.0
		var f: Dictionary = s if s.s == "f" else m
		if m.has("baby"):
			if int(d.day) >= int(m.baby):
				m.erase("baby"); var c: String = life._person(s.t, 0.0); life._child_of(c, m.sp, ""); P(c).par = [m.sp, "me"]; P(c).l = m.l; P(c).u = 60.0; P(c).met = true; m.kids.append(c); life.ev("born", c, m.sp); d.book.append([int(d.day), "born", "%s was born." % P(c).f, "boy" if P(c).s == "m" else "girl"]); note("%s was born." % P(c).f)
		elif s.s != m.s and m.kids.size() < 4 and (int(d.day) - float(f.b)) / life.YEAR < 42.0 and s.u > 30 and randf() < .055 and s.t == here: m.baby = int(d.day) + 4; d.news_baby = true; note("%s has something to tell you." % s.f)
	for id in m.kids.duplicate(): if P(id).is_empty(): m.kids.erase(id)
