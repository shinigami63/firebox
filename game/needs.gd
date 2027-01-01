extends RefCounted
# The man himself: food, rest, health, spirits and how clean he is, all 0 to 1 and moved by the clock of the game; what he has learned by doing; and what he carries to eat.
# A full meal feels good for about eight hours, a night's sleep lasts a day. Nothing bad happens without a warning first, and nobody dies of a busy afternoon.
const DEF := {food = .78, clean = .7, starve = 0.0, coat = false}
const KEYS := ["food", "rest", "hp", "mood", "clean"]
const NAME := {"food": "Food", "rest": "Rest", "hp": "Health", "mood": "Spirits", "clean": "Clean"}
const ICON := {"food": "food", "rest": "moon", "hp": "heart", "mood": "smile", "clean": "drop"}
const WORD := {"food": ["Starving", "Hungry", "Peckish", "Fed", "Full"], "rest": ["Exhausted", "Tired", "A little tired", "Rested", "Wide awake"], "hp": ["In danger", "Ill", "Weak", "Well", "Strong"], "mood": ["Miserable", "Low", "Flat", "Content", "Cheerful"], "clean": ["Filthy", "Grimy", "Dusty", "Tidy", "Fresh"]}
# name, price, how much it fills, days it keeps (0 = for good), raw = only for the pan, spirits, rest, follows the price of
const FOOD := {
	"bread": ["Bread", .05, .24, 4, false, .0, .0, "grain"], "cheese": ["Cheese", .08, .22, 9, false, .01, .0, "cattle"], "apple": ["Apple", .02, .09, 12, false, .01, .0, "grain"], "sausage": ["Smoked sausage", .07, .28, 5, false, .01, .0, "cattle"], "beans": ["Tinned beans", .10, .34, 0, false, .0, .0, "goods"], "pie": ["Slice of pie", .08, .24, 3, false, .04, .0, "grain"],
	"oats": ["Oats", .03, .0, 0, true, .0, .0, "grain"], "potato": ["Potatoes", .03, .0, 20, true, .0, .0, "grain"], "eggs": ["Eggs", .06, .0, 8, true, .0, .0, "grain"], "bacon": ["Bacon", .08, .0, 9, true, .0, .0, "cattle"], "coffee": ["Coffee", .06, .0, 0, true, .0, .0, "goods"], "fish": ["Trout", .0, .0, 2, true, .0, .0, "fish"],
	"stew": ["Stew in the tin", .0, .62, 2, false, .05, .0, ""], "flask": ["Flask of coffee", .0, .02, 2, false, .02, .09, ""]}
const SHOP := ["bread", "cheese", "sausage", "apple", "beans", "pie", "oats", "potato", "eggs", "bacon", "coffee"]
# what goes in, how many plates come out, how much one fills, spirits
const COOK := [["Porridge", {"oats": 1}, 1, .45, .01], ["Eggs and bacon", {"eggs": 1, "bacon": 1}, 1, .70, .06], ["Potato and sausage stew", {"potato": 2, "sausage": 1}, 2, .62, .05], ["Beans and bacon", {"beans": 1, "bacon": 1}, 2, .62, .04], ["Fried trout with potatoes", {"fish": 1, "potato": 1}, 1, .85, .09], ["Pot of coffee", {"coffee": 1}, 2, .02, .03]]
const SK := {"drive": "Driving", "fire": "Firing", "strong": "Strength", "charm": "Charm", "trade": "Trade", "ride": "Riding"}
const GIFT := {"engines": ["drive", "fire"], "people": ["charm"], "strong": ["strong"], "numbers": ["trade"]}
var game
var asleep := false
var stage := {}              # the last warning given, so that none is given twice
var said_at := {}
func setup(g) -> void: game = g
func d() -> Dictionary: return game.st.d
func me() -> Dictionary:                 # older games learn here what they did not know yet
	var m: Dictionary = game.st.d.me
	if not m.has("food") or not m.get("sk", {}).has("drive"): _mend(m)
	return m
func _mend(m: Dictionary) -> void:
	for k in DEF: if not m.has(k): m[k] = DEF[k]
	for k in [["rest", .9], ["hp", 1.0], ["mood", .7]]: if not m.has(k[0]): m[k[0]] = k[1]
	if typeof(m.get("sk")) != TYPE_DICTIONARY: m.sk = {}
	if not m.sk.has("drive"):      # somebody who has been at it for a while is no beginner
		var km := float(d().get("km", 0.0)); var met := 0; if game.st.life != null: for p in game.st.life.D.p.values(): met += 1 if p.get("met", false) else 0
		m.sk = {"drive": km * .8, "fire": km * .5, "strong": km * .25, "charm": met * 1.5, "trade": float(d().get("trips", 0)) * .6, "ride": 0.0}; for k in GIFT.get(m.get("gift", ""), []): m.sk[k] = float(m.sk[k]) + 32.0
	if typeof(d().get("grub")) != TYPE_ARRAY: d().grub = []
	var b: Dictionary = d().bag; if int(b.get("food", 0)) > 0: add(d().grub, "bread", int(b.food)); add(d().grub, "beans", int(b.food)); b.erase("food")
	if int(b.get("fish", 0)) > 0: add(d().grub, "fish", int(b.fish)); b.erase("fish")
func val(k: String) -> float: return clampf(float(me().get(k, .5)), 0.0, 1.0)
func step_of(v: float) -> int: return 0 if v < .08 else (1 if v < .28 else (2 if v < .48 else (3 if v < .80 else 4)))
func word(k: String) -> String: return WORD[k][step_of(val(k))]
func up(k: String, a: float) -> void: var m := me(); m[k] = clampf(float(m[k]) + a, 0.0, 1.0)
# ---------- skills
func lv(k: String) -> int: return clampi(1 + int(sqrt(float(me().sk.get(k, 0.0)) / 8.0)), 1, 10)
func part(k: String) -> float:
	var l := lv(k); if l >= 10: return 1.0
	return clampf((float(me().sk.get(k, 0.0)) - 8.0 * (l - 1) * (l - 1)) / (8.0 * (2 * l - 1)), 0.0, 1.0)
func learn(k: String, a: float) -> void:
	var was := lv(k); var m := me(); m.sk[k] = float(m.sk.get(k, 0.0)) + a * (1.5 if GIFT.get(m.get("gift", ""), []).has(k) else 1.0); var l := lv(k)
	if l > was: tell("%s %d. %s" % [SK[k], l, gives(k)], 4.0); game.sound.ui("coin", -14.0); steam()
func gives(k: String) -> String:
	var n := lv(k) - 1
	match k:
		"drive": return "Engine wears %d%% less, passengers ride %d%% softer" % [int(n * 1.5), n * 3]
		"fire": return "The same fire burns %d%% less coal" % int(n * 1.5)
		"strong": return "You tire %d%% slower and shovel %d%% faster" % [n * 2, int(n * 2.5)]
		"charm": return "People warm to you %d%% faster" % (n * 4)
		"trade": return "Shops ask %d%% less, shippers say yes more often" % n
	return "Your horse runs %d%% faster" % int(n * 1.5)
func less(k: String, a: float) -> float: return 1.0 - a * (lv(k) - 1)
func steam() -> void:                    # what you have learned shows in the engine
	if game.tr == null or game.tr.steam == null: return
	game.tr.steam.care = (.75 if me().get("gift", "") == "engines" else 1.0) * less("drive", .015); game.tr.steam.thrift = less("fire", .015)
func warm_to() -> float: return (1.0 + .04 * (lv("charm") - 1)) * (.8 if val("mood") < .25 else 1.0) * (.8 if val("clean") < .15 else 1.0)
func price(v: float) -> float: return maxf(.01, snappedf(v * less("trade", .01), .01))
func pace() -> float: return minf(minf(lerpf(.78, 1.0, clampf(val("food") / .18, 0, 1)), lerpf(.74, 1.0, clampf(val("rest") / .15, 0, 1))), .82 if ill() else 1.0)
func swing() -> float: return .75 * less("strong", .025) / pace()
func shovelled() -> void: var m := me(); m.rest = maxf(0.0, m.rest - .00012 * less("strong", .02)); m.food = maxf(0.0, m.food - .00006); learn("fire", .12); learn("strong", .05)
func ill() -> bool: return val("hp") < .35
# ---------- time
func winter() -> bool: return game.st.season() == 3
func cold() -> bool:
	if game.mode != "foot" or me().coat or asleep or game.foot.indoors(): return false
	var h: float = game.world.hour; var dark := h > 21.5 or h < 5.5; return winter() or (dark and game.st.season() != 1)
func hours(h: float) -> void:
	if h <= 0.0: return
	var m := me(); var f: float = m.food; var tough: float = (.67 if m.get("gift", "") == "strong" else 1.0) * less("strong", .02); var ho = game.get("home"); var at: Dictionary = ho.around() if ho != null else {}
	m.food = maxf(0.0, f - h * (.022 if asleep else .060))
	if not asleep: m.rest = maxf(0.0, m.rest - h * .040 * tough * (1.3 if f < .15 else 1.0) * (1.25 if ill() else 1.0)); m.clean = maxf(0.0, m.clean - h * (.052 if game.mode == "drive" else .024))
	m.starve = float(m.starve) + h * (.6 if asleep else 1.0) if m.food <= 0.0 else maxf(0.0, float(m.starve) - h * 4.0); var c := cold(); var a := 0.0
	if m.starve > 24.0: a -= .016
	if m.rest < .02 and not asleep: a -= .005
	if c: a -= .009 if winter() else .004; m.rest = maxf(0.0, m.rest - h * .012); m.mood = maxf(0.0, m.mood - h * .015)
	if a == 0.0 and m.food > .2 and (m.rest > .15 or asleep): a = .010 if asleep else .005
	m.hp = clampf(m.hp + a * h, 0.02, 1.0)
	var want: float = .62 + float(at.get("comfort", 0)) * .025 + (.08 if at.get("kind", "") in ["cot", "house"] else 0.0) + (.14 if at.get("kind", "") == "saloon" else 0.0) + (.06 if m.get("sp", "") != "" and int(m.get("away", 0)) == 0 else 0.0) - (.30 if f < .12 else 0.0) - (.18 if m.rest < .15 else 0.0) - (.20 if ill() else 0.0) - (.10 if m.clean < .15 else 0.0)
	m.mood = clampf(lerpf(m.mood, clampf(want, 0.0, 1.0), 1.0 - exp(-h * .04)), 0.0, 1.0)
	if not asleep: _warn(m, c)
	if m.hp < .06 and game.mode == "foot" and not game.modal and not asleep and game.foot.with == "" and not game.fade.visible: collapse()
func _warn(m: Dictionary, c: bool) -> void:
	var S := {"food": 4 if m.starve > 20.0 else (3 if m.food <= 0.0 else (2 if m.food < .13 else (1 if m.food < .30 else 0))), "rest": 2 if m.rest < .12 else (1 if m.rest < .28 else 0), "hp": 2 if m.hp < .18 else (1 if m.hp < .35 else 0), "mood": 1 if m.mood < .24 else 0, "clean": 1 if m.clean < .10 else 0, "cold": 1 if c else 0}
	const T := {"food": ["You're getting hungry", "You're hungry. You tire faster and your arms are slow", "You haven't eaten all day. Get something inside you", "You feel faint. Without food you'll fall ill"], "rest": ["You're getting tired", "You can hardly keep your eyes open. Find a bed"], "hp": ["You're ill. Eat, sleep and see a doctor", "You're very ill. Get to a doctor today"], "mood": ["Your spirits are low. Company, music or a good meal would help"], "clean": ["You're black with soot. A wash would do you good"], "cold": ["You're cold. A coat or a fire would help"]}
	var now: float = float(game.world.day) * 24.0 + game.world.hour
	for k in S:
		var s: int = S[k]; var w := int(stage.get(k, 0)); if s < w: stage[k] = s if s == 0 or now - float(said_at.get(k, -99.0)) > 1.0 else w
		if s > w and now - float(said_at.get("any", -99.0)) > .12: stage[k] = s; said_at[k] = now; said_at["any"] = now; tell(T[k][s - 1], 4.0); return      # one at a time
func tell(t: String, secs := 3.0) -> void:
	if game.mode == "drive": game.hud.say(t, secs)
	elif game.mode == "foot": game.ui.toast(t)
func collapse() -> void:                 # the long neglect comes due: a doctor's bill and a lost day, not the end
	var m := me(); game.foot.stick = Vector2.ZERO; game.st.charge(5.0, "The doctor"); d().book.append([int(d().day), "ill", "You collapsed, and woke up in the doctor's back room.", ""]); m.hp = .5; asleep = true
	await game._fade(func(): game._pass(20.0); m.food = .6; m.rest = .8; m.starve = 0.0; m.hp = .5; game._keep()); asleep = false; tell("You collapsed. Somebody carried you to the doctor. He wants $5, and wants you to eat", 5.0)
func doctor() -> void: var m := me(); m.hp = minf(1.0, m.hp + .40); m.starve = 0.0; learn("charm", .5)
# ---------- things to eat
func day() -> int: return int(d().day)
func count(L: Array, k: String) -> int:
	var n := 0; for q in L: if q[0] == k: n += int(q[1])
	return n
func add(L: Array, k: String, n := 1, dd := -1) -> void:
	if dd < 0: dd = day()
	for q in L: if q[0] == k and int(q[2]) == dd: q[1] = int(q[1]) + n; return
	L.append([k, n, dd])
func take(L: Array, k: String) -> int:       # the oldest first. Gives back the day it was bought, or -1
	var b := -1; for i in L.size(): if L[i][0] == k and int(L[i][1]) > 0 and (b < 0 or int(L[i][2]) < int(L[b][2])): b = i
	if b < 0: return -1
	var dd := int(L[b][2]); L[b][1] = int(L[b][1]) - 1; if int(L[b][1]) <= 0: L.remove_at(b)
	return dd
func keeps(L: Array, k: String, slow := 1.0) -> int:      # days left for the oldest one, -1 = for good
	var n := int(FOOD[k][3] * slow); if n == 0: return -1
	var o := 9999; for q in L: if q[0] == k: o = mini(o, n - (day() - int(q[2])))
	return maxi(o, 0)
func kinds(L: Array, raw = null) -> Array: return FOOD.keys().filter(func(k): return count(L, k) > 0 and (raw == null or FOOD[k][4] == raw))
func spoil(L: Array, slow := 1.0) -> int:
	var n := 0
	for q in L.duplicate():
		if not FOOD.has(q[0]): L.erase(q)
		elif int(FOOD[q[0]][3]) > 0 and day() - int(q[2]) > int(FOOD[q[0]][3] * slow): n += int(q[1]); L.erase(q)
	return n
func new_day() -> void:
	me(); var n := spoil(d().grub); if n > 0: tell("Some of the food in your bag went bad", 3.0)
	if d().get("cot") is Dictionary: spoil(d().cot.food, 1.6)
	for k in d().houses: if d().houses[k].has("food"): spoil(d().houses[k].food, 1.6)
func fill(a: float, mood := 0.0, rest := 0.0) -> void:
	var m := me(); m.food = minf(1.0, m.food + a); m.mood = minf(1.0, m.mood + mood); m.rest = minf(1.0, m.rest + rest); if a > .05: m.ate = day()
	if m.food > .1: m.starve = 0.0
func eat(L: Array, k: String) -> bool:
	if not FOOD.has(k) or FOOD[k][4] or take(L, k) < 0: return false
	var F: Array = FOOD[k]; fill(F[2], F[5], F[6]); return true
func can_cook(L: Array, B: Array, r: Array) -> bool: return r[1].keys().all(func(k): return count(L, k) + count(B, k) >= int(r[1][k]))
func cook(L: Array, B: Array, r: Array) -> bool:      # eaten hot, and what is left goes into the lunch tin. Home-cooked lifts the spirits
	if not can_cook(L, B, r): return false
	for k in r[1]: for i in int(r[1][k]): if take(L, k) < 0: take(B, k)
	if r[1].has("coffee"): fill(.02, .03, .10); add(B, "flask", 1)
	else:
		fill(r[3], r[4])
		if int(r[2]) > 1: add(B, "stew", int(r[2]) - 1)
	return true
# ---------- sleep. bed = how good it is, 0 to 1
func sleep(h: float, bed: float, comfort := 0.0) -> void:
	var m := me(); var r: float = m.rest; asleep = true; game._pass(h); asleep = false; m = me(); m.rest = maxf(r, minf(bed, r + h * .115 * (.45 + .55 * bed))); m.mood = clampf(m.mood + (comfort * .012 - (.05 if bed < .7 else 0.0)) * minf(1.0, h / 7.0), 0.0, 1.0); stage.erase("rest")
# ---------- a movement of the body, if the body is there to make it. cb runs when it is done, in the dark
func body():
	var b = game.get("me_body"); return b if b is Object and is_instance_valid(b) and b.has_method("act") and game.mode == "foot" else null
func act(kind: String, at: Transform3D, secs: float, cb := Callable()) -> void:      # without cb: only the movement, no darkness
	var b = body()
	if b != null:
		game.ui.close(); var fin := [false]; var t0 := Time.get_ticks_msec(); b.act(kind, at, secs, func(): fin[0] = true)
		while not fin[0] and Time.get_ticks_msec() - t0 < int(secs * 1000.0) + 3000 and is_instance_valid(game): await game.get_tree().process_frame
	if cb.is_valid(): game.ui.close(); await game._fade(cb)
func then(cb: Callable) -> void:         # back to the page you came from, unless you are already busy with something or somebody else
	if game.mode in ["foot", "drive"] and not game.modal and game.foot.with == "": cb.call()
