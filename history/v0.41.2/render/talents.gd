extends "res://render/ascension.gd"

const SAKURA = Color("ff90ca")
const EMBER = Color("ff694c")
const MALICE = Color("d94dd0")

func flower_glyph(s, f):
	var p = offset + f.pos
	if not visible_point(p): return
	var a = clampf((f.end - s.t) * 4.0, 0, 1) * (0.34 if f.passed else 1.0)
	var hue = SAKURA if f.passed else SAKURA.lerp(CREAM, 0.23)
	var phase = s.t * 1.7
	glow(p, 57, fade(SAKURA, 0.52 * a))
	draw_circle(p, 17, fade(Color("4c102e"), a * 0.6))
	for j in 5:
		var u = Vector2.from_angle(j * TAU / 5.0 + phase * 0.22)
		var length = 24.0 + sin(phase * 3 + j)
		petal(p + u * 2.0, length, u.angle(), hue, a * 0.96, 0.42)
		diamond(p + u * 11, 2.5, fade(CREAM, a))
		if not cheap: star(p + u * (31.0 + 2.0 * sin(phase + j)), 4.0, fade(CREAM, a))
	star(p, 12 + sin(phase * 3) * 2, fade(CREAM, a))
	if f.shade and a > 0.3:
		var view = Vector2(0, -33) + p
		actor("okita", view, 0.82, 1 if MID.x >= p.x else -1, "idle", s.t, 0.0, false, {"echo_tint": Color(0.65, 1.0, 0.99, 0.42 * a)})
	if s.skill.guide and s.skill.guide.f == f:
		for j in 7:
			var q = fposmod(s.t * 2.0 + j / 7.0, 1.0)
			diamond(MID.lerp(p, q), 2.5, fade(ICE, sin(q * PI)))

func stake_art(p, a, k, light):
	draw_set_transform(p, a, Vector2.ONE * k)
	facet([0, 0, -4, -10, -4, -50, 4, -50, 4, -10], Color("202038"))
	facet([0, 0, 0, -51, 4, -50, 4, -10], Color("d8fbff"))
	line(Vector2(-3, -12), Vector2(-3, -52), ICE, 1.5)
	line(Vector2(0, -50), Vector2(0, -67), Color("73303d"), 5)
	facet([-12, -54, 0, -51, 12, -54, 8, -48, -8, -48], GOLD)
	diamond(Vector2(0, -66), 3.5, CREAM)
	glow(Vector2(0, -51), 22, fade(ICE, 0.44 + 0.31 * light))
	star(Vector2(0, -51), 9 + 3 * light, Color("e1ffff"))
	home_transform()

func shadow_gun(pos, a, alpha):
	var flip = -1 if cos(a) < 0 else 1
	glow(pos, 25, fade(EMBER, 0.61 * alpha))
	stamp("rifle", pos, a + PI, Vector2(0.43, - flip * 0.43), fade(Color("ffdba0"), alpha))
	star(pos, 9, fade(GOLD, alpha))
	if not cheap:
		for j in 3:
			var q = pos - Vector2.from_angle(a) * (8 + 22 * j)
			draw_rect(Rect2(q, Vector2(3, 2)), fade(GOLD, 0.76 * alpha))

func field_arts(s):
	if not s.trained(0): return
	match s.index:
		1:
			for f in s.skill.petals: flower_glyph(s, f)
		2:
			for blade in s.skill.stakes:
				var p = blade.pos + offset
				if not visible_point(p, 96): continue
				var k = clampf((s.t - blade.at) * 10.0, 0, 1)
				var a = blade.n * 0.16 - 0.19
				glow(p, 38, Color("39aaff6e"))
				ring(p, 12 + sin(s.t * 5.0), Color("7fe7ffa4"), 1.4)
				stake_art(p - Vector2(0, 72 * pow(1.0 - k, 2)), a, 0.84, 0.5 + 0.5 * sin(s.t * 7 + blade.n))
			if s.skill.cross_at:
				var p = s.skill.cross_at.pos + offset
				for a in [- 0.82, 0.82]:
					var d = Vector2.from_angle(a) * 16
					line(p - d, p + d, CREAM, 1.5)
				star(p, 17, ICE)
		3:
			for f in s.skill.pyres:
				var p = f.pos + offset
				if not visible_point(p, f.r): continue
				var alpha = clampf((f.end - s.t) * 3, 0, 1)
				draw_circle(p, f.r, fade(Color("27081d"), 0.17 * alpha))
				ring(p, f.r, fade(MALICE, 0.46 * alpha), 1.4)
				for j in (8 if cheap else 17):
					var u = Vector2.from_angle(j * 2.4 + 0.11 * s.t)
					var q = fposmod(s.t * 1.46 + j * 0.56, 1.0)
					var v = p + u * f.r * (0.67 + 0.28 * cos(j * 4.8))
					var w = (1.0 - q) * alpha
					line(v, v + Vector2(-7, -22) * (1.0 + q), fade(Color("300b2f"), w), 7 * w + 0.56)
					line(v + Vector2(1, -1), v + Vector2(8, -16) * (1.0 + q), fade(MALICE, w), 3 * w + 0.6)
					star(v - Vector2(0, q * 37), 7 * w, fade(EMBER, w))
		4:
			var f = s.skill.fence
			if f:
				var p = f.pos + offset
				var v = f.u.orthogonal()
				var w = clampf((f.end - s.t) * 4, 0, 1)
				var k = smoothstep(0, 0.16, s.t - f.at)
				for j in [-8, 8]:
					line(p + v * 134 + f.u * j, p - v * 134 + f.u * j, fade(Color("562b23"), w), 4)
					line(p + v * 134 + f.u * j, p - v * 134 + f.u * j, fade(GOLD, w * 0.85), 1.25)
				for i in range(-4, 5):
					var base = p + v * i * 32
					var tip = base + f.u * (10 + 18 * k)
					line(base - f.u * 16, tip, fade(Color("321321"), w), 8)
					line(base - f.u * 14, tip, fade(Color("bf6e42"), w), 4)
					line(base - f.u * 14, tip, fade(Color("ffbd73"), w), 1.2)
					draw_colored_polygon(PackedVector2Array([tip + f.u * 5, tip - f.u * 8 + v * 5, tip - f.u * 8 - v * 5]), fade(CREAM, w))
					diamond(base, 3.0, fade(EMBER, w))
			for gun in s.skill.left_pair:
				shadow_gun(gun.pos + offset, gun.a, 0.72 + 0.16 * sin(s.t * 6))
			for gun in s.skill.flanks:
				var p = gun.pos + offset
				var w = clampf((s.t - gun.at) * 4, 0, 1)
				shadow_gun(p, lerp_angle(gun.a, s.angle, w), 0.9)

func token_arts(s):
	if s.index == 1 and s.skill.dash:
		var dir = Vector2.from_angle(s.heading)
		for j in 5:
			var point = MID - dir * (17 + j * 12) + dir.orthogonal() * sin(s.t * 6 + j) * 24
			petal(point, 13, dir.angle(), SAKURA, 0.85 - j * 0.13)
	elif s.index == 3 and s.skill.ward:
		var p = MID + Vector2(cos(s.t * 2.4) * 51, 26 * sin(s.t * 2.4) - 21)
		glow(p, 29, Color("ed46bcb4"))
		draw_circle(p, 9, Color("240d23"))
		ring(p, 8, MALICE, 2)
		star(p, 13, CREAM)
		for i in 5:
			diamond(p + Vector2(sin(s.t * 7 + i) * 5, - i * 4 - 2), 5 - i * 0.8, fade(MALICE, 1.0 - i * 0.17))

func np_talents(s):
	if not s.trained(5): return
	var t = s.np.age
	match s.index:
		1:
			if not s.np.has("flank"): return
			for f in s.skill.petals:
				var p = f.pos + offset
				var dest = s.np.flank + offset
				var u = (dest - p).normalized()
				glow(p, 42, Color("ff8ce593"))
				for j in 5: petal(p, 21, TAU * j / 5 + t, SAKURA, 0.91, 0.43)
				for hit in [0.66, 0.9]:
					var w = clampf(1.0 - absf(t - hit) / 0.19, 0.0, 1.0)
					if w > 0:
						ray(p - u * 25, dest + u * 51, w * 14 + 2, ICE, w)
						star(dest, w * 36, CREAM)
						actor("okita", p, 0.9, 1 if p.x < dest.x else -1, "strike", s.t, 0.42, false, {"echo_tint": Color(0.58, 1.0, 0.92, w * 0.69)})
		2:
			for blade in s.skill.stakes:
				stake_art(blade.pos + offset, - 0.23, 0.92, t)
		3:
			var pos = s.np.pos + Vector2.from_angle(s.np.a) * s.np.offset + offset
			var alpha = smoothstep(0.5, 0.73, t)
			if alpha > 0:
				medallion(pos, s.np.w, t * 0.21, MALICE, alpha * 0.84, 7)
				if t > 0.92: glow(pos, s.np.w, fade(EMBER, 0.49 + sin(t * 14) * 0.18))

func talent_hits(f, pos, q):
	var alpha = 1.0 - q
	match f.kind:
		"shade", "kaeshi", "crane", "matchlock", "converge", "transfer":
			var end = f.end + offset
			var path = end - pos
			if path.length_squared() < 0.5:
				star(pos, 19 * alpha, CREAM)
				return true
			var u = path.normalized()
			var v = u.orthogonal()
			var lead = pos.lerp(end, minf(1.0, q * 4))
			var hue = ICE
			match f.kind:
				"transfer":
					var p = pos
					for j in 6:
						var amt = (j + 1.0) / 6
						var tip = pos.lerp(end, amt) + v * sin(amt * PI) * 28
						line(p, tip, fade(MALICE, alpha), alpha * 3.0 + 1.0)
						if j % 2 == 1: diamond(tip, 5.0 * alpha, CREAM)
						p = tip
					star(end, 14 * alpha, MALICE)
					return true
				"matchlock":
					shadow_gun(pos - u * q * 14, f.a, alpha)
					glow(pos, 39 * alpha, fade(EMBER, alpha))
					ray(pos, end, 6 * alpha + 1.0, GOLD, alpha)
					line(pos, end, fade(CREAM, alpha), 1.9)
					star(pos, 25 * alpha, CREAM)
					return true
				"shade":
					actor("okita", pos, 0.91, 1 if u.x >= 0 else -1, "strike", q, 0.36 + 0.31 * q, false, {"echo_tint": Color(0.55, 1.0, 1.0, alpha * 0.55)})
				"kaeshi": hue = SAKURA
				"crane": hue = EMBER if f.side < 0 else (GOLD if f.side == 0 else ICE)
				"converge":
					hue = GOLD
					stake_art(lead, u.angle() - PI * 0.5, 0.74, alpha)
			var tail = pos.lerp(end, q * 0.43)
			if tail.distance_squared_to(lead) > 0.1: ray(tail, lead, 10 * alpha + 1, hue, alpha)
			line(pos, end, fade(CREAM, alpha * 0.77), 1.45)
			for j in (3 if cheap else 6):
				var p = pos.lerp(end, fposmod(0.19 * j + q * 0.17, 1.0)) + v * (9.0 + q * 14.0) * sin(j * 11.0)
				star(p, (11 - j) * alpha, hue)
		"attract", "projected", "shatter_sword", "revenge":
			var dir = -1 if f.kind == "attract" else 1
			var color = ICE if dir < 0 or f.kind == "projected" else (MALICE if f.kind == "revenge" else EMBER)
			var strength = 1.0 - (1.0 - q) * (1.0 - q)
			var r = f.r * (strength if dir > 0 else 1.0 - strength)
			if f.kind == "shatter_sword":
				if f.get("final", false): medallion(pos, f.r * strength, q, GOLD, alpha, 9)
				star(pos, 82 * alpha, CREAM)
			glow(pos, f.r, fade(color, 0.46 * alpha))
			ring(pos, r, fade(color, 0.95 * alpha), 1.0 + 3.0 * alpha)
			for j in (5 if cheap else 11):
				var v = Vector2.from_angle(j * 2.4 + q * 0.17)
				var p = pos + v * r
				ray(p - v * dir * (14 + 18 * alpha), p + v * dir * 12, 2 + 5 * alpha, color if j % 2 else CREAM, alpha)
		_: return false
	return true
