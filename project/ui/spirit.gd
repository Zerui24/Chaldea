extends "res://ui/panels.gd"

var talent_marks = preload("res://ui/talent_marks.gd").new()

func talent_emblem(id, pos, scale_factor, ink):
	draw_set_transform(pos, 0, Vector2.ONE * scale_factor)
	for path in talent_marks.contours(id):
		draw_polyline(path, ink, 2.05, true)
		if path[0] != path[-1]:
			draw_circle(path[0], 1.02, ink, true, -1, true)
			draw_circle(path[-1], 1.02, ink, true, -1, true)
	home_transform()

const LACE = preload("res://ui/ritual/rosette.png")
const ORIGIN = Vector2(365, 251)
const BRANCH = [
	["风王结界", "理想乡"], ["暴击追刺", "穿阵脱身"], ["往返合击", "布剑引爆"], ["传递龙印", "拦弹复仇"], ["移动分射", "驻足集火"], ["反击横扫", "城墙守护"], ["死棘回响", "刻印汲能"], ["重击破阵", "湖上祝福"], ["石化牵引", "怪力追击"]
]
const BRANCH_NAMES = ["起始天赋", "左支 · 一阶", "右支 · 一阶", "左支 · 二阶", "右支 · 二阶", "终阶天赋"]

func spirit_point(angle, spread = 1.0):
	return ORIGIN + Vector2(- sin(angle) * 278, cos(angle) * 121) * spread

func filigree(pos, tone, width, t):
	for side in [-1, 1]:
		var start = pos + Vector2(side * width, 0)
		var end = pos + Vector2(side * (width + 86), 0)
		line(start, end, fade(tone, 0.67))
		diamond(start, 3.4, tone)
		diamond(end, 1.7, tone)
		var p = start.lerp(end, 0.5 + 0.46 * sin(t * 1.4))
		star(p, 6, fade(CREAM, 0.68))

func orbit_lines(turn, tone, pulse):
	for j in 6:
		var a = turn + j * TAU / 6.0
		for lane in [1.0, 1.065]:
			var line_pts = PackedVector2Array()
			for m in 21:
				var q = float(m) / 20
				var angle = a + lerpf(0.22, TAU / 6 - 0.22, q)
				line_pts.append(spirit_point(angle, lane))
			draw_polyline(line_pts, fade(tone, (0.55 if lane == 1.0 else 0.21) + 0.17 * pulse), 1.1, true)
		var b = a + PI / 6
		var bead = spirit_point(b)
		diamond(bead, 3.2, tone)
		star(bead, 7 + sin(now * 2 + j) * 2, fade(CREAM, 0.75))
		var phase = fposmod(now * 0.33 + 0.31 * j, 1)
		var light = spirit_point(a + 0.21 + phase * (TAU / 6 - 0.42))
		star(light, 5 + 5 * pulse, fade(tone, 0.9 * sin(phase * PI)))
	for side in [-1, 1]:
		var p = ORIGIN + Vector2(side * 160, 0)
		for i in 5:
			var q = fposmod(now * 0.26 + i * 0.382, 1)
			var spark = p + Vector2((i - 2) * 24 * side + 12 * cos(7 * q + i), 75 - 150 * q)
			star(spark, 3 + i % 3, fade(tone, 0.55 * sin(PI * q)))

func node_symbol(idx, j, pos, tone, selected, settled, pulse):
	var active = Profile.learned(idx, j)
	var ready = Profile.ready_node(idx, j)
	var data = Catalog.TREES[idx][j]
	var affordable = ready and Profile.affordable(idx, j)
	var box = Rect2(pos - Vector2(59, 37), Vector2(118, 85))
	var hot = register("node/" + str(j), box)
	var focus = settled if selected else 0.0
	var pale = Color("c7b4c9")
	var color = GOLD if active else (tone if ready else pale)
	if hot: color = color.lerp(CREAM, 0.68)
	var scale = (1.18 if hot else 1.04) + focus * 0.82
	var flare = clampf(1.0 - (now - app.menu.learn_at) / 0.76, 0, 1) if selected else 0.0
	scale += 0.23 * sin(PI * flare)
	glow(pos, 62 + focus * 41, Color("110819d8"))
	glow(pos, 53 + focus * 54, fade(color, 0.13 + 0.19 * focus + (0.14 if hot else 0.0) + 0.43 * flare))
	if selected and settled > 0:
		for side in [-1, 1]:
			var mark = pos + Vector2(side * 61, 0)
			line(mark, mark + Vector2(side * 34, 0), fade(color, settled * 0.68))
			diamond(mark, 4, fade(color, settled))
			star(mark, 10 + 2 * sin(now * 4), fade(CREAM, settled))
		if flare > 0:
			for k in 14:
				var q = Vector2.from_angle(k * 2.4 + now * 0.46)
				star(pos + q * (28 + (1.0 - flare) * (56 + k % 3 * 23)), (5 + k % 5) * flare, fade(GOLD, flare))
	if selected and pulse > 0.01:
		var spin_dir = signf(app.menu.turn_to - app.menu.turn_from)
		var a = app.menu.spin(now) + app.menu.ORDER.find(j) * TAU / 6
		for n in range(1, 6):
			var tail = spirit_point(a - spin_dir * 0.048 * n)
			glow(tail, 32, fade(color, pulse * (0.25 - 0.03 * n)))
	talent_emblem(data[2], pos, scale, color.lerp(CREAM, 0.37 * focus))
	var badge = pos + Vector2(24, -15) * scale
	if active:
		glyph("check", badge, 0.73, GOLD)
	elif not ready:
		padlock(badge - Vector2(0, 1), 0.64)
	elif affordable:
		star(badge, 10 + sin(now * 4) * 2, ICE)
	if not selected:
		center(data[0], pos.x, pos.y + 36, 16, CREAM if hot or active else Color("dfd5e2"), SERIF, 148, 4)

func spirit_detail(idx, sel, tone, settled):
	var data = Catalog.TREES[idx][sel]
	var front = 365
	var delta = roundi(9 * (1.0 - settled))
	var active = Profile.learned(idx, sel)
	var color = GOLD if active else tone
	var alpha = 0.26 + 0.74 * settled
	var name = data[0]
	filigree(Vector2(front, 443 + delta), color, text_width(name, 30, SERIF) * 0.5 + 26, now)
	center(name, front, 442 + delta, 30, fade(CREAM, alpha), SERIF, 395, 1)
	var key = BRANCH_NAMES[sel]
	if sel in [1, 2, 3, 4]: key = BRANCH[idx][0 if sel in [1, 3] else 1] + "    /    " + ("一阶" if sel in [1, 2] else "二阶")
	center(key, front, 480 + delta, 14, fade(color, alpha), BODY, 350)
	paragraph(data[1], front, 517 + delta, 592, 18, fade(CREAM, alpha), 26, 2, 1)
	paragraph(Catalog.DETAIL[idx][sel], front, 571 + delta, 582, 15, fade(Color("d7c9d9"), alpha), 24, 2, 1)

func tree_screen():
	var idx = app.menu.stone_id
	var hero = Lib.roster[idx]
	var sel = app.menu.node
	var tone = Color(hero.accent).lerp(CREAM, 0.22)
	var age = app.menu.turn_fraction(now)
	var pulse = sin(PI * age)
	var settled = smoothstep(0.44, 0.94, age)
	var turn = app.menu.spin(now)
	ramp(Rect2(0, 85, 1152, 563), Color("210d21ae"), Color("0e091bee"), true)
	heading("从者强化", "", "返回商店" if app.menu.tree_origin == "vinci" else "返回工坊")
	var roster = Profile.account.owned
	var width = minf(128.0, 675.0 / maxi(1, roster.size()))
	for slot in roster.size():
		var j = roster[slot]
		var box = Rect2(294 + slot * width, 26, width - 3, 41)
		button("train_hero/" + str(j), box, Lib.roster[j].name, 1 if idx == j else 0, 13)
	button("materials", Rect2(974, 27, 140, 40), "素材仓库", 0, 16, "book")
	glow(ORIGIN, 306, fade(Color(hero.accent), 0.12))
	var pt = ORIGIN + Vector2(0, 3)
	draw_set_transform(pt, now * 0.048, Vector2.ONE)
	draw_texture_rect(LACE, Rect2(-132, -132, 264, 264), false, fade(tone, 0.14))
	home_transform()
	var z = [1.37, 1.43, 1.42, 1.23, 1.33, 1.36, 1.28, 1.4, 1.39][idx]
	var shift = [29, 27, 9, -17, 11, 26, 26, 22, 2][idx]
	actor(hero.id, pt + Vector2(shift, 7), z, -1, "idle", now, 0, true)
	orbit_lines(turn, tone.lerp(GOLD, 0.58), pulse)
	for j in app.menu.ORDER:
		if j == sel: continue
		var a = turn + app.menu.ORDER.find(j) * TAU / 6
		node_symbol(idx, j, spirit_point(a), tone, false, 0.0, pulse)
	var angle = turn + app.menu.ORDER.find(sel) * TAU / 6
	node_symbol(idx, sel, spirit_point(angle), tone, true, settled + 0.12 * sin(PI * smoothstep(0.69, 1.0, age)), pulse)
	spirit_detail(idx, sel, tone, settled)
	training_card(idx, sel, hero, tone, age)

func training_card(idx, sel, hero, tone, age):
	var cx = 911
	panel(Rect2(cx - 190, 139, 380, 436), Color("17121ee8"), Color("96798378"), 10)
	var count = 0
	for j in 6:
		if Profile.learned(idx, j): count += 1
	txt(hero.title, cx - 158, 177, 21, CREAM, 0, SERIF, 298)
	txt(hero.role + "    /    " + hero.passive, cx - 158, 211, 14, tone, 0, BODY, 296)
	var nodes = Catalog.TREES[idx]
	var pre = nodes[sel][4]
	var ready = Profile.ready_node(idx, sel)
	var on = Profile.learned(idx, sel)
	rule(cx - 158, 239, 316, Color("dbbd8455"))
	txt("点亮进度", cx - 158, 269, 15, SOFT)
	txt(str(count) + "  /  6", cx + 158, 269, 16, GOLD, 2)
	txt("前置天赋", cx - 158, 305, 15, SOFT)
	if pre:
		var x = cx + 158
		for i in range(pre.size() - 1, -1, -1):
			var j = pre[i]
			var label = nodes[j][0]
			var width = text_width(label, 15)
			var box = Rect2(x - width - 17, 289, width + 19, 30)
			var hot = register("node_link/" + str(j), box)
			var tint = GOLD if Profile.learned(idx, j) else tone
			txt(label, x, 305, 15, CREAM if hot else tint, 2)
			if hot: rule(x - width, 317, width, tint)
			diamond(Vector2(x - width - 11, 305), 3.6, tint)
			x -= width + 29
	else: txt("无", cx + 158, 305, 15, CREAM, 2)
	rule(cx - 158, 331, 316, Color("dbbd8455"))
	var cost = Catalog.cost(idx, sel)
	txt("所需素材", cx - 158, 352, 15, GOLD)
	txt("持有  /  需要", cx + 158, 352, 13, SOFT, 2)
	var step = 41 if cost.size() == 3 else 49
	var row = 0
	var missing = ""
	for id in cost:
		var y = (388 if cost.size() == 3 else 402) + row * step
		var box = Rect2(cx - 158, y - 19, 316, 38)
		var hot = register("materials/" + id, box)
		var have = Profile.stock(id)
		if not missing and have < cost[id]: missing = id
		ramp(box, Color("2e102413"), Color("83415b86") if hot else Color("4333465b"))
		token(id, Vector2(cx - 139, y), 32)
		txt(Lib.mats.items[id].name, cx - 113, y, 16, CREAM, 0, BODY, 126)
		txt(comma(have) + "  /  " + str(cost[id]), cx + 131, y, 16, ICE if have >= cost[id] or on else Color("ffac99"), 2, BODY, 110)
		chevron(Vector2(cx + 149, y), 5, GOLD)
		row += 1
	var region = Rect2(cx - 158, 496, 316, 47)
	if on:
		panel(region, Color("281f2aa8"), Color("c494655c"), 9)
		glyph("check", Vector2(cx - 47, 519), 0.87, GOLD)
		center("已点亮", cx + 11, 519, 18, GOLD, SERIF)
	elif not Profile.available(idx): button("grail", region, "前往圣杯商店召入", 2, 17)
	elif not Profile.vinci_open(): button("", region, "通关上篇后开启", 0, 16, "", false)
	elif idx not in Profile.account.stones: button("vinci", region, "前往购买强化石", 1, 16)
	elif not Profile.node_open(sel): button("", region, Profile.node_gate(sel), 0, 16, "", false)
	elif not ready: button("", region, "前置未点亮", 0, 17, "", false)
	elif missing: button("lack/" + missing, region, "素材不足    ·    查看来源", 2, 17)
	else: button("learn", region, "点亮天赋", 1, 19, "", age >= 0.88)
