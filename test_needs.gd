extends Node
# The life of the man without pictures: several kinds of days played through and the bars printed, an old save without any of this, every action at home, the walk through the cottage, eating and napping in the cab.
var g; var N; var F; var bad := 0
func f(k := 1): for i in k: await get_tree().process_frame
func ok(n: String, c: bool, more := ""): bad += 0 if c else 1; print("OK   " if c else "BAD  ", n, "   ", more)
func bars() -> String: return "food %.2f rest %.2f health %.2f spirits %.2f clean %.2f" % [N.val("food"), N.val("rest"), N.val("hp"), N.val("mood"), N.val("clean")]
func fresh(): g.st.d.me.merge({food = .78, rest = .9, hp = 1.0, mood = .7, clean = .7, starve = 0.0, coat = false}, true); N.stage.clear()
func live(h: float, shovels := 0, drive := true):       # awake for h hours, in minutes, as the game does it
	g.mode = "drive" if drive else "foot"; var n := int(h * 60.0); for i in n: N.hours(1.0 / 60.0); g.world.hour = fposmod(g.world.hour + 1.0 / 60.0, 24.0)
	for i in int(shovels * h): N.shovelled()
	g.mode = "foot"
func night(h: float, bed: float, c := 0.0):
	var r: float = N.val("rest"); N.asleep = true; for i in int(h * 10): N.hours(.1)
	N.asleep = false; N.me().rest = maxf(r, minf(bed, r + h * .115 * (.45 + .55 * bed))); N.up("mood", c * .012); g.world.hour = 6.0
func days(nm: String, n: int, meals: Array, bed: float, comfort: float, shovels: int, work: float, wash: bool):       # meals: [hour, fill, spirits, cost]
	fresh(); g.world.hour = 6.0; var cost := 0.0; var low := 1.0; print("-- ", nm)
	for day in n:
		var h := 6.0; var s := ""
		for m in meals + [[22.0, 0.0, 0.0, 0.0]]:
			var a := minf(maxf(0.0, work - (h - 6.0)), m[0] - h); live(a, shovels); live(m[0] - h - a, 0, false); h = m[0]; low = minf(low, N.val("food")); s += " %d:00 f%.2f r%.2f |" % [int(h), N.val("food"), N.val("rest")]; if m[1] > 0.0: N.fill(m[1], m[2]); cost += m[3]
		if wash: N.me().clean = 1.0
		print("   day ", day + 1, s, "  evening: ", bars()); night(8.0, bed, comfort); print("           morning: ", bars(), " pace %.2f" % N.pace())
	print("   costs $%.2f a day, lowest food %.2f" % [cost / n, low]); return low
func _ready():
	seed(5); g = load("res://game/main.tscn").instantiate(); add_child(g)
	while g.mode != "title": await f()
	g.st.path = "user://needs.json"; g.start(true, true); await get_tree().create_timer(2.0).timeout; F = g.foot; N = g.needs; g.hush(); g.ui.close(); g.set_physics_process(false)
	var t0: Dictionary = g.st.d.me.duplicate(true)
	await days("home-cooked: porridge, bread and cheese, stew. 10 hours of work with the shovel", 4, [[6.3, .45, .01, .03], [12.5, .46, .01, .13], [19.0, .62, .05, .07]], .87, 1, 110, 10.0, true); ok("a man who eats and sleeps stays well", N.val("hp") > .95 and N.val("mood") > .55 and N.val("rest") > .8, bars())
	await days("one saloon meal a day and a bunk", 4, [[13.0, .68, .05, .25]], .74, 0, 110, 10.0, false); ok("poor living shows, but doesn't kill", N.val("hp") > .6 and N.val("mood") < .6, bars())
	await days("two saloon meals, no work with the shovel, own bed with four comforts", 3, [[8.0, .68, .05, .25], [17.0, .68, .05, .25]], .95, 4, 0, 8.0, true); ok("an easy life lifts him", N.val("mood") > .66, bars())
	fresh(); g.world.hour = 6.0; print("-- nothing to eat at all, sleeping at home"); var fell := -1.0
	for day in 7:
		live(16.0, 60); var e := bars(); night(8.0, .87); print("   day ", day + 1, " evening: ", e, "  starving for %d hours" % int(N.me().starve)); if fell < 0.0 and N.val("hp") < .35: fell = day + 1
		if N.val("hp") < .06: break
	ok("hunger harms only after a long time", fell >= 3.0, "ill on day %d" % int(fell))
	fresh(); N.me().food = 1.0; var k := 0.0; while N.val("food") > .48: live(.1, 0, false); k += .1
	ok("a full meal feels good for 7 to 9 hours", k > 7.0 and k < 9.2, "%.1f h" % k)
	fresh(); N.me().food = .8; N.me().rest = .15; var hh := 0.0; while N.val("rest") < .86: night(.5, .87); hh += .5
	ok("a night of 7 to 9 hours is enough", hh >= 6.0 and hh <= 9.0, "%.1f h" % hh); g.st.d.me = t0
	# skills
	var l0: int = N.lv("drive"); for i in 12: N.learn("drive", 8.0)
	ok("driving grows", N.lv("drive") > l0 and g.tr.steam.care < 1.0, "level %d, %s, care %.2f" % [N.lv("drive"), N.gives("drive"), g.tr.steam.care]); ok("the gift gives a start", N.lv({"engines": "fire", "people": "charm", "strong": "strong", "numbers": "trade"}[g.st.d.me.gift]) >= 3)
	# food goes off, food is bought, cooked and eaten
	g.st.d.grub = []; var B: Array = g.st.d.grub; N.add(B, "bread", 2); N.add(B, "beans", 2); N.add(B, "potato", 2); N.add(B, "sausage", 1); g.st.d.day = int(g.st.d.day) + 6; ok("bread goes bad, tins don't", N.spoil(B) == 3 and N.count(B, "beans") == 2 and N.count(B, "bread") == 0, str(B)); N.add(B, "sausage", 1)
	g.st.d.me.food = .2; ok("stew for two meals", N.cook([], B, N.COOK[2]) and N.count(B, "stew") == 1 and N.val("food") > .8, bars())
	# an old save
	var old: Dictionary = g.st.d.duplicate(true); for q in ["cot", "grub"]: old.erase(q)
	for q in ["food", "clean", "starve", "coat", "sk"]: old.me.erase(q)
	old.bag = {"food": 3, "fish": 2, "stakes": 4}; old.km = 120.0; old.trips = 14; var fl := FileAccess.open("user://old.json", FileAccess.WRITE); fl.store_string(JSON.stringify(old)); fl.close(); var keep: String = g.st.path; g.st.path = "user://old.json"; ok("an old save loads", g.st.load_()); g.st.begin_life(); g.home.cot(); N.me()
	ok("and gets a home, a stomach and his experience", g.home.cot().mine and g.st.d.me.has("food") and N.lv("drive") >= 3 and N.count(g.st.d.grub, "fish") == 2 and N.count(g.st.d.grub, "bread") >= 3, "%s driving %d bag %s" % [bars(), N.lv("drive"), g.st.d.grub]); g.st.path = keep
	# the cottage: is it there, can you walk in and reach everything, and is everything solid
	var T: Dictionary = g.world.towns.town("millbrook"); var q: Dictionary = T.b.filter(func(z): return z.m == "cottage")[0]; g.world.update(1.0, q.t.origin, 9999); await f(40); var at := func(x: float, z: float): F.pos = F._loc(q.t * Vector3(x, 0, z)); F.air = false; F.climb = {}; F.gy = q.t.origin.y + .3; F.gy = F.floor_at(F.pos)[0]; F.under = F.floor_at(F.pos)
	g.set_physics_process(true); g.world.set_time(10.0, true)
	var go := func(x: float, z: float) -> bool:
		var goal: Vector2 = F._loc(q.t * Vector3(x, 0, z))
		for i in 600:
			var dd: Vector2 = goal - F.pos; if dd.length() < .22: F.stick = Vector2.ZERO; return true
			F.yaw = atan2(-dd.x, -dd.y); F.stick = Vector2(0, -.6); await get_tree().process_frame
		F.stick = Vector2.ZERO; return false
	F.pos = Vector2(62.0, 5.0); F.gy = F.base.origin.y + .57; var way_ok := true
	for p in [[75.5, 6.5], [82.0, 13.0], [89.0, 18.5], [91.0, 23.0]]: var w: Vector3 = T.base * Vector3(p[0], 0, p[1]); var l: Vector3 = q.t.affine_inverse() * w; way_ok = await go.call(l.x, l.z) and way_ok
	ok("down the path from the platform to the porch", way_ok, str(F.pos)); ok("in at the door", await go.call(0.0, 1.2) and g.home.at_home(), "height %.2f" % (F.gy - q.t.origin.y))
	for s in [["bed", -1.45, -1.0], ["trunk", -1.55, -.25], ["wash", -2.05, 1.5], ["stove", 1.2, -1.35], ["larder", 2.45, -1.75], ["table", 1.2, .55]]:
		at.call(0.0, .2); var r: bool = await go.call(s[1], s[2]); var c: Array = g.home.SPOT[s[0]]; var dl: Vector3 = Vector3((c[0] + c[2]) * .5, 0, (c[1] + c[3]) * .5) - q.t.affine_inverse() * F.wp(); var dw: Vector3 = F.base.basis.inverse() * (q.t.basis * dl); F.yaw = atan2(-dw.x, -dw.z); await f(3); ok("walk to the %s" % s[0], r and F.act_id == "home_" + s[0], "'%s' at %s" % [F.act, (q.t.affine_inverse() * F.wp()).snapped(Vector3(.1, .1, .1))])
	var inn := 0; for kk in g.world.towns.ROOM.cottage.block: var cx: float = (kk[0] + kk[2]) * .5; var cz: float = (kk[1] + kk[3]) * .5; var w: Vector3 = q.t * Vector3(cx, .3, cz); if not g.world.towns.feel(w)[1]: inn += 1
	ok("all furniture is solid", inn == 0)
	# every action
	at.call(0.0, 0.0); await f(3); g.home.use("stove"); await f(4); ok("the stove burns", g.home.lit()); g.st.d.cot.food = []; N.add(g.st.d.cot.food, "oats", 1); g.st.d.me.food = .2; await g.home.cook(g.home.place("cot"), N.COOK[0]); await f(60); ok("porridge", N.val("food") > .55, bars())
	await g.home.wash(g.home.place("cot")); await f(60); ok("washed", N.val("clean") > .95); g.st.d.me.rest = .2; var d0 := int(g.st.d.day); g.world.set_time(21.5, true); await g.home.rest(g.home.place("cot"), g.home.night()); await f(60); ok("slept at home", N.val("rest") > .8 and int(g.st.d.day) == d0 + 1 and absf(g.world.hour - 6.0) < .2, "%s hour %.1f" % [bars(), g.world.hour])
	for c in ["bed", "stove", "table", "larder", "trunk"]: g.home.use(c); await f(4); ok("page " + c, g.modal or c == "stove" and g.home.lit()); g.ui.close()
	g.st.d.cash = 30.0; g.home.cot().up = ["bed", "rug", "lamp", "chair", "pics", "curtain"]; g.home.dress(); ok("better bed", g.home.place("cot").bed > .94 and g.home.place("cot").comfort == 6)
	# in the cab
	g.home.cot(); g.foot.pos = g.foot.cab_point(); g.ui.close(); g.accept(g.st.d.jobs[0]); await f(90); g.board(); await f(120); ok("driving", g.mode == "drive"); g.st.d.grub = [["bread", 2, int(g.st.d.day)]]; g.st.d.me.food = .2; g.hud.layout(); ok("the tin shows when hungry", g.hud.hungry()); g.home.tin(); await f(5); ok("tin open", g.ui.kind == "tin"); g.home.munch(g.st.d.grub, "bread", g.home.tin); await f(4); ok("ate in the cab", N.val("food") > .4 and N.count(g.st.d.grub, "bread") == 1, bars()); g.ui.close()
	g.st.d.me.rest = .3; var hr: float = g.world.hour; await g.home.nap(2.0); await f(40); ok("napped in the cab", N.val("rest") > .4 and N.val("rest") < .56 and absf(fposmod(g.world.hour - hr, 24.0) - 2.0) < .3, bars())
	N.me().hp = .05; g.st.d.job = null; g.st.d.erase("run"); g.enter_office(); await f(10); g.ui.close(); N.hours(.01); await f(90); ok("collapse brings the doctor", N.val("hp") > .4 and N.val("food") > .5, bars())
	print("needs: ", "ALL OK" if bad == 0 else "%d BAD" % bad); print("DONE"); get_tree().quit()
