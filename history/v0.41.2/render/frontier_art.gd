extends "res://render/ultimate.gd"

const BORDER_HUE = ["ff965d", "ffde7a", "ffca6b", "74f4ff", "99dbff", "ffbe63", "ffd186", "db79ff", "97c7ff"]
const HAZARD = Color("ff5e46")
const REFUGE = Color("66f7f2")
var veil = ColorRect.new()

func _ready():
	super._ready()
	veil.size = Vector2(1152, 648)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var program = ShaderMaterial.new()
	program.shader = preload("res://render/fog.gdshader")
	veil.material = program
	veil.hide()
	add_child(veil)

func border_segment(s, base, axis, outward, extent, mud):
	var t = s.t
	var col = Color(BORDER_HUE[s.sector])
	var start = base - axis * extent
	var end = base + axis * extent
	if maxf(start.x, end.x) < -75.0 or minf(start.x, end.x) > 1227.0 or maxf(start.y, end.y) < -84 or minf(start.y, end.y) > 732: return
	if mud:
		black_tide(base, axis, outward, extent, t)
		return
	var k = outward * 22.0
	draw_polygon(PackedVector2Array([start, end, end + k, start + k]), PackedColorArray([fade(col, 0.42), fade(col, 0.42), CLEAR, CLEAR]))
	line(start, end, fade(col, 0.18), 13)
	line(start, end, fade(col, 0.83), 3.0)
	line(start - outward * 6, end - outward * 6, fade(CREAM, 0.66), 1.0)
	var num = roundi(extent / 52.0)
	for j in range(- num, num + 1):
		var mid = base + axis * (extent * j / num)
		if not visible_point(mid, 93): continue
		var f = 0.5 + 0.5 * sin(t * 2.0 + j * 0.8)
		if j % 2 == 0:
			glow(mid, 36 + 13 * f, fade(col, 0.34))
			diamond(mid, 9, Color("24142b"))
			diamond(mid, 7, col)
			diamond(mid, 4, Color("321f32"))
			if not j % 4: star(mid, 9 + f * 4, CREAM)
			line(mid - axis * 12 - outward * 6, mid, fade(CREAM, 0.7))
			line(mid + axis * 12 - outward * 6, mid, fade(CREAM, 0.7))
		else:
			for n in range(-2, 3):
				var p = mid + axis * n * 8
				line(p, p + outward * (9.0 - 2 * absf(n)), fade(col, 0.86), 1.2)

func black_tide(base, axis, outward, extent, t):
	var low = maxi(floori(- extent / 6.0), floori((-70.0 - base.dot(axis)) / 6.0))
	var high = mini(ceili(extent / 6.0), ceili(((1222.0 if axis.x else 718.0) - base.dot(axis)) / 6.0))
	if high - low < 1: return
	var front = PackedVector2Array()
	var crest = PackedVector2Array()
	var deep = PackedVector2Array()
	var crest_tint = PackedColorArray()
	var glow_tint = PackedColorArray()
	for n in range(low, high + 1):
		var x = clampf(n * 6.0, - extent, extent)
		var a = x * 0.041 + 1.75 * t
		var b = x * 0.097 - 1.34 * t
		var point = base + axis * x
		var height = sin(a) * 3.0 + cos(b) * 1.7 + sin(b * 2.6 + t) * 0.81
		var peak = pow(0.5 + 0.5 * cos(a * 0.7 - b), 5.0) * pow(0.5 + 0.5 * sin(a + t * 0.6), 2.0)
		var power = 0.5 + 0.5 * cos(a + t * 0.37 + cos(b))
		front.append(point + outward * (height - 2.0 - peak * 14.0))
		crest.append(point + outward * (height * 2.0 + 8.0 + cos(a * 0.28 - t) * 5.0))
		deep.append(point + outward * (height * 1.84 + 29.0 + sin(a * 0.65) * 8.0))
		crest_tint.append(Color("9c37ff").lerp(Color("ffada8"), power * 0.76))
		glow_tint.append(fade(Color("ff5789"), 0.08 + power * 0.3))
	draw_polyline(deep, Color("14081bdc"), 32.0)
	draw_polyline(crest, Color("1b071f"), 27.0)
	draw_polyline(crest, Color("3d0b4a"), 13.0)
	draw_polyline(crest, Color("6a1e79"), 4.0)
	draw_polyline(front, Color("1c0926ed"), 10.0)
	draw_polyline_colors(front, glow_tint, 13.0)
	draw_polyline_colors(front, crest_tint, 2.5, true)
	draw_polyline_colors(deep, glow_tint, 2.5)
	line(base - axis * extent, base + axis * extent, Color("f4bdffab"), 1.0)
	for j in range(low, high):
		if posmod(j, 6) != 0: continue
		var life = fposmod(t * (0.43 + 0.15 * sin(j * 3.22)) + 0.463 * j, 1.0)
		var peak = sin(life * PI)
		var p = crest[j - low] + outward * (19.0 - life * 47.0) + axis * (sin(j * 2.4 + life * 5.0) * 6.0)
		var col = Color("fc578c") if j % 4 else Color("c58bff")
		glow(p, 11.0 * peak + 4.0, fade(col, 0.45 * peak))
		diamond(p, (2.6 + sin(j * 54.0)) * peak, fade(CREAM, 0.9 * peak))
		if posmod(j, 24) == 0:
			glow(front[j - low], 38.0 + 9.0 * sin(t + j), fade(col, 0.34))
			star(front[j - low], 6.0, fade(CREAM, 0.76))

func edge_art(s):
	if s.variant >= 0: return
	var half = s.frontier.half
	var center_pos = s.origin + offset
	var limit = half - abs(s.p.pos - s.origin)
	if limit.x > 672.0 and limit.y > 425.0: return
	var a = (center_pos - half).clamp(Vector2.ZERO, FULL.size)
	var b = (center_pos + half).clamp(Vector2.ZERO, FULL.size)
	var shade = Color("270d32ac") if s.sector == 7 else (Color("06153616") if s.sector == 3 else Color("1509175c"))
	if a.x > 0.0: draw_rect(Rect2(0.0, 0.0, a.x, FULL.size.y), shade)
	if b.x < FULL.size.x: draw_rect(Rect2(b.x, 0.0, FULL.size.x - b.x, FULL.size.y), shade)
	if a.y > 0.0: draw_rect(Rect2(a.x, 0.0, b.x - a.x, a.y), shade)
	if b.y < FULL.size.y: draw_rect(Rect2(a.x, b.y, b.x - a.x, FULL.size.y - b.y), shade)
	for j in [-1.0, 1.0]:
		if limit.x < 672.0: border_segment(s, center_pos + Vector2(j * half.x, 0), Vector2.DOWN, Vector2(j, 0), half.y, s.sector == 7)
		if limit.y < 425.0: border_segment(s, center_pos + Vector2(0, j * half.y), Vector2.RIGHT, Vector2(0, j), half.x, s.sector == 7)
	if s.sector == 7 and (a != Vector2.ZERO or b != FULL.size):
		for point in [center_pos - half, center_pos + half, center_pos + Vector2(half.x, - half.y), center_pos + Vector2(- half.x, half.y)]:
			if visible_point(point, 35.0):
				glow(point, 39.0, Color("d469ffc3"))
				diamond(point, 5.0, Color("ffd2f3"))
				star(point, 10.0 + 2.0 * sin(s.t * 3.0), Color.WHITE)

func warning_disc(p, r, q, tint, secure = false):
	if not visible_point(p, r + 20): return
	draw_circle(p, r, fade(tint, 0.16 + 0.09 * q))
	ring(p, r, fade(Color("2b1827"), 0.84), 5.0)
	ring(p, r, fade(tint, 0.95), 2.8)
	ring(p, r - 5.0, fade(CREAM, 0.65), 1.3)
	if q < 1.0:
		ring(p, (r - 7) * q, fade(tint, 0.51), 3.4)
		ring(p, r + 3.0, CREAM, 2.0, - PI * 0.5, TAU * q - PI * 0.5)
	for j in 4:
		var dir = Vector2.from_angle(PI * 0.5 * j + q * 0.28)
		var mark = p + dir * r
		diamond(mark, 5.0, tint)
		line(mark - dir * 16.0, mark + dir * 9.0, fade(tint, 0.91), 2.0)
	if secure:
		glow(p, r * 1.23, fade(REFUGE, 0.34))
		medallion(p, r * 0.73, q, tint, 0.67, 8)
	elif q < 1.0:
		line(p - Vector2(10, 0), p + Vector2(10, 0), CREAM, 1.4)
		line(p - Vector2(0, 10), p + Vector2(0, 10), CREAM, 1.4)

func lane_art(p, dir, r, q, after, pillar):
	var a = p - dir * (6 if pillar else 1740)
	var b = p + dir * 1740
	var u = dir.orthogonal()
	var col = Color("e383ff") if pillar else HAZARD
	draw_colored_polygon(PackedVector2Array([a + u * r, b + u * r, b - u * r, a - u * r]), fade(col, 0.22 if after < 0 else 0.29))
	for j in [-1, 1]:
		var v = u * j * r
		line(a + v, b + v, Color("330a1bcc"), 4.0)
		line(a + v, b + v, fade(col, 0.95), 2.3)
		if q < 1.0: line(a + v * q, b + v * q, fade(CREAM, 0.75), 1.2)
	if after >= 0:
		var light = clampf(1.0 - after * 1.65, 0.0, 1.0)
		line(a, b, fade(CREAM, 0.64 * light), r * 0.93)
		line(a, b, fade(col, 0.72 * light), r * 1.9)
	for j in range(0 if pillar else -18, 19):
		var at = p + dir * (j * 57 + fposmod(q * 172, 57))
		if visible_point(at, 12):
			line(at - u * 9 - dir * 8, at, fade(CREAM, 0.77), 2.1)
			line(at + u * 9 - dir * 8, at, fade(CREAM, 0.77), 2.1)

func field_signals(s):
	var f = s.frontier
	var ev = f.active
	if not ev or s.np or s.shift or s.boss: return
	var k = s.sector
	var q = clampf((s.t - ev.at) / f.WARN[k], 0, 1)
	var after = s.t - ev.hit
	var p = ev.pos + offset
	match k:
		0:
			for spot in ev.spots:
				warning_disc(spot + offset, 58.0, q, HAZARD)
		1, 8: lane_art(p, ev.dir, 43.0 if k == 8 else 56.0, q, after, k == 8)
		2:
			if after < 0.0:
				for mark in ev.spots:
					var here = mark + offset
					line(here, here + ev.dir * 583, Color("fa853f42"), 35.0)
					line(here, here + ev.dir * 583, Color("ffb6759c"), 1.65)
					for j in 5:
						var to = here + ev.dir * (j + q) * 105
						for side in [-1.0, 1.0]: line(to - ev.dir * 12 + Vector2(0, 9 * side), to, CREAM, 2.4)
				line(Vector2(p.x, ev.gap + offset.y), Vector2(p.x, ev.gap + offset.y) + ev.dir * 583, Color("63ffce4d"), 103)
				ring(Vector2(576, ev.gap + offset.y), 42.0, REFUGE, 2.0)
		3:
			for j in 12:
				var at = fposmod(j * 150 + (s.t - ev.at) * 121, 1800.0) - 380.0
				var y = fposmod(j * 271 + s.t * 11.0, 633.0)
				var point = Vector2(at if ev.dir.x > 0 else 1152.0 - at, y)
				for n in 3:
					var h = point - ev.dir * n * 22.0
					for side in [-1, 1]:
						line(h, h - ev.dir * 15.0 + ev.dir.orthogonal() * side * 13.0, fade(REFUGE, 0.61 - 0.11 * n), 3.0)
		4:
			warning_disc(p, 101.0, q, GOLD, true)
			glow(p, 141 + 9 * sin(s.t * 5), Color("ffad58bd"))
			star(p, 29 + 4 * sin(s.t * 5.0), CREAM)
		5:
			if not ev.captured:
				warning_disc(p, 97.0, q, REFUGE, true)
				ring(p, 87, CREAM, 6.0, - PI * 0.5, - PI * 0.5 + TAU * ev.progress / 1.36)
				if after >= 0.0:
					line(p + Vector2(-14, 7), p + Vector2(16, -9), CREAM, 4)
					ring(p + Vector2(-3, 5), 7, GOLD, 3.4)
		6:
			warning_disc(p, 88.0, q, REFUGE, true)
			if after < 0:
				glow(p, 104, fade(ICE, 0.43))
				star(p, 22.0, Color.WHITE)
		7:
			var r = Rect2(s.origin + offset - ev.future, 2.0 * ev.future)
			draw_rect(r, fade(Color("df81ff"), 0.5 + 0.2 * sin(s.t * 9)), false, 3.0)
		_:
			pass

func field_foreground(s):
	var ev = s.frontier.active
	var active = ev and not s.np and not s.shift and not s.boss
	veil.visible = active and s.sector == 4
	if not active: return
	var t = s.t - ev.at
	var after = s.t - ev.hit
	var p = ev.pos + offset
	var q = clampf(t / (ev.hit - ev.at), 0.0, 1.0)
	match s.sector:
		0:
			if after < 0:
				for spot in ev.spots:
					var head = spot + offset + Vector2(92, -318) * (1.0 - q * q)
					var tail = head + Vector2(18, -58)
					line(head, tail, Color("ff63386c"), 8.0)
					glow(head, 44, Color("ff6037eb"))
					star(head, 13, CREAM)
		1:
			var pos = p + ev.dir * lerpf(-712.0, 781.0, clampf(t / 2.28, 0.0, 1.0)) - Vector2(0, 119)
			var dragon = {"art": Lib.enemies[1], "k": 0, "id": 1, "boss": false, "scale": 1.85,
				"face": 1 if ev.dir.x > 0 else -1, "walk": s.t * 14.0, "walking": true, "feet": 56.0}
			if visible_point(pos, 149) and after < 0.35:
				unit_sprite(dragon, pos)
				var impact = pos + Vector2(-21 * ev.dir.x, 122)
				line(pos + Vector2(28 * ev.dir.x, 1), impact, Color("ff722570"), 18)
				glow(impact, 49, Color("ff7433b3"))
		3:
			if after < 0.0: return
			var amount = sin(PI * after / s.frontier.SPAN[3])
			draw_rect(FULL, fade(Color("48d7ff"), 0.085 * amount))
			var axis = ev.dir.orthogonal()
			for i in 34:
				var start = MID + ev.dir * (fposmod(i * 733 + after * 647.0, 1570.0) - 785.0) + axis * (fposmod(179 * i, 1130) - 565)
				line(start - ev.dir * (34 + 17 * sin(i)), start, fade(REFUGE, 0.57 * amount), 2.1)
		4:
			var density = smoothstep(-1.2, 0.8, after) * smoothstep(0.0, 1.2, ev.until - s.t)
			var clear = 1.0 - smoothstep(92.0, 145.0, p.distance_to(MID))
			veil.material.set_shader_parameter("density", density * (1.0 - clear * 0.87))
			veil.material.set_shader_parameter("age", t)
			veil.material.set_shader_parameter("lantern", p)
		6:
			if after < 0:
				for j in [-1, 1]:
					var x = 576 + j * (90.0 + 478.0 * (1.0 - q))
					ramp(Rect2(x - 32, 0, 64, 648), CLEAR, fade(GOLD, 0.17 + 0.08 * q))
			else:
				draw_rect(FULL, fade(GOLD, 0.25 * (1.0 - after / 0.75)))
