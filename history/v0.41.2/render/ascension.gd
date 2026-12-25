extends "res://render/weapon_vfx.gd"

const HUES = {
	"arm_great": "ffce63", "arm_blade": "91ffef", "arm_shield": "b389ff", "arm_lance": "ed4361",
	"arm_point": "ff528b", "arm_heavy": "aaa3ff", "arm_match": "ff6736",
	"oath": "ffce63", "katana": "8bffe7", "twins": "71d8ff", "banner": "fa408f", "gun": "ff6736",
	"forge": "ff8035", "ink": "77daff", "keys": "b99aff", "chain": "ffdc78", "break": "ff3055",
	"lily": "8fffb7", "gate": "ffd13d", "trace": "4cfff9", "bounce": "6bffab", "well": "60bfff",
	"axis": "ffe4b4", "wings": "ffc15d", "dial": "62f1ff", "seal": "faadff", "storm": "a689ff",
	"dart": "89ccff", "ward": "ff92ea", "familiar": "ebacff"
}

func ray(start, end, w, tone, alpha):
	var v = (end - start).orthogonal().normalized() * w
	var mid = start.lerp(end, 0.38)
	var quad = PackedVector2Array([start, mid + v, end, mid - v])
	draw_polygon(quad, PackedColorArray([fade(tone, 0), fade(tone, 0.76 * alpha), fade(tone, 0.08 * alpha), fade(tone, 0.76 * alpha)]))
	line(start.lerp(end, 0.12), start.lerp(end, 0.81), fade(tone.lerp(Color.WHITE, 0.76), alpha), maxf(0.8, w * 0.24))

func medallion(pos, r, phase, col, alpha, points = 8):
	if r <= 3 or alpha <= 0: return
	ring(pos, r, fade(col, 0.7 * alpha), 1.8)
	ring(pos, r * 0.89, fade(col, 0.43 * alpha), 1)
	for i in points:
		var a = phase + i * TAU / points
		var p = pos + Vector2.from_angle(a) * r
		var q = pos + Vector2.from_angle(a + TAU * 2 / points) * r
		line(p, q, fade(col, 0.31 * alpha), 1)
		diamond(p, 3.6, fade(CREAM, alpha))
		if not cheap:
			star(p, 6.0 + 2 * sin(phase * 3 + i), fade(col, 0.74 * alpha))
			ring(pos, r * 1.05, fade(col, 0.74 * alpha), 2, a + 0.045, a + TAU / points - 0.065)

func petal(pos, length, axis, tint, alpha, wide = 0.28):
	var u = Vector2.from_angle(axis) * length
	var v = u.orthogonal() * wide
	var coords = PackedVector2Array([pos, pos + u * 0.44 + v * 0.94, pos + u * 0.83 + v * 0.72, pos + u, pos + u * 0.83 - v * 0.72, pos + u * 0.44 - v * 0.94])
	var c0 = fade(tint, 0.18 * alpha)
	var c1 = fade(tint, 0.62 * alpha)
	var c2 = fade(CREAM, 0.94 * alpha)
	draw_polygon(coords, PackedColorArray([c0, c1, c1, c2, c1, c0]))
	coords.append(pos)
	draw_polyline(coords, fade(tint, alpha), 1.25, true)
	line(pos + u * 0.31, pos + u * 0.91, fade(CREAM, 0.84 * alpha), 1.2)

func shield_art(s):
	if s.petals < 1: return
	var phase = - PI * 0.5 + s.t * 0.32
	var hue = Color("ff8dcc") if not s.evolved("ward") else Color("f3aaff")
	var full = s.petals == 7
	var rad = 44.0 + 1.6 * sin(s.t * 2.1)
	ring(MID, rad + 6, fade(hue, 0.4), 1.5)
	if full: medallion(MID, rad + 15, phase, hue, 0.7, 7)
	for i in s.petals:
		var a = phase + TAU * i / 7.0
		var u = Vector2.from_angle(a)
		petal(MID + u * (rad - 8), 22, a, hue, 0.93, 0.38)
		star(MID + u * (rad + 11), 5 + sin(s.t * 4 + i), CREAM)
		if s.evolved("ward"): petal(MID + u * (rad + 9), 16, a + 0.28, GOLD, 0.82)

func rift_art(s, f):
	var pos = f.pos + offset
	if not visible_point(pos, 272): return
	var q = clampf((s.t - f.at) / f.life, 0.0, 1.0)
	var r = f.r
	var alpha = clampf(minf(q * 9, (1.0 - q) * 8), 0.0, 1.0)
	var dark = Color("43001be2")
	var ruby = Color("ff113b")
	var risen = s.evolved("break")
	var u = Vector2.from_angle(f.a)
	var v = u.orthogonal()
	glow(pos, r * 1.42, fade(ruby, 0.46 * alpha))
	draw_circle(pos, r * 0.94, fade(dark, 0.28 * alpha))
	if risen: medallion(pos, r, 0.66 * s.t, ruby, alpha, 9)
	else: ring(pos, r, fade(ruby, 0.54 * alpha), 1.3)
	for j in 3:
		var a = s.t * (0.7 if j % 2 else -1.3) + j * 2.1
		ring(pos, r * (0.72 + j * 0.11), fade(ruby, 0.62 * alpha), 1 + j * 0.55, a, a + 1.46)
		if risen: ring(pos, r * (0.8 + j * 0.11), fade(GOLD, 0.55 * alpha), 1.1, a + 0.06, a + 0.83)
	var path = PackedVector2Array()
	for i in 15:
		var part = (i - 7) / 7.0
		var p = pos + u * r * part + v * (sin(i * 21.8 + floorf(q * 9)) * 8.4 * alpha)
		path.append(p)
		if not i % 3:
			var d = (v if i % 2 else - v)
			var turn = p + (d * 0.28 - u * 0.17) * r * alpha
			var branch = PackedVector2Array([p, turn, turn + (u * 0.22 + d * 0.17) * r * alpha])
			draw_polyline(branch, fade(ruby, alpha * 0.88), 4, true)
			draw_polyline(branch, fade(Color.WHITE, alpha * 0.68), 1.1, true)
	draw_polyline(path, fade(Color("940529"), 0.83 * alpha), 19 * alpha + 1, true)
	draw_polyline(path, fade(Color("ff3d47"), alpha), 12 * alpha + 1, true)
	draw_polyline(path, fade(Color("180721"), alpha), 9 * alpha + 1, true)
	draw_polyline(path, fade(Color("fa8074"), alpha), 1.5, true)
	for j in (7 if cheap else 16):
		var f0 = 1.0 - fposmod(q * 2.5 + j * 0.316, 1)
		var axis = Vector2.from_angle(j * 2.39 + q * 2)
		var p = pos + axis * f0 * r
		ray(p - axis * 12, p + axis * 7, 4.0, GOLD if j % 3 == 0 and risen else ruby, alpha)

func ascend_hit(key, pos, q, angle):
	var col = Color(HUES.get(key, "ffcd62"))
	var alpha = 1.0 - q
	var t = sqrt(q)
	var r = 19 + 47 * t
	var u = Vector2.from_angle(angle)
	glow(pos, 79 * alpha, fade(col, alpha * 0.91))
	star(pos, 31 * alpha, fade(Color.WHITE, alpha))
	match key:
		"oath", "katana", "twins", "chain", "banner", "gun", "keys", "lily":
			var n = 3 if key == "katana" else 2 if key in ["twins", "chain", "keys"] else 1
			for i in n:
				var a = angle + (i - (n - 1) * 0.5) * (1.33 if n == 2 else 0.48)
				var dir = Vector2.from_angle(a)
				var f = col if i % 2 == 0 else Color("ff6788") if key == "twins" else GOLD
				ray(pos - dir * r * 1.4, pos + dir * r * 1.75, 9 * alpha + 2, f, alpha)
			if key == "chain" or key == "banner": medallion(pos, r * 0.76, q, col, alpha, 6)
			if key == "oath": ring(pos, r, fade(ICE, alpha), 4 * alpha + 0.6, angle - 1.6, angle + 1.6)
		"ink", "well", "ward", "familiar":
			for j in 7:
				var a = TAU * j / 7 + angle + 0.32 * q
				petal(pos + Vector2.from_angle(a) * t * 22, 42 * t + 4, a, col, alpha)
		"forge", "gate", "break", "storm", "axis", "seal":
			medallion(pos, r, q * 0.6, col, alpha, 6)
			if not cheap: ray(pos + Vector2(0, 35), pos - Vector2(0, 138 * t), 16 * alpha + 1, col, alpha)
		_:
			for j in 4:
				var dir = Vector2.from_angle(angle + j * PI / 2 + q)
				diamond(pos + dir * r * 0.72, 11 * alpha, col)
				star(pos + dir * r * 0.76, 10 * alpha, CREAM)
	for j in (4 if cheap else 9):
		var d = Vector2.from_angle(j * 2.399 + angle + q * 0.2)
		var p = pos + d * (r * (0.6 + (j % 4) * 0.22))
		line(p, p + d * (13 * alpha), fade(GOLD if j % 2 else col, alpha), 1.7)
		if not j % 3: star(p, 6 * alpha, CREAM)

func active_fusion(s):
	for id in s.fused:
		var elapsed = s.t - s.ascended_at.get(id, -10.0)
		var hue = Color(HUES[id])
		if elapsed >= 0 and elapsed < 1.25:
			var q = elapsed / 1.25
			var alpha = minf(1.0, (1 - q) * 2.0)
			var scale = 1.0 - pow(1.0 - q, 4.0)
			var r = 36 + 170 * scale
			glow(MID, r * 1.23, fade(hue, 0.42 * alpha))
			medallion(MID, r, q, GOLD, alpha, 12)
			medallion(MID, r * 0.74, - q, hue, alpha, 8)
			for i in (9 if cheap else 20):
				var v = Vector2.from_angle(i * 2.399 + q * 0.26)
				var p = MID + v * (r * (0.38 + (i * 13 % 17) * 0.062))
				star(p, 9 * alpha, CREAM)
				ray(p, p + v * (27 + 44 * q), 7, hue, alpha)
		match id:
			"lily", "keys":
				var r = 98 * s.area() if id == "keys" else s.lily_radius()
				for j in 3:
					var a = TAU * j / 3 + s.t * (3.2 if id == "keys" else -2.4)
					ring(MID, r + 4, fade(hue, 0.65), 3.4, a, a + 1.4)
					ring(MID, r - 4, fade(ICE, 0.65), 1, a + 0.18, a + 1.64)
					star(MID + Vector2.from_angle(a) * r, 13, CREAM)
			"well", "forge":
				for z in s.field.zones:
					if z.kind == id: medallion(z.pos + offset, z.get("draw_r", z.r), s.t * 0.42, hue, 0.79, 8)
			"familiar":
				for cat in s.field.pets:
					medallion(cat.pos + offset, 28, s.t * 2, hue, 0.7, 5)
			"gate":
				for m in s.field.marks:
					var p = m.pos + offset
					ring(p, 26, fade(GOLD, 0.9), 1)
					for j in 4: star(p + Vector2.from_angle(s.t + j * PI * 0.5) * 26, 6, CREAM)

func special_hit(s, f, pos, q):
	var alpha = 1 - q
	var size = sqrt(q)
	var r = f.get("r", 64)
	match f.kind:
		"tear": return true
		"ascend": ascend_hit(f.id, pos, q, f.a)
		"wind_cut", "salute":
			var a = f.a
			var col = ICE if f.kind == "wind_cut" else GOLD
			var u = Vector2.from_angle(a)
			var p = pos + u * r * (1.0 - pow(1.0 - q, 2.0))
			for j in 3:
				var center0 = p - u * (77 + j * 9)
				ring(center0, 76, fade(col, alpha), 1 + 6 * alpha / (j + 1), a - 0.88, a + 0.88)
				if not j: ring(center0, 77, fade(CREAM, alpha), 2, a - 0.76, a + 0.76)
			for i in 5:
				var side = u.orthogonal() * (i - 2) * 12
				ray(pos + side, p + side, 5.5, col, alpha * 0.73)
		"rose", "sakura", "avalon":
			var tone = GOLD if f.kind == "avalon" else Color("ff85c6")
			for i in 7:
				var a = TAU * i / 7 - PI * 0.5 + q * 0.35
				petal(pos + Vector2.from_angle(a) * size * r * 0.21, size * r * 0.8, a, tone, alpha)
			medallion(pos, r * size, - q, tone, alpha, 7)
		"encounter":
			medallion(pos, r * size, q, ICE, alpha, 8)
			for j in 10:
				var p = pos + Vector2.from_angle(j * 2.4) * r * 0.67 - Vector2(0, q * 75)
				star(p, 10 * alpha, GOLD)
		"darkfire", "collapse":
			var col = Color("ff163c") if f.kind == "collapse" else Color("b23ffa")
			var dist = r * pow(1.0 - q, 2.0)
			glow(pos, r, fade(col, 0.5 * alpha))
			ring(pos, r * size, fade(col, alpha), 4 * alpha + 0.6)
			ring(pos, dist, fade(GOLD, alpha), 1.7)
			for j in (9 if cheap else 19):
				var v = Vector2.from_angle(2.4 * j + q * 0.4)
				ray(pos + v * dist, pos + v * (dist + 51 + 49 * q), 8, col, alpha)
			star(pos, 84 * sin(PI * q), CREAM)
		_: return false
	return true
