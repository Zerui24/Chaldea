extends "res://ui/hud.gd"
const Machine = preload("res://ui/slots/machine.gd")
const Bobble = preload("res://ui/slots/bobble.gd")
const Payline = preload("res://battle/reels.gd")
const ROSE = Color("ff89c5")
var reel_surface

func enter_slots():
	if reel_surface or DisplayServer.get_name() == "headless": return
	reel_surface = Machine.new()
	add_child(reel_surface)
	reel_surface.setup()

func slot_backdrop(pos, k, t, light):
	draw_rect(FULL, Color("0d0519df"))
	ramp(Rect2(0, 0, 1152, 349), Color("360a3773"), Color("35104000"), true)
	ramp(Rect2(0, 324, 1152, 324), Color("180f2600"), Color("17091cc9"), true)
	var color = ROSE.lerp(GOLD, light)
	glow(pos, 495, fade(Color("c73094"), 0.32))
	var radius = k * 303
	for r in [radius - 40, radius, radius + 5]:
		ring(pos, r, fade(color, 0.14), 1.0, - 0.89, 0.87)
		ring(pos, r, fade(color, 0.14), 1.0, PI - 0.87, PI + 0.89)
	for i in 16:
		var start = TAU * i / 16 + t * 0.08
		if absf(sin(start + 0.15)) > 0.79: continue
		ring(pos, radius - 7, fade(color, 0.23), 1.8, start, start + 0.22)
		diamond(pos + Vector2.from_angle(start + 0.3) * (radius - 7), 3.6, fade(GOLD, 0.57))
	for i in 30:
		var a = TAU * i / 30 + t * 0.085
		var d = Vector2.from_angle(a)
		var end = pos + d * Vector2(656, 406)
		var w = d.orthogonal() * (13.0 + 13.0 * sin(t * 0.8 + i))
		draw_polygon(PackedVector2Array([pos, end - w, end + w]), PackedColorArray([fade(color, 0.1 + 0.15 * light), CLEAR, CLEAR]))
	for i in 62:
		var seed = i * 464.01
		var u = fposmod(seed * 0.093 + t * (0.037 + 0.007 * (i % 7)), 1.0)
		var q = Vector2(fposmod(seed, 1152) + 17.0 * cos(t + i), 680 - u * 693)
		var pulse = (0.55 + 0.45 * sin(3.0 * t + i)) * sin(u * PI)
		if i % 3:
			star(q, (2.6 + i % 7) * pulse, fade(color if i % 2 else GOLD, 0.74))
		else:
			draw_set_transform(q, PI * u * 3.0 + i, Vector2(0.5 + 0.41 * cos(i + u * 16), 1.0))
			draw_colored_polygon(PackedVector2Array([Vector2(-4, -4), Vector2(-1, -6), Vector2(0, -4), Vector2(2, -6), Vector2(4, -3), Vector2(0, 5)]), fade(ROSE, pulse * 0.64))
			home_transform()
	var floor_pos = pos + Vector2(0, 222 * k)
	ellipse(floor_pos, 265 * k, 17 * k, Color("100819c2"))
	draw_set_transform(floor_pos, 0.0, Vector2(1.0, 0.09))
	glow(Vector2.ZERO, 315 * k, fade(color, 0.44))
	home_transform()

func payoff_note(r):
	var line_text = "中排图案    各不相同  1 份     ·     两个相同  2 份     ·     三个相同  3 份"
	if r.only_qp: line_text = "中排晶石    1 个  200 QP     ·     2 个  500 QP     ·     3 个  1,000 QP"
	center(line_text, 576, 545, 15, ICE if r.only_qp else CREAM, BODY, 660, 3)

func slot_mascot(base, k, t, tier):
	var foot = base + Vector2(0, k * 3)
	ellipse(foot + Vector2(0, 11), 79 * k, 12 * k, Color("13061dc2"))
	glow(foot, 90 * k, Color("ea47a14d"))
	ellipse(foot + Vector2(0, 7), 76 * k, 14 * k, Color("643244"))
	ellipse(foot + Vector2(0, 4), 77 * k, 14 * k, Color("eea862"))
	ellipse(foot, 77 * k, 14 * k, Color("29152f"))
	ellipse(foot + Vector2(0, -2), 68 * k, 11 * k, Color("542454"))
	for j in 7:
		diamond(foot + Vector2((j - 3) * 18.0, 15.0 - 0.46 * (j - 3) * (j - 3)) * k, 2.2, GOLD)
	var contact = t - Payline.STOPS[2]
	if contact > 0.0 and tier > 1:
		var p = base + Vector2(45, -230) * k
		glow(p, 85 * k, fade(ROSE, 0.27 + 0.13 * sin(t * 6.0)))
		for i in 3:
			star(p + Vector2(17 * i, -17 + 21 * i) * k, 8.0 + 6.0 * sin(t * 6.0 + i * 1.7), GOLD)
	Bobble.draw(self, base, k, t, tier)

func slot_title(title, h, winner):
	var col = GOLD if winner else ROSE
	var width = text_width(title, 27, SERIF)
	var x = 576.0 - width * 0.5 - 24.0
	for side in [-1, 1]:
		var c = Vector2(576.0 + side * (576.0 - x), h)
		diamond(c, 5.2, col)
		rule(c.x + 10 if side > 0 else c.x - 72, h, 62, fade(col, 0.62))
		diamond(c + Vector2.RIGHT * side * 81, 2.3, col)
	center(title, 576, h, 27, CREAM, SERIF, 514, 2)

func payout(s, progress):
	var r = s.roll
	var ids = []
	for key in r.prizes:
		if key != "qp" or not "qp" in ids: ids.append(key)
	var wid = [0, 296, 258, 248][ids.size()]
	for i in ids.size():
		var id = ids[i]
		var center_x = 576 + (wid + 13) * (i - (ids.size() - 1) * 0.5)
		var box = Rect2(center_x - wid * 0.5, 462 + 19 * (1.0 - progress), wid, 94)
		var col = ICE if id == "qp" else GOLD if r.jackpot else point_color(Lib.by_id[id])
		panel(box, Color("211226fa"), fade(col, 0.8), 11)
		var origin = box.position
		var spot = origin + Vector2(51, 47)
		glow(spot, 64, fade(col, 0.36))
		ring(spot, 34, fade(col, 0.48))
		ring(spot, 37, fade(col, 0.79), 1.3, now * 1.5, now * 1.5 + 1.4)
		star(spot + Vector2.from_angle(now * 1.5) * 37, 7, CREAM)
		item_icon(id, spot, 50.0 + 10.0 * progress, now)
		var title = "QP 奖励" if id == "qp" else Lib.by_id[id].name
		var line2 = "＋ " + comma(r.cash) + " QP" if id == "qp" else "Lv. %d   →   Lv. %d" % [s.gear[id] - 1, s.gear[id]]
		txt(title, origin.x + 101, origin.y + 31, 18, CREAM, 0, SERIF, wid - 113)
		txt(line2, origin.x + 101, origin.y + 64, 17, col)
		if r.jackpot:
			star(origin + Vector2(wid - 12, 12), 9 + 3.0 * sin(now * 5.0 + i), GOLD)

func show_bonus(s):
	var r = s.roll
	var result = s.mode == "prize"
	var t = (Payline.REVEAL if result else 0.0) + r.age
	var out_time = smoothstep(0.0, 0.25, r.age) if result else 0.0
	var light = smoothstep(Payline.STOPS.back(), Payline.STOPS.back() + 0.14, t)
	var warm = light if r.jackpot else 0.0
	var k = 0.941 - 0.152 * out_time
	var pos = Vector2(464.0 + 15.0 * out_time, 288.0 - 43.0 * out_time)
	slot_backdrop(pos, k, t, warm)
	var headline = "精英宝箱" if not r.only_qp else "满级宝箱"
	if light > 0.48:
		headline = ["", "宝箱奖励", "双份奖励", "三重大奖"][r.tier]
		if r.only_qp: headline = "＋ " + comma(r.cash) + " QP"
	slot_title(headline, 29.0 - 3.0 * out_time, light > 0.48)
	if reel_surface:
		reel_surface.pose(r, t)
		var extent = Machine.SIZE * k
		draw_texture_rect(reel_surface.get_texture(), Rect2(pos - extent * 0.5, extent), false)
	else:
		for j in 3:
			var art = Machine.CRYSTAL if r.only_qp and r.faces[j] == 0 else Machine.STRIP
			var src = Rect2(0, 0, 384, 384)
			if art == Machine.STRIP: src.position.y = r.faces[j] * 384
			draw_texture_rect_region(art, Rect2(pos.x + 130 * (j - 1) - 60, pos.y - 60, 120, 120), src)
	slot_mascot(Vector2(863.0 - 37.0 * out_time, 488.0 - 63.0 * out_time), 1.04 - 0.11 * out_time, t, r.tier)
	slot_burst(pos, k, t, r)
	if result:
		payout(s, out_time)
		button("wheel", Rect2(450, 578, 252, 50), "领取奖励    空格", 1, 17)
	else:
		payoff_note(r)
		button("wheel", Rect2(456, 572, 240, 46), "跳过动画    空格", 0, 16)

func slot_burst(pos, k, t, r):
	for j in 3:
		var age = t - Payline.STOPS[j]
		if age < 0.0 or age > 0.34: continue
		var a = pos + Vector2(-5.0 + (j - 1) * 130.0, 35.0) * k
		var strength = pow(1.0 - age / 0.34, 2.0)
		glow(a, 108, fade(Color("fff9eb"), 0.44 * strength))
		for h in 7:
			var where = a + Vector2.from_angle(TAU * h / 7.0 + j) * (52.0 + age * 166.0)
			star(where, (9.0 + h % 4 * 4) * strength, GOLD)
	var life = t - Payline.STOPS.back()
	if life < 0.0 or life > 1.76 or r.tier < 2: return
	var amount = 63 if r.jackpot else 21
	for i in amount:
		var x = i * 0.1376
		var dt = life - fposmod(x, 0.29)
		if dt < 0.0 or dt > 1.47: continue
		var side = 1 if i % 2 else -1
		var start = pos + Vector2(184 * side, 42) * k
		var at = start + Vector2(side * (55 + fposmod(993.3 * x, 293.0)) * dt, - (154 + fposmod(x * 1123.0, 418.0)) * dt + 370 * dt * dt)
		var color = [CREAM, GOLD, ROSE, ICE][i % 4]
		var flash = sin(PI * clampf(dt / 0.82, 0.0, 1.0))
		var alpha = 1.0 - smoothstep(0.6, 1.35, dt)
		if i % 4: star(at, (5 + 5 * flash) * alpha, color)
		else:
			draw_set_transform(at, dt * 9.0 + x, Vector2(1.0, 0.5 + 0.39 * cos(14.0 * dt + x)))
			diamond(Vector2.ZERO, 7, fade(color, alpha))
			home_transform()
