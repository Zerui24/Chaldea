extends "res://render/actors.gd"

var reference = []
var flip = 1
var page = 0
var moving = false

func _draw():
	draw_rect(FULL, Color("0d1023"))
	for j in 12:
		var idx = page * 12 + j
		if idx >= reference.size(): break
		var e = reference[idx]
		e.face = flip
		e.walking = moving
		var pos = Vector2(96 + j % 6 * 192, 82 + floori(j / 6.0) * 162)
		var anchor = pos + Vector2(0, e.feet if e.art else 0)
		draw_set_transform(anchor.round(), 0, Vector2(e.face * e.scale, e.scale))
		var tex = Lib.mob(e.id)
		if e.art:
			var frame = floori(e.walk) % 12 if e.walking or e.art.get("air", false) else 12
			draw_texture_rect_region(tex, Rect2(-64, - e.art.get("sole", 110), 128, 128), Rect2(frame * 128, 0, 128, 128))
		else:
			var k = e.k * 25 + (floori(e.walk) % 24 if e.walking else 24)
			draw_texture_rect_region(tex, Rect2(-34, -39, 88, 76), Rect2(k % 10 * 88, floori(k * 0.1) * 76, 88, 76))
		home_transform()
		unit_sprite(e, pos + Vector2(0, 324))

func test():
	var run = preload("res://battle/run.gd").new(3, 0, 96513)
	for i in Lib.enemies.size(): reference.append(run.add(0, 0, i))
	for i in range(1, 6): reference.append(run.add(i, 0, 0))
	Lib.crowd.finish()
	var pixels = Lib.crowd.sheet.get_image()
	var changes = 0
	var total = 0
	for i in Lib.enemies.size():
		var source = Lib.mob(i).get_image()
		if source.get_format() != Image.FORMAT_RGBA8: source.convert(Image.FORMAT_RGBA8)
		for j in Lib.crowd.frames[i].size():
			var def = Lib.crowd.frames[i][j]
			var cell = Rect2i(def[0])
			var corner = Vector2i(j * 128, 0) if i else Vector2i(j % 10 * 88, floori(j * 0.1) * 76)
			var start = corner + Vector2i(def[1])
			var crop = source.get_region(Rect2i(start, cell.size))
			if crop.get_data() != pixels.get_region(cell).get_data(): changes += 1
			total += 1
	print("ATLAS ", pixels.get_size(), " frames=", total, " changed=", changes)
	var peak = 0.0
	for direction in [-1, 1]:
		flip = direction
		for walk in [true, false]:
			moving = walk
			for group in ceili(reference.size() / 12.0):
				page = group
				queue_redraw()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img = get_viewport().get_texture().get_image()
				var a = img.get_region(Rect2i(0, 0, 1152, 324))
				var b = img.get_region(Rect2i(0, 324, 1152, 324))
				var diff = a.compute_image_metrics(b, false)
				if diff.mean > peak: peak = diff.mean
				if direction == 1 and walk: img.save_png(OS.get_user_data_dir().path_join("qa-pair" + str(group) + ".png"))
				print("ATLAS face=", flip, " moving=", moving, " group=", group, " mean=", diff.mean, " max=", diff.max)
	return total == 800 and changes == 0 and peak < 0.25
