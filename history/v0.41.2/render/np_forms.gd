extends "res://render/effects.gd"

func gear_wheel(pos, r, a, n, alpha):
	var dark = fade(Color("250e20"), alpha * 0.8)
	ring(pos, 0.84 * r, dark, 0.19 * r)
	ring(pos, 0.93 * r, fade(Color("ffab6d"), alpha * 0.78), 1.4)
	ring(pos, 0.22 * r, dark, 0.13 * r)
	for i in n:
		var u = Vector2.from_angle(a + (i + 1) * TAU / n)
		var v = Vector2(- u.y, u.x) * r
		draw_colored_polygon(PackedVector2Array([pos + u * 0.91 * r - v * 0.084, pos + u * r - v * 0.056, pos + u * r + v * 0.056, pos + u * 0.91 * r + v * 0.084]), dark)
		if i % 4 == 3: line(pos + u * 0.18 * r, pos + u * 0.78 * r, dark, 0.075 * r)

func projected_sword(pos, a, k, alpha, lit):
	var metal = fade(Color("fffbcf") if lit else Color("1c1324"), alpha)
	var edge = fade(Color("ffad42") if lit else Color("ae5843"), alpha)
	draw_set_transform(pos, a, Vector2.ONE * k)
	facet([0, 0, -5, -15, -5, -70, 5, -70, 5, -15], metal)
	facet([0, 0, -5, -15, -5, -70, 0, -70], edge)
	line(Vector2(0, -68), Vector2(0, -92), metal, 5)
	facet([-16, -65, -12, -72, 0, -74, 12, -72, 16, -65, 0, -69], edge)
	line(Vector2(-9, -71), Vector2(9, -71), metal, 2.5)
	if lit:
		line(Vector2(3, -70), Vector2(3, -142), fade(Color("ffdc85"), alpha * 0.51), 3)
		star(Vector2(0, -72), 8, fade(Color("fffddd"), alpha))
	home_transform()

func iron_stake(pos, h, a, w, alpha):
	if h < 1.0: return
	draw_set_transform(pos, a)
	facet([- w, 5, - w * 0.6, - h * 0.68, - w, - h * 0.72, 0, - h - 12, w, - h * 0.72, w * 0.6, - h * 0.68, w, 5], fade(Color("170b21"), alpha))
	facet([- w * 0.72, 0, - w * 0.4, - h * 0.85, 0, - h, 0, 2], fade(Color("591933"), alpha))
	facet([0, 1, 0, - h, w * 0.55, - h * 0.66, w * 0.76, 0], fade(Color("9d1640"), alpha))
	line(Vector2(- w * 0.7, -1), Vector2(- w * 0.2, - h * 0.91), fade(Color("ff4462"), alpha), 2)
	facet([0, - h * 0.74, w * 0.25, - h * 0.57, 0, - h * 0.38, - w * 0.25, - h * 0.57], fade(Color("ff8e77"), alpha))
	star(Vector2(0, - h), 6, fade(Color("ffdc91"), alpha))
	home_transform()

func pyre(pos, h, lean, alpha):
	if h < 0.8: return
	draw_set_transform(pos)
	facet([-19, 0, -22, - h * 0.28, lean * 0.77, - h * 0.48, -6, - h * 0.66, lean, - h, 19, - h * 0.45, 12, - h * 0.18, 24, 0], fade(Color("fe2e28"), 0.71 * alpha))
	facet([-12, 0, -18, - h * 0.22, 4, - h * 0.47, lean - 4, - h * 0.76, 14, - h * 0.4, 9, - h * 0.16, 16, 0], fade(Color("ffa229"), 0.81 * alpha))
	facet([-8, 0, 7, - h * 0.37, 3, - h * 0.11, 12, 0], fade(Color("fff5a3"), 0.82 * alpha))
	home_transform()
