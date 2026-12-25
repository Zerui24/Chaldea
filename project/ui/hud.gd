extends "res://ui/mission_hud.gd"

func hud_top(s, scale):
	var h = 64 * scale
	ramp(Rect2(0, 0, 1152, h), Color("170c1af8"), Color("230e20dc"), true)
	ramp(Rect2(0, 0, 470, h), Color("701b3665"), CLEAR)
	ramp(Rect2(682, 0, 470, h), CLEAR, Color("701b3642"))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * scale)
	txt(s.hero.name, 24, 17, 20, CREAM, 0, SERIF, 119)
	txt("Lv. " + str(s.level), 146, 18, 18, GOLD, 0, SERIF, 68)
	if s.level >= 10: txt(s.hero.perk + " +" + fmt(s.bonus()) + "%", 228, 19, 14, SOFT, 0, BODY, 136)
	var pct = s.p.hp / s.p.max
	var hp_col = Color("ff6a79") if s.low_hp() else Color("78e7bf")
	txt("HP", 24, 43, 14, hp_col, 0, SERIF)
	meter(Vector2(60, 39), 202, 8, pct, hp_col)
	txt(str(ceili(s.p.hp)) + " / " + fmt(s.p.max), 277, 42, 16, CREAM, 0, BODY, 103)
	draw_set_transform(Vector2(576 * (1 - scale), 0), 0, Vector2.ONE * scale)
	if s.variant < 0:
		var local = s.step_index()
		var title = Catalog.PARTS[s.part][0] + "    " + str(local + 1) + "/3    " + Lib.stage(s.sector)
		center(title, 576, 16, 16, PALE, SERIF, 258)
		var left = ceili(s.remaining() - 1e-07)
		var label = "首领决战" if s.boss else "首领  " + clock(ceili(maxf(0, s.sector_end() - s.story() - 1e-07)))
		txt(label, 478, 42, 15, GOLD if s.boss else SOFT)
		txt("剩余", 575, 42, 15, GOLD)
		txt(clock(left), 677, 40, 23, Color("ff9b91") if left <= 45 else CREAM, 2, SERIF)
	else: center(s.lab_label if s.lab_label else Lib.drill_for(s.hero, s.variant).title, 576, 31, 21, GOLD, SERIF, 243)
	draw_set_transform(Vector2(1152 * (1 - scale), 0), 0, Vector2.ONE * scale)
	txt("QP  " + comma(s.earned()), 739, 18, 16, GOLD, 0, BODY, 118)
	txt("击破  " + comma(s.kill), 962, 18, 17, CREAM, 2, BODY, 104)
	txt("EXP  " + fmt(floorf(s.xp)) + " / " + str(s.level_cost()), 739, 42, 15, SOFT, 0, BODY, 143)
	txt(clock(s.story()), 962, 42, 16, SOFT, 2, SERIF)
	var sr = Rect2(1152 - 167 * scale, 9 * scale, 88 * scale, 42 * scale)
	var pr = Rect2(1152 - 71 * scale, 9 * scale, 52 * scale, 42 * scale)
	var speed_hot = register("speed", sr)
	var pause_hot = register("pause", pr, s.mode != "aim")
	panel(Rect2(985, 9, 88, 42), WINE if s.speed == 2 or speed_hot else Color("210d1866"), AMBER_LINE, 7)
	panel(Rect2(1081, 9, 52, 42), WINE if pause_hot else Color("210d1866"), AMBER_LINE, 7)
	center(str(s.speed) + "×", 1014, 29, 20, GOLD if s.speed == 2 else CREAM, SERIF)
	center("F", 1052, 30, 14, GOLD, SERIF)
	for x in [1101, 1110]: draw_rect(Rect2(x, 21, 3.5, 18), CREAM)
	home_transform()
	var size = clampf(s.xp / s.level_cost(), 0.0, 1.0) * 1152
	draw_rect(Rect2(0, h - 2, 1152, 3), Color("271323ca"))
	if size > 0:
		ramp(Rect2(0, h - 1.7, size, 2.35), Color("d08f8f"), Color("ffda94"))
		star(Vector2(size, h - 0.45), 5, CREAM)
	if s.variant >= 0 and s.mode == "play" and not s.np:
		if s.lab_pos >= 0:
			button("trial/" + str(s.lab_pos - 1), Rect2(24, h + 15, 94, 40), "上一件", 0, 15)
			button("trial/" + str(s.lab_pos + 1), Rect2(125, h + 15, 94, 40), "下一件", 0, 15)
			button("trial_flip", Rect2(24, h + 64, 195, 38), "查看融合" if not s.fused else "对比原型", 2, 16)
			button("training", Rect2(24, h + 111, 195, 34), "演练列表", 0, 14)
		else:
			button("next_drill", Rect2(24, h + 15, 198, 42), "切换 · " + Lib.drill_for(s.hero, (s.variant + 1) % Lib.drills.size()).name, 0, 15)
			button("training", Rect2(24, h + 65, 149, 34), "演练列表", 0, 14)
			if Profile.testing: button("trial/2", Rect2(24, h + 109, 198, 39), "测试  ·  %d 件融合" % s.lab_weapons.size(), 2, 15)
		button("end_drill", Rect2(958, h + 15, 170, 42), "结束演练", 0, 15)

func side_point(k, x, y):
	return Vector2(1152 - x if k else x, y)

func slot_point(k, index):
	if not k: return Vector2(133 if index < 0 else 193 + index * 56, 603)
	return side_point(k, 144 + (4 - index) * 65, 603)

func hud_card(s, id, b):
	if not id:
		rule(b.x - 9, b.y, 18, Color("dbbc984d"), 1.2)
		return
	var item = Lib.by_id[id]
	var tone = point_color(item)
	if item.rarity: glow(b, 28, fade(tone, 0.26))
	if s.evolved(id):
		ring(b, 21.8, fade(GOLD, 0.84), 1.2, -2.97, - 0.17)
		ring(b, 21.8, fade(ICE, 0.78), 1.2, 0.17, 2.97)
	picture(Lib.icon(id), b, 39)
	if id == "ward":
		for m in s.petal_cap():
			var pt = b + Vector2((m - 3) * 5.35, 12)
			diamond(pt, 3.6, Color("3d1c42"))
			diamond(pt, 2.55, Color("ffbcf2") if m < s.petals else Color("705278"))
	elif id == "gate":
		var capacity = 3 + floori(s.gear[id] / 2.0)
		for m in capacity: draw_rect(Rect2(b.x - 20 + 40.0 * m / capacity, b.y + 11, 40.0 / capacity - 1, 3), GOLD if m < s.field.marks.size() else Color("705135"))
	elif id == "revive" and s.revive_count: line(b + Vector2(-16, 15), b + Vector2(15, -17), Color("ff7585"), 3)
	for m in 6:
		draw_rect(Rect2(b.x - 19.5 + 6.6 * m, b.y + 23, 5.4, 3.8), tone if m < s.gear[id] else Color("5b404f"))
	var cd = s.interval(id)
	if cd > 0 and id != "ink":
		var at = s.ward_at if id == "ward" else s.next.get(id, 0)
		var remaining = maxf(0, s.cd) if id == s.hero.weapon else at - s.t
		if remaining > 0: bar(Rect2(b.x - 18.0, b.y - 25, 36.0, 2.4), 1.0 - remaining / cd, Color("ffefcb"), Color("67404e"))

func hud_slots(s, scale):
	var anchor = Vector2(576, 648) * (1 - scale)
	draw_set_transform(anchor, 0, Vector2.ONE * scale)
	var interactive = s.mode == "play" and not s.np and not s.shift
	var mid = Vector2(576, 605)
	var lit = s.p.np >= 100
	var aim = s.mode == "aim"
	var tint = GOLD if lit else Color("e8cdbb")
	panel(Rect2(34, 571, 1084, 67), Color("1c0e1fea"), Color("d9ad785e"), 11)
	rule(52, 571, 1048, Color("e6bb8796"), 1.2)
	for k in 2:
		var items = s.slots[k]
		var hot = register("wing/" + str(k), Rect2(anchor + Vector2(699 if k else 34, 571) * scale, Vector2(419, 67) * scale), interactive)
		var label = side_point(k, 71, 594)
		if hot: glow(label, 61, Color("ffa1624a"))
		center("被动" if k else "攻击", label.x, label.y, 16, CREAM, SERIF)
		center("%d / %d" % [items.size(), s.SLOT_CAP] if k else "%d/%d +1" % [items.size(), s.SLOT_CAP], label.x, 617, 14, GOLD)
		line(side_point(k, 103, 586), side_point(k, 103, 623), Color("cca47a69"))
		if not k:
			var wp = slot_point(0, -1)
			panel(Rect2(wp - Vector2(24, 29), Vector2(48, 59)), Color("57334ee6"), Color("e4b879"), 7)
			hud_card(s, s.weapon_slot, wp)
			line(Vector2(164, 580), Vector2(164, 627), Color("e8bc8490"))
		for j in s.SLOT_CAP: hud_card(s, items[j] if j < items.size() else "", slot_point(k, j))
	var np_rect = Rect2(anchor + Vector2(453, 563) * scale, Vector2(246, 78) * scale)
	var active = register("cast", np_rect, lit and not s.np and not s.shift)
	var shape = [Vector2(453, 571), Vector2(531, 571), Vector2(557, 565), Vector2(595, 565), Vector2(621, 571), Vector2(699, 571), Vector2(686, 605), Vector2(699, 638), Vector2(453, 638), Vector2(466, 605)]
	plate(shape, Color("83334c") if active else (Color("651b34") if lit else Color("36182b")), GOLD if lit else AMBER_LINE, 1.28)
	var np_title = "释放" if aim else "宝具"
	center(np_title, 531, 589, 20, CREAM, SERIF)
	center("NP " + str(floori(s.p.np)) + "%", 619, 589, 18, tint, SERIF, 94)
	var count = ceili(s.np_cap() * 0.01)
	var span = 176.0 / count
	for j in count:
		var v = (s.p.np - 100 * j) / float(mini(100, s.np_cap() - 100 * j))
		meter(Vector2(489 + j * span, 604), span - 2, 6, v, GOLD if v >= 1 else Color("d39eef"))
	if lit:
		var sweep = fposmod(now * 0.35, 1.0)
		var end = 487 + span * floori(s.p.np / 100)
		glow(mid - Vector2(0, 38), 34, Color("ffbd675d"))
		jewel(Vector2(576, 565), 10.0, ICE)
		star(Vector2(489 + (end - 489) * sweep, 607), 10 * sin(PI * sweep), Color("ffffed"))
	center(("过充 ×%d" % s.overcharge()) if s.overcharge() > 1 else ("确认释放" if aim else "空 格"), 576, 623, 14, tint)
	home_transform()

func hurt_label(s):
	var age = s.hurt_age
	var life = s.hurt_duration
	if age >= life or s.np or s.shift: return
	var alpha = 1.0 - smoothstep(life - 0.35, life, age)
	var rise = 1.0 - pow(1.0 - minf(1.0, age / 0.18), 3.0)
	var pos = MID - Vector2(0, 78.0 + rise * 10.0)
	var left = pos.x - 47.0
	var pct = clampf(s.p.hp / s.p.max, 0.0, 1.0)
	var prior = clampf(s.hp_before_hit / s.p.max, 0.0, 1.0)
	var last = lerpf(prior, pct, smoothstep(0.32, 0.85, age))
	var tint = Color("ff5a70") if s.low_hp() else Color("80efc0")
	var box = Rect2(left - 4, pos.y - 14, 102, 31)
	draw_rect(box, fade(Color("170d1c"), 0.86 * alpha))
	center(str(ceili(s.p.hp)) + " / " + fmt(s.p.max), pos.x, pos.y - 4, 14, fade(CREAM, alpha), SERIF, 90)
	draw_rect(Rect2(left, pos.y + 7, 94, 6), fade(Color("583146"), alpha))
	if last > pct: draw_rect(Rect2(left, pos.y + 7, 94 * last, 6), fade(Color("ff8f76"), alpha))
	if pct > 0:
		draw_rect(Rect2(left, pos.y + 7, 94 * pct, 6), fade(tint, alpha))
		rule(left, pos.y + 7, 94 * pct, fade(Color.WHITE, 0.7 * alpha))

func thrust_aim(s):
	var lock = null
	var count = 0
	for e in s.enemies:
		if not s.in_beam(e, s.aim): continue
		var pt = e.pos + MID - s.p.pos
		if not FULL.has_point(pt): continue
		count += 1
		if e.k >= 3 and (lock == null or e.k > lock.k): lock = e
	var travel = roundi(s.p.pos.distance_to(s.skill.destination(s, s.aim)))
	panel(Rect2(26, 30, 235, 183 if lock else 128), INLAY, AMBER_LINE, 9)
	txt(s.hero.np, 44, 58, 23, CREAM, 0, SERIF)
	txt("时停瞄准", 244, 58, 14, GOLD, 2)
	rule(44, 81, 200, AMBER_LINE)
	txt("命中 %d 个目标" % count, 44, 101, 15, CREAM)
	txt("NP %d%%" % (100 * s.aim.oc), 244, 101, 15, GOLD, 2)
	diamond(Vector2(50, 132), 6, ICE)
	txt(("闪至 %d   ·   遇边界停下" if travel < 300 else "突进 %d   ·   青色为落点") % travel, 64, 132, 15, ICE)
	if lock:
		var val = s.prediction(lock)
		var desc = "可击破" if val >= lock.h else "最大生命的 " + fmt(100 * val / lock.max) + "%"
		if lock.boss and s.boss:
			if s.boss.shield > 0.0: desc = "转阶段免伤中"
			elif val < lock.h: desc = "当前血条的 " + fmt(100 * val / lock.max) + "%"
			elif s.boss.bar + 1 < s.boss.info.bars.size(): desc = "可破当前血条"
		rule(44, 155, 200, AMBER_LINE)
		txt(("首领" if lock.boss else ("木桩" if lock.k == 5 else "精英")) + "收招伤害   " + fmt(val), 44, 173, 15, GOLD, 0, BODY, 199)
		txt(desc, 44, 194, 14, PALE)
	button("cast", Rect2(926, 30, 200, 49), "确认释放   ·   空格", 1, 17)
	button("cancel_aim", Rect2(926, 88, 200, 43), "取消瞄准", 2, 17)

func hud(s):
	if s.index == 1 and s.mode == "aim":
		thrust_aim(s)
		return
	var h = Profile.prefs.hud * 0.01
	hud_top(s, h)
	hud_slots(s, h)
	hurt_label(s)
	if s.mode == "play" and not s.np and not s.shift:
		pickup_feed(s, h)
		mission_status(s, h)
	if s.boss and not s.np and s.mode != "aim": boss_status(s, h)
	if s.mode == "aim":
		var count = 0
		var lock = null
		for e in s.enemies:
			if not s.in_beam(e, s.aim): continue
			var pos = MID + e.pos - s.p.pos
			if pos.x < 0 or pos.x > 1152 or pos.y < 67 or pos.y > 573: continue
			count += 1
			if e.k >= 3 and (lock == null or e.k > lock.k): lock = e
		panel(Rect2(306, 87, 540, 45), INLAY, GOLD, 8)
		center("时停瞄准    /    " + s.hero.np + "    /    " + str(count) + " 个目标", 576, 108, 19, CREAM, SERIF, 520)
		if lock:
			var val = s.prediction(lock)
			panel(Rect2(368, 141, 416, 33), INLAY, BORDER, 6)
			var desc = "可击破" if val >= lock.h else "最大生命的 " + fmt(100 * val / lock.max) + "%"
			if lock.boss and s.boss:
				if s.boss.shield > 0.0: desc = "转阶段免伤中"
				elif val < lock.h: desc = "当前血条的 " + fmt(100 * val / lock.max) + "%"
				elif s.boss.bar + 1 < s.boss.info.bars.size(): desc = "可破当前血条"
			center(("首领" if lock.k == 5 else "精英") + ("   本体伤害 " if s.index != 0 and s.trained(5) else "   预计伤害 ") + fmt(val) + "   ·   " + desc, 576, 157, 15, GOLD, BODY, 406)
		button("cancel_aim", Rect2(935, 86, 169, 45), "取消瞄准", 2, 17)
	if s.np:
		var alpha = clampf(minf(s.np.age * 6, (s.hero.np_time - s.np.age) * 4), 0, 1)
		ramp(Rect2(282, 90, 294, 77), CLEAR, fade(INK, alpha))
		ramp(Rect2(576, 90, 294, 77), fade(INK, alpha), CLEAR)
		center(s.hero.subtitle, 576, 106, 13, fade(GOLD, alpha), SERIF, 428)
		center(s.hero.np, 576, 140, 26, fade(CREAM, alpha), SERIF, 469, 3)
		if s.np.get("oc", 1) > 1: center("OVERCHARGE   × " + str(s.np.oc), 576, 174, 17, fade(GOLD, alpha), SERIF, 383, 3)
	if s.p.slow > 0: center("减速", 576, 410, 16, Color("ffe9fa"), BODY, -1, 3)
	if s.mode == "play" and not s.np and s.toast and s.toast.get("fusion", false):
		announce(s)
	elif s.mode == "play" and not s.np and s.toast:
		panel(Rect2(436, 175, 280, 44), Color("120922db"), GOLD, 8)
		picture(Lib.icon(s.toast.id), Vector2(460, 197), 35)
		center(s.toast.text, 594, 196, 16, CREAM, SERIF, 225)
	if s.event_info and s.mode == "play" and not s.shift and not s.np and not s.boss and s.event_info.until > s.t:
		var ev = s.event_info
		var remaining = ceili(ev.until - s.t)
		var show = s.t - ev.at < 4.0
		var y = 66 * h + 14
		panel(Rect2(18, y, 332 if show else 213, 65 if show else 45), INLAY, Color("bc935b97"), 7)
		picture(Lib.icon(ev.icon), Vector2(45, y + 23), 35)
		txt(ev.name, 72, y + 21, 17, GOLD, 0, SERIF)
		txt(str(remaining) + " s", 206, y + 22, 14, ICE, 2)
		if show: txt(ev.desc, 42, y + 48, 14, PALE, 0, BODY, 299)
	if s.variant < 0 and s.mode == "play" and not s.np and not s.shift and not s.boss:
		field_hint(s, h)
	if s.trained(0) and not s.np and not s.shift:
		var point = Vector2(576, 388)
		for n in 3:
			diamond(point + Vector2((n - 1) * 12, 0), 5, Color("261329"))
			diamond(point + Vector2((n - 1) * 12, 0), 3.6, GOLD if n < s.wind_left else (ICE if n < s.charge_step else Color("797490")))
	if not s.np and not s.shift and s.mode == "play": charge_marks(s, MID - s.p.pos)
	if s.pending_cups and not s.shift:
		center("存档重试中   ·   待入账 %d 杯" % s.pending_cups, 576, 496, 15, Color("ffb19c"), BODY, 432, 2)
	if app.dragging:
		draw_circle(app.drag_origin, 40, Color("1223406c"))
		ring(app.drag_origin, 40, Color("fff3deb1"), 2)
		draw_circle(app.drag_origin + (cursor - app.drag_origin).limit_length(34), 14, Color("fff1d4a4"))
	if s.shift and s.shift.age >= 0: shift_art(s.shift)

func shift_art(frame):
	var idx = clampi(floori(frame.age * 24), 0, 47)
	var alpha = clampf(minf(frame.age * 5, (2 - frame.age) * 5), 0, 1)
	var i = frame.to
	draw_texture_rect_region(Lib.pic("maps/shift.webp"), FULL, Rect2(idx % 8 * 384, floori(idx / 8.0) * 216, 384, 216), fade(Color.WHITE, alpha))
	if alpha < 0.2: return
	panel(Rect2(296, 414, 560, 129), INLAY, GOLD, 9)
	var dest = Lib.route[i]
	var tag = "终局特异点    /    魔神王盖提亚" if i == 8 else "灵子转移    /    第" + "一二三四五六七" [i - 1] + "特异点"
	center(tag, 576, 443, 17, ICE)
	center(dest.title + "　" + dest.name, 576, 485, 29, CREAM, SERIF)
	panel(Rect2(443, 355, 266, 48), BURGUNDY, GOLD, 9)
	picture(Lib.pic("ui/cup.png"), Vector2(475, 379), 37)
	center("已获得    圣杯 ×" + str(frame.reward), 598, 378, 18, GOLD)
	for j in 9:
		var color = ICE if j < i else (GOLD if j == i else Color("425b7d"))
		draw_rect(Rect2(381 + j * 44, 520, 37, 3), color)

func announce(s):
	var elapsed = s.t - s.toast.at
	var id = s.toast.id
	var mid = Vector2(576, 199)
	var q = clampf(elapsed / 0.54, 0.0, 1.0)
	var alpha = clampf(minf(elapsed * 10.0, (2.0 - elapsed) * 4.0), 0.0, 1.0)
	ramp(Rect2(328, 163, 248, 74), CLEAR, fade(Color("10071f"), 0.95 * alpha))
	ramp(Rect2(576, 163, 248, 74), fade(Color("10071f"), 0.95 * alpha), CLEAR)
	for j in [-1, 1]:
		var x = mid.x + j * (150 + 104 * pow(1.0 - q, 2))
		var p = Vector2(x, 199)
		glow(p, 64, fade(GOLD, 0.75 * alpha))
		picture(Lib.icon(id if j < 0 else Lib.recipes[id][0]), p, 55 + 12 * sin(q * PI), fade(Color.WHITE, alpha))
		for k in 5: star(p + Vector2.from_angle(k * TAU / 5 + j * now * 2) * (28 + 12 * q), 6, fade(GOLD, alpha))
		rule(446, 199 + j * 36, 260, fade(GOLD, 0.73 * alpha))
	center("F U S I O N", 576, 181, 12, fade(GOLD, alpha), SERIF)
	center(s.toast.text, 576, 211, 25, fade(CREAM, alpha), SERIF, 223, 3)

func pickup_feed(s, h):
	var y = 66 * h + 30
	for notice in s.spoils.notices:
		var age = s.t - notice.at
		var m = Lib.mats.items[notice.id]
		var k = clampf((age - 1.65) * 4, 0, 1)
		var right = 1130 + 238 * k * k + 26 * pow(maxf(0.0, 1 - age * 8), 2)
		var pos = Vector2(right - 192, y)
		var tint = METAL[int(m.grade)]
		ramp(Rect2(right - 236, y - 19, 69, 38), CLEAR, Color("1c1128ea"))
		draw_rect(Rect2(right - 167, y - 19, 167, 38), Color("1c1128ea"))
		rule(right - 168, y + 18, 168, fade(tint, 0.65))
		glow(pos, 26, fade(tint, 0.46))
		token(notice.id, pos, 33, s.t)
		txt(m.name, right - 163, y, 15, CREAM, 0, BODY, 112)
		txt("+" + str(notice.count), right - 13, y, 16, tint, 2)
		y += 43

func field_hint(s, h):
	var f = s.frontier
	var ev = f.active
	if not ev and s.t > f.hint_end: return
	var k = s.sector
	var help = f.TIPS[k]
	var tint = GOLD
	var remaining = ""
	if ev:
		var after = s.t - ev.hit
		if k in [4, 5, 6]: tint = ICE
		else: tint = Color("ffab81")
		if after < 0.0:
			remaining = "%.1f" % (- after)
		elif k == 5:
			if ev.captured: help = "炮击支援已抵达"
			else:
				help = "占领阵地  %d%%" % floori(ev.progress / 1.36 * 100.0)
				remaining = "%.1f" % maxf(0.0, ev.until - s.t)
		elif k == 4 and ev.pos.distance_to(s.p.pos) < 97.0: help = "灯火驱散了迷雾"
		elif k == 6: help = "裁决已落下"
	var r = Rect2(384, 66 * h + 13, 384, 37)
	panel(r, Color("120d21e6"), fade(tint, 0.74), 8)
	var x = r.position.x
	var y = r.get_center().y
	diamond(Vector2(x + 17, y), 5.0, tint)
	txt(f.NAMES[k], x + 31, y, 16, tint, 0, SERIF, 108)
	txt(help, x + 148, y, 14, CREAM, 0, BODY, 185)
	if remaining: txt(remaining, x + 367, y, 15, tint, 2)
	if ev and s.t < ev.hit:
		rule(x + 8, r.end.y - 1, 368.0 * (s.t - ev.at) / (ev.hit - ev.at), tint, 2.0)
