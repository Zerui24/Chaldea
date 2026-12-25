extends "res://render/field_arms.gd"
const COLORS = {"forge": "ff7a39", "trace": "79ffff", "well": "53d8ff", "axis": "bbcbff", "wings": "ffe88f",
	"dial": "80ffff", "seal": "da87ff", "bounce": "5bffb2", "storm": "b6adff", "dart": "91afff", "ward": "ff92e5",
	"familiar": "e0b1ff", "oath": "fff684", "katana": "9ffff3", "twins": "67caff", "banner": "fe6594"}

func ink_path(s):
	var trace = s.gear_fx.ink
	if trace.size() < 2: return
	var r = (15 + 3 * s.potency.ink) * s.area()
	var points = PackedVector2Array()
	var border = PackedVector2Array()
	var life = s.ink_life()
	var stride = 2 if cheap else 1
	for j in range(0, trace.size(), stride):
		var point = trace[j].pos + offset
		points.append(point)
		border.append(point + Vector2.from_angle(trace[j].a) * r * 0.74)
		if j % 6 == 0:
			var q = clampf(1 - (s.t - trace[j].at) / life, 0, 1)
			draw_circle(point + Vector2.from_angle(trace[j].a) * r * 1.1, 1.6 + 1.8 * q, Color("110f38"))
	if points.size() < 2: return
	draw_polyline(points, Color("060b21"), r * 1.98, true)
	draw_polyline(points, Color("181937"), r * 1.62, true)
	draw_polyline(points, Color("08091f"), r * 1.14, true)
	draw_polyline(border, Color("58588991"), 1.6)
	if s.evolved("ink"):
		draw_polyline(border, Color("7fdaffbd"), 2.4)
		for j in range(0, points.size(), 8 if cheap else 4):
			var p = points[j] + Vector2.from_angle(s.t * 0.93 + j * 1.14) * r * 0.61
			star(p, 4.0 + 3.0 * cos(j * 4 + s.t * 5), GOLD if j % 8 else ICE)
	draw_circle(points[0], r * 0.97, Color("0c0c27"))
	draw_circle(points[-1], r * 0.97, Color("10112a"))

func fields(s):
	if s.gear.lily:
		var rad = s.lily_radius() * (0.28 + 0.72 * smoothstep(0.0, 0.23, s.t - s.lily_at))
		draw_circle(MID, rad, Color("296a5921"))
		ring(MID, rad, Color("b0ffddaa"), 1.4)
		ring(MID, rad - 5, Color("9beabf69"), 1.0)
		for j in 8:
			var pnt = MID + Vector2.from_angle(s.t * 0.47 + j * PI * 0.25) * rad
			diamond(pnt, 4.5, Color("edffcd"))
			if not cheap: glow(pnt, 17, Color("68ffac73"))
	for z in s.field.zones:
		var pos = z.pos + offset
		var r = z.get("draw_r", z.r)
		var q = clampf((s.t - z.at) / z.life, 0, 1)
		var alpha = minf(1, minf((1 - q) * 6, q * 12))
		if z.kind == "well":
			draw_circle(pos, r, fade(Color("1b82ef"), 0.23 * alpha))
			ring(pos, r, fade(ICE, alpha), 2.3)
			for i in 3: ring(pos, r * fposmod(q * 3 + i / 3.0, 1.0), fade(ICE, 0.66 * alpha), 1.6)
			for i in 10:
				var a = i * 1.87 + q
				var k = fposmod(q * 4 + i * 0.102, 1.0)
				star(pos + Vector2(r * 0.84 * cos(a), r * 0.75 * sin(a) - k * 29), 4.5 * sin(k * PI), fade(Color.WHITE, alpha))
		else:
			ring(pos, 0.81 * r, fade(Color("ff742c"), 0.26 * alpha), 0.38 * r)
			for i in 30:
				var a = TAU * i / 30 + q
				var point = pos + Vector2.from_angle(a) * r * (0.68 + 0.145 * (sin(i * 33 + q) + 1))
				var tip = point + Vector2(4, -7 - 12 * (1 + sin(27 * q + i)))
				draw_colored_polygon(PackedVector2Array([point - Vector2(6, 0), tip, point + Vector2(6, 0)]), fade(Color("ff4e11"), 0.75 * alpha))
				line(point, point.lerp(tip, 0.72), fade(GOLD, 0.91 * alpha), 3)
	ink_path(s)
	for f in s.effects:
		if f.kind == "tear": rift_art(s, f)
	active_fusion(s)
	for m in s.field.marks: portal(m.pos + offset, m.skin, s.t - m.at, 1)

func missile(s, b):
	if b.at > s.t: return
	var pos = b.pos + offset
	if not visible_point(pos, 120): return
	var u = Vector2.from_angle(b.a)
	var v = Vector2(- u.y, u.x)
	if s.evolved(b.kind):
		var hue = Color(HUES[b.kind])
		var length = 119 if b.kind == "gate" else 72
		ray(pos - u * length, pos + u * 8, 9.0, hue, 0.8)
		star(pos, 13 + 3 * cos(s.t * 9), CREAM)
		if not cheap:
			for j in 5:
				var p = pos - u * (j + 1) * 11 + v * 7 * sin(s.t * 12 + j * 0.7)
				diamond(p, 4.0 - j * 0.55, hue)
	if b.kind == "gate":
		vault_shot(pos, b, s.t - b.at)
		return
	var col = Color(COLORS[b.kind])
	if b.kind == "oath":
		draw_set_transform(pos, b.a - PI * 0.5)
		facet([-52, -24, -26, 0, 0, 8, 26, 0, 52, -24, 23, -9, 0, -5, -23, -9], Color("ffe7607a"))
		home_transform()
		for j in 3:
			var center = pos - u * (62 + j * 14)
			ring(center, 74 + j * 4, fade(ICE if j else GOLD, 0.73 - j * 0.17), 9 - j * 2, b.a - 1.03, b.a + 1.03)
			star(center + Vector2.from_angle(b.a - 1 + j) * 78, 10, CREAM)
		ring(pos - u * 59, 65, col, 4, b.a - 0.92, b.a + 0.92)
		ring(pos - u * 59, 62, CREAM, 2, b.a - 0.9, b.a + 0.9)
		return
	var r = 6 if b.kind == "dart" else 11
	draw_polygon(PackedVector2Array([pos - u * 56, pos - v * r, pos + v * r]), PackedColorArray([fade(col, 0), fade(col, 0.8), fade(col, 0.8)]))
	glow(pos, 24, fade(col, 0.8))
	if b.kind == "bounce":
		for j in 3:
			var a = s.t * 16 + j * TAU / 3
			draw_set_transform(pos, a)
			facet([-4, -3, -8, -12, -1, -19, 14, -17, 4, -14, 0, -9, 5, 2], Color("091f35"))
			facet([-4, -3, -6, -11, -1, -17, 11, -17, 0, -14, -2, -8, 2, 3], col)
			line(Vector2(-4, -10), Vector2(0, -16), Color("e5fff9"), 2)
		home_transform()
		star(pos, 8, GOLD)
	else:
		draw_set_transform(pos, s.t * 5, Vector2(1, 1.22))
		diamond(Vector2.ZERO, r + 2.6, Color("222061"))
		diamond(Vector2.ZERO, r, col)
		diamond(Vector2(-2, -2), r * 0.56, Color.WHITE)
		home_transform()

func familiar(cat, t):
	var pos = offset + cat.pos
	var k = 2
	draw_set_transform(pos + Vector2(0, 2 * cos(t * 12)), 0, Vector2(cat.face * k, k))
	var outline = Color("10122e")
	var tint = Color("423564")
	var glow_color = Color("f5b0ff")
	draw_polyline(PackedVector2Array([Vector2(-6, 1), Vector2(-10, -1), Vector2(-12, -6 + cos(t * 5) * 3)]), outline, 2)
	draw_rect(Rect2(-8, -4, 13, 9), outline)
	draw_rect(Rect2(-7, -3, 11, 5), tint)
	draw_rect(Rect2(-2, -8, 10, 9), outline)
	for i in [-1, 1]:
		var x = 2 + i * 4
		draw_rect(Rect2(x, -11, 3, 4), outline)
		draw_rect(Rect2(x + 1, -10, 1, 2), glow_color)
		draw_rect(Rect2(2 + i * 2, -5, 1.8, 2), Color("8effed"))
		draw_rect(Rect2(-1 + i * 5, 4, 3, 2 + sin(t * 17 + i) * 1.4), outline)
	draw_rect(Rect2(0, 0, 5, 1.2), Color("df4285"))
	star(Vector2(3, 1), 2, GOLD)
	home_transform()

var chain_strip

func draw_chain(b, zoom):
	if not chain_strip:
		var link = Lib.pic("fx/link.png").get_image()
		var mask = Image.create(14 * 38 + 6, 12, false, Image.FORMAT_RGBA8)
		if link.get_format() != Image.FORMAT_RGBA8: link.convert(Image.FORMAT_RGBA8)
		for i in range(37, -1, -1): mask.blend_rect(link, Rect2i(0, 0, 20, 12), Vector2i(i * 14, 0))
		chain_strip = ImageTexture.create_from_image(mask)
	var origin = offset + b.pos
	var end = origin + b.axis * b.head
	line(origin + b.axis * b.tail, end, Color("ffc53942"), 9)
	var count = clampi(ceili((b.head - 20 - b.tail) / 14.0), 0, 38)
	if count > 0:
		var w = count * 14 + 6
		draw_set_transform(end, b.a, Vector2(1, zoom))
		draw_texture_rect_region(chain_strip, Rect2(- w - 5, -6, w, 12), Rect2(0, 0, w, 12))
		home_transform()
	stamp("spear", end, b.a, Vector2(1, zoom))

func weapon_layer(s):
	var a = s.gear_fx
	var zoom = s.area()
	if a.brush:
		var q = a.brush.a
		var side = -1 if cos(q) < 0 else 1
		stamp("brush", offset + a.brush.pos, side * (0.28 * (absf(cos(q)) - 1) + 0.14 * sin(q * 2)), Vector2(side, 1))
	if a.flame:
		var f = a.flame
		stamp("forge", MID, f.angle, f.r / 280, fade(Color.WHITE, 1 - maxf(0, s.t - f.at - 0.78) / 0.24))
	for b in a.bullets:
		if b.has("pos"): stamp("bullet", offset + b.pos + b.axis * b.travel, b.a, Vector2(sqrt(b.r / 16), b.r / 16))
	for b in a.chains:
		if s.evolved("chain"):
			var tip = offset + b.pos + b.axis * b.head
			ray(offset + b.pos + b.axis * b.tail, tip, 9, Color("ffd27f"), 0.65)
			star(tip, 15, GOLD)
		draw_chain(b, zoom)
	for k in a.keys: stamp("key", offset + k.pos, k.a, 1.6 * zoom)
	var c = s.primary.paired
	if c and c.hit:
		for blade in c.blades:
			var col = Color("ff463b") if blade.sign < 0 else Color("81f6ff")
			var pos = offset + blade.pos
			var projected = c.main and s.hero.id == "emiya"
			var weight = clampf((pos.distance_to(MID) - 14.0) / 37.0, 0.0, 1.0) if projected else 1.0
			for j in range(1, blade.trail.size()):
				if projected and (blade.trail[j - 1] + offset).distance_to(MID) < 29.0: continue
				line(offset + blade.trail[j - 1], offset + blade.trail[j], fade(col, 0.45), 1 + j * 1.5)
				line(offset + blade.trail[j - 1], offset + blade.trail[j], col, j * 0.52)
			var dir = c.angle + c.time * blade.sign * TAU * 3.9
			if weight < 1.0: star(pos, 13 * (1.0 - weight), col)
			if weight > 0.01:
				ring(pos, 30 * weight, fade(col, weight), 2, dir - 0.9, dir + 1.2)
				stamp("black" if blade.sign < 0 else "white", pos - Vector2.from_angle(dir) * 15 * weight,
					dir, Vector2(0.518, 0.518 * blade.sign) * weight, fade(Color.WHITE, weight))
	for b in s.field.missiles: missile(s, b)
	for cat in s.field.pets: familiar(cat, s.t)
	if s.potency.wings:
		for side in [-1, 1]:
			var angle = side * s.t * 1.88 + (0 if side == 1 else PI)
			var pos = MID + Vector2(cos(angle) * 105, sin(angle) * 72 - 20)
			var col = Color("ffedab") if side == 1 else Color("c0caff")
			glow(pos, 25, fade(col, 0.54))
			for i in [-1, 1]:
				var up = Vector2(i * 23, -11 + sin(s.t * 9) * 9)
				for j in 3:
					line(pos + Vector2(0, j * 3), pos + up * (1 - j * 0.17) + Vector2(0, j * 4), col, 3.5)
			star(pos, 9, Color.WHITE)
	for f in s.effects: impact(s, f)

func impact(s, f):
	var q = clampf((s.t - f.at) / f.life, 0, 1)
	var alpha = 1 - q
	var pos = f.pos + offset
	var r = f.get("r", 32)
	var a = f.get("a", 0)
	var u = Vector2.from_angle(a)
	var v = Vector2(- u.y, u.x)
	if arm_art(f, pos, q): return
	if special_hit(s, f, pos, q) or talent_hits(f, pos, q): return
	var col = Color(COLORS.get(f.kind, "ffdf67"))
	var gold = fade(GOLD, alpha)
	var white = fade(Color("ffffeb"), alpha)
	if f.has("length"):
		var end = pos + u * f.length
		if s.evolved(f.kind):
			var pos2 = pos + u * minf(f.length * 0.67, 125)
			medallion(pos2, r * 1.25, q, col, alpha, 6)
			for j in [-1, 1]:
				ray(pos + v * j * r, end + v * j * r * 0.93, 6, GOLD, alpha)
				star(pos.lerp(end, q) + v * j * r, 16 * alpha, Color.WHITE)
		for signum in [-1, 1]:
			var side = signum * v * r
			draw_polygon(PackedVector2Array([pos, end, end + side, pos + side]), PackedColorArray([fade(col, 0.63 * alpha), fade(col, 0.63 * alpha), fade(col, 0), fade(col, 0)]))
			line(pos + side * 0.87, end + side * 0.87, fade(col, alpha), 1.5)
			for i in 4: star(pos + u * f.length * fposmod(q + i * 0.25, 1) + side * 0.55, 6, white)
		line(pos, end, white, 6 * alpha + 1)
		return
	match f.kind:
		"slash": sword_sweep(f, pos, q)
		"banner":
			if f.has("bursts"): banner_wave(f, pos, q)
			else: blast(pos, r, col, q)
		"stab":
			if f.get("main", false) and s.hero.id == "okita": katana_sweep(pos, u, r, f.w, q)
			else: stamp("stab", pos, a, Vector2(r / 390.0, f.w / 48.0), fade(Color.WHITE, minf(1, alpha * 1.6)))
		"cross":
			var length = r * (0.55 + 0.55 * sin(q * PI * 0.5))
			glow(pos, length, fade(Color("ee5e37"), alpha * 0.5))
			for signum in [-1, 1]:
				var axis = (u + v * 0.56 * signum) * length
				line(pos - axis, pos + axis, fade(Color("ff462b") if signum == 1 else ICE, alpha), 9 * alpha + 2)
				line(pos - axis, pos + axis, white, 2)
			star(pos, 27 * alpha, white)
		"garden", "petal_hit":
			var radius = r * (0.45 + 0.55 * q)
			ring(pos, radius, fade(Color("91ffd2"), alpha), 2.0)
			for i in 6:
				var dir = q + i * TAU / 6.0
				diamond(pos + Vector2.from_angle(dir) * radius, 5 * alpha, fade(CREAM, alpha))
		"wing":
			line(pos, f.target + offset, fade(Color("cdcaff") if r < 0 else Color("ffef96"), alpha), 2)
			star(pos.lerp(f.target + offset, q), 10, white)
		"release": portal(pos, f.skin, s.t - f.at, alpha, true)
		"jar":
			for j in 8:
				var delta = Vector2.from_angle(j * TAU / 8) * q * 29 - Vector2(0, sin(q * PI) * 19)
				draw_rect(Rect2(pos + delta, Vector2(5, 5)), gold if j % 2 else fade(WINE, alpha))
		"seal":
			draw_circle(pos, r, fade(Color("d444ff"), alpha * 0.12))
			ring(pos, r, fade(col, alpha), 3)
			ring(pos, r * 0.97, white, 2)
			for i in 7:
				var theta = i * TAU / 7 + q * 0.21
				var point = pos + Vector2.from_angle(theta) * r
				line(point, pos + Vector2.from_angle(theta + 3 * TAU / 7) * r, fade(col, alpha), 2)
				star(point, 18, gold)
		"discharge":
			if s.evolved("gun"):
				for lane in f.lines:
					var root = pos + lane.pos
					var end = root + lane.axis * r
					ray(root, end, 9, Color("ff4433"), alpha)
					star(root, 20 * alpha, GOLD)
					star(root.lerp(end, q), 15 * alpha, CREAM)
		_:
			if f.kind == "storm":
				var from = pos
				for i in 12:
					var to = pos + Vector2(sin(11 * i + floorf(q * 7)) * 17, - i * 35 - 34)
					line(from, to, fade(col, alpha * 0.71), 11)
					line(from, to, white, 4)
					from = to
			blast(pos, r, col, q)

func blast(pos, r, col, q):
	var alpha = 1 - q
	glow(pos, r * 1.32, fade(col, alpha * 0.7))
	ring(pos, r * (0.35 + 0.65 * sqrt(q)), fade(col, alpha), 1.2 + 4 * alpha)
	star(pos, r * 0.32 * alpha, fade(Color.WHITE, alpha))
	if not cheap:
		for i in 9:
			var axis = Vector2.from_angle(i * TAU / 9)
			var point = pos + axis * r * (0.31 + q * 0.73)
			line(point, point + axis * r * 0.27 * alpha, fade(col, alpha), 2)

func numbers(s):
	for point in s.sparks:
		var q = (s.t - point.at) / 0.15
		star(point.pos + offset, 13 * (1 - q), point.color)
		star(point.pos + offset, 6 * (1 - q), Color.WHITE)
	for b in s.texts:
		var q = (s.t - b.at) / b.life
		var pos = offset + b.pos - Vector2(0, q * 32)
		if not visible_point(pos, 64): continue
		var emphasis = b.label.ends_with("!")
		if emphasis: pos.x += 9.0 * q
		center(b.label, pos.x, pos.y, roundi(19 + 6 * (1.0 - minf(1.0, 5 * q))) if emphasis else 14, fade(b.color, minf(1, 3 - 3 * q)), BODY, 143, 3)
