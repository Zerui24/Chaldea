extends "res://render/canvas.gd"

var hand = []

func _draw():
	for idx in hand.size():
		var c = hand[idx]
		draw_set_transform(Vector2((idx % 2) * 520 + 260, floori(idx / 2) * 784), 0, Vector2.ONE)
		if c.get("gallery", false):
			var essence = Lib.essence_by_id[c.id]
			var ink = [Color("f6faff"), Color("ffe9aa"), Color("fff6ff")][int(essence.rarity)]
			center(essence.name, 0, 64, 38, ink, SERIF, 441, 4)
			continue
		var item = Lib.by_id[c.id]
		var rank = int(item.rarity)
		var tone = [Color("f3c888"), Color("ffe49a"), Color("bcf8ff")][rank]
		var type_col = Color("ffe8b1") if rank else tone
		var title = [Color("f8faff"), Color("fff2b7"), Color("ffffff")][rank]
		if c.exclude: type_col = Color("ffc3c0")
		center(c.tag, 0, 102, 30, type_col, SERIF, 229, 4)
		if rank and not c.exclude:
			var flank = text_width(c.tag, 30, SERIF) * 0.5 + 24
			for side in [-1, 1]: star(Vector2(side * flank, 102), 10, Color("fff8da"))
		center(item.name, 0, 453, 48, title, SERIF, 390, 5)
		center(item.brief, 0, 518, 31, Color("fff2dc"), BODY, 397, 4)
		var level = c.lv
		var progress = "新获得" if level == 0 else "Lv. %d    →    %d" % [level, level + 1]
		if item.type == 2: progress = "＋ 200 QP" if c.id == "qp" else "战场补给"
		center(progress, 0, 582, 28, Color("faead8") if rank < 2 else Color("ddedff"), BODY, 300, 3)
		if item.type != 2:
			for i in 6:
				var pos = Vector2((i - 2.5) * 32, 634)
				var on = i <= level
				if on: glow(pos, 26, fade(tone, 0.75))
				diamond(pos, 11, Color("fff4cc") if on else fade(tone, 0.65))
				diamond(pos, 8.5, tone if on else Color("291326") if rank < 2 else Color("201739"))
				if on: diamond(pos - Vector2(2, 2), 4, CREAM)
		center(str(idx + 1), 0, 683, 25, tone, SERIF)
		for x in [-62, 33]: rule(x, 682, 29, fade(tone, 0.83), 2)
	home_transform()
