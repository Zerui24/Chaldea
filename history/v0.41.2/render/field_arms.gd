extends "res://render/talents.gd"

func arm_art(f, pos, q):
	var tone = f.get("col", Color("a3bdff"))
	var alpha = clampf(1.0 - q, 0.0, 1.0)
	var r = f.get("r", 40.0)
	if f.kind == "arm_tell":
		ring(pos, r, fade(tone, 0.7))
		ring(pos, r * (1.0 - q), fade(CREAM, 0.5), 1.4)
		return true
	if f.kind in ["shield_hit", "sigil_break"]:
		var radius = r * (1.0 - pow(alpha, 3))
		glow(pos, r, fade(tone, 0.42 * alpha))
		ring(pos, radius, fade(tone, alpha), 2.8)
		ring(pos, radius * 0.85, fade(CREAM, alpha * 0.79), 1.3)
		for j in 6:
			var a = TAU * j / 6 + q * 0.62
			star(pos + Vector2.from_angle(a) * radius, 2.0 + alpha * 5, fade(tone, alpha))
		return true
	if f.kind != "weapon": return false
	var u = Vector2.from_angle(f.a)
	var v = u.orthogonal()
	var progress = 1.0 - pow(1.0 - q, 3.0)
	var lum = GOLD if f.evolved else tone.lerp(CREAM, 0.48)
	var swing = sin(PI * clampf(q * 1.08 + 0.05, 0.0, 1.0))
	match f.shape:
		"circle", "arc":
			var half = PI if f.shape == "circle" else deg_to_rad(f.w * 0.5)
			var rho = r * (0.68 + 0.32 * progress)
			var width = 3.2 if f.m in ["cut", "sweep"] else 2.0
			ring(pos, rho, fade(tone, 0.67 * alpha), width * 2.0, f.a - half, f.a + half)
			ring(pos, rho * 0.96, fade(lum, 0.85 * alpha), width, f.a - half * 0.95, f.a + half * 0.95)
			if not cheap:
				for j in 7:
					var dir = Vector2.from_angle(f.a + half * (j / 3.0 - 1.0))
					var end = pos + dir * rho
					line(end - dir * 18 * alpha, end, fade(lum, 0.33 * alpha), 1.5)
					star(end, alpha * (3.0 + j % 2 * 3.0), fade(lum, alpha))
		"line", "shot", "extra":
			var width = 2.1 if f.shape == "extra" else (6.0 if f.shape == "shot" else 11.0)
			var tip = pos + u * r
			ray(pos + u * r * q * 0.37, tip, width * alpha + 0.3, tone, alpha)
			if f.shape != "extra":
				for j in [-1, 1]:
					ray(pos + u * r * 0.28 + v * j * width, tip, width * 0.38, lum, alpha * 0.72)
				star(tip, alpha * 16.0, fade(lum, alpha))
				glow(pos + u * 61.0, 34.0, fade(lum, alpha * 0.72))
		"pair":
			for signum in [-1, 1]:
				var hue = Color("ff653b") if signum < 0 else Color("aae6ff")
				var path = PackedVector2Array()
				for j in 13:
					var t = j / 12.0
					path.append(pos + u * r * t + v * signum * f.w * 0.47 * sin(t * PI))
				draw_polyline(path, fade(hue, alpha * 0.74), 3.0, true)
				var step = 1.0 - progress if f.back else progress
				var point = pos + u * r * step + v * signum * f.w * 0.47 * sin(step * PI)
				star(point, 6.0 + swing * 7.0, fade(hue, alpha))
		"wave":
			katana_sweep(pos, u, r, f.w * 1.65, q)
	return true

func field_responses(s):
	if s.hero.id == "mash":
		if s.skill.guarding(s):
			var a = PI if s.skill.facing < 0 else 0.0
			var alpha = sin(PI * clampf((s.t - s.skill.guard_at) / 0.8, 0.0, 1.0))
			ring(MID, 52, fade(ICE, alpha * 0.92), 3.0, a - PI / 3, a + PI / 3)
			star(MID + Vector2.from_angle(a) * 52, 10, fade(CREAM, alpha))
		if s.skill.counter:
			diamond(MID + Vector2(0, -80), 6.0 + 1.8 * sin(s.t * 6), GOLD)
		for wall in s.skill.walls:
			var side = wall.u.orthogonal()
			var center = wall.pos + offset
			var a = smoothstep(0.0, 0.22, wall.until - s.t)
			var half = wall.half
			var x = center - side * half
			var y = center + side * half
			draw_line(x, y, fade(Color("7960e2"), 0.53 * a), 12.0, true)
			line(x, y, fade(ICE, 0.97 * a), 2.0)
			for j in 9:
				var p = x.lerp(y, j / 8.0)
				var d = wall.u * 6
				line(p - d, p + d, fade(CREAM, 0.82 * a), 1.5)
				if j % 2 == 0:
					diamond(p, 6.0, fade(Color("c1a4ff"), a))
					star(p, 10.0, fade(ICE, a))
	if s.hero.id == "scathach":
		for e in s.enemies:
			if e.get("rune_until", 0.0) <= s.t or e.h <= 0: continue
			var p = e.pos + offset - Vector2(0, e.head + 6.0)
			var tone = Color("ff587c")
			glow(p, 17, fade(tone, 0.67))
			ring(p, 7, tone, 1.8)
			line(p + Vector2(-4, -3), p + Vector2(3, 4), CREAM, 1.8)
			line(p + Vector2(3, -4), p + Vector2(-3, 4), CREAM, 1.8)
	if s.hero.id == "lancelot" and s.trained(0):
		for j in 2:
			var p = MID + Vector2(-7 + 14 * j, -77)
			diamond(p, 6, Color("312140"))
			diamond(p, 4, Color("ff5d8d") if s.skill.fury > j else Color("8778ab"))

func katana_sweep(pos: Vector2, axis: Vector2, reach: float, width: float, phase: float):
	var n:= 10 if cheap else 20
	var normal:= Vector2(- axis.y, axis.x) * (-1.0 if axis.x >= 0.0 else 1.0)
	var broadside:= smoothstep(0.76, 0.97, absf(axis.x))
	var origin:= lerpf(27.0, minf(72.0, reach * 0.4), broadside)
	var lift:= clampf((origin * axis.y + 10.0) / maxf(0.5, absf(axis.x)), - width * 0.8, width * 0.8) * broadside
	var start:= minf(origin + phase * phase * reach * 0.45, reach * 0.87)
	var fade_out:= minf(1.0, (1.0 - phase) * 1.55)
	var edge:= PackedVector2Array()
	edge.resize(n * 2)
	for layer in 3:
		var thickness: float = [0.65, 0.29, 0.09][layer] * width * (1.0 - phase * 0.74)
		for j in n + 1:
			var part:= float(j) / n
			var bend:= sin(PI * part)
			var y:= lift * (1.0 - part) - bend * width * 0.49
			var point:= pos + axis * lerpf(start, reach, part) + normal * y
			edge[j] = point
			if j > 0 and j < n: edge[2 * n - j] = point + normal * (thickness * bend)
		var ink: Color = [Color("8997ff"), Color("96ebfe"), Color("fffbf5")][layer]
		draw_colored_polygon(edge, fade(ink, fade_out * [0.22, 0.62, 1.0][layer]))
	star(pos + axis * reach, 10 * (1.0 - phase), fade(Color("dffaff"), fade_out))
