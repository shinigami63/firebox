extends RefCounted
# Picks what somebody says from who they are, what happened to them and how things stand, and says it in their own voice.
var L := {}                  # line id -> words
var G := {}                  # topic -> [ids]
var packs := {}              # voice -> [index, bytes]
var used := {}               # person + topic -> last line, so nobody repeats himself at once
const M := ["am_michael", "am_fenrir", "am_puck", "am_onyx", "am_eric", "bm_fable", "bm_lewis", "bm_daniel"]
const F := ["af_heart", "af_bella", "af_sarah", "af_kore", "af_nova", "bf_emma", "bf_isabella"]
var game
var ix := {}                 # voice -> {line id -> [pack, start, length]}: which lines this voice has recorded
var mx := Mutex.new(); var busy := {}
func _init() -> void:
	for f in ["people", "people2"]:
		for l in FileAccess.get_file_as_string("res://voice/%s.txt" % f).split("\n"):
			if l == "" or l[0] == "#" or not "|" in l: continue
			var id: String = l.get_slice("|", 0); L[id] = l.substr(id.length() + 1); var t := id.rstrip("0123456789"); if not G.has(t): G[t] = []
			G[t].append(id)
func knows(v: String) -> Dictionary:
	if not ix.has(v):
		var o := {}
		for k in ["pk_", "pk2_"]:
			var p: String = "res://voice/" + k + v + ".json"; if not FileAccess.file_exists(p): continue
			var d = JSON.parse_string(FileAccess.get_file_as_string(p)); if d is Dictionary: for id in d: o[id] = [k + v, int(d[id][0]), int(d[id][1])]
		ix[v] = o
	return ix[v]
func voice_of(P: Dictionary) -> String: return voice(P, game.st.life.age(P) if game and P.has("b") else 30.0)[0]
func fit(line: String, v: String) -> String:       # the same kind of line, but one this voice has recorded
	var K := knows(v); if K.is_empty() or K.has(line): return line
	var A: Array = G.get(line.rstrip("0123456789"), []).filter(func(q): return K.has(q)); return A[randi() % A.size()] if A.size() > 0 else line
func warm(P: Dictionary) -> void:                  # fetch somebody's voice while you are still walking up to them
	var v := voice_of(P); for k in ["pk_", "pk2_"]:
		var n: String = k + v; mx.lock(); var go: bool = not packs.has(n) and not busy.has(n) and FileAccess.file_exists("res://voice/%s.bin" % n); if go: busy[n] = 1
		mx.unlock(); if go: WorkerThreadPool.add_task(_fetch.bind(n))
func _fetch(n: String) -> void:
	var b := FileAccess.get_file_as_bytes("res://voice/%s.bin" % n); mx.lock()
	while packs.size() > 5: packs.erase(packs.keys()[0])
	packs[n] = b; busy.erase(n); mx.unlock()
func voice(P: Dictionary, a: float) -> Array:       # which recorded voice, and how high
	var h: int = absi(hash(P.id + "v")); if a < 14.0 or P.get("j", "") == "child": return ["kid_boy" if P.s == "m" else "kid_girl", lerpf(1.10, .94, minf(1.0, a / 14.0))]
	if P.s == "m": return ["bm_george" if a > 60 and h % 3 == 0 else M[h % M.size()], (.93 if a > 58 else 1.0) + (h / 11 % 7 - 3) * .012]
	return [F[h % F.size()], (.94 if a > 58 else 1.0) + (h / 11 % 7 - 3) * .012]
func stream(v: String, id: String) -> AudioStream:
	var e = knows(v).get(id); if e == null: return null
	mx.lock(); var has: bool = packs.has(e[0]); mx.unlock(); if not has: _fetch(e[0])
	mx.lock(); var b: PackedByteArray = packs.get(e[0], PackedByteArray()); mx.unlock(); if b.size() < e[1] + e[2]: return null
	return AudioStreamOggVorbis.load_from_buffer(b.slice(e[1], e[1] + e[2]))
func pick(P: Dictionary, topic: String) -> String:
	var A: Array = G.get(topic, []); if A.is_empty(): return ""
	var K := knows(voice_of(P)); var B := A.filter(func(q): return K.has(q)); if B.size() > 0: A = B
	var k: String = P.id + topic; var i: int = (absi(hash(k)) + int(used.get(k, 0))) % A.size(); used[k] = int(used.get(k, 0)) + 1; return A[i]
func hello(P: Dictionary, life, me: Dictionary, hour: float) -> String:
	var a: float = life.age(P); if P.j == "child": return pick(P, "own_") if "me" in P.par else pick(P, ["ch_", "ch_", "child_ask_", "child_brag_"][randi() % 4])
	if P.sp == "me":
		if int(me.get("away", 0)) >= 3: return pick(P, "sp_long")
		if P.md < .3: return pick(P, "sp_angry")
		return pick(P, "sp_home" if randf() < .7 else "sp_happy")
	if not P.met:
		if a > 38 and P.n[1] > .45 and me.get("son", true): return pick(P, "hi_father")
		return pick(P, "hi_warm" if P.n[1] > .58 else ("hi_proud" if P.n[4] > .72 else ("hi_shy" if P.n[2] < .32 else "hi_cold")))
	if P.get("love", "") == "me": return pick(P, "re_love")
	if P.u < -12: return pick(P, "re_low")
	if P.u > 34: return pick(P, "re_high")
	if hour > 22.8 or hour < 3.5: return pick(P, "late_")
	if hour < 6.2: return pick(P, "early_")
	var o := randf(); if o < .14 and hour < 9: return pick(P, "morn")
	if o < .14 and hour > 18: return pick(P, "eve")
	if o < .22 and life.season() == 3: return pick(P, "winter")
	return pick(P, "re_mid")
func mind(P: Dictionary, life, me: Dictionary) -> String:       # "how are things?"
	if P.j == "child": return pick(P, "own_") if "me" in P.par and life.age(P) > 4 else pick(P, ["ch_", "child_play_", "child_ask_", "child_brag_"][randi() % 4])
	var n := int(P.get("tn", 0)); var T: Dictionary = life.D.t[P.t]; var O := []        # [weight, topic]
	for m in P.mem.slice(0, 4):
		var ago: int = int(life.D.day) - int(m[0]); var k: String = {"came_by_ship": "ship", "hurt_at_work": "hurt", "opened_shop": "shop", "first_job": "firstjob", "helped_by": "helped", "lost_job": "lostjob", "new_here": "new", "lost_child": "lost_child"}.get(m[1], m[1])
		if G.has("mem_" + k) and ago < 30: O.append([float(m[3]) * exp(-ago / 14.0) * 1.2, "mem_" + k])
	O.append([1.1 if P.w != "rest" else .35, "want_" + P.w]); O.append([.9 if n < 2 else .3, "job_" + P.j]); O.append([.55, "town_" + ("good" if T.good > .52 else ("mid" if T.good > .3 else "bad"))])
	if T.short != "" and G.has("no_" + T.short): O.append([1.25, "no_" + T.short])
	for e in life.D.news.slice(0, 14): if e[4] == P.t or e[1] == "ship": var k: String = String(e[1]).get_slice("_", 0); if G.has("gos_" + k) and e[2] != P.id and e[3] != P.id: O.append([.5, "gos_" + k]); break
	if game: O.append_array(_more(P, life, me, T))
	if P.sp == "me": O = [[1.0, "sp_money"], [.9, "sp_happy"], [.8, "sp_idea"]] + O.slice(0, 2)
	var best := "want_rest"; var bv := -1.0
	for o in O:
		if not G.has(o[1]): continue
		var v: float = o[0] * randf_range(.45, 1.3) * (.22 if o[1] in P.get("told", []) else 1.0); if v > bv: bv = v; best = o[1]
	var td: Array = P.get("told", []); td.append(best); if td.size() > 9: td.pop_front()
	P.told = td; return pick(P, best)
func _more(P: Dictionary, life, me: Dictionary, T: Dictionary) -> Array:       # where we are, what time it is, and what is on this person's mind
	var O := []; var d: Dictionary = game.st.d; var h: float = game.world.hour; var a: float = life.age(P); var k := absi(hash(P.id)); var u = game.foot.under; var in_: String = u[3].m if u.size() > 3 and u[3] != null and u[2] else ""; var here: String = game.foot.here(); var rail: bool = life.rail.has(P.t)
	if in_ == "saloon" and P.j != "barkeep":
		if game.foot.tf.pi_id == P.id and game.foot.tf.nodes.has(P.id) and game.foot.tf.nodes[P.id].pose == "piano": O.append([1.9, "piano_"])
		else: O.append([1.1, "pub_morning_" if h < 11.0 else ("pub_noon_" if h < 16.0 else "pub_night_")])
	if in_ == "hotel": O.append([1.3, "guest_"])
	if here != "" and P.t != here: O.append([1.4, "visit_"])
	O.append([.42, ["spring_", "summer_", "autumn_", "snow_"][clampi(int(life.season()), 0, 3)]])
	if int(d.day) % 7 == 0: O.append([.6, "sunday_"])
	if P.c < 4.0: O.append([.7, "broke_"])
	elif P.c > 250.0: O.append([.6, "rich_"])
	if P.hp < .45: O.append([.9, "sick_"])
	if a > 50.0: O.append([.75, "old_tale_"])
	O.append_array([[.45, "rumour_"], [.34, "dog_"], [.34, "dream_"]]); if T.short != "grain": O.append([.34, "food_"])
	if P.j in ["fireman", "smith", "old", "driver"]: O.append([.85, "advice_"])
	if not rail: O.append([.6, "noway_rail_"])
	elif d.lines.any(func(l): return l.get("stops", []).any(func(q): return q.id == P.t)): O.append([.9, "thanks_rail_"])
	else: O.append([.42, "train_hate_" if k % 3 == 0 else "train_like_"])
	if d.get("father") != null:
		if a > 35.0: O.append([.62, "father_"])
		if float(d.loan) > 1.0: O.append([.4, "debt_"])
	if P.sp == "" and me.get("sp", "") == "" and a > 18.0 and absf(a - game.pages.age()) < 16.0:
		if P.get("love", "") == "" and P.u > 12.0 and game.pages.chem(P) > .5: O.append([.7, "shy_love_"])
	if P.get("love", "") == "me" and life.D.p.values().any(func(q): return q.id != P.id and int(q.get("tog", -9)) == int(d.day)): O.append([1.5, "jealous_"])
	if P.tie.values().any(func(v): return float(v) < -45.0): O.append([.55, "feud_"])
	return O
