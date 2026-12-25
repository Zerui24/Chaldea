extends "res://ui/workshop_rows.gd"

var rows = []

func _draw():
	for row in rows:
		match row.kind:
			"book", "owned", "inspect": item_row(row)
			"perk", "grail", "achievement", "link": dock_row(row)
			"stock": stock_item(row)
			"enemy": enemy_row(row)
			"report": report_row(row)
			"album": album_row(row)
			"shelf": shelf_row(row)

func item_row(row):
	var r = row.r
	var id = row.id
	var it = Lib.by_id[id]
	var col = point_color(it)
	var x = r.position.x
	var y = r.position.y
	panel(r, Color("3c233a") if row.hot else Color("201526fa"), fade(col, 0.76 if row.hot else 0.32), 9)
	if row.recipe:
		var info = Lib.recipes[id]
		item_icon(id, Vector2(x + 43, y + 46), 60, now)
		item_icon(info[0], Vector2(x + 80, y + 85), 45, now)
		txt(info[1], x + 125, y + 26, 19, GOLD, 0, SERIF)
		txt(it.name + " Lv.6  ＋  " + Lib.by_id[info[0]].name + " Lv.4", x + 125, y + 56, 14, CREAM, 0, BODY, r.size.x - 147)
		paragraph(info[2], x + 125, y + 85, r.size.x - 142, 14, SOFT, 18, 2)
		return
	var n = row.n
	var size = 63 if r.size.x >= 440 else 49
	var off = size + 41
	item_icon(id, Vector2(x + size * 0.5 + 18, y + r.size.y * 0.48), size, now)
	var text_w = r.size.x - off - 17
	txt((it.owner_name + " · " if id in Lib.weapons.masters and row.kind == "book" else "") + it.name, x + off, y + 22, 17, CREAM, 0, SERIF, text_w - 110)
	var label = "被动" if it.type == 1 else "攻击"
	if it.type == 2: label = "补给"
	if id in Lib.weapons.masters: label = "专武"
	txt(label + "  Lv." + str(n), r.end.x - 16, y + 22, 13, col, 2)
	paragraph(it.desc[n - 1], x + off, y + 50, text_w, 14, PALE, 20, 3)
	var extra = ""
	if it.type == 0: extra = it.recipe
	if row.kind != "book":
		var s = app.s
		if s.evolved(id): extra = Lib.recipes[id][1] + "   ·   已融合"
		elif it.type == 0:
			var mate = Lib.recipes[id][0]
			extra = "融合   " + Lib.by_id[mate].name + "  " + str(s.gear[mate]) + "/4   ·   " + Lib.recipes[id][1]
		elif it.type == 1:
			var matches = []
			for key in Lib.recipes:
				if s.gear.has(key) and key not in s.hero.covers and Lib.recipes[key][0] == id: matches.append(Lib.by_id[key].name)
			if matches: extra = "搭配   " + "、".join(matches)
	if extra: txt(extra, x + off, r.end.y - 19, 13, fade(col, 0.9), 0, BODY, text_w)

func enemy_row(row):
	var entry = Lib.archive[row.id]
	var r = row.r
	var col = [ICE, Color("e3adff"), GOLD][row.category]
	var x = r.position.x
	var y = r.position.y
	panel(r, Color("572238") if row.selected else (Color("382036") if row.hot else Color("1e1424")), GOLD if row.selected else Color("694750"), 7)
	txt(entry.no, x + 14, y + 25, 12, col)
	txt(entry.short, x + 47, y + 24, 16, CREAM, 0, BODY, r.size.x - 181)
	txt(Lib.stage(int(entry.stage)), r.end.x - 18, y + 25, 13, SOFT, 2, BODY, 116)

func report_row(row):
	var r = row.r
	var col = GOLD if row.id == "np" else point_color(Lib.by_id[row.id])
	panel(r, Color("211426f2"), Color("6c494950"), 7)
	var pos = r.position + Vector2(32, 29)
	if row.id == "np": star(pos, 19, GOLD)
	else: picture(Lib.icon(row.id), pos, 46)
	txt(row.label, r.position.x + 74, pos.y - 1, 16, CREAM, 0, SERIF, 205)
	bar(Rect2(r.position.x + 295, pos.y - 5, r.size.x - 560, 10), row.scale, col, Color("453042"))
	txt(comma(roundi(row.value)), r.end.x - 135, pos.y - 2, 16, CREAM, 2)
	txt("%.1f%%" % row.pct, r.end.x - 23, pos.y - 2, 15, col, 2)

func album_row(row):
	var r = row.r
	var mid = r.get_center()
	var it = Lib.essence_by_id[row.id]
	var col = Color("d2b2ff")
	var trim = (GOLD if row.hot else fade(col, 0.51)) if row.n else Color("55404d")
	panel(r, Color("3e263f") if row.hot else BG, trim, 9)
	txt("%03d" % row.number, r.position.x + 8, r.position.y + 14, 11, SOFT)
	var pos = mid - Vector2(0, 12)
	if row.n:
		var image = Lib.collectible(row.id, true)
		var h = 181.0 if row.hot else 171.0
		var size = Vector2(h * 300.0 / 513.0, h)
		var rect = Rect2((pos - size * 0.5).round(), size.round())
		glow(pos, 105, fade(col, 0.38 if row.hot else 0.18))
		if image: draw_texture_rect(image, rect, false)
		draw_rect(rect.grow(1), Color("eba9ff"), false, 1)
		for corner in [rect.position, rect.end, Vector2(rect.end.x, rect.position.y), Vector2(rect.position.x, rect.end.y)]:
			diamond(corner, 4, ICE if corner.x > mid.x else GOLD)
			diamond(corner, 2, Color.WHITE)
		txt("×" + str(row.n), r.end.x - 5, r.position.y + 14, 11, ICE, 2, BODY, 24)
		center(it.name, mid.x, r.end.y - 18, 15, CREAM, SERIF, 146)
	else:
		lock_seal(pos, 46, Vector2(98, 112), Color("cfbca8"))
		center("未收藏", mid.x, r.end.y - 18, 14, SOFT)

func shelf_row(row):
	var r = row.r
	var mid = r.get_center()
	var hue = GOLD if row.active or row.hot else ICE if row.used else SOFT
	panel(r, Color("573044") if row.active else Color("382039") if row.hot else BG, fade(hue, 1.0 if row.hot or row.used else 0.31), 8, 2 if row.active else 1)
	var pic = Lib.collectible(row.id, true)
	var h = 151 if row.hot else 146
	var size = Vector2(h * pic.get_width() / float(pic.get_height()), h)
	var art = Rect2((mid - Vector2(0, 11) - size * 0.5).round(), size.round())
	glow(art.get_center(), 95, fade(hue, 0.36 if row.used else 0.17))
	draw_texture_rect(pic, art, false)
	draw_rect(art.grow(1), hue, false, 1)
	for p in [art.position, art.end, Vector2(art.position.x, art.end.y), Vector2(art.end.x, art.position.y)]: diamond(p, 3.0, hue)
	if row.used:
		var badge = Rect2(r.position + Vector2(5, 6), Vector2(47, 20))
		panel(badge, Color("68324a") if row.active else Color("1a3556"), hue, 5)
		center("已放 " + str(row.used), badge.get_center().x, badge.get_center().y, 12, CREAM)
	if row.owned > 1:
		var badge = Rect2(r.end - Vector2(44, 55), Vector2(38, 20))
		panel(badge, Color("1a1125ed"), fade(GOLD, 0.7), 5)
		center("×" + str(row.owned), badge.get_center().x, badge.get_center().y, 12, ICE, BODY, 34)
	center(Lib.essence_by_id[row.id].name, mid.x, r.end.y - 16, 14, CREAM, SERIF, 118)
