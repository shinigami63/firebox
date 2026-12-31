extends RefCounted
# The living country. Every town makes, uses and runs out of real tons. Forty or so people have a nature, skills, wants, memories and ties,
# and live their lives whether you watch or not. Pure data and rules: no scenes in here, so it can run a hundred years in a test.
const YEAR := 4.8            # game days per year of age
const SEASON := 6            # days in a season
const FM := ["Walt", "Eli", "Henry", "Joe", "Silas", "Martin", "Otto", "Ben", "Amon", "Peter", "Gus", "Nils", "Karl", "Tomas", "Luca", "Marco", "Sean", "Patrick", "Yusuf", "Anton", "Emil", "Frank", "Isaac", "Jacob", "Oscar", "Victor", "Hugh", "Dan"]
const FF := ["Clara", "Ruth", "Nell", "Rose", "Nora", "Grace", "Ada", "Lin", "Maria", "Anna", "Elsa", "Bridget", "Lena", "Sofia", "Ida", "Hannah", "Josephine", "Mabel", "Vera", "Edith", "Greta", "Kate", "Lucy", "Alma", "Teresa", "Mina", "Flora", "Dora"]
const FL := ["Harker", "Boyle", "Lindgren", "Moss", "Tanner", "Quill", "Rourke", "Vance", "Abbott", "Dunn", "Keller", "Shaw", "Bianchi", "Novak", "Petrov", "Haddad", "Chen", "Murphy", "Olsen", "Weiss", "Doyle", "Marsh", "Brandt", "Costa", "Fisher", "Holloway", "Pike", "Sorel"]
const LAND := ["the old country", "Ireland", "Italy", "Norway", "Germany", "Poland", "Lebanon", "China"]
# job: name, pay a day, kinds of place it is found in (empty: anywhere)
const JOBS := {"farmer": ["farmer", 1.2, ["farm", "grain", "cattle", "rest"]], "miner": ["miner", 1.9, ["coal", "ore", "copper", "salt"]], "logger": ["logger", 1.6, ["wood"]], "docker": ["dock worker", 1.7, ["port", "fish"]], "fisher": ["fisherman", 1.3, ["fish", "port"]], "hand": ["ranch hand", 1.3, ["cattle"]],
	"clerk": ["shop clerk", 1.4, []], "teacher": ["schoolteacher", 1.6, []], "smith": ["blacksmith", 2.1, []], "baker": ["baker", 1.7, []], "carpenter": ["carpenter", 2.0, []], "seamstress": ["seamstress", 1.3, []], "nurse": ["nurse", 1.7, []], "doctor": ["doctor", 4.5, []], "barkeep": ["saloon keeper", 2.6, []], "keeper": ["shopkeeper", 2.8, []], "stable": ["stable keeper", 2.0, []], "preacher": ["preacher", 1.5, []], "fireman": ["fireman", 2.2, []], "driver": ["engine driver", 3.4, []], "idle": ["out of work", .35, []], "child": ["child", 0.0, []], "old": ["retired", .8, []], "wife": ["keeping house", .3, []], "owner": ["owner", 6.0, []]}
const MODELS := {"m": ["elias", "samuel", "stan", "josef", "matteo", "tom", "eli", "hero", "gent", "silas", "doc"], "f": ["rose", "nora", "lin", "grace", "lady", "widow", "clerk"], "om": ["silas", "samuel", "amos", "josef"], "of": ["widow", "lady", "grace"]}
const JM := {"miner": "stan", "logger": "josef", "doctor": "doc", "farmer": "elias", "preacher": "silas", "hand": "samuel", "fisher": "matteo"}
# tons a day each kind of place can make with a full hand of workers, and how many hands per 100 people it takes
const MAKES := {"farm": {"grain": 30.0, "cattle": 3.0}, "wood": {"logs": 42.0, "lumber": 30.0}, "coal": {"coal": 128.0, "ore": 16.0}, "ore": {"ore": 60.0}, "copper": {"copper": 46.0}, "salt": {"salt": 60.0}, "oil": {"goods": 8.0}, "grain": {"grain": 66.0}, "cattle": {"cattle": 26.0}, "fish": {"fish": 15.0}, "port": {"imports": 28.0, "tools": 9.0, "fish": 5.0}, "market": {"goods": 28.0, "tools": 26.0}, "rest": {"goods": 3.0}}
# tons a day for every 100 people
const EATS := {"grain": 1.30, "coal": 1.45, "lumber": .52, "goods": .56, "cattle": .42, "fish": .16, "salt": .16, "tools": .20, "imports": .30}
const WORKS := {"port": {"ore": 34.0, "copper": 28.0, "logs": 9.0, "grain": 9.0, "coal": 10.0}, "market": {"logs": 9.0, "salt": 2.0, "coal": 5.0, "ore": 5.0, "copper": 2.0}, "wood": {"tools": .5}, "coal": {"lumber": 1.6, "logs": 3.0}, "ore": {"lumber": 1.2, "logs": 2.0}, "copper": {"coal": 4.0, "lumber": 1.0}}
const START := {"port": 900, "market": 520, "farm": 160, "wood": 170, "coal": 260, "ore": 230, "copper": 210, "salt": 110, "oil": 120, "grain": 170, "cattle": 140, "fish": 120, "rest": 150}
var D: Dictionary            # saved: {day, t, p, me, news, book, world, n}
var r := RandomNumberGenerator.new()
var places: Array = []       # {id, name, kind, x, z}
var rail := {}               # places on a railway
var ev_cb: Callable          # tells the game when something happens to somebody you know
func setup(pl: Array, railed: Array) -> void:
	places = pl; rail = {}; near_rail = {}; for q in railed: rail[q] = 1
func fresh(seed_ := -1) -> Dictionary:
	if seed_ >= 0: r.seed = seed_
	else: r.randomize()
	D = {day = 1, t = {}, p = {}, news = [], book = [], world = {"mood": 0.0, "ship": 3}, n = 0, dead = 0, seed = r.randi() % 999983}
	for q in places:
		var pop: float = START[q.kind] * r.randf_range(.75, 1.25) * (1.0 if rail.has(q.id) or q.id in ["millbrook", "pinegate", "highcrag"] else .62)
		if q.id == "millbrook": pop = 330.0
		_found(q, pop)
	# the people you can get to know
	for q in [["millbrook", 11], ["pinegate", 7], ["highcrag", 7], ["orc", 4], ["ship", 5], ["port", 6], ["pass", 3], ["sil", 3]]: for i in q[1]: _person(q[0], r.randf_range(56, 70) if i % 6 == 5 else (r.randf_range(18.5, 32.0) if i % 2 else r.randf_range(24.0, 50.0)))
	for q in places:          # and in every other place at least the ones who keep it going
		if D.p.values().any(func(P): return P.t == q.id): continue
		for i in (3 if START[q.kind] > 160 else 2): var id := _person(q.id, r.randf_range(22.0, 58.0)); if i == 0: D.p[id].j = "barkeep" if START[q.kind] > 160 else "keeper"; _look(D.p[id])
	# some of them are families, friends, or enemies from the start
	var ids: Array = D.p.keys()
	for a in ids:
		var A: Dictionary = D.p[a]
		for b in ids: if a != b and D.p[b].t == A.t and r.randf() < .5: tie(a, b, r.randf_range(-22, 38))
		if A.sp == "" and age(A) > 25 and r.randf() < .45:
			for b in ids: var P: Dictionary = D.p[b]; if P.t == A.t and P.sp == "" and P.s != A.s and absf(age(P) - age(A)) < 9 and age(P) > 21: _wed(a, b, false); break
	for a in ids: var A: Dictionary = D.p[a]; if A.sp != "" and A.s == "f" and age(A) > 24 and age(A) < 46: for i in r.randi_range(0, 2): var c := _person(A.t, r.randf_range(1, minf(age(A) - 20, 16))); _child_of(c, a, A.sp)
	return D
func _found(q: Dictionary, pop: float) -> void:
	D.t[q.id] = {pop = pop, pop0 = pop, stock = {}, wage = 1.0, good = .55, u = 0.0, made = 0.0, sold = 0.0, hist = [], short = "", hous = 0}
	for g in EATS: D.t[q.id].stock[g] = _need(q.id, g) * r.randf_range(5.0, 9.0)
	for g in MAKES[q.kind]: D.t[q.id].stock[g] = MAKES[q.kind][g] * r.randf_range(4.0, 8.0)
func mend() -> void:                      # a game saved by an older version: places and things about people it did not know yet
	D.merge({day = 1, t = {}, p = {}, news = [], book = [], world = {}, n = 100000, dead = 0, seed = 1}); D.world.merge({"mood": 0.0, "ship": int(D.day) + 3})
	for q in places:
		if not D.t.has(q.id): _found(q, START[q.kind] * (1.0 if rail.has(q.id) else .62))
		D.t[q.id].merge({pop = START[q.kind], pop0 = START[q.kind], stock = {}, wage = 1.0, good = .55, u = 0.0, made = 0.0, sold = 0.0, hist = [], short = "", hous = 0})
	for id in D.p:
		var P: Dictionary = D.p[id]; P.merge({id = id, f = "Joe", l = "Moss", s = "m", b = float(D.day) - 30.0 * YEAR, t = "millbrook", j = "idle", m = "stan", c = 10.0, n = [.5, .5, .5, .5, .5], sk = {}, w = "rest", ws = 1, mem = [], tie = {}, sp = "", kid = [], par = [], hp = .9, md = .5, u = 0.0, met = false, from = 0, book = 0})
		if not D.t.has(P.t): P.t = "millbrook"
		if not JOBS.has(P.j): P.j = "idle"
func kind(t: String) -> String: 
	for q in places: if q.id == t: return q.kind
	return "farm"
func nm(t: String) -> String:
	for q in places: if q.id == t: return q.name
	return t
func age(P: Dictionary) -> float: return (float(D.day) - float(P.b)) / YEAR
func season() -> int: return int((int(D.day) - 1) / SEASON) % 4
func full(P: Dictionary) -> String: return "%s %s" % [P.f, P.l]
func fits(P: Dictionary, Q: Dictionary) -> bool:        # could these two be a couple
	var a := age(P); var b := age(Q); return P.sp == "" and Q.sp == "" and P.s != Q.s and a > 18.5 and b > 18.5 and absf(a - b) < 13.0 and Q.get("love", "") != "me" and not P.id in Q.par and not Q.id in P.par and not (P.par.size() > 0 and P.par == Q.par)
func single(P: Dictionary) -> bool: return P.sp == "" and age(P) >= 19.0 and age(P) < 60.0
# ---------- people
func _person(t: String, a: float, s := "", origin := 0) -> String:
	D.n = int(D.n) + 1; var id := "p%d" % int(D.n); if s == "": s = "m" if r.randf() < .54 else "f"
	var P := {id = id, f = (FM if s == "m" else FF)[r.randi() % 28], l = FL[r.randi() % FL.size()], s = s, b = float(D.day) - a * YEAR, t = t, j = "", m = "", c = r.randf_range(4, 60) + maxf(0, a - 25) * 2.0, n = [r.randf(), r.randf(), r.randf(), r.randf(), r.randf()], sk = {}, w = "", ws = int(D.day), mem = [], tie = {}, sp = "", kid = [], par = [], hp = r.randf_range(.75, 1.0), md = r.randf_range(.4, .7), u = 0.0, met = false, from = origin, book = 0}
	if a < 16.0: P.j = "child"
	elif a > 66.0: P.j = "old"
	else: P.j = _find_job(P)
	_look(P); D.p[id] = P; return id
func _look(P: Dictionary) -> void:
	var a := age(P); if a < 13: P.m = "boy" if P.s == "m" else "girl"; return
	if a > 58: var L: Array = MODELS["o" + P.s]; P.m = L[hash(P.id) % L.size()]; return
	if P.s == "m" and JM.has(P.j) and hash(P.id) % 3: P.m = JM[P.j]; return
	var L: Array = MODELS[P.s].filter(func(x): return not x in ["doc", "silas", "widow"]); P.m = L[hash(P.id) % L.size()]
func _find_job(P: Dictionary) -> String:       # what can be had here, and what suits this person
	var k := kind(P.t); var best := "idle"; var bv := .5; var here := {}
	for q in D.p.values(): if q.t == P.t: here[q.j] = int(here.get(q.j, 0)) + 1
	for j in JOBS:
		if j in ["idle", "child", "old", "wife", "owner", "driver"]: continue
		var J: Array = JOBS[j]; if not J[2].is_empty() and not J[2].has(k): continue
		if J[2].is_empty() and int(here.get(j, 0)) >= 1: continue
		if P.s == "f" and j in ["miner", "logger", "docker", "fireman", "smith"] and P.n[2] < .8: continue
		if j == "doctor" and float(P.sk.get("book", 0)) < .5 and r.randf() > .12: continue
		if j in ["barkeep", "keeper"] and P.c < 50 and r.randf() > .3: continue
		var v: float = J[1] * r.randf_range(.35, 1.2) * (1.0 + float(P.sk.get(j, 0)) * .8); if not J[2].is_empty(): v *= float(D.t[P.t].good) + .6
		if v > bv: bv = v; best = j
	return best
func tie(a: String, b: String, v: float) -> void:
	if not D.p.has(a) or not D.p.has(b): return
	var A: Dictionary = D.p[a].tie; A[b] = clampf(float(A.get(b, 0)) + v, -100, 100); var B: Dictionary = D.p[b].tie; B[a] = clampf(float(B.get(a, 0)) + v * r.randf_range(.6, 1.1), -100, 100)
func remember(P: Dictionary, what: String, who := "", w := 1.0) -> void:
	P.mem.push_front([int(D.day), what, who, w]); if P.mem.size() > 14: P.mem.sort_custom(func(a, b): return float(a[3]) - (int(D.day) - int(a[0])) * .012 > float(b[3]) - (int(D.day) - int(b[0])) * .012); P.mem.resize(14)
func has_mem(P: Dictionary, what: String, days := 9999) -> bool: return P.mem.any(func(m): return m[1] == what and int(D.day) - int(m[0]) <= days)
func ev(key: String, a: String, b := "", t := "") -> void:       # something happened: into the paper, and to whoever cares
	var T: String = t if t != "" else (D.p[a].t if D.p.has(a) else ""); D.news.push_front([int(D.day), key, a, b, T, full(D.p[a]) if D.p.has(a) else "", full(D.p[b]) if D.p.has(b) else (nm(b) if b != "" else "")]); if D.news.size() > 40: D.news.resize(40)
	if ev_cb.is_valid(): ev_cb.call(key, a, b, T)
func _wed(a: String, b: String, tell := true) -> void:
	var A: Dictionary = D.p[a]; var B: Dictionary = D.p[b]; A.sp = b; B.sp = a; tie(a, b, 60); var w: Dictionary = A if A.s == "f" else B; var h: Dictionary = B if A.s == "f" else A
	if tell: remember(A, "married", b, 3); remember(B, "married", a, 3); ev("married", a, b)
	w.maiden = w.l; w.l = h.l
	if A.t != B.t: w.t = h.t; if not JOBS[w.j][2].is_empty(): w.j = _find_job(w)
func _child_of(c: String, a: String, b: String) -> void:
	var C: Dictionary = D.p[c]; var A: Dictionary = D.p[a]; C.par = [a, b] if b != "" else [a]; A.kid.append(c); C.t = A.t; C.l = A.l
	if D.p.has(b): D.p[b].kid.append(c); C.l = D.p[b].l if D.p[b].s == "m" else A.l
	for i in 5: C.n[i] = clampf(((A.n[i] + D.p[b].n[i]) * .5 if D.p.has(b) else A.n[i]) * .6 + r.randf() * .4, 0, 1)
	tie(c, a, 60); if D.p.has(b): tie(c, b, 55)
func _die(P: Dictionary, why: String) -> void:
	ev("died_" + why, P.id); D.dead = int(D.dead) + 1; var heirs := []
	if P.sp != "" and D.p.has(P.sp): D.p[P.sp].sp = ""; D.p[P.sp].widow = P.id; remember(D.p[P.sp], "lost_spouse", P.f, 5); D.p[P.sp].md = .1; heirs.append(P.sp)
	for k in P.kid: if D.p.has(k): remember(D.p[k], "lost_parent", P.f, 5); heirs.append(k)
	for k in P.par: if D.p.has(k): remember(D.p[k], "lost_child", P.f, 6); D.p[k].md = .05
	for k in heirs: D.p[k].c += maxf(0, P.c) / heirs.size()
	for q in D.p.values(): if float(q.tie.get(P.id, 0)) > 45 and not q.id in heirs: remember(q, "lost_friend", P.f, 2.5); q.md *= .7
	for q in D.p.values(): q.tie.erase(P.id)
	if P.met: D.book.append([int(D.day), "died", "%s died." % full(P), P.m])
	D.p.erase(P.id)
func _move(P: Dictionary, t: String, why: String) -> void:
	var from: String = P.t; P.t = t; remember(P, "moved", from, 2); ev("moved_" + why, P.id, t, from); P.j = _find_job(P) if P.j != "child" else "child"
	if P.sp != "" and D.p.has(P.sp) and D.p[P.sp].t == from: D.p[P.sp].t = t; D.p[P.sp].j = _find_job(D.p[P.sp]) if not D.p[P.sp].j in ["child", "old"] else D.p[P.sp].j
	for k in P.kid: if D.p.has(k) and D.p[k].t == from and age(D.p[k]) < 17: D.p[k].t = t
func want(P: Dictionary) -> String:         # what is on their mind, from who they are and how things stand
	var a := age(P); if a < 15: return "play"
	var L := {"rest": .15}; var T: Dictionary = D.t[P.t]
	if P.j == "idle": L["work"] = 1.6
	if P.sp == "" and a < 45: L["love"] = .55 + P.n[1] * .4
	if P.sp != "" and P.kid.size() < 1 and a < 40: L["child"] = .8
	if P.c < 6: L["money"] = 1.3
	if P.c > 90 and a < 56 and P.n[0] > .5 and not P.j in ["keeper", "barkeep", "owner", "old"]: L["shop"] = .7 + P.n[0]
	if T.good < .38: L["leave"] = 1.1 - .5 * P.n[3]
	if P.hp < .4: L["doctor"] = 1.5
	if has_mem(P, "wronged", 40): L["revenge"] = 1.3 - P.n[1]
	if P.n[0] > .72 and a < 35: L["learn"] = .7
	if T.short != "": L["supply"] = .75
	if not rail.has(P.t): L["railway"] = .5
	if P.kid.size() > 0: L["family"] = .5 + P.n[1] * .3
	var best := "rest"; var bv := 0.0
	for k in L: var v: float = L[k] * (.8 + .4 * fposmod(float(hash(P.id + k) % 997) * .0137, 1.0)); if v > bv: bv = v; best = k
	return best
func _live(P: Dictionary) -> void:          # one day in one life
	var a := age(P); var T: Dictionary = D.t[P.t]
	if P.j == "child":
		if a >= 16.0: P.j = _find_job(P); _look(P); remember(P, "first_job", P.j, 1.5); if P.met: ev("grew_up", P.id)
		elif int(D.day) % 5 == 0: _look(P); P.sk["book"] = float(P.sk.get("book", 0)) + (.06 if T.good > .4 else .02)
	elif a > 67.0 and P.j != "old": P.j = "old"; _look(P); ev("retired", P.id)
	if a > 57.5 and a < 58.8: _look(P)
	var lone: bool = P.sp == "" or not D.p.has(P.sp); var food: float = price("grain", P.t) * .55 + price("coal", P.t) * (.35 if season() == 3 else .12)
	P.c += JOBS[P.j][1] * (T.wage if JOBS[P.j][2].size() else 1.0) - food * (.75 if lone else .55) * (1.0 - .3 * P.n[3]) - P.kid.size() * .10; if P.c < -12.0: P.c = -12.0; P.hp -= .02; P.md -= .04
	if P.j != "child" and P.j != "idle": P.sk[P.j] = minf(1.0, float(P.sk.get(P.j, 0)) + .006)
	P.md = clampf(lerpf(P.md, .35 + .35 * T.good + (.12 if not lone else 0.0) + (.1 if P.c > 30 else 0.0), .06) + r.randf_range(-.03, .03), 0, 1)
	P.hp = clampf(P.hp + .012 - (.02 if P.j == "miner" else 0.0) * r.randf() - maxf(0, a - 58) * .0011 - (.02 if price("coal", P.t) > 1.7 and season() == 3 else 0.0), 0, 1)
	if int(D.day) % 3 == hash(P.id) % 3: P.w = want(P)
	# illness, accidents, old age
	if r.randf() < .0035 + (.004 if season() == 3 else 0.0): P.hp -= r.randf_range(.15, .55); remember(P, "ill", "", 1); if P.met: ev("ill", P.id)
	if P.j in ["miner", "logger", "docker"] and r.randf() < .0011: P.hp -= r.randf_range(.3, .9); remember(P, "hurt_at_work", "", 2.5); ev("hurt", P.id)
	if P.hp <= 0.02: _die(P, "ill" if a < 60 else "old"); return
	if a > 62 and r.randf() < pow((a - 60) / 26.0, 3.0) * .06: _die(P, "old"); return
	if a < 16: return
	# meeting others here
	var mates := []; for q in D.p.values(): if q.t == P.t and q.id != P.id and age(q) > 15: mates.append(q)
	if mates.size() and r.randf() < .45:
		var Q: Dictionary = mates[r.randi() % mates.size()]
		for k in 2: var X: Dictionary = mates[r.randi() % mates.size()]; if absf(float(P.tie.get(X.id, 0))) > absf(float(P.tie.get(Q.id, 0))) or P.get("love", "") == X.id: Q = X
		if P.w == "love" and P.sp == "": for X in mates: if fits(P, X) and (X.id == P.get("love", "") or float(P.tie.get(X.id, 0)) >= float(P.tie.get(Q.id, 0)) or not fits(P, Q)): Q = X
		var like := 0.0; for i in 5: like += .5 - absf(P.n[i] - Q.n[i])
		var v = like * 2.6 + r.randf_range(-2.2, 2.6) + (P.md - .5) * 3.0; if P.sp == Q.id: v += .8
		tie(P.id, Q.id, v); var tv := float(P.tie[Q.id])
		if v < -4.0 and tv < 0: remember(P, "quarrel", Q.id, 1); remember(Q, "quarrel", P.id, 1); if r.randf() < .3: ev("quarrel", P.id, Q.id)
		if tv > 26 and fits(P, Q) and P.get("love", "") != "me":
			if P.get("love", "") == Q.id:
				if tv > 44 and r.randf() < .16: _wed(P.id, Q.id)
			elif r.randf() < .35: P.love = Q.id; Q.love = P.id; ev("courting", P.id, Q.id)
	elif mates.is_empty() and r.randf() < .02 and P.sp == "": _move(P, _good_town(P), "lonely"); return
	# children
	if P.s == "f" and not lone and P.sp != "me" and a < 43 and a > 18 and P.kid.size() < 5 and r.randf() < .055 * (1.35 if P.w == "child" else 1.0) * (.5 if D.p.size() > 150 else 1.0): var c := _person(P.t, 0.0); _child_of(c, P.id, P.sp); remember(P, "birth", c, 3); remember(D.p[P.sp], "birth", c, 3); ev("born", c, P.id)
	# acting on what they want
	match P.w:
		"work": if r.randf() < .35: P.j = _find_job(P)
		"shop": if r.randf() < .03: P.j = "keeper" if r.randf() < .6 else "barkeep"; P.c -= 60; remember(P, "opened_shop", "", 3); ev("shop", P.id)
		"leave": if r.randf() < .05 * (.4 if not lone else 1.0): var g := _good_town(P); if g != P.t: _move(P, g, "better"); return
		"learn": P.sk["book"] = float(P.sk.get("book", 0)) + .02; if float(P.sk.book) > .9 and P.j != "doctor" and r.randf() < .01: P.j = "teacher" if r.randf() < .6 else "doctor"; ev("learned", P.id)
		"revenge":
			for q in P.tie: if float(P.tie[q]) < -45 and D.p.has(q) and r.randf() < .05: D.p[q].c -= 15; remember(D.p[q], "wronged", P.id, 2); ev("trouble", P.id, q); break
	if P.c < -8 and r.randf() < .06:
		for q in P.tie: if float(P.tie[q]) > 40 and D.p.has(q) and D.p[q].c > 40: D.p[q].c -= 15; P.c += 15; tie(P.id, q, 10); remember(P, "helped_by", q, 2); break
	if JOBS[P.j][2].size() and T.good < .3 and r.randf() < .03: P.j = "idle"; remember(P, "lost_job", "", 2); if P.met: ev("lost_job", P.id)
func _good_town(P: Dictionary) -> String:
	var best: String = P.t; var bv: float = D.t[P.t].good + .08
	for q in places:
		if q.id == P.t or (not rail.has(q.id) and r.randf() < .7): continue
		var v: float = D.t[q.id].good + r.randf_range(-.15, .15); for f in P.tie: if D.p.has(f) and D.p[f].t == q.id and float(P.tie[f]) > 30: v += .15
		if v > bv: bv = v; best = q.id
	return best
# ---------- towns and goods
func _need(t: String, g: String) -> float:
	var T: Dictionary = D.t[t]; var n: float = float(EATS.get(g, 0.0)) * T.pop / 100.0; if g == "coal": n *= [.8, .45, 1.0, 1.9][season()]
	return n + float(WORKS.get(kind(t), {}).get(g, 0.0)) * clampf(T.pop / START[kind(t)], .3, 2.5)
func days_left(g: String, t: String) -> float: var n := _need(t, g); return 99.0 if n < .02 else float(D.t[t].stock.get(g, 0.0)) / n
func price(g: String, t: String) -> float:          # dear when the shelves empty, cheap when the yard is full
	if g in ["mail", "people"]: return 1.0
	if not D.t.has(t): return 1.0
	var mk: float = float(MAKES[kind(t)].get(g, 0.0)); var n := _need(t, g)
	if n < .02 and mk <= 0.0: return .55                      # nobody here has any use for it
	if mk > n: return clampf(1.02 - .42 * clampf(float(D.t[t].stock.get(g, 0.0)) / (mk * 9.0), 0, 1), .55, 1.0)
	return clampf(pow(7.0 / maxf(days_left(g, t), .35), .42), .60, 2.4)
func deliver(g: String, t: String, tons: float) -> void: if D.t.has(t): D.t[t].stock[g] = float(D.t[t].stock.get(g, 0.0)) + tons
func take(g: String, t: String, tons: float) -> void: if D.t.has(t): D.t[t].stock[g] = maxf(0.0, float(D.t[t].stock.get(g, 0.0)) - tons)
var near_rail := {}
func _carts() -> void:                 # what a village off the line can send away on wheels: about a third of what it could make
	if near_rail.is_empty():
		for q in places:
			if rail.has(q.id): continue
			var bd := 1e18; for o in places: if rail.has(o.id): var d: float = pow(o.x - q.x, 2) + pow(o.z - q.z, 2); if d < bd: bd = d; near_rail[q.id] = o.id
	for q in places:
		if rail.has(q.id): continue
		for g in MAKES[q.kind]: var k: float = minf(float(D.t[q.id].stock.get(g, 0.0)) * .12, MAKES[q.kind][g] * .36); take(g, q.id, k); deliver(g, near_rail[q.id], k)
func _trade() -> void:                 # trains of the big company, and carts to every village off the line
	for g in EATS.keys() + ["logs", "ore", "copper"]:
		var sell := []; var buy := []
		for q in places:
			var mk: float = float(MAKES[q.kind].get(g, 0.0)); var n := _need(q.id, g); var s: float = D.t[q.id].stock.get(g, 0.0)
			var spare: float = s - n * 4.0 if mk > 0 else s - n * 16.0; if spare > 1.0: sell.append([q, spare])
			if n > .02 and s < n * 8.5: buy.append([q, n * 9.0 - s, days_left(g, q.id)])
		buy.sort_custom(func(a, b): return a[2] < b[2])
		for b in buy:
			var cap: float = (_need(b[0].id, g) * 1.45 + 2.0) if rail.has(b[0].id) else (_need(b[0].id, g) * 1.10 + .12); var left: float = minf(b[1], cap)       # a cart keeps a village alive, not much more
			sell.sort_custom(func(x, y): return Vector2(x[0].x - b[0].x, x[0].z - b[0].z).length() * (1.0 if rail.has(x[0].id) else 2.4) < Vector2(y[0].x - b[0].x, y[0].z - b[0].z).length() * (1.0 if rail.has(y[0].id) else 2.4))
			for s in sell:
				if left <= .01: break
				if s[1] <= 0 or s[0].id == b[0].id: continue
				var k := minf(left, s[1]); s[1] -= k; left -= k; take(g, s[0].id, k); deliver(g, b[0].id, k * .985); D.t[s[0].id].sold = float(D.t[s[0].id].sold) + k
func _town(q: Dictionary) -> void:
	var T: Dictionary = D.t[q.id]; var k0: float = START[q.kind]; var hands: float = clampf(T.pop / k0, .15, 2.6); var k: String = q.kind; T.made = 0.0
	var crop: float = [.7, 1.0, 1.7, .5][season()] if k in ["farm", "grain"] else 1.0
	for g in MAKES[k]:
		var full_: float = float(T.stock.get(g, 0.0)) / (MAKES[k][g] * 26.0); var m: float = MAKES[k][g] * pow(hands, .85) * crop * clampf(1.25 - full_, 0.0, 1.0); if g == "imports": m = MAKES[k][g] * (1.0 + D.world.mood * .4)
		T.stock[g] = float(T.stock.get(g, 0.0)) + m; T.made += m / MAKES[k][g]
	var bad := ""; var lack := 0.0
	for g in EATS.keys() + WORKS.get(k, {}).keys():
		var n := _need(q.id, g); if n < .02: continue
		var h := minf(n, float(T.stock.get(g, 0.0))); T.stock[g] = float(T.stock.get(g, 0.0)) - h; var miss = (1.0 - h / n) * {"grain": 1.0, "coal": .9 if season() == 3 else .3}.get(g, .18); if miss > lack: lack = miss
		if days_left(g, q.id) < 1.6 and g in ["grain", "coal", "lumber", "goods", "tools", "salt"] and bad == "": bad = g
	T.short = bad; var busy: float = clampf(T.made / maxf(1.0, MAKES[k].size()) / maxf(hands, .3), 0.0, 1.15); var aim: float = .16 + .44 * busy + (.12 if rail.has(q.id) else 0.0) - lack * .7 + D.world.mood * .06 - (.10 if bad in ["grain", "coal"] else 0.0)
	T.good = clampf(lerpf(float(T.good), aim, .08), .04, 1.0); T.wage = lerpf(float(T.wage), clampf(.75 + .5 * T.good - .12 * (hands - 1.0), .5, 1.6), .1); T.pop *= 1.0 + (.0011 if T.good > .25 else (-.001 if T.pop > T.pop0 * .45 else 0.0)); T.sold = 0.0
func _migrate() -> void:
	var avg := 0.0; for q in places: avg += float(D.t[q.id].good) / places.size()
	var pool := 0.0
	for q in places: var T: Dictionary = D.t[q.id]; var over: float = clampf(T.pop / (START[q.kind] * 1.9) - 1.0, 0.0, .6); var g: float = T.good - avg - over; if g < -.03: var o: float = T.pop * minf(.012, -g * .035); if T.pop - o > float(T.pop0) * .5: T.pop -= o; pool += o
	D.world.mood = clampf(float(D.world.mood) * .985 + r.randf_range(-.05, .05), -1, 1); var ship := 0
	if int(D.day) >= int(D.world.ship): ship = int(maxf(6, 26.0 + 30.0 * D.world.mood + r.randf_range(-10, 16))); D.world.ship = int(D.day) + r.randi_range(4, 7); D.world.from = LAND[r.randi() % LAND.size()]; pool += ship * .8; ev("ship", str(ship), "", "port"); if D.p.size() < 160 and r.randf() < .8: var id := _person("port", r.randf_range(18.5, 34), "", LAND.find(D.world.from)); D.p[id].c = r.randf_range(2, 30); remember(D.p[id], "came_by_ship", D.world.from, 3); D.p[id].w = "work"
	var W := []; var ws := 0.0
	for q in places: var T: Dictionary = D.t[q.id]; var w: float = maxf(0.0, T.good - .22) * START[q.kind] * (1.0 if rail.has(q.id) else .3) * maxf(.02, 1.0 - T.pop / (START[q.kind] * 2.3)); W.append(w); ws += w
	if ws > 0: for i in places.size(): D.t[places[i].id].pop += pool * W[i] / ws
	var big := 0.0; for q in places: big += D.t[q.id].pop
	if big > 15000.0: for q in places: D.t[q.id].pop *= 15000.0 / big            # some always go home again, or on to another country
func tick() -> void:                       # one day everywhere
	D.day = int(D.day) + 1
	for q in places: _town(q)
	_carts(); _trade(); _migrate(); for id in D.p.keys(): if D.p.has(id): _live(D.p[id])
	if int(D.day) % SEASON == 0: for q in places: var T: Dictionary = D.t[q.id]; T.hist.append(int(T.pop)); if T.hist.size() > 40: T.hist.pop_front()
	if int(D.day) % 5 == 0 and D.p.size() < 150: var id := _person(["millbrook", "pinegate", "highcrag", "ship", "orc", "port", "pass"][r.randi() % 7], r.randf_range(18.5, 29)); D.p[id].c = r.randf_range(3, 25); remember(D.p[id], "new_here", "", 2)
	if int(D.day) % 4 == 0:                  # nobody left who knows anyone: somebody new takes over the saloon
		var c := {}; for P in D.p.values(): if age(P) > 16: c[P.t] = int(c.get(P.t, 0)) + 1
		for q in places: if int(c.get(q.id, 0)) < 2: var id := _person(q.id, r.randf_range(20, 45)); remember(D.p[id], "new_here", "", 2); break
	while D.p.size() < 34: _person(["millbrook", "pinegate", "highcrag", "ship"][r.randi() % 4], r.randf_range(19, 40))
	if D.p.size() > 200:                   # quiet people nobody knows fade back into the crowd
		for id in D.p.keys():
			var P: Dictionary = D.p[id]
			if D.p.size() > 185 and not P.met and age(P) > 17 and P.kid.is_empty() and P.sp == "" and P.par.all(func(x): return not D.p.has(x)):
				for q in D.p.values(): q.tie.erase(id)
				D.p.erase(id)
func houses(t: String) -> int: var T: Dictionary = D.t[t]; return clampi(int((float(T.pop) - float(T.pop0)) / 26.0), -3, 14)
func here(t: String) -> Array: return D.p.values().filter(func(P): return P.t == t)
