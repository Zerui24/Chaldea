extends Node2D

const FACE = preload("res://display.otf")
const TEXT = preload("res://body.otf")
const SIZE = Vector2(512, 875)
const RECT = Rect2(Vector2.ZERO, SIZE)
var entry = {}
var frame
var illustration
var show_words = true
var stage = 4

func label(text, x, y, pt, max_width, ink = Color.WHITE, font = FACE):
	var s = str(text)
	var measure = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	if measure > max_width:
		pt = maxi(9, floori(pt * max_width / measure))
		measure = font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	var base = Vector2(x - measure * 0.5, y)
	draw_string_outline(font, base + Vector2(0, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, 6, Color("061227df"))
	draw_string(font, base, s, HORIZONTAL_ALIGNMENT_LEFT, -1, pt, ink)

func _draw():
	if not entry: return
	draw_rect(RECT, Color("0b1935"))
	if illustration:
		var layout = entry.get("layout", {})
		var dims = layout.get("art_size", [512, 724])
		var shift = layout.get("art_offset", [0, 26])
		var box = Rect2(shift[0], shift[1], dims[0], dims[1])
		var size_src = illustration.get_size()
		var ratio = maxf(box.size.x / size_src.x, box.size.y / size_src.y)
		var crop = box.size / ratio
		draw_texture_rect_region(illustration, box, Rect2((size_src - crop) * 0.5, crop))
		if box.position.y > 0:
			draw_texture_rect_region(illustration, Rect2(0, 0, 512, box.position.y), Rect2((size_src - crop) * 0.5, Vector2(crop.x, 1)))
		if box.end.y < 760:
			draw_texture_rect_region(illustration, Rect2(0, box.end.y, 512, 760 - box.end.y), Rect2((size_src - crop) * 0.5 + Vector2(0, crop.y - 1), Vector2(crop.x, 1)))
	else:
		for r in [90, 102, 185]: draw_arc(Vector2(256, 382), r, 0, TAU, 96, Color("92b5d977"), 2.0, true)
		label("卡图待补", 256, 384, 34, 316)
		label("No. %03d" % int(entry.collection_no), 256, 436, 25, 300)
	if show_words:
		draw_polygon(PackedVector2Array([Vector2(0, 564), Vector2(512, 564), Vector2(512, 757), Vector2(0, 757)]),
			PackedColorArray([Color("03122500"), Color("03122500"), Color("031225b2"), Color("031225b2")]))
	if frame: draw_texture_rect(frame, RECT, false)
	else:
		draw_rect(RECT.grow(-4), Color("97aace"), 6.0)
		label("卡框待补", 256, 56, 23, 346)
	if not show_words: return
	var stats = entry.get("base_stats", {})
	label(entry["class"], 256, 699, 40, 363)
	var caption = str(entry.display_name)
	var running = minf(168.0, FACE.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x * 0.5 + 14)
	for side in [-1, 1]:
		draw_line(Vector2(256 + side * running, 724), Vector2(256 + side * (running + 28), 724), Color("fee4a2ce"), 1.8, true)
	label(caption, 256, 732, 24, 334)
	if stats:
		label(str(int(stats.atk)) if stats.has("atk") else "—", 122, 849, 31, 135)
		label(str(int(stats.hp)) if stats.has("hp") else "—", 390, 849, 31, 135)
