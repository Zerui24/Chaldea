extends "res://ui/workshop_menu.gd"

const HOME_SKY = preload("res://ui/home_sky.png")

func home_sky():
	var dx = 230.0
	draw_rect(Rect2(0, 0, dx, 648), Color("0b1633"))
	draw_texture_rect(HOME_SKY, Rect2(dx, 0, 1152, 648), false)
	ramp(Rect2(dx, 0, 678.0 - dx, 648), Color("0b1633ff"), Color("0b163300"))
	ramp(Rect2(0, 0, 493, 648), Color("0a10258c"), Color("0a102500"))
	ramp(Rect2(0, 0, 1152, 112), Color("07163094"), Color("06163700"), true)
	ramp(Rect2(0, 371, 1152, 277), Color("06132f00"), Color("09152ce8"), true)
	var mid = Vector2(806, 287)
	glow(mid, 310, Color("10133e75"))
	for i in 28:
		var p = Vector2(fposmod(i * 389 + now * 5 + 4 * sin(now * 0.7 + i), 1152), 648 - fposmod(i * i * 77 + now * (6 + i % 11), 648))
		star(p, (1.6 + i % 4) * (0.88 + 0.22 * cos(now * 1.2 + i)), fade(ICE if i % 3 else CREAM, 0.4 + 0.29 * sin(now + i)))
	draw_set_transform(Vector2(806, 483), 0.0, Vector2(1, 0.052))
	glow(Vector2.ZERO, 277, Color("cfeaff8c"))
	home_transform()

func backdrop():
	if app.page == "home":
		home_sky()
		return
	draw_texture_rect(Lib.pic("maps/bridge.webp"), FULL, false)
	ramp(Rect2(0, 353, 1152, 295), Color("0c071b00"), Color("080718fa"), true)
	ramp(Rect2(0, 0, 1152, 140), Color("100913bb"), Color("0f061200"), true)
	ramp(Rect2(0, 0, 700, 648), Color("110918fd"), Color("12081400"))
	ramp(Rect2(0, 0, 540, 648), Color("1c0a19cc"), Color("21081700"))
	for i in 37:
		var x = fposmod(i * 389 + now * 17 + 9 * sin(now * 1.2 + i), 1152)
		var y = 648 - fposmod(i * i * 77 + now * (18 + i % 21), 648)
		draw_rect(Rect2(floorf(x), floorf(y), 1 + i % 3, 2), Color("ff925699") if i % 3 else Color("ffcc8cba"))
	if app.page == "formation" and Profile.available(app.hero): hero_foreground()
	else: draw_rect(FULL, Color("0d0917bc"))

func present_cover(mid, width, editing = false):
	var cover = app.ui.cover
	if not cover.visible: return
	var a = now * 1.32
	var point = mid + Vector2(0.0, (1.6 if editing else 5.7) * sin(a))
	var aim = Vector2.ZERO
	if not editing:
		var target = Rect2(point - Vector2(width * 0.5, width * 0.75), Vector2(width, width * 1.5))
		if register("edit_cover", target):
			aim = ((cursor - point) / target.size * 2.0).clamp(- Vector2.ONE, Vector2.ONE)
	cover.position = point
	cover.rotation = 0.012 * sin(now * 0.74)
	cover.scale = Vector2.ONE * width / cover.texture.get_width() * (1.0 + 0.006 * sin(a - 0.4))
	cover.material.set_shader_parameter("seconds", now)
	cover.material.set_shader_parameter("tilt", Vector2(0.041 * sin(0.89 * now) - aim.y * 0.078, 0.128 * cos(0.81 * now) + aim.x * 0.12))

func hero_foreground():
	var h = Lib.roster[app.hero]
	var fit = layout(h.id, app.demo)
	var pos = Vector2(fit.x, 261)
	var hue = Color(h.accent)
	glow(pos, 324, Color("130f32ed"))
	glow(pos, 280, Color("1b79c487"))
	var cool = hue.lerp(Color("b8deff"), 0.44)
	ring(pos, 184, fade(cool, 0.39), 1.2)
	ring(pos, 177, fade(cool, 0.44), 0.9)
	ring(pos, 159, fade(cool, 0.21), 1)
	for i in 12:
		var a = now * 0.043 + i * TAU / 12
		ring(pos, 188, fade(cool, 0.56), 1.7, a + 0.07, a + 0.39)
		var dot = pos + Vector2.from_angle(a) * 181
		draw_circle(dot, 2.7, Color("ffe2b7c9"))
		if i % 3 == 0: ring(dot, 6.0, Color("ffe0a982"), 0.95)
	for i in 72:
		var u = Vector2.from_angle(now * 0.043 + i * TAU / 72)
		if i % 6: line(pos + u * 174, pos + u * (167 if i % 3 == 0 else 171), fade(cool, 0.36), 1)
	for i in 3:
		var a = now * 0.034 + i * TAU / 3
		line(pos + Vector2.from_angle(a) * 158, pos + Vector2.from_angle(a + TAU / 3) * 158, fade(cool, 0.25))
		line(pos - Vector2.from_angle(a) * 158, pos - Vector2.from_angle(a + TAU / 3) * 158, fade(cool, 0.25))
	var base = Vector2(pos.x, 452)
	glow(base, 200, Color("18409d77"))
	draw_set_transform(base, 0, Vector2(1, 0.175))
	draw_circle(Vector2.ZERO, 197, Color("1e468b35"))
	for r in [158, 196, 208]: ring(Vector2.ZERO, r, fade(ICE, 0.51), 2.7)
	for i in 18:
		var a = - now * 0.17 + i * TAU / 18
		ring(Vector2.ZERO, 183, fade(ICE, 0.48), 4.2, a + 0.02, a + 0.3)
	home_transform()
	for i in 29:
		var elevation = fposmod(i * 78.7 + now * (12 + i % 16), 424)
		var dot = Vector2(pos.x - 262 + fposmod(i * 343.786 + now * 8, 520), 487 - elevation)
		var v = 0.56 + 0.44 * sin(now * 1.38 + i)
		star(dot, (2 + i % 4) * v, fade(GOLD if i % 2 else ICE, 0.32 + 0.54 * v))
	demo_actor(h, maxf(0, now - app.demo_at), app.demo)

func home_button(cmd, y, title, id, main):
	var r = Rect2(92, y, 349, 56 if main else 51)
	var hot = register(cmd, r)
	var col = Color("421c2d") if main else CREAM
	var surface = Color("e5b670") if main else Color("54162de6")
	var border = Color("ffe6b1") if main else Color("c3905e")
	if hot:
		surface = surface.lightened(0.15)
		panel(r.grow(4), Color("eeaa5f15"), Color("ffdd8763"), 13)
	panel(r, surface, border, 9)
	if main:
		ramp(r.grow(-2), Color("ffedbe9c"), Color("ffd68800"))
		rule(103, y + 2, 327, Color("ffefc3a8"))
	else: ramp(r.grow(-2), Color("a33e543b"), Color("1a122700"))
	var mid = r.get_center()
	glyph(id, Vector2(124, mid.y), 1.05, col if main else GOLD)
	line(Vector2(151, mid.y - 10), Vector2(151, mid.y + 10), fade(col, 0.3))
	txt(title, 173, mid.y - 1, 21 if main else 19, col, 0, SERIF)
	chevron(Vector2(413 + (3 if hot else 0), mid.y), 7, col)

func empty_servants(pos, missing):
	var y = sin(now * 1.14) * 4.0
	var mid = pos + Vector2(0, y)
	var r = Rect2(mid - Vector2(122, 189), Vector2(244, 378))
	var hot = register("empty_spirit_card", r)
	glow(mid, 210, Color("102251ba"))
	panel(r, Color("081634dc"), GOLD if hot else Color("cba15fbf"), 14)
	panel(r.grow(-7), CLEAR, Color("efd59162"), 10)
	var p = mid - Vector2(0, 42)
	glow(p, 90, Color("7fc4fc38"))
	for k in [53, 61]:
		ring(p, k, fade(GOLD, 0.63 if k == 53 else 0.35), 1.2)
	for i in 8:
		var a = i * PI / 4.0 + now * 0.17
		diamond(p + Vector2.from_angle(a) * 61.0, 3.2 if i % 2 == 0 else 2.0, GOLD)
	glyph("summon", p, 2.8, ICE if not hot else CREAM)
	center("卡图未载入" if missing else "尚未收藏从者", mid.x, mid.y + 66, 20, CREAM, SERIF)
	center("请检查本地卡包" if missing else "召唤后可在此展示", mid.x, mid.y + 98, 15, PALE)
	for side in [-1, 1]: diamond(mid + Vector2(0, side * 163), 4.2, GOLD)

func home():
	wallet(39, 29)
	button("settings", Rect2(1000, 29, 110, 37), "设置", 0, 15, "gear")
	txt("C H A L D E A    /    S U R V I V A L", 94, 155, 13, GOLD, 0, SERIF)
	rule(353, 157, 85, Color("d8ad657d"))
	draw_circle(Vector2(439, 157), 2, GOLD)
	txt("人理修复", 91, 216, 74, Color("070d28"), 0, SERIF)
	txt("人理修复", 90, 212, 74, Color("ffedc8"), 0, SERIF)
	txt("第一部", 96, 277, 17, GOLD, 0, SERIF)
	rule(166, 279, 32, Color("d8ad65ae"))
	txt("上篇    ·    中篇    ·    下篇", 215, 277, 16, Color("ecd5c1"), 0, SERIF)
	home_button("formation", 317, "开始游戏", "sword", true)
	home_button("bench", 384, "达芬奇工坊", "hammer", false)
	if pending_medals(): notice_dot(Vector2(397, 405))
	home_button("records", 447, "迦勒底图鉴", "book", false)
	button("spirit_pool", Rect2(92, 510, 169, 45), "从者召唤", 0, 17, "summon")
	button("summon", Rect2(272, 510, 169, 45), "礼装召唤", 0, 17, "cards")
	button("exit_title", Rect2(92, 567, 349, 41), "退出游戏", 3, 16, "power")
	var shown = Profile.displayed()
	var pivot = Vector2(806, 287)
	var title = "星辉典藏"
	var service = app.summons.active
	var has_spirits = app.summons.stack and app.summons.stack.visible
	if has_spirits:
		if service.session_home: title = app.summons.stack.present(self)
		else:
			title = "从者陈列"
			empty_servants(pivot, not service.ledger.data.inventory.is_empty())
	elif shown:
		app.ui.deck.display_stack(self, pivot, 262.0)
		title = Lib.essence_by_id[shown[app.ui.deck.title_slot(now)]].name
	else: present_cover(pivot, 247.0)
	draw_set_transform(Vector2(806, 529), 0.0, Vector2(1.0, 0.23))
	glow(Vector2.ZERO, 282, Color("09132df4"))
	home_transform()
	var title_w = minf(342.0, text_width(title, 22, SERIF))
	for side in [-1, 1]:
		var point = Vector2(806 + side * (title_w * 0.5 + 25), 529)
		diamond(point, 4.0, GOLD)
		line(point + Vector2(8 * side, 0), point + Vector2(69 * side, 0), fade(GOLD, 0.59))
	center(title, 806, 528, 22, CREAM, SERIF, 342, 3)
	var visible_set = not service.session_home.is_empty() if has_spirits else not Profile.account.collection.is_empty()
	if visible_set:
		var random_on = service.ledger.data.random if has_spirits else Profile.account.random_show
		var count = service.collected().size() if has_spirits else Profile.account.collection.size()
		button("spirit_setup" if has_spirits else "showcase", Rect2(595, 560, 135, 42), "布置展示", 0, 15, "book")
		button("spirit_shuffle" if has_spirits else "shuffle_home", Rect2(740, 560, 120, 42), "换一组" if random_on else "随机展示", 2, 15, "", count > 1 or not random_on)
	else:
		button("spirit_empty" if has_spirits else "showcase", Rect2(595, 560, 265, 42), ("检查本地卡包" if service.ledger.data.inventory else "前往从者召唤") if has_spirits else "布置礼装展示", 0, 16, "summon" if has_spirits else "book")
	button("switch_display", Rect2(870, 560, 147, 42), "切换至礼装" if has_spirits else "切换至从者", 0, 15, "swap")
	txt("v" + ProjectSettings.get_setting("application/config/version") + "    /    PC", 1110, 616, 12, Color("b6acb9"), 2)
	if Profile.account.runs:
		txt("出击  " + comma(Profile.account.runs) + "  次      ·      最高击破  " + comma(Profile.account.best), 94, 627, 13, Color("bca6ae"))

func roster_entry(i, r):
	var h = Lib.roster[i]
	var hot = register("hero/" + str(i), r)
	var active = app.hero == i
	var hue = Color(h.accent)
	var mid = r.get_center()
	var x = r.position.x
	var y = r.position.y
	panel(r, Color("60213b") if active else (Color("392435") if hot else Color("251827")), GOLD if active else (BORDER if hot else Color("60424f")), 10, 2 if active else 1)
	if r.size.x > 300:
		var face = Vector2(x + 107, mid.y)
		glow(face, 107, fade(hue, 0.36))
		ring(face, 75, fade(hue, 0.52), 1.3)
		ring(face, 80, fade(GOLD, 0.24))
		picture(Lib.portrait(h.id), face, 132)
		picture(Lib.icon(h.weapon), face + Vector2(50, 48), 52)
		txt(h.role, x + 211, mid.y - 44, 13, GOLD, 0, SERIF, 181)
		txt(h.name, x + 210, mid.y - 8, 29, CREAM, 0, SERIF, 182)
		rule(x + 210, mid.y + 21, 163, fade(GOLD, 0.45))
		txt(h.weaponName, x + 211, mid.y + 45, 16, PALE, 0, BODY, 174)
		return
	var large = r.size.y >= 130
	var face = Vector2(mid.x, mid.y - (21 if large else 13))
	glow(face, minf(84.0, r.size.x * 0.46), fade(hue, 0.28 if active or hot else 0.13))
	if large: ring(face, 55, fade(hue, 0.41))
	picture(Lib.portrait(h.id), face, 100 if large else minf(77.0, r.size.y - 34))
	if active: chevron(Vector2(r.end.x - 18, y + 21), 5, GOLD)
	picture(Lib.icon(h.weapon), Vector2(x + 20, y + 21), 34 if large else 30)
	center(h.name, mid.x, r.end.y - (46 if large else 17), 18 if large else 16, CREAM, SERIF, r.size.x - 12)
	if large: center(h.weaponName, mid.x, r.end.y - 20, 13, GOLD, BODY, r.size.x - 12)

func formation():
	var h = Lib.roster[app.hero]
	var ids = Profile.account.owned
	var count = ids.size()
	panel(Rect2(38, 24, 466, 600), Color("160e20ed"), Color("a878595c"), 16)
	txt("演练选人" if app.training else "从者选择", 66, 62, 26, CREAM, 0, SERIF)
	txt("已召入    %d  /  %d" % [count, Lib.roster.size()], 472, 65, 14, GOLD, 2)
	var cols = clampi(count, 1, 3)
	var w = (423.0 - (cols - 1) * 9.0) / cols
	var height = 191.0 if count <= 3 else (102.0 if count <= 6 else 91.0)
	for slot in count:
		var row = floori(slot / 3.0)
		var indent = maxi(0, cols - (count - row * 3)) * 0.5 * (w + 9) if count <= 6 else 0.0
		var x = 59 + indent + slot % 3 * (w + 9.0)
		var y = 91 + row * (height + 7.0)
		roster_entry(ids[slot], Rect2(x, y, w, height))
	if count < Lib.roster.size():
		if count <= 6:
			var y = 335
			picture(Lib.pic("ui/cup.png"), Vector2(83, y), 28)
			txt("圣杯   " + comma(Profile.account.cups), 109, y, 17, CREAM, 0, SERIF, 166)
			button("grail", Rect2(301, y - 21, 180, 42), "圣杯商店", 2, 16)
		else:
			var x = 59 + (count - 6) * 144
			var r = Rect2(x, 287, 482 - x, 91)
			var hot = register("grail", r)
			panel(r, Color("442738") if hot else Color("27192b"), BORDER, 9)
			picture(Lib.pic("ui/cup.png"), r.get_center() - Vector2(0, 13), 31)
			center("圣杯商店", r.get_center().x, 352, 16, GOLD, SERIF)
	center(h.about, 269, 399, 13, PALE, BODY, 415)
	var data = [["HP", h.hp], ["攻击", h.attack], ["移速", h.speed], ["间隔", str(h.delay) + " s"]]
	for i in 4:
		var x = 68 + i * 103
		txt(data[i][0], x, 432, 13, SOFT)
		txt(fmt(data[i][1]) if i < 3 else data[i][1], x + 37, 431, 16, CREAM)
	rule(64, 453, 411, Color("694354"))
	txt(h.passive, 67, 472, 16, GOLD, 0, SERIF, 177)
	txt("每 10 级" + h.perk + " +" + fmt(h.rate) + "%", 475, 473, 14, PALE, 2, BODY, 218)
	txt(h.np, 67, 500, 16, GOLD, 0, SERIF, 400)
	paragraph(h.special, 68, 524, 409, 14, PALE, 19, 2)
	button("back", Rect2(61, 567, 117, 41), "返回", 0, 16, "back")
	button("practice/0" if app.training else "stages", Rect2(190, 567, 291, 41), "进入演练" if app.training else "选择关卡", 1, 18)
	var mid = clampf(layout(h.id, app.demo).x, 762, 909)
	var yy = 501 if not app.training else 484
	center(h.title, mid, yy, 22, CREAM, SERIF, 391, 3)
	center(h.role + "    /    " + h.weaponName, mid, yy + 29, 13, GOLD, BODY, 397, 2)
	var icons = {"idle": "待机", "walk": "行走", "slash": "斩击", "strike": "攻击", "np": "宝具", "sweep": "横扫", "guard": "架盾", "spin": "滚花", "cut": "剑斩", "shoot": "开枪", "throw": "双投"}
	if h.id == "lancelot": icons.strike = "横扫"
	var tabs = []
	for m in demo_keys(h.id): tabs.append(icons[m])
	var width = minf(482.0, tabs.size() * 87.0)
	side_tabs(tabs, "demo", clampf(mid - width * 0.5, 523.0, 1125.0 - width), yy + 52, width, 38, app.demo, 15)
	if app.training and Profile.available(app.hero): button("practice/4", Rect2(mid - 103, 586, 206, 36), "试用王之财宝", 0, 15)

func boss_card(i, n, pos, w, h, flip = false):
	var cell = Lib.bosses[i].art.cells[n]
	var k = minf(w / cell[2], h / cell[3])
	draw_set_transform(pos, 0, Vector2(- k if flip else k, k))
	draw_texture_rect_region(Lib.boss(i), Rect2(- cell[2] * 0.5, - cell[3], cell[2], cell[3]), Rect2(cell[0], cell[1], cell[2], cell[3]))
	home_transform()

func stages():
	heading("篇章选择", "第一部   /   人理修复", "更换从者")
	var chapter = app.menu.chapter
	txt("每篇 10:00   ·   含三场首领战", 1100, 48, 15, GOLD, 2)
	for i in 3:
		var x = 49 + i * 355
		var mid = x + 172
		var r = Rect2(x, 111, 344, 382)
		var hot = register("part/" + str(i), r)
		var opened = Profile.playable(i)
		var selected = chapter == i
		var label = Catalog.PARTS[i]
		var hue = [Color("ffb471"), Color("96dcfa"), Color("e0bbff")][i]
		panel(r, Color("241628f7"), GOLD if selected or hot else BORDER, 12, 2 if selected else 1)
		var art = Rect2(x + 3, 115, 338, 189)
		draw_texture_rect(Lib.pic("maps/%d.png" % [0, 3, 8][i]), art, false, Color("adb3d3"))
		ramp(art, Color("1d0e2660"), Color("241628"), true)
		ramp(art, Color("110818da"), Color("17092000"))
		var id = [0, 5, 8][i]
		glow(Vector2(mid + 43, 208), 153, fade(hue, 0.28 if opened else 0.14))
		boss_card(id, int(Lib.bosses[id].art.start), Vector2(mid + 35, 299), 239, 182)
		ramp(Rect2(x + 3, 247, 338, 60), CLEAR, Color("241628"), true)
		txt("0" + str(i + 1), x + 24, 139, 16, hue, 0, SERIF)
		rule(x + 52, 140, 31, fade(hue, 0.55))
		if opened:
			txt(label[0], x + 23, 178, 30, CREAM, 0, SERIF, 109, 4)
		else:
			panel(r.grow(-2), Color("0c0816a3"), CLEAR, 10)
			txt(label[0], x + 94, 138, 21, PALE, 0, SERIF, 109, 3)
			lock_seal(Vector2(mid, 223), 64, Vector2(282, 134))
		txt(label[1], x + 24, 316, 23, CREAM if opened else SOFT, 0, SERIF)
		txt(("已通关" if Profile.account.parts > i else "出击" if selected else "可选") if opened else "未解锁", x + 318, 317, 14, hue if opened else SOFT, 2)
		rule(x + 23, 343, 296, fade(hue, 0.34))
		for j in 3:
			var k = i * 3 + j
			var y = 367 + 32 * j
			txt("%02d" % k, x + 25, y, 13, hue)
			txt(label[j + 2], x + 56, y, 16, CREAM if opened else SOFT)
			txt(preload("res://battle/frontier.gd").NAMES[k], x + 317, y, 13, hue if selected else SOFT, 2, BODY, 132)
		if opened:
			picture(Lib.pic("ui/cup.png"), Vector2(x + 34, 467), 22)
			txt("首领  %d 杯    ＋    任务最多 3 杯" % Lib.chapter_cups(i), x + 56, 466, 14, GOLD)
			if selected: glyph("check", Vector2(x + 306, 466), 1.05, GOLD)
		else: center("通关%s后解锁" % Catalog.PARTS[i - 1][0], mid, 465, 15, GOLD)
	var h = Lib.roster[app.hero]
	picture(Lib.icon(h.weapon), Vector2(88, 561), 62)
	txt(h.title, 134, 549, 19, CREAM, 0, SERIF)
	txt(h.weaponName + "   ·   " + Lib.overlap_text(h), 134, 576, 14, GOLD, 0, BODY, 322)
	if Profile.testing: button("test_last", Rect2(527, 539, 296, 46), "测试  ·  直达本篇最终首领", 2, 16)
	else: txt("每篇独立开局   ·   计时结束前击败第三位首领", 460, 563, 14, SOFT, 0, BODY, 381)
	button("start", Rect2(864, 533, 239, 56), Catalog.PARTS[chapter][0] + "    出击", 1, 21, "sword")

func training():
	heading("宝具演练", "T R A I N I N G", "更换从者")
	for i in 9:
		var d = Lib.drill_for(Lib.roster[app.hero], i)
		var r = Rect2(67 + i % 3 * 345, 114 + floori(i / 3.0) * 147, 328, 132)
		var hot = register("practice/" + str(i), r)
		panel(r, Color("552036e8") if hot else BG, GOLD if hot else BORDER, 12)
		txt("%02d" % (i + 1), r.position.x + 21, r.position.y + 25, 12, GOLD)
		txt(d.title, r.position.x + 61, r.position.y + 25, 19, CREAM, 0, SERIF)
		var ids = d.preset if i else [Lib.roster[app.hero].weapon]
		for j in ids.size(): picture(Lib.icon(ids[j]), r.position + Vector2(51 + j * 63, 83), 54)
		chevron(r.end - Vector2(23, 47), 7, GOLD)
	center("演练可随时切换组合，宝具充能自动补满", 576, 587, 16, SOFT)

func guide():
	heading("操作一览", "F I E L D    /    G U I D E")
	panel(Rect2(77, 117, 997, 369), BG, BORDER, 13)
	var keys = [["W A S D   /   方向键", "移动"], ["空格", "宝具瞄准、确认释放"], ["鼠标移动   /   方向键", "调整瞄准方向"], ["右键   /   Esc", "取消瞄准"], ["F", "切换战斗倍速"]]
	var other = [["Esc", "暂停、查看礼装详情"], ["1 – 4", "选择礼装"], ["空格   /   Enter", "跳过转动、领取奖励"], ["F11", "窗口与全屏切换"], ["鼠标拖动", "移动角色"]]
	for i in 2:
		var x = 117 + i * 485
		txt(["战斗", "界面"][i], x, 157, 22, GOLD, 0, SERIF)
		rule(x, 184, 428, Color("ad764e8e"))
		for j in 5:
			var row = keys[j] if i == 0 else other[j]
			var y = 218 + j * 54
			panel(Rect2(x, y - 17, 177, 35), Color("322137"), Color("6c4d51"), 6)
			center(row[0], x + 88, y - 1, 15, CREAM)
			txt(row[1], x + 203, y - 1, 16, PALE)
	center("使用 Tab 切换按钮，按 Enter 确认，按 Esc 返回。", 576, 510, 14, SOFT)
	button("codex", Rect2(233, 541, 215, 49), "战斗礼装图鉴", 0, 17, "book")
	button("settings", Rect2(465, 541, 215, 49), "设置", 0, 17, "gear")
	button("formation", Rect2(697, 541, 215, 49), "开始游戏", 1, 18, "sword")
