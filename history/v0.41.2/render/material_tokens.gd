extends "res://render/canvas.gd"

const METAL = [Color("ffab77"), Color("cfe5ff"), Color("ffdc64")]
const BORDERS = [
	preload("res://render/metal_0.png"),
	preload("res://render/metal_1.png"),
	preload("res://render/metal_2.png")
]

func material_clock(): return Time.get_ticks_msec() * 0.001

func token(id, pos, size = 30.0, clock = -1.0):
	var grade = int(Lib.mats.items[id].grade)
	var ink = Lib.mats.icons.get(id)
	if not ink: ink = Lib.pic("materials/" + id + ".png")
	var span = roundf(size * 1.24)
	var box = Rect2((pos - Vector2.ONE * span * 0.5).round(), Vector2.ONE * span)
	draw_texture_rect(BORDERS[grade], box, false)
	picture(ink, box.get_center(), roundf(size * 0.98))
	if grade == 2 and size >= 39:
		var phase = fposmod((clock if clock >= 0 else material_clock()) + posmod(hash(id), 131) * 0.023, 4.2)
		if phase < 0.88:
			var k = sin(PI * phase / 0.88)
			star(box.position + box.size * Vector2(0.905, 0.105), size * 0.146 * k, Color(1.0, 0.98, 0.81, k))
