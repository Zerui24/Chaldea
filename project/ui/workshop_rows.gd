extends "res://ui/controls.gd"

const EXTRA_PERKS = [
	preload("res://ui/perks/repair.svg.png"), preload("res://ui/perks/healing.svg.png"),
	preload("res://ui/perks/circuit.svg.png"), preload("res://ui/perks/reach.svg.png"),
	preload("res://ui/perks/skip.svg.png"), preload("res://ui/perks/ban.svg.png")]

func dock_row(row):
	var i = row.i
	var r = row.r
	var y = r.position.y
	var color = Color("95664f") if row.available else Color("664553")
	panel(r, Color("492238") if row.hot else BG, GOLD if row.hot else color, 9)
	match row.kind:
		"perk": perk_row(i, y, row)
		"grail": grail_row(i, y, row)
		"achievement": medal_row(i, y, row)
		"link": pair_row(i, y)

func price_badge(r, label, enabled, hot, icon = ""):
	var col = GOLD if enabled else SOFT
	panel(r, Color("903449") if hot else (Color("65213d") if enabled else Color("302131")), fade(col, 0.72 if hot else 0.37), 6)
	if icon:
		picture(Lib.pic("ui/" + icon + ".png"), r.position + Vector2(19, r.size.y * 0.5), 23)
		r.position.x += 24
		r.size.x -= 24
	center(label, r.get_center().x, r.get_center().y - 1, 15, col, BODY, r.size.x - 6)

func perk_row(i, y, row):
	var data = Lib.perks[i]
	var n = Profile.account.levels[i]
	var cap = int(data[1])
	var full = n >= cap
	var pic = Lib.pic("upgrades/perk-%d.png" % (i + 1)) if i < 9 else EXTRA_PERKS[i - 9]
	picture(pic, Vector2(45, y + 44), 58)
	txt(data[0], 90, y + 20, 18, CREAM, 0, SERIF)
	txt("Lv. %d / %d" % [n, cap], 426, y + 20, 13, GOLD, 2)
	var base = data[3] + "   +" + fmt(n * data[2]) + data[4]
	var diff = "     →   +" + fmt((n + 1) * data[2]) + data[4] if not full else ""
	txt(base + diff, 90, y + 46, 14, ICE if i == 9 else PALE, 0, BODY, 216)
	for j in cap:
		var w = 201.0 / cap
		panel(Rect2(90 + w * j, y + 67, w - 3, 5), GOLD if j < n else Color("523549"), CLEAR, 2)
	if full:
		glyph("check", Vector2(337, y + 55), 0.72, GOLD)
		center("已满级", 383, y + 55, 15, GOLD)
	else:
		price_badge(Rect2(311, y + 38, 119, 36), comma(Lib.cfg.prices[n]) + " QP", row.available, row.hot, "qp")

func grail_row(i, y, row):
	var h = Lib.roster[i]
	var col = Color(h.accent)
	var owned = Profile.available(i)
	var p = Vector2(56, y + 53)
	glow(p, 55, fade(col, 0.17))
	draw_arc(p, 39, 0, TAU, 64, fade(col, 0.62), 1.1, true)
	for j in 4: diamond(p + Vector2.from_angle(PI * 0.5 * j + now * 0.22) * 39, 2.6, GOLD)
	if owned:
		picture(Lib.portrait(h.id), p, 68)
	else: picture(Lib.icon(h.weapon), p, 67)
	txt(h.role, 116, y + 21, 13, col, 0, SERIF, 156)
	txt(h.name, 116, y + 48, 19, CREAM, 0, SERIF, 182)
	txt(h.weaponName, 116, y + 78, 14, PALE, 0, BODY, 175)
	if owned:
		price_badge(Rect2(301, y + 32, 127, 42), "已召入 · 选人", true, row.hot)
	else:
		var price = Catalog.PRICES[i]
		price_badge(Rect2(301, y + 32, 127, 42), "召入  ×" + str(price), row.available, row.hot, "cup")
		if not row.available: center("还差 %d 圣杯" % (price - Profile.account.cups), 364, y + 87, 12, SOFT)

func medal_row(i, y, row):
	var a = Profile.account
	var data = Catalog.ACHIEVEMENTS[i]
	var unlocked = data[0] in a.unlocked
	var supplement = data[0] in a.topups
	var col = GOLD if unlocked else SOFT
	var p = Vector2(42, y + 36)
	if row.available: glow(p, 42, Color("ffbf6049"))
	picture(Lib.icon(data[3]), p, 53, Color.WHITE if unlocked else Color("928691"))
	txt(data[1], 84, y + 21, 17, col, 0, SERIF, 181)
	txt(data[2], 84, y + 47, 14, PALE, 0, BODY, 339)
	if data.size() >= 8:
		var value = mini(a[data[6]], data[7])
		var completion = 1.0 if unlocked else float(value) / data[7]
		var number = comma(value) + " / " + comma(data[7])
		txt("达成" if unlocked else number, 425, y + 21, 13, ICE if unlocked else SOFT, 2, BODY, 150)
		bar(Rect2(84, y + 62, 340, 3), completion, ICE if unlocked else GOLD, Color("55374a"))
	else: rule(84, y + 62, 340, Color("674357"))
	var pay = Profile.prize(i)
	var j = 0
	for id in pay.items:
		var pos = Vector2(35 + 79 * j, y + 88)
		token(id, pos, 27)
		txt("×" + str(pay.items[id]), pos.x + 19, y + 88, 14, CREAM, 0, BODY, 49)
		j += 1
	picture(Lib.pic("ui/qp.png"), Vector2(210, y + 88), 24)
	txt(comma(pay.qp) + " QP", 228, y + 88, 14, GOLD, 0, BODY, 88)
	if row.available:
		price_badge(Rect2(326, y + 72, 99, 33), "补领" if supplement else "领取", true, row.hot)
	elif unlocked:
		glyph("check", Vector2(345, y + 89), 0.74, GOLD)
		txt("已领取", 363, y + 88, 14, SOFT)
	else:
		padlock(Vector2(345, y + 89), 0.67)
		txt("未达成", 363, y + 88, 14, SOFT)

func pair_row(i, y):
	var a = Catalog.PAIRS[i]
	var p = Vector2(66, y + 71)
	glow(p, 56, fade(GOLD if i % 2 else ICE, 0.16))
	picture(Lib.icon(a[0]), p + Vector2(-18, -14), 57)
	picture(Lib.icon(a[1]), p + Vector2(20, 18), 54)
	star(p, 9, CREAM)
	txt(a[2], 134, y + 24, 19, GOLD, 0, SERIF)
	txt(("双手剑或长棍" if a[0] == "arm_great" else Lib.by_id[a[0]].name) + "  ＋  " + Lib.by_id[a[1]].name, 134, y + 51, 15, CREAM, 0, BODY, 299)
	var notes = []
	var short = {"arm_great": "双手剑", "twins": "双刀", "ward": "花盾", "banner": "龙旗"}
	for side in 2:
		var names = Lib.covered_by(a[side], range(Lib.roster.size()))
		if names: notes.append("、".join(names) + "替代" + short.get(a[side], Lib.by_id[a[side]].name))
	paragraph(a[3] + ("\n" + "，".join(notes) + "。" if notes else ""), 134, y + 78, 293, 14, SOFT, 18, 3)

func stock_item(row):
	var r = row.r
	var item = Lib.mats.items[row.id]
	var color = METAL[int(item.grade)]
	var count = Profile.stock(row.id)
	var p = r.get_center()
	if row.selected or row.hot:
		panel(r, Color("4a293b") if row.selected else BTN, fade(color, 0.79), 6)
		glow(p - Vector2(0, 5), 38, fade(color, 0.16))
	token(row.id, p - Vector2(15, 10), 35)
	var pending = item.get("pending", false)
	txt("待开放" if pending else "×" + comma(count), r.end.x - 4, p.y - 9, 12, CREAM if count else SOFT, 2, BODY, 44, 2)
	center(item.name, p.x, p.y + 19, 13, color if row.selected else (CREAM if count or row.hot else SOFT), SERIF, r.size.x - 5)
