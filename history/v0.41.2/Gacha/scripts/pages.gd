extends "res://Gacha/scripts/celestial.gd"
const Service = preload("res://Gacha/scripts/service.gd")
const Sequence = preload("res://Gacha/scripts/sequence.gd")
const Card = preload("res://Gacha/scenes/CardView.tscn")
const Table = preload("res://Gacha/scripts/inspect.gd")
const PER_PAGE = 10
var model
var lib
var cards = []
var used = 0
var table
var sequence = Sequence.new()
var state = "lobby"
var since = 0.0
var batch = {}
var index_page = 0
var info_page = 0
var show_words = true
var chosen = ""
var stage = 0
var origin_home = false
var replay = false
var highlight = ""
var detail_from = ""
var busy_time = 0.0
var browse_index = 0
var focus_tag = ""
var tab_cache = ""
var gallery_ids = []
var display_labels = []
var can_draw = true
var slide_x = 0.0
var open_intent = null
var reveal_fx = 0.0
var extract_log = ""

func elapsed(): return maxf(0.0, now - since)

func draw_card(at, key, number, center, height, spin = 0.0, lean = 0.0, roll = 0.0, alpha = 1.0, glare = -2.0, energy = 0.0, words = true):
	var card = cards[at]
	if not card.bind(lib, key, int(number), words): return
	card.pose(center, height, spin, lean, roll, alpha, glare, energy)
	used |= 1 << at

func view_name(id):
	var c = lib.cards.get(id)
	return str(c.name_zh) if c else "卡图未载入"

func stage_caption(n):
	if n == 4: return "满破"
	if n >= 1 and n <= 3: return "第 %d 阶" % n
	return "卡面 %d" % n

func pool_name():
	var plan = model.pool()
	if not plan.ok: return "卡池未就绪"
	if plan.id == "test_0290": return "巴御前 · 演示池"
	return plan.name

func active_example():
	var plan = model.pool()
	if not plan.ok: return ""
	if highlight and lib.cards.has(highlight): return highlight
	if plan.up: return plan.up.keys()[0]
	if model.ledger.data.history:
		var h = model.ledger.data.history[0]
		if h.pool == plan.id:
			var id = h.items[0].id
			if id in lib.cards: return id
	return plan.entries[0].id

func lobby():
	var plan = model.pool()
	var data = model.ledger.data
	var focus_card = active_example()
	var pivot = Vector2(806.0, 291.0)
	var h = 433.0
	sky(0.0, 0.04)
	gradient(Rect2(0, 0, 767, 648), Color("030a1dfd"), Color("08163400"))
	gradient(Rect2(0, 0, 590, 648), Color("030c20c7"), Color("03142b00"))
	fog(Vector2(276, 356), 353, 327, Color("060e239a"))
	var ink = Color("8bdcfe")
	if focus_card: ink = cards[0].tone(lib.cards[focus_card].rarity)
	fog(pivot, 319, 310, fade(Color("3aa6ed"), 0.31))
	guide_ring(pivot, 226, now, ink, 0.82)
	floor_ring(Vector2(806, 505), 240, now, ICE, 0.82)
	var hot = register("preview", Rect2(655, 66, 302, 453), focus_card != "")
	if focus_card:
		var wave = sin(now * 1.34)
		var dz = smoothstep(0.0, 0.43, elapsed())
		var head = lib.cards[focus_card]
		var center = pivot + Vector2(2.0 * cos(now * 0.86), 4.0 * wave + 18 * (1.0 - dz) - tilt.length() * 3.0)
		var glare = fposmod(now * 0.29, 2.7) - 0.53
		var hover_vec = tilt
		var height = h * (0.95 + 0.05 * dz + 0.01 * wave + 0.02 * hover_vec.length())
		draw_card(0, focus_card, model.stage_for(focus_card), center, height, 0.045 * sin(now * 0.81) + hover_vec.x * 0.27, - 0.18 * hover_vec.y, 0.012 * cos(now), 0.36 + 0.64 * dz, glare, 0.8)
		if plan.entries.size() > 1:
			arrow_button("prev_hero", Vector2(614, 291), -1)
			arrow_button("next_hero", Vector2(996, 291), 1)
		fog(Vector2(806, 558), 263, 60, Color("020b23f1"))
		mid(head.name_zh, 806, 550, 25, LIGHT, SERIF, 375, true)
		mid("No. %03d    ·    %s    ·    点击鉴赏" % [int(head.collection_no), head["class"]], 806, 585, 15, ICE, BODY, 370, true)
		for side in [-1, 1]: gem(Vector2(806 + side * minf(206.0, 35.0 + SERIF.get_string_size(head.name_zh, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x * 0.5), 551), 4.2, GOLD, 1.65)
	button("back", Rect2(34, 26, 98, 39), "返回", 5, 16)
	button("import", Rect2(742, 25, 116, 39), "本地卡包", 0, 15)
	button("history", Rect2(870, 25, 116, 39), "召唤记录", 0, 15)
	button("collection", Rect2(998, 25, 118, 39), "我的收藏", 0, 15)
	var x = 74
	txt("C H A L D E A     /     S U M M O N", x + 3, 136, 14, GOLD, 0, SERIF)
	rule(x + 272, 136, 98, LINE)
	gem(Vector2(x + 373, 136), 3.6, GOLD, 1.38)
	txt("从者召唤", x - 2, 198, 63, LIGHT, 0, SERIF, 438, true)
	var title = pool_name()
	if plan.ok:
		txt(title, x + 3, 285, 27, Color("fbe0ae"), 0, SERIF, 276, true)
		button("pools", Rect2(x + 298, 268, 120, 38), "卡池详情", 0, 15)
		var count = plan.entries.size()
		var subtitle = "仅含 1 位从者，十连会获得 10 张同款卡。" if count == 1 else "%d 位从者可召唤，同一从者的卡面一并收藏。" % count
		txt(subtitle, x + 4, 337, 17, Color("d0e5ff"), 0, BODY, 430, true)
		if lib.group_count == 0:
			txt("导入卡包后，可从更多从者中召唤。", x + 4, 370, 16, SOFT, 0, BODY, 423, true)
		elif lib.index.problems:
			txt("已载入 %d 张卡面  ·  查看卡包报告" % lib.image_count, x + 4, 370, 16, GOLD, 0, BODY, 423, true)
		else:
			txt("已载入 %d 张卡面  ·  本机收藏 %d 位" % [lib.image_count, model.collected().size()], x + 4, 370, 16, ICE, 0, BODY, 423, true)
	else:
		txt(plan.error, x + 4, 300, 18, GOLD, 0, BODY, 429)
		button("pools", Rect2(x + 4, 338, 172, 41), "查看卡池配置", 2, 16)
	ornament(285, 419, 412)
	button("draw1", Rect2(x, 456, 188, 64), "召唤 1 次", 2, 23, plan.ok and 1 in plan.choices)
	button("draw10", Rect2(x + 203, 456, 215, 64), "召唤 10 次", 1, 23, plan.ok and 10 in plan.choices)
	mid("免费模拟    ·    不消耗圣杯或 QP", x + 209, 553, 15, Color("d8e1fa"), BODY, 410, true)
	button("arrange", Rect2(x + 95, 579, 228, 40), "布置主页展示", 3, 15)
	if model.ledger.read_only: txt("存档只读", x, 597, 13, GOLD)

func arrow_button(tag, p, direction):
	var hot = register(tag, Rect2(p - Vector2(25, 34), Vector2(50, 68)))
	draw_circle(p, 21.0, Color("061a3ae8"))
	arc(p, 21.0, 0.0, TAU, fade(ICE if hot else GOLD, 0.92 if hot else 0.65), 1.1, 48)
	arrow(p + Vector2(4 * direction, 0), direction, ICE if hot else LIGHT, 7)

func playing():
	var item = sequence.current.items[sequence.index]
	var t = sequence.t
	var q = sequence.turn()
	var opening = (t + Sequence.INTRO) / Sequence.INTRO
	var card = lib.cards[item.id]
	var color = cards[0].tone(item.stars)
	var load_t = smoothstep(- 0.08, 0.55, t)
	var exit_t = smoothstep(Sequence.DURATION - 0.3, Sequence.DURATION, t)
	var energy = clampf(0.7 + sin(clampf(q, 0.0, 1.0) * PI) * 0.4, 0.0, 1.0) * (1.0 - exit_t)
	var intro_k = smoothstep(0.0, 0.93, opening)
	sky(0.0, 0.19)
	gradient(Rect2(0, 0, 1152, 139), Color("01061b98"), Color("061b3700"), true)
	stage_light(CENTER_RING, t, opening, q, energy, color)
	var pop = sin(PI * smoothstep(1.1, 1.85, t))
	var rise = pow(1.0 - load_t, 3.0)
	var center = CENTER_RING + Vector2(0.0, rise * 154.0 - exit_t * 49.0 - pop * 6.0)
	var spin = PI * (1.0 - q) - 0.48 * PI * rise - 0.04 * PI * pop
	var height = (439.0 - 103.0 * rise - 52.0 * sin(q * PI) + 28.0 * pop + 4.0 * sin(now * 3.0)) * (1.0 - exit_t * 0.17)
	var alpha = load_t * (1.0 - exit_t)
	draw_card(0, item.id, item.stage, center, height, spin, rise * 0.49 - 0.13 * sin(q * PI), - 0.08 * rise + 0.022 * pop, alpha, clampf((t - 1.29) * 2.35 - 0.3, -1.0, 2.0), energy)
	reveal_fx = sin(PI * clampf((t - 0.91) / 0.49, 0.0, 1.0))
	if reveal_fx < 0.003: reveal_fx = 0.0
	var label_k = smoothstep(1.2, 1.54, t) * (1.0 - exit_t)
	if label_k > 0.0:
		fog(Vector2(576, 567), 349, 72, fade(INK, 0.99 * label_k))
		mid(card.name_zh, 576, 556, 28, fade(LIGHT, label_k), SERIF, 476, true)
		mid("%s   ·   %s" % [card["class"], "首次获得" if item.first else "累计 %d 张" % int(item.number)], 576, 592, 16, fade(color, label_k), BODY, 492, true)
	txt("重播" if replay else "召唤中", 41, 46, 19, LIGHT, 0, SERIF, 180, true)
	txt("%02d  /  %02d" % [sequence.index + 1, batch.items.size()], 127, 46, 17, GOLD, 0, SERIF)
	button("skip", Rect2(985, 27, 127, 41), "跳过   Esc", 0, 16)
	txt("点击继续", 1107, 603, 15, SOFT, 2)
	if batch.items.size() > 1:
		for i in batch.items.size():
			var x = 47 + 16 * i
			gem(Vector2(x, 603), 5.4 if i == sequence.index else 3.3, GOLD if i <= sequence.index else Color("68849b"), 1.29)

func gallery(results):
	sky(0.0, 0.68)
	var owned = model.collected()
	var total = batch.items.size() if results else owned.size()
	headline("召唤结果" if results else "从者收藏")
	var single = results and total == 1
	if results:
		var first = 0
		for entry in batch.items:
			if entry.first: first += 1
		txt("第 %03d 批    /    %d 张    ·    新获得 %d 位" % [int(batch.serial), total, first], 1110, 46, 17, GOLD, 2, BODY, 532)
	else:
		txt("已收藏  %d / %d" % [owned.size(), lib.ids.size()], 905, 45, 16, ICE, 2)
		button("arrange", Rect2(928, 25, 183, 40), "布置主页展示", 2, 16)
	if not total:
		guide_ring(CENTER, 168, now, GOLD, 0.52, false)
		mid("暂无收藏", 576, 303, 30, LIGHT, SERIF, 370, true)
		mid("完成一次召唤，从者就会出现在这里。", 576, 353, 17, SOFT)
		button("lobby", Rect2(464, 542, 224, 53), "前往召唤", 1, 19)
		return
	if single: single_result(batch.items[0])
	else:
		for i in PER_PAGE:
			var n = (0 if results else index_page * PER_PAGE) + i
			if n >= total: break
			var key = batch.items[n].id if results else owned[n]
			var id_texture = lib.cards.get(key)
			var x = 209 + 183 * (i % 5)
			var y = 189 + 229 * (i / 5)
			var p = Vector2(x, y)
			var hot = register("card/" + str(i), Rect2(x - 82, y - 93, 164, 218), id_texture != null)
			var enter = smoothstep(0.0, 0.34, elapsed() - 0.042 * i) if results else 1.0
			var label = fade(LIGHT, enter)
			if not id_texture:
				panel(Rect2(x - 55, y - 92, 110, 184))
				mid("卡图待载入", x, y, 14, SOFT)
				continue
			var number = int(batch.items[n].number if results else model.ledger.data.inventory[key])
			var is_new = results and batch.items[n].first
			var elevated = 6.0 if hot else 0.0
			var size = 181.0 + (7 if hot else 0)
			var ink = cards[i].tone(id_texture.rarity)
			fog(p, 94.0, 129.0, fade(ink, (0.39 if hot else 0.11) * enter))
			draw_card(i, key, batch.items[n].stage if results else model.stage_for(key), p + Vector2(0, (1.0 - enter) * 25.0 - elevated), size, 0.18 * (1.0 - enter), 0.0, 0.0, enter, fposmod(now * 0.41 - 0.155 * i, 4.0) - 0.94, 0.4 if not hot else 1.0)
			if is_new:
				tag(Vector2(x - 58, y - 80 - elevated), "初获", GOLD, enter)
			if not results or number > 1:
				tag(Vector2(x + 58, y + 72 - elevated), "×%d" % number, ICE, enter)
			mid(view_name(key), x, y + 108, 16, fade(GOLD, enter) if hot else label, SERIF, 169, true)
	if results:
		var again = "再召唤 %d 次" % total
		button("replay", Rect2(172, 568, 161, 50), "重播", 0, 18)
		button("collection", Rect2(345, 568, 171, 50), "我的收藏", 0, 17)
		button("lobby", Rect2(528, 568, 185, 50), "返回卡池", 2, 18)
		button("again", Rect2(725, 568, 255, 50), again, 1, 20, model.pool().get("id", "") == batch.pool)
	else:
		pagination(owned.size(), PER_PAGE, 590, index_page)
		button("history", Rect2(43, 570, 143, 42), "召唤记录", 0, 15)
		button("lobby", Rect2(930, 570, 177, 42), "返回卡池", 2, 16)

func tag(p, s, c, k):
	var left = s == "初获"
	var x = p.x + (-13 if left else 14)
	var w = clampf(17 + 8 * s.length(), 32, 61)
	panel(Rect2(x - w * 0.5, p.y - 12, w, 25), fade(INK, 0.98 * k), fade(c, 0.82 * k), 4)
	mid(s, x, p.y, 13, fade(c, k), BODY, w - 4)

func single_result(item):
	if not lib.cards.has(item.id):
		mid("卡图未载入，请检查本地卡包", 576, 312, 20)
		return
	var c = lib.cards[item.id]
	var x = 391
	var pivot = Vector2(x, 319)
	var ink = cards[0].tone(c.rarity)
	var k = 0.12 + 0.88 * smoothstep(0.0, 0.48, elapsed())
	guide_ring(pivot, 194.0, now, ink, 0.64)
	fog(pivot, 250.0, 291.0, fade(ink, 0.15))
	var hot = register("card/0", Rect2(258, 92, 265, 454))
	draw_card(0, item.id, item.stage, pivot, 416.0 + (7 if hot else 0), 0.23 * (1.0 - k), 0.0, 0.0, k, fposmod(elapsed() * 0.63, 3.0) - 0.44, 0.68)
	var m = 792
	star_row(Vector2(m, 186), c.rarity, 21)
	mid(c.name_zh, m, 251, 34, LIGHT, SERIF, 386, true)
	mid("%s    /    No. %03d" % [c["class"], int(c.collection_no)], m, 308, 18, ICE, SERIF)
	ornament(m, 347, 270)
	mid("首次获得" if item.first else "累计获得 %d 张" % int(item.number), m, 388, 19, GOLD)
	button("open_result", Rect2(m - 108, 433, 216, 46), "放大鉴赏", 2, 18)

func pagination(total, n, y, current):
	var count = maxi(1, ceili(float(total) / n))
	if count == 1:
		mid("1  /  1", 576, y, 16, SOFT)
		return
	button("prev", Rect2(411, y - 19, 97, 39), "上一页", 0, 15, current > 0)
	mid("%d  /  %d" % [current + 1, count], 576, y, 17, ICE, SERIF)
	button("next", Rect2(644, y - 19, 97, 39), "下一页", 0, 15, current < count - 1)

func inspect_screen():
	var c = lib.cards[chosen]
	var back = table.is_back()
	sky(0.0, 0.77)
	var pos = Vector2(444, 324)
	fog(pos, 456, 498, Color("2555917d"))
	if table.requested <= 1.01:
		guide_ring(pos, 257, now, ICE, 0.33, false)
	draw_texture_rect(table.get_texture(), table.VIEW, false)
	panel(Rect2(888, -8, 274, 665), Color("08132bf7"), Color("d0b88197"), 3)
	button("back", Rect2(910, 19, 102, 38), "返回", 5, 16)
	txt("No. %03d" % int(c.collection_no), 1126, 38, 16, SOFT, 2, SERIF)
	txt(c.name_zh, 910, 91, 24, LIGHT, 0, SERIF, 218)
	txt(c["class"], 910, 129, 16, GOLD, 0, SERIF, 118)
	star_row(Vector2(1078, 129), c.rarity, 13)
	rule(911, 153, 218)
	var q = c.stages.find(int(stage))
	var caption = stage_caption(stage)
	if c.stages.size() > 1:
		button("prior_stage", Rect2(910, 165, 44, 36), "〈", 0, 16)
		button("next_stage", Rect2(1083, 165, 44, 36), "〉", 0, 16)
		mid(caption + "   %d/%d" % [q + 1, c.stages.size()], 1019, 183, 15, ICE, BODY, 120)
	else: mid(caption + "    ·    1 / 1", 1019, 183, 16, ICE)
	var label = "翻回正面    F" if back else "翻到背面    F"
	button("flip", Rect2(909, 213, 219, 47), label, 1, 18)
	button("minus", Rect2(909, 274, 53, 40), "−", 0, 21, table.requested > 1.01)
	button("plus", Rect2(1075, 274, 53, 40), "+", 0, 21, table.requested < 4.99)
	mid("%.0f%%" % (table.requested * 100), 1019, 294, 19, LIGHT, SERIF)
	button("fit", Rect2(909, 327, 104, 39), "全图", 0, 16)
	button("reset", Rect2(1024, 327, 104, 39), "复位", 0, 16)
	button("words", Rect2(909, 376, 104, 39), "隐藏文字" if show_words else "显示文字", 0, 15, not back)
	button("turn", Rect2(1024, 376, 104, 39), "改为平移" if table.turning else "改为旋转", 0, 15, table.requested > 1.01)
	rule(910, 435, 219)
	var qty = int(model.ledger.data.inventory.get(chosen, 0))
	mid("已获得 %d 张" % qty if qty else "卡面预览  ·  尚未获得", 1019, 459, 15, SOFT)
	button("place", Rect2(909, 482, 219, 45), "设为主页展示", 2, 17, qty > 0)
	txt("滚轮   缩放局部", 912, 553, 14, SOFT)
	txt("左键   旋转" if table.turning or table.requested <= 1.01 else "左键   平移", 912, 581, 14, SOFT)
	txt("右键   旋转整张卡牌", 912, 609, 14, SOFT)
	if not table.source.back_tex and back:
		mid("缺少卡背", 444, 309, 26, GOLD, SERIF)
		mid(c.back, 444, 357, 15, LIGHT, BODY, 320)
	elif not table.source.layers.illustration:
		mid("卡图读取失败 · 请检查本地卡包", 444, 534, 17, LIGHT, BODY, 370, true)

func records():
	sky(0.0, 0.78)
	headline("召唤记录")
	var log = model.ledger.data.history
	txt("保留最近 %d 批   ·   点击查看结果" % model.ledger.HISTORY_LIMIT, 1111, 46, 15, SOFT, 2)
	if not log:
		mid("暂无召唤记录", 576, 304, 26, LIGHT, SERIF)
		button("lobby", Rect2(469, 387, 214, 51), "前往召唤", 1, 19)
		return
	for i in 6:
		var n = index_page * 6 + i
		if n >= log.size(): break
		var b = log[n]
		var y = 132 + 75 * i
		var r = Rect2(57, y - 32, 1038, 66)
		var hot = register("record/" + str(n), r)
		panel(r, Color("193a61") if hot else Color("0d203ee8"), GOLD if hot else Color("7091bc72"))
		txt("#%04d" % int(b.serial), 82, y - 1, 17, GOLD, 0, SERIF)
		txt(b.name, 180, y - 11, 16, LIGHT, 0, SERIF, 238)
		txt(str(b.get("time", "")).left(16), 180, y + 13, 13, SOFT)
		var first = 0
		for j in b.items.size():
			var row = b.items[j]
			if row.first: first += 1
			var c = cards[0].tone(row.stars)
			gem(Vector2(449 + 34 * j, y), 12, fade(c, 0.9), 1.41)
			gem(Vector2(449 + 34 * j, y), 10, NAVY, 1.41)
			mid(str(int(row.stars)), 449 + 34 * j, y, 12, c)
		txt("%d 张   ·   新获得 %d 位" % [b.items.size(), first], 839, y, 15, ICE, 0, BODY, 210)
		arrow(Vector2(1064, y), 1, GOLD, 6.0)
	pagination(log.size(), 6, 590, index_page)

func library_screen():
	sky(0.0, 0.72)
	headline("本地卡包")
	txt("仅从本机读取    /    原文件不会被修改", 1114, 45, 15, SOFT, 2)
	var index = lib.index
	for i in 3:
		var x = 227 + 350 * i
		mid(str([index.paths.size(), lib.group_count, lib.image_count][i]), x, 143, 37, GOLD, SERIF)
		mid(["ZIP 压缩包", "本地从者", "有效卡面"][i], x, 188, 15, SOFT)
		if i < 2: draw_line(Vector2(x + 175, 117), Vector2(x + 175, 188), LINE)
	panel(Rect2(68, 226, 1017, 262), Color("06142cda"), Color("7ca6d177"))
	txt("将原始 ZIP 放进与 Chaldea.exe 同级的 Servants 文件夹，无需解压。", 94, 259, 18, LIGHT)
	txt("按从者 ID 和序号分组，例如 100100_1.png 与 100100_6.png 属于同一位从者。", 94, 293, 15, SOFT)
	rule(94, 320, 962)
	var status = "尚无本地卡包，当前可体验巴御前演示池。"
	if index.paths or index.files_seen:
		status = "扫描完成    ·    发现 %d 张图片    ·    合并重复 %d 张    ·    提示 %d 条" % [index.files_seen, lib.duplicate_count, index.problems.size()]
	txt(status, 94, 350, 17, ICE, 0, SERIF, 956)
	var names = PackedStringArray()
	for p in index.paths: names.append(p.get_file())
	if names: txt("   /   ".join(names), 94, 385, 16, LIGHT, 0, BODY, 945)
	else: txt("可直接拖入多个 ZIP，或使用下方按钮选择。", 94, 385, 16, SOFT)
	if index.problems:
		txt(index.problems[0], 94, 425, 15, Color("ffb890"), 0, BODY, 940)
		if index.problems.size() > 1: txt(index.problems[1], 94, 455, 15, Color("ffb890"), 0, BODY, 940)
	else: txt("可识别 %d 条从者资料，仅已载入卡图的从者参与模拟。" % lib.records.size(), 94, 440, 15, SOFT)
	button("folder", Rect2(68, 526, 192, 49), "打开文件夹", 0, 17)
	button("choose_files", Rect2(273, 526, 184, 49), "选择 ZIP", 0, 17)
	button("report", Rect2(470, 526, 189, 49), "导出检查记录", 0, 16)
	button("rescan", Rect2(672, 526, 190, 49), "重新扫描", 2, 18)
	button("lobby", Rect2(875, 526, 210, 49), "返回卡池", 1, 18)
	if model.ledger.data.files: button("clear_paths", Rect2(442, 587, 268, 36), "取消额外路径的关联", 3, 14)

func probabilities():
	sky(0.0, 0.8)
	headline("卡池详情")
	txt("基础概率    ·    同一从者的不同卡面共用一次权重", 1114, 44, 15, SOFT, 2)
	var plan = model.pool()
	var pools = model.plans
	var name = str(lib.pools[model.choice].get("name", "卡池配置无效"))
	var pages = pools.size()
	if pages > 1:
		arrow_button("prev_pool", Vector2(382, 124), -1)
		arrow_button("next_pool", Vector2(770, 124), 1)
	mid(name, 576, 121, 24, GOLD, SERIF, 318)
	if not plan.ok:
		mid(plan.error, 576, 322, 21, LIGHT, SERIF, 870)
		button("import", Rect2(445, 449, 262, 49), "检查本地卡包", 2, 18)
		return
	var grouped = {}
	for entry in plan.entries: grouped[entry.rarity] = grouped.get(entry.rarity, 0.0) + entry.probability
	var rarity = []
	for n in range(5, -1, -1):
		if grouped.has(n): rarity.append("%d星  %.2f%%" % [n, 100.0 * grouped[n]])
	mid("     ".join(rarity), 576, 171, 16, ICE, BODY, 1030)
	var conditions = PackedStringArray()
	if plan.ten: conditions.append("十连至少一张 %d 星及以上%s" % [int(plan.ten.min_rarity), " UP" if plan.ten.get("featured_only", false) else ""])
	if plan.pity: conditions.append("累计保底 %d / %d · %d 星及以上%s" % [int(model.ledger.data.pity.get(plan.group, 0)), int(plan.pity.after), int(plan.pity.min_rarity), " UP" if plan.pity.get("featured_only", false) else ""])
	if not conditions: conditions.append("有放回抽取，未启用保底")
	mid("     ".join(conditions), 576, 205, 15, SOFT, BODY, 965)
	for i in 14:
		var n = info_page * 14 + i
		if n >= plan.entries.size(): break
		var row = plan.entries[n]
		var c = lib.cards[row.id]
		var x = 64 + 519 * (i % 2)
		var y = 257 + (i / 2) * 43
		var box = Rect2(x, y - 20, 502, 39)
		var hot = register("rate/" + str(n), box)
		if hot: panel(box, Color("193154"), Color("8cbdde81"), 4)
		else: rule(x + 4, y + 20, 494, Color("58719a66"))
		txt("UP" if row.featured else "%d★" % row.rarity, x + 11, y, 14, GOLD if row.featured else cards[0].tone(row.rarity))
		txt(c.name_zh, x + 54, y, 16, LIGHT, 0, SERIF, 229)
		txt(c["class"], x + 294, y, 13, SOFT, 0, BODY, 89)
		txt("%.4f%%" % (100.0 * row.probability), x + 485, y, 15, ICE, 2)
	pagination(plan.entries.size(), 14, 588, info_page)
	button("lobby", Rect2(869, 565, 216, 46), "选用此卡池", 1, 18)
	txt("卡池 %d / %d" % [model.choice + 1, pages], 76, 589, 15, SOFT)

func staging():
	sky(0.0, 0.69)
	headline("主页展示")
	var line = model.ledger.data.home
	var placing = state == "place" and chosen != ""
	var setting = model.ledger.data
	var current = "随机从者" if setting.random else "自选从者"
	if not setting.visible: current = "原礼装展示"
	txt("当前    /    " + current, 1111, 46, 16, ICE, 2)
	if placing:
		mid("将「%s」%s 放到哪一层？" % [view_name(chosen), stage_caption(stage)], 576, 121, 22, GOLD, SERIF, 905)
	else: mid("选择收藏中的卡面，可在主页陈列一至三张。", 576, 121, 17, SOFT)
	for i in 3:
		var x = 285 + 290 * i
		var exists = i < line.size()
		var ready = exists and lib.cards.has(line[i].id)
		var target = Rect2(x - 113, 158, 226, 287)
		var hot = register("assign/" + str(i) if placing else "look/" + str(i), target, i <= line.size() if placing else ready)
		panel(target, Color("122952cd") if hot else Color("0a1a36c8"), GOLD if hot else Color("7593bbad"), 10.0)
		var tier = ["上层", "中层", "下层"][i]
		mid(tier, x, 182, 16, GOLD, SERIF)
		if ready:
			var r = line[i]
			var art_number = int(r.stage)
			if art_number not in lib.cards[r.id].stages: art_number = lib.cards[r.id].ascension
			draw_card(i, r.id, art_number, Vector2(x, 305), 194.0, 0.0, 0.0, 0.0, 1.0, fposmod(now * 0.31 + i, 4.0) - 0.8)
			mid(view_name(r.id) + "  ·  " + stage_caption(art_number), x, 425, 14, LIGHT, BODY, 203)
		elif exists:
			mid("卡图未载入", x, 301, 15, SOFT)
		else:
			mid("＋", x, 287, 37, SOFT)
			mid("空位", x, 338, 16, SOFT)
		if placing:
			button("put/" + str(i), Rect2(x - 101, 461, 202, 42), "替换" + tier if exists else "放入" + tier, 2 if i <= line.size() else 0, 16, i <= line.size())
		else:
			button("raise/" + str(i), Rect2(x - 108, 461, 68, 40), "上移", 0, 14, exists and i > 0)
			button("lower/" + str(i), Rect2(x - 34, 461, 68, 40), "下移", 0, 14, i + 1 < line.size())
			button("remove/" + str(i), Rect2(x + 40, 461, 68, 40), "移除", 0, 14, exists)
	if placing:
		mid("同一从者的不同卡面各占用一张收藏，点击已有位置可替换。", 576, 564, 16, SOFT)
	else:
		button("old_home", Rect2(91, 552, 177, 46), "恢复礼装", 0, 17)
		button("random_home", Rect2(280, 552, 176, 46), "随机从者", 0, 17, not model.collected().is_empty())
		button("collection", Rect2(468, 552, 177, 46), "选择卡面", 2, 17)
		button("manual_home", Rect2(657, 552, 187, 46), "使用自选", 2, 17, not line.is_empty())
		button("home", Rect2(856, 552, 207, 46), "返回主页", 1, 18)

func arrow_step(delta):
	if state == "inspect":
		var steps = lib.cards[chosen].stages
		stage = steps[posmod(steps.find(stage) + delta, steps.size())]
	elif state == "pools": info_page = clampi(info_page + delta, 0, maxi(0, ceili(float(model.pool().get("entries", []).size()) / 14) - 1))
	elif state in ["history", "collection"]:
		var total = model.ledger.data.history.size() if state == "history" else model.collected().size()
		index_page = clampi(index_page + delta, 0, maxi(0, ceili(float(total) / (6.0 if state == "history" else 10.0)) - 1))
	elif state == "lobby" and model.pool().ok:
		var options = model.pool().entries
		var i = 0
		var id = active_example()
		while i < options.size() and options[i].id != id: i += 1
		highlight = options[posmod(i + delta, options.size())].id
