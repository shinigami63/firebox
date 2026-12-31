extends RefCounted
# Picks what somebody says from who they are, what happened to them and how things stand, and says it in their own voice.
var L := {}                  # line id -> words
var G := {}                  # topic -> [ids]
var packs := {}              # voice -> [index, bytes]
var used := {}               # person + topic -> last line, so nobody repeats himself at once
const M := ["am_michael", "am_fenrir", "am_puck", "am_onyx", "am_eric", "bm_fable", "bm_lewis", "bm_daniel"]
const F := ["af_heart", "af_bella", "af_sarah", "af_kore", "af_nova", "bf_emma", "bf_isabella"]
func _init() -> void:
	for l in FileAccess.get_file_as_string("res://voice/people.txt").split("\n"):
		if l == "" or l[0] == "#" or not "|" in l: continue
		var id: String = l.get_slice("|", 0); L[id] = l.substr(id.length() + 1); var t := id.rstrip("0123456789"); if not G.has(t): G[t] = []
		G[t].append(id)
func voice(P: Dictionary, a: float) -> Array:       # which recorded voice, and how high
	var h: int = absi(hash(P.id + "v")); if a < 14.0 or P.get("j", "") == "child": return ["kid_boy" if P.s == "m" else "kid_girl", lerpf(1.10, .94, minf(1.0, a / 14.0))]
	if P.s == "m": return ["bm_george" if a > 60 and h % 3 == 0 else M[h % M.size()], (.93 if a > 58 else 1.0) + (h / 11 % 7 - 3) * .012]
	return [F[h % F.size()], (.94 if a > 58 else 1.0) + (h / 11 % 7 - 3) * .012]
func stream(v: String, id: String) -> AudioStream:
	if not packs.has(v):
		if packs.size() > 4: packs.erase(packs.keys()[0])
		var p := "res://voice/pk_%s" % v; if not FileAccess.file_exists(p + ".bin"): return null
		packs[v] = [JSON.parse_string(FileAccess.get_file_as_string(p + ".json")), FileAccess.get_file_as_bytes(p + ".bin")]
	var e = packs[v][0].get(id); if e == null: return null
	return AudioStreamOggVorbis.load_from_buffer(packs[v][1].slice(int(e[0]), int(e[0] + e[1])))
func pick(P: Dictionary, topic: String) -> String:
	var A: Array = G.get(topic, []); if A.is_empty(): return ""
	var k: String = P.id + topic; var i: int = (absi(hash(k)) + int(used.get(k, 0))) % A.size(); used[k] = int(used.get(k, 0)) + 1; return A[i]
func hello(P: Dictionary, life, me: Dictionary, hour: float) -> String:
	var a: float = life.age(P); if P.j == "child": return pick(P, "own_") if "me" in P.par else pick(P, "ch_")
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
	var o := randf(); if o < .14 and hour < 9: return pick(P, "morn")
	if o < .14 and hour > 18: return pick(P, "eve")
	if o < .22 and life.season() == 3: return pick(P, "winter")
	return pick(P, "re_mid")
func mind(P: Dictionary, life, me: Dictionary) -> String:       # "how are things?"
	if P.j == "child": return pick(P, "own_") if "me" in P.par and life.age(P) > 4 else pick(P, "ch_")
	var n := int(P.get("tn", 0)); var T: Dictionary = life.D.t[P.t]; var O := []        # [weight, topic]
	for m in P.mem.slice(0, 4):
		var ago: int = int(life.D.day) - int(m[0]); var k: String = {"came_by_ship": "ship", "hurt_at_work": "hurt", "opened_shop": "shop", "first_job": "firstjob", "helped_by": "helped", "lost_job": "lostjob", "new_here": "new", "lost_child": "lost_child"}.get(m[1], m[1])
		if G.has("mem_" + k) and ago < 30: O.append([float(m[3]) * exp(-ago / 14.0) * 1.2, "mem_" + k])
	O.append([1.1 if P.w != "rest" else .35, "want_" + P.w]); O.append([.9 if n < 2 else .3, "job_" + P.j]); O.append([.55, "town_" + ("good" if T.good > .52 else ("mid" if T.good > .3 else "bad"))])
	if T.short != "" and G.has("no_" + T.short): O.append([1.25, "no_" + T.short])
	for e in life.D.news.slice(0, 14): if e[4] == P.t or e[1] == "ship": var k: String = String(e[1]).get_slice("_", 0); if G.has("gos_" + k) and e[2] != P.id and e[3] != P.id: O.append([.5, "gos_" + k]); break
	if P.sp == "me": O = [[1.0, "sp_money"], [.9, "sp_happy"], [.8, "sp_idea"]] + O.slice(0, 2)
	var best := "want_rest"; var bv := -1.0
	for o in O:
		if not G.has(o[1]): continue
		var v: float = o[0] * randf_range(.45, 1.3) * (.22 if o[1] in P.get("told", []) else 1.0); if v > bv: bv = v; best = o[1]
	var td: Array = P.get("told", []); td.append(best); if td.size() > 5: td.pop_front()
	P.told = td; return pick(P, best)
