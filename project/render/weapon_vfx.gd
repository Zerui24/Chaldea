extends "res://render/arena.gd"

var radial_cache = {}

func radial_sector(pos, r, a, h, ink, alpha):
	if r < 1.0 or alpha < 0.005: return
	if not radial_cache.has(ink):
		var tex = GradientTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var g = Gradient.new()
		if ink == "sword":
			g.offsets = PackedFloat32Array([0.0, 0.56, 0.9, 1.0])
			g.colors = PackedColorArray([Color("ffcb6800"), Color("ffcb6817"), Color("ffcb6842"), Color("ffcb6880")])
		else:
			g.offsets = PackedFloat32Array([0.0, 0.78, 1.0])
			g.colors = PackedColorArray([Color("30133100"), Color("7b0d3652"), Color("ff275797")])
		tex.gradient = g
		radial_cache[ink] = tex
	var path = PackedVector2Array([pos])
	var uv = PackedVector2Array([Vector2(0.5, 0.5)])
	var count = 16 if cheap else 32
	for i in count + 1:
		var axis = Vector2.from_angle(a - h + 2.0 * h * i / count)
		path.append(pos + axis * r)
		uv.append(Vector2(0.5, 0.5) + axis * 0.5)
	draw_polygon(path, PackedColorArray([fade(Color.WHITE, alpha)]), uv, radial_cache[ink])

func crescent(h, r, width, col, start, end):
	var count = 16 if cheap else 32
	var edge = PackedVector2Array()
	edge.resize(count * 2)
	for i in count + 1:
		var f = float(i) / count
		var axis = Vector2.from_angle(h * (2.0 * lerpf(start, end, f) - 1.0))
		edge[i] = axis * r
		if i > 0 and i < count: edge[2 * count - i] = axis * (r - width * pow(sin(PI * f), 0.68) * (0.54 + f))
	draw_colored_polygon(edge, col)

func sword_sweep(f, pos, q):
	var k = 1.0 - q
	var power = minf(1.0, 1.45 * k)
	var tint = Color("ffcb68")
	var h = f.half
	var r = f.r
	var sweep = -1 if cos(f.a) < 0.0 else 1
	radial_sector(pos, r, f.a, h, "sword", power)
	draw_set_transform(pos, f.a, Vector2(1, sweep))
	crescent(h, r, 21 * k + 3, fade(tint, power * 0.62), 0.0, 1.0)
	crescent(h, r - 1.0, 5 * k + 1, fade(Color("fffde7"), power), q * 0.37, 1.0)
	crescent(h, r - 12.0 - 8.0 * k, 2.0, fade(tint, power), 0.05, 0.72)
	ring(Vector2.ZERO, r - 1.0, fade(tint, power), 1.5, - h, h)
	star(Vector2.from_angle(h * minf(0.99, q * 2.3)) * (r - 4.0), 10 * k, fade(Color("fffbe3"), power))
	home_transform()
	power = minf(1.0, 1.6 * k)
	var step = maxi(1, ceili(f.contacts.size() / 16.0)) if cheap else 1
	for i in range(0, f.contacts.size(), step):
		var dest = f.contacts[i] + offset
		if not visible_point(dest, 49.0): continue
		star(dest, 16 * k, fade(tint, power))
		star(dest, 10 * k, fade(Color.WHITE, power))
		for j in 5:
			var axis = Vector2.from_angle(f.a + (j - 2) * 0.72 + (j % 2) * 0.25)
			var point = dest + axis * (6 + q * (32 if j % 2 else 21))
			line(point, point + axis * 7 * k, fade(tint if j % 2 else Color("fff3cc"), power), 2)

func banner_wave(f, pos, q):
	var k = 1.0 - q
	var alpha = k * (0.96 if f.main else 0.74)
	var h = f.half
	var r = f.r
	var outer = r * (1.0 - 0.52 * pow(k, 4.0))
	radial_sector(pos, outer, f.a, h, "banner", alpha)
	draw_set_transform(pos, f.a)
	ring(Vector2.ZERO, outer - 4, fade(Color("3f0d39"), alpha), 6, - h, h)
	ring(Vector2.ZERO, outer - 3, fade(Color("ff6a8e"), alpha), 1.6, - h, h)
	for side in [-1, 1]:
		ring(Vector2.ZERO, outer - 10.0, fade(Color("fff1bd"), alpha), 1.0, side * h * 0.6 - 0.14, side * h * 0.6 + 0.14)
	var origin = 88.0 if f.main else 18.0
	var shift = -15.0 * k * cos(f.a) if f.main else 0.0
	facet([origin, shift, r * 0.62, -12, r, 0, r * 0.62, 12], fade(Color("340d2b"), alpha))
	facet([origin, shift, r * 0.8, -7, r, 0, r * 0.8, 7], fade(Color("cf1957"), alpha))
	line(Vector2(origin, shift), Vector2(r, 0), fade(Color("fff1c9"), alpha), 3 * k + 0.5)
	for i in 11:
		var axis = Vector2.from_angle((i - 5) * h * 0.2)
		var d = outer * (0.72 + 0.15 * cos(i * 13) + q * 0.23)
		star(axis * d, (3 + i % 3 * 2) * k, fade(Color("ff7491") if i % 2 else Color("fff4c8"), alpha))
	home_transform()
	for point in f.bursts:
		var p = point + offset
		var radius = 12.0 + 17.0 * q
		star(p, radius, fade(Color("701338"), k))
		star(p, radius * 0.7, fade(Color("ff4b64"), k))
		star(p, radius * 0.36, fade(Color("ffeeca"), k))
		ring(p, radius, fade(Color("ff7894"), k), 1.5)

func portal(pos, skin, age, alpha, released = false):
	if not visible_point(pos, 90.0): return
	var k = maxf(0.01, alpha) if released else clampf(0.14 + age * 6.5, 0.1, 1.0)
	var pulse = age * 3.0 + skin
	var tint = Color("fff7b7")
	var angle = 0.16 * sin(pulse * 0.48)
	pos = pos.round()
	glow(pos + Vector2.DOWN, 57.0 * k, Color("ffbc48bb"))
	stamp("pool", pos, angle, Vector2(0.7 * k, k))
	draw_set_transform(pos, angle, Vector2(0.7 * k, k))
	for j in 3:
		var a = pulse * 0.82 + j * TAU / 3
		ring(Vector2.ZERO, 38, tint, 2.0, a, a + 1.4)
		ring(Vector2.ZERO, 24, Color("fffbe1"), 1.8, - a, - a + 1.1)
		star(Vector2.from_angle(a) * 35.0, 4.0 + 1.3 * j, Color("fff9bc"))
	if released: star(Vector2.ZERO, 39, tint)
	home_transform()
	if not released:
		var id = "gate%d" % int(skin)
		if not stamp_cache.has(id): stamp_cache[id] = Lib.pic("fx/" + id + ".png")
		draw_set_transform(pos, - 0.91 + skin * 0.075, Vector2.ONE * (k * 0.81))
		draw_texture_rect_region(stamp_cache[id], Rect2(-6, -16, 48, 32), Rect2(36, 0, 48, 32))
		star(Vector2.ZERO, 6.0 + 2.0 * sin(pulse), tint)
		home_transform()
	for j in (3 if cheap else 6):
		var q = fposmod(age * 0.83 + j * 0.171, 1.0)
		draw_rect(Rect2(pos + Vector2(sin(j * 14.0 + skin) * 26.0, - q * 82.0 + 28.0), Vector2(2, 3)), fade(Color("ffbc36") if j % 2 else tint, sin(q * PI) * k))

func vault_shot(pos, b, age):
	var reach = clampf(age * 810.0, 0.0, 128.0)
	var u = Vector2.from_angle(b.a)
	var v = Vector2(- u.y, u.x)
	if reach > 0.1:
		draw_polygon(PackedVector2Array([pos - u * reach, pos + u * 6.0 - v * 7.0, pos + u * 11.0 + v * 7.0]), PackedColorArray([Color("ff901300"), Color("ffb72fd0"), Color("fffdeb")]))
		for side in [-1, 1]: line(pos - u * reach * 0.78, pos - u * 18.0 + v * 4.0 * side, Color("fff08e"), 1.35)
	star(pos + u * 8, 17, Color("fff192"))
	stamp("gate%d" % b.skin, pos, b.a, 1.2 if b.echo else 1.0)
