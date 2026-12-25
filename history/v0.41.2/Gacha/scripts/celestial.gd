extends "res://Gacha/scripts/canvas.gd"
const LIGHTS = [preload("res://Gacha/effects/flash.png"), preload("res://Gacha/effects/flash1.png"),
	preload("res://Gacha/effects/flash2.png"), preload("res://Gacha/effects/flash3.png")]
const STARS = [preload("res://Gacha/effects/shining0.png"), preload("res://Gacha/effects/shining1.png")]
const CENTER_RING = Vector2(576, 296)
const PAD = Vector2(576, 473)

func arc(pos, r, a, b, col, w = 1.0, n = 76):
	if r >= 1 and col.a > 0.002: draw_arc(pos, r, a, b, n, col, w, true)

func guide_ring(pos, r, clock, ink, q, full = true):
	if q < 0.006: return
	var radius = r
	var cyan = ink.lerp(ICE, 0.62)
	var white = ink.lerp(Color.WHITE, 0.58)
	var origin = clock * 0.079
	var d = Vector2.ZERO
	draw_set_transform(pos)
	arc(d, radius, 0, TAU, fade(ink, 0.35 * q), 1.25, 144)
	arc(d, radius * 0.955, 0, TAU, fade(ink, 0.51 * q), 1.0, 144)
	arc(d, radius * 0.79, 0, TAU, fade(cyan, 0.28 * q), 1.0, 120)
	for i in 12:
		var a = origin + i * TAU / 12.0
		var u = Vector2.from_angle(a)
		var v = u.orthogonal()
		var pt = u * radius
		var major = i % 3 == 0
		arc(d, radius * 0.986, a + 0.051, a + PI / 6 - 0.051, fade(white, q * (0.68 if major else 0.35)), 1.6, 19)
		if i % 2 == 0: arc(d, radius * 1.032, - a + 0.052, - a + 0.89, fade(ink, q * 0.76), 1.35, 29)
		draw_polyline(PackedVector2Array([pt * 0.948 - v * 6, pt * 1.023, pt * 0.948 + v * 6, pt * (0.834 if major else 0.897), pt * 0.948 - v * 6]), fade(ink, q * 0.83), 1.25, true)
		spark(pt * 0.978, (7.0 if major else 4.0), fade(white, q))
		if full:
			var t = 0.35 * q if i % 2 else 0.67 * q
			draw_line(pt * 0.953, Vector2.from_angle(a + PI * 2.0 / 3) * radius * 0.953, fade(cyan, 0.41 * t), 1.0, true)
			var b = - origin * 0.84 + i * TAU / 12.0
			var planet = Vector2.from_angle(b) * radius * 0.793
			arc(planet, 5, 0, TAU, fade(ink, t), 1.1, 24)
			gem(planet, 2.6, fade(white, t))
	if full:
		for i in 96:
			if i % 8 == 0: continue
			var u = Vector2.from_angle(origin + i * TAU / 96.0)
			draw_line(u * radius * 0.948, u * radius * (0.919 if i % 4 == 0 else 0.934), fade(ink, q * 0.68), 1.0, true)
		for i in 5:
			var a = clock * 0.21 + i * TAU / 5
			var pt = Vector2.from_angle(a) * radius * 1.031
			var t = 0.58 + 0.35 * sin(clock * 2.0 + i)
			fog(pt, 18, 18, fade(ink, t * q))
			spark(pt, 7.0 + 8.0 * t, fade(white, t * q))
	draw_set_transform(Vector2.ZERO)

func floor_ring(p, r, clock, ink, q):
	if q < 0.002: return
	fog(p, r * 1.18, r * 0.24, fade(ink, 0.51 * q))
	draw_set_transform(p, 0.0, Vector2(1.0, 0.172))
	for j in 4:
		var a = clock * (0.4 if j % 2 else - 0.55) + j * 0.7
		var rad = r * (1.0 - j * 0.118)
		arc(Vector2.ZERO, rad, 0, TAU, fade(ink.lerp(LIGHT, 0.21 * j), q * 0.73), 2.2, 124)
		for k in 4:
			var start_angle = a + k * PI / 2.0
			arc(Vector2.ZERO, rad - 6, start_angle, start_angle + 1.17, fade(ink.lerp(Color.WHITE, 0.41), q * 0.58), 4.0, 32)
	for j in 12:
		var dir = Vector2.from_angle(clock * 0.24 + float(j) * PI / 6.0)
		var next = Vector2.from_angle(clock * 0.24 + float(j + 4) * PI / 6.0)
		draw_line(dir * r * 0.865, next * r * 0.865, fade(ink, 0.61 * q), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	for i in 12:
		var a = clock * 0.24 + i * PI / 6.0
		var point = p + Vector2(cos(a), 0.172 * sin(a)) * 0.876 * r
		fog(point, 19, 15, fade(ink, 0.75 * q))
		spark(point, 5.4 + 2.0 * sin(a), fade(Color.WHITE, q))

func pulse(p, r, ink, k):
	if k <= 0.005: return
	fog(p, r * 1.15, r * 0.44, fade(ink, k * 0.81))
	fog(p, r * 1.2, r * 0.038, fade(ink, k))
	fog(p, r, 0.012 * r + 1.0, fade(Color.WHITE, k))
	fog(p, r * 0.024, r * 0.51, fade(ink, k))
	spark(p, r * 0.18, fade(Color.WHITE, k))

func stage_light(at, t, opening, flip, power, color):
	var charge = smoothstep(0.04, 0.98, opening)
	var arrival = 1.0 - smoothstep(0.01, 0.59, t)
	var core = sin(PI * flip)
	var intensity = clampf(charge * (0.36 + power * 0.64) + core * 0.58, 0.0, 1.0)
	var ink = ICE.lerp(color, smoothstep(0.76, 1.5, t))
	var lower = PAD + Vector2(0.0, 12.0)
	fog(at, 392.0, 324.0, fade(ink, 0.24 * intensity))
	guide_ring(at, 218.0 + 14.0 * core + 20.0 * arrival, now * 2.7 + opening * 2.0, ink, intensity * (0.91 - 0.41 * arrival))
	floor_ring(lower, 260 + 74.0 * charge, now * 2.3 + opening * 1.78, ink, charge)
	for j in 22:
		var spread = fposmod(float(j) * 3.71, 1.0) - 0.5
		var x = at.x + spread * lerpf(436.0, 166.0, charge * arrival)
		var span = 78.0 + 346.0 * (0.52 + 0.45 * cos(j * 11.0 + now * 2.7))
		var hue = Color.WHITE if j % 5 == 0 else ink
		var k = intensity * (0.145 + 0.09 * sin(j + now * 3.0)) * (1.0 + 2.0 * arrival)
		var w = 1.0 + fposmod(j * 2.83, 7.0)
		gradient(Rect2(x - w * 0.5, lower.y - span, w, span), fade(hue, 0.0), fade(hue, k), true)
	for j in 46:
		var a = now * (0.37 + 0.01 * j) + j * 1.54
		var h = fposmod(now * (0.16 + 0.027 * (j % 5)) + 0.069 * j, 1.0)
		var point = Vector2(at.x + cos(a) * (53.0 + fposmod(j * 23.8, 202.0)) * (1.0 - 0.28 * h), lower.y - 472.0 * h)
		var scale_q = sin(h * PI) * intensity
		if j % 3 == 0:
			spark(point, 7.6, fade(LIGHT, scale_q))
			fog(point, 12.0, 12.0, fade(ink, 0.5 * scale_q))
		else:
			draw_line(point, point + Vector2(-2 * sin(a), 5.0 + j % 11), fade(ink, 0.86 * scale_q), 1.3, true)
	var w = 18.0 + 160.0 * (1.0 - charge) + 122.0 * (arrival + core)
	var sun = maxf(0.65 * arrival * charge, core)
	fog(at, w * 1.9, 452.0, fade(ink, 0.38 * intensity + 0.41 * sun))
	fog(at, w * 0.53, 536.0, fade(Color.WHITE, sun * 0.69))
	pulse(lower, 395.0, ink, 0.45 * intensity + 0.5 * sun)
	for j in 2:
		var tex = STARS[j]
		var k = 155.0 + 75.0 * charge
		draw_texture_rect(tex, Rect2(at - Vector2(k, k * 1.78), Vector2(2 * k, k * 3.56)), false, fade(ink, 0.52 * intensity))
	if charge > 0.0 and (arrival > 0.0 or core > 0.0):
		var src = LIGHTS[int(now * 16.0) % 4]
		for side in [1.0, -1.0]:
			draw_set_transform(at, 0.0, Vector2(1, side))
			draw_texture_rect(src, Rect2(-246.0, -70.0, 492.0, 335.0), false, fade(ink, sun * 0.77))
		draw_set_transform(Vector2.ZERO)
		pulse(at, 390.0, ink, sun)
	if t > 1.12:
		var v = clampf((t - 1.12) / 0.78, 0.0, 1.0)
		if v < 1.0:
			var radius = 118.0 + 340.0 * (1.0 - pow(1.0 - v, 2.0))
			arc(at, radius, 0.0, TAU, fade(ink, 0.61 * pow(1.0 - v, 1.4)), 1.0 + 5.0 * (1.0 - v), 144)
			for i in 28:
				var dir = Vector2.from_angle(i * TAU / 28.0 + i * 0.02)
				var pt = at + dir * radius * (0.7 + 0.27 * sin(i * 11.0))
				draw_line(pt - dir * 19.0 * (1.0 - v), pt, fade(LIGHT, 1.0 - v), 1.7, true)

func star_row(pos, n, pt = 14, col = GOLD):
	if n <= 0:
		mid("★ 0", pos.x, pos.y, pt, col, BODY)
		return
	var line = ""
	for i in n: line += "★ "
	mid(line.strip_edges(), pos.x, pos.y, pt, col, BODY)
