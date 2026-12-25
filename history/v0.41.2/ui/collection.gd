extends "res://ui/storehouse.gd"

func aurora(pos, hue, energy):
	glow(pos, 378, fade(hue, 0.23 + 0.1 * energy))
	for j in 3:
		var r = 173 + j * 39
		var signum = -1 if j % 2 else 1
		var theta = signum * (now * 0.12 + 0.42 * j + energy * 0.18)
		ring(pos, r, fade(hue, 0.28), 1.2)
		for k in 12:
			var a = theta + k * PI / 6
			ring(pos, r + 6, fade(hue, 0.54), 1.6, a, a + 0.24)
			var p = pos + Vector2.from_angle(a) * r
			star(p, 4 + 2 * sin(now * 3 + k * 2), CREAM)
			if j == 1: line(p, pos + Vector2.from_angle(a + 5 * PI / 6) * r, fade(hue, 0.16), 1)
	for i in 41:
		var phase = fposmod(i * 0.67 + now * (0.105 + 0.003 * (i % 7)), 1)
		var point = pos + Vector2(sin(i * 73.0 + now * 0.2) * (145 + (i * 13) % 172), 260 - phase * 535)
		star(point, (3 + i % 6) * sin(phase * PI), fade(GOLD if i % 2 else ICE, 0.7))

func summon_screen():
	heading("礼装召唤", "C H A L D E A   /   G A L L E R Y", "返回", true)
	var pivot = Vector2(363, 351)
	aurora(pivot, Color("bd9bff"), 0.5)
	deck.animate_prints(self, true)
	panel(Rect2(697, 129, 398, 434), Color("1b1126f2"), BORDER, 15)
	center("C R A F T    E S S E N C E", 896, 175, 13, GOLD, SERIF)
	center("五星典藏", 896, 230, 38, CREAM, SERIF)
	rule(756, 268, 280, Color("c5946c74"))
	center("已收藏    %d  /  %d" % [Profile.account.collection.size(), Lib.essences.size()], 896, 305, 20, ICE, SERIF)
	center("超级稀有    ·    重复获得会保留张数", 896, 348, 15, SOFT)
	var enough = Profile.account.cups > 0
	var cups = Profile.account.cups
	button("roll_card", Rect2(725, 389, 157, 53), "单次    × 1", 1, 18, "", enough)
	button("roll_ten", Rect2(893, 389, 174, 53), "十连    × 10", 1, 18, "", cups >= 10)
	picture(Lib.pic("ui/cup.png"), Vector2(747, 415), 21)
	picture(Lib.pic("ui/cup.png"), Vector2(915, 415), 21)
	button("gallery", Rect2(725, 461, 342, 47), "我的收藏", 0, 17, "book")
	center("每张消耗 1 个圣杯    ·    十连同概率", 896, 533, 13, SOFT)
	center("击败首领或完成任务可获得圣杯" if not enough else str(Lib.essences.size()) + " 张卡面等概率出现", 896, 597, 14, SOFT)

const POCKET = preload("res://ui/ritual/pocket.png")
const ALBUM_STEP = 234
const ALBUM_COLUMNS = 6

func card_gallery():
	heading("我的收藏", "C O L L E C T I O N   /   %02d   ·   %02d" % [Profile.account.collection.size(), Lib.essences.size()], "返回召唤", true)
	var clip = Rect2(50, 106, 1032, 456)
	var step = ALBUM_STEP
	new_list(clip, step * ceili(float(Lib.essences.size()) / ALBUM_COLUMNS) - 12)
	for i in Lib.essences.size():
		var it = Lib.essences[i]
		var top = floori(float(i) / ALBUM_COLUMNS) * step - round(app.scroll)
		if top >= clip.size.y or top + 222 < 0: continue
		var pos = Vector2(i % ALBUM_COLUMNS * 173, top)
		var r = Rect2(pos, Vector2(161, 222))
		var num = Profile.account.collection.get(it.id, 0)
		var hot = register("display_card/" + it.id, Rect2(r.position + clip.position, r.size).intersection(clip), num > 0)
		book.rows.append({"kind": "album", "id": it.id, "n": num, "r": r, "hot": hot, "number": i + 1})
	txt("选择已收藏的礼装，欣赏虹彩卡面", 53, 599, 15, SOFT)
	button("showcase", Rect2(643, 578, 198, 46), "布置主页", 0, 16, "book")
	button("summon", Rect2(856, 578, 226, 46), "前往召唤", 1, 17, "target")

func card_screen():
	var state = app.menu
	if state.inspect_zoom and app.viewer:
		inspection_screen()
		return
	var id = state.card
	var it = Lib.essence_by_id[id]
	var qty = Profile.account.collection.get(id, 0)
	var phase = clampf((now - state.reveal) / 0.85, 0, 1)
	var hue = ICE if it.rarity == 2 else GOLD
	var pivot = Vector2(427, 328)
	curtain(0.62)
	aurora(pivot, hue, 1.0 - phase)
	if state.draw_new and phase < 1:
		for j in 26:
			var a = TAU * j / 26 + phase * 0.27
			var u = Vector2.from_angle(a)
			line(pivot + u * (75 + phase * 203), pivot + u * (255 + phase * 135), fade(CREAM, 0.5 * (1 - phase)), 2 + (j % 3) * 1.5)
		glow(pivot, 300 + phase * 186, fade(CREAM, 0.83 * (1 - phase)))
	button("back", Rect2(35, 29, 116, 40), "返回", 0, 16, "back")
	wallet(869, 30)
	var label = "首次获得" if state.draw_new and qty == 1 else "再次获得" if state.draw_new else "收藏鉴赏"
	txt(label, 785, 168, 19, GOLD, 0, SERIF)
	txt("五星   ·   超级稀有", 1058, 168, 16, Color("f0cbff"), 2, SERIF)
	rule(786, 201, 274, Color("ad875799"))
	txt(it.name, 783, 249, 30, CREAM, 0, SERIF, 326)
	txt("持有   × " + str(qty), 786, 308, 17, ICE)
	button("enlarge", Rect2(783, 343, 141, 49), "放大鉴赏", 0, 16)
	button("turn_card", Rect2(932, 343, 141, 49), "翻到背面", 0, 16)
	center("点击卡面或滚轮放大", 427, 609, 14, PALE)
	if state.card_origin == "summon":
		button("roll_card", Rect2(783, 421, 290, 54), "再召唤一次    × 1", 1, 18, "", Profile.account.cups > 0 and now - state.reveal >= 0.7)
		picture(Lib.pic("ui/cup.png"), Vector2(833, 448), 24)
		button("gallery", Rect2(783, 489, 290, 46), "查看收藏", 0, 16, "book")
	elif state.card_origin == "batch": button("batch_return", Rect2(783, 421, 290, 54), "返回十连结果", 1, 18, "back")
	elif state.card_origin == "home": button("back_album", Rect2(783, 421, 290, 54), "返回主页", 1, 18, "back")
	else: button("back_album", Rect2(783, 421, 290, 54), "返回收藏", 1, 18, "book")
	var card_home = "调整主页展示" if id in Profile.displayed() else "放到主页"
	button("showcase", Rect2(783, 549 if state.card_origin == "summon" else 489, 290, 46), card_home, 0, 16, "book", qty > 0)
	deck.animate_prints(self, false)

func ten_results(incoming = false):
	var state = app.menu
	var elapsed = now - state.opening_at - app.packet.DEAL if incoming else now - state.batch_at
	var count = 0
	for item in state.batch:
		if item.first: count += 1
	heading("十连召唤", "C H A L D E A    /    10    ·    首次获得  " + str(count), "返回召唤", true)
	for i in state.batch.size():
		var item = state.batch[i]
		var card = Lib.essence_by_id[item.id]
		var mid = Vector2(186 + 195 * (i % 5), 207 + 225 * floori(float(i) / 5))
		var t = clampf((elapsed - i * 0.048) / 0.31, 0.0, 1.0)
		var hit = Rect2(mid - Vector2(88, 107), Vector2(176, 214))
		var focus = register("batch_detail/" + str(i), hit, t >= 0.95)
		if t <= 0: continue
		var u = 1.0 - pow(1.0 - t, 3)
		var hue = GOLD if item.first else ICE
		var y = mid.y + 16 * (1 - u)
		var pos = Vector2(mid.x, y)
		panel(Rect2(pos - Vector2(88, 107), Vector2(176, 214)), fade(Color("22152e"), u * 0.83), fade(hue, u * (0.85 if focus else 0.28)), 11)
		glow(pos, 140, fade(hue, u * (0.36 if focus else 0.16)))
		var h = (204.0 if focus else 198.0) * (0.87 + 0.13 * u)
		var w = h * (2.0 / 3.0) * maxf(0.025, sin(u * PI * 0.5))
		var rect = Rect2(pos - Vector2(w, h) * 0.5, Vector2(w, h))
		var aperture = Rect2(rect.position + Vector2(w * 0.1308, h * 0.08868), Vector2(w * 0.7384, h * 0.8418))
		draw_texture_rect(Lib.collectible(item.id, true), aperture.grow(0.52), false, fade(Color.WHITE, u))
		draw_texture_rect(POCKET, rect, false, fade(Color.WHITE, u))
		if u > 0.8:
			center(card.name, pos.x, rect.position.y + h * 0.045, 12, CREAM, SERIF, 109, 2)
			if item.first:
				panel(Rect2(pos.x - 86, pos.y - 83, 20, 38), Color("613753"), GOLD, 4)
				center("首", pos.x - 76, pos.y - 73, 12, CREAM, SERIF)
				center("次", pos.x - 76, pos.y - 56, 12, CREAM, SERIF)
			panel(Rect2(pos.x + 46, pos.y + 76, 39, 21), Color("22152eef"), fade(hue, 0.63), 4)
			txt("×" + str(item.quantity), pos.x + 80, pos.y + 86, 13, hue, 2, BODY, 31)
			var pulse = 0.5 + 0.5 * sin(now * 4 + i * 1.65)
			star(pos + Vector2(w * 0.44, - h * 0.29), 4 + 5 * pulse, fade(CREAM, 0.42 + 0.53 * pulse))
			if item.first or focus: star(pos + Vector2(- w * 0.5, h * 0.27), 9 - pulse * 5, hue)
	rule(50, 554, 1052, Color("d7ad7760"))
	txt("点击卡面鉴赏   ·   已全部收入收藏", 54, 596, 16, PALE)
	button("gallery", Rect2(604, 572, 213, 48), "我的收藏", 0, 17, "book")
	button("roll_ten", Rect2(830, 572, 268, 48), "再次十连   × 10", 1, 17, "", Profile.account.cups >= 10 and elapsed >= 0.8)
	picture(Lib.pic("ui/cup.png"), Vector2(872, 596), 22)

func unseal():
	var vp = app.packet
	var t = maxf(0.0, now - app.menu.opening_at)
	var pos = Vector2(576, 324)
	var track = smoothstep(0.04, 0.4, t)
	var open = smoothstep(0.92, 1.4, t) - smoothstep(1.7, 2.65, t)
	var pulse = exp(- absf(t - 1.53) * 6.5) + exp(- absf(t - 2.79) * 6.0)
	var hue = Color("94bbff").lerp(Color("ebadff"), 0.5 + 0.5 * sin(3 * t))
	draw_rect(FULL, Color("080622db"))
	glow(pos, 553, fade(Color("393787"), 0.45 + open * 0.27))
	aurora(pos, hue, 0.25 + 0.44 * pulse)
	for j in 2:
		var r = 301 + j * 12
		ring(pos, r, fade(GOLD, 0.26 - 0.1 * j), 1.0)
		for i in 24:
			var dir = Vector2.from_angle(i * TAU / 24.0 + t * (0.094 - 0.172 * j))
			var p = pos + dir * r
			if not j: line(p, p + dir * (11 if not i % 3 else 4), fade(GOLD, 0.48))
			elif not i % 3: diamond(p, 4.0, fade(CREAM, 0.66))
	for i in 76:
		var a = i * 2.4 + t * 0.053
		var k = fposmod(0.41 * i + t * (0.072 + 0.017 * (i % 6)), 1.0)
		var p = pos + Vector2.from_angle(a) * (204.0 + 462.0 * k)
		var c = GOLD if i % 5 == 0 else hue
		if i % 3 == 0: star(p, (1.0 + i % 6) * sin(k * PI), fade(c, 0.78))
		else: draw_circle(p, (0.6 + i % 2) * sin(k * PI), fade(c, 0.9))
	if open > 0.001:
		glow(pos + Vector2(0, -138), 338, fade(ICE, open * 0.74))
		for j in 31:
			var a = - PI * 0.5 + sin(67.0 * j) * 1.23
			var start = pos + Vector2(44 * sin(j * 73.0), -112)
			var dir = Vector2.from_angle(a)
			var end = start + dir * (216.0 + 66.0 * sin(j * 6.0) + 83.0 * open)
			draw_polygon(PackedVector2Array([start, end, end + dir.orthogonal() * (4.0 + j % 17)]),
				PackedColorArray([fade(CREAM, 0.14 * open), CLEAR, CLEAR]))
	glow(pos, 330, fade(CREAM, 0.45 * pulse))
	if vp.count == 10 and t > 3.52:
		var f = smoothstep(3.52, 3.97, t)
		if f > 0.98: backdrop()
		else: draw_rect(FULL, fade(Color("140b1c"), f * 0.78))
		if t > 3.85:
			input_locked = true
			ten_results(true)
			input_locked = false
	draw_texture_rect(vp.get_texture(), FULL, false, fade(Color.WHITE, track))
	var rip = clampf((t - vp.CRACK) / vp.LENGTH, 0.0, 1.0)
	if rip > 0.0 and rip < 1.0:
		var strength = sin(PI * rip)
		var q = vp.glint
		glow(q, 78 * strength, fade(GOLD, 0.91))
		star(q, 37 * strength, CREAM)
		line(q - Vector2(53 * strength, 0), q + Vector2(53 * strength, 0), fade(CREAM, 0.73 * strength), 1.8)
	for i in 54:
		var x = float(i) / 54.0
		var life = (t - 1.0 - 0.33 * x) / (0.43 + (i % 7) * 0.075)
		if life <= 0.0 or life >= 1.0: continue
		var v = Vector2(116 * sin(i * 73.0), -93 - 198 * absf(sin(i * 3.2)))
		var p = Vector2(425.0 + 302.0 * x, 159.0) + v * life + Vector2(0, 284.0 * life * life)
		var c = ICE if i % 4 else GOLD
		star(p, (3.0 + i % 8) * sin(PI * life), fade(c, 1.0 - life * 0.8))
	if t > 3.48 and vp.count == 1:
		var f = smoothstep(3.48, vp.DURATION, t)
		glow(pos, 810 * f, fade(Color("ffefd1"), f * 0.84))
		draw_rect(FULL, fade(Color("fff5dd"), f * 0.31))
	if vp.count == 1 or t < 3.85: button("skip_packet", Rect2(986, 33, 126, 41), "跳过   »", 0, 16)

func inspection_screen():
	var v = app.viewer
	var id = app.menu.card
	var it = Lib.essence_by_id[id]
	draw_rect(FULL, Color("09071bf1"))
	glow(v.VIEW.get_center(), 502, Color("55528f8c"))
	for i in 42:
		var p = Vector2(19 + fposmod(113.0 * i + sin(now * 0.36 + i) * 8.0, 848.0), fposmod(91.0 * i - 13.0 * now, 648.0))
		star(p, 1.8 + i % 5, fade(GOLD, 0.25 + 0.18 * cos(i + now * 1.6)))
	draw_texture_rect(v.get_texture(), v.VIEW, false)
	panel(Rect2(888, -9, 275, 674), Color("190f23f9"), Color("745449"), 2)
	button("viewer_exit", Rect2(907, 28, 132, 43), "返回", 0, 16, "back")
	txt("礼装鉴赏", 913, 104, 18, GOLD, 0, SERIF)
	txt("NO. %03d" % (Lib.essences.find(it) + 1), 1126, 104, 13, SOFT, 2)
	txt(it.name, 911, 149, 23, CREAM, 0, SERIF, 218)
	rule(912, 178, 211, Color("c5946c66"))
	center("背面   ·   浮雕烫金" if v.is_back() else "正面   ·   虹彩", 1018, 208, 16, ICE, SERIF)
	button("turn_card", Rect2(911, 234, 216, 50), "翻回正面    F" if v.is_back() else "翻到背面    F", 1, 17)
	button("zoom_minus", Rect2(911, 304, 55, 45), "−", 0, 23, "", v.requested > 1.01)
	center("%.0f%%" % (v.requested * 100.0), 1018, 326, 19, CREAM, SERIF)
	button("zoom_plus", Rect2(1072, 304, 55, 45), "+", 0, 23, "", v.requested < 4.99)
	button("fit_card", Rect2(911, 367, 103, 43), "全图", 0, 16)
	button("reset_card", Rect2(1024, 367, 103, 43), "复位", 0, 16)
	button("viewer_mode", Rect2(911, 428, 216, 43), "切换为移动" if v.turning and v.requested > 1.01 else "切换为旋转", 0, 16, "", v.requested > 1.01)
	rule(912, 498, 211, Color("c5946c66"))
	txt("滚轮   缩放局部", 913, 531, 15, PALE)
	txt("左键   旋转" if v.turning or v.requested <= 1.01 else "左键   移动画面", 913, 562, 15, PALE)
	txt("右键   旋转整张卡牌", 913, 593, 15, PALE)

func display_editor():
	var state = app.menu
	var ids = state.draft
	var picks = state.display_choices
	heading("主页展示", "C H A L D E A    /    M Y    G A L L E R Y", "取消")
	txt("已收藏   %d  /  %d" % [picks.size(), Lib.essences.size()], 1104, 49, 16, ICE, 2)
	var mid = Vector2(290, 255)
	glow(mid, 295, Color("5f47ac66"))
	ring(mid, 144, Color("bb99fb60"), 1.2)
	ring(mid, 154, Color("fdd19755"), 1.0)
	for j in 12:
		var a = TAU * j / 12 + now * 0.075
		ring(mid, 160, fade(ICE, 0.34), 1.0, a, a + 0.24)
		star(mid + Vector2.from_angle(a) * 154.0, 4.0, fade(CREAM, 0.73))
	if ids:
		deck.display_stack(self, mid, 180.0, true)
	else:
		present_cover(mid, 158.0, true)
		center("默认卡背", mid.x, mid.y + 140, 17, GOLD, SERIF)
	for i in 3:
		var y = 419 + i * 46
		var enabled = i < ids.size()
		var selected = state.layer == i
		var available = i <= ids.size() and picks.size() > 0
		var label = ["上层", "中层", "下层"][i]
		if ids.size() == 2 and i == 1: label = "下层"
		if i >= ids.size(): label = "位置 " + str(i + 1)
		var r = Rect2(43, y, 273, 40)
		var hot = register("choose_layer/" + str(i), r, available)
		panel(r, Color("673048") if selected and available else (Color("392538") if hot else Color("211529ee")), GOLD if hot or (selected and available) else Color("775464"), 7)
		txt(label, 56, y + 20, 14, GOLD if enabled or available else DISABLED)
		line(Vector2(115, y + 11), Vector2(115, y + 29), fade(GOLD, 0.5))
		var shown_name = Lib.essence_by_id[ids[i]].name if enabled else ("点选右侧礼装" if selected and available else "空位")
		txt(shown_name, 129, y + 20, 16, CREAM if enabled else SOFT, 0, SERIF, 174)
		button("raise_layer/" + str(i), Rect2(324, y, 60, 40), "上移", 0, 14, "", enabled and i > 0)
		button("lower_layer/" + str(i), Rect2(390, y, 60, 40), "下移", 0, 14, "", i + 1 < ids.size())
		button("remove_layer/" + str(i), Rect2(456, y, 62, 40), "移除", 0, 14, "", enabled)
	button("clear_display", Rect2(43, 570, 180, 44), "恢复卡背", 0, 16, "", not ids.is_empty())
	button("save_display", Rect2(235, 570, 283, 44), "保存展示", 1, 18)
	line(Vector2(542, 108), Vector2(542, 614), fade(GOLD, 0.24))
	txt("我的礼装", 567, 123, 21, CREAM, 0, SERIF)
	txt("展示    %d / 3" % ids.size(), 876, 123, 15, GOLD, 2)
	button("random_preview", Rect2(903, 103, 196, 39), "随机中   ·   恢复自选" if state.random_draft else "随机展示", 2 if state.random_draft else 0, 15, "", not picks.is_empty())
	rule(567, 148, 532, Color("ae89565c"))
	if not picks:
		center("还没有收藏的礼装", 835, 279, 23, CREAM, SERIF)
		center("召唤获得的礼装可以放在这里展示", 835, 326, 16, PALE)
		button("summon", Rect2(715, 378, 240, 48), "前往召唤", 1, 17, "target")
		return
	var clip = Rect2(567, 163, 534, 394)
	new_list(clip, 201 * ceili(picks.size() / 4.0) - 8)
	for i in picks.size():
		var id = picks[i]
		var y = floori(i / 4.0) * 201 - round(app.scroll)
		if y >= clip.size.y or y + 193 <= 0: continue
		var r = Rect2((i % 4) * 135.5, y, 127.5, 193)
		var hit = register("place_print/" + id, Rect2(clip.position + r.position, r.size).intersection(clip))
		var active = state.layer < ids.size() and ids[state.layer] == id
		book.rows.append({"kind": "shelf", "id": id, "r": r, "hot": hit, "active": active, "owned": Profile.account.collection[id], "used": ids.count(id)})
	txt("回到主页时随机换组，手动调整后切回自选。" if state.random_draft else "点后排卡片移至最前，再点前排卡片进入鉴赏。", 569, 594, 15, SOFT)
