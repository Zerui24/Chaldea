extends RefCounted
const Crossfire = preload("res://battle/crossfire.gd")
const BREAK_TIME = 1.08

static func break_bar(s, e):
	var f = s.boss
	if not f or not e.boss or f.e != e or f.bar + 1 >= f.info.bars.size(): return false
	f.bar += 1
	f.shield = BREAK_TIME
	f.spell = {}
	f.crossfire = {}
	f.next_pattern = f.age + BREAK_TIME + 0.14
	f.wait = 0.53
	f.reinforce = minf(f.reinforce, 0.36)
	f.turn = 1 if f.bar % 2 else 0
	e.walking = false
	e.h = float(f.info.bars[f.bar])
	e.max = e.h
	e.erase("recoil")
	s.orders.counters["break"] += 1
	s.events.append("critical")
	s.impact.stop = maxf(s.impact.stop, 0.04)
	return true

static func disk(pos, r, delay = 0.0, inner = 0.0):
	return {"type": "disk", "pos": pos, "r": r, "inner": inner, "delay": delay}

static func lane(pos, a, length, width, delay = 0.0):
	return {"type": "lane", "pos": pos, "a": a, "length": length, "width": width, "delay": delay}

static func arc(pos, a, r, span, delay = 0.0):
	return {"type": "arc", "pos": pos, "a": a, "r": r, "span": span, "delay": delay}

static func volley(zones, pos, angle, reach, n, speed, delay):
	for i in n:
		zones.append({"type": "bolt", "pos": pos, "a": angle + (i - (n - 1) * 0.5) * TAU / n, "speed": speed,
			"r": 10, "length": minf(450, reach + 115), "delay": delay})

static func spell(index, number, pos, target, phase = -1):
	var skill = Lib.bosses[index].skills[number]
	if phase >= 0:
		skill = skill.duplicate()
		skill.windup *= maxf(0.71, 0.92 - phase * 0.078)
		skill.recovery *= maxf(0.42, 0.72 - phase * 0.11)
		skill.damage += 2 * phase
	var a = (target - pos).angle()
	var r = pos.distance_to(target)
	var u = Vector2.from_angle(a)
	var v = Vector2(- u.y, u.x)
	var z = []
	match index * 2 + number:
		0: z.append(lane(pos, a, r + 85, 86))
		1: z.append(lane(pos, a, 665, 123))
		2: z.append(arc(pos, a, 350, 1.08))
		3:
			var distance = maxf(324, r + 148)
			z.append(lane(pos, a, distance, 104))
			for m in [-144, 144]: z.append(lane(pos + v * m, a, distance, 90, 0.51))
		4: z.append(arc(pos, a, 255, PI * 1.12))
		5:
			z.append(disk(target, 94))
			for m in [-1, 1]:
				z.append(disk(target + 148 * m * u, 72, 0.49))
				z.append(disk(target + 146 * m * v, 70, 0.92))
		6: z.append(lane(pos, a, r + 88, 96))
		7:
			for i in 9: z.append(arc(pos, a + [0, - 0.6, 0.6][i % 3], 327 if i == 8 else 284, 2.15 if i == 8 else 1.15, i * 0.17))
		8:
			z.append(disk(pos, 141))
			volley(z, pos, a, r, 12, 199, 0.42)
		9:
			z.append(lane(pos, a, 660, 104))
			for m in [-1, 1]: z.append(lane(pos, a + m * 0.56, 565, 70, 0.58))
		10: z.append(lane(pos, a, r + 114, 87))
		11:
			z.append(arc(pos, a, 244, PI * 1.19))
			z.append(disk(pos, 350, 1.16, 162))
		12:
			for i in range(-2, 3): z.append(lane(pos, a + 0.44 * i, 525, 50, 0.26 * (i + 2)))
		13:
			z.append(disk(pos, 371, 0, 114))
			z.append(disk(pos, 143, 1.16))
		14:
			for m in [-1, 0, 1]: z.append(lane(target + 135 * m * u - v * 395, a + PI / 2, 790, 105, 0.47 * (m + 1)))
		15:
			z.append(disk(target, 99))
			for m in 6: z.append(disk(target + Vector2.from_angle(m * TAU / 6) * 203, 72, 0.76))
			volley(z, pos, a, r, 14, 188, 1.19)
		16:
			z.append(disk(target, 94))
			for i in 6: z.append(disk(target + Vector2.from_angle(a + TAU * i / 6) * 169, 71, 0.48 + i * 0.12))
			z.append(disk(target, 116, 1.68))
		17:
			for m in [-1, 1]: z.append(lane(pos + v * m * 174, a, 850, 92))
			z.append(lane(pos, a, 890, 164, 0.77))
			volley(z, pos, a, r, 16, 203, 1.58)
	var length = 0.0
	for zone in z:
		zone.fired = false
		zone.trigger = zone.delay + skill.windup
		length = maxf(length, zone.trigger + 0.37)
	return {"skill": skill, "angle": a, "zones": z, "length": length, "age": 0.0, "number": number}

static func contains(z, pos):
	var delta = pos - z.pos
	if z.type == "disk": return delta.length() <= z.r and delta.length() >= z.inner
	var axis = Vector2.from_angle(z.a)
	var front = delta.dot(axis)
	if z.type == "lane": return front >= 0 and front <= z.length and absf(axis.cross(delta)) <= z.width * 0.5
	if z.type == "arc": return delta.length() <= z.r and front >= delta.length() * cos(z.span * 0.5)
	return false

static func turn(s, e, d):
	var f = s.boss
	if not f or e.h <= 0: return
	f.age += d
	if f.shield > 0.0:
		f.shield = maxf(0.0, f.shield - d)
		return
	Crossfire.advance(s, f, d)
	if f.shield > 0.0: return
	var delta = s.p.pos - e.pos
	var r = delta.length()
	var action = f.spell
	if action:
		action.age += d
		e.walking = false
		for z in action.zones:
			if not z.fired and action.age + 1e-08 >= z.trigger:
				z.fired = true
				if z.type == "bolt":
					s.shots.append({"pos": z.pos, "v": Vector2.from_angle(z.a) * z.speed, "a": z.a,
						"life": 3.6, "bolt": true, "orb": action.number == 1, "round": true,
						"power": action.skill.damage, "slow": action.skill.get("slow", false)})
				elif not action.skill.get("dash", false) and contains(z, s.p.pos):
					s.hurt(action.skill.damage, action.skill.get("slow", false))
				if f.shield > 0.0: return
		if action.skill.get("dash", false):
			var z = action.zones[0]
			var q = clampf((action.age - z.trigger) / 0.23, 0, 1)
			var dest = s.frontier.clip(s, z.pos + Vector2.from_angle(z.a) * z.length * q)
			if q > 0.0 and not action.get("dash_hit", false):
				var point = e.pos if e.pos.is_equal_approx(dest) else Geometry2D.get_closest_point_to_segment(s.p.pos, e.pos, dest)
				if point.distance_to(s.p.pos) < z.width * 0.5:
					action.dash_hit = true
					s.hurt(action.skill.damage)
					if f.shield > 0.0: return
			e.pos = dest
			e.walking = q > 0 and q < 1
		if action.age >= action.length:
			f.spell = {}
			f.wait = action.skill.recovery
	else:
		if absf(delta.x) > 1: e.face = -1 if delta.x < 0 else 1
		f.wait -= d
		var skill = f.info.skills[f.turn % 2]
		if f.wait <= 0 and r <= skill.reach and absf(delta.y) < 245:
			f.spell = spell(f.index, f.turn % 2, e.pos, s.p.pos, f.bar)
			f.turn += 1
			e.walking = false
		else:
			var rush = r > 315 or (f.wait <= 0 and (r > skill.reach * 0.9 or absf(delta.y) > 222))
			var pace = maxf(s.p.speed * 1.46, e.v) if rush else e.v * (1 - maxf(0.28 if e.in_ink else 0, minf(0.2, e.frost.get("n", 0) * 0.1)))
			var step = minf(pace * (1.08 + 0.09 * f.bar) * d, maxf(0, r - e.spacing))
			e.walking = step > 0
			e.pos += delta.normalized() * step
			if not e.art.air and e.walking: e.walk = fposmod(e.walk + 24 * step / e.art.stride, 24)
	if e.art.air: e.walk = fposmod(e.walk + d * e.art.fps, 24)

static func pose(e, f):
	var action = f.get("spell", {})
	var moving = floori(e.walk) % 24
	if not action: return moving if e.walking or e.art.air else 24
	var hit = 8 if f.index == 8 else 14
	var dt = action.age - action.skill.windup
	var anticipation = hit - 5
	if dt < - 0.2:
		var pre = minf(0.68, action.skill.windup - 0.2)
		if dt < - 0.2 - pre: return moving if e.art.air else 24
		return 24 + mini(anticipation, floori(((dt + 0.2 + pre) / pre) * (anticipation + 1)))
	if dt < 0: return 24 + maxi(anticipation, floori(hit + dt * 25 + 1e-07))
	var span = minf((32 - hit) / 25.0, action.length - action.skill.windup)
	if dt >= span: return moving if e.art.air else 55
	return 24 + hit + mini(31 - hit, floori(dt * (32 - hit) / span))
