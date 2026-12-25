extends Node2D

const MID = Vector2(576, 324)
const ROW = [4, 304, 599, 897]
const HEIGHT = [295, 291, 295, 303]
const PROJECTILES = {"trace": 1, "bounce": 12, "gate": 2, "oath": 2, "dart": 1, "katana": 1, "keys": 12, "gun": 2, "twins": 1, "chain": 2}
const IMPACT = {"ice": 11, "dial": 11, "twins": 11, "katana": 15, "lily": 4, "ward": 13, "well": 6, "forge": 14, "burn": 14, "storm": 8, "banner": 9, "gate": 10, "break": 9, "seal": 5, "wings": 13}
var run
var cheap = false
var atlas
var regions = []
var offset = Vector2.ZERO
var budget = 0
var progress = 0.48

func _ready():
	var add = ShaderMaterial.new()
	add.shader = preload("res://render/impact_frames.gdshader")
	material = add
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for i in 16:
		var row = i / 4
		regions.append(Rect2(4 + 313.5 * (i % 4), ROW[row], 305.0, HEIGHT[row]))

func stamp(n, pos, width, height, a, alpha, colour = Color.WHITE):
	if alpha < 0.017 or width < 2 or height < 2 or budget < 1: return
	var reach = maxf(width, height) * 0.62
	if pos.x < - reach or pos.x > 1152 + reach or pos.y < - reach or pos.y > 648 + reach: return
	budget -= 1
	draw_set_transform(pos, a, Vector2.ONE)
	var shade = colour * clampf(alpha, 0.0, 1.0)
	shade.a = clampf(progress, 0.024, 0.999)
	draw_texture_rect_region(atlas, Rect2(- width * 0.5, - height * 0.5, width, height), regions[n], shade, false, true)

func _draw():
	var s = run
	if not s or s.shift: return
	if not atlas: atlas = Lib.pic("fx/impact.png")
	offset = MID - s.camera_pos()
	budget = 38 if cheap else 106
	if s.np:
		ultimate(s)
	else:
		hazard(s)
		for hit in s.impact.sparks:
			var q = (s.impact.clock - hit.at) / 0.29
			progress = q
			var size = (117.0 if hit.crit else (83.0 if hit.kill else 67.0)) * (0.58 + 0.52 * sqrt(q))
			var id = 9 if hit.crit else IMPACT.get(hit.type, 3)
			var pos = hit.pos + offset - Vector2(0, 16)
			stamp(id, pos, size, size, hit.a * 0.16 if id in [3, 9, 15] else 0.0, (0.78 if hit.crit else 0.53) * (1.0 - q * q))
			if hit.crit and not cheap: stamp(15, pos, size * 1.48, size * 0.48, hit.a, 0.87 * (1.0 - q))
		if s.gear.lily:
			progress = 0.49 * clampf((s.t - s.lily_at) / 0.52, 0.0, 1.0)
			var dia = s.lily_radius() * 2.31
			stamp(4, MID, dia, dia, s.t * 0.21, 0.56 + 0.07 * sin(s.t * 3.0))
		for z in s.field.zones:
			var dia = z.get("draw_r", z.r) * 2.25
			var q = clampf((s.t - z.at) / z.life, 0.0, 1.0)
			progress = 0.46 * minf(1.0, q * 5.0) + 0.54 * smoothstep(0.76, 1.0, q)
			var intensity = 0.61 * minf(1.0, (1.0 - q) * 5.0)
			if z.kind == "well":
				stamp(6, z.pos + offset - Vector2(0, dia * 0.115), dia, dia * 0.88, 0.0, intensity)
			else: stamp(7, z.pos + offset, dia, dia, - s.t * 0.46, intensity)
		for f in s.effects: effect(s, f)
		for b in s.field.missiles:
			if b.at > s.t: continue
			var id = PROJECTILES.get(b.kind, -1)
			if id >= 0:
				progress = 0.46 * minf(1.0, (s.t - b.at) / 0.085) + 0.54 * (1.0 - smoothstep(0.0, 0.115, b.life))
				var width = clampf(b.wide * 4.5, 53.0, 120.0)
				var col = Color("b3deff") if id != 2 else Color.WHITE
				stamp(id, b.pos + offset - Vector2.from_angle(b.a) * width * 0.23, width, width * 0.74, b.a, 0.59, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func effect(s, f):
	var t = clampf((s.t - f.at) / f.life, 0.0, 1.0)
	progress = t
	var alpha = 1.0 - t * t
	var pos = f.pos + offset
	var r = f.get("r", 42.0)
	var a = f.get("a", 0.0)
	var dir = Vector2.from_angle(a)
	if f.has("length"):
		var w = f.length
		var id = 1 if f.kind == "dial" else 2
		stamp(id, pos + dir * w * 0.49, w * 1.21, r * 5.6, a, 0.63 * alpha)
		return
	match f.kind:
		"slash", "banner":
			var dq = (t - 0.52) * 0.37
			var tint = Color("ff9075") if f.kind == "banner" else Color("ffdf99")
			stamp(0, pos + dir * r * 0.21, r * 1.7, r * 2.12, a + dq, 0.44 * alpha, tint)
			if f.kind == "banner": stamp(9, pos + dir * r * 0.78, r * 0.97, r * 1.24, a, 0.69 * alpha)
		"stab":
			stamp(1, pos + dir * r * 0.47, r * 1.25, maxf(61.0, f.w * 3.45), a, 0.58 * alpha)
		"cross":
			stamp(9, pos, r * 2.57, r * 2.57, a + 0.58, 0.87 * alpha)
		"garden", "petal_hit":
			var size = r * (1.5 + t * 0.98)
			stamp(4, pos, size, size, t * 1.2, 0.72 * alpha)
		"rose", "avalon", "seal", "encounter", "interrupt":
			var id = 13 if f.kind == "rose" else (5 if f.kind == "seal" else 10)
			var size = r * (1.17 + 1.38 * sqrt(t))
			stamp(id, pos, size, size, t * 0.52, alpha * 0.64)
		"storm": stamp(8, pos - Vector2(0, 79), r * 2.68, 242.0, 0.0, 0.9 * alpha)
		"wing":
			var trail = f.target - f.pos
			stamp(2 if r > 0 else 12, pos + trail * 0.5, trail.length() * 1.2, 59.0, trail.angle(), alpha * 0.71)
		"release", "ascend":
			stamp(10, pos, 117.0, 117.0, t, 0.47 * alpha)
		"trace", "bounce", "dart", "keys":
			stamp(15, pos, 64.0, 76.0, a + t * 0.57, 0.72 * alpha)
		"cannon", "forge":
			stamp(14, pos - Vector2(0, r * 0.51), r * 2.12, r * 2.4, 0.0, alpha * 0.82)

func hazard(s):
	var ev = s.frontier.active
	if not ev: return
	var age = s.t - ev.hit
	if age < 0.0: return
	var energy = minf(1.0, (ev.until - s.t) * 4.0)
	progress = 0.48 * minf(1.0, age / 0.23) + 0.52 * (1.0 - smoothstep(0.0, 0.38, ev.until - s.t))
	match s.sector:
		0:
			for p in ev.spots:
				stamp(7, p + offset, 135, 135, age * 0.67, 0.67 * energy)
				stamp(14, p + offset - Vector2(0, 34), 118, 139 + 14 * sin(14.0 * age), 0.0, 0.77 * energy)
		1, 8:
			var ray = ev.dir
			for j in range(0 if s.sector == 8 else -7, 9):
				var pos = ev.pos + offset + ray * (j * 116.0 + fposmod(age * 319.0, 116.0))
				stamp(12 if s.sector == 8 else 2, pos, 205.0, 144.0, ray.angle(), 0.74 * energy)
		3:
			var x = lerpf(-192.0, 1344.0, age / 2.4)
			if ev.dir.x < 0: x = 1152.0 - x
			for j in 5: stamp(6, Vector2(x, 148 * j), 214.0, 191.0, ev.dir.angle() + PI * 0.5, 0.48 * energy)
		6:
			var a = 1.0 - minf(age / 0.75, 1.0)
			for j in range(-6, 7):
				var pos = MID + Vector2(j * 105.0, 0.0)
				if pos.distance_to(ev.pos + offset) > 106.0: stamp(2, pos, 1040.0, 235.0, PI * 0.5, 0.73 * a)
			stamp(10, ev.pos + offset, 203.0, 203.0, age, 0.94 * a)

func ultimate(s):
	var cast = s.np
	var start = cast.pos + offset
	var t = cast.age
	var norm = clampf(t / s.hero.np_time, 0.0, 1.0)
	var energy = sin(norm * PI)
	var axis = Vector2.from_angle(cast.a)
	if s.index >= 5:
		var time = s.hero.blast.times[-1]
		var q = (t - time + 0.15) / 0.72
		if q > 0 and q < 1:
			progress = q
			var m = start + axis * (cast.offset if cast.offset else 226.0)
			var pattern = [13, 15, 9, 15][s.index - 5]
			stamp(pattern, m, 1.87 * cast.w, 2.1 * cast.w, cast.a, 0.37 * sin(q * PI), Color(s.hero.accent))
		return
	var col = [Color("ffe198"), Color("98ffcc"), Color("a7daff"), Color("ff6786"), Color("ff904a")][s.index]
	if s.index == 1:
		for j in 3:
			var life = (t - s.hero.blast.times[j] + 0.042) / 0.295
			if life <= 0.0 or life >= 1.0: continue
			progress = life
			var size = 125.0 + 126.0 * life
			var hue = [Color("ffb4e1"), Color("88fff7"), Color("fffcd4")][j]
			stamp(15, start + axis * 366.0, size * 1.36, size, cast.a + 0.18 * (j - 1), 0.66 * sin(PI * life), hue)
		return
	var contact = s.hero.blast.times[0]
	var end = minf(s.hero.np_time - 0.04, s.hero.blast.times[-1] + 0.56)
	if t < contact:
		progress = t / contact
		var dia = 105.0 + 124.0 * energy
		stamp([10, 4, 11, 5, 7][s.index], s.p.pos + offset, dia, dia, t, 0.53 * energy, col)
	elif t < end:
		progress = (t - contact) / (end - contact)
		var bias = minf(1.0, (t - contact) * 5.0)
		if cast.offset:
			var mark = start + axis * cast.offset
			for j in s.hero.blast.times.size():
				var age = (t - s.hero.blast.times[j]) / 0.51
				if age < 0.0 or age >= 1.0: continue
				progress = age
				stamp(15 if s.index == 2 else 9, mark, cast.w * 1.61, cast.w * 1.48, cast.a + j * 1.6, 0.5 * sin(PI * age), col)
			return
		var len = 740.0 * bias
		var type = [2, 1, 1, 12, 2][s.index]
		stamp(type, start + axis * len * 0.49, len * 1.13, 2.17 * cast.w, cast.a, 0.71 * energy, col)
		for j in 3:
			var p = start + axis * len * (0.32 + j * 0.29)
			stamp([10, 15, 11, 9, 14][s.index], p, 144.0, 177.0, cast.a * 0.18, 0.65 * energy)
