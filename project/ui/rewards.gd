extends "res://ui/slots/presenter.gd"

func curtain(opacity = 0.79):
	draw_rect(FULL, fade(Color("0e0614"), opacity))
	ramp(Rect2(0, 0, 1152, 242), Color("260a1d79"), Color("200c1b00"), true)
	ramp(Rect2(0, 406, 1152, 242), Color("14091d00"), Color("0c0715c2"), true)

func ritual(title, sub):
	curtain(0.85)
	glow(MID, 483, Color("6a1c4679"))
	for i in 34:
		var p = Vector2(fposmod(397 * i + now * 4, 1152), 650 - fposmod(103 * i + now * (13 + i % 14), 658))
		star(p, 1.1 + i % 4, fade(GOLD, 0.35 + 0.25 * sin(i * 7 + now * 2)))
	center(sub, 576, 57, 14, GOLD, SERIF)
	rule(367, 58, 88, Color("ffde9594"))
	rule(697, 58, 88, Color("ffde9594"))
	center(title, 576, 102, 33, CREAM, SERIF)

var deck = preload("res://ui/ritual/hand.gd").new()
var cover = Sprite2D.new()

func _ready():
	super._ready()
	add_child(deck)
	cover.name = "DefaultCardBack"
	cover.visible = false
	cover.texture = preload("res://ui/packaging/reverse.png")
	cover.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	cover.material = ShaderMaterial.new()
	cover.material.shader = preload("res://ui/ritual/home_cover.gdshader")
	cover.material.set_shader_parameter("relief", preload("res://ui/packaging/reverse_relief.png"))
	add_child(cover)
	if DisplayServer.get_name() != "headless" and not Lib.problem: deck.setup()

func choice_action(key, x, w, title, enabled = true):
	var hit = Rect2(x - w * 0.5, 561, w, 49)
	var active = register(key, hit, enabled)
	var mid = hit.get_center()
	var a = w * 0.5
	var outline = PackedVector2Array([Vector2(- a, 0), Vector2(- a + 17, -7), Vector2(- a + 16, -18),
		Vector2(-33, -18), Vector2(-16, -24), Vector2(16, -24), Vector2(33, -18), Vector2(a - 16, -18),
		Vector2(a - 17, -7), Vector2(a, 0), Vector2(a - 17, 7), Vector2(a - 16, 18), Vector2(33, 18),
		Vector2(16, 24), Vector2(-16, 24), Vector2(-33, 18), Vector2(- a + 16, 18), Vector2(- a + 17, 7)])
	draw_set_transform(mid)
	if active: glow(Vector2.ZERO, 79, Color("ff8c4b46"))
	var color = CREAM if enabled else Color("ad8a87")
	draw_colored_polygon(outline, Color("823444") if active else Color("47232be4") if enabled else Color("251421"))
	outline.append(outline[0])
	draw_polyline(outline, GOLD if active else Color("cc9d80") if enabled else Color("72515d"), 1.6, true)
	if key == "exclude":
		ring(Vector2(-54, 0), 7, color, 1.8)
		line(Vector2(-59, -5), Vector2(-49, 5), color, 2)
	elif key == "skip":
		for k in 2: chevron(Vector2(-59 + k * 8, 0), 8, color)
	center(title, 10 if key != "inspect" else 0, 0, 16, color, BODY, w - 48)
	home_transform()

func choices(s):
	ramp(FULL, Color("160913fd"), Color("0c0815fa"), true)
	draw_set_transform(Vector2(576, 285), 0.0, Vector2(1.68, 1.0))
	glow(Vector2.ZERO, 605, Color("86304b94"))
	home_transform()
	draw_set_transform(MID, 0.13 + now * 0.014)
	draw_texture_rect(deck.SEAL, Rect2(-468, -468, 936, 936), false, Color("ffbf6810"))
	home_transform()
	for i in 26:
		var p = Vector2(fposmod(i * 426.2, 1152), 648 - fposmod(i * 103 + now * (11 + i % 13), 666))
		var intensity = 0.5 + 0.5 * sin(i * 5.3 + now * 2.4)
		star(p, (2.1 + 2.5 * (i % 4)) * intensity, fade(CREAM, 0.73 * intensity))
	var normal = s.cards[0] != "food"
	for signum in [-1, 1]:
		var x = 576 + signum * 53
		ramp(Rect2(x, 35, signum * 102, 1.4), Color("ffdf9ffa"), Color("ffda9200"))
		diamond(Vector2(x, 36), 3.8, GOLD)
	center("L E V E L    " + str(s.level), 576, 36, 13, GOLD, SERIF)
	var title = "排 除 礼 装" if s.excluding else ("礼 装 选 择" if normal else "战 场 补 给")
	center(title, 576, 74, 34, CREAM, SERIF, 420, 4)
	if s.level % 10 == 0 and s.level <= 50: center(s.hero.perk + "  ＋" + str(s.bonus()) + "%", 246, 75, 15, GOLD)
	deck.animate(self, s)
	if normal:
		choice_action("exclude", 384, 207, ("取消" if s.excluding else "排除") + "   " + str(s.bans) + " 次", s.bans > 0)
		if not s.excluding: choice_action("inspect", 576, 153, "详情   Esc")
		choice_action("skip", 768, 207, "跳过   " + str(s.skips) + " 次", not s.excluding and s.skips > 0)

func prism_echo(pos, rank, u):
	var k = 1.0 - u
	var power = clampf(u * 8.0, 0.0, 1.0) * k
	var scale = 1.37 if rank else 1.0
	var col = [Color("ffdc81"), Color("ffaf49"), Color("bd9bff")][rank]
	var radius = (29.0 + 55.0 * u) * scale
	glow(pos, radius * 1.27, fade(col, power * 0.94))
	glow(pos, radius * 0.82, fade(CREAM, power))
	star(pos, radius * k * 0.8, fade(Color.WHITE, power))
	var n = [10, 18, 27][rank]
	var travel = 1.0 - pow(k, 3.4)
	for i in n:
		var a = TAU * i / n + 0.14
		var hue = Color.from_hsv(fposmod(0.91 + i * 0.81, 1.0), 0.52, 1.0)
		if rank != 2: hue = hue.lerp(col, 0.67)
		ring(pos, radius, fade(hue, power), 2.0 + 4.0 * k, a, a + TAU / n)
		var axis = Vector2.from_angle(a)
		var point = pos + axis * (11.0 + (57.0 + (i * 7) % 9 * 11.5) * travel) * scale
		var ray = axis.rotated(0.58 * travel) * (6.0 + 12.0 * k) * scale
		var side = Vector2(- ray.y, ray.x) * 0.28
		draw_colored_polygon(PackedVector2Array([point - ray, point + side, point + ray, point - side]), fade(hue, power))
		draw_colored_polygon(PackedVector2Array([point - ray, point + side, point]), fade(Color.WHITE, power))
		if i % 2 == 0: star(point + ray, 6 * k, fade(CREAM, power))
	if app.pick_item: to_inventory(pos, col, u)

func to_inventory(pos, col, u):
	var id = app.pick_item
	var kind = int(Lib.by_id[id].type)
	if kind >= 2: return
	var slot = app.s.slots[kind].find(id)
	if slot < 0 and id != app.s.weapon_slot: return
	var scale = Profile.prefs.hud * 0.01
	var dest = Vector2(576, 648) * (1.0 - scale) + slot_point(kind, slot) * scale
	var q = smoothstep(0.035, 0.81, u)
	var arc = Vector2(67.0 if kind else -67.0, -79.0)
	var point = pos.lerp(dest, q) + arc * 4.0 * q * (1.0 - q)
	if u < 0.84:
		for i in range(1, 8):
			var old = maxf(0.0, q - i * 0.018)
			var tail = pos.lerp(dest, old) + arc * 4.0 * old * (1.0 - old)
			glow(tail, (27.0 - 2.0 * i), fade(col, (1.0 - i / 8.0) * 0.48 * minf(1.0, q * 10.0)))
		var radius = lerpf(76.0, 42.0 * scale, sqrt(q))
		glow(point, radius * 0.85, fade(col, 0.72))
		var tex = Lib.icon(id)
		var dims = tex.get_size()
		var size = dims * (radius / maxf(dims.x, dims.y))
		draw_texture_rect(tex, Rect2((point - size * 0.5).round(), size), false, fade(Color.WHITE, 1.0 - smoothstep(0.66, 0.84, u)))
	if u > 0.71:
		var a = (u - 0.71) / 0.29
		var mark = sin(PI * a)
		ring(dest, (19.0 + 14.0 * a) * scale, fade(col, mark), 2.0)
		star(dest + Vector2(16, -14) * scale, 21 * mark, fade(CREAM, mark))
		glow(dest, 47 * scale, fade(col, 0.47 * mark))

func inspect(s):
	ritual("礼装详情", "E Q U I P M E N T")
	equipment_rows(s.cards, Rect2(64, 161, 1009, 337), "inspect")
	button("inspect", Rect2(450, 545, 252, 49), "返回选择    Esc", 1, 17)

func fusion(s):
	ritual("礼装融合", "TREASURE    /    " + str(s.fused.size() + 1) + " OF 2")
	var count = s.claim.size()
	for j in 3:
		var r = 153 + 52 * j
		var col = [Color("fee5b1"), Color("f4a2ff"), Color("7bdcff")][j]
		ring(MID, r, fade(col, 0.28), 1)
		for k in 10:
			var a = now * (0.34 if j % 2 else - 0.18) + k * TAU / 10
			star(MID + Vector2.from_angle(a) * r, 7, col)
			ring(MID, r + 5, fade(col, 0.44), 1.6, a + 0.05, a + 0.53)
	center("攻击威力  +32%    ·    获得专属效果", 576, 152, 16, GOLD)
	var columns = 2 if count > 3 else 1
	var rows = ceili(count / float(columns))
	var width = 499 if columns == 2 else 692
	for i in count:
		var id = s.claim[i]
		var recipe = Lib.recipes[id]
		var pos = Vector2(576 + ((i % columns) - (columns - 1) * 0.5) * (width + 17), 333 + (floori(i / float(columns)) - (rows - 1) * 0.5) * 119)
		var r = Rect2(pos - Vector2(width * 0.5, 54), Vector2(width, 108))
		var hot = register("fuse/" + str(i), r)
		panel(r, Color("591c37") if hot else BG, GOLD if hot else BORDER, 11)
		ramp(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color("e7aa5629") if hot else Color("9555ff27"), CLEAR)
		for j in 12:
			var phase = fposmod(j * 0.618 + now * 0.12, 1)
			var p = r.position + Vector2(11 + (r.size.x - 22) * phase, r.size.y - 4 if j % 2 else 4)
			star(p, 4 + 2 * sin(now * 6 + j), ICE if j % 3 else GOLD)
		var x = r.position.x
		item_icon(id, Vector2(x + 47, pos.y), 63, now)
		item_icon(recipe[0], Vector2(x + 111, pos.y), 48, now)
		txt(recipe[1], x + 156, pos.y - 29, 20, GOLD, 0, SERIF)
		txt(Lib.by_id[id].name + " Lv.6    ×    " + Lib.by_id[recipe[0]].name + " Lv." + str(s.gear[recipe[0]]), x + 156, pos.y, 14, CREAM, 0, BODY, width - 178)
		txt(recipe[2], x + 156, pos.y + 29, 14, SOFT, 0, BODY, width - 178)
		txt(str(i + 1), r.end.x - 18, pos.y - 34, 14, SOFT, 2)
	button("fuse/-1", Rect2(455, 559, 242, 45), "暂不融合    Esc", 0, 16)
