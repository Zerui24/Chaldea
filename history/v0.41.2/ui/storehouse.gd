extends "res://ui/workshop.gd"

func storehouse():
	var selected = app.menu.material
	var db = Lib.mats
	var info = db.items[selected]
	heading("素材仓库", "M A T E R I A L S    /    第一部")
	var owned = 0
	var active_count = 0
	for id in db.items:
		if db.items[id].get("pending", false): continue
		active_count += 1
		if Profile.stock(id): owned += 1
	txt("已持有   %d  /  %d  种" % [owned, active_count], 1102, 49, 16, GOLD, 2)
	ramp(Rect2(15, 90, 610, 527), Color("0d081122"), Color("150d1d90"))
	var n = 0
	for id in db.items:
		var m = db.items[id]
		var r = Rect2(42 + (n % 5) * 114, 101 + floori(n / 5.0) * 84, 113, 83)
		var hot = register("materials/" + id, r)
		var active = id == selected
		var count = Profile.stock(id)
		var pending = m.get("pending", false)
		var c = r.position + Vector2(36, 26)
		var accent = METAL[int(m.grade)]
		if hot or active:
			glow(c, 60, fade(accent, 0.28 if active else 0.16))
			var a = r.position + Vector2(56, 79)
			ramp(Rect2(a - Vector2(40, 0), Vector2(40, 1)), CLEAR, accent)
			ramp(Rect2(a, Vector2(40, 1)), accent, CLEAR)
			if active: diamond(a, 2.75, accent)
		token(id, c, 44 if active or hot else 41)
		var number = "待开放" if pending else "×" + comma(count)
		txt(number, r.end.x - 4, c.y + 4, 12 if pending or count >= 1000 else 14, CREAM if count else SOFT, 2, BODY, 47, 3)
		center(m.name, r.get_center().x, r.position.y + 65, 14, GOLD if active else CREAM if count or hot else SOFT, SERIF, 108, 2)
		n += 1
	var back_to_tree = app.menu.stock_origin == "talents"
	var back_cmd = "tree_return" if back_to_tree else "strengthen"
	var last = Rect2(300, 539, 285, 48)
	button(back_cmd, last, "返回天赋" if back_to_tree else "从者强化", 2, 17, "sword")
	panel(Rect2(626, 109, 479, 489), BG, BORDER, 11)
	var pos = Vector2(702, 186)
	token(selected, pos, 94)
	txt(info.name, 788, 163, 24, CREAM, 0, SERIF, 295)
	txt("持有   " + comma(Profile.stock(selected)), 788, 205, 16, GOLD, 0, BODY, 205)
	txt(["铜素材", "银素材", "金素材"][int(info.grade)], 1071, 205, 14, METAL[int(info.grade)], 2)
	rule(656, 260, 417, Color("96607399"))
	var users = []
	for idx in Profile.account.owned:
		for j in Catalog.TREES[idx].size():
			if selected in Catalog.cost(idx, j):
				users.append(Lib.roster[idx].name)
				break
	if info.get("pending", false):
		txt("掉落来源", 657, 286, 15, SOFT)
		txt(info.family, 1068, 286, 16, CREAM, 2)
		center("待开放", 866, 418, 23, GOLD, SERIF)
		center("当前天赋无需此素材", 866, 460, 15, SOFT)
		return
	txt("强化用途", 657, 286, 15, SOFT)
	txt("、".join(users) if users else "已召入从者暂不需要", 1068, 286, 16, CREAM, 2, BODY, 314)
	txt("掉落地点", 657, 321, 15, GOLD)
	txt("选中地点前往对应篇章", 1069, 321, 13, SOFT, 2)
	var y = 343
	var focus_stage = -1
	for stage in db.locations[selected]:
		var part = floori(stage / 3.0)
		var playable = Profile.playable(part)
		var b = Rect2(650, y, 431, 39)
		var hover_here = register("farm/" + str(stage), b)
		if hover_here: focus_stage = stage
		panel(b, Color("492438") if hover_here else Color("291b2d"), GOLD if hover_here else Color("563d50"), 6)
		txt(Catalog.PARTS[part][0], 665, y + 19, 13, ICE if playable else SOFT)
		txt(Lib.stage(stage), 717, y + 19, 15, CREAM, 0, BODY, 130)
		txt(source_species(selected, stage), 1040, y + 19, 14, GOLD, 2, BODY, 192)
		if playable: chevron(Vector2(1062, y + 19), 5, GOLD)
		else: padlock(Vector2(1060, y + 19), 0.7)
		y += 44
	var extra = ""
	if selected == "proof": extra = "讨伐精英、首领与补给也可获得"
	elif selected == "fang": extra = "首领与宝物库来客也可提供"
	elif selected == "dust": extra = "魔神柱每次击破独立判定"
	elif not info.normal or info.grade == 2:
		for reward in Catalog.ACHIEVEMENTS:
			if not selected in reward[4]: continue
			var state = "已领" if reward[0] in Profile.account.claimed else "可领" if reward[0] in Profile.account.unlocked else "奖励"
			extra = "杀敌成就「%s」  %s  ·  %s ×%d" % [reward[1], reward[2], state, reward[4][selected]]
			break
	if db.locations[selected].size() <= 3 and db.examples[selected]:
		var options = db.examples[selected]
		if focus_stage >= 0:
			var local = []
			for index in options:
				if int(Lib.archive[index].stage) == focus_stage: local.append(index)
			if local: options = local
		var example = options[floori(now / 4.0) % options.size()]
		specimen(selected, example, y + 8, 555 if extra else 578)
	elif selected == "proof":
		extra = "普通  " + db.rate_label(int(info.normal)) + "    ·    " + extra
	if extra: txt(extra, 654, 575, 13, SOFT, 0, BODY, 425)

func source_species(id, stage):
	if id == "proof": return {1: "法国士兵", 2: "罗马士兵", 3: "海盗", 5: "凯尔特兵", 8: "法国士兵、海盗"}.get(stage, "士兵")
	if id == "dust": return "拉赫穆、魔神柱" if stage == 8 else "拉赫穆"
	if id == "gear": return "机械化步兵" if stage == 5 else ("机械兵" if stage == 8 else "机械兵、自动人偶")
	if id == "fang": return "龙牙兵" if stage == 0 else "双足飞龙"
	if id == "seed": return "狼人" if stage == 1 else "亚马逊人"
	var m = Lib.mats.items[id]
	if not m.normal and m.elite:
		var n = 0
		for spawn in Lib.route[stage].elite:
			if Lib.mats.by_enemy.get(int(spawn[2]), "") == id: n += 1
		if n: return "%s  ×%d" % [m.family, n]
	return m.family

func specimen(id, idx, top, bottom):
	var entry = Lib.archive[idx]
	var m = Lib.mats.items[id]
	var frame = Rect2(652, top, 426, bottom - top)
	var bg = Lib.pic("maps/%d.png" % int(entry.stage))
	var src = bg.get_size()
	var tile = Vector2(minf(src.x, 635.0), minf(src.y, frame.size.y * 1.49))
	draw_texture_rect_region(bg, frame, Rect2((src - tile) * 0.5, tile), Color("aaa4bf"))
	ramp(frame, Color("120d1efb"), Color("1b102135"))
	rule(652, top, 426, fade(m.color, 0.59))
	rule(652, bottom, 426, fade(m.color, 0.28))
	var center_y = frame.get_center().y
	var mob_id = int(entry.get("id", 0))
	var art = Lib.enemies[mob_id]
	var cap = minf(frame.size.y - 15, 127)
	var e = {"id": mob_id, "art": art, "k": int(entry.roles[0]), "boss": false, "feet": 0, "face": -1,
		"walking": true, "walk": fposmod(now * (art.fps if art else 22), 12 if art else 24), "scale": cap / 66.0}
	var spot = Vector2(982, center_y)
	if art:
		e.scale = minf(1.35, cap / maxf(10, art.get("sole", 110) - art.top))
		spot.y += minf(cap, (art.get("sole", 110) - art.top) * e.scale) * 0.5
	ellipse(Vector2(982, center_y + cap * 0.45), 37, 6, Color("12091bc1"))
	unit_sprite(e, spot)
	txt(entry.short, 673, center_y - 15, 18, CREAM, 0, SERIF, 205, 3)
	var odds = []
	if m.normal: odds.append("普通  " + Lib.mats.rate_label(int(m.normal)))
	if m.elite: odds.append("精英  " + Lib.mats.rate_label(int(m.elite)))
	txt("    ".join(odds), 673, center_y + 18, 14, GOLD, 0, BODY, 221, 3)
