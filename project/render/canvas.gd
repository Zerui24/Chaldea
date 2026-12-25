extends Node2D

const MID = Vector2(576, 324)
const FULL = Rect2(0, 0, 1152, 648)
const BODY = preload("res://body.otf")
const SERIF = preload("res://display.otf")
const GOLD = Color("f5d494")
const CREAM = Color("fff2d7")
const INK = Color("231528")
const SOFT = Color("c8bcc8")
const PALE = Color("ede7f0")
const ICE = Color("88e1fa")
const WINE = Color("6d1d35")
const CLEAR = Color(0, 0, 0, 0)
var styles = {}
var stamp_cache = {}
var font_heights = {}

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func fade(col, alpha):
	return Color(col, clampf(alpha, 0, 1))

func rect(x, y, w, h): return Rect2(x, y, w, h)

func home_transform(): draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func panel(r, fill, border = CLEAR, radius = 8, width = 1):
	var key = [fill, border, radius, width]
	var st = styles.get(key)
	if st == null:
		st = StyleBoxFlat.new()
		st.bg_color = fill
		st.border_color = border
		st.set_border_width_all(width if border.a > 0 else 0)
		st.set_corner_radius_all(radius)
		st.corner_detail = 8
		st.anti_aliasing = true
		if styles.size() < 128: styles[key] = st
	draw_style_box(st, r)

func ramp(r, first, last, vertical = false):
	var x = r.position
	var a = Vector2(r.size.x, 0)
	var b = Vector2(0, r.size.y)
	draw_polygon(PackedVector2Array([x, x + a, x + a + b, x + b]), PackedColorArray([first, first if vertical else last, last, last if vertical else first]))

func line(start, end, color, width = 1.0):
	draw_line(start, end, color, width, true)

func rule(x, y, w, color, width = 1.0):
	draw_line(Vector2(x, y), Vector2(x + w, y), color, width, true)

func ellipse(pos, w, h, color):
	draw_set_transform(pos, 0, Vector2(w, h))
	draw_circle(Vector2.ZERO, 1, color)
	home_transform()

func ring(pos, r, color, width = 1.0, start = 0.0, end = TAU):
	if r > 0.04 and width > 0.02: draw_arc(pos, r, start, end, clampi(ceili(absf(end - start) * sqrt(r) * 1.8), 7, 166), color, width, true)

func star(pos, r, color):
	if r < 0.1: return
	var tex = stamp_cache.get("star")
	if not tex:
		tex = Lib.pic("fx/star.png")
		stamp_cache.star = tex
	var half = Vector2.ONE * r
	draw_texture_rect(tex, Rect2(pos - half, half * 2), false, color)

func diamond(pos, r, color):
	if r <= 0: return
	draw_colored_polygon(PackedVector2Array([pos + Vector2.UP * r, pos + Vector2.RIGHT * r, pos + Vector2.DOWN * r, pos + Vector2.LEFT * r]), color)

func glow(pos, r, color):
	if r <= 0: return
	var tex = stamp_cache.get("glow")
	if not tex:
		tex = Lib.pic("fx/glow.png")
		stamp_cache.glow = tex
	draw_texture_rect(tex, Rect2(pos - Vector2.ONE * r, Vector2.ONE * r * 2), false, color)

func stamp(id, pos, a = 0.0, zoom = 1.0, color = Color.WHITE):
	var scale = zoom if zoom is Vector2 else Vector2.ONE * zoom
	var src = Lib.stamps[id]
	var tex = stamp_cache.get(id)
	if not tex:
		tex = Lib.pic("fx/" + id + ".png")
		stamp_cache[id] = tex
	draw_set_transform(pos, a, scale)
	draw_texture_rect(tex, Rect2(- src[2], - src[3], src[0], src[1]), false, color)
	home_transform()

func picture(tex, pos, size, mod = Color.WHITE):
	var dims = tex.get_size()
	var k = minf(size / dims.x, size / dims.y)
	draw_texture_rect(tex, Rect2((pos - dims * k * 0.5).round(), dims * k), false, mod)

func text_width(value, sz, font = BODY):
	return font.get_string_size(str(value), HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x

func txt(value, x, y, sz = 16, col = PALE, align = 0, font = BODY, max_w = -1, outline = 0):
	var label = str(value)
	if not label: return
	var size = int(sz)
	var w = text_width(label, size, font) if align != 0 or max_w > 0 else 0
	if max_w > 0 and w > max_w:
		size = maxi(10, floori(size * max_w / w))
		w = text_width(label, size, font)
	var key = size + (512 if font == SERIF else 0)
	if not font_heights.has(key): font_heights[key] = (font.get_ascent(size) - font.get_descent(size)) * 0.5
	var left = x - (w * 0.5 if align == 1 else (w if align == 2 else 0))
	var base = Vector2(roundf(left), roundf(y + font_heights[key]))
	if outline: draw_string_outline(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color("110d1ed9"))
	draw_string(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func center(value, x, y, sz = 16, col = PALE, font = BODY, max_w = -1, outline = 0):
	txt(value, x, y, sz, col, 1, font, max_w, outline)

func paragraph(value, x, y, w, sz = 15, col = PALE, spacing = 23, lines = 4, align = 0):
	var line_text = ""
	var n = 0
	for ch in str(value):
		if ch == "\n" or (text_width(line_text + ch, sz) > w and ch not in "，。！？、）】"):
			txt(line_text, x, y + n * spacing, sz, col, align, BODY, w + 5)
			n += 1
			if n >= lines: return n
			line_text = ""
		if ch != "\n": line_text += ch
	if line_text:
		txt(line_text, x, y + n * spacing, sz, col, align, BODY, w + 5)
		n += 1
	return n

func clock(seconds):
	var n = maxi(0, int(seconds))
	return "%02d:%02d" % [floori(n / 60.0), n % 60]

func fmt(value):
	if absf(value - round(value)) < 0.0001: return str(int(round(value)))
	return str(snappedf(value, 0.01))

func comma(value):
	var digits = str(int(value))
	var out = ""
	for i in digits.length():
		if i and (digits.length() - i) % 3 == 0: out += ","
		out += digits[i]
	return out

func bar(r, value, color, base = Color("100e1fcf")):
	draw_rect(r, base)
	if value > 0: draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(value, 0, 1), r.size.y)), color)

func facet(coords, col):
	var path = PackedVector2Array()
	path.resize(coords.size() / 2)
	for i in path.size(): path[i] = Vector2(coords[i * 2], coords[i * 2 + 1])
	draw_colored_polygon(path, col)
