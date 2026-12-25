extends "res://render/actors.gd"

func fan(pos, r, a, half, tint):
	if r < 0.05 or half <= 0.001: return
	var path = PackedVector2Array([pos])
	var count = maxi(10, ceili(half * 25))
	for i in count + 1: path.append(pos + Vector2.from_angle(a - half + half * 2 * i / count) * r)
	draw_colored_polygon(path, tint)

func band(pos, r1, r2, a, b, col):
	if r2 <= r1 or b - a < 0.001: return
	if r1 <= 0.01:
		fan(pos, r2, (a + b) * 0.5, (b - a) * 0.5, col)
		return
	ring(pos, (r1 + r2) * 0.5, col, r2 - r1, a, b)

func warning_zone(z, age, origin, ratio, hue, preview = false):
	if age < z.delay: return
	var dt = age - z.trigger
	if dt > 0.37 and (z.type != "bolt" or not preview): return
	var pos = origin + z.pos * ratio
	var q = clampf((age - z.delay) / maxf(0.01, z.trigger - z.delay), 0, 1)
	var live = dt >= 0
	var alpha = clampf(1 - dt / 0.37, 0, 1)
	var fill = fade(hue, (0.59 * alpha if live else 0.13 + 0.22 * q))
	var border = fade(Color("fff2bf") if live else hue.lightened(0.25), 0.81 * alpha)
	var hot = fade(Color("fff3bd"), 0.89 * alpha)
	var width = 2.2 if live else 1.8
	if z.type == "disk":
		var r = z.r * ratio
		var hole = z.inner * ratio
		if hole > 0.01:
			band(pos, hole, r, 0, TAU, fill)
			ring(pos, hole, border, width)
		else: draw_circle(pos, r, fill)
		ring(pos, r, border, width)
		if not live:
			ring(pos, maxf(hole, r - 6), hot, 2.7, - PI * 0.5, - PI * 0.5 + TAU * q)
			if hole <= 0.01:
				line(pos - Vector2(10, 0), pos + Vector2(10, 0), hot, 1.3)
				line(pos - Vector2(0, 10), pos + Vector2(0, 10), hot, 1.3)
		else:
			ring(pos, r * (0.78 + 0.22 * (1 - alpha)), fade(hue.lightened(0.52), alpha), 4)
			for i in 7:
				var delta = Vector2.from_angle(TAU * i / 7)
				var point = pos + delta * (hole + (r - hole) * 0.6)
				line(point, point - Vector2(0, ratio * 178 * alpha), fade(hue, alpha * 0.68), 6 * ratio)
				line(point, point - Vector2(0, ratio * 122 * alpha), hot, 2)
			glow(pos, r * 1.1, fade(hue, 0.69 * alpha))
	elif z.type == "arc":
		var half = z.span * 0.5
		var r = z.r * ratio
		fan(pos, r, z.a, half, fill)
		ring(pos, r, border, width, z.a - half, z.a + half)
		for signum in [-1, 1]: line(pos, pos + Vector2.from_angle(z.a + signum * half) * r, border, width)
		if live:
			band(pos, r * 0.64, r * 0.99, z.a - half, z.a + half, fade(hue, 0.47 * alpha))
			ring(pos, r * (0.66 + (1 - alpha) * 0.31), hot, 6 * alpha + 0.1, z.a - half, z.a + half)
			for i in 15:
				var u = Vector2.from_angle(z.a + half * (i - 7) / 7.0)
				line(pos + u * r * 0.23, pos + u * r * (0.71 + 0.19 * sin(i * 45 + age * 12)), fade(hot, alpha * 0.6), 1 + 3 * (i % 3))
		else: ring(pos, r * q, hot, 1.3, z.a - half, z.a + half)
	else:
		var u = Vector2.from_angle(z.a)
		var length = z.length * ratio
		var w = (z.width if z.type == "lane" else 12) * ratio * 0.5
		var v = Vector2(- u.y, u.x) * w
		var end = pos + u * length
		if z.type == "bolt" and live:
			if preview:
				var ball = pos + u * dt * z.speed * ratio
				glow(ball, 19, hue)
				draw_circle(ball, 5, hue)
				draw_circle(ball, 2.4, CREAM)
			return
		draw_colored_polygon(PackedVector2Array([pos - v, pos + v, end + v, end - v]), fill)
		if z.type == "bolt":
			line(pos, end, border, 1.2)
			draw_circle(end, 2.0, hot)
			return
		for signum in [-1, 1]:
			line(pos + v * signum, end + v * signum, border, width)
			if not live: line(pos + v * signum, pos + v * signum + u * length * q, hot, 2.6)
		line(end + v, end - v, border, width)
		if live:
			line(pos, end, fade(hue, 0.68 * alpha), w * (1.1 + 0.7 * alpha))
			line(pos, end, hot, maxf(1, w * 0.5 * alpha))
			for i in 6:
				var from = pos + v * sin(i * 32.6) * 0.8 + u * length * fposmod(0.12 * i + dt * 1.4, 0.9)
				line(from, from + u * length * 0.15, hot, 1.8)
		else:
			for i in range(1, ceili(length / 48)):
				var point = pos + u * i * 48
				line(point - u * 6 - v * 0.18, point, fade(hot, 0.44), 1.4)
				line(point - u * 6 + v * 0.18, point, fade(hot, 0.44), 1.4)

func point_color(it):
	if it.rarity == 2: return Color("a9f3ff")
	if it.rarity == 1: return Color("efafff")
	return Color("91efde") if it.type == 1 else GOLD

func item_icon(id, pos, sz, motion, fx = true):
	var item = Lib.by_id[id]
	if item.rarity and fx:
		var hue = point_color(item)
		glow(pos, sz * 0.84, fade(hue, 0.28 + 0.09 * sin(motion * 2.8)))
		if item.rarity == 2:
			ring(pos, sz * 0.58, fade(hue, 0.7), 1, motion, motion + PI * 0.73)
			ring(pos, sz * 0.58, Color("efaaefba"), 1, motion + PI, motion + PI * 1.73)
		for j in (8 if item.rarity == 2 else 4):
			var turn = j * 2.39 + motion * 0.32
			var h = 0.5 + 0.5 * sin(j * 3.32 + motion * 3.84)
			star(pos + Vector2.from_angle(turn) * (0.51 + 0.063 * sin(j)) * sz, sz * (0.025 + 0.05 * h), fade(hue, 0.3 + 0.7 * h))
	picture(Lib.icon(id), pos, sz)

func warning_mark(point, age, warning, is_chief):
	var q = clampf(age / warning, 0.0, 1.0)
	var pulse = sin(PI * q * 3.0)
	var scale = (1.24 if is_chief else 1.0) * (1.0 + 0.095 * pulse + 0.18 * q + 0.32 * (1.0 - smoothstep(0.0, 0.14, age)))
	var pt = Vector2(point.x, clampf(point.y - 22.0 - pulse * 2.0, 66.0 * Profile.prefs.hud * 0.01 + 23.0, 539.0)).round()
	var hot = Color("ff263f")
	glow(pt, 43.0 + 9 * q, fade(Color("ff0e16"), 0.69 + 0.16 * q))
	draw_set_transform(pt, 0.0, Vector2.ONE * scale)
	facet([-10, -19, 8, -19, 10, -15, 5, 5, -5, 5, -11, -14], Color("310516"))
	facet([-8, -17, 7, -17, 8, -14, 4, 4, -4, 4, -9, -14], Color("fff3c6"))
	facet([-6, -15, 6, -15, 3, 2, -3, 2], hot)
	diamond(Vector2(0, 11), 8, Color("360015"))
	diamond(Vector2(0, 11), 6, CREAM)
	diamond(Vector2(0, 11), 4, hot)
	rule(-4, -13, 7, Color("ffb997"), 1.2)
	home_transform()

func charge_marks(s, origin):
	for e in s.enemies:
		if e.h <= 0 or not e.dash: continue
		var pt = e.pos + origin
		if pt.x < 0.0 or pt.x > 1152.0 or pt.y < 26.0 or pt.y > 653.0: continue
		warning_mark(pt - Vector2(0, e.head), e.dash.age, e.dash.warning, false)
	var f = s.boss
	if f and f.spell and f.spell.skill.get("dash", false) and f.spell.age <= f.spell.skill.windup + 0.23:
		warning_mark(f.e.pos + origin - Vector2(0, f.e.head), f.spell.age, f.spell.skill.windup, true)
