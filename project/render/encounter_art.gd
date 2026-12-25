extends "res://render/zones.gd"

func seal_art(field, origin):
	var time = field.age
	var mark = Color("ff685e")
	var core = Color("ffe5ae")
	for z in field.zones:
		if time < z.delay or time > z.end: continue
		var p = z.pos + origin
		var progress = clampf((time - z.delay) / (z.trigger - z.delay), 0.0, 1.0)
		var after = time - z.trigger
		var fadeout = smoothstep(0.0, 0.22, z.end - time)
		var strength = fadeout * (0.42 if z.spent else 1.0)
		var flare = maxf(0.0, 1.0 - absf(after) / 0.26)
		if z.type == "bead":
			if z.spent: continue
			var r = 5.0 + (1.0 - progress) * 8.0
			glow(p, 25, fade(mark, 0.85))
			ring(p, r, core, 1.7)
			diamond(p, 3.0 + 4.0 * progress, mark)
			line(p + z.dir * 12, p + z.dir * 27.0, core, 1.7)
			continue
		if after < 0.0:
			warning_zone(z, time, origin, 1.0, mark)
			continue
		var tint = fade(mark, strength * (0.35 + 0.26 * flare))
		var hot = fade(core, (0.68 + 0.32 * flare) * strength)
		if z.type == "disk":
			draw_circle(p, z.r, tint)
			ring(p, z.r, hot, 2.3)
			ring(p, z.r * (1.0 - 0.28 * flare), fade(mark, 0.7 * strength), 7.0)
			ring(p, z.r * 0.67, fade(core, 0.37 * strength), 1.5)
			for j in 10:
				var u = Vector2.from_angle(TAU * j / 10.0 + time * 0.7)
				var k = fposmod(j * 0.377 + after * 1.8, 1.0)
				line(p + u * (z.r - 6.0), p + u * z.r * 0.78, hot, 2.3)
				diamond(p + u * k * z.r, 5.0 * (1.0 - k), hot)
		else:
			var u = Vector2.from_angle(z.a)
			var v = u.orthogonal() * z.width * 0.5
			var endpoint = p + u * z.length
			draw_colored_polygon(PackedVector2Array([p - v, p + v, endpoint + v, endpoint - v]), tint)
			line(p, endpoint, fade(core, (0.14 + 0.67 * flare) * strength), z.width * (0.22 + 0.35 * flare))
			for j in [-1, 1]:
				line(p + v * j, endpoint + v * j, hot, 2.1)
				line(p + v * j * 0.83, endpoint + v * j * 0.83, fade(mark, strength * 0.77), 3.0)
			for j in 26:
				var at = p + u * fposmod(j * 76.0 + time * 101.0, z.length)
				if FULL.has_point(at): diamond(at, 4.7 + 5.0 * flare, hot)

func phase_art(f, origin):
	if f.shield <= 0.0: return
	var q = 1.0 - f.shield / Boss.BREAK_TIME
	var p = f.e.pos + origin
	var color = Color("ffca66").lerp(Color("a1f1ff"), q)
	var life = 1.0 - smoothstep(0.77, 1.0, q)
	var r = 91.0 + 11.0 * sin(q * PI)
	glow(p, r * 1.68, fade(color, 0.52 * life))
	ring(p, r, fade(color, life), 2.0)
	ring(p, r - 6.0, fade(CREAM, 0.62 * life), 1.0)
	ring(p, r + 125.0 * sqrt(q), fade(CREAM, (1.0 - q) * 0.76), 2.8)
	for j in 12:
		var a = TAU * j / 12.0 + q * 0.7
		var u = Vector2.from_angle(a)
		var piece = p + u * (r + eases(q, j))
		diamond(p + u * r, 4.7, fade(CREAM, life))
		line(piece, piece + u * 19.0, fade(color, (1.0 - q) * 0.8), 3.0)
		star(piece, 9.0 * (1.0 - q), fade(CREAM, life))

func eases(q, n): return sqrt(q) * (27.0 + (n * 71) % 132)
