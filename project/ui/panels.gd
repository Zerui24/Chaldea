extends "res://ui/rewards.gd"

func inventory(s, y):
	for k in 2:
		var slots = s.slots[k]
		var x = 77 + k * 505
		panel(Rect2(x, y, 493, 70), Color("2a1222e4"), Color("a77955bb"), 9)
		txt(("被动" if k else "攻击"), x + 21, y + 21, 16, ICE if k else GOLD, 0, SERIF)
		center("%d / %d" % [slots.size(), s.SLOT_CAP] if k else "%d/%d +1" % [slots.size(), s.SLOT_CAP], x + 37, y + 47, 14, SOFT)
		for i in range(0 if k else -1, s.SLOT_CAP):
			var pt = Vector2(x + (117 + i * 80 if k else 177 + i * 68), y + 35)
			var id = s.weapon_slot if i < 0 else (slots[i] if i < slots.size() else "")
			if i < 0:
				panel(Rect2(pt - Vector2(30, 32), Vector2(60, 64)), Color("503044"), GOLD, 6)
				line(pt + Vector2(34, -23), pt + Vector2(34, 23), GOLD)
			var color = point_color(Lib.by_id[id]) if id else Color("765767")
			if id: draw_texture_rect(CASES[int(Lib.by_id[id].rarity)], Rect2(pt - Vector2(31, 40), Vector2(62, 80)), false)
			if not id:
				center("＋", pt.x, pt.y, 16, Color("806580"))
				continue
			picture(Lib.icon(id), pt, 34)
			draw_circle(pt + Vector2(18, 17), 10, Color("140e1ce8"))
			center(str(s.gear[id]), pt.x + 18, pt.y + 16, 13, color)
			if s.evolved(id): star(pt - Vector2(20, 18), 8, GOLD)

func pause_screen(s):
	curtain(0.89)
	glow(MID, 497, Color("79335554"))
	draw_set_transform(MID, now * 0.016)
	draw_texture_rect(CREST, Rect2(-454, -454, 908, 908), false, Color("ffcf7e12"))
	home_transform()
	var title = Lib.drill_for(s.hero, s.variant).title if s.variant >= 0 else ("灵子转移中" if s.shift else (s.boss.info.name if s.boss else "第一部    /    " + Lib.stage(s.sector)))
	txt("暂停", 77, 54, 30, CREAM, 0, SERIF)
	txt(title + "    /    " + clock(s.story()), 182, 60, 18, GOLD, 0, SERIF, 558)
	txt(s.hero.title + "   ·   Lv. " + str(s.level), 1075, 59, 17, CREAM, 2)
	rule(77, 87, 998, Color("f7d78d55"))
	var stats = [["攻击力", fmt(s.p.atk)], [s.hero.passive, "+" + fmt(s.bonus()) + "%"], ["间隔", fmt(s.p.delay) + " 秒"], ["移速", fmt(s.p.speed)], ["暴击率", fmt(s.p.crit) + "%"], ["防御力", "+" + fmt(s.p.def * 100) + "%"], ["NP / 轮", fmt(s.p.charge * s.p.delay)], ["承伤", "×" + fmt(s.p.risk / (1 + s.p.def))]]
	for j in stats.size():
		var x = 136 + j * 126
		center(stats[j][0], x, 108, 13, SOFT, BODY, 120)
		center(stats[j][1], x, 134, 18, GOLD, SERIF)
	inventory(s, 163)
	if s.pairs:
		var names = []
		for key in s.pairs: names.append(Catalog.PAIRS[key][2])
		txt("共鸣   " + "   /   ".join(names), 83, 255, 14, ICE, 0, BODY, 964)
	var area_top = 274 if s.pairs else 249
	if s.orders.tasks:
		paused_tasks(s, area_top)
		area_top += 56
	var list_bottom = 498 if s.spoils.bag else 529
	equipment_rows(s.equipped(), Rect2(77, area_top, 998, list_bottom - area_top), "owned")
	if s.spoils.bag: material_line(s, 527)
	button("resume", Rect2(77, 557, 252, 50), "继续战斗", 1, 19, "play")
	button("end_drill" if s.variant >= 0 else "retreat", Rect2(346, 557, 262, 50), "结束演练" if s.variant >= 0 else "撤退并结算", 0, 16)
	button("speed", Rect2(625, 557, 211, 50), "倍速    " + str(s.speed) + "×", 0)
	button("settings", Rect2(853, 557, 222, 50), "设置", 0, 16, "gear")

func damage_rows(s):
	var ids = s.dealt.keys()
	ids.sort_custom(func(a, b): return s.dealt[a] > s.dealt[b])
	var total = 0.0
	for id in ids: total += s.dealt[id]
	var rows = []
	for id in ids:
		var label = s.hero.np if id == "np" else Lib.by_id[id].name
		rows.append({"kind": "report", "id": id, "label": label, "value": s.dealt[id],
			"scale": s.dealt[id] / maxf(0.001, s.dealt[ids[0]]), "pct": 100 * s.dealt[id] / maxf(0.001, total)})
	return rows

func report(s):
	curtain(0.91)
	heading("伤害明细", "B A T T L E    /    R E P O R T", "返回结算")
	var rows = damage_rows(s)
	if rows:
		var total = 0
		for item in rows: total += item.value
		txt("总伤害   " + comma(round(total)), 95, 119, 18, GOLD, 0, SERIF)
		txt("每秒伤害   " + comma(round(total / maxf(s.t, 0.01))), 1060, 119, 15, CREAM, 2)
		new_list(Rect2(95, 153, 962, 370), rows.size() * 65 - 7)
		for i in rows.size():
			var top = i * 65 - round(app.scroll)
			if top > 370 or top < -58: continue
			rows[i].r = Rect2(0, top, 962, 58)
			book.rows.append(rows[i])
	else: center("暂无伤害记录", 576, 320, 21, SOFT, SERIF)
	button("home", Rect2(97, 559, 215, 46), "返回标题", 0, 17)
	button("start", Rect2(829, 559, 229, 46), "再次出击", 1, 17, "sword")

func results(s):
	var win = s.outcome == "win"
	curtain(0.88)
	glow(Vector2(576, 83), 385, Color("f8ae4639") if win else Color("8e254535"))
	var title = (("第一部人理修复" if s.part == 2 else Catalog.PARTS[s.part][0] + "作战完成") if win else ("灵基消散" if s.outcome == "lost" else "作战超时" if s.outcome == "timeout" else "作战撤退"))
	center("第一部   /   " + Catalog.PARTS[s.part][0] + "   /   " + Lib.stage(s.sector) + "     ·     " + clock(s.story()), 576, 41, 15, GOLD)
	center(title, 576, 88, 36, CREAM, SERIF)
	var caption = "击破 " + comma(s.kill) + "    ·    Lv. " + str(s.level) + "    ·    宝具 " + str(s.casts) + " 次    ·    宝箱 " + str(s.chest_count) + "    ·    融合 " + str(s.fused.size()) + "    ·    首领 " + str(s.cleared) + " / 3    ·    圣杯 +" + str(s.cups)
	if s.orders.tasks: caption += "   ·   任务 %d / 3" % s.orders.total
	if s.medals: caption += "    ·    成就 +" + str(s.medals)
	center(caption, 576, 136, 16, PALE, BODY, 1002)
	panel(Rect2(77, 169, 424, 264), BG, BORDER, 11)
	panel(Rect2(515, 169, 560, 264), BG, BORDER, 11)
	txt("本局收益", 102, 198, 19, CREAM, 0, SERIF)
	txt("有效伤害占比", 540, 198, 19, CREAM, 0, SERIF)
	txt("TOP  5", 1044, 199, 12, GOLD, 2)
	var reward = floori((s.story() + 1e-07) / 60) * 100
	var base = s.bounty + s.jars * 5 + reward + (800 if win else 0)
	var golden = floori(base * 0.1 * s.levels[8] + 1e-07)
	var gear = s.result - s.pile_qp - base - golden
	var rows = [["击破与罐子", s.bounty + s.jars * 5], ["生存奖励", reward], ["通关奖励", 800 if win else 0], ["黄金律", golden], ["礼装加成", gear], ["升级奖励", s.pile_qp]]
	for j in rows.size():
		txt(rows[j][0], 103, 231 + 24 * j, 14, SOFT)
		txt(comma(rows[j][1]), 469, 231 + 24 * j, 15, CREAM, 2)
	rule(103, 375, 367, BORDER)
	picture(Lib.pic("ui/qp.png"), Vector2(120, 402), 31)
	txt("入账", 151, 401, 16, GOLD)
	txt("+" + comma(s.result) + " QP", 468, 400, 21, GOLD, 2, SERIF)
	var data = damage_rows(s)
	if not data: center("暂无伤害记录", 795, 310, 16, SOFT)
	for i in mini(data.size(), 5):
		var record = data[i]
		var y = 238 + i * 39
		if record.id == "np": star(Vector2(556, y), 15, GOLD)
		else: picture(Lib.icon(record.id), Vector2(556, y), 35)
		txt(record.label, 584, y - 1, 15, CREAM, 0, BODY, 168)
		bar(Rect2(761, y - 4, 192, 8), record.pct * 0.01, GOLD if not i else Color("cb8366"), Color("513043"))
		txt("%.1f%%" % record.pct, 1044, y - 1, 15, GOLD, 2)
	inventory(s, 442)
	var resume_part = win and s.part < 2 and Profile.playable(s.part + 1)
	if not s.achieved: center("结算保存失败，之前已保存的圣杯仍保留", 576, 538, 16, Color("ff9786"))
	else:
		var message = ""
		if win: message = ["开放中篇与强化石商店", "开放下篇与进阶天赋", "全部天赋已开放"][s.part]
		material_line(s, 538, message)
	for j in 4: button(["continue_part" if resume_part else "start", "report", "bench", "home"][j], Rect2(77 + j * 254, 564, 236, 51), ["下一篇" if resume_part else "再次出击", "伤害明细", "达芬奇工坊", "返回标题"][j], 1 if not j else 0, 18)

func slider(id, y, title, lo = 0):
	var value = Profile.prefs[id]
	var r = Rect2(438, y - 16, 328, 32)
	var hot = register("slider/" + id, r)
	txt(title, 286, y - 1, 16, CREAM)
	button("minus/" + id, Rect2(391, y - 16, 31, 32), "−", 3, 16)
	button("plus/" + id, Rect2(781, y - 16, 31, 32), "＋", 3, 16)
	var pct = (value - lo) / float(100 - lo)
	bar(Rect2(r.position.x, y - 2, r.size.x, 4), pct, GOLD, Color("614755"))
	var pos = Vector2(r.position.x + r.size.x * pct, y)
	draw_circle(pos, 9, Color("47162a"))
	draw_circle(pos, 7, CREAM if hot else GOLD)
	txt(str(value) + "%", 872, y - 1, 16, GOLD, 2)

func settings():
	panel(Rect2(235, 31, 682, 586), Color("1c1323fd"), BORDER, 14)
	txt("设置", 281, 72, 27, CREAM, 0, SERIF)
	txt("S E T T I N G S", 363, 78, 13, GOLD)
	txt("工坊配音   VOICEVOX:四国めたん", 810, 76, 13, SOFT, 2)
	button("close", Rect2(836, 54, 43, 39), "", 3, 17, "close")
	rule(275, 106, 599, Color("ae795273"))
	slider("music", 141, "音乐音量")
	slider("sfx", 188, "音效音量")
	slider("voice", 235, "")
	button("voice_toggle", Rect2(279, 217, 100, 36), "日语语音  " + ("开" if Profile.prefs.voice > 0 else "关"), 2 if Profile.prefs.voice else 0, 14)
	slider("hud", 282, "战斗界面", 70)
	txt("画质", 286, 328, 16, CREAM)
	txt("战场分辨率    " + str(app.actual_width) + " × " + str(roundi(app.actual_width * 9 / 16.0)), 869, 328, 14, SOFT, 2)
	side_tabs(Profile.MODES, "quality", 281, 352, 593, 41, Profile.prefs.quality)
	button("sound", Rect2(281, 409, 187, 42), "全局静音    " + ("开" if Profile.prefs.muted else "关"), 2 if Profile.prefs.muted else 0, 15)
	button("numbers", Rect2(482, 409, 187, 42), "伤害数字    " + ("开" if Profile.prefs.numbers else "关"), 2 if Profile.prefs.numbers else 0, 15)
	button("fullscreen", Rect2(683, 409, 191, 42), "全屏    F11   " + ("开" if Profile.prefs.fullscreen else "关"), 2 if Profile.prefs.fullscreen else 0, 15)
	var perf = app.stats_text if app.stats_text else "OpenGL    /    兼容模式"
	txt(perf, 285, 487, 14, SOFT, 0, BODY, 392)
	button("stats", Rect2(695, 469, 178, 35), "帧率显示   " + ("开" if app.stats else "关"), 3, 14, "graph")
	rule(277, 524, 598, Color("82544eaa"))
	button("defaults", Rect2(281, 545, 125, 46), "恢复默认", 3, 16)
	button("controls", Rect2(416, 545, 145, 46), "操作一览", 0, 16, "book")
	button("testing", Rect2(571, 545, 157, 46), "测试与演练", 0, 16, "target", not app.s)
	button("close_done", Rect2(738, 545, 135, 46), "完成", 1, 17, "check")

func test_room():
	var active = Profile.testing
	panel(Rect2(235, 61, 682, 526), Color("1b1123fd"), BORDER, 14)
	txt("测试与演练", 280, 110, 26, CREAM, 0, SERIF)
	button("close", Rect2(738, 90, 133, 41), "返回设置", 0, 15, "back")
	rule(280, 149, 592, BORDER)
	var entries = [
		["unlock_test", "临时测试档", "临时开放所有战斗从者、章节、礼装和天赋。", "退出测试档" if active else "一键解锁", "shield"],
		["drills", "宝具演练", "选择已召入的从者和演练配置，宝具自动充能。", "选择从者", "sword"],
		["benchmark", "本机测速", "模拟密集战斗，检查帧率和画质设置。", "开始测速", "graph"]]
	for i in entries.size():
		var data = entries[i]
		var y = 210 + i * 112
		var gold = active and i == 0
		var ink = GOLD if i != 1 else ICE
		panel(Rect2(263, y - 46, 626, 95), Color("442238" if gold else "24192b"), fade(ink, 0.53 if gold else 0.2), 10)
		ring(Vector2(302, y), 22, fade(ink, 0.46), 1.3)
		glyph(data[4], Vector2(302, y), 1.1, ink)
		txt(data[1], 344, y - 17, 19, CREAM, 0, SERIF)
		if i == 0: txt("启用中" if active else "未启用", 461, y - 16, 14, GOLD if active else SOFT)
		txt(data[2], 344, y + 16, 14, PALE, 0, BODY, 357)
		button(data[0], Rect2(724, y - 22, 142, 46), data[3], 4 if gold else (1 if i == 1 else 0), 16)
	center("退出测试档或关闭游戏后恢复正式进度。" if active else "演练和测速不消耗资源，也不会结算战斗奖励。", 576, 532, 16, GOLD if active else SOFT)

func input_guide():
	panel(Rect2(83, 66, 986, 516), Color("191020fd"), BORDER, 15)
	txt("操作一览", 125, 115, 27, CREAM, 0, SERIF)
	button("close", Rect2(895, 92, 132, 43), "返回设置", 0, 16, "back")
	rule(125, 154, 902, BORDER)
	var groups = [
		[["W A S D  /  方向键", "移动角色"], ["鼠标拖动", "移动角色"], ["空格", "宝具瞄准、确认释放"], ["鼠标移动  /  方向键", "调整宝具方向"], ["右键  /  Esc", "取消瞄准"], ["F", "切换战斗倍速"]],
		[["Esc", "暂停战斗、返回上一级"], ["1 – 6", "选择对应的礼装"], ["空格  /  Enter", "跳过转动、领取奖励"], ["Tab  /  Shift + Tab", "切换按钮"], ["Enter", "确认选择"], ["F11", "切换窗口与全屏"]]]
	for i in 2:
		var x = 127 + i * 470
		txt(["战斗", "界面"][i], x, 194, 21, GOLD, 0, SERIF)
		for j in groups[i].size():
			var row = groups[i][j]
			var y = 246 + j * 53
			panel(Rect2(x, y - 18, 175, 36), Color("322137"), Color("6c4d51"), 6)
			center(row[0], x + 87.5, y - 1, 15, CREAM)
			txt(row[1], x + 195, y - 1, 16, PALE)

func confirmation():
	var title = ""
	var description = ""
	match app.modal:
		"refund":
			title = "重置工房强化"
			description = "所有强化将恢复到初始等级，返还 " + comma(Profile.spent()) + " QP。"
		"retreat":
			title = "撤退并结算"
			description = "本局将结束，结算 " + comma(app.s.earned()) + " QP，保留已拾取素材和圣杯。"
		"import":
			title = "导入存档"
			var data = app.pending_save
			description = "将用所选存档替换当前进度。该存档有 " + comma(data.qp) + " QP 和 " + comma(data.get("cups", 0)) + " 个圣杯。原进度会保留在备份文件中。"
		"exit_title":
			title = "退出游戏"
			description = "将关闭临时测试档，正式进度保持不变。确认退出吗？" if Profile.testing else "要退出游戏，返回桌面吗？"
		"quit":
			title = "退出游戏"
			description = "当前作战将结束，结算本局收益后退出。"
	panel(Rect2(294, 185, 564, 278), BG, BORDER, 14)
	center(title, 576, 235, 25, CREAM, SERIF)
	paragraph(description, 576, 292, 466, 16, PALE, 25, 3, 1)
	button("close", Rect2(352, 382, 209, 47), "取消", 0, 17)
	button("accept", Rect2(591, 382, 209, 47), "确认退出" if app.modal == "exit_title" else "确认", 1, 17)

func benchmark_screen(b):
	var h = Profile.prefs.hud * 0.01
	hud_slots(b.run, h)
	reset_ui()
	draw_rect(Rect2(0, 0, 1152, 67), Color("0d1023f0"))
	txt("本机测速", 31, 30, 22, CREAM, 0, SERIF)
	txt(str(b.peak) + " 个敌人   ·   专武 1   ·   攻击 5   ·   被动 5", 176, 32, 15, PALE)
	var left = ceili(maxf(0, b.DURATION + b.WARM_UP - b.elapsed))
	var status = "预热中" if b.elapsed < b.WARM_UP else ("已完成" if b.done else str(left) + " 秒")
	txt(status, 672, 32, 16, ICE, 2)
	txt(str(app.actual_width) + " × " + str(app.surface.size.y), 713, 32, 16, CREAM)
	txt(str(app.latest_fps) + " FPS" if app.latest_fps > 0 else "…", 953, 32, 20, GOLD, 2)
	button("bench_stop", Rect2(982, 14, 147, 38), "返回测试   Esc", 0, 15)
	bar(Rect2(0, 64, 1152, 3), clampf((b.elapsed - b.WARM_UP) / b.DURATION, 0, 1), GOLD, Color("1b354b"))
	if not b.done: return
	reset_ui()
	curtain(0.67)
	panel(Rect2(230, 136, 692, 376), BG, BORDER, 15)
	center("密集战斗测速", 576, 187, 27, CREAM, SERIF)
	center(Profile.MODES[Profile.prefs.quality] + "画质    /    战场宽度 " + str(b.start_width) + " → " + str(b.last_width) + " px", 576, 231, 15, SOFT)
	var info = [["平均帧率", "%.1f FPS" % b.average], ["95% 帧耗时不超过", "%.1f ms" % b.slow], ["每步战斗计算", "%.2f ms" % b.tick_ms]]
	for i in 3:
		var x = 371 + i * 205
		center(info[i][0], x, 282, 14, SOFT)
		center(info[i][1], x, 316, 23, GOLD, SERIF)
	rule(274, 353, 604, Color("b78a5b7e"))
	center(b.suggestion(), 576, 386, 16, PALE)
	button("bench_stop", Rect2(448, 429, 256, 49), "返回测试", 1, 17)

func material_line(s, y, note = ""):
	var bag = s.spoils.bag
	if not bag:
		center(note if note else "本局未获得强化素材", 576, y, 15, SOFT)
		return
	var available = 998
	if note:
		txt(note, 1071, y, 14, GOLD, 2)
		available -= text_width(note, 14) + 20
	var width = minf(157.0, (available - 78.0) / bag.size())
	var x = 83.0
	txt("素材", x, y, 15, SOFT)
	x += 60
	for key in Lib.mats.items:
		if key not in bag: continue
		var info = Lib.mats.items[key]
		var count = "×" + str(bag[key])
		var compact = width < 70.0
		var pos = Vector2(x + width * 0.5, y - 7) if compact else Vector2(x + 18, y)
		var box = Rect2(x, y - 22, width, 44)
		if box.has_point(cursor):
			panel(box.grow(-1), Color("2c2034"), METAL[int(info.grade)], 5)
		token(key, pos, 22 if compact else 29)
		if compact:
			center(count, pos.x, y + 14, 12, CREAM, BODY, width - 1)
		else:
			var label = info.name + " " + count
			if text_width(label, 14) > width - 48: label = count
			txt(label, x + 40, y, 14, CREAM, 0, BODY, width - 44)
		peek_material(key, box, pos, "本局获得 " + count + "    ·    仓库 " + comma(Profile.stock(key)))
		x += width
