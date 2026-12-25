extends "res://ui/archive.gd"

func plate(points, fill, border, width = 1.0):
	var path = PackedVector2Array(points)
	draw_colored_polygon(path, fill)
	path.append(path[0])
	draw_polyline(path, border, width, true)

const CASES = [
	preload("res://ui/ritual/case0.png"),
	preload("res://ui/ritual/case1.png"),
	preload("res://ui/ritual/case2.png")
]
const BURGUNDY = Color("41172bed")
const AMBER_LINE = Color("dbb77fbd")
const INLAY = Color("231121f0")
const CREST = preload("res://ui/ritual/rosette.png")

func jewel(pos, size, tone):
	var u = Vector2(0, size)
	var v = Vector2(size * 0.73, 0)
	draw_colored_polygon(PackedVector2Array([pos - u, pos + v, pos + u, pos - v]), GOLD)
	var path = PackedVector2Array([pos - u * 0.77, pos + v * 0.7, pos + u * 0.77, pos - v * 0.7])
	draw_polygon(path, PackedColorArray([CREAM, tone, tone.darkened(0.32), tone.lightened(0.36)]))
	draw_colored_polygon(PackedVector2Array([pos, pos - u * 0.77, pos - v * 0.7]), Color("ffffff8f"))

func meter(pos, w, h, prog, col):
	var t = clampf(prog, 0.0, 1.0)
	var size = w * t
	var bg = Rect2(pos, Vector2(w, h))
	draw_rect(bg, Color("190f20"))
	if size > 0.4:
		ramp(Rect2(pos, Vector2(size, h)), col.darkened(0.37), col)
		rule(pos.x, pos.y + 0.6, size, Color("fff8d794"), 1.0)
		if size > 5: rule(pos.x, pos.y + h - 1, size, Color("580a2d67"), 1.0)
		if size > 2 and t < 0.999:
			var p = pos + Vector2(size, h * 0.5)
			glow(p, 9, fade(col, 0.56))
			star(p, 5, CREAM)
	draw_rect(bg.grow(0.55), Color("fad39a8a"), false, 0.91, true)

const PHASE_COLORS = [Color("ff6277"), Color("ffb751"), Color("b88dff"), Color("80e9ff")]

func mission_status(s, h):
	var orders = s.orders
	if not orders.tasks: return
	var y = 66.0 * h + 12
	var other = s.event_info and not s.boss and s.event_info.until > s.t
	if other: y += 72 if s.t - s.event_info.at < 4.0 else 52
	if orders.notices:
		var info = orders.notices[0]
		var gift = orders.GIFTS[info.gift]
		var dx = -242.0 * pow(clampf(1.0 - (info.until - s.t) * 4.0, 0.0, 1.0), 2.0)
		panel(Rect2(dx + 16, y, 241, 66), Color("21172aee"), GOLD, 8)
		glow(Vector2(dx + 46, y + 31), 29.0, Color("ffcb7850"))
		picture(Lib.pic("ui/cup.png"), Vector2(dx + 45, y + 31), 30)
		txt(info.label + "   ·   圣杯 +1", dx + 70, y + 19, 15, GOLD, 0, SERIF, 177)
		txt("本局   " + gift[0], dx + 70, y + 44, 15, ICE)
		return
	var done = orders.total == 3
	var full = s.t < 6.3 or cursor.x < 230.0 and cursor.y >= y and cursor.y <= y + 105.0
	var height = 30.0 if done and not full else (99.0 if full else 30.0 + (3 - orders.total) * 21.0)
	panel(Rect2(16, y, 204, height), Color("160f20c5"), Color("d2a66a88"), 6)
	picture(Lib.pic("ui/cup.png"), Vector2(33, y + 15), 18)
	txt("作战任务", 49, y + 14, 14, GOLD, 0, SERIF)
	txt("%d / 3" % orders.total, 124, y + 14, 13, CREAM)
	txt("＋%d 杯" % s.cups, 210, y + 14, 13, GOLD, 2)
	if height < 31.0: return
	rule(26, y + 28, 184, Color("ffd69c51"))
	y += 40.0
	for row in orders.tasks:
		if row.done and not full: continue
		var tone = Color("9bead0") if row.done else PALE
		var progress = orders.GIFTS[row.gift][0] if row.done else "%d / %d" % [row.value, row.goal]
		diamond(Vector2(33, y), 4, ICE if row.done else GOLD)
		txt(row.label, 44, y, 13, tone, 0, BODY, 94)
		txt(progress, 210, y, 13, tone, 2, BODY, 78)
		y += 21.0

func paused_tasks(s, y):
	var orders = s.orders
	for i in orders.tasks.size():
		var item = orders.tasks[i]
		var x = 77 + i * 335
		var tone = ICE if item.done else GOLD
		panel(Rect2(x, y, 328, 49), Color("24172be9"), fade(tone, 0.42), 6)
		picture(Lib.pic("ui/cup.png"), Vector2(x + 24, y + 24), 25)
		txt("任务 " + str(i + 1) + "    " + item.label, x + 49, y + 14, 14, tone, 0, SERIF, 192)
		txt("%d / %d" % [item.value, item.goal], x + 311, y + 14, 14, CREAM, 2)
		txt("已获得  1 杯   ·   " + orders.GIFTS[item.gift][0] if item.done else "圣杯 +1   ·   随机增益持续到本局结束", x + 49, y + 34, 13, SOFT)

func boss_status(s, h):
	var f = s.boss
	var y = 66 * h + 8
	var n = f.info.bars.size()
	var color = PHASE_COLORS[f.bar]
	var shield = f.shield > 0.0
	panel(Rect2(327, y, 498, 55), INLAY, fade(color, 0.69), 8)
	txt(f.info.name, 344, y + 15, 16, CREAM, 0, SERIF, 227)
	for j in n:
		var pos = Vector2(570 + j * 17, y + 16)
		diamond(pos, 7.0, GOLD if f.bar == j else Color("83748d"))
		diamond(pos, 5.1, PHASE_COLORS[j] if j >= f.bar else Color("311f32"))
		if f.bar == j: star(pos, 6.0, CREAM)
	txt("第 %d / %d 条" % [f.bar + 1, n], 648, y + 15, 13, color)
	txt(comma(ceili(f.e.h)) + " / " + comma(f.e.max), 810, y + 15, 14, CREAM, 2, BODY, 103)
	meter(Vector2(343, y + 29), 466, 9, f.e.h / f.e.max, color)
	var w = (466.0 - (n - 1) * 6.0) / n
	for j in n:
		var amount = 0.0 if j < f.bar else (f.e.h / f.e.max if j == f.bar else 1.0)
		bar(Rect2(343 + j * (w + 6.0), y + 44, w, 3), amount, PHASE_COLORS[j], Color("654057"))
	if shield:
		var z = f.shield / s.Boss.BREAK_TIME
		panel(Rect2(449, y + 60, 254, 31), Color("260f25ec"), ICE, 8)
		center("破条   ·   转阶段免伤   %.1f s" % f.shield, 576, y + 75, 15, ICE, SERIF)
		rule(459, y + 88, 234.0 * z, ICE, 1.75)
		return
	if not f.spell and not f.crossfire: return
	var both = f.spell and f.crossfire
	if f.spell:
		var tint = Color(f.info.hue[f.spell.number]).lightened(0.16)
		var x = 357 if both else 408
		panel(Rect2(x, y + 60, 336, 30), Color("160b1ddd"), tint, 7)
		center(f.spell.skill.name, x + 168, y + 74, 15, CREAM, SERIF, 323)
	if f.crossfire:
		var x = 700 if both else 524
		panel(Rect2(x, y + 60, 104, 30), Color("30101dee"), Color("ff986d"), 7)
		center(f.crossfire.name, x + 52, y + 74, 15, Color("ffcfac"), SERIF)
