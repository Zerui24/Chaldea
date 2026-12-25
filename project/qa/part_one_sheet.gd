extends "res://render/material_tokens.gd"

const IDS = [45, 46, 47, 43, 41, 29, 30, 31, 48, 49, 50, 39, 33, 34, 32, 37, 19, 18, 35, 36, 38, 44, 40, 42]
const DIMS = Vector2i(1620, 1456)
var bad = []
var records = {}

func capture(root):
	if not Profile.no_save: return
	for entry in Lib.archive:
		if int(entry.get("id", -1)) in IDS: records[int(entry.id)] = entry
	Lib.crowd.finish()
	if not Lib.crowd.sheet or records.size() != IDS.size():
		root.exit_game(1)
		return
	var paper = SubViewport.new()
	paper.size = DIMS
	paper.disable_3d = true
	paper.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.add_child(paper)
	paper.add_child(self)
	root.ui.hide()
	paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path = OS.get_user_data_dir().path_join("first-part.png")
	if paper.get_texture().get_image().save_png(path) != OK: bad.append(path)
	print("FIELD GUIDE ", records.size(), " enemies / failures=", bad)
	root.exit_game(1 if bad else 0)

func _draw():
	var base = Rect2(Vector2.ZERO, Vector2(DIMS))
	ramp(base, Color("1c1124"), Color("0e0e1d"), true)
	glow(Vector2(330, 56), 700, Color("60253a42"))
	glow(Vector2(1290, 130), 590, Color("40406242"))
	txt("第一部    /    敌人与掉落", 61, 70, 38, CREAM, 0, SERIF)
	txt("C H A L D E A      /      F I E L D    G U I D E", 1547, 47, 16, GOLD, 2, SERIF)
	txt("22 种新增敌人    +    魔像与守护者", 1547, 88, 20, PALE, 2)
	rule(55, 132, 1510, Color("906552"))
	rule(55, 132, 170, GOLD, 3.0)
	for i in IDS.size():
		var idx = IDS[i]
		var record = records[idx]
		var key = Lib.mats.source(record)
		var info = Lib.mats.items[key]
		var row = floori(i / 4.0)
		var col = i % 4
		var y = 234 + row * 202
		var x = 46 + col * 386
		var rank = int(record.roles[0])
		var elite = rank >= 3
		var rate = Lib.mats.rate_label(Lib.mats.chance(key, rank))
		if col == 0 and row > 0: rule(55, y - 101, 1510, Color("85769040"))
		var target = Vector2(x + 83, y + 5)
		var tile = Lib.crowd.frames[idx][12][0]
		if not tile.has_area() or not Lib.mats.locations[key].has(int(record.stage)): bad.append(idx)
		var scale0 = minf(1.61, minf(157.0 / tile.size.x, 157.0 / tile.size.y))
		var area = (tile.size * scale0).round()
		glow(target, 107, Color("7d543d5f") if elite else Color("4c63884d"))
		ellipse(target + Vector2(0, area.y * 0.5), 48, 7, Color("090718ab"))
		draw_texture_rect_region(Lib.crowd.sheet, Rect2((target - area * 0.5).round(), area), tile)
		var label_x = x + 176
		var color = GOLD if elite else ICE
		var region = Lib.stage(int(record.stage))
		diamond(Vector2(label_x + 4, y - 54), 3.7, color)
		txt(region + "    " + ("精英" if elite else "普通"), label_x + 16, y - 54, 16, color, 0, BODY, 177)
		txt(record.name, label_x, y - 18, 23, CREAM, 0, SERIF, 188)
		token(key, Vector2(label_x + 20, y + 35), 42, 1.07)
		txt(info.name, label_x + 53, y + 25, 18, PALE, 0, BODY, 134)
		txt(rate, label_x + 53, y + 52, 16, METAL[int(info.grade)])
	rule(55, 1344, 1510, Color("906552"))
	txt("人理修复   /   " + Lib.ver, 58, 1396, 18, GOLD, 0, SERIF)
	txt("游戏内每次击破的掉落概率", 1559, 1396, 18, SOFT, 2)
