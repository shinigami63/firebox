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
	"mail": {name = "Mail", car = "boxcar", t = 5.0, rate = 3.0, from = ["millbrook", "pinegate", "highcrag"], season = [1.0, 1.0, 1.0, 1.4]},
	"people": {name = "Passengers", car = "coach", t = 5.0, rate = 6.4, from = ["millbrook", "pinegate", "highcrag"], season = [1.1, 1.45, 1.0, .85]}}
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
func fresh() -> void:
	d = {v = 1, cash = 600.0, loan = 2400.0, credit = 3900.0, day = 1, hour = 7.6, at = "millbrook", rep = 10.0, parts = {"boiler": .80, "pipes": .64, "valves": .68, "bearings": .72, "wheels": .82, "brakes": .80}, oil = .7, own = true, insured = false, tom_back = 0, loadkm = 0.0, coal = 2400.0, water = 8500.0, sand = 1.0, ups = [], coaches = 0, fireman = false, livery = 0, market = {}, trips = 0, km = 0.0, earned = 0.0, tut = 0, said = {}, log = [], job = null, jobs = [], contract = null, offer = null, met = {}, last_done = "", hist = [], quality = 1, stats = {best = 0.0}}
	for g in GOODS: d.market[g] = {"millbrook": 1.0, "pinegate": 1.0, "highcrag": 1.0}
func has_save() -> bool: return FileAccess.file_exists(path)
func load_() -> bool:
	if not has_save(): return false
	var j = JSON.parse_string(FileAccess.get_file_as_string(path)); if typeof(j) != TYPE_DICTIONARY or not j.has("cash"): return false
	fresh(); for k in j: d[k] = j[k]
	if j.has("cond") and not j.has("parts"): for k in d.parts: d.parts[k] = clampf(float(j.cond) + randf_range(-.08, .08), .1, 1.0)
	d.erase("cond")
	for g in GOODS: if not d.market.has(g): d.market[g] = {"millbrook": 1.0, "pinegate": 1.0, "highcrag": 1.0}
	return true
func save() -> void:
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE); if f == null: return
	f.store_string(JSON.stringify(d)); f.close(); DirAccess.rename_absolute(path + ".tmp", path)
func has(u: String) -> bool: return d.ups.has(u)
func apply(st) -> void:
	for k in d.parts: st.parts[k] = float(d.parts[k])
	st.oil = float(d.oil); st.max_psi = 195.0 if has("high") else (170.0 if has("tubes") else 150.0); st.grate = 1.25 if has("grate") else 1.0; st.cyl = 1.14 if has("super") else 1.0; st.brake_k = 1.25 if has("brake") else 1.0; st.water_cap = 19000.0 if has("tender") else 12000.0; st.coal_cap = 5000.0 if has("tender") else 3000.0
	st.tender_coal = minf(d.coal, st.coal_cap); st.tender_water = minf(d.water, st.water_cap); st.sand_left = d.sand
func pull_limit() -> int: # honest estimate of tonnes she can lift to Highcrag
	var p: float = (195.0 if has("high") else (170.0 if has("tubes") else 150.0)) * (1.14 if has("super") else 1.0) * lerpf(.74, 1.0, d.parts.valves) * lerpf(.86, 1.0, d.parts.pipes) * lerpf(.9, 1.0, d.parts.wheels) * 1.09 * (1.10 if has("grate") else 1.0); return int(p * 1.12 - 6.0)
func season() -> int: return int((int(d.day) - 1) / 4) % 4
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
func price(g: String, to: String) -> float: return float(d.market[g][to]) * float(GOODS[g].season[season()])
func arrow(g: String, to: String) -> int: var p := price(g, to); return 1 if p > 1.08 else (-1 if p < .92 else 0)
func why(g: String, to: String) -> String:
	var m: float = d.market[g][to]; var s: float = GOODS[g].season[season()]; var a := []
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
	var pool := []; for g in GOODS: if GOODS[g].from.has(d.at) and g != "people": pool.append(g)
	var used := {}; var tries := 0
	while d.jobs.size() < 4 and tries < 40:
		tries += 1; var g: String = pool[r.randi() % pool.size()]; var to: Dictionary = others[r.randi() % others.size()]; if used.has(g + to.id): continue
		used[g + to.id] = true; d.jobs.append(_job(g, here, to, r))
	if int(d.coaches) > 0:
		var to: Dictionary = others[r.randi() % others.size()]; d.jobs.insert(0, _job("people", here, to, r))
	d.jobs.sort_custom(func(a, b): return a.cars * a.t < b.cars * b.t)
	var c = d.get("contract")
	if c != null and c.from == d.at:       # the next load of a signed contract waits here, at the agreed price
		for q in others: if q.id == c.to: var j := _job(c.g, here, q, r); j.cars = c.cars; j.pay = c.pay; j.bonus = 0.0; j.contract = true; j.mins = int(j.mins * 1.25); d.jobs.push_front(j)
func make_offer(st: Array) -> void:      # a shipper wants a run of loads
	var r := RandomNumberGenerator.new(); r.randomize(); var here := {}; var others := []
	for q in st: if q.id == d.at: here = q
	for q in st: if q.id != d.at: others.append(q)
	var pool := []; for g in GOODS: if GOODS[g].from.has(d.at) and not g in ["people", "mail"]: pool.append(g)
	var g: String = pool[r.randi() % pool.size()]; var to: Dictionary = others[r.randi() % others.size()]; var j := _job(g, here, to, r); var lim := float(pull_limit()); var tare := 13.0
	j.cars = clampi(int(lim * .82 / (j.t + tare)), 1, 5) if j.up else clampi(int(j.cars), 2, 6); var n := r.randi_range(3, 4 + int(d.rep / 25.0)); var one: float = (45.0 + GOODS[g].rate * j.t * j.cars * j.km * .56) * (1.18 if j.up else 1.0)
	d.offer = {g = g, from = here.id, to = to.id, toname = to.name, fromname = here.name, cars = j.cars, n = n, done = 0, pay = roundf(one * r.randf_range(1.0, 1.12) / 5.0) * 5.0, days = n + r.randi_range(1, 2), adv = 0.0, patience = 3, day = int(d.day), asked = {}}
func _job(g: String, a: Dictionary, b: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var up: bool = b.s > a.s; var km: float = absf(b.s - a.s) / 1000.0; var top := 2 + int(d.rep / 18.0) + (0 if up else 1); var cars := r.randi_range(2, clampi(top + 1, 3, 7)); if g == "mail": cars = 1
	if g == "people": cars = int(d.coaches)
	var G: Dictionary = GOODS[g]; var p := price(g, b.id); var pay: float = (45.0 + G.rate * G.t * cars * km * .56) * p * r.randf_range(.94, 1.1) * (1.18 if up else 1.0) * (1.0 + d.rep / 400.0)
	if not d.get("own", true): pay *= .27
	var mins := int((km * (1.85 if up else 1.55) + 4.0) * r.randf_range(1.0, 1.2) - (0.0 if g != "mail" else 1.0))
	return {g = g, from = a.id, to = b.id, toname = b.name, cars = cars, t = G.t, pay = roundf(pay / 5.0) * 5.0, mins = maxi(mins, 7), bonus = roundf(pay * (.35 if g in ["mail", "people"] else .2) / 5.0) * 5.0, km = km, up = up}
func deliver(j: Dictionary) -> void:
	d.market[j.g][j.to] = maxf(.55, d.market[j.g][j.to] - .055 * j.cars); for g in GOODS: for t in d.market[g]: if not (g == j.g and t == j.to): d.market[g][t] = minf(1.45, d.market[g][t] + .018)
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
	var i: float = roundf(d.loan * .012); if i > 0: charge(i, "Bank interest")
	for g in GOODS: for t in d.market[g]: d.market[g][t] = lerpf(d.market[g][t], 1.08, .10) + randf_range(-.03, .03)
	d.hist.append(d.cash - d.loan); if d.hist.size() > 40: d.hist.pop_front()
	return i
