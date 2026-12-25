extends "res://render/staff.gd"
const Primary = preload("res://battle/primary.gd")
const Boss = preload("res://battle/boss.gd")
const HERO_SCALE = Staff.HERO_SCALE
var layouts = {}

func layer(tex, src, k, off = Vector2.ZERO, mod = Color.WHITE):
	draw_texture_rect_region(tex, Rect2(off - Vector2(src[4], src[5]) * k, Vector2(src[2], src[3]) * k),
		Rect2(src[0], src[1], src[2], src[3]), mod)

static func phase_for_np(h, t):
	return clampf(t / h.np_time, 0.0, 1.0)

func actor_layer(bank, n, tint):
	var f = bank.frames[n]
	if f == null: return
	var page = Lib.sheet(bank.pages[int(f[0])])
	var k = 1.0 / bank.scale
	draw_texture_rect_region(page, Rect2(f[5] * k, f[6] * k, f[3] * k, f[4] * k), Rect2(f[1], f[2], f[3], f[4]), tint, false, true)

func actor(id, pos, zoom, face, action, time, frac = 0.0, _preview = false, context = {}):
	var motion = context.get("m", action)
	if motion == "strike" and not Lib.forms.has(id + "_strike"): motion = Lib.motions[id][0].m
	var clip = Lib.forms[id + "_" + motion]
	var tint = context.get("echo_tint", Color.WHITE)
	var u = frac
	if motion == "idle": u = fposmod(time * 60.0 / clip.frames, 1.0)
	elif motion == "walk": u = fposmod(time, 1.0)
	var n = clampi(floori(u * clip.frames + 1e-05), 0, int(clip.frames) - 1)
	var feet = (pos + Vector2(0, 47 * zoom)).round()
	if id == "lancelot" and context.has("staff_view"):
		feet = pos + Vector2(0, 47 * zoom)
		face = context.staff_view.face
		n = Staff.sample_frame(u)
	var shadow = 25.0 if id != "mash" else 30.0
	if not context.has("echo_tint"): Lib.select_actor(id)
	ellipse(feet, shadow * zoom, 4 * zoom, Color("02041770") * tint)
	draw_set_transform(feet, 0, Vector2(- face * zoom, zoom))
	if id == "lancelot":
		staff_actor(clip, motion, n, context, tint, actor_layer)
		home_transform()
		return
	var fx = not context.has("echo_tint")
	if fx and clip.has("back"): actor_layer(clip.back, n, tint)
	actor_layer(clip.actor, n, tint)
	if fx and clip.has("front"): actor_layer(clip.front, n, tint)
	home_transform()

func guns(pos, zoom, frac, lines, ultimate, distance):
	if frac < 0.045 or frac >= 0.92: return
	var dt = frac - 16 / 33.0
	var stock = 0.5 if ultimate else 0.445
	for i in 6:
		var gun = lines[i]
		var fire = dt - gun.get("lag", 0.0)
		var recoil = clampf(fire / 0.036, 0, 1) * pow(1 - clampf(fire / 0.21, 0, 1), 2)
		var pair = absf(i - 2.5) - 0.5
		var emerge = 1 - pow(1 - clampf((frac - 0.045 - pair * 0.046) / 0.192, 0, 1), 3)
		var weight = emerge * (1 - clampf((frac - 0.68 - pair * 0.03) / 0.18, 0, 1))
		if weight <= 0: continue
		var origin = pos + gun.pos * zoom
		var muzzle = origin - gun.axis * ((1 - weight) * 11 + recoil * (9 + (i % 3))) * zoom
		var a = gun.axis.angle() + PI - gun.flip * ((1 - weight) * 0.26 - recoil * 0.038)
		var k = zoom * stock
		stamp("rifle", muzzle, a, Vector2(k, - gun.flip * k), fade(Color.WHITE, weight))
		if weight < 0.94: glow(muzzle - gun.axis * 17 * zoom, 27 * zoom, fade(Color("f45137"), 0.85 * (1 - weight)))
		if fire >= -1e-07 and fire < 0.17:
			var alpha = 1 - fire / 0.17
			var side = gun.pos.cross(gun.axis)
			var length = (distance if ultimate else sqrt(maxf(0, distance * distance - side * side))) - gun.pos.dot(gun.axis)
			line(muzzle, origin + gun.axis * length * zoom, fade(Color("ff7627"), 0.69 * alpha), 3.2 * zoom)
			line(muzzle, origin + gun.axis * length * 0.85 * zoom, fade(Color("fff7bc"), 0.92 * alpha), 1.35 * zoom)
			glow(muzzle, 38 * zoom, fade(Color("ff632c"), alpha))
			star(muzzle, 17 * zoom * alpha, fade(Color("fffbd5"), alpha))

func demo_keys(id):
	var keys = ["idle", "walk"]
	for move in Lib.motions[id]: keys.append(move.m)
	if id == "mash": keys.append("guard")
	keys.append("np")
	return keys

func layout(id, clip):
	var key = demo_keys(id)[clampi(int(clip), 0, demo_keys(id).size() - 1)]
	var tag = id + "_" + key
	if layouts.has(tag): return layouts[tag]
	var bank = Lib.forms[tag].actor
	var left = 1.0
	var right = 1.0
	var top = 1.0
	var low = 0.0
	for frame in bank.frames:
		left = maxf(left, - frame[5] / bank.scale)
		right = maxf(right, (frame[3] + frame[5]) / bank.scale)
		top = maxf(top, - frame[6] / bank.scale)
		low = maxf(low, (frame[4] + frame[6]) / bank.scale)
	if id == "lancelot":
		left = 225.0 if key in ["strike", "np"] else 138.0
		right = 170.0 if key in ["strike", "np"] else 62.0
	var k = minf(3.65, minf(411.0 / top, 601.0 / (left + right)))
	if low > 19.0: k = minf(k, 36.0 / low)
	var x = clampf(823.0 + (left - right) * k * 0.22, 521.0 + left * k, 1131.0 - right * k)
	layouts[tag] = Vector2(x, k)
	return layouts[tag]

func demo_actor(h, seconds, clip = 0):
	var keys = demo_keys(h.id)
	var m = keys[clampi(clip, 0, keys.size() - 1)]
	var f = Lib.forms[h.id + "_" + m]
	var fit = layout(h.id, clip)
	var duration = h.delay if h.id == "lancelot" and m == "strike" else f.frames / 60.0
	var gap = 0.34 if m == "np" else 0.24
	var t = fposmod(seconds, duration + gap)
	var frac = clampf(t / duration, 0.0, 1.0)
	var pos = Vector2(fit.x, 452.0 - 47 * fit.y)
	var mode = m if f.loop or t <= duration else "idle"
	actor(h.id, pos, fit.y, -1, mode, seconds / duration if mode == "walk" else seconds, frac, true)

func unit_sprite(e, pos, fight = {}, override_frame = -1, tint = Color.WHITE, zoom = 1.0):
	if e.get("pillar", false):
		var phase = floori(e.walk * 6.0) % 8
		var start = pos - Vector2(94, 119) * zoom
		draw_texture_rect_region(preload("res://render/column.png"), Rect2(start.round(), Vector2(188, 228) * zoom), Rect2(phase * 94, 0, 94, 114), tint)
		return
	var k = e.scale
	var anchor = pos
	if e.art: anchor += Vector2(0, e.feet * zoom)
	var scale = zoom * (1.0 if e.boss else k)
	if e.boss:
		draw_set_transform(anchor.round(), 0, Vector2(e.face * scale, scale))
		var n = override_frame if override_frame >= 0 else Boss.pose(e, fight)
		layer(Lib.boss(e.index), e.art.cells[n], 1.0, Vector2.ZERO, tint)
		home_transform()
	elif not e.art:
		var n = e.k * 25 + (floori(e.walk) % 24 if e.walking else 24)
		var dest = Rect2(anchor.round() + Vector2(-34 if e.face > 0 else -54, -39) * scale, Vector2(88 * e.face, 76) * scale)
		draw_texture_rect_region(Lib.mob(0), dest, Rect2(n % 10 * 88, floori(n * 0.1) * 76, 88, 76), tint)
	else:
		var atlas = Lib.crowd
		if not atlas.sheet: atlas.finish()
		var frame = floori(e.walk) % 12 if e.walking or e.art.get("air", false) else 12
		var base = Vector2(-64, - e.art.get("sole", 110))
		var cell = atlas.frames[e.id][frame]
		var local: Vector2 = (base + cell[1]) * scale
		var dims: Vector2 = cell[0].size * scale
		if e.face < 0:
			local.x = - local.x - dims.x
			dims.x = - dims.x
		draw_texture_rect_region(atlas.sheet, Rect2(anchor.round() + local, dims), cell[0], tint)
