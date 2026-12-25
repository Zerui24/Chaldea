extends "res://render/zones.gd"

var app
var now = 0.0

func material_clock(): return now
var cursor = Vector2(-30, -30)
var buttons = []
var material_hover = {}
var material_hits = {}

func peek_material(id, r, pt, caption):
	material_hits[id] = r
	if r.has_point(cursor): material_hover = {"id": id, "point": pt, "caption": caption}

var hover = ""
var focus = ""
var hover_age = 0.0
var scroll_max = 0
var scroll_rect = Rect2()
var scroll_track = Rect2()
var scroll_handle = Rect2()
var labels = {}
var input_locked = false
const BORDER = Color("926247")
const LIGHT_BORDER = Color("efcb86")
const BG = Color("1a1223f7")
const BTN = Color("28182bd9")
const DISABLED = Color("6d606d")

func reset_ui():
	buttons.clear()
	labels.clear()
	scroll_rect = Rect2()
	scroll_track = Rect2()
	scroll_handle = Rect2()
	scroll_max = 0
	input_locked = false

func register(cmd, r, enabled = true):
	if enabled and cmd != "" and not input_locked:
		buttons.append({"cmd": cmd, "r": r})
		labels[cmd] = r
		return cmd == hover or cmd == focus
	return false

func at(pos):
	for i in range(buttons.size() - 1, -1, -1):
		if buttons[i].has("polygon"):
			if not Geometry2D.is_point_in_polygon(pos, buttons[i].polygon): continue
		elif not buttons[i].r.has_point(pos): continue
		var cmd = buttons[i].cmd
		return cmd
	return ""

func next_focus(back = false):
	if not buttons: return
	var idx = -1
	for i in buttons.size():
		if buttons[i].cmd == focus: idx = i
	focus = buttons[posmod(idx + (-1 if back else 1), buttons.size())].cmd

func chevron(pos, k, col, left = false):
	var side = -1 if left else 1
	draw_polyline(PackedVector2Array([pos + Vector2(- side * k * 0.46, - k * 0.84), pos + Vector2(side * k * 0.39, 0), pos + Vector2(- side * k * 0.46, k * 0.84)]), col, 1.65, true)

func glyph(id, pos, k, color):
	draw_set_transform(pos, 0, Vector2.ONE * k)
	var path = []
	match id:
		"gear":
			ring(Vector2.ZERO, 7, color, 1.5)
			ring(Vector2.ZERO, 2.6, color, 1.6)
			for i in 8:
				var u = Vector2.from_angle(i * PI * 0.25)
				line(u * 7, u * 10, color, 2.4)
		"sword":
			path = [-4, 3, 4, -7, 10, -10, 7, -4, -3, 5]
			line(Vector2(-8, 0), Vector2(0, 8), color, 1.7)
			line(Vector2(-4, 4), Vector2(-9, 9), color, 2)
			draw_circle(Vector2(-9, 9), 1.7, color)
		"hammer":
			path = [-7, -5, -2, -10, 9, 1, 4, 6, -7, -5]
			line(Vector2(-1, 0), Vector2(-9, 9), color, 3)
		"target":
			ring(Vector2.ZERO, 7.3, color, 1.4)
			ring(Vector2.ZERO, 2.7, color, 1.4)
			for i in 4:
				var u = Vector2.from_angle(i * PI * 0.5)
				line(u * 5.7, u * 11, color, 1.45)
		"book":
			path = [0, -5, -5, -7, -10, -7, -10, 6, -5, 6, 0, 8, 5, 6, 10, 6, 10, -7, 5, -7, 0, -5, 0, 8]
			for i in [0, 1]:
				line(Vector2(-7, -3 + i * 4), Vector2(-3, -2 + i * 4), color, 1.1)
				line(Vector2(7, -3 + i * 4), Vector2(3, -2 + i * 4), color, 1.1)
		"back": path = [-2, -8, -10, 0, -2, 8, -10, 0, 10, 0]
		"close":
			line(Vector2(-7, -7), Vector2(7, 7), color, 1.8)
			line(Vector2(-7, 7), Vector2(7, -7), color, 1.8)
		"pause":
			for i in [-1, 1]: draw_rect(Rect2(i * 4 - 1.5, -8, 3, 16), color)
		"play": draw_colored_polygon(PackedVector2Array([Vector2(-5, -8), Vector2(8, 0), Vector2(-5, 8)]), color)
		"plus":
			rule(-7, 0, 14, color, 1.8)
			line(Vector2(0, -7), Vector2(0, 7), color, 1.8)
		"graph":
			for i in 3: draw_rect(Rect2(-8 + i * 6, 7 - i * 5 - 6, 4, 6 + i * 5), color)
		"check": path = [-8, 0, -2, 6, 9, -7]
		"swap":
			path = [-10, -4, 9, -4, 4, -9]
			draw_polyline(PackedVector2Array([Vector2(10, 4), Vector2(-9, 4), Vector2(-4, 9)]), color, 1.65, true)
		"power":
			draw_arc(Vector2.ZERO, 8.3, -1.05, PI + 1.05, 28, color, 1.7, true)
			line(Vector2(0, -11), Vector2(0, 1), color, 1.9)
		"summon":
			path = [0, -11, 4, -4, 10, 0, 4, 4, 0, 11, -4, 4, -10, 0, -4, -4, 0, -11]
			diamond(Vector2.ZERO, 3.8, color)
		"cards":
			path = [-5, -7, 7, -7, 7, 9, -5, 9, -5, -7]
			draw_polyline(PackedVector2Array([Vector2(-8, 5), Vector2(-8, -10), Vector2(4, -10)]), color, 1.55, true)
			diamond(Vector2(1, 1), 2.6, color)
		"shield": path = [-8, -6, 0, -10, 8, -6, 7, 3, 0, 10, -7, 3, -8, -6]
	if path:
		var pts = PackedVector2Array()
		for i in range(0, path.size(), 2): pts.append(Vector2(path[i], path[i + 1]))
		draw_polyline(pts, color, 1.65, true)
	home_transform()

func button(cmd, r, label, kind = 0, sz = 16, icon = "", enabled = true):
	var hot = register(cmd, r, enabled)
	var bg = [BTN, Color("edc27d"), Color("70223eeb"), Color("241625a8"), Color("512035ed")][kind]
	var border = [Color("b48667"), GOLD, Color("d4a666"), Color("b98a673f"), Color("ea8490")][kind]
	var fg = [CREAM, Color("371827"), CREAM, Color("d1bfc4"), Color("ffccd1")][kind]
	if not enabled:
		bg = Color("221b2aaf")
		border = Color("5a4452")
		fg = Color("8e7b89")
	elif hot:
		bg = bg.lightened(0.13)
		border = Color("ffecb9")
		if kind != 1: fg = Color("fff6df")
		panel(r.grow(3), Color("ffca760e"), Color("ffd2983c"), 10)
	panel(r, bg, border, 7)
	if enabled and kind == 1:
		ramp(r.grow(-1.6), Color("fff2c957"), Color("c4752400"))
		rule(r.position.x + 9, r.position.y + 2, r.size.x - 18, Color("fff4c776"))
	var mid = r.get_center()
	if icon:
		var offset = (text_width(label, sz) * 0.5 + 12) if label else 0
		glyph(icon, mid - Vector2(offset, 0), minf(1, sz * 0.054), fg if kind == 1 else (GOLD if enabled else fg))
		mid.x += 13 if label else 0
	if label: center(label, mid.x, mid.y - 1, sz, fg, SERIF if (kind == 1 or sz >= 19) else BODY, r.size.x - (41 if icon else 12))
	return hot

func heading(title, subtitle, back = "返回", coins = false):
	ramp(Rect2(0, 0, 1152, 117), Color("0e0817de"), Color("0e081700"), true)
	if back: button("back", Rect2(35, 27, 112, 39), back, 0, 15, "back")
	var x = 170 if back else 49
	txt(title, x, 45, 27, CREAM, 0, SERIF)
	txt(subtitle, x + text_width(title, 27, SERIF) + 22, 50, 12, GOLD)
	if coins: wallet(875, 28)
	rule(38, 84, 1076, Color("d7ad775a"))
	rule(38, 84, 115, Color("f3ce95"), 2)

func wallet(x, y):
	var f = floori(now * 12) % 24
	var qp = comma(Profile.account.qp)
	var cups = comma(Profile.account.cups)
	var w = maxf(208, 97 + text_width(qp + " QP", 15) + text_width(cups, 15))
	panel(Rect2(x, y, w, 37), Color("110d1ecb"), Color("debf8040"), 18)
	for item in [["qp", x + 21], ["cup", x + w - 60]]:
		draw_texture_rect_region(Lib.pic("ui/" + item[0] + "Frames.png"), Rect2(item[1] - 12, y + 6, 24, 24), Rect2(f * 48, 0, 48, 48))
	txt(qp + " QP", x + 41, y + 17, 15, CREAM, 0, BODY, w - 125)
	line(Vector2(x + w - 82, y + 11), Vector2(x + w - 82, y + 26), Color("ddc59470"))
	txt(cups, x + w - 40, y + 17, 15, CREAM, 0, BODY, 34)

func scrollbar(r, total, view, offset):
	scroll_rect = r
	scroll_max = maxf(0, total - view)
	if scroll_max < 0.1: return
	var track = Rect2(r.end.x + 3, r.position.y, 8, r.size.y)
	scroll_track = track.grow(6)
	var h = maxf(32, r.size.y * view / total)
	var thumb = Rect2(track.position + Vector2(0, (r.size.y - h) * clampf(offset / scroll_max, 0, 1)), Vector2(8, h))
	scroll_handle = thumb
	panel(track, Color("251429"), CLEAR, 4)
	panel(thumb, Color("e5bd82") if scroll_track.has_point(cursor) else Color("986553"), CLEAR, 4)

func side_tabs(labels_list, base, x, y, w, h, selected, sz = 15):
	var bw = (w - 6 * (labels_list.size() - 1)) / labels_list.size()
	for i in labels_list.size():
		button(base + "/" + str(i), Rect2(x + i * (bw + 6), y, bw, h), labels_list[i], 2 if selected == i else 3, sz)

const Catalog = preload("res://system/catalog.gd")

const LockArt = preload("res://ui/locks/crossed.gd")

func padlock(pos, k = 1.0):
	picture(LockArt.CLASP, pos, roundf(22.0 * k))

func lock_seal(pos, size, span, tint = Color.WHITE):
	if size > 50: glow(pos, 54, Color("110e27c9"))
	LockArt.draw_cross(self, pos, span, size, tint)
	if size > 50: star(pos + Vector2(-17, -18), 3.8 + 0.9 * sin(now * 1.36), Color("fff3bd"))

func pending_medals(): return Profile.account.unlocked.size() - Profile.account.claimed.size() + Profile.account.topups.size()

func notice_dot(pos):
	glow(pos, 19, Color("ff713382"))
	draw_circle(pos, 5, Color("ff574e"))
	ring(pos, 5.2, Color("ffdda6"), 1.2)
