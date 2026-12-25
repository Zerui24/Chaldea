extends "res://render/encounter_art.gd"

const ATLAS = preload("res://render/landmarks.png")

const STATIONS = [
	[[1, -465, -153, 1.21], [2, 420, 173, 0.87], [3, 258, -155, 0.91], [16, -243, 65, 0.81], [0, 497, -113, 0.78], [3, -341, 167, 0.75],
		[0, -729, -126, 1.42], [2, -685, -98, 1.0], [1, 715, 260, 1.24], [3, 652, 312, 0.9], [0, 132, 431, 1.15],
		[2, 156, 463, 0.9], [1, -182, -503, 1.1], [0, 799, -441, 1.15], [0, -875, 378, 1.4], [3, -906, 417, 1.1]],
	[[4, -498, 139, 1.14], [6, -443, 145, 0.89], [6, 297, -141, 0.82], [27, 404, 202, 1.0],
		[5, 769, -294, 1.35], [4, 831, -326, 1.36], [4, -365, -461, 1.5], [6, -411, -453, 1.2],
		[4, 296, 505, 1.4], [5, 355, 506, 1.1], [6, 407, 484, 1.15], [5, -849, 380, 1.36], [6, -723, 351, 1.17],
		[4, 997, 219, 1.17], [27, 621, 411, 1.1], [6, 816, 338, 1.05], [6, -736, -242, 1.1], [27, -633, -296, 0.93]],
	[[8, -422, 183, 0.92], [7, 475, -106, 1.11], [26, 406, -85, 0.64], [7, -706, -326, 1.34], [8, -764, -295, 1.08],
		[7, 767, 376, 1.34], [8, 707, 390, 1.04], [8, 836, -302, 1.19], [7, -524, 492, 1.37],
		[7, -907, 166, 1.22], [8, 246, -431, 0.94], [8, 77, 413, 0.77], [7, 365, 495, 1.21]],
	[[10, 340, 123, 0.98], [9, -472, 178, 0.92], [29, -246, -86, 0.57], [29, 78, -212, 0.44],
		[35, 238, 188, 0.85], [35, -379, -97, 0.92], [35, -361, 234, 0.65], [35, 527, -269, 0.98], [35, -828, 99, 0.7],
		[11, -657, -63, 1.65], [11, 749, -186, 1.9], [9, 682, -157, 1.19], [11, -214, -331, 1.38],
		[13, -655, -355, 1.0], [13, -232, -452, 1.2], [11, -799, 339, 1.91], [10, -737, 352, 1.3],
		[9, 551, 156, 1.07], [29, 275, 288, 0.68], [29, 711, 347, 0.58], [13, 335, 419, 1.04],
		[13, 884, 80, 1.2], [11, 101, 505, 1.7], [9, 14, 525, 1.12], [11, -584, 505, 1.39],
		[10, 236, -461, 1.27], [9, -807, -353, 0.94], [13, 815, -452, 1.4], [13, -881, 112, 1.2]],
	[[14, -449, 160, 1.31], [15, -369, 186, 0.8], [16, 312, -144, 1.04], [15, 468, 119, 0.75],
		[14, 695, -242, 1.36], [14, 738, 418, 1.57], [14, -742, -317, 1.31], [14, -137, -406, 1.46],
		[14, 229, 461, 1.29], [14, -770, 373, 1.26], [15, 205, 411, 0.75], [16, -692, -294, 1.16], [16, 799, 129, 0.92]],
	[[17, 471, -90, 1.19], [28, 391, -118, 0.91], [18, -298, 177, 0.92], [28, -411, -132, 0.82],
		[19, -679, 341, 1.45], [17, -759, 311, 1.5], [17, 521, 475, 1.25], [19, 194, -364, 1.28],
		[17, -489, -365, 1.4], [18, 704, 266, 0.92], [17, 771, 213, 1.43], [28, 288, 333, 1.1],
		[17, -141, 437, 1.34], [19, -867, -98, 1.15], [28, -271, -375, 0.93], [28, 798, -183, 1.21]],
	[[20, -410, -112, 0.88], [21, 486, 165, 1.04], [20, 425, 176, 0.69], [21, -833, 389, 1.38],
		[21, -827, -256, 1.33], [21, 829, -256, 1.33], [21, 819, 395, 1.42], [20, 756, 404, 1.17],
		[20, -245, 476, 1.07], [20, 253, -351, 0.99], [21, -397, -409, 1.27], [21, 420, -409, 1.27]],
	[[22, 496, -30, 1.14], [23, -466, -106, 1.01], [32, 346, 137, 0.94], [26, -337, 156, 1.06], [26, 196, 215, 0.68], [23, -718, -319, 1.34],
		[23, 718, -319, 1.34], [23, 714, 398, 1.39], [23, -714, 398, 1.39], [22, -637, 415, 1.42],
		[22, 767, 411, 1.24], [26, 582, 335, 1.12], [23, 235, 522, 1.07], [23, -235, 522, 1.07],
		[22, -430, -402, 1.11], [26, -507, -370, 1.18], [26, 682, -301, 1.2]],
	[[24, -349, -139, 0.76], [25, 485, 181, 0.96], [24, 444, 185, 0.56], [25, -744, -373, 1.39],
		[25, 719, -306, 1.35], [24, 742, -283, 0.94], [24, -671, 389, 1.1], [25, -716, 395, 1.38],
		[25, 764, 399, 1.4], [24, 284, -435, 1.15], [25, -125, 525, 1.36], [24, -62, 523, 0.96]]
]

func stamp_scenery(id, pos, k, tint):
	var src = Rect2((id % 6) * 96, floori(id / 6.0) * 96, 96, 96)
	var rect = Rect2((pos - Vector2(48.0, 78.0) * k).round(), Vector2.ONE * roundf(k * 96.0))
	draw_texture_rect_region(ATLAS, rect, src, tint, false, true)

func wharf(x, y, count, k, origin):
	for j in count:
		var p = origin + Vector2(x, y + 87.0 * k * j)
		if not FULL.grow(144).has_point(p): continue
		ellipse(p - Vector2(0, 25 * k), 51 * k, 56 * k, Color("07232c58"))
		stamp_scenery(12, p, k, Color("d1c8d2"))

func setting(s, origin, cheap):
	if s.variant >= 0: return
	var k = s.sector
	var t = s.t
	if k == 3:
		wharf(-465, -490, 4, 1.06, origin)
		wharf(491, 254, 5, 1.11, origin)
	if k == 7: lapis_road(origin)
	if k == 5: frontier_trail(origin, t, cheap)
	if not cheap: ambient(s, origin)
	for item in STATIONS[k]:
		var id = item[0]
		var p = origin + Vector2(item[1], item[2])
		if not FULL.grow(183.0).has_point(p): continue
		var zoom = item[3]
		var f = sin(t * 2.1 + item[1] * 0.013)
		var distance = (p - MID).length()
		var alpha = 0.55 + 0.42 * smoothstep(30.0, 135.0, distance)
		var tint = [Color("bf94a7"), Color("d3d3c2"), Color("dfbab2"), Color("ebe6e0"), Color("b6b5d6"), Color("e9c5af"), Color("f3ebdf"), Color("e7c6c1"), Color("d2d1ff")][k]
		if id in [14, 23, 0]:
			glow(p, 118 * zoom, fade(Color("ffc967"), 0.195 * alpha))
		stamp_scenery(id, p, zoom, fade(tint, alpha))
		if id in [0, 14, 23]:
			var lit = p - Vector2(0.0, {0: 29.0, 14: 57.0, 23: 44.0} [id] * zoom)
			var power = 0.81 + 0.094 * sin(t * 8.22 + item[1]) + f * 0.095
			glow(lit, (id * 1.7 + 52.0) * zoom, fade(Color("ff9139"), alpha * 0.73 * power))
			glow(lit, 27 * zoom, fade(Color("fff396"), alpha * 0.76 * power))
			if id != 14:
				for j in 9:
					var u = fposmod(j * 0.174 + t * (0.64 + j * 0.061), 1.0)
					var at = lit + Vector2(sin(t * 5.0 + j * 5.2) * 10.0 - u * 6, - u * (25 + j % 3 * 9)) * zoom
					draw_rect(Rect2(at.floor(), Vector2(2, 5)), fade(GOLD, alpha * (1.0 - u)))
			else:
				for j in 13:
					var m = p + Vector2(4.0 * sin(t * 3.0 + j), 3.0 + j * 4.0)
					rule(m.x - 6.0, m.y, 10.0 + 5.0 * sin(t * 4.0 + j), fade(Color("ffb862"), 0.45 * (1.0 - j / 13.0) * alpha))
		elif id == 25:
			glow(p - Vector2(0, 38 * zoom), 69 * zoom, fade(Color("9754ef"), alpha * (0.29 + 0.16 * f)))
			star(p - Vector2(2, 68) * zoom, 10 + 5 * f, fade(ICE, alpha))
		elif id == 24:
			var angle = t * 0.51 + item[2]
			star(p + Vector2(cos(angle) * 31, -17.0 + sin(angle) * 21.0) * zoom, 11.0, fade(GOLD, 0.63 * alpha))

func lapis_road(origin):
	var src = Rect2(0, 480, 96, 96)
	var center = Rect2(96, 480, 96, 96)
	for side in [-1, 1]:
		for j in range(-5, 5):
			if (j == 3 and side == 1) or (j == -4 and side == -1): continue
			var base = origin + Vector2(j * 177, side * 174.0 - 51.0)
			if not FULL.grow(193).has_point(base): continue
			var alpha = 0.43 + 0.12 * sin(j * 4.0 + side * 1.6)
			draw_texture_rect_region(ATLAS, Rect2(base, Vector2(177, 128)), src, fade(Color("ffc6aa"), alpha), false, true)
	for j in [-1, 0, 1]:
		var pt = origin + Vector2(j * 709, 0)
		if not FULL.grow(164).has_point(pt): continue
		var span = Vector2(288.0, 234.0) if j == 0 else Vector2(191.0, 156.0)
		draw_texture_rect_region(ATLAS, Rect2(pt - span * 0.5, span), center, Color("ffcfb48d"), false, true)

func frontier_trail(origin, t, cheap):
	var src = Rect2(288, 480, 96, 96)
	for side in [-1, 1]:
		var prior = Vector2.ZERO
		for i in range(-6, 7):
			var x = 152 * i
			var target = origin + Vector2(x, side * (296.0 + 85 * sin(i * 0.39 + side * 2.4)) - x * 0.14)
			if i > -6 and FULL.grow(226).has_point(target):
				var u = target - prior
				var color = fade(Color("efae89"), 0.39 + 0.14 * sin(i * 6.94 + side * 4.0))
				draw_set_transform(prior.round(), u.angle(), Vector2.ONE)
				draw_texture_rect_region(ATLAS, Rect2(0, -61, u.length() + 1, 122), src, color, false, true)
				home_transform()
			prior = target
	if cheap: return
	var path = fposmod(131.0 * t + 161.0, 1920.0) - 960.0
	for i in 2:
		var p = origin + Vector2(path if not i else - path, (241.0 if i else -93.0) + 19.0 * sin(path * 0.005))
		if not FULL.grow(61).has_point(p): continue
		var hop = absf(sin(t * 5.7 + i)) * 13.0
		ellipse(p, 18.0, 5.0, Color("3513265b"))
		draw_set_transform((p - Vector2(0, 15 + hop)).round(), (1.0 if not i else -1.0) * path / 24.0, Vector2.ONE)
		draw_texture_rect_region(ATLAS, Rect2(-45, -45, 90, 90), Rect2(384, 480, 96, 96), Color("ffd6b1d1"), false, true)
		home_transform()

func ambient(s, origin):
	var k = s.sector
	var t = s.t
	var camera = Vector2(576.0, 324.0) - origin
	var lx = floori((camera.x - 630.0) / 151.0)
	var ly = floori((camera.y - 376.0) / 127.0)
	for row in range(ly, ly + 7):
		for col in range(lx, lx + 10):
			var key = absi(hash(Vector3i(row, col, k)))
			var grid = Vector2(col * 151 + (key % 131), row * 127 + ((key >> 8) % 116))
			var p = (grid + origin).round()
			if not FULL.grow(54).has_point(p): continue
			if k != 3 and (absf(grid.x) > 1060.0 or absf(grid.y) > 662.0): continue
			var phase = float((key >> 3) % 41)
			var pulse = sin(t * 0.85 + phase)
			var u = Vector2.from_angle(phase)
			var v = u.orthogonal()
			match k:
				0:
					if key % 4 == 1:
						var last = p
						for i in 7:
							var next = last + Vector2(11 + sin(i + phase) * 6.0, -6.0 + 7.0 * cos(i * 2.0 + phase))
							line(last, next, Color("0b0919bd"), 3.2)
							line(last + Vector2.DOWN, next + Vector2.DOWN, Color("af67582b"), 1.0)
							if i == 2 or i == 4: line(next, next - u * 17.0, Color("070516ba"), 1.7)
							last = next
					elif key % 3 == 1:
						for j in 7:
							var pt = p + Vector2(sin(j * 52.0 + phase) * 20, cos(j * 6.53 + phase) * 16)
							rule(pt.x, pt.y, 2 + j % 5, Color("493345aa"), 2.2)
							rule(pt.x, pt.y, 2 + j % 3, Color("c1907552"), 1.0)
				1:
					if key % 3: continue
					for j in 4:
						var spot = p + Vector2(17 * sin(phase + j * 51), 7 * cos(phase + j))
						var stem = spot + Vector2(sin(t * 2.0 + j) * 2.0, -4.0 - j % 4)
						line(spot, stem, Color("314622c4"), 2.0)
						diamond(stem, 2.5, Color("e1af4ab9") if j % 3 else Color("fff2caa8"))
				2, 6:
					for j in 4:
						var spot = p + Vector2(26 * sin(j * 8.0 + phase), 13 * cos(j * 16.0 + phase))
						var tint = Color("ffc06e92") if k == 2 else Color("fff3c478")
						var dir = (u + v * sin(j * 3.0)).normalized()
						line(spot + Vector2.DOWN, spot + dir * (j + 3), Color("30182168"), 2.0)
						line(spot, spot + dir * (j + 3), tint, 1.6)
					if k == 6 and key % 3 == 0: star(p + u * 17.0, 5.0 + 3.0 * pulse, Color("ffe9b380"))
				3:
					if absf(grid.x) > 1115.0 or absf(grid.y) > 684.0:
						var speed = sin(t * 0.4 + phase)
						var at = p + Vector2(34.0 * speed, 9.0 * cos(t * 1.1 + phase))
						var strength = pow(0.5 + 0.5 * sin(phase + 2.0 * t), 4.0) * 0.7
						rule(at.x, at.y, 13.0 + 5.0 * pulse, fade(ICE, strength))
						star(at, 6.0 + 7.0 * strength, fade(CREAM, strength))
						if key % 4 == 0:
							var dir = signf(cos(t * 0.4 + phase))
							for i in 3:
								var fin = at + Vector2(dir * (9.0 * i - 3.0), i * 15.0 + 2.0 * sin(t * 3.0 + i))
								ellipse(fin, 6.0, 2.0, Color("0228486a"))
								draw_colored_polygon(PackedVector2Array([fin + Vector2(- dir * 4.0, 0.0), fin + Vector2(- dir * 10.0, -3.0), fin + Vector2(- dir * 10.0, 3.0)]), Color("02284869"))
				4:
					var q = fposmod(t * 0.61 + phase * 0.43, 1.0)
					if q < 0.56:
						draw_set_transform(p, 0.0, Vector2(1.0, 0.4))
						ring(Vector2.ZERO, 4.0 + 31.0 * q, fade(ICE, 0.44 * (0.56 - q)))
						if q > 0.15: ring(Vector2.ZERO, 2.0 + 19.0 * q, fade(CREAM, 0.29 * (0.56 - q)))
						home_transform()
				5:
					if key % 3: continue
					for i in 5:
						var at = p + Vector2(sin(phase * 3.0 + i * 13) * 36.0, cos(phase + i) * 11.0)
						var length = 8.0 + 7 * sin(i + phase)
						rule(at.x, at.y, length, Color("53152977"), 2)
						rule(at.x, at.y - 1, length * 0.72, Color("ffc47270"))
				7:
					if key % 4 == 0:
						var prev = p
						for j in 6:
							var to = prev + Vector2(8.0 + 4.0 * sin(j + phase), 9.0 * cos(j * 2.0 + phase))
							line(prev, to, Color("2109256b"), 3.0 + j % 2)
							line(prev, to, fade(Color("f187ad"), 0.17 + 0.13 * pulse), 1.0)
							prev = to
				8:
					var pt = p + u * 8.0 * pulse
					var shine = 0.29 + 0.21 * pulse
					line(pt, pt + v * 31.0, fade(GOLD, shine * 0.27))
					diamond(pt + v * 31.0, 1.8, fade(GOLD, shine))
					star(pt, 5.0 + pulse * 3.0, fade(ICE, shine))
