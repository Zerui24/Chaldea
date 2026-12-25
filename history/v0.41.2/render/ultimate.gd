extends "res://render/np_forms.gd"

func focus_lines(cast, col, a):
	var u = Vector2.from_angle(cast.a)
	var v = Vector2(- u.y, u.x)
	for i in [-1, 1]:
		var pos = MID + v * i * cast.w
		line(pos, pos + u * 750, fade(col, a), 2)
		for j in 7:
			var p = pos + u * (30 + j * 110)
			line(p, p + u * 18 - v * i * 8, fade(col, a), 1.8)
	for i in 3:
		var p = MID + u * (99 + i * 19)
		draw_polyline(PackedVector2Array([p - u * 11 + v * 9, p, p - u * 11 - v * 9]), fade(col, a), 3)

func excalibur(s, c, t, _alpha):
	var lift = minf(1.0, t / 0.4)
	var alpha = lift * clampf((s.hero.np_time - t) / 0.3, 0.0, 1.0)
	draw_rect(FULL, fade(Color("020819"), 0.6 * alpha))
	glow(MID - Vector2(0, 38), 163, fade(Color("ffba3a"), alpha * 0.49))
	draw_set_transform(MID + Vector2(0, 42), 0, Vector2(1, 0.29))
	ring(Vector2.ZERO, 125.0, fade(Color("ffdc84"), alpha), 3.0)
	ring(Vector2.ZERO, 119.0, fade(Color("f99b41"), alpha), 2.0)
	for j in 12:
		var u = Vector2.from_angle(- t * 0.8 + j * TAU / 12.0)
		var v = Vector2(- u.y, u.x) * 5.0
		line(u * 119.0, u * 95.0, fade(Color("ffe7ab"), alpha), 3.0)
		draw_colored_polygon(PackedVector2Array([u * 83.0, u * 101.0 - v, u * 110.0, u * 101.0 + v]), fade(Color("fff7ce"), alpha))
		line(u * 95.0, u.rotated(PI / 3.0) * 95.0, fade(Color("ffee99"), alpha), 1.0)
	home_transform()
	var hit = s.hero.blast.times[0]
	var u = Vector2.from_angle(c.a)
	var v = Vector2(- u.y, u.x)
	if t < hit - 1e-07:
		var power = 0.35 + 0.5 * lift
		draw_set_transform(MID, c.a)
		draw_rect(Rect2(0, - c.w, 750, 2.0 * c.w), fade(Color("ffca49"), 0.15 * power))
		for side in [-1, 1]:
			var y = c.w * side
			line(Vector2(0, y), Vector2(750, y), fade(Color("ffdf81"), power), 1.8)
			for i in 6:
				var d = 90.0 + i * 115 + fposmod(t * 125.0, 115.0)
				line(Vector2(d, y), Vector2(d - 20.0, y - side * 9.0), fade(Color("ffdf81"), power), 2.0)
		for i in 3:
			var x = 149.0 + 19.0 * i
			facet([x, 0, x - 21.0, -12, x - 15.0, 0, x - 21.0, 12], fade(Color("ffefb4"), power))
		home_transform()
		return
	var q = (t - hit) / (s.hero.np_time - hit)
	var w = c.w * (1 + 0.08 * sin(t * 88))
	var k = clampf((1 - q) * 2.5, 0, 1)
	var tones = ["ff8c0800", "ff9a1577", "ffda429e", "fff9b7", "ffffff", "fff9b7", "ffda429e", "ff9a1577", "ff8c0800"]
	draw_set_transform(MID, c.a, Vector2.ONE)
	for j in 8:
		var col = Color(tones[j])
		var after = Color(tones[j + 1])
		var y1 = w * 0.375 * (j - 4)
		var y2 = w * 0.375 * (j - 3)
		var ca = fade(col, col.a * k)
		var cb = fade(after, after.a * k)
		for edge in [[8.0, 0.06, 39.0, 0.35], [39.0, 0.35, 75.0, 0.77], [75.0, 0.77, 112.0, 0.95], [112.0, 0.95, 149.0, 1.0]]:
			draw_polygon(PackedVector2Array([
				Vector2(edge[0], y1 * edge[1]), Vector2(edge[2], y1 * edge[3]),
				Vector2(edge[2], y2 * edge[3]), Vector2(edge[0], y2 * edge[1])]),
				PackedColorArray([ca, ca, cb, cb]))
		ramp(Rect2(149.0, y1, 601.0, w * 0.375), ca, cb, true)
	for side in [-1, 1]:
		draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(86, w * side * 0.71), Vector2(750, w * side * 0.94), Vector2(750, 0)]), fade(Color("fffbb9"), k))
		draw_colored_polygon(PackedVector2Array([Vector2(32, 0), Vector2(120, w * side * 0.4), Vector2(750, w * side * 0.62), Vector2(750, 0)]), fade(Color.WHITE, k))
	home_transform()
	for side in [-1, 1]:
		for i in 19:
			var p = MID + u * (40 + fposmod(i * 373 + q * 1140, 600)) + v * side * (0.79 + sin(i * 259 + t * 18) * 0.46) * c.w
			line(p, p + u * (12 + i * 2) + v * (2.0 * sin(i)), fade(Color.WHITE if i % 2 else Color("fff595"), k), 1 + i % 4)
		line(MID + u * 30.0, MID + u * 750.0 + v * w * side * 1.05, fade(Color("ffffdb"), k), 2.5)
	glow(MID + u * 95, 97, fade(Color("fff59b"), k * 0.87))
	star(MID + u * 100, 64.0 * (1.0 - q), fade(Color.WHITE, k))

func sandanzuki(s, c, t, alpha):
	var source = c.pos + offset
	var here = s.p.pos + offset
	var u = Vector2.from_angle(c.a)
	var v = Vector2(- u.y, u.x)
	var colors = [Color("ffbfe3"), Color("66ffff"), Color("fcffcf")]
	var veil = clampf(minf(t * 17.0, (s.hero.np_time - t) * 5.8), 0.0, 1.0)
	draw_rect(FULL, fade(Color("04132b"), 0.76 * veil))
	glow(here, 294, fade(Color("1dcfb9"), 0.38 * veil))
	if c.has("landing") and t < 0.3:
		var length = here.distance_to(source)
		var fadeout = 1.0 - smoothstep(0.1, 0.29, t)
		if length > 2.0:
			for j in range(6, 0, -1):
				var old = s.skill.thrust_pos(c, t - 0.021 * j) + offset
				var strength = fadeout * minf(1.0, here.distance_to(old) / 39.0) * (1.0 - 0.119 * j)
				if strength < 0.03 or (j > 1 and t < 0.021 * (j - 1)): continue
				var tint = fade(Color("93fff7") if j % 2 else Color("ffbfde"), 0.7 * strength)
				actor("okita", old, HERO_SCALE, s.p.face, "np", t, 0.55, false, {"echo_tint": tint})
			for j in 24:
				var pos = source + v * (sin(j * 13.0) * 42.0) + u * (length * float(j % 5) * 0.1)
				line(pos, pos + u * length * (0.18 + fposmod(j * 0.39, 0.34)), fade(colors[j % 2], fadeout * 0.67), 1.0 + j % 3)
			star(source, 38.0 * fadeout, fade(CREAM, fadeout))
		var land = clampf((t - s.skill.DASH_TIME + 0.02) / 0.19, 0.0, 1.0)
		if land > 0.0:
			draw_set_transform(here, c.a, Vector2(0.38, 1.0))
			ring(Vector2.ZERO, 24.0 + land * 89.0, fade(ICE, 1.0 - land), 3.0)
			home_transform()
	for side in [-1, 1]:
		var edge = source + v * c.w * side
		line(edge, edge + u * 750, fade(Color("80e8ff"), 0.2 * alpha), 1.1)
		for i in 15:
			var pos = source + u * fposmod(i * 163 + t * 430, 790.0) + v * side * (c.w + 12 + (i * 31) % 180)
			line(pos, pos + u * (i * 6), fade(Color("88efff"), 0.29 * alpha), 1.0 + i % 3 * 0.5)
	for j in 3:
		var dt = t - s.hero.blast.times[j]
		var duration = 0.41 if j == 2 else 0.31
		if dt < - 0.072 or dt >= duration: continue
		var k = [1.0, -1.0, 0.0][j] * minf(100.0, c.w * 1.14)
		var a = source - v * k - u * 17.0
		var b = source + v * k + u * 768.0
		var start = b if j == 1 else a
		var end = a if j == 1 else b
		var axis = (end - start).normalized()
		var side = axis.orthogonal()
		var travel = clampf((dt + 0.072) / 0.076, 0.0, 1.0)
		if travel < 0.002: continue
		var tip = start.lerp(end, travel)
		var center = start.lerp(tip, 0.54)
		var col = colors[j]
		var power = veil * (1.0 - smoothstep(0.0, duration, dt)) * minf(1.0, travel * 3.0)
		var pulse = pow(1.0 - clampf(absf(dt) / 0.16, 0.0, 1.0), 2.0)
		var width = (23.0 if j == 2 else 14.0) * (0.4 + 0.8 * pulse) * power
		for layer in [3.0, 1.0, 0.27]:
			var r = width * layer
			var path = PackedVector2Array([start, center - side * r, tip, center + side * r])
			draw_colored_polygon(path, fade(col if layer > 0.3 else Color.WHITE, power * (0.1 if layer > 1.0 else 0.71)))
		line(start, tip, fade(col, power * 0.87), 5.0 + 3.0 * pulse)
		line(start, tip, fade(Color.WHITE, power), 2.0 + pulse)
		for h in 8:
			var touch = start.lerp(tip, (h + 0.52) / 8.0)
			var q = fposmod(0.49 * h + 0.38 * j, 1.0)
			star(touch, (6.0 + 18.0 * q) * power, fade(col, power))
			if dt > 0.0:
				var pos = touch + side * (1.0 if h % 2 else -1.0) * dt * (122.0 + 93.0 * q)
				line(pos, pos + axis * (h + 5), fade(CREAM, power), 1.7)
		glow(center, 189.0, fade(col, 0.33 * pulse))
		star(center, 76.0 * pulse, fade(CREAM, pulse))
	for i in 44:
		var pos = source + u * (fposmod(i * 103 + t * (180 + i * 5), 860) - 53) + v * sin(i * 47 + t * 3) * (45 + (i * 21) % 151)
		draw_set_transform(pos, c.a + i * 31.0 + t * 5.0)
		facet([-6, 0, -2, -3, 1, -3, 6, -1, 3, 0, 5, 2, 1, 3, -2, 2], fade(Color("ffdfed") if i % 3 else Color("ffaecb"), alpha))
	home_transform()

func blade_works(s, c, t, _alpha):
	var alpha = clampf(minf(t * 4.0, (s.hero.np_time - t) * 4.0), 0.0, 1.0)
	var sky = ["180f2cec", "842424b3", "fc743574", "431021b3", "160e21e6"]
	for i in 4:
		var a = Color(sky[i])
		var b = Color(sky[i + 1])
		ramp(Rect2(0, 162 * i, 1152, 162), fade(a, a.a * alpha), fade(b, b.a * alpha), true)
	glow(MID + Vector2(217, -92), 232, fade(Color("ffca54"), 0.55 * alpha))
	gear_wheel(MID + Vector2(-396, -169), 163, t * 0.2, 24, alpha)
	gear_wheel(MID + Vector2(-236, -27), 72, - t * 0.39, 16, alpha)
	gear_wheel(MID + Vector2(367, -128), 139, - t * 0.16, 20, alpha)
	gear_wheel(MID + Vector2(548, 7), 105, t * 0.25, 16, alpha)
	for i in 26:
		var pos = MID + Vector2(i * 47 - 581, 193 + sin(i * 23) * 33 + (i * 37) % 90)
		projected_sword(pos, sin(i * 17) * 0.42, 0.67 + 0.86 * (i % 4) / 4, alpha, false)
	var point = MID + Vector2.from_angle(c.a) * c.offset
	ring(point, c.w, fade(Color("ffac67"), alpha), 2.0)
	ring(point, c.w - 9, fade(Color("ffe6a1"), 0.57 * alpha), 1.0)
	for i in 24:
		var v = Vector2.from_angle(- 0.095 * t + (i + 1) * TAU / 24.0)
		line(point + v * (c.w - 27.0), point + v * c.w, fade(Color("ffb66e"), alpha), 2.0)
		if i % 3 == 0: line(point + v * (c.w - 18.0), point + v.rotated(PI * 0.5) * (c.w - 18.0), fade(Color("ffdb95"), 0.28 * alpha), 1.0)
	for j in 3:
		var dt = t - s.hero.blast.times[j]
		if dt < - 0.29 or dt > 0.46: continue
		var q = minf(1.0, 1.0 + dt / 0.29)
		var a = 0.37 + j * 0.11
		var delta = Vector2.from_angle(a - PI * 0.5) * (1.0 - q * q) * 595.0
		var k = alpha * minf(1.0, 1.0 - dt / 0.46)
		for i in 16:
			var theta = i * 2.4 + j * 2.02
			var dest = point + Vector2.from_angle(theta) * c.w * (0.1 if i == 0 else sqrt(i / 16.0) * 0.96)
			var tip = dest + delta
			if not visible_point(tip, 142): continue
			projected_sword(tip, a, 0.8 + (i % 4) * 0.16, k, true)
			if dt >= 0.0:
				glow(dest, 42, fade(Color("fc6418"), k * 0.63))
				star(dest, 18.0 * (1.0 - dt / 0.46), fade(Color("fff2bf"), k))
				ring(dest, 6 + dt * 63, fade(Color("ffdc8c"), k), 1)

func vengeance(s, c, t, _alpha):
	var times = s.hero.blast.times
	var rise = clampf((t - times[0] + 0.12) / 0.15, 0.0, 1.0)
	var fire = clampf((t - times[1] + 0.12) / 0.18, 0.0, 1.0)
	var alpha = clampf(minf(t * 7.0, (s.hero.np_time - t) * 3.75), 0.0, 1.0)
	var point = MID + Vector2.from_angle(c.a) * c.offset
	var r = c.w
	var w = r * (0.54 + 0.46 * minf(1.0, t / 0.35))
	draw_rect(FULL, fade(Color("130616"), 0.78 * alpha))
	glow(point, r * 1.35, fade(Color("d2184c"), 0.45 * alpha))
	ring(point, w, fade(Color("ed3261"), alpha), 3)
	ring(point, w - 6, fade(Color("ffa875"), alpha), 1)
	ring(point, w * 0.64, fade(Color("ff577f"), 0.66 * alpha), 2)
	for i in 24:
		var a = t * 0.5 + TAU * (i + 1) / 24
		var axis = Vector2.from_angle(a)
		if i % 4 == 0:
			line(point + axis * w, point + axis.rotated(TAU / 3.0) * w, fade(Color("fe4a6d"), 0.53 * alpha), 1.8)
			star(point + axis * w, 12, fade(Color("ffba88"), alpha))
			draw_set_transform(point, a)
			facet([w - 16, 0, w - 30, 5, w - 44, 0, w - 30, -5], fade(Color("f53560"), alpha))
			home_transform()
		else: line(point + axis * (w - 13), point + axis * (w - 6), fade(Color("ff6a72"), alpha), 2)
	if rise > 0:
		for i in 13:
			var a = i * TAU / 13
			var k = clampf(rise * 1.5 - (i % 3) * 0.23, 0.0, 1.0)
			if k <= 0.001: continue
			var foot = point + Vector2.from_angle(a) * r * (0.8 if i % 2 else 0.54)
			glow(foot, 38, fade(Color("ff2c48"), 0.46 * alpha))
			iron_stake(foot, (85 + (i * 27) % 81) * k, cos(a) * 0.33, 8 + i % 4, alpha)
		iron_stake(point + Vector2(0, 27), 214 * rise, 0, 18, alpha)
	if fire > 0.0:
		glow(point, r * 1.18, fade(Color("ff3f0f"), 0.71 * alpha * minf(1.0, fire * 5.0)))
		for i in 31:
			var lateral = (i / 15.0 - 1.0) * 0.96
			var k = sqrt(1.0 - lateral * lateral)
			var pos = point + Vector2(lateral, k * (0.58 + 0.13 * sin(i * 41.2))) * r
			var pulse = sin(i * 1.73 - t * 12.0)
			var height = k * fire * (184.0 + 64.0 * sin(i * 17.0 + 8.0 * t) + 84.0 * pulse * pulse)
			pyre(pos, height, 15.0 * sin(t * 13.0 + i * 9.0), alpha)
	for i in 49:
		var q = fposmod(i * 0.771 + t * (0.6 + i % 5 * 0.12), 1.0)
		var pos = point + Vector2(cos(i * 4) * r * (0.45 + 0.6 * q), sin(i * 4) * r * 0.69 - 171.0 * q)
		var col = fade(Color("ff9a47") if i % 2 else Color("fff0b0"), alpha)
		line(pos, pos + Vector2(2, -12.0 * q), col, 1.5)
		star(pos, (1.0 - q) * (3 + i % 4), col)
	for hit in times:
		var q = (t - hit + 0.02) / 0.21
		if q <= 0 or q >= 1: continue
		ring(point, r * (0.5 + q * 0.65), fade(Color("ffedbb"), alpha * (1.0 - q)), 5.0 * (1.0 - q))
		glow(point, r, fade(Color("fff4c0"), 0.63 * alpha * (1.0 - q)))

func three_lines(s, c, t, alpha):
	var dt = t - s.hero.blast.times[clampi(c.phase - 1, 0, s.hero.blast.times.size() - 1)]
	var lift = minf(1, t / 0.48)
	var u = Vector2.from_angle(c.a)
	var v = Vector2(- u.y, u.x)
	draw_rect(FULL, fade(Color("190a21"), 0.78 * alpha))
	glow(MID - Vector2(0, 14), 167, fade(Color("d52620"), 0.54 * alpha))
	for side in [-1, 1]:
		var p = MID + v * c.w * side
		line(p, p + u * 750, fade(Color("fc5c31"), 0.8 * alpha), 2)
		p -= v * side * 4.0
		line(p, p + u * 750, fade(Color("ffc779"), 0.5 * alpha), 1.0)
	var formation = Primary.ranks(c.a, 750, c.w)
	for i in formation.size():
		var gun = formation[i]
		var p = MID + gun.pos
		var tip = p + gun.axis * (750 - gun.pos.dot(u))
		line(p, tip, fade(GOLD, alpha * lift * 0.4), 1)
		if dt < 0 or dt >= 0.46: continue
		var q = dt / 0.46
		line(p, tip, fade(Color("fc2e1d"), 0.4 * (1 - q)), maxf(0.1, (1 - q) * c.w * 0.31))
		line(p, tip, fade(Color("ff7914"), 0.7 * (1 - q)), maxf(0.1, (1 - q) * 13))
		if dt > 0.19: line(p, tip, fade(Color("ffedb8"), 0.55 * (1.0 - q)), maxf(0.1, (1.0 - q) * 1.8))
		glow(p, 30, fade(Color("ffb35c"), 0.81 * (1 - q)))
		star(p, 13 * (1 - q), fade(Color("fff6cf"), 1 - q))
		for j in 8:
			var mark = p + u * (30 + (j * 151 + i * 69) % 603 + 164 * q) + v * (sin(i * 7 + j * 41) * 12 - q * 28)
			line(mark - u * 10.0 + v * 3.0, mark, fade(Color("ffc558"), 1.0 - q), 1.6)
			star(mark, 1.6 + (j % 4) * 1.45, fade(CREAM, 1 - q))
	var power = maxf(0.0, 1.0 - absf(dt - 0.03) * 2.4)
	var intensity = alpha * (0.32 + power * 0.47)
	draw_set_transform(MID + Vector2(0, -9), 0.0, Vector2.ONE * (lift * 0.94 + 0.06))
	for i in 5:
		var a = i * TAU / 5.0 - PI * 0.5
		var axis = Vector2.from_angle(a)
		ring(axis * 59.0, 39.0, fade(Color("ffad51"), intensity), 2.0, a - 0.52 * PI, a + 0.52 * PI)
		ring(axis * 62.0, 31.0, fade(Color("ffebae"), intensity), 1.0)
		star(axis * 93.0, 5.0 + power * 4.0, fade(Color("ffe6aa"), intensity))
	ring(Vector2.ZERO, 103.0, fade(Color("fe7b38"), intensity), 1.0)
	ring(Vector2.ZERO, 107.0, fade(Color("eeae58"), intensity), 2.0)
	home_transform()

func ultimate(s):
	var c = s.np
	var t = c.age
	var alpha = clampf(minf(t * 5, (s.hero.np_time - t) * 4), 0, 1)
	match s.hero.id:
		"saber": excalibur(s, c, t, alpha)
		"okita": sandanzuki(s, c, t, alpha)
		"emiya": blade_works(s, c, t, alpha)
		"jalter": vengeance(s, c, t, alpha)
		"nobu":
			three_lines(s, c, t, alpha)
			guns(MID, 1.0, t / s.hero.np_time, Primary.ranks(c.a, 750, c.w), true, 750.0)
		_: field_ultimate(s, c, t, alpha)

func aiming(cast):
	draw_rect(FULL, Color("03102590"))
	var u = Vector2.from_angle(cast.a)
	var v = Vector2(- u.y, u.x)
	if cast.offset:
		var dest = MID + u * cast.offset
		draw_circle(dest, cast.w, Color("ffcc4e44"))
		ring(dest, cast.w, GOLD, 2.5)
		ring(dest, cast.w - 7, Color("ff925e"), 1.35)
		ring(dest, 29, GOLD, 2)
		star(dest, 20, CREAM)
		line(MID + u * 20, dest - u * 30, GOLD, 2)
	else:
		var side = v * cast.w
		draw_colored_polygon(PackedVector2Array([MID - side, MID + side, MID + side + u * 750, MID - side + u * 750]), Color("ffcf5544"))
		focus_lines(cast, GOLD, 1)
		for j in range(2, 34): line(MID + u * j * 22, MID + u * (j * 22 + 13), CREAM, 1.5)
	if run.index in [1, 8]:
		var goal = run.skill.destination(run, cast) + offset
		var point = goal
		var tone = Color("79fff0") if run.index == 1 else Color("efa5ff")
		glow(point, 43, fade(tone, 0.43))
		draw_circle(point, 14, Color("081b32cd"))
		ring(point, 15, tone, 2.2)
		diamond(point, 7, CREAM)
		if MID.distance_to(goal) > 50.0:
			var arrow = goal - u * 30.0
			draw_polyline(PackedVector2Array([arrow - u * 8 + v * 8, arrow, arrow - u * 8 - v * 8]), tone, 3.0)
	for e in run.enemies:
		if not run.in_beam(e, cast): continue
		var pos = e.pos + offset
		var r = 28 * Lib.cfg.troopSize[e.k] if e.k >= 3 else 19
		for i in [-1, 1]:
			for j in [-1, 1]:
				var corner = pos + Vector2(i, j) * r
				draw_polyline(PackedVector2Array([corner - Vector2(i * 10, 0), corner, corner - Vector2(0, j * 10)]), GOLD if e.k >= 3 else Color.WHITE, 2)
		if e.k == 5: ring(pos, r + 5, GOLD, 1.5)

func field_ultimate(s, c, t, alpha):
	var u = Vector2.from_angle(c.a)
	var v = u.orthogonal()
	var start = c.pos + offset
	var tone = Color(s.hero.accent)
	draw_rect(FULL, fade(Color("0c0c28"), alpha * 0.64))
	var q = clampf(t / s.hero.np_time, 0.0, 1.0)
	var center = start + u * c.offset
	if s.index == 5: castle_wall(center, t, alpha)
	if s.index == 7: lake_rift(center, u, v, c.w, t - s.hero.blast.times[0], alpha)
	if s.index == 8: pegasus_feathers(start, u, v, c.w, q, alpha)
	if s.index == 6: red_spear_marks(start, u, c.w, t, alpha)
	if c.offset:
		var windup = smoothstep(0.06, c.w / 270.0, t)
		medallion(center, c.w * windup, q, tone, 0.7 * alpha, 10 if s.index == 5 else 8)
		glow(center, c.w * 1.21, fade(tone, 0.33 * alpha))
		if s.index == 5 and t >= 0.85:
			var length = 127.0 * smoothstep(0.85, 1.08, t)
			var front = start + u * 69.0
			line(front - v * length, front + v * length, fade(ICE, 0.72 * alpha), 7.0)
			for j in 7:
				var point = front + v * length * (j / 3.0 - 1.0)
				star(point, 18.0, fade(CREAM, 0.93 * alpha))
		for hit in s.hero.blast.times:
			var k = (t - hit + 0.04) / 0.55
			if k < 0.0 or k > 1.0: continue
			var rho = c.w * (1.0 - pow(1.0 - k, 3))
			ring(center, rho, fade(CREAM, (1.0 - k) * alpha), 4.0)
			for j in 10:
				var dir = Vector2.from_angle(j * TAU / 10.0 + q * 0.3)
				ray(center + dir * rho * 0.36, center + dir * maxf(rho, 3.0), 6.0, tone, (1.0 - k) * alpha)
	else:
		var pulse = 0.0
		for hit in s.hero.blast.times:
			pulse = maxf(pulse, 1.0 - smoothstep(0.01, 0.38, absf(t - hit)))
		var sky = Color("b2eeff") if s.index == 8 else Color("ff2546")
		for side in [-1, 1]:
			var b = start + v * side * c.w
			line(b, b + u * 746.0, fade(sky, (0.2 + 0.49 * pulse) * alpha), 1.7 + pulse)
		for j in 8:
			var z = fposmod(j * 0.162 + q * 1.67, 1.0)
			var a = start + u * 668.0 * z + v * c.w * 0.87 * sin(j * 3.6 + t * 3.5)
			var w = sin(PI * z) * alpha
			ray(a, a + u * 89.0, 1.0 + pulse * 4.0, sky, w)
			star(a + u * 79.0, 7.0 * w, fade(CREAM, w))
		if pulse > 0.0:
			ray(start, start + u * 750.0, c.w * 0.96, sky, pulse * alpha)
			ray(start, start + u * 750.0, c.w * 0.22, CREAM, pulse * alpha)
			for j in 5: glow(start + u * (62 + j * 151), c.w * 1.6, fade(sky, pulse * 0.54))

func castle_wall(center, t, alpha):
	var base = center + Vector2(0, 41)
	var pulse = smoothstep(0.27, 0.92, t)
	var glow_in = alpha * smoothstep(0.16, 0.56, t)
	if glow_in < 0.01: return
	var outline = Color("cabaff")
	var wall_color = Color("5f50cd")
	for j in range(-4, 5):
		var x = base.x + j * 46.0
		var lift = clampf((t - 0.34 - 0.061 * absf(j)) / 0.55, 0.0, 1.0)
		var height = (1.0 - pow(1.0 - lift, 3)) * (128.0 + (64.0 if j % 2 == 0 else 0.0) + 53.0 * float(j == 0))
		if height < 11.0: continue
		var top = base.y - height
		var tone = fade(outline, 0.64 * glow_in)
		var b = Vector2(x, top)
		var roof = PackedVector2Array([b + Vector2(-23, 0), b + Vector2(-15, 0), b + Vector2(-15, 9), b + Vector2(-6, 9),
			b + Vector2(-6, 0), b + Vector2(6, 0), b + Vector2(6, 9), b + Vector2(15, 9), b + Vector2(15, 0), b + Vector2(23, 0)])
		draw_rect(Rect2(x - 23, top + 9, 46, height - 9), fade(wall_color, (0.32 if j % 2 else 0.47) * glow_in))
		draw_polyline(roof, tone, 1.6, true)
		line(b + Vector2(-23, 0), Vector2(x - 23, base.y), tone, 1.4)
		if height > 86.0:
			line(b + Vector2(0, 27), b + Vector2(0, 61), fade(CREAM, glow_in), 2.0)
			line(b + Vector2(-8, 38), b + Vector2(8, 38), fade(CREAM, glow_in), 2.0)
			star(b + Vector2(0, 38), 13.0, fade(ICE, 0.8 * glow_in))
	if pulse > 0.02:
		ring(base, 69.0 * pulse, fade(ICE, 0.85 * glow_in), 3.0, PI, TAU)
		ring(base, 77.0 * pulse, fade(outline, 0.76 * glow_in), 1.0, PI, TAU)
		line(base - Vector2(212, 0), base + Vector2(212, 0), fade(CREAM, 0.75 * glow_in), 2.2)
		glow(base - Vector2(0, 43), 151.0 * pulse, fade(ICE, 0.27 * glow_in))

func lake_rift(center, u, v, r, t, alpha):
	if t < - 0.32 or t > 0.82: return
	var wind = smoothstep(- 0.32, 0.0, t)
	var rupture = smoothstep(0.16, 0.37, t) * (1.0 - smoothstep(0.41, 0.83, t))
	var edge = Color("b8b7ff")
	var violet = Color("6555f0")
	var old = center - u * r * 0.5
	for j in range(1, 14):
		var part = j / 13.0
		var tip = center + u * r * (part * 1.58 - 0.5) + v * (sin(j * 7.11) * 16.0 + cos(j * 4.4) * 8.0)
		var power = alpha * wind * (0.38 + 0.62 * rupture)
		line(old, tip, fade(Color("06031a"), power), 11.0 + 9.0 * rupture)
		line(old, tip, fade(violet, power), 6.0 + 5.0 * rupture)
		line(old, tip, fade(CREAM, power), 2.1)
		if j % 2 and rupture > 0.01:
			for side in [-1, 1]:
				var elbow = tip + (v * side * 0.36 + u * 0.2) * r * rupture
				var end = elbow + (v * side * 0.14 - u * 0.1) * r * rupture
				line(tip, elbow, fade(violet, rupture), 9.0)
				line(tip, elbow, fade(edge, rupture), 3.0)
				line(elbow, end, fade(edge, rupture), 1.7)
				star(end, 17.0 * rupture, fade(CREAM, power))
				var shard = end - Vector2(0, (31.0 + j * 2) * rupture)
				draw_colored_polygon(PackedVector2Array([end, shard + u * 11.0, shard + v * 9.0]), fade(violet, 0.57 * power))
		old = tip

func red_spear_marks(start, u, w, t, alpha):
	var open = smoothstep(0.18, 0.56, t)
	if open < 0.01: return
	for j in 3:
		var k = alpha * open * (1.0 - smoothstep(1.21 + 0.053 * j, 1.59 + 0.036 * j, t))
		if k <= 0.01: continue
		var pos = start + u * (155.0 + j * 179.0)
		var r = w * (0.67 + 0.088 * j) * open
		ring(pos, r, fade(Color("ff3673"), 0.85 * k), 2.0)
		ring(pos, r * 0.77, fade(Color("ff96b6"), 0.63 * k), 1.1)
		draw_set_transform(pos, 0.12 * t, Vector2.ONE * r)
		var stroke = fade(Color("ffbec5"), k)
		line(Vector2(0, - 0.66), Vector2(0, 0.66), stroke, 0.047)
		draw_polyline(PackedVector2Array([Vector2(- 0.44, 0.06), Vector2(0, - 0.63), Vector2(0.44, 0.06), Vector2(0, 0.43), Vector2(- 0.44, 0.06)]), stroke, 0.04, true)
		home_transform()
		star(pos, 20.0 * k, fade(CREAM, k))

func pegasus_feathers(start, u, v, w, q, alpha):
	var rise = smoothstep(0.24, 0.49, q)
	if rise < 0.01: return
	for j in (13 if cheap else 31):
		var f = fposmod(j * 0.381966 + q * 1.16, 1.0)
		var side = -1 if j % 2 else 1
		var p = start + u * (726.0 * f) + v * side * (w * (0.41 + 0.68 * rise) + 39.0 * sin(j * 1.91 + q * 8.0))
		var k = alpha * rise * sin(PI * f)
		draw_set_transform(p, u.angle() + 0.54 * side + 0.37 * cos(2 * j + q * 7.0), Vector2.ONE * (0.48 + 0.16 * (j % 4)))
		facet([-17, 0, -3, -4, 2, -1, 1, -5, 10, -5, 17, 0, 11, 3, 0, 4], fade(Color("c5ebff"), k * 0.85))
		line(Vector2(-20, 0), Vector2(12, -1), fade(CREAM, k), 1.2)
		home_transform()
