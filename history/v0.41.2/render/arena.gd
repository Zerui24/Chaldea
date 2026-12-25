extends "res://render/landmarks.gd"
var run
var cheap = false
var offset = Vector2.ZERO
var shadow_tex
const MAP_SCALE = 1.65
var landscape = ColorRect.new()
var last_map = -1
var terrain_texture
var terrain_size = Vector2.ZERO
var impact_layer = preload("res://render/impact_layer.gd").new()
var flash_layer = preload("res://render/vanish.gd").new()

func _ready():
	super._ready()
	landscape.size = FULL.size
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	landscape.z_index = -5
	landscape.material = ShaderMaterial.new()
	landscape.material.shader = preload("res://render/landscape.gdshader")
	landscape.visible = false
	add_child(landscape)
	add_child(flash_layer)
	add_child(impact_layer)
	var mask = Image.create(64, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 64:
			if Vector2((x - 31.5) / 32.0, (y - 7.5) / 8.0).length_squared() < 1: mask.set_pixel(x, y, Color.WHITE)
	shadow_tex = ImageTexture.create_from_image(mask)

func set_run(s):
	run = s
	flash_layer.run = s
	impact_layer.run = s
	impact_layer.queue_redraw()
	queue_redraw()
	flash_layer.queue_redraw()

func visible_point(pos, extra = 72):
	return pos.x >= - extra and pos.y >= - extra and pos.x <= 1152 + extra and pos.y <= 648 + extra

func map_tile(s, base):
	draw_texture_rect(terrain_texture, Rect2(base, terrain_size), false)
	var scenery = Lib.terrain[s.sector]
	var i = 0
	var fire = Lib.pic("fx/fire.png")
	for l in scenery.lights:
		i += 1
		var pos = base - Vector2(16, 16) + Vector2(l[0] * (terrain_size.x + 32) / 1536, l[1] * (terrain_size.y + 32) / 1024)
		if not visible_point(pos, 96): continue
		var phase = s.t * 8.6 + i * 31 + (base.x - offset.x) * 0.043 + (base.y - offset.y) * 0.14
		var alpha = 0.45 + 0.14 * sin(phase) + 0.13 * cos(phase * 1.87)
		draw_texture_rect(fire, Rect2(pos - Vector2(92, 92), Vector2(184, 184)), false, fade(Color.WHITE, alpha))
		for j in (4 if cheap else 10):
			var q = fposmod(j * 0.745 + i * 0.311 + s.t * (0.56 + (j % 3) * 0.16), 1.0)
			var particle = pos + Vector2((j - 4) * 5.8 + q * 13 * sin(phase * 0.23 + j) + q * 8, - q * (37 + (j % 4) * 11))
			draw_rect(Rect2(particle.floor(), Vector2((j % 3) + 1, 3 if j % 3 else 5)), fade(Color("ff8f34") if j % 2 else Color("ffcb60"), (1 - q) * 0.95))

func terrain(s):
	if s.sector != last_map:
		last_map = s.sector
		terrain_texture = Lib.pic("maps/%d.png" % s.sector)
		terrain_size = terrain_texture.get_size() * (MAP_SCALE if last_map else 1.0)
		landscape.material.set_shader_parameter("ground", terrain_texture)
		landscape.material.set_shader_parameter("scene", last_map)
		landscape.material.set_shader_parameter("dye", Color(GROUND[last_map]))
		landscape.material.set_shader_parameter("scale_px", MAP_SCALE)
	landscape.visible = s.sector != 0 and s.variant < 0
	var pos = (offset + s.origin - terrain_size * 0.5).round()
	if landscape.visible:
		landscape.material.set_shader_parameter("center", (offset + s.origin).round())
		landscape.material.set_shader_parameter("age", s.t)
		landscape.material.set_shader_parameter("simple", cheap)
		location(s, pos)
		return
	pos.x -= ceilf(pos.x / terrain_size.x) * terrain_size.x
	pos.y -= ceilf(pos.y / terrain_size.y) * terrain_size.y
	for ix in range(int(pos.x), 1152, int(terrain_size.x)):
		for iy in range(int(pos.y), 648, int(terrain_size.y)): map_tile(s, Vector2(ix, iy))
	if not s.sector and not cheap:
		for i in 52:
			var x = fposmod(i * 389 + s.t * 17 + 9 * sin(s.t * 1.2 + i), 1152)
			var y = 648 - fposmod(i * i * 77 + s.t * (18 + i % 21), 648)
			draw_rect(Rect2(floor(x), floor(y), 1 + i % 3, 2), Color("ff925699") if i % 3 else Color("ffcc8cba"))

func loot(s):
	var ordinary = Lib.pic("fx/xp.png")
	var doubled = Lib.pic("fx/double.png")
	for b in s.loot:
		var pos = offset + b.pos
		if visible_point(pos, 14):
			draw_texture_rect(doubled if b.double else ordinary, Rect2((pos - Vector2(8, 10)).round(), Vector2(16, 20)), false)
	for b in s.pots:
		var pos = b.pos + offset
		if b.h > 0 and visible_point(pos): stamp("pot", pos)
	for b in s.food:
		var pos = b.pos + offset
		if visible_point(pos):
			glow(pos, 35, Color("c9fb89a9"))
			stamp("food", pos + Vector2(0, sin(s.t * 4) * 2))
	for b in s.chests:
		var pos = b.pos + offset
		if visible_point(pos):
			var q = s.t - b.at
			var rise = maxf(0, 1 - q / 0.42)
			pos.y -= absf(sin(q * 10)) * rise * 34 + sin(q * 4) * 2.8
			glow(pos, 64 + sin(q * 5) * 6, Color("ffb54dbf"))
			ellipse(pos + Vector2(0, 17), 25, 6, Color("2610276b"))
			picture(Lib.pic("ui/treasure.png"), pos, 56)
			for i in 5:
				var u = Vector2.from_angle(q * 1.8 + i * TAU / 5)
				star(pos + u * Vector2(31, 24), 4 + sin(q * 5 + i) * 3.1, CREAM)
		else:
			var v = (pos - MID).normalized()
			var point = MID + v * minf(528 / maxf(0.01, absf(v.x)), 215 / maxf(0.01, absf(v.y)))
			glow(point, 29, Color("e4984abf"))
			picture(Lib.pic("ui/treasure.png"), point, 34)
			var side = Vector2(- v.y, v.x)
			draw_colored_polygon(PackedVector2Array([point + v * 28, point + v * 17 + side * 5, point + v * 17 - side * 5]), GOLD)

func guards(s):
	if not s.boss: return
	var f = s.boss
	phase_art(f, offset)
	if f.spell and not f.spell.skill.get("dash", false):
		for z in f.spell.zones:
			warning_zone(z, f.spell.age, offset, 1.0, Color(f.info.hue[f.spell.number]))

func units(s):
	var seen = []
	var spots = PackedVector2Array()
	var haze = not cheap and s.enemies.size() < 86
	for e in s.enemies:
		var pos = (e.pos + offset).round()
		if not visible_point(pos, 385 if e.boss else 150 if e.get("pillar", false) else 119): continue
		seen.append(e)
		spots.append(pos)
		if haze: glow(pos + Vector2(0, 2), 39 * (1 if e.k < 3 else Lib.cfg.troopSize[e.k]), Color("06081ab5"))
	for i in seen.size():
		var e = seen[i]
		var f = 1.0 if e.k < 3 else Lib.cfg.troopSize[e.k]
		var half = Vector2(19, 4) * f
		draw_texture_rect(shadow_tex, Rect2(spots[i] + Vector2(0, e.feet) - half, half * 2), false, Color("0308178c"))
	for i in seen.size():
		var e = seen[i]
		if e.k < 3: continue
		var color = [Color("c791ff"), Color("ff914a"), Color("ffd465")][e.k - 3]
		glow(spots[i], 48 * Lib.cfg.troopSize[e.k], fade(color, 0.35))
		draw_set_transform(spots[i] + Vector2(0, e.feet), 0, Vector2(1, 0.22))
		ring(Vector2.ZERO, 29 * Lib.cfg.troopSize[e.k], color, 3)
		home_transform()
	for i in seen.size(): unit_sprite(seen[i], spots[i], s.boss)
	for i in seen.size():
		var e = seen[i]
		if e.boss or (e.h >= e.max and e.k < 3): continue
		var pos = spots[i]
		var color = [Color("c791ff"), Color("ff914a"), Color("ffd465")][e.k - 3] if e.k >= 3 else Color("ff7c75")
		var w = roundi(52 * Lib.cfg.troopSize[e.k]) if e.k >= 3 else 32
		bar(Rect2(pos.x - w * 0.5, pos.y - e.head, w, 5 if e.k >= 3 else 3), e.h / e.max, color)
	for i in seen.size():
		var e = seen[i]
		var pos = spots[i]
		if e.frozen_until > s.t or e.frost: glow(pos, 52, Color("7ee8ff78"))
		if e.burn: glow(pos, 42, Color("c836cc87") if e.burn.get("brand", false) else Color("ff831f8f"))
	for i in seen.size():
		var e = seen[i]
		if e.frozen_until > s.t or e.frost: star(spots[i] + Vector2(16, -23), 7, ICE)
	for i in seen.size():
		if not seen[i].burn: continue
		var pos = spots[i]
		for j in 4:
			var q = fposmod(s.t * 1.8 + j * 0.24, 1.0)
			draw_rect(Rect2(pos + Vector2(sin(j * 24 + q * 4) * 14, 15 - q * 54), Vector2(4, 7)), fade(Color("fc69bd") if seen[i].burn.get("brand", false) else Color("ffbb50"), 1 - q * 0.8))
	for i in seen.size():
		var e = seen[i]
		var pos = spots[i]
		if e.get("pillar", false):
			var eye = pos - Vector2(0, 52)
			var power = clampf(1.0 - e.cool / 0.85, 0, 1)
			glow(eye, 19 + power * 20, fade(Color("ff541e"), 0.24 + 0.54 * power))
			if power > 0:
				ring(eye, 39.0 - power * 24, fade(GOLD, power), 2.2)
				star(eye, 14 * power, Color("fff4ac"))
		if e.get("parcel", false):
			var flag = pos + Vector2(0, - e.head - 16 + sin(4 * s.t) * 4)
			glow(flag, 35, GOLD)
			diamond(flag, 10, Color("a75836"))
			star(flag, 14, CREAM)
		if e.get("dragon", 0) > s.t:
			var center_pos = pos + Vector2(-14, -52 if e.boss else -30)
			var light = minf(1.0, (e.dragon - s.t) * 3.0)
			draw_set_transform(center_pos)
			facet([-8, -4, -3, -3, 0, -9, 3, -3, 8, -4, 4, 1, 0, 8, -4, 1], fade(Color("31132c"), light))
			facet([0, -6, 3, 0, 0, 6, -3, 0], fade(Color("ff4f7a"), light))
			star(Vector2(0, -1), 3.6, fade(CREAM, light))
			home_transform()
		if e.broken_until > s.t:
			var mark = pos - Vector2(12, e.head + 8)
			line(mark + Vector2(-3, -4), mark + Vector2(5, 4), Color("81ddff"), 2)
			line(mark + Vector2(5, -4), mark + Vector2(-3, 4), Color("81ddff"), 2)
		if (e.k == 1 or e.k == 4) and not e.get("pillar", false) and e.cool < 0.45 and pos.distance_to(MID) < 520:
			var power = 1 - e.cool / 0.45
			var tint = Color("e289ff") if e.k == 4 or e.id == 24 else Color("ffbd6c")
			var point = pos + Vector2(20 * e.face if e.k == 1 else 0, -5)
			glow(point, 8 + 10 * power, fade(tint, 0.66))
			ring(point, 13 - 9 * power, tint, 1.5)
			star(point, 3 + 6 * power, CREAM)
	for d in s.deaths:
		var pos = d.e.pos + offset
		if not visible_point(pos, 145): continue
		var q = d.age / d.life
		var count = 13 if d.e.boss else (4 if cheap else 7)
		var k = 1.6 if d.e.boss else 1
		for j in count:
			var turn = d.e.uid * 23.3 + j * 2.399
			var point = pos + (Vector2.from_angle(turn) * Vector2(18, 29) * (0.64 + 0.93 * q) - Vector2(0, q * q * 24)) * k
			var width = roundf(1 + (1 - q) * (1 + j % 3)) * k
			draw_rect(Rect2(point.round(), Vector2.ONE * width), fade(Color("ffd590") if j % 3 else Color("eddae6"), 1 - q * q))

func projectile(b):
	var pos = b.pos + offset
	if not visible_point(pos, 38): return
	var u = Vector2.from_angle(b.a)
	if b.round or b.slow or b.bolt:
		var c = Color("ff557b") if b.bolt else (Color("d872ff") if b.slow else Color("ff973e"))
		glow(pos, 22, fade(c, 0.91))
		line(pos, pos - u * 21, fade(c, 0.66), 5)
		draw_circle(pos, 9 if b.bolt else 7, Color("46162c"))
		draw_circle(pos, 7 if b.bolt else 5, c)
		draw_circle(pos, 3, Color("fff0b7"))
		if b.orb: ring(pos, 10, Color("ffc385"), 1.5)
	else:
		var v = Vector2(- u.y, u.x)
		line(pos - u * 18, pos + u * 7, Color("2e1721"), 4)
		line(pos - u * 17, pos + u * 7, Color("ffbe66"), 1.6)
		draw_colored_polygon(PackedVector2Array([pos + u * 12, pos - u * 2 + v * 5, pos - u * 2 - v * 5]), Color("fff1ae"))

func player(s):
	var p = s.p
	if s.np:
		actor(s.hero.id, s.p.pos + offset, HERO_SCALE, p.face, "np", s.t, phase_for_np(s.hero, s.np.age), false, s.np)
		return
	if s.sector == 3:
		var rel = p.pos - s.origin
		var inlet = 416.0 * exp(- pow((rel.x + 436.0) / 307.0, 2.0)) if rel.y < 0 else 390.0 * exp(- pow((rel.x - 515.0) / 313.0, 2.0))
		var depth = maxf(absf(rel.x) - 932.0, absf(rel.y + 37.0) + inlet - 577.0)
		var pier = (absf(rel.x + 465.0) < 47.0 and rel.y < -219.0) or (absf(rel.x - 491.0) < 50.0 and rel.y > 177.0)
		if depth > 0.0 and not pier:
			draw_set_transform(MID + Vector2(0, 52), 0.0, Vector2(1.0, 0.35))
			for j in 2:
				var r = fposmod(s.t * (1.82 if p.moving else 0.74) + j * 0.5, 1.0)
				ring(Vector2.ZERO, 13.0 + r * 30.0, fade(ICE, (1.0 - r) * 0.81), 2.6)
			home_transform()
	if p.inv > 0:
		var hue = Color("80ffff") if s.t - s.ward_hit < 0.48 else Color("ff526f")
		glow(MID, 73, fade(hue, 0.45 + 0.25 * sin(s.t * 27)))
		ring(MID, 48, fade(hue, 0.47), 2)
	if s.hero.id == "mash" and s.skill.guarding(s):
		actor("mash", MID, HERO_SCALE, s.skill.facing, "guard", s.t, (s.t - s.skill.guard_at) / 0.8)
	elif s.attack:
		var action = s.attack
		if action.has("pos"): action.screen = action.pos + offset
		actor(s.hero.id, MID, HERO_SCALE, p.face, "strike", s.t, action.time / maxf(0.0001, action.duration), false, action)
	else: actor(s.hero.id, MID, HERO_SCALE, p.face, "walk" if p.moving else "idle", p.walk if p.moving else s.t)
	if s.sanctuary:
		ring(MID, 63, Color("ffd67ad4"), 1.8)
		for j in 6: star(MID + Vector2.from_angle(j * PI / 3 - s.t * 0.71) * 63, 7, GOLD)
	if p.slow > 0:
		for i in 3: line(MID + Vector2(-15 + i * 15, 19), MID + Vector2(-15 + i * 15, 29), ICE, 2)

const GROUND = ["ffffff", "dfd9e1", "d4cbd4", "e4dee6", "f3f1ff", "d4c9d0", "b2adbb", "d2cdd8", "e3e0fc"]
const SKY = ["ff9c55", "ffdb6d", "ffb86b", "affbff", "b5edff", "ffba6b", "fff7b0", "d487fe", "8eb0ff"]

func location(s, base):
	var k = s.sector
	var hue = Color(SKY[k])
	for light in Lib.terrain[k].lights:
		var p = base + Vector2(light[0], light[1]) * MAP_SCALE
		if not visible_point(p, 154): continue
		var r = sin(s.t * 3.8 + light[0] * 0.16)
		var warm = Color("ffba5e") if k != 8 else ICE
		glow(p, 131 + r * 15, fade(warm, 0.35 + 0.08 * r))
		if k == 4:
			for j in 9:
				var dx = round(sin(light[1] + j * 8.0) * 6)
				var y = fposmod(j * 8.0 + s.t * 6.0, 72.0)
				rule(p.x + dx - y * 0.18, p.y + y + 25, 4 + y * 0.28, fade(warm, 0.4 * (1.0 - y / 72.0)), 2.0)
	if cheap: return
	var time = s.t
	var shift = offset + s.origin
	match k:
		1, 6:
			for j in 3:
				var ox = fposmod(159.0 + j * 512 + shift.x * 0.62 + sin(0.24 * time) * 66.0, 1550.0)
				draw_polygon(PackedVector2Array([Vector2(ox, -30), Vector2(ox + 166, -30), Vector2(ox - 380, 660), Vector2(ox - 542, 660)]), PackedColorArray([fade(hue, 0.088), fade(hue, 0.016), CLEAR, fade(hue, 0.032)]))
		4:
			for i in 6: glow(Vector2(fposmod(i * 297 + time * 18 + shift.x * 0.12, 1770) - 310, 100 + (i * 213) % 460), 318, Color("bfd8e51d"))
		8:
			var origin = shift
			for j in 24:
				var a = j * PI / 12.0 + time * 0.055
				var p = origin + Vector2.from_angle(a) * (279.0 + 8 * sin(time + j))
				if visible_point(p, 14): star(p, 6.0 + sin(time * 2 + j) * 3, fade(GOLD, 0.68))
	for j in 52:
		var wind = (121.0 if k == 5 else (24.0 if k in [1, 3] else 5.0))
		var x = fposmod(j * 349.0 + time * wind + sin(time + j) * 11.0 + shift.x * 0.93, 1210.0) - 29.0
		var y = fposmod(j * j * 137.0 + time * (19.0 + j % 14) * (1.0 if k in [1, 5, 4] else -1.0) + shift.y * 0.93, 684.0) - 18.0
		var c = fade(hue, 0.14 + 0.28 * (0.5 + 0.5 * sin(time * 2.1 + j)))
		if k in [1, 7, 8]: star(Vector2(x, y), 3.0 + j % 4, c)
		elif k == 5: line(Vector2(x, y), Vector2(x - 17 - j % 13, y - 2), fade(c, 0.15))
		elif k == 4: line(Vector2(x, y), Vector2(x + 2, y - 12), fade(c, 0.088))
		else: draw_rect(Rect2(floorf(x), floorf(y), 2 + j % 3, 2), c)
