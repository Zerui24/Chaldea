extends "res://ui/workshop_dock.gd"

const RECORDS = ["records", "codex", "combos", "bestiary"]
const RECORD_PANE = Rect2(626, 22, 500, 604)
const ARCHIVE_SECTIONS = [
	["codex/3", "专属武器", "从者自带，独立于五个攻击位", "sword"],
	["codex/0", "攻击礼装", "攻击方式与各级伤害", "cards"],
	["codex/1", "被动礼装", "生存、强化与辅助效果", "shield"],
	["codex/2", "融合配方", "所需礼装与融合效果", "summon"],
	["combos", "礼装组合", "共鸣条件与额外效果", "combos"],
	["bestiary", "敌人图鉴", "出没章节、动作与素材掉落", "bestiary"]
]

# The optional portrait is local to the archive. Inject a Live2D scene here
# without taking the shopkeeper's node, dialogue, or input focus.
var archive_host = Control.new()
var archive_presenter = null

func _ready():
	super._ready()
	archive_host.name = "ArchiveHost"
	archive_host.position = Vector2(0, 73)
	archive_host.size = Vector2(618, 575)
	archive_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	archive_host.clip_contents = true
	archive_host.hide()
	add_child(archive_host)

func set_archive_presenter(actor):
	if archive_presenter == actor: return
	if is_instance_valid(archive_presenter):
		archive_host.remove_child(archive_presenter)
		archive_presenter.queue_free()
	archive_presenter = actor
	if actor != null:
		if actor is Control: actor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		archive_host.add_child(actor)
	sync_archive_host()
	queue_redraw()

func in_records():
	return app.page in RECORDS

func sync_archive_host():
	archive_host.visible = in_records() and not Lib.problem and is_instance_valid(archive_presenter)
	archive_host.process_mode = Node.PROCESS_MODE_INHERIT if archive_host.visible else Node.PROCESS_MODE_DISABLED

func archive_room():
	archive_sky()
	button("back", Rect2(27, 24, 103, 40), "返回", 0, 16, "back")
	txt("迦勒底图鉴", 151, 43, 28, CREAM, 0, SERIF, -1, 3)
	if app.page != "records":
		chevron(Vector2(314, 44), 6, GOLD)
		txt(PANE_NAMES[app.page], 334, 44, 21, GOLD, 0, SERIF, -1, 3)
	if app.modal == "detail": return
	var r = RECORD_PANE
	panel(r.grow(5), Color("060c20a9"), CLEAR, 19)
	panel(r, Color("11172bf7"), Color("d9b57a"), 15)
	panel(r.grow(-5), CLEAR, Color("e6c78e4b"), 11)
	ramp(Rect2(634, 31, 484, 198), Color("38579256"), Color("2d447000"), true)
	if app.page == "records":
		center("图  鉴  目  录", 876, 60, 24, CREAM, SERIF)
		for x in [771, 981]: diamond(Vector2(x,61), 3.2, GOLD)
	else:
		button("records", Rect2(650, 42, 124, 37), "图鉴目录", 3, 15, "back")
		var title = "礼装共鸣" if app.page == "combos" else ("敌人档案" if app.page == "bestiary" else ["攻击礼装","被动礼装","融合配方","专属武器"][app.tab])
		txt(title, 1099, 60, 19, CREAM, 2, SERIF)
	rule(650, 95, 213, Color("ebbf7a77"))
	rule(889, 95, 213, Color("ebbf7a77"))
	diamond(Vector2(876, 95), 4, GOLD)
	match app.page:
		"records": archive_directory()
		"codex": equipment_pane()
		"combos": pair_pane()
		"bestiary": enemy_pane()

func archive_directory():
	var counts = [Lib.weapons.masters.size(), Lib.groups[0].size(), Lib.groups[1].size(), Lib.recipes.size(), Catalog.PAIRS.size(), Lib.archive.size()]
	for i in ARCHIVE_SECTIONS.size():
		var row = ARCHIVE_SECTIONS[i]
		var r = Rect2(649, 110 + i * 83, 454, 76)
		var hot = register(row[0], r)
		var y = r.get_center().y
		var col = CREAM if hot else GOLD
		var pos = Vector2(690, y)
		panel(r, Color("493246ea") if hot else Color("202b43bb"), fade(col, 0.88 if hot else 0.23), 8)
		ramp(r.grow(-3), Color("99555564") if hot else Color("536a9b29"), Color("20142d00"))
		draw_circle(pos, 23, Color("0d172eab"))
		ring(pos, 23, fade(col, 0.75), 1.0)
		for side in [-1,1]: diamond(pos + Vector2(0,side * 23), 2.35, col)
		if i >= 4: shop_mark(row[3], pos, col)
		else: glyph(row[3], pos, 1.12, col)
		txt(row[1], 735, y-13, 20, CREAM, 0, SERIF)
		txt(row[2], 735, y+15, 14, Color("c8d4e9"))
		txt("%02d" % counts[i], 1042, y, 19, col, 2, SERIF)
		chevron(Vector2(1073 + (3 if hot else 0), y), 6, col)

func archive_sky():
	draw_texture_rect(HOME_SKY, Rect2(-246, 0, 1152, 648), false)
	ramp(FULL, Color("091c3b45"), Color("0d1028e9"))
	ramp(Rect2(0,0,1152,170), Color("070e20dd"), Color("06122e00"), true)
	ramp(Rect2(0,404,1152,244), Color("07173300"), Color("0b102aed"), true)
	if archive_host.visible: return
	var o = Vector2(315,307)
	glow(o, 299, Color("4378df72"))
	for band in [163, 182, 189, 219, 224]:
		ring(o, band, fade(GOLD if band == 189 or band == 224 else ICE, 0.48 if band == 189 else 0.24), 1.03)
	for i in 72:
		var a = i*TAU/72.0 + now*0.025
		var u = Vector2.from_angle(a)
		line(o+u*(193 if i%6 else 190), o+u*(199 if i%6 else 211), fade(GOLD,0.43 if i%6 else 0.82))
		if i%6 == 0:
			var tip = o + u*219
			diamond(tip, 3.5, GOLD)
			line(o+u*182, o+Vector2.from_angle(a+TAU/3)*182, fade(ICE,0.19))
		if i%12 == 0:
			var star_pos = o + u * 211
			star(star_pos, 8, CREAM)
			ring(star_pos, 7, fade(GOLD,0.8), 1)
	for i in 58:
		var pt = Vector2(26+fposmod(i*73+5*sin(now*0.6+i),560), 92 + fposmod(i*i*87 - now*(5+i%7),475))
		star(pt, (1.5+i%4)*1.3, fade(ICE if i%3 else CREAM,0.64+0.35*sin(now+i)))
	var levitate = 5.0*sin(now*1.26)
	var jewel = o + Vector2(0,-40+levitate)
	for i in 3:
		draw_set_transform(jewel, i*PI/3 + now*0.052, Vector2(1,0.52))
		ring(Vector2.ZERO,110,Color("acdffc96"),1.45)
		var p = Vector2.from_angle(now*0.37+i*2.72)*110
		star(p, 14, CREAM)
		home_transform()
	glow(jewel,102,Color("9adffff7"))
	archive_crystal(jewel)
	archive_book(o+Vector2(0, 101+levitate*0.5))
	rule(130,562,166,Color("e7c17880"))
	rule(334,562,166,Color("e7c17880"))
	diamond(Vector2(315,562),4.0,GOLD)
	center("C H A L D E A    /    A R C H I V E", 315,589,14,CREAM,SERIF,-1,2)

func archive_crystal(o):
	var pulse = 0.92+0.08*cos(now*1.6)
	var t = o+Vector2(0,-63*pulse)
	var b = o+Vector2(0,65*pulse)
	var ridge = o+Vector2(11*sin(now*0.97),3)
	for side in [-1,1]:
		var wing = o + Vector2(38*side, -3)
		draw_polygon(PackedVector2Array([t,ridge,wing]),PackedColorArray([CREAM,ICE,Color("2b71b4") if side>0 else Color("e3f7ff")]))
		draw_polygon(PackedVector2Array([b,ridge,wing]),PackedColorArray([ICE,Color("66c8ed"),Color("28488b") if side<0 else Color("14497b")]))
		line(t,wing,CREAM,1.4)
		line(wing,b,ICE,1.4)
		line(wing,ridge,CREAM,0.84)
		var point = o + Vector2(side*53,8*sin(now*1.5+side))
		diamond(point,4,GOLD)
		star(point,10,CREAM)
	line(t,ridge,Color.WHITE,1.2)
	line(ridge,b,Color.WHITE,1.2)
	star(t,18,CREAM)
	star(ridge,18,Color.WHITE)

func page_point(o, side, u, v):
	return o + Vector2(side*u*(113+41*v), 76*v - (19+13*v)*sin(u*PI*0.79)-u*12)

func archive_book(o):
	ellipse(o+Vector2(0,91),141,12,Color("070e244a"))
	glow(o,179,Color("77d7ff60"))
	for side in [-1,1]:
		var origin = o - Vector2(0,28)
		for layer in range(5,-1,-1):
			var prev_a = origin
			var prev_b = origin
			for j in 17:
				var u = j/16.0
				var offset = Vector2(side*layer*u*1.6,layer*(3.4 if layer==5 else 2.4))
				var a = page_point(origin,side,u,0) + offset
				var b = page_point(origin,side,u,1) + offset
				if j:
					var hue = Color("30203b") if layer==5 else Color("d29c5d").lerp(Color("ffefd3"),0.5+0.5*sin(u*2.9))
					if layer==0: hue = Color("c39c87").lerp(Color("fff4cd"),0.29+0.71*sin(u*2.54))
					draw_colored_polygon(PackedVector2Array([prev_a,a,b,prev_b]),hue)
					line(prev_b,b,GOLD if layer==5 else Color("aa6d4aa1"),2.4 if layer==5 else 0.8)
					if not layer: line(prev_a,a,CREAM,1.0)
				prev_a = a
				prev_b = b
		for row in range(2,9):
			for j in range(2,13 if row%3 else 10):
				var a = page_point(origin,side,j/16.0,row/10.0)
				var b = page_point(origin,side,(j+1)/16.0,row/10.0)
				line(a,b,Color("87583b80") if row>2 else Color("9a4a39cc"),1.2 if row>2 else 2.1)
		for v in [0.1,0.9]:
			diamond(page_point(origin,side,0.9,v),3,Color("a06843"))
	line(o+Vector2(0,-28),o+Vector2(0,52),Color("795451ba"),2)
	var flag = page_point(o-Vector2(0,28),1,0.69,1)
	draw_colored_polygon(PackedVector2Array([flag-Vector2(8,0),flag+Vector2(8,1),flag+Vector2(12,48),flag+Vector2(2,41),flag-Vector2(6,-47)]),Color("aa2845"))
	star(o-Vector2(0,28),24,Color("b6edff"))
