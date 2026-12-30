extends RefCounted
# Real(ish) steam engine model in SI units. No nodes, so it can be tested on its own.

const BORE := 0.508
const STROKE := 0.61
const WHEEL := 0.70          # driver radius, m
const LOCO_MASS := 62000.0
const ADH_MASS := 54000.0

# condition and upgrades (set by the game)
var max_psi := 160.0
var grate := 1.0             # firebox size multiplier
var cyl := 1.0               # cylinder efficiency
var brake_k := 1.0
var condition := 1.0         # 0..1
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

func shovel(kg := 12.0) -> bool:
	if tender_coal < kg or fire + fresh > 420.0: return false
	tender_coal -= kg; used_coal += kg; fresh += kg
	return true

func step(dt: float, v: float, wet: float, frozen := 0.0) -> void:
	# --- fire
	draft = clampf(steam_use / 1.9, 0.0, 1.15) + (0.30 if blower else 0.0) + 0.06
	fresh = maxf(fresh, 0.0)
	var catch_ := minf(fresh, (0.55 + heat * 1.1) * dt * (0.5 + draft))
	fresh -= catch_; fire += catch_
	var depth := clampf(fire / 190.0, 0.0, 1.0) * (1.0 - clampf((fire + fresh - 330.0) / 160.0, 0.0, 0.7))
	burn = 0.25 * grate * depth * draft / 1.15 * (0.55 + 0.45 * heat)
	if plug_blown: burn = 0.0; fire = maxf(0.0, fire - 14.0 * dt)
	fire = maxf(0.0, fire - burn * dt)
	var tgt := clampf(depth * (0.45 + 0.6 * draft) - fresh * 0.0022 - door * 0.10, 0.0, 1.0)
	heat = move_toward(heat, tgt, dt * 0.035)
	# --- boiler: coal heat to steam, pressure from the energy balance
	var q := burn * 28.0e6 * lerpf(0.45, 0.70, heat) * lerpf(0.82, 1.0, condition)
	var gen := q / 2.05e6
	var cond_loss := 0.012 + psi * 0.00006 * (1.0 + frozen)
	safety = psi > max_psi + (0.0 if not safety else -4.0)
	var relief := 1.6 if safety else 0.0
	var inj := 0.0
	if injector and tender_water > 1.0 and water < 1.0 and psi > 30.0:
		inj = minf(2.3, tender_water / dt); tender_water -= inj * dt; used_water += inj * dt
		water += inj * dt / 2600.0
	var boiling := gen + relief * 0.1
	water -= (steam_use + relief + cond_loss) * dt / 2600.0
	water = clampf(water, 0.0, 1.0)
	psi += (gen - steam_use - relief - cond_loss - inj * 0.27) * dt / 3.6
	psi = clampf(psi, 0.0, max_psi + 8.0)
	if water <= 0.02 and fire > 40.0 and not plug_blown: plug_blown = true
	# --- cylinders
	var cut := absf(reverser); var dir := signf(reverser)
	var w := absf(v) + absf(slip)
	var rps := w / (TAU * WHEEL)
	var open := pow(clampf(regulator, 0.0, 1.0), 1.4)
	var flow_drop := clampf(steam_use / maxf(0.05, open * 4.6), 0.0, 0.9)
	var ctgt := psi * (0.0 if regulator < 0.02 or broken else clampf(open * 3.2, 0.0, 1.0)) * (1.0 - 0.45 * flow_drop)
	chest = lerpf(chest, ctgt, clampf(dt * (3.0 if ctgt > chest else 1.6), 0.0, 1.0))
	var expn := cut * (1.0 - log(maxf(cut, 0.05))) if cut > 0.04 else 0.0
	var back := 2.0 + w * w * 0.045 * cut
	var mep := maxf(0.0, chest * minf(expn, 0.97) - back) if cut > 0.04 else 0.0
	if chest < 3.0: mep = 0.0
	var torque_var := 1.0 + 0.13 * cos(4.0 * phase) * clampf(1.0 - rps * 0.4, 0.0, 1.0)
	var pull := 0.85 * mep * 6895.0 * BORE * BORE * STROKE / (WHEEL * 2.0) * cyl * lerpf(0.78, 1.0, condition) * torque_var
	var rho := 0.45 + chest * 0.0325
	steam_use = 4.0 * PI * 0.25 * BORE * BORE * STROKE * cut * rho * rps * 1.22 if chest > 3.0 and cut > 0.04 else 0.0
	exhaust = clampf(mep / 95.0, 0.0, 1.0) * clampf(0.35 + cut, 0.0, 1.0)
	# --- adhesion
	var mu := lerpf(0.27, 0.17, wet)
	if sand and sand_left > 0.0: mu += 0.09; sand_left = maxf(0.0, sand_left - dt / 240.0)
	var lim := ADH_MASS * 9.81 * mu
	if slip > 0.05: lim *= 0.72
	grip = clampf(1.0 - pull / maxf(lim, 1.0), 0.0, 1.0)
	if pull > lim or slip > 0.05:
		slip = clampf(slip + (pull - lim) / 9000.0 * dt - 0.4 * dt, 0.0, 14.0)
		te = minf(pull, lim) * dir
	else:
		slip = 0.0; te = pull * dir
	var wheel_v := v + slip * dir
	phase = fposmod(phase + wheel_v / WHEEL * dt, TAU)
	# --- brakes: air pressure builds and bleeds
	brake_cyl = move_toward(brake_cyl, brake, dt * (0.55 if brake > brake_cyl else 0.8))
