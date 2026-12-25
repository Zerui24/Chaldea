extends "res://render/frontier_art.gd"

func _draw():
	if not run: return
	var s = run
	offset = MID - s.camera_pos()
	terrain(s)
	setting(s, (offset + s.origin).round(), cheap)
	edge_art(s)
	field_signals(s)
	if s.boss and s.boss.crossfire and not s.np: seal_art(s.boss.crossfire, offset)
	loot(s)
	if not s.np:
		fields(s)
		field_arts(s)
	units(s)
	if s.np:
		ultimate(s)
		np_talents(s)
		if s.np.get("oc", 1) > 1:
			var q = clampf(s.np.age / s.hero.np_time, 0, 1)
			var alpha = sin(PI * q)
			var count = s.np.oc
			for i in count:
				medallion(MID, 83 + i * 34 + q * 76, q * (1 + i) * (-1 if i % 2 else 1), GOLD if i % 2 else ICE, alpha * 0.81, 9)
	else:
		weapon_layer(s)
		guards(s)
	if not s.np and s.spoils.ground: field_materials(s)
	player(s)
	if not s.np:
		shield_art(s)
		token_arts(s)
	if not s.np: field_responses(s)
	for b in s.shots: projectile(b)
	field_foreground(s)
	numbers(s)
	if s.mode == "aim": aiming(s.aim)

func field_materials(s):
	for obj in s.spoils.ground:
		var pos = obj.pos + offset
		if not visible_point(pos): continue
		var age = s.t - obj.at
		var f = clampf(age / 0.46, 0, 1)
		var arc = 4 * f * (1 - f)
		var item = Lib.mats.items[obj.id]
		var tint = METAL[int(item.grade)]
		var gold = item.grade == 2
		var size = 41 if gold else 35
		pos -= obj.spread * (1 - f)
		var rise = pos - Vector2(0, 10 + arc * 29 + 2.3 * sin(age * 4))
		ellipse(pos + Vector2(0, 5), 16, 4, Color("1e0c25a1"))
		glow(rise, size * 1.54, fade(tint, 0.51 + 0.09 * sin(age * 6)))
		if not obj.pull:
			var height = 65 if gold else 37
			ramp(Rect2(pos.x - 4, pos.y - height, 8, height), CLEAR, fade(tint, 0.47), true)
			ramp(Rect2(pos.x - 1, pos.y - height, 2, height), CLEAR, fade(CREAM, 0.9), true)
			for j in (4 if gold else 0):
				var k = fposmod(age * 0.8 + j * 0.32, 1.0)
				var dot = pos + Vector2(sin(2.5 * age + 5 * j) * 15, - k * height)
				star(dot, 5.5 * sin(PI * k), CREAM)
		token(obj.id, rise, size, s.t)
