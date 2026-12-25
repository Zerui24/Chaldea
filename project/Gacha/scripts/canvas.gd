extends Node2D

const BODY = preload("res://body.otf")
const SERIF = preload("res://display.otf")
const SKY = preload("res://Gacha/chamber.png")
const ALL = Rect2(0, 0, 1152, 648)
const CENTER = Vector2(576, 324)
const LIGHT = Color("fff4de")
const GOLD = Color("fcd793")
const ICE = Color("94e9ff")
const SOFT = Color("b9cbe6")
const MUTED = Color("7586a5")
const LINE = Color("ecc98172")
const NAVY = Color("091632")
const INK = Color("06122a")
const DEEP = Color("060f25ef")
var now = 0.0
var mouse = Vector2(-800, -800)
var hitboxes = {}
var held = ""
var focus = ""
var focus_by_key = false
var aura
var flat = {}
var notice = ""
var notice_end = 0.0
var hits_active = true
var tilt = Vector2.ZERO

func fade(c, t): return Color(c, clampf(t, 0.0, 1.0) * c.a)

func mix_alpha(c, a): return Color(c, clampf(a, 0.0, 1.0))

func make_radial():
	aura = GradientTexture2D.new()
	aura.fill = GradientTexture2D.FILL_RADIAL
	aura.height = 192
	aura.width = 192
	aura.fill_from = Vector2(0.5, 0.5)
	aura.fill_to = Vector2(1.0, 0.5)
	var g = Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.13, 0.29, 0.62, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0)])
	aura.gradient = g

func fog(p, w, h, col):
	if w < 1.0 or h < 1.0 or col.a < 0.002: return
	if not aura: make_radial()
	draw_texture_rect(aura, Rect2(p - Vector2(w, h), Vector2(w * 2, h * 2)), false, col)

func gradient(box, a, b, vertical = false):
	var p = box.position
	var e = box.end
	draw_polygon(PackedVector2Array([p, Vector2(e.x, p.y), e, Vector2(p.x, e.y)]), PackedColorArray([a, a if vertical else b, b, b if vertical else a]))

func txt(value, x, y, pt, col = LIGHT, align = 0, font = BODY, room = 0.0, shade = false):
	var text = str(value)
	var w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	var k = minf(1.0, room / maxf(1.0, w)) if room > 0.0 else 1.0
	var offset = round((font.get_ascent(pt) - font.get_descent(pt)) * 0.5)
	var p = Vector2(round(- w * 0.5 * align), offset)
	draw_set_transform(Vector2(round(x), round(y)), 0.0, Vector2.ONE * k)
	if shade: draw_string_outline(font, p + Vector2(0, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, 4, Color(0.0, 0.025, 0.07, 0.77 * col.a))
	draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, col)
	draw_set_transform(Vector2.ZERO)

func mid(value, x, y, pt, col = LIGHT, font = BODY, room = 0.0, shade = false):
	txt(value, x, y, pt, col, 1, font, room, shade)

func gem(p, r, c, aspect = 1.0):
	if r < 0.35: return
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, - r * aspect), p + Vector2(r, 0), p + Vector2(0, r * aspect), p + Vector2(- r, 0)]), c)

func spark(p, r, c):
	if r < 0.6: return
	gem(p, r * 0.2, c, 5.0)
	gem(p, r * 0.82, c, 0.17)

func rule(x, y, w, c = LINE):
	draw_line(Vector2(x, y), Vector2(x + w, y), c, 1.0, true)

func ornament(x, y, w, c = GOLD):
	var side = w * 0.5 - 13
	for j in [-1, 1]:
		var r = Rect2(x + 13 if j > 0 else x - w * 0.5, y, side, 1.1)
		gradient(r, fade(c, 0.93 if j > 0 else 0.01), fade(c, 0.01 if j > 0 else 0.93))
		gem(Vector2(x + 10 * j, y), 2.2, c)
	gem(Vector2(x, y), 4.1, c, 1.6)

func polygon(box, r):
	var a = box.position
	var b = box.end
	return PackedVector2Array([a + Vector2(r, 0), Vector2(b.x - r, a.y), Vector2(b.x, a.y + r), b - Vector2(0, r), b - Vector2(r, 0), Vector2(a.x + r, b.y), Vector2(a.x, b.y - r), a + Vector2(0, r), a + Vector2(r, 0)])

func panel(box, tone = DEEP, edge = LINE, r = 9.0):
	var points = polygon(box, r)
	draw_colored_polygon(points, tone)
	if edge.a > 0: draw_polyline(points, edge, 1.12, true)

func register(key, rect, enabled = true):
	if enabled and hits_active: hitboxes[key] = rect
	return enabled and hits_active and (focus == key if focus_by_key else rect.has_point(mouse))

func hit(p):
	var keys = hitboxes.keys()
	for i in range(keys.size() - 1, -1, -1):
		if hitboxes[keys[i]].has_point(p): return keys[i]
	return ""

func arrow(p, side, col, width = 5.0):
	draw_polyline(PackedVector2Array([p + Vector2(- side * width, - width), p, p + Vector2(- side * width, width)]), col, 1.7, true)

func button(key, rect, label, kind = 0, pt = 17, enabled = true):
	var hot = register(key, rect, enabled)
	var down = hot and held == key
	if down: rect.position.y += 1
	var p = rect.get_center()
	var fg = LIGHT
	if kind == 1 or kind == 2:
		var main = kind == 1
		if hot: fog(p, rect.size.x * 0.85, rect.size.y * 1.26, fade(GOLD if main else ICE, 0.24))
		var a = Color("ffe4a6") if main else Color("244c85ed")
		var b = Color("ebb56b") if main else Color("102652f7")
		var edge = Color("fff1cc") if main else Color("91deff")
		fg = Color("3a231b") if main else Color("e0f8ff")
		if hot: a = a.lightened(0.21); b = b.lightened(0.16)
		if not enabled:
			a = Color("192543")
			b = INK
			fg = MUTED
			edge = Color("455675")
		var path = polygon(rect, 9)
		var cols = PackedColorArray()
		for v in path: cols.append(a.lerp(b, clampf((v.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
		draw_polygon(path, cols)
		draw_polyline(path, edge, 1.2, true)
		draw_polyline(polygon(rect.grow(-4), 7), fade(fg, 0.27), 0.85, true)
		if rect.size.x > 156:
			for side in [-1, 1]:
				var o = p + Vector2(side * (rect.size.x * 0.5 - 17.0), 0)
				gem(o, 2.6, fade(fg, 0.85), 1.9)
				gem(o + Vector2(- side * 6, 0), 1.35, fade(fg, 0.75))
	elif kind != 3:
		var edge = Color("91caefbc") if hot or kind == 4 else Color("a1bade57")
		var inner = Color("234774f5") if hot or kind == 4 else Color("0c1b38e4")
		panel(rect, inner, edge, 6)
		if kind == 4: fg = ICE
	elif hot:
		fg = GOLD
		rule(rect.position.x + 9, rect.end.y - 4, rect.size.x - 18)
	if not enabled: fg = MUTED
	if kind == 5:
		arrow(Vector2(rect.position.x + 16, p.y), -1, fg, 5.0)
		p.x += 6
	mid(label, p.x, p.y - 1, pt, fg, SERIF if kind in [1, 2] and pt > 17 else BODY, rect.size.x - (48 if kind in [1, 2] and rect.size.x > 156 else 14))
	return hot

func headline(title, small = ""):
	button("back", Rect2(33, 26, 99, 38), "返回", 5, 16)
	txt(title, 155, 44, 28, LIGHT, 0, SERIF, 388, true)
	if small: txt(small, 113, 83, 12, SOFT, 1)
	gradient(Rect2(35, 82, 1080, 1), Color("f7c97cbc"), Color("a4c6ff19"))
	gem(Vector2(37, 82), 3.1, GOLD)

func toast(msg, life = 2.4):
	notice = str(msg)
	notice_end = now + life

func banner():
	if now >= notice_end: return
	var a = minf(1.0, (notice_end - now) * 4.0)
	var w = clampf(BODY.get_string_size(notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 58.0, 206.0, 960.0)
	panel(Rect2(576 - w * 0.5, 88, w, 43), fade(Color("10172dfc"), a), fade(GOLD, 0.84 * a))
	mid(notice, 576, 109, 17, fade(LIGHT, a), BODY, w - 30)

func sky(offset = 0.0, shade = 0.0):
	draw_rect(ALL, INK)
	draw_texture_rect(SKY, Rect2(-32 + offset, 0, 1216, 648), false)
	gradient(Rect2(0, 0, 1152, 152), Color("040b25bd"), Color("07152900"), true)
	gradient(Rect2(0, 457, 1152, 191), Color("030e2300"), Color("04091ec9"), true)
	if shade > 0.0: draw_rect(ALL, fade(Color("030a1d"), shade))
	for i in 41:
		var x = fposmod(51.4 + i * 347.9 + 11.0 * sin(now * 0.28 + i), 1152.0)
		var y = 607.0 - fposmod(i * i * 7.8 + now * (6.0 + i % 14), 590.0)
		var blink = 0.52 + 0.43 * sin(i * 8.1 + now * (1.3 + 0.1 * (i % 5)))
		var pos = Vector2(x, y)
		var tint = GOLD if i % 3 == 0 else ICE
		var k = blink * (1.0 - shade)
		if i % 6 == 0:
			spark(pos, 3.0 + 3.0 * blink, fade(tint, k))
			fog(pos, 12, 12, fade(tint, 0.32 * k))
		else: draw_circle(pos, 0.65 + blink * 0.72, fade(tint, 0.87 * k))
