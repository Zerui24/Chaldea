extends RefCounted

const WIDTH = 2048
var frames = []
var sheet
var raw
var task = -1

func prepare(lib):
	var sources = []
	for id in lib.enemies.size():
		sources.append(lib.bytes("enemies/mob-%02d.png" % id if id else "enemies/bones.png"))
	task = WorkerThreadPool.add_task(pack.bind(sources), false, "Pack enemy sprites")

func pack(sources):
	var x = 1
	var y = 1
	var height = 0
	var copies = []
	for id in sources.size():
		var img = Image.new()
		if img.load_png_from_buffer(sources[id]) != OK: return
		if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
		var size = Vector2i(128, 128) if id else Vector2i(88, 76)
		var cells = []
		for i in (13 if id else 150):
			var start = Vector2i(i * 128, 0) if id else Vector2i(i % 10 * 88, floori(i * 0.1) * 76)
			var used = img.get_region(Rect2i(start, size)).get_used_rect()
			if not used.has_area(): used = Rect2i(0, 0, 1, 1)
			if x + used.size.x + 1 > WIDTH:
				x = 1
				y += height + 2
				height = 0
			var target = Vector2i(x, y)
			cells.append([Rect2(Vector2(target), Vector2(used.size)), Vector2(used.position)])
			copies.append([img, Rect2i(start + used.position, used.size), target])
			height = maxi(height, used.size.y)
			x += used.size.x + 2
		frames.append(cells)
	raw = Image.create(WIDTH, y + height + 1, false, Image.FORMAT_RGBA8)
	for c in copies: raw.blit_rect(c[0], c[1], c[2])

func finish(upload = true):
	if task < 0: return
	WorkerThreadPool.wait_for_task_completion(task)
	task = -1
	if upload and raw: sheet = ImageTexture.create_from_image(raw)
	raw = null
