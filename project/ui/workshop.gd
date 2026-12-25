extends "res://ui/spirit.gd"

func orbit(pos, r, col, reverse = false):
	var phase = now * (- 0.14 if reverse else 0.14)
	glow(pos, r * 1.56, fade(col, 0.17))
	ring(pos, r + 5, fade(col, 0.25))
	ring(pos, r - 4, fade(col, 0.23))
	for j in 8:
		var a = phase + j * TAU / 8
		ring(pos, r, fade(col, 0.6), 1.4, a + 0.055, a + 0.74)
		diamond(pos + Vector2.from_angle(a) * r, 3.9, col)
		if j % 2 == 0: star(pos + Vector2.from_angle(a) * r, 7 + sin(now * 2 + j) * 2, CREAM)

func mats(x, y):
	token("proof", Vector2(x, y))
	txt("英雄之证   " + str(Profile.stock("proof")), x + 23, y, 15, CREAM)
	token("fang", Vector2(x + 152, y))
	txt("龙之牙   " + str(Profile.stock("fang")), x + 176, y, 15, GOLD)

func grail_store():
	heading("圣杯商店", "S E R V A N T    /    召入从者", "返回", true)
	for slot in Catalog.SHOP_IDS.size():
		var i = Catalog.SHOP_IDS[slot]
		var h = Lib.roster[i]
		var x = 44 + slot % 4 * 270
		var y = 108 + floori(slot / 4.0) * 218
		var col = Color(h.accent)
		var mid = x + 127
		var owned = Profile.available(i)
		var cost = Catalog.PRICES[i]
		var can_buy = Profile.account.cups >= cost
		var p = Vector2(x + 69, y + 85)
		var r = Rect2(x, y, 254, 205)
		panel(r, BG, fade(col, 0.54), 12)
		ramp(Rect2(x + 2, y + 2, 250, 136), fade(col, 0.1), CLEAR, true)
		orbit(p, 54, col, i % 2 == 0)
		glow(p, 64, fade(col, 0.16))
		if owned:
			var stand = Lib.pic("combat/" + h.id + "_stand.png")
			var face_offset = [18, 15, 7, -12, 12, 13, 19, 10, 0][i]
			var z = [0.39, 0.39, 0.39, 0.39, 0.35, 0.39, 0.34, 0.37, 0.39][i]
			draw_texture_rect(stand, Rect2(p + Vector2(face_offset, 40) - Vector2(216.0, 264.0) * z, stand.get_size() * z), false)
		else:
			picture(Lib.icon(h.weapon), p, 85)
		center(h.role, x + 184, y + 36, 12, col, SERIF, 119)
		center(h.name, x + 184, y + 68, 18, CREAM, SERIF, 127)
		if owned: picture(Lib.icon(h.weapon), Vector2(x + 184, y + 100), 32)
		else:
			rule(x + 146, y + 95, 28, fade(GOLD, 0.58))
			diamond(Vector2(x + 184, y + 95), 3.7, GOLD)
			rule(x + 194, y + 95, 28, fade(GOLD, 0.58))
		center(h.weaponName, x + 184, y + 129 if owned else y + 120, 13, col, BODY, 121)
		rule(x + 20, y + 144, 214, fade(col, 0.33))
		var bar = Rect2(x + 16, y + 155, 222, 38)
		if owned: button("deploy/" + str(i), bar, "已召入    ·    选人", 3, 15, "check")
		else:
			button("recruit/" + str(i), bar, "召入    × " + str(cost), 1 if can_buy else 0, 16, "", can_buy)
			picture(Lib.pic("ui/cup.png"), Vector2(x + 62, y + 174), 21)
			if not can_buy: padlock(Vector2(x + 212, y + 174), 0.82)
	txt("玛修初始加入。击败首领或完成作战任务可获得圣杯，召入其他从者。", 49, 578, 15, SOFT)
	button("vinci", Rect2(794, 552, 313, 48), "强化石商店", 2, 17)
	if not Profile.vinci_open(): lock_seal(Vector2(1059, 576), 32, Vector2(64, 28))

func combo_sheet():
	heading("礼装组合", "R E S O N A N C E", "返回")
	txt("同时持有即生效    ·    不占融合次数", 1098, 50, 15, GOLD, 2)
	for i in Catalog.PAIRS.size():
		var a = Catalog.PAIRS[i]
		var x = 52 + i % 2 * 533
		var y = 111 + floori(i * 0.5) * 168
		var r = Rect2(x, y, 515, 150)
		panel(r, BG, BORDER, 11)
		var p = Vector2(x + 88, y + 71)
		orbit(p, 58, GOLD if i % 2 else ICE, i % 2 == 0)
		picture(Lib.icon(a[0]), p + Vector2(-22, -13), 69)
		picture(Lib.icon(a[1]), p + Vector2(24, 18), 62)
		star(p, 12, CREAM)
		txt(a[2], x + 171, y + 34, 21, GOLD, 0, SERIF)
		txt(Lib.by_id[a[0]].name + "  ＋  " + Lib.by_id[a[1]].name, x + 171, y + 66, 15, CREAM, 0, BODY, 326)
		var notes = []
		var short = {"arm_great": "双手剑", "twins": "双刀", "ward": "花盾", "banner": "龙旗"}
		for side in 2:
			var names = Lib.covered_by(a[side], Profile.account.owned)
			if names: notes.append("、".join(names) + "替代" + short.get(a[side], Lib.by_id[a[side]].name))
		paragraph(a[3] + ("\n" + "，".join(notes) + "。" if notes else ""), x + 171, y + 96, 318, 14, SOFT, 19, 2)

func stone_store():
	workshop_header(true)
	var idx = app.menu.stone_id
	var roster = Profile.account.owned
	var rows = ceili(roster.size() / 3.0)
	var height = 76 if rows == 3 else (101 if rows == 2 else 134)
	var spacing = height + 7
	var grid_top = 230 - (spacing * rows - 7) * 0.5
	for slot in roster.size():
		var i = roster[slot]
		var h = Lib.roster[i]
		var x = 822 + slot % 3 * 95 + 47.5 * (3 - mini(3, roster.size() - floori(slot / 3.0) * 3))
		var y = grid_top + floori(slot / 3.0) * spacing
		var r = Rect2(x, y, 90, height)
		var hot = register("stone_id/" + str(i), r)
		var active = i == idx
		panel(r, WINE if active else Color("432235a0"), GOLD if active else (BORDER if hot else Color("754752")), 7)
		var face = minf(78, height - 31)
		picture(Lib.portrait(h.id), Vector2(x + 45, y + (height - 23) * 0.5), face)
		center(h.name, x + 45, y + height - 15, 14, CREAM, SERIF, 85)
		if i in Profile.account.stones: diamond(Vector2(x + 74, y + 16), 4.5, GOLD)
	if rows == 1: center("已召入的从者", 965, 333, 15, SOFT)
	rule(831, 359, 268, Color("eac28778"))
	var chosen = Lib.roster[idx]
	var col = Color(chosen.accent).lerp(ICE, 0.28)
	var pos = Vector2(876, 425)
	orbit(pos, 39, col)
	var p = pos + Vector2(0, 2.5 * sin(now * 1.8))
	for side in [-1, 1]:
		var edge = p + Vector2(25 * side, 3)
		var tip = p + Vector2(14 * side, -28)
		var top = p - Vector2(0, 43)
		var bottom = p + Vector2(0, 45)
		var seam = p - Vector2(0, 8)
		plate([edge, tip, top, seam], fade(col, 0.41 if side < 0 else 0.71), col)
		plate([edge, seam, bottom], fade(col, 0.21 if side < 0 else 0.38), col)
		plate([p + Vector2(0, 27), edge, bottom], fade(CREAM, 0.17), col)
	glow(p, 63, fade(col, 0.45))
	picture(Lib.icon(chosen.weapon), p, 42)
	star(p + Vector2(-16, -28), 9 + 3 * sin(now * 3), CREAM)
	txt(chosen.name, 936, 400, 17, CREAM, 0, SERIF, 158)
	txt("专属强化石", 936, 426, 16, GOLD, 0, SERIF)
	txt("本篇可学 %d / 6" % [0, 3, 5, 6][Profile.account.parts], 936, 452, 14, SOFT)
	var action_area = app.workshop.STONE_ACTION
	if idx in Profile.account.stones:
		button("talents", action_area, "从者强化", 1, 18)
	else:
		var funds = Profile.account.qp >= Catalog.STONE[idx]
		button("stone", action_area, "购买    " + comma(Catalog.STONE[idx]) + " QP", 1, 17, "", funds)
		if not funds: padlock(Vector2(861, 507), 0.85)
	var reset = Profile.testing and idx in Profile.account.stones
	button("materials", Rect2(828, 549, 130 if reset else 274, 47), "素材仓库", 0, 16, "book")
	if reset: button("test_tree", Rect2(967, 549, 135, 47), "测试 · 重置此树", 3, 14)
