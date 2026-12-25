extends "res://ui/foe_preview.gd"
var window = Control.new()
var material_tip = preload("res://ui/material_hint.gd").new()
var book = preload("res://ui/list.gd").new()
var show_rows = false
const ROLES = ["轻装近战", "远程射手", "重装近战", "近战精英", "弹幕精英", "弹幕精英"]

func _ready():
	super._ready()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	window.add_child(book)
	add_child(material_tip)
	material_tip.z_index = 10
	material_tip.visible = false
	book.app = app

func new_list(r, h):
	book.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if app.page in ["gallery", "showcase"] else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	show_rows = true
	window.position = r.position
	window.size = r.size
	book.rows.clear()
	book.now = now
	scrollbar(r, h, r.size.y, app.scroll)
	app.scroll = clampf(app.scroll, 0, scroll_max)
	book.queue_redraw()

func rows_end():
	window.visible = show_rows and not app.modal
	material_tip.present({} if app.modal else material_hover)
	show_rows = false

func equipment_rows(ids, clip, kind, columns = 2, recipe = false):
	var gap = 10
	var width = (clip.size.x - gap * (columns - 1)) / columns
	var height = 127 if recipe else 134
	if kind == "inspect": height = 155
	var total = ceili(ids.size() / float(columns)) * (height + gap) - gap
	new_list(clip, total)
	for i in ids.size():
		var id = ids[i]
		var top = floori(i / float(columns)) * (height + gap) - round(app.scroll)
		if top >= clip.size.y or top + height < 0: continue
		var r = Rect2((i % columns) * (width + gap), top, width, height)
		var rank = app.rank
		if kind == "owned": rank = app.s.gear[id]
		elif kind == "inspect": rank = app.s.gear.get(id, 0) + 1
		var hot = false
		if id in Lib.groups[0] or id in Lib.groups[1] or id in Lib.weapons.masters:
			var box = Rect2(clip.position + r.position, r.size).intersection(clip)
			hot = register("detail/" + id, box)
		book.rows.append({"kind": kind, "id": id, "n": rank, "r": r, "recipe": recipe, "hot": hot})

func codex():
	heading("战斗礼装图鉴", "E Q U I P M E N T", "返回一览" if app.book_origin == "guide" else "图鉴目录")
	side_tabs(["攻击礼装   22", "被动   24", "融合配方", "专武   9"], "tab", 54, 105, 557, 40, app.tab)
	if app.tab == 2:
		txt("精英宝箱    ·    02:30 / 05:20", 1090, 124, 15, GOLD, 2)
	else:
		button("rank/1", Rect2(829, 105, 123, 40), "初始效果", 2 if app.rank == 1 else 3, 15)
		button("rank/6", Rect2(962, 105, 120, 40), "满级效果", 2 if app.rank == 6 else 3, 15)
	var ids = Lib.groups[1 if app.tab == 1 else 0]
	if app.tab == 2: ids = Lib.weapons.masters.keys() + Lib.groups[0]
	if app.tab == 3: ids = Lib.weapons.masters.keys()
	equipment_rows(ids, Rect2(54, 166, 1027, 385), "book", 2, app.tab == 2)
	rule(55, 567, 1041, Color("b37b626b"))
	var foot = "攻击礼装按出战从者筛选。点击查看效果和适用范围。" if app.tab == 0 else "点击礼装查看各级效果"
	if app.tab == 2: foot = "融合攻击威力额外提高 32%    ·    每局最多两次"
	if app.tab == 3: foot = "每人自带 1 件专武，另可装备 5 件攻击礼装和 5 件被动礼装。"
	txt(foot, 55, 599, 14, SOFT)
	button("combos", Rect2(633, 579, 219, 43), "礼装组合", 0, 16)
	button("formation", Rect2(873, 579, 220, 43), "开始游戏", 1, 17, "sword")

func detail():
	var it = Lib.by_id[app.detail_id]
	var n = app.detail_rank
	var color = point_color(it)
	panel(Rect2(202, 111, 748, 428), BG, fade(color, 0.88), 14)
	button("close", Rect2(886, 132, 40, 37), "", 3, 16, "close")
	var covered = Lib.covered_by(it.id, Profile.account.owned)
	if covered:
		item_icon(it.id, Vector2(317, 230), 116, now)
		center("、".join(covered) + "不抽取", 317, 307, 13, GOLD, BODY, 202)
	else: item_icon(it.id, Vector2(317, 249), 144, now)
	var primary = it.id in Lib.weapons.masters
	if primary:
		var users = []
		for i in Lib.roster.size():
			var h = Lib.roster[i]
			if h.weapon == it.id: users.append(h.name)
		center("、".join(users), 317, 153, 13, GOLD, BODY, 195)
	elif it.type == 0 and it.rarity == 0:
		var factor = preload("res://battle/rules.gd").support_factor(n)
		center("攻击礼装伤害 × %.3f" % factor, 317, 153, 13, SOFT)
	txt(it.name, 422, 172, 27, CREAM, 0, SERIF, 435)
	txt(("专属武器" if primary else ("攻击礼装" if it.type == 0 else "被动礼装")) + "    /    Lv. " + str(n), 423, 213, 15, color)
	paragraph(it.desc[n - 1], 424, 254, 466, 17, PALE, 27, 4)
	rule(248, 333, 651, Color("ba897675"))
	var hint = ""
	var effect = ""
	if it.type == 0:
		var recipe = Lib.recipes[it.id]
		hint = recipe[1] + "     /     " + it.name + " Lv.6  ＋  " + Lib.by_id[recipe[0]].name + " Lv.4"
		effect = recipe[2]
	else:
		var names = []
		for key in Lib.recipes:
			if app.s and app.page == "battle" and (not app.s.gear.has(key) or key in app.s.hero.covers): continue
			if Lib.recipes[key][0] == it.id: names.append(Lib.by_id[key].name + "  ·  " + Lib.recipes[key][1])
		hint = "融合搭档" if names else "被动加成"
		effect = "      ".join(names) if names else it.brief
	txt(hint, 250, 363, 17, GOLD, 0, SERIF, 644)
	txt(effect, 250, 397, 15, PALE, 0, BODY, 644)
	if primary:
		var note = "轮换中的所有招式共用等级与融合效果。"
		for pair in Catalog.PAIRS:
			for side in 2:
				var names = [it.owner_name] if Catalog.pair_piece(pair[side], Lib.weapon_owners[it.id]) == it.id else []
				if names:
					note = "、".join(names) + "可与「" + Lib.by_id[pair[1 - side]].name + "」组成" + pair[2] + "。"
		txt(note, 250, 427, 14, ICE, 0, BODY, 645)
	for pair in Catalog.PAIRS:
		if not primary and it.id in [pair[0], pair[1]]:
			var other = pair[0] if it.id == pair[1] else pair[1]
			txt("组合  ·  " + ("双手剑或长棍" if other == "arm_great" else Lib.by_id[other].name) + "    /    " + pair[2] + "    " + pair[3], 250, 427, 14, ICE, 0, BODY, 645)
	for i in 6: button("level/" + str(i + 1), Rect2(250 + i * 110, 453, 97, 43), "Lv." + str(i + 1), 1 if n == i + 1 else 0, 15)

func bestiary():
	heading("敌人图鉴", "E N E M Y    /    A R C H I V E", "图鉴目录")
	side_tabs(["全部", "普通", "精英", "首领"], "category", 44, 104, 376, 38, app.category)
	var name = "全部章节" if app.enemy_stage == -1 else Lib.stage(app.enemy_stage)
	button("stage/-1", Rect2(44, 153, 44, 36), "", 0)
	chevron(Vector2(66, 171), 6, GOLD, true)
	button("stage/0", Rect2(95, 153, 274, 36), name + "    ·    " + str(app.entries.size()), 3, 15)
	button("stage/1", Rect2(376, 153, 44, 36), "", 0)
	chevron(Vector2(398, 171), 6, GOLD)
	var clip = Rect2(44, 204, 374, 394)
	new_list(clip, app.entries.size() * 57 - 6)
	for j in app.entries.size():
		var id = app.entries[j]
		var top = j * 57 - round(app.scroll)
		if top + 51 < 0 or top >= clip.size.y: continue
		var entry = Lib.archive[id]
		var r = Rect2(0, top, 374, 51)
		var hot = register("enemy/" + str(id), Rect2(clip.position + r.position, r.size).intersection(clip))
		var category = 2 if entry.boss >= 0 else (1 if entry.roles.max() >= 3 else 0)
		book.rows.append({"kind": "enemy", "id": id, "r": r, "selected": app.enemy == id, "hot": hot, "category": category})
	panel(Rect2(463, 104, 640, 493), BG, BORDER, 13)
	if not app.entries:
		center("当前章节暂无此类记录", 781, 350, 21, SOFT, SERIF)
		return
	var entry = Lib.archive[app.enemy]
	var stage = int(entry.stage)
	var big = entry.boss >= 0
	var k = 5 if big else int(entry.roles[app.role])
	txt(entry.name, 489, 139, 22, CREAM, 0, SERIF, 415)
	txt(Lib.stage(stage), 1075, 141, 15, GOLD, 2)
	var bg = Lib.pic("maps/%d.png" % stage)
	var frame = Rect2(479, 168, 608, 238)
	var tex_size = bg.get_size()
	var dim = Vector2(tex_size.x, tex_size.x * 238.0 / 608)
	draw_texture_rect_region(bg, frame, Rect2((tex_size - dim) * 0.5, dim), Color("c0bdcc"))
	ramp(frame, Color("10071908"), Color("130e1c8a"), true)
	if entry.get("pillar", false):
		unit_sprite({"pillar": true, "walk": now}, frame.get_center())
		txt("HP   390  /  550", 490, 434, 17, CREAM)
		txt("终局守卫   ·   魔神柱", 490, 490, 18, GOLD)
		txt("魔神王盖提亚", 1076, 490, 15, SOFT, 2)
		archive_loot(entry, k, 537)
		return
	if big: boss_preview(int(entry.boss), frame)
	else: mob_preview(entry, k, frame)
	var hp = Lib.boss_health(stage) if big else Lib.troop_health(stage, k)
	txt("HP  " + comma(hp), 490, 434, 17, CREAM)
	if big:
		var info = Lib.bosses[stage]
		txt("%d 条血" % info.bars.size(), 658, 434, 15, GOLD)
		picture(Lib.pic("ui/cup.png"), Vector2(754, 434), 24)
		txt("× " + fmt(info.reward), 771, 434, 15, GOLD)
		for j in 2:
			var skl = info.skills[j]
			var r = Rect2(489 + j * 296, 472, 288, 95)
			var active = app.skill == j
			var hot = register("skill/" + str(j), r)
			panel(r, WINE if active else BTN, GOLD if active or hot else BORDER, 8)
			txt(skl.name, r.position.x + 17, 497, 17, CREAM, 0, SERIF, 252)
			txt("首阶段   " + fmt(skl.damage) + " 伤害    ·    蓄力 " + fmt(snappedf(skl.windup * 0.92, 0.01)) + " 秒", r.position.x + 17, 536, 14, SOFT, 0, BODY, 253)
	else:
		txt("经验  " + fmt(Lib.cfg.xp[k] * (2 if stage % 3 > 0 else 1)) + "      QP  " + fmt(Lib.cfg.qp[k]), 655, 434, 15, GOLD)
		archive_loot(entry, k, 483)
		var roles = []
		for role in entry.roles: roles.append(ROLES[int(role)])
		side_tabs(roles, "role", 491, 521, 582, 44, app.role)
	side_tabs(["待机", "移动"], "motion", 884, 417, 192, 36, app.motion if app.skill < 0 else -1, 14)

func archive_loot(entry, k, y):
	var id = Lib.mats.source(entry)
	txt("掉落素材", 491, y, 15, SOFT)
	if not id:
		txt("无专属素材", 605, y, 15, SOFT)
		return
	var pillar = entry.get("pillar", false)
	var rate = Lib.mats.chance(id, k, pillar)
	var box = Rect2(590, y - 20, 485, 40)
	var hot = register("materials/" + id, box)
	if hot: ramp(box, CLEAR, fade(GOLD, 0.14))
	token(id, Vector2(617, y), 31)
	txt(Lib.mats.items[id].name, 644, y, 16, CREAM)
	var suffix = Lib.mats.rate_label(rate)
	txt(suffix, 1040, y, 15, GOLD, 2)
	chevron(Vector2(1058, y), 5, GOLD)
