extends "res://render/canvas.gd"

var sweep = []
var t = 0.0

func _draw():
	for c in sweep:
		if c.is_print:
			print_glints(c)
			continue
		var n = c.rank
		if n == 0 or c.k <= 0.01 or c.locked: continue
		var col = Color("ffde8c") if n == 1 else Color("ffe9b8")
		var size = c.w / 260.0
		var phase = t + c.index * 0.56
		for i in (25 if n == 2 else 13):
			var p = Vector2.ZERO
			var u = fposmod(phase / (4.5 + i % 6) + i * 0.61803, 1)
			if i % 3 == 0:
				p = Vector2.from_angle(i * 1.82 + phase * 0.36) * (60 + 19 * sin(i * 81.35)) + Vector2(0, -59)
			else:
				p = Vector2((-1 if (i % 2) == 1 else 1) * (119 + 8 * sin(i * 37 + phase * 0.71)), 159 - 278 * u)
				if p.y > 100: p.x *= 1.0 - pow((p.y - 100) / 69, 1.5) * 0.58
			var x = p.x * cos(c.tilt.y)
			var z = - p.x * sin(c.tilt.y)
			var y = p.y * cos(c.tilt.x) - z * sin(c.tilt.x)
			var k = 1.0 - (p.y * sin(c.tilt.x) + z * cos(c.tilt.x)) / 945
			var point = c.pos + Vector2(x, y) * size / k
			var w = pow(0.5 + 0.5 * sin(phase * (2.8 + (i % 5) * 0.19) + i * 4.1), 2) * c.k
			if w < 0.035: continue
			var tint = col if n == 1 else [Color("abfbff"), Color("ffbeff"), Color("fff6c2")][i % 3]
			var r = (3.3 + (i % 4) * 2.5) * (0.18 + 0.92 * w) * size
			if i % 3: glow(point, r * 1.79, fade(tint, 0.63 * w))
			star(point, r, fade(tint, w))
			if i % 2: star(point, 0.48 * r, fade(Color.WHITE, w))
		if n:
			var w = pow(0.5 + 0.5 * cos(phase * 2.55), 3) * c.k
			var point = c.pos + Vector2(0, - (196 if n == 2 else 185) * size)
			star(point, 8 + 7 * w, fade(Color.WHITE, 0.86 * w))

const JEWELS = [Vector2(443.5, 123), Vector2(443.5, 1659), Vector2(43, 310),
	Vector2(844, 310), Vector2(43, 1615), Vector2(844, 1615)]

const WHEAT = [Vector2(108, 1493), Vector2(819, 429), Vector2(75, 508), Vector2(797, 1408),
	Vector2(63, 638), Vector2(823, 1121), Vector2(99, 1402), Vector2(772, 1492)]
const PRISM = [Color("a8fcff"), Color("ffd6fc"), Color("ffefb4"), Color("c1c8ff")]

func print_glints(c):
	if c.k <= 0.01: return
	var clock = (t + c.index * 0.683) / 7.2
	var si = Vector2(sin(c.tilt.x), sin(c.tilt.y))
	var co = Vector2(cos(c.tilt.x), cos(c.tilt.y))
	var size = c.w / 260.0
	var side = signf(c.sprite.rotation)
	for i in [4, 12, 23][c.rank]:
		var a = TAU * (clock * (2 + i % 4) + i * 0.38197)
		var amount = pow(0.5 + 0.5 * cos(a), 5.0) * c.k
		if amount < 0.03: continue
		var gem = i < JEWELS.size()
		var ornament = i - JEWELS.size()
		var stalk = not gem and ornament < WHEAT.size()
		var px
		if gem: px = JEWELS[i]
		elif stalk: px = WHEAT[ornament]
		else:
			px = Vector2((32.0 if i % 2 else 855.0) + 9.0 * sin(TAU * clock + i), 1550.0 - 1160.0 * fposmod(clock + i * 0.61803, 1.0))
		if side and (px.x - 443.5) * side < 0.0: continue
		if stalk: amount *= 0.74
		elif not gem: amount *= 0.62 * sin(PI * fposmod(clock + i * 0.61803, 1.0))
		if i == 0: px = Vector2(232.0, 11.0)
		elif i == 1: px = Vector2(443.5, 1261.0)
		else: px.y = clampf(105.0 + (px.y - 270.0) * 0.845, 100.0, 1245.0)
		var p = (px - Vector2(443.5, 665.25)) * (260.0 / 887.0)
		var depth = 1.0 - (si.x * p.y - co.x * si.y * p.x) / 1200.0
		var xy = Vector2(co.y * p.x, co.x * p.y + si.x * si.y * p.x)
		var point = c.pos + (xy * (size / depth)).rotated(c.sprite.rotation)
		var tint = PRISM[i % 4] if c.rank == 2 else Color("ffe49e") if c.rank else Color("d9f3ff")
		var r = (18.0 if i < 2 else 13.0 if gem else 7.0 + i % 5) * size * (0.32 + 0.74 * amount) * (0.67 + 0.17 * c.rank)
		glow(point, r * 2.35, fade(tint, 0.7 * amount))
		star(point, r * 1.14, fade(tint, amount))
		star(point, r * 0.74, fade(Color.WHITE, amount))
		if gem and c.rank == 2:
			var spread = Vector2.RIGHT * r * 1.33
			line(point - spread, point + spread, fade(tint, amount * 0.64), 0.8)
