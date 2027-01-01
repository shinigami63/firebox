extends RefCounted
# Real(ish) steam engine model in SI units. No nodes, so it can be tested on its own.

# engine types: driver radius, cylinder bore, weight, weight on the drivers, firebox, sound
const TYPES := {
	"loco": {name = "Consolidation", wheels = "2-8-0", wheel = .70, bore = .508, mass = 62000.0, adh = 54000.0, grate = 1.0, tone = 1.0},
	"ten": {name = "Ten-wheeler", wheels = "4-6-0", wheel = .92, bore = .545, mass = 66000.0, adh = 49000.0, grate = 1.08, tone = 1.10},
	"deca": {name = "Decapod", wheels = "2-10-0", wheel = .60, bore = .572, mass = 82000.0, adh = 73000.0, grate = 1.22, tone = .84}}
var kind := "loco"
var bore := .508
var wheel := .70
var adh := 54000.0
var big := 1.0               # firebox of this type
func become(k: String) -> void: var q: Dictionary = TYPES.get(k, TYPES.loco); kind = k; bore = q.bore; wheel = q.wheel; adh = q.adh; big = q.grate
const STROKE := 0.61

# condition and upgrades (set by the game)
var max_psi := 160.0
var grate := 1.0             # firebox size multiplier
var cyl := 1.0               # cylinder efficiency
var brake_k := 1.0
# every part wears on its own, 0..1
const PARTS := {"boiler": "Boiler", "pipes": "Steam pipes", "valves": "Valves", "bearings": "Bearings", "wheels": "Wheels", "brakes": "Brakes"}
var parts: Dictionary = {"boiler": 1.0, "pipes": 1.0, "valves": 1.0, "bearings": 1.0, "wheels": 1.0, "brakes": 1.0}
var oil := 1.0               # oil left in the boxes
var hot := 0.0               # bearing heat, seizes at 1
var strain := 0.0            # boiler close to bursting at 1
var leak := 0.0              # steam lost, kg/s
var drag := 0.0              # extra resistance from hot bearings, N
var fault := ""
var condition: float:
	get:
		var a := 0.0; var lo := 1.0
		for k in parts: a += parts[k]; lo = minf(lo, parts[k])
		return a / 6.0 * .75 + lo * .25
var care := 1.0
var thrift := 1.0           # a good fireman burns less for the same steam
func wear(k: String, a: float) -> void: parts[k] = clampf(parts[k] - a * care, .03, 1.0)
func wear_all(a: float) -> void: for k in parts: wear(k, a)
func brake_power() -> float: return brake_k * lerpf(.42, 1.0, parts.brakes)
var water_cap := 12000.0
var coal_cap := 5000.0

# controls
var regulator := 0.0         # 0..1
var reverser := 0.75         # -0.85..0.85 cutoff, sign = direction
var brake := 0.0             # 0..1
var injector := false
var blower := false
var sand := false
var door := 0.0

# state
var psi := 120.0
var chest := 0.0
var water := 0.72            # boiler glass 0..1
var fire := 190.0            # burning coal, kg
var fresh := 0.0             # coal still catching light, kg
var heat := 0.6              # firebox temperature 0..1
var tender_water := 8000.0
var tender_coal := 2400.0
var sand_left := 1.0
var brake_cyl := 0.0
var slip := 0.0              # extra wheel speed, m/s
var phase := 0.0             # driver angle, rad
var plug_blown := false
var broken := false

# outputs
var te := 0.0                # tractive effort at rail, N (signed)
var steam_use := 0.0         # kg/s
var burn := 0.0
var draft := 0.0
var safety := false
var exhaust := 0.0           # 0..1 strength of each chuff
var grip := 1.0
var used_coal := 0.0
var used_water := 0.0
var water_rate := 0.0        # smoothed change per minute, for the arrows on the dials
var psi_rate := 0.0

func choked() -> bool: return fire + fresh > 330.0 or fresh > 85.0
func rake() -> void: fresh = 0.0; fire = minf(fire, 215.0); heat = maxf(heat, .22)      # pull the choking coal out through the ash pan
func shovel(kg := 12.0) -> bool:
	if tender_coal < kg or fire + fresh > 420.0: return false
	tender_coal -= kg; used_coal += kg; fresh += kg
	return true

func step(dt: float, v: float, wet: float, frozen := 0.0) -> void:
	# --- fire
	draft = clampf(steam_use / 1.9, 0.0, 1.15) + (0.62 * (1.0 - clampf(steam_use / 1.2, 0.0, 1.0)) if blower else 0.0) + 0.06
	fresh = maxf(fresh, 0.0)
	var catch_ := minf(fresh, (0.55 + heat * 1.1) * dt * (0.5 + draft))
	fresh -= catch_; fire += catch_
	var depth := clampf(fire / 190.0, 0.0, 1.0) * (1.0 - clampf((fire + fresh - 330.0) / 160.0, 0.0, 0.7))
	burn = 0.25 * grate * big * depth * draft / 1.15 * (0.55 + 0.45 * heat)
	if plug_blown: burn = 0.0; fire = maxf(0.0, fire - 14.0 * dt)
	fire = maxf(0.0, fire - burn * thrift * dt)
	var tgt := clampf(depth * (0.45 + 0.6 * draft) - fresh * 0.0022 - door * 0.10, 0.0, 1.0)
	heat = move_toward(heat, tgt, dt * 0.035)
	# --- boiler: coal heat to steam, pressure from the energy balance
	var q: float = burn * 28.0e6 * lerpf(0.45, 0.70, heat) * lerpf(0.76, 1.0, parts.boiler)
	var gen := q / 2.05e6
	leak = pow(1.0 - parts.pipes, 2.0) * 0.6 * clampf(psi / 150.0, 0.0, 1.3)
	var cond_loss := 0.012 + psi * 0.00006 * (1.0 + frozen) + leak
	safety = psi > max_psi + (0.0 if not safety else -4.0)
	var relief := 1.6 if safety else 0.0
	var inj := 0.0
	if injector and tender_water > 1.0 and water < 1.0 and psi > 30.0:
		inj = minf(2.9, tender_water / dt); tender_water -= inj * dt; used_water += inj * dt
		water += inj * dt / 2600.0
	var boiling := gen + relief * 0.1
	water -= (steam_use + relief + cond_loss) * dt / 2600.0
	water = clampf(water, 0.0, 1.0)
	psi += (gen - steam_use - relief - cond_loss - inj * 0.27) * dt / 3.6
	psi = clampf(psi, 0.0, max_psi + 8.0)
	water_rate = lerpf(water_rate, (inj - steam_use - relief - cond_loss) * 60.0 / 2600.0, minf(1.0, dt * .8)); psi_rate = lerpf(psi_rate, (gen - steam_use - relief - cond_loss - inj * 0.27) * 60.0 / 3.6, minf(1.0, dt * .5))
	if water <= 0.02 and fire > 40.0 and not plug_blown: plug_blown = true
	# --- cylinders
	var cut := absf(reverser); var dir := signf(reverser)
	var w := absf(v) + absf(slip)
	var rps := w / (TAU * wheel)
	var open := pow(clampf(regulator, 0.0, 1.0), 1.4)
	var flow_drop := clampf(steam_use / maxf(0.05, open * 4.6), 0.0, 0.9)
	var ctgt: float = psi * (0.0 if regulator < 0.02 or broken else clampf(open * 3.2, 0.0, 1.0)) * (1.0 - 0.45 * flow_drop) * lerpf(.86, 1.0, parts.pipes)
	chest = lerpf(chest, ctgt, clampf(dt * (3.0 if ctgt > chest else 1.6), 0.0, 1.0))
	var expn := cut * (1.0 - log(maxf(cut, 0.05))) if cut > 0.04 else 0.0
	var back := 2.0 + w * w * 0.045 * cut * (.49 / (wheel * wheel))
	var mep := maxf(0.0, chest * minf(expn, 0.97) - back) if cut > 0.04 else 0.0
	if chest < 3.0: mep = 0.0
	var torque_var: float = 1.0 + (1.0 - parts.valves) * .22 * sin(2.0 * phase + .6) + 0.13 * cos(4.0 * phase) * clampf(1.0 - rps * 0.4, 0.0, 1.0)
	var pull: float = 0.85 * mep * 6895.0 * bore * bore * STROKE / (wheel * 2.0) * cyl * lerpf(0.74, 1.0, parts.valves) * torque_var
	var rho := 0.45 + chest * 0.0325
	steam_use = 4.0 * PI * 0.25 * bore * bore * STROKE * cut * rho * rps * 1.22 if chest > 3.0 and cut > 0.04 else 0.0
	exhaust = clampf(mep / 95.0, 0.0, 1.0) * clampf(0.35 + cut, 0.0, 1.0)
	# --- adhesion
	var mu := lerpf(0.27, 0.17, wet)
	if sand and sand_left > 0.0: mu += 0.09; sand_left = maxf(0.0, sand_left - dt / 240.0)
	var lim: float = adh * 9.81 * mu * lerpf(.86, 1.0, parts.wheels)
	if slip > 0.05: lim *= 0.72
	grip = clampf(1.0 - pull / maxf(lim, 1.0), 0.0, 1.0)
	if pull > lim or slip > 0.05:
		slip = clampf(slip + (pull - lim) / 9000.0 * dt - 0.4 * dt, 0.0, 14.0)
		te = minf(pull, lim) * dir
	else:
		slip = 0.0; te = pull * dir
	var wheel_v := v + slip * dir
	phase = fposmod(phase + wheel_v / wheel * dt, TAU)
	# --- wear, by use
	var av := absf(v); var km := av * dt / 1000.0
	oil = maxf(0.0, oil - km / 42.0)
	wear("bearings", km * (.0026 if oil > .12 else .016)); wear("valves", km * (.0020 + .0022 * clampf(cut - .4, 0.0, .5))); wear("pipes", km * .0026 * (psi / 140.0)); wear("boiler", km * .0022 + (dt * .0007 if water < .12 and fire > 60.0 else 0.0)); wear("wheels", km * .0018 + slip * dt * .0004 + maxf(0.0, brake_cyl - .85) * minf(av, 10.0) * dt * .0009); wear("brakes", brake_cyl * av * dt * .000045)
	var ht: float = clampf((.62 - parts.bearings) * 1.5 * clampf(av / 13.0, 0.0, 1.5) + (.75 * clampf(av / 11.0, 0.0, 1.3) if oil < .06 else 0.0), 0.0, 1.15)
	hot = move_toward(hot, ht, dt * (.012 if ht > hot else .03)); drag = hot * hot * 11000.0 * clampf(av, 0.0, 1.0)
	if hot >= 1.0 and not broken: broken = true; fault = "bearing"; parts.bearings = .05
	# a tired boiler can burst: too much pressure, or cold water on a red-hot plate
	var sr := 0.0
	if parts.boiler < .34: sr = (.34 - parts.boiler) * .16 * clampf((psi - max_psi * .72) / (max_psi * .25), 0.0, 1.2)
	if parts.boiler < .5 and water < .07 and fire > 70.0 and inj > 0.0: sr += .09
	strain = clampf(strain + (sr if sr > 0.0 else -.05) * dt, 0.0, 1.0)
	# --- brakes: air pressure builds and bleeds
	brake_cyl = move_toward(brake_cyl, brake, dt * (0.55 if brake > brake_cyl else 0.8))
