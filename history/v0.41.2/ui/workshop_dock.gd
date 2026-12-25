extends "res://ui/collection.gd"

const PERK_STEP = 96
const DOCK_CLIP = Rect2(649, 162, 445, 380)

func workshop_dock():
	workshop_header()
	match app.page:
		"shop": qp_pane()
		"grail": grail_pane()
		"achievements": medal_pane()
		"combos": pair_pane()
		"codex": equipment_pane()
		"bestiary": enemy_pane()
		"materials": material_pane()
		"talents": talent_pane()

func list_area(kind, ids, step, clip = DOCK_CLIP):
	new_list(clip, ids.size() * step - 8)
	for slot in ids.size():
		var i = ids[slot]
		var y = slot * step - roundf(app.scroll)
		var r = Rect2(0, y, clip.size.x, step - 8)
		var visible_part = Rect2(clip.position + r.position, r.size).intersection(clip)
		if not visible_part.has_area(): continue
		var cmd = ""
		var available = false
		var target = visible_part
		match kind:
			"perk":
				var n = Profile.account.levels[i]
				var full = n >= int(Lib.perks[i][1])
				available = not full and Profile.account.qp >= int(Lib.cfg.prices[n])
				if not full: cmd = "buy/" + str(i)
			"grail":
				var owned = Profile.available(i)
				available = owned or Profile.account.cups >= Catalog.PRICES[i]
				if available: cmd = ("deploy/" if owned else "recruit/") + str(i)
				target = Rect2(clip.position + Vector2(301, y + 32), Vector2(127, 42)).intersection(clip)
			"achievement":
				available = Profile.can_reward(i)
				if available: cmd = "reward/" + str(i)
				target = Rect2(clip.position + Vector2(326, y + 72), Vector2(99, 33)).intersection(clip)
				var pay = Profile.prize(i)
				var j = 0
				for id in pay.items:
					var pos = clip.position + Vector2(35 + 79 * j, y + 88)
					var zone = Rect2(pos - Vector2(17, 17), Vector2(76, 34)).intersection(clip)
					if zone.has_area(): peek_material(id, zone, pos, "奖励 ×" + str(pay.items[id]) + "    ·    仓库  " + comma(Profile.stock(id)))
					j += 1
		var hot = register(cmd, target, target.has_area() and target.size.y > 5)
		book.rows.append({"kind": kind, "r": r, "i": i, "hot": hot, "available": available})

func qp_pane():
	var expanded = app.scroll >= PERK_STEP * 9 - 18
	button("workshop_jump/0", Rect2(649, 110, 221, 39), "基础强化   09", 3 if expanded else 2, 15)
	button("workshop_jump/9", Rect2(880, 110, 222, 39), "拓展强化   06", 2 if expanded else 3, 15)
	list_area("perk", range(Lib.perks.size()), PERK_STEP)
	button("refund", Rect2(649, 562, 147, 42), "全额重置", 4, 15, "back", Profile.spent() > 0)
	button("backup", Rect2(804, 562, 144, 42), "导出存档", 0, 15, "", not Profile.testing)
	button("import", Rect2(956, 562, 146, 42), "导入存档", 0, 15, "", not Profile.testing)

func grail_pane():
	txt("召入从者", 650, 128, 19, GOLD, 0, SERIF)
	txt("已加入   %02d / %02d" % [Profile.account.owned.size(), Lib.roster.size()], 1100, 128, 14, PALE, 2)
	list_area("grail", Catalog.SHOP_IDS, 114, Rect2(649, 154, 445, 388))
	txt("击败首领或完成任务可获得圣杯。", 650, 582, 14, PALE, 0, BODY, 235)
	button("vinci", Rect2(902, 562, 200, 42), "强化石商店", 2, 16)
	if not Profile.vinci_open(): lock_seal(Vector2(1076, 583), 25, Vector2(40, 20))

func medal_pane():
	var a = Profile.account
	var index = app.menu.achievement_page
	var ready = pending_medals()
	side_tabs(["作战历程", "杀敌成就"], "achievement_tab", 649, 110, 273, 39, index)
	for b in 2:
		for j in Catalog.PAGE_SIZE:
			if Profile.can_reward(b * Catalog.PAGE_SIZE + j):
				notice_dot(Vector2(767 + 139 * b, 117))
				break
	button("reward_all", Rect2(931, 110, 171, 39), "全部领取   ×" + str(ready) if ready else "暂无可领取", 1, 15, "", ready > 0)
	list_area("achievement", range(index * Catalog.PAGE_SIZE, (index + 1) * Catalog.PAGE_SIZE), 120)
	if index == 0:
		txt("达成   %02d / %02d" % [a.unlocked.size(), Catalog.ACHIEVEMENTS.size()], 650, 581, 16, GOLD)
		txt("旧成就可补领差额" if a.topups else "全部领取包含两个栏目", 1099, 581, 14, PALE, 2)
	else:
		center("单局最高  " + comma(a.best) + "    ·    累计击破  " + comma(a.kills), 876, 565, 14, GOLD)
		center("冲锋兵  " + comma(a.rushes) + "    ·    精英  " + comma(a.elites) + "    ·    首领  " + comma(a.chiefs), 876, 591, 14, PALE, BODY, 450)

func pair_pane():
	txt("共鸣组合", 650, 128, 19, GOLD, 0, SERIF)
	txt("同时持有即生效，不占融合次数", 1100, 129, 14, PALE, 2)
	list_area("link", range(Catalog.PAIRS.size()), 150, Rect2(649, 156, 445, 443))

func equipment_pane():
	side_tabs(["副武器", "被动", "融合配方", "主武器"], "tab", 649, 110, 453, 38, app.tab)
	var ids = Lib.groups[1 if app.tab == 1 else 0]
	if app.tab == 2: ids = Lib.weapons.masters.keys() + Lib.groups[0]
	if app.tab == 3: ids = Lib.weapons.masters.keys()
	equipment_rows(ids, DOCK_CLIP, "book", 1, app.tab == 2)
	if app.tab == 2: txt("精英宝箱   ·   02:30 / 05:20", 650, 582, 14, GOLD)
	else:
		button("rank/1", Rect2(649, 562, 130, 42), "初始效果", 2 if app.rank == 1 else 3, 15)
		button("rank/6", Rect2(787, 562, 130, 42), "满级效果", 2 if app.rank == 6 else 3, 15)
	button("combos", Rect2(929, 562, 173, 42), "礼装组合", 0, 16)

var stage_area = Control.new()
var fig = preload("res://ui/foe_preview.gd").new()

func _ready():
	super._ready()
	stage_area.clip_contents = true
	stage_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_area.hide()
	add_child(stage_area)
	fig.app = app
	fig.compact_foe = true
	stage_area.add_child(fig)

func enemy_pane():
	side_tabs(["全部", "普通", "精英", "首领"], "category", 649, 105, 453, 33, app.category)
	var label = "全部章节" if app.enemy_stage == -1 else Lib.stage(app.enemy_stage)
	button("stage/-1", Rect2(649, 144, 47, 33), "", 0)
	chevron(Vector2(671, 160), 6, GOLD, true)
	button("stage/0", Rect2(703, 144, 345, 33), label + "    ·    " + str(app.entries.size()), 3, 15)
	button("stage/1", Rect2(1055, 144, 47, 33), "", 0)
	chevron(Vector2(1078, 160), 6, GOLD)
	var clip = Rect2(649, 185, 445, 109)
	new_list(clip, app.entries.size() * 57 - 6)
	for j in app.entries.size():
		var id = app.entries[j]
		var top = j * 57 - roundf(app.scroll)
		if top + 51 <= 0 or top >= clip.size.y: continue
		var source = Lib.archive[id]
		var r = Rect2(0, top, 445, 51)
		var hot = register("enemy/" + str(id), Rect2(clip.position + r.position, r.size).intersection(clip))
		var category = 2 if source.boss >= 0 else (1 if source.roles.max() >= 3 else 0)
		book.rows.append({"kind": "enemy", "id": id, "r": r, "selected": app.enemy == id, "hot": hot, "category": category})
	if not app.entries:
		center("当前章节暂无此类记录", 876, 404, 20, SOFT, SERIF)
		return
	var entry = Lib.archive[app.enemy]
	var stage = int(entry.stage)
	var boss = entry.boss >= 0
	var pillar = entry.get("pillar", false)
	var k = 5 if boss else int(entry.roles[app.role])
	txt(entry.name, 650, 316, 18, CREAM, 0, SERIF, 291)
	if not pillar: side_tabs(["待机", "移动"], "motion", 959, 302, 143, 30, app.motion if app.skill < 0 else -1, 13)
	stage_area.position = Vector2(649, 337)
	stage_area.size = Vector2(453, 133)
	stage_area.visible = not app.modal
	fig.now = now
	fig.scale = Vector2.ONE * 0.562
	fig.position = stage_area.size * 0.5 - Vector2(783, 287) * fig.scale
	var bg = Lib.pic("maps/%d.png" % stage)
	var dims = bg.get_size()
	var dim = Vector2(dims.x, dims.x * stage_area.size.y / stage_area.size.x)
	var area = Rect2(stage_area.position, stage_area.size)
	draw_texture_rect_region(bg, area, Rect2((dims - dim) * 0.5, dim), Color("b4a6af"))
	ramp(area, Color("26102247"), Color("120e1c98"), true)
	fig.queue_redraw()
	var hp = Lib.boss_health(stage) if boss else Lib.troop_health(stage, k)
	txt("HP   390 / 550" if pillar else "HP  " + comma(hp), 650, 488, 15, CREAM)
	if boss:
		var info = Lib.bosses[stage]
		txt("%d 条血    ·    圣杯 × %s" % [info.bars.size(), fmt(info.reward)], 1100, 488, 14, GOLD, 2)
		for j in 2:
			var skl = info.skills[j]
			var r = Rect2(649 + j * 230, 509, 222, 92)
			var hot = register("skill/" + str(j), r)
			panel(r, WINE if app.skill == j else BTN, GOLD if hot or app.skill == j else BORDER, 8)
			center(skl.name, r.get_center().x, 534, 17, CREAM, SERIF, 198)
			center("首阶段  " + fmt(skl.damage) + " 伤害", r.get_center().x, 560, 14, GOLD)
			center("蓄力 " + fmt(snappedf(skl.windup * 0.92, 0.01)) + " 秒", r.get_center().x, 582, 13, SOFT)
		return
	if pillar: txt("终局守卫  ·  魔神柱", 1100, 488, 14, GOLD, 2)
	else:
		txt("经验  " + fmt(Lib.cfg.xp[k] * (2 if stage % 3 > 0 else 1)) + "    ·    QP  " + fmt(Lib.cfg.qp[k]), 1100, 488, 14, GOLD, 2)
		var roles = []
		for role in entry.roles: roles.append(ROLES[int(role)])
		side_tabs(roles, "role", 649, 562, 453, 39, app.role, 14)
	var item = Lib.mats.source(entry)
	if not item:
		txt("无专属掉落素材", 650, 528, 15, SOFT)
		return
	var box = Rect2(649, 505, 453, 46)
	var hot_item = register("materials/" + item, box)
	panel(box, WINE if hot_item else BTN, GOLD if hot_item else BORDER, 7)
	txt("掉落素材", 664, 527, 14, SOFT)
	token(item, Vector2(759, 528), 33)
	txt(Lib.mats.items[item].name, 788, 527, 15, CREAM)
	txt(Lib.mats.rate_label(Lib.mats.chance(item, k, pillar)), 1067, 527, 14, GOLD, 2)
	chevron(Vector2(1084, 528), 5, GOLD)

func dock_detail():
	var item = Lib.by_id[app.detail_id]
	var n = app.detail_rank
	var c = point_color(item)
	var primary = item.id in Lib.weapons.masters
	panel(app.workshop.WIDE_PANEL, Color("1c1123"), fade(c, 0.84), 15)
	panel(app.workshop.WIDE_PANEL.grow(-6), CLEAR, fade(c, 0.21), 11)
	button("close", Rect2(965, 42, 134, 38), "返回图鉴", 3, 15, "back")
	txt("战斗礼装详情", 654, 59, 19, GOLD, 0, SERIF)
	rule(651, 96, 450, fade(c, 0.43))
	glow(Vector2(731, 191), 94, fade(c, 0.14))
	item_icon(item.id, Vector2(731, 190), 121, now)
	txt(item.name, 821, 146, 23, CREAM, 0, SERIF, 273)
	txt(("主武器" if primary else ("攻击礼装" if item.type == 0 else "被动礼装")) + "    /    Lv. " + str(n), 823, 186, 16, c)
	var covered = Lib.covered_by(item.id, Profile.account.owned)
	if covered: txt("、".join(covered) + "不抽取", 823, 221, 14, GOLD, 0, BODY, 272)
	elif primary:
		var who = []
		for i in Profile.account.owned:
			if Lib.roster[i].weapon == item.id: who.append(Lib.roster[i].name)
		txt("、".join(who), 823, 221, 14, GOLD, 0, BODY, 272)
	elif item.type == 0 and item.rarity == 0:
		txt("副武器伤害 × %.3f" % preload("res://battle/rules.gd").support_factor(n), 823, 221, 14, SOFT)
	paragraph(item.desc[n - 1], 658, 280, 428, 16, PALE, 24, 4)
	rule(655, 371, 440, fade(c, 0.34))
	if item.type == 0:
		var recipe = Lib.recipes[item.id]
		txt(recipe[1], 658, 397, 19, GOLD, 0, SERIF, 434)
		txt(item.name + " Lv.6  ＋  " + Lib.by_id[recipe[0]].name + " Lv.4", 658, 430, 15, CREAM, 0, BODY, 432)
		paragraph(recipe[2], 658, 461, 428, 15, PALE, 22, 2)
	else:
		var names = []
		for key in Lib.recipes:
			if Lib.recipes[key][0] == item.id: names.append(Lib.by_id[key].name + "  ·  " + Lib.recipes[key][1])
		txt("融合搭档" if names else "被动加成", 658, 397, 18, GOLD, 0, SERIF)
		paragraph("      ".join(names) if names else item.brief, 658, 432, 428, 15, PALE, 22, 4)
	var linked = ""
	for pair in Catalog.PAIRS:
		for side in 2:
			if pair[side] == item.id or (primary and Lib.covered_by(pair[side], Profile.account.owned, item.id)):
				linked = "组合   " + pair[2] + "  ·  " + Lib.by_id[pair[1 - side]].name + "    " + pair[3]
	if primary and not linked: linked = "轮换中的所有招式共用等级与融合效果。"
	paragraph(linked, 658, 513, 434, 14, ICE, 20, 2)
	for j in 6: button("level/" + str(j + 1), Rect2(650 + j * 76, 557, 70, 44), "Lv." + str(j + 1), 1 if n == j + 1 else 0, 15)

func material_pane():
	var current = app.menu.material
	var data = Lib.mats
	var info = data.items[current]
	var clip = Rect2(649, 107, 445, 208)
	var ids = data.items.keys()
	new_list(clip, ceili(ids.size() / 5.0) * 70 - 2)
	var owned_count = 0
	var total = 0
	for i in ids.size():
		var id = ids[i]
		if not data.items[id].get("pending", false):
			total += 1
			if Profile.stock(id) > 0: owned_count += 1
		var r = Rect2((i % 5) * 89, floori(i / 5.0) * 70 - roundf(app.scroll), 87, 68)
		var visible_part = Rect2(r.position + clip.position, r.size).intersection(clip)
		if not visible_part.has_area(): continue
		var hot = register("materials/" + id, visible_part)
		book.rows.append({"kind": "stock", "r": r, "id": id, "hot": hot, "selected": id == current})
	rule(650, 323, 451, fade(GOLD, 0.45))
	token(current, Vector2(681, 357), 54)
	txt(info.name, 724, 346, 19, CREAM, 0, SERIF, 221)
	txt("持有  " + comma(Profile.stock(current)), 724, 374, 14, GOLD)
	txt(data.GRADES[int(info.grade)] + "素材", 1098, 346, 15, METAL[int(info.grade)], 2)
	txt("已持有  %d / %d 种" % [owned_count, total], 1098, 374, 13, SOFT, 2)
	var from_tree = app.menu.stock_origin == "talents"
	button("tree_return" if from_tree else "strengthen", Rect2(942, 564, 159, 40), "返回天赋" if from_tree else "从者强化", 2, 15, "sword")
	if info.get("pending", false):
		center(info.family + "    ·    待开放", 876, 453, 18, GOLD, SERIF)
		center("当前天赋无需此素材", 876, 491, 15, SOFT)
		return
	var users = []
	for idx in Profile.account.owned:
		for j in Catalog.TREES[idx].size():
			if current in Catalog.cost(idx, j):
				users.append(Lib.roster[idx].name)
				break
	txt("用于强化", 652, 401, 14, SOFT)
	txt("、".join(users) if users else "已召入从者暂不需要", 1098, 401, 14, PALE, 2, BODY, 359)
	var locs = data.locations[current]
	var step = minf(37.0, 143.0 / maxi(1, locs.size()))
	var y = 417.0
	var focus_stage = -1
	for stage in locs:
		var part = floori(stage / 3.0)
		var region = Rect2(650, y, 451, step - 3)
		var hover_here = register("farm/" + str(stage), region)
		if hover_here: focus_stage = stage
		var cy = region.get_center().y
		panel(region, WINE if hover_here else BTN, GOLD if hover_here else Color("563d50"), 6)
		txt(Catalog.PARTS[part][0], 662, cy, 13, ICE if Profile.playable(part) else SOFT)
		txt(Lib.stage(stage), 713, cy, 14, CREAM, 0, BODY, 127)
		txt(source_species(current, stage), 1060, cy, 13, GOLD, 2, BODY, 213)
		if Profile.playable(part): chevron(Vector2(1082, cy), 4.6, GOLD)
		else: padlock(Vector2(1082, cy), 0.69)
		y += step
	if locs.size() <= 2 and data.examples[current]:
		var pool = []
		for idx in data.examples[current]:
			if focus_stage < 0 or int(Lib.archive[idx].stage) == focus_stage: pool.append(idx)
		if not pool: pool = data.examples[current]
		specimen(current, pool[floori(now / 4.0) % pool.size()], y + 3, 555)
	var extra = ""
	if current == "proof": extra = "普通 " + data.rate_label(int(info.normal)) + "，精英、首领与补给也可获得。"
	elif current == "fang": extra = "首领与宝物库来客也可提供。"
	elif current == "dust": extra = "魔神柱每次击破独立判定。"
	elif not info.normal or info.grade == 2:
		for reward in Catalog.ACHIEVEMENTS:
			if current not in reward[4]: continue
			var state = "已领" if reward[0] in Profile.account.claimed else ("可领" if reward[0] in Profile.account.unlocked else "奖励")
			extra = "成就「%s」%s ×%d" % [reward[1], state, reward[4][current]]
			break
	if not extra: extra = "点击掉落地点可前往对应篇章。"
	paragraph(extra, 652, 575, 275, 13, SOFT, 19, 2)

func talent_pane():
	var who = app.menu.stone_id
	var hero = Lib.roster[who]
	var tone = Color(hero.accent).lerp(CREAM, 0.3)
	var nodes = Catalog.TREES[who]
	var selected = app.menu.node
	var data = nodes[selected]
	var age = app.menu.turn_fraction(now)
	var on = Profile.learned(who, selected)
	var ready = Profile.ready_node(who, selected)
	var roster = Profile.account.owned
	var count = 0
	for j in nodes.size():
		if Profile.learned(who, j): count += 1
	var spacing = minf(65.0, 454.0 / roster.size())
	var start_x = 876.0 - spacing * roster.size() * 0.5
	if roster.size() < 4: start_x = 649.0
	for slot in roster.size():
		var id = roster[slot]
		var r = Rect2(start_x + slot * spacing, 105, spacing - 4, 42)
		var hot = register("train_hero/" + str(id), r)
		panel(r, WINE if who == id else BTN, GOLD if who == id else (CREAM if hot else fade(BORDER, 0.52)), 7)
		picture(Lib.portrait(Lib.roster[id].id), r.get_center(), 38)
	if roster.size() < 4:
		txt(hero.name + "  ·  " + hero.role + "    " + str(count) + " / 6", 1098, 126, 16, CREAM, 2, SERIF, 245)
	var from = app.menu.turn_from
	var to = app.menu.turn_to
	for j in 6:
		var r = Rect2(648 + j * 76, 154, 72, 81)
		var hot = register("node/" + str(j), r)
		var point = r.get_center() - Vector2(0, 10)
		var lit = Profile.learned(who, j)
		var col = GOLD if lit else (tone if Profile.ready_node(who, j) else SOFT)
		var active = selected == j
		panel(r, WINE if active else BTN, CREAM if hot else (col if active else fade(col, 0.35)), 8)
		if active:
			glow(point, 39, fade(col, 0.17 + 0.12 * sin(age * PI)))
			point.x += sin(PI * age) * signf(to - from) * 4
			var flare = 1.0 - smoothstep(0.04, 0.58, now - app.menu.learn_at)
			if flare > 0:
				for b in 8: star(point + Vector2.from_angle(b * TAU / 8.0) * (32.0 - flare * 17.0), 6.0 * flare, fade(GOLD, flare))
		talent_emblem(nodes[j][2], point, 0.9 if active else 0.77, col)
		if lit: glyph("check", point + Vector2(23, -15), 0.53, GOLD)
		elif not Profile.ready_node(who, j): padlock(point + Vector2(22, -16), 0.61)
		elif Profile.affordable(who, j): star(point + Vector2(21, -15), 6 + sin(now * 4), ICE)
		center(nodes[j][0], point.x, 216, 13, CREAM if active else PALE, SERIF, 67)
	txt(data[0], 651, 260, 19, GOLD, 0, SERIF, 188)
	var branch = BRANCH_NAMES[selected]
	if selected in [1, 2, 3, 4]: branch = BRANCH[who][0 if selected in [1, 3] else 1] + ("  ·  一阶" if selected < 3 else "  ·  二阶")
	txt((hero.name + "   ·   " if roster.size() >= 4 else "") + branch, 1100, 260, 14, tone, 2, BODY, 257)
	paragraph(data[1], 653, 291, 444, 15, CREAM, 20, 2)
	paragraph(Catalog.DETAIL[who][selected], 653, 334, 444, 14, SOFT, 20, 2)
	rule(652, 373, 446, fade(GOLD, 0.37))
	txt("前置天赋", 652, 392, 14, SOFT)
	if not data[4]: txt("无", 1100, 392, 14, CREAM, 2)
	var x = 1101
	for j in data[4]:
		var w = text_width(nodes[j][0], 14) + 30
		x -= w
		var hot = register("node_link/" + str(j), Rect2(x, 376, w, 31))
		diamond(Vector2(x + 10, 392), 3.5, tone)
		txt(nodes[j][0], x + 21, 392, 14, CREAM if hot else (GOLD if Profile.learned(who, j) else tone))
	var costs = Catalog.cost(who, selected)
	var row = 0
	var missing = ""
	for id in costs:
		var y = 432 + row * 41
		var region = Rect2(650, y - 18, 451, 38)
		var hot = register("materials/" + id, region)
		var have = Profile.stock(id)
		if have < costs[id] and not missing: missing = id
		panel(region, WINE if hot else BTN, fade(tone, 0.26), 6)
		token(id, Vector2(677, y), 31)
		txt(Lib.mats.items[id].name, 709, y, 15, CREAM, 0, BODY, 166)
		txt("持有   " + comma(have) + " / " + str(costs[id]), 1064, y, 15, ICE if have >= costs[id] or on else Color("ffb294"), 2, BODY, 164)
		chevron(Vector2(1083, y), 5, GOLD)
		row += 1
	button("materials", Rect2(650, 559, 158, 44), "素材仓库", 0, 15, "book")
	var action = Rect2(818, 559, 283, 44)
	if on: button("", action, "已点亮", 3, 16, "check", false)
	elif not Profile.vinci_open(): button("", action, "通关上篇后开启", 0, 16, "", false)
	elif who not in Profile.account.stones: button("vinci", action, "前往购买强化石", 1, 16)
	elif not Profile.node_open(selected): button("", action, Profile.node_gate(selected), 0, 16, "", false)
	elif not ready: button("", action, "前置未点亮", 0, 16, "", false)
	elif missing: button("lack/" + missing, action, "素材不足    ·    查看来源", 2, 16)
	else: button("learn", action, "点亮天赋", 1, 17, "", age >= 0.88)
