extends "res://ui/controls.gd"

const WORKSHOP_ENTRIES = [
	["strengthen", "从者强化"], ["shop", "QP 工房"],
	["grail", "圣杯商店"], ["vinci", "强化石商店"],
	["materials", "素材仓库"], ["codex", "战斗礼装图鉴"],
	["bestiary", "敌人图鉴"], ["combos", "礼装组合"], ["achievements", "成就"]
]
const HELP = {
	"achievements": "战斗记录和击破成就都在这儿，别忘了领奖哦。",
	"shop": "在这里用 QP 强化全队，也能导出或导入你的存档。",
	"grail": "把圣杯交给我，就能邀请新的从者加入队伍。",
	"materials": "来清点一下素材吧。缺了哪一种，还能查到它的掉落地点。",
	"codex": "想看礼装的效果？这里能翻到每一级的详细记录。",
	"bestiary": "这里有各个特异点的敌人记录，也写着它们会掉落的素材。",
	"combos": "想让礼装融合？来看看要凑齐哪几件礼装吧。",
	"formation": "准备好了吗？去挑选出战从者和这次的目的地吧。",
	"talents": "强化石已经备好。用收集到的素材点亮天赋吧。",
	"test_tree": "这是测试档专用的重置按钮，只会清空这位从者的天赋。",
	"back": ""
}

func workshop_help(key):
	if key == "strengthen":
		return "用战斗中收集的素材，点亮从者的专属天赋。" if Profile.vinci_open() else "先来看看从者的天赋吧。通关第一部后就能开始强化了。"
	if key == "vinci":
		return "购买专属强化石后，上篇可学三个天赋，中篇再开两个，下篇全部开放。" if Profile.vinci_open() else "打通上篇就能购买强化石，中篇和下篇会开放更多天赋。"
	if key.begins_with("stone_id/") or key == "stone":
		var i = app.menu.stone_id if key == "stone" else int(key.get_slice("/", 1))
		if not Profile.available(i): return ""
		var hero_name = Lib.roster[i].name
		if i in Profile.account.stones: return hero_name + "的强化石已经到手啦，随时可以查看天赋。"
		if key == "stone" and Profile.account.qp < Catalog.STONE[i]:
			return "还差 " + comma(Catalog.STONE[i] - Profile.account.qp) + " QP。出战积攒一些再来吧。"
		return "这颗强化石能开启" + hero_name + "的天赋树，需要 " + comma(Catalog.STONE[i]) + " QP。"
	return HELP.get(key, "")

const PANE_NAMES = {"shop": "QP 工房", "grail": "圣杯商店", "achievements": "成就", "vinci": "强化石商店",
	"materials": "素材仓库", "talents": "从者强化", "bestiary": "敌人图鉴", "codex": "战斗礼装图鉴", "combos": "礼装组合"}

func workshop_header(_stones = false):
	ramp(Rect2(0, 0, 1152, 105), Color("170c19db"), Color("170c1900"), true)
	button("back", Rect2(27, 24, 103, 40), "返回", 0, 16, "back")
	txt("达芬奇工坊", 151, 43, 28, CREAM, 0, SERIF, -1, 3)
	var sub = app.page in app.workshop.SUBPAGES
	if app.page in PANE_NAMES:
		chevron(Vector2(313, 44), 6, GOLD)
		txt(PANE_NAMES[app.page], 334, 44, 21, GOLD, 0, SERIF, -1, 3)
	var r = app.workshop.panel_rect()
	var mid = r.get_center().x
	panel(r.grow(4), Color("190d1a70"), CLEAR, 19)
	panel(r, Color("1b1022f5") if sub else Color("1b1022ed"), Color("d8a769"), 15)
	panel(r.grow(-5), CLEAR, Color("dfba7843"), 11)
	ramp(Rect2(r.position.x + 7, 33, r.size.x - 14, 203), Color("86364046"), Color("51213900"), true)
	var money_w = maxf(208, 97 + text_width(comma(Profile.account.qp) + " QP", 15) + text_width(comma(Profile.account.cups), 15))
	if sub:
		button("bench", Rect2(650, 42, 124, 37), "工坊目录", 3, 15, "back")
		wallet(r.end.x - 26 - money_w, 42)
	else: wallet(mid - money_w * 0.5, 42)
	rule(r.position.x + 25, 96, r.size.x * 0.5 - 39, Color("ebbf7a77"))
	rule(mid + 14, 96, r.size.x * 0.5 - 39, Color("ebbf7a77"))
	diamond(Vector2(mid, 96), 4, GOLD)
	if app.modal: return
	var info = app.workshop.speaker.subtitle()
	var talking = info != ""
	if not info: info = workshop_help(app.workshop.hint)
	if not info: return
	var box = Rect2(67 if sub else 193, 563, 535 if sub else 585, 62)
	var x = box.position.x
	panel(box, Color("1b0e20f4"), Color("d5a36b"), 10)
	panel(box.grow(-4), CLEAR, Color("c19a5b40"), 7)
	center("达·芬奇", x + 54, 593, 17, GOLD, SERIF)
	line(Vector2(x + 102, 577), Vector2(x + 102, 611), Color("eabc7777"))
	diamond(Vector2(x + 102, 594), 3.5, GOLD)
	txt(info, x + 120, 593, 17 if talking else 15, CREAM, 0, BODY, box.size.x - 142)

func shop_mark(key, pos, tone):
	if key == "shop":
		glyph("hammer", pos, 1.13, tone)
		return
	if key == "codex":
		glyph("book", pos, 1.12, tone)
		return
	draw_set_transform(pos, 0, Vector2.ONE)
	var strokes = []
	match key:
		"strengthen":
			strokes = [[-11, 9, -8, 4, -4, 2, 0, 5, 4, 2, 8, 4, 11, 9], [-1, -11, -5, -8, -5, -4, -2, 0, 2, 0, 5, -4, 5, -8, 1, -11, -1, -11], [8, -6, 12, -6], [10, -8, 10, -4]]
		"grail":
			strokes = [[-7, -10, 7, -10, 6, -3, 4, 0, 0, 3, -4, 0, -6, -3, -7, -10], [-7, -8, -11, -8, -10, -4, -6, -2], [7, -8, 11, -8, 10, -4, 6, -2], [0, 3, 0, 8], [-6, 10, 6, 10], [-4, 9, 4, 9]]
		"vinci":
			strokes = [[0, -12, 8, -4, 6, 4, 0, 12, -6, 4, -8, -4, 0, -12], [0, -12, 3, -4, 0, 12, -3, -4, 0, -12], [-8, -4, 8, -4]]
		"materials":
			strokes = [[-10, -3, -10, 7, 0, 11, 10, 7, 10, -3, 0, -7, -10, -3, 0, 1, 10, -3], [0, 1, 0, 11], [-5, -5, 5, -1], [0, -12, 0, -10]]
		"bestiary":
			strokes = [[-8, -4, -11, -9, -10, -2, -8, 1, -7, 6, -3, 7, 0, 10, 3, 7, 7, 6, 8, 1, 10, -2, 11, -9, 8, -4, 4, -6, -4, -6, -8, -4], [-5, 0, -2, 2], [5, 0, 2, 2], [0, 4, 0, 5]]
		"achievements":
			strokes = [[-9, -11, -6, -3, 0, 1, 6, -3, 9, -11, 3, -11, 0, -6, -3, -11, -9, -11], [0, -2, 6, 1, 7, 6, 3, 11, -3, 11, -7, 6, -6, 1, 0, -2], [0, 1, 1, 4, 4, 5, 1, 6, 0, 9, -1, 6, -4, 5, -1, 4, 0, 1]]
		"combos":
			strokes = [[-11, 0, -4, -8, 3, 0, -4, 8, -11, 0], [-3, 0, 4, -8, 11, 0, 4, 8, -3, 0]]
	for seg in strokes:
		var points = PackedVector2Array()
		for j in range(0, seg.size(), 2): points.append(Vector2(seg[j], seg[j + 1]))
		draw_polyline(points, tone, 1.55, true)
	home_transform()

func bench():
	workshop_header()
	var can_learn = false
	for who in Profile.account.stones:
		for j in Catalog.TREES[who].size():
			if Profile.ready_node(who, j) and Profile.affordable(who, j):
				can_learn = true
				break
		if can_learn: break
	for i in WORKSHOP_ENTRIES.size():
		var key = WORKSHOP_ENTRIES[i][0]
		var r = Rect2(820, 104 + i * 47 + (9 if i >= 4 else 0), 290, 46)
		var hot = register(key, r)
		var y = r.get_center().y
		var locked = key == "vinci" and not Profile.vinci_open()
		var ink = Color("ffe7ad") if hot else GOLD
		if hot:
			panel(r.grow(-1), Color("73263bee"), Color("ecbd79db"), 7)
			ramp(Rect2(824, y - 22, 225, 44), Color("f9b27233"), Color("ec873000"))
		elif i != 3 and i != 8:
			rule(842, y + 23, 246, Color("d3a7773d"))
		if i == 3:
			rule(837, y + 28, 256, Color("eac28778"))
		shop_mark(key, Vector2(858, y), ink)
		txt(WORKSHOP_ENTRIES[i][1], 896 + (3 if hot else 0), y - 1, 19, CREAM if not locked else Color("cdb9b0"), 0, SERIF)
		if locked:
			lock_seal(Vector2(1067, y), 32, Vector2(58, 28))
		else:
			chevron(Vector2(1080, y), 5, ink if hot else Color("daa86ea8"))
			if key == "achievements" and pending_medals(): notice_dot(Vector2(1048, y))
			if key == "strengthen":
				if can_learn: notice_dot(Vector2(1048, y))
				elif not Profile.vinci_open(): txt("预览", 1055, y, 13, GOLD, 2)
	button("formation", Rect2(828, 552, 274, 51), "开始作战", 1, 19, "sword")
