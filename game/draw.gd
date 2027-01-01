extends RefCounted
# Small vector icon set and colours, drawn by code so they are always sharp.
const INK := Color(.07, .06, .05)
const PANEL := Color(.085, .075, .065, .88)
const LINE := Color(.93, .87, .74, .16)
const CREAM := Color(.95, .91, .81)
const DIM := Color(.95, .91, .81, .62)
const BRASS := Color(.88, .66, .30)
const EMBER := Color(.96, .42, .14)
const RED := Color(.88, .25, .18)
const GREEN := Color(.53, .76, .42)
const BLUE := Color(.45, .70, .86)
static func icon(c: CanvasItem, n: String, p: Vector2, r: float, col: Color) -> void:
	var w := maxf(2.0, r * .13)
	var P := func(a: Array) -> PackedVector2Array:
		var o := PackedVector2Array()
		for q in a: o.append(p + Vector2(q[0], q[1]) * r)
		return o
	var line := func(a: Array): c.draw_polyline(P.call(a), col, w, true)
	var fill := func(a: Array): c.draw_colored_polygon(P.call(a), col)
	match n:
		"whistle":
			fill.call([[-.15, .8], [.15, .8], [.15, .25], [.35, .2], [.35, -.35], [.15, -.45], [-.15, -.45], [-.35, -.35], [-.35, .2], [-.15, .25]])
			for k in [-1, 0, 1]: line.call([[k * .18, -.6], [k * .42, -.95]])
		"bell": fill.call([[-.6, .45], [-.42, .2], [-.38, -.3], [-.2, -.6], [0, -.68], [.2, -.6], [.38, -.3], [.42, .2], [.6, .45]]); c.draw_circle(p + Vector2(0, .62) * r, r * .16, col); line.call([[0, -.68], [0, -.9]])
		"sand":
			fill.call([[-.5, -.7], [.5, -.7], [.12, 0], [-.12, 0]])
			for k in 5: c.draw_circle(p + Vector2([-.35, -.12, .12, .36, 0][k], [.55, .35, .6, .5, .82][k]) * r, r * .09, col)
		"shovel": line.call([[.7, -.75], [.02, -.02]]); line.call([[.52, -.9], [.88, -.6]]); fill.call([[-.08, -.18], [.2, .1], [-.02, .5], [-.45, .75], [-.75, .8], [-.72, .5], [-.45, .05]])
		"drop": fill.call([[0, -.85], [.3, -.35], [.5, .1], [.48, .42], [.28, .7], [0, .8], [-.28, .7], [-.48, .42], [-.5, .1], [-.3, -.35]])
		"blower":
			for k in 3:
				var y := -.45 + k * .45
				line.call([[-.75, y + .1], [-.4, y - .1], [0, y + .08], [.35, y - .1], [.75, y + .06]])
		"phone": fill.call([[-.8, -.35], [-.55, -.62], [.55, -.62], [.8, -.35], [.8, -.1], [.45, -.1], [.4, -.3], [-.4, -.3], [-.45, -.1], [-.8, -.1]]); fill.call([[-.28, -.12], [.28, -.12], [.62, .6], [.62, .75], [-.62, .75], [-.62, .6]]); c.draw_circle(p + Vector2(0, .33) * r, r * .17, INK)
		"cam": fill.call([[-.8, -.38], [-.4, -.38], [-.25, -.62], [.25, -.62], [.4, -.38], [.8, -.38], [.8, .6], [-.8, .6]]); c.draw_circle(p + Vector2(0, .1) * r, r * .3, INK); c.draw_circle(p + Vector2(0, .1) * r, r * .17, col)
		"pause": fill.call([[-.5, -.65], [-.15, -.65], [-.15, .65], [-.5, .65]]); fill.call([[.15, -.65], [.5, -.65], [.5, .65], [.15, .65]])
		"fire": fill.call([[.05, -.9], [.3, -.4], [.55, -.05], [.58, .35], [.35, .7], [0, .82], [-.35, .7], [-.58, .35], [-.5, 0], [-.3, -.2], [-.22, .05], [-.05, -.35]])
		"coal": fill.call([[-.75, .55], [-.5, -.05], [-.1, -.5], [.35, -.35], [.75, .1], [.8, .55]])
		"up": fill.call([[0, -.6], [.6, .3], [-.6, .3]])
		"down": fill.call([[0, .6], [.6, -.3], [-.6, -.3]])
		"flat": fill.call([[-.5, -.13], [.5, -.13], [.5, .13], [-.5, .13]])
		"talk": fill.call([[-.8, -.6], [.8, -.6], [.8, .35], [-.1, .35], [-.5, .78], [-.45, .35], [-.8, .35]])
		"list":
			for k in 3: line.call([[-.35, -.55 + k * .55], [.8, -.55 + k * .55]]); c.draw_circle(p + Vector2(-.7, -.55 + k * .55) * r, r * .11, col)
		"book": fill.call([[-.85, -.6], [-.08, -.45], [-.08, .72], [-.85, .55]]); fill.call([[.85, -.6], [.08, -.45], [.08, .72], [.85, .55]])
		"eye":
			var ey := PackedVector2Array(); for i in 25: var a := i / 24.0 * TAU; ey.append(p + Vector2(cos(a) * r, sin(a) * r * .58 * absf(sin(a)) ** .35))
			c.draw_polyline(ey, col, 2.4, true); c.draw_circle(p, r * .30, col, true, -1, true)
		"map": line.call([[-.8, -.5], [-.27, -.75], [.27, -.45], [.8, -.7], [.8, .5], [.27, .75], [-.27, .45], [-.8, .7], [-.8, -.5]]); line.call([[-.27, -.75], [-.27, .45]]); line.call([[.27, -.45], [.27, .75]])
		"stake": fill.call([[-.12, -.8], [.12, -.8], [.12, .4], [0, .85], [-.12, .4]]); fill.call([[.12, -.8], [.8, -.55], [.12, -.3]])
		"close": line.call([[-.5, -.5], [.5, .5]]); line.call([[.5, -.5], [-.5, .5]])
