extends Node2D

const FRAMES = [
	preload("res://ui/ritual/case0.png"),
	preload("res://ui/ritual/case1.png"),
	preload("res://ui/ritual/case2.png")
]
const SEAL = preload("res://ui/ritual/rosette.png")
const RAINBOW = preload("res://ui/ritual/prism.gdshader")
const COLLECTIBLE_FRAMES = [
	preload("res://ui/ritual/foil_silver.png"),
	preload("res://ui/ritual/foil_gold.png"),
	preload("res://ui/ritual/foil_prism.png")
]
const COLLECTIBLE = preload("res://ui/ritual/collectible.gdshader")
const INLAY = preload("res://ui/ritual/filigree.svg.png")
const FEATURED = ["ce5_048", "ce5_081", "ce5_009"]
const PRINT_SIZE = Vector2(887.0, 1330.5)
const Captions = preload("res://ui/ritual/captions.gd")
const Glints = preload("res://ui/ritual/glints.gd")
var surface: SubViewport
var text_layer
var glints
var halos = []
var cards = []
var current = []
var zoom = 0.0
var stamp = -1.0
var started = 0.0
const SWAP = 0.56
var promotion = {}
var initialized = false

func _ready():
	visible = false

func soften(tex):
	var img = tex.get_image()
	if img.is_compressed(): img.decompress()
	img.resize(44, 65, Image.INTERPOLATE_TRILINEAR)
	var cache = Image.create(44, 65, false, Image.FORMAT_RGBA8)
	for y in 65:
		for x in 44:
			var a = 0.0
			for j in range(-2, 3):
				for i in range(-2, 3):
					a += img.get_pixel(clampi(x + i, 0, 43), clampi(y + j, 0, 64)).a * (3 - absi(i)) * (3 - absi(j))
			cache.set_pixel(x, y, Color(1.0, 1.0, 1.0, a / 81.0))
	return ImageTexture.create_from_image(cache)

func setup():
	if initialized: return
	initialized = true
	surface = SubViewport.new()
	surface.disable_3d = true
	surface.gui_disable_input = true
	surface.transparent_bg = true
	surface.size = Vector2i(1040, 1568)
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(surface)
	text_layer = Captions.new()
	surface.add_child(text_layer)
	for tex in FRAMES: halos.append(soften(tex))
	for i in 4:
		var sprite = Sprite2D.new()
		var mat = ShaderMaterial.new()
		mat.shader = RAINBOW
		mat.set_shader_parameter("words", surface.get_texture())
		mat.set_shader_parameter("crest", SEAL)
		mat.set_shader_parameter("sheet_position", Vector2(i % 2, floori(i / 2)))
		var foil = ShaderMaterial.new()
		foil.shader = COLLECTIBLE
		foil.set_shader_parameter("engraving", INLAY)
		foil.set_shader_parameter("words", surface.get_texture())
		foil.set_shader_parameter("sheet_position", Vector2(i % 2, floori(i / 2)))
		sprite.material = mat
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.visible = false
		add_child(sprite)
		cards.append({"sprite": sprite, "foil": foil, "is_print": false, "mat": mat, "look": Vector2.ZERO, "hot": 0.0, "press": 0.0, "index": i,
			"tilt": Vector2.ZERO, "locked": false, "rank": 0, "pos": Vector2.ZERO, "k": 0.0, "w": 0.0})
	glints = Glints.new()
	glints.z_index = 4
	add_child(glints)

func leave():
	promotion = {}
	hide()
	current = []
	if initialized:
		glints.sweep.clear()
		glints.queue_redraw()
	stamp = -1.0

func show_hand(ui, s):
	if not initialized: setup()
	var entries = []
	var count = s.cards.size()
	for idx in count:
		var id = s.cards[idx]
		var it = Lib.by_id[id]
		var main = id == s.hero.weapon
		var locked = s.excluding and (main or it.type == 2)
		var tag = "补给" if it.type == 2 else ("专武" if main else "攻击" if not it.type else "被动")
		if s.excluding: tag = "不可排除" if locked else "排除"
		if not s.excluding and it.type != 2 and not main:
			if ui.Catalog.pair_label(id, s.gear, s.hero) != "" and not s.gear[id]: tag = "可组合"
			elif s.fused.size() < 2 and not s.evolved(id):
				if id in Lib.recipes and s.gear[Lib.recipes[id][0]]: tag = "融合搭档"
				elif it.type == 1:
					for held in s.offense():
						if Lib.recipes[held][0] == id and not s.evolved(held): tag = "融合搭档"
		entries.append({"id": id, "lv": int(s.gear.get(id, 0)), "tag": tag, "locked": locked, "exclude": s.excluding})
	if entries != current:
		started = ui.now if not current else started
		for i in 4:
			var c = cards[i]
			c.sprite.visible = i < count
			if i >= count: continue
			var entry = entries[i]
			var rank = int(Lib.by_id[entry.id].rarity)
			var tex = Lib.icon(entry.id)
			c.is_print = false
			c.sprite.material = c.mat
			c.sprite.rotation = 0.0
			c.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			if i >= current.size() or entry.id != current[i].id:
				c.look = Vector2.ZERO
				c.hot = 0.0
				c.press = 0.0
			c.locked = entry.locked
			c.rank = rank
			c.sprite.texture = FRAMES[rank]
			c.mat.set_shader_parameter("rank", float(rank))
			c.mat.set_shader_parameter("halo", halos[rank])
			c.mat.set_shader_parameter("relic", tex)
			c.mat.set_shader_parameter("icon_scale", tex.get_size() / maxf(tex.get_width(), tex.get_height()))
			c.mat.set_shader_parameter("blocked", 1.0 if entry.locked else 0.0)
			c.mat.set_shader_parameter("reject", 1.0 if entry.exclude and not entry.locked else 0.0)
		current = entries
		text_layer.hand = entries
		text_layer.queue_redraw()
		surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	show()

func widths(count, index):
	if count == 4: return 228.0
	return 257.0 if cards[index].rank else 244.0

func animate(ui, s):
	if not initialized or current.size() != s.cards.size(): return
	var dt = maxf(0, ui.now - stamp) if stamp >= 0 else 0.0
	stamp = ui.now
	var count = current.size()
	var gap = 22.0 if count == 4 else 34.0
	var total = gap * (count - 1)
	for idx in count: total += widths(count, idx)
	var x = 576.0 - total * 0.5
	glints.sweep.clear()
	for idx in count:
		var card = cards[idx]
		var w = widths(count, idx)
		var h = w * 392.0 / 260.0
		var big = card.rank == 2
		var base_y = 329.0 + (10.0 if count > 1 and idx in [0, count - 1] else 5.0 if big else -3.0 if card.rank else 0.0)
		var mid = Vector2(x + w * 0.5, base_y)
		x += w + gap
		var key = "choose/" + str(idx)
		var hit = Rect2(mid - Vector2(w, h) * 0.5, Vector2(w, h))
		var active = ui.register(key, hit, not card.locked)
		var aim = Vector2.ZERO
		if active and ui.hover == key: aim = ((ui.cursor - mid) / Vector2(w, h) * 2.0).clamp(- Vector2.ONE, Vector2.ONE)
		var down = active and ui.app.mouse_press == key
		var fade = 1.0 - exp(- dt * (22.0 if active else 12.0))
		card.hot = lerpf(card.hot, 1.0 if active else 0.0, fade)
		card.press = lerpf(card.press, 1.0 if down else 0.0, 1.0 - exp(- dt * 33.0))
		card.look = card.look.lerp(aim, fade)
		var q = clampf((ui.now - started - idx * 0.044) / 0.29, 0.0, 1.0)
		var ease = 1.0 - pow(1.0 - q, 3.0)
		var mag = 1.0 + card.hot * (0.052 if big or count == 4 else 0.075) - 0.04 * card.press
		var lift = (5.0 if big else 11.0) * card.hot
		var pos = mid + Vector2(0.0, (1.0 - ease) * 32.0 - lift)
		var pulse = 1.0 + sin(PI * q) * 0.021 - (1.0 - ease) * 0.055
		var k = mag * pulse * w / 260.0
		var m = card.mat
		card.pos = pos
		card.w = k * 260.0
		card.k = smoothstep(0.0, 0.45, q)
		card.tilt = Vector2(- card.look.y * deg_to_rad(10.0) + (1.0 - ease) * 0.23, card.look.x * deg_to_rad(14.0))
		var sprite = card.sprite
		sprite.position = pos
		sprite.scale = Vector2.ONE * 0.5 * k
		sprite.z_index = 2 if active else (1 if big else 0)
		m.set_shader_parameter("seconds", ui.now + idx * 0.683)
		m.set_shader_parameter("tilt", card.tilt)
		m.set_shader_parameter("look", card.look)
		m.set_shader_parameter("focus", card.hot)
		m.set_shader_parameter("appear", card.k)
		glints.sweep.append(card)
	glints.t = ui.now
	glints.queue_redraw()

func art_center(i):
	var c = cards[i]
	var p = Vector2(0, -58.0) + c.look * Vector2(9.0, 7.0)
	var z = - p.x * sin(c.tilt.y)
	var projection = 1.0 - (p.y * sin(c.tilt.x) + z * cos(c.tilt.x)) / 945.0
	return c.pos + Vector2(p.x * cos(c.tilt.y), p.y * cos(c.tilt.x) - z * sin(c.tilt.x)) * c.w / (260.0 * projection)

func show_prints(ui, ids):
	if not initialized: setup()
	var entries = []
	for id in ids: entries.append({"id": id, "gallery": true})
	if entries == current: return
	promotion = {}
	started = ui.now
	stamp = -1.0
	zoom = 0.0
	current = entries
	for i in 4:
		var c = cards[i]
		c.sprite.visible = i < ids.size()
		if not c.sprite.visible: continue
		var id = ids[i]
		c.is_print = true
		c.locked = false
		c.look = Vector2.ZERO
		c.hot = 0.0
		c.press = 0.0
		c.rank = int(Lib.essence_by_id[id].rarity)
		c.sprite.material = c.foil
		c.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		c.sprite.texture = COLLECTIBLE_FRAMES[c.rank]
		c.foil.set_shader_parameter("relic", Lib.collectible(id))
		c.foil.set_shader_parameter("rank", float(c.rank))
	text_layer.hand = entries
	text_layer.queue_redraw()
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE
	show()

func animate_prints(ui, showcase):
	if not initialized or not current or not cards[0].is_print: return
	var dt = maxf(0.0, ui.now - stamp) if stamp >= 0.0 else 0.0
	stamp = ui.now
	glints.sweep.clear()
	var t = ui.now
	for i in current.size():
		var c = cards[i]
		var side = ([-1, 1, 0][i] if showcase else 0)
		if showcase:
			c.pos = Vector2(355 + 161 * side, 346 + 26 * abs(side) + sin(t * 1.32 + side) * 3.5)
			c.tilt = Vector2(0.024 * cos(t * 1.45 + i), 0.066 * sin(t * 1.31 + i) - side * 0.11)
			c.w = 194.0 if side else 271.0
			c.k = 1.0
		else:
			zoom = lerpf(zoom, 1.0 if ui.app.menu.inspect_zoom else 0.0, 1.0 - exp(- dt * 18.0))
			var w = lerpf(327.0, 346.0, zoom)
			var bounds = PRINT_SIZE * (w / PRINT_SIZE.x)
			var mid = Vector2(427, 325 + sin(t * 1.4) * 2)
			var key = "inspect_card"
			var down = ui.app.mouse_press == key
			var active = ui.register(key, Rect2(mid - bounds * 0.5, bounds)) or down
			var aim = ((ui.cursor - mid) / bounds * 2.0).clamp(- Vector2.ONE, Vector2.ONE) if active else Vector2.ZERO
			var smooth = 1.0 - exp(- dt * (22.0 if active else 12.0))
			c.hot = lerpf(c.hot, 1.0 if active else 0.0, smooth)
			c.press = lerpf(c.press, 1.0 if down else 0.0, 1.0 - exp(- dt * 33.0))
			c.look = c.look.lerp(aim, smooth)
			var q = clampf((t - started) / 0.72, 0.0, 1.0)
			var intro = pow(1.0 - q, 3.0)
			c.pos = mid + Vector2(0, 28.0 * intro)
			c.tilt = Vector2(- c.look.y * 0.15 + 0.17 * intro, c.look.x * 0.227 + 1.42 * intro)
			c.tilt += Vector2(0.03 * cos(t * 1.35), 0.087 * sin(t * 1.25)) * (1.0 - c.hot)
			c.w = w * (1.0 + 0.025 * c.hot - 0.036 * c.press + 0.02 * sin(PI * q) - 0.055 * intro)
			c.k = smoothstep(0.0, 0.45, q)
		position_print(c, t, side * 0.195, 1 if side else 2)
	glints.t = t
	glints.queue_redraw()

func position_print(c, t, angle, z):
	var sprite = c.sprite
	sprite.rotation = angle
	sprite.position = c.pos
	sprite.scale = Vector2.ONE * (c.w / PRINT_SIZE.x)
	sprite.z_index = z
	c.foil.set_shader_parameter("seconds", t + c.index * 0.683)
	c.foil.set_shader_parameter("tilt", c.tilt)
	c.foil.set_shader_parameter("look", c.look)
	c.foil.set_shader_parameter("focus", c.hot)
	c.foil.set_shader_parameter("appear", c.k)
	glints.sweep.append(c)

func shifting(t):
	if promotion and t - promotion.at >= SWAP: promotion = {}
	return not promotion.is_empty()

func title_slot(t):
	return promotion.slot if shifting(t) and t - promotion.at < SWAP * 0.5 else 0

func promote(ui, order, slot, t):
	show_prints(ui, order)
	started = t - 0.6
	promotion = {"at": t, "slot": slot}

func silhouette(c):
	var polygon = PackedVector2Array()
	var si = Vector2(sin(c.tilt.x), sin(c.tilt.y))
	var co = Vector2(cos(c.tilt.x), cos(c.tilt.y))
	for p in [Vector2(-122, -195), Vector2(122, -195), Vector2(130, -187), Vector2(130, 187),
		Vector2(122, 195), Vector2(-122, 195), Vector2(-130, 187), Vector2(-130, -187)]:
		var depth = 1.0 - (si.x * p.y - co.x * si.y * p.x) / 1200.0
		var xy = Vector2(co.y * p.x, co.x * p.y + si.x * si.y * p.x)
		polygon.append(c.pos + (xy * c.w / (260.0 * depth)).rotated(c.sprite.rotation))
	return polygon

func placement(t, pivot, width, n, i, editing):
	var side = [0.0, -1.0, 1.0][i]
	var x = 0.22 if n == 2 and not i else side * (0.33 if n == 2 else 0.52)
	var wave = sin(t * 1.45 + i * 0.81)
	var drift = Vector2(0.0, 0.007 * wave) if editing else Vector2(0.006 * sin(t * 0.83 + i), 0.024 * wave)
	var magnitude = (0.953 if i else 1.0) * (1.0 + (0.002 if editing else 0.009) * sin(t * 1.45 + i * 0.81 - 0.57))
	return {"point": pivot + width * (Vector2(x, 0.035 if i else 0.0) + drift),
		"scale": magnitude, "angle": side * 0.194, "side": side, "z": 3 - i}

func display_stack(ui, pivot, width, editing = false):
	if not visible or not initialized or not current or not cards[0].is_print: return
	var dt = clampf(ui.now - stamp, 0.0, 0.1) if stamp >= 0 else 0.0
	stamp = ui.now
	glints.sweep.clear()
	var t = ui.now
	var n = current.size()
	var swap = not editing and shifting(t)
	var spread = smoothstep(0.0, 0.47, t - started) if not editing else 1.0
	if editing: promotion = {}
	for i in range(n - 1, -1, -1):
		var c = cards[i]
		var pose = placement(t, pivot, width, n, i, editing)
		var key = ("choose_preview/" if editing else "show_off/") + str(i)
		var hot = not swap and (ui.hover == key or ui.focus == key)
		var ease = 1.0 - exp(- dt * 14.0)
		var aim = ((ui.cursor - pose.point) / Vector2(width * 0.5, width * 0.75)).clamp(- Vector2.ONE, Vector2.ONE) if hot else Vector2.ZERO
		c.look = c.look.lerp(aim, ease)
		c.hot = lerpf(c.hot, 1.0 if hot else 0.0, ease)
		var lift = 0.0
		var tip = 0.0
		if swap and (i == 0 or i == promotion.slot):
			var q = clampf((t - promotion.at) / SWAP, 0.0, 1.0)
			var former = placement(t, pivot, width, n, promotion.slot if not i else 0, editing)
			var out = -1.0 if promotion.slot == 1 else 1.0
			var arc = sin(PI * q)
			var u = smoothstep(0.2, 1.0, q) if not i else smoothstep(0.0, 0.8, q)
			var span = Vector2(out * 0.55, - 0.133) if not i else Vector2(- out * 0.49, 0.115)
			pose.point = former.point.lerp(pose.point, u) + width * span * arc
			pose.point.x = clampf(pose.point.x, 595.0, 995.0)
			pose.point.y = clampf(pose.point.y, 269.0, 317.0)
			pose.scale = lerpf(former.scale, pose.scale, u) + arc * (0.035 if not i else - 0.061)
			pose.angle = lerpf(former.angle, pose.angle, u) + out * arc * (0.095 if not i else - 0.12)
			pose.side = lerpf(former.side, pose.side, u)
			if q < 0.5: pose.z = former.z
			lift = arc * (0.085 if not i else - 0.14)
			tip = out * arc * (- 0.32 if not i else 0.21)
		c.w = width * (pose.scale + 0.012 * c.hot)
		c.k = 1.0
		c.pos = Vector2(lerpf(pivot.x, pose.point.x, spread), pose.point.y) + width * Vector2(pose.side * 0.037 * c.hot, - c.hot * 0.022)
		c.tilt = Vector2(- c.look.y * 0.064 + 0.018 * sin(t + i) + lift, c.look.x * 0.099 + 0.049 * cos(t * 0.98 + i) - 0.048 * pose.side + tip)
		position_print(c, t, (pose.angle + 0.024 * c.hot * pose.side) * spread, pose.z)
		if not swap and not ui.input_locked:
			var center = c.pos + Vector2(pose.side * width * 0.245, 0.0)
			var hit = Rect2(center - Vector2(0.19, 0.46) * width, Vector2(0.38, 0.92) * width)
			ui.register(key, hit)
			ui.buttons[-1].polygon = silhouette(c)
	glints.t = t
	glints.queue_redraw()
