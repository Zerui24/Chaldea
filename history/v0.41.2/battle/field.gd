extends RefCounted

const CASTS = ["trace", "bounce", "dart", "well", "axis", "wings", "storm", "dial", "seal"]
var marks = []
var last = null
var step = 0.0
var still = 0.0
var serial = 0
var ready = 0.0
var missiles = []
var delayed = []
var zones = []
var pets = []
var dial_index = 0

func reset(_s):
	marks = []
	last = null
	step = 0
	still = 0
	serial = 0
	ready = 0
	missiles = []
	delayed = []
	zones = []
	pets = []
	dial_index = 0

func near(s, pos, limit = 650, except = null, prefer_ranged = false):
	var pick = null
	var best = INF
	var cutoff = limit * limit
	for e in s.enemies:
		if e.h <= 0 or (except != null and e.uid == except.uid): continue
		var dist = e.pos.distance_squared_to(pos)
		if dist > cutoff: continue
		var score = dist - (cutoff if prefer_ranged and (e.k == 1 or e.boss) else 0)
		if score < best:
			pick = e
			best = score
	return pick

func burst(s, id, pos, r, power):
	s.effect(id, pos, 0.32, {"r": r})
	for e in s.enemies:
		if e.h > 0 and pos.distance_squared_to(e.pos) <= r * r: s.damage(e, power, id)

func fire(s, kind, pos, a, power, life, speed, props = {}):
	var b = {"kind": kind, "pos": pos, "a": a, "at": s.t, "power": power, "life": life, "speed": speed,
		"hit": {}, "left": 1, "back": false, "wide": 18}
	b.merge(props, true)
	missiles.append(b)

func later(s, kind, pos, r, power, wait):
	if delayed.size() < 48: delayed.append({"kind": kind, "pos": pos, "r": r, "power": power, "at": s.t + wait})

func beam(s, id, pos, a, length, width, power):
	var axis = Vector2.from_angle(a)
	s.effect(id, pos, 0.29, {"r": width, "a": a, "length": length})
	for e in s.enemies:
		var delta = e.pos - pos
		var q = delta.dot(axis)
		if e.h <= 0 or q < -9 or q > length or absf(axis.cross(delta)) > width: continue
		s.damage(e, power * 2.1 if id == "dial" and e.k >= 3 else power, id)
		if id == "dial" and e.k < 3: e.frozen_until = s.t + (1 + 0.15 * s.potency.dial) * s.duration()

func echo(s, id, pos, a = 0.0):
	if not s.evolved(id): return
	match id:
		"oath":
			for j in 1 + s.volley():
				fire(s, id, pos, a + [0.0, - 0.24, 0.24, 0.43][j], 0.77, 0.78, 620, {"left": 15, "wide": 45})
		"katana": beam(s, id, pos, a, 395, 46 * s.area(), 0.88)
		"twins": later(s, id, pos, 92 * s.area(), 0.8, 0.24)
		"banner": later(s, id, pos, 78 * s.area(), 0.6, 0.11)

func cast(s, id, target):
	var n = s.potency[id]
	var o = s.p.pos
	var r = (47 + 4 * n) * s.area()
	var a = (target.pos - o).angle()
	match id:
		"trace":
			for i in 1 + floori((n - 1) / 3.0) + s.volley():
				fire(s, id, o, a + i * 2.17, 0.5 + 0.055 * n, (2.35 + 0.22 * n) * s.duration(), 410, {"left": 999})
		"bounce":
			for j in 1 + s.volley():
				var other = near(s, o, 560, target) if j else target
				fire(s, id, o, a, 0.64 + 0.07 * n, 4 * s.duration(), 565, {"left": 3 + n, "lock": other if other else target, "returns": 0, "at": s.t + 0.09 * j})
		"dart":
			var count = 2 + floori(n / 3.0) + s.volley() + (2 if s.evolved(id) else 0)
			for i in count:
				fire(s, id, o, a + (i - (count - 1) * 0.5) * 0.31, 0.31 + 0.037 * n, 1.8, 455, {"lock": target, "at": s.t + 0.06 * i})
		"well":
			zones.append({"kind": id, "pos": target.pos, "r": (64 + 6 * n) * s.area(), "life": (2.5 + 0.18 * n) * s.duration(), "next": s.t, "at": s.t})
		"axis":
			var width = (36 + n * 5) * s.area()
			for side in [-1, 1]: beam(s, id, o, side * PI / 2, 410, width, 0.94 + 0.16 * n)
			if s.evolved(id):
				for dir in [0, PI]: beam(s, id, o, dir, 510, width * 0.72, 0.38 + 0.067 * n)
		"wings":
			for side in [-1, 1]:
				var dir = side * s.t * 1.88 + (0 if side == 1 else PI)
				var from = o + Vector2(cos(dir) * 105, sin(dir) * 72 - 20)
				var to = near(s, o + Vector2(cos(dir) * 217, sin(dir) * 166), 270)
				if to == null: to = target
				s.effect("wing", from, 0.29, {"r": side, "target": to.pos})
				later(s, id, to.pos, r, 0.61 + 0.087 * n, 0.21)
			for j in s.volley():
				var side = 1 if j % 2 else -1
				var dir = side * s.t * 1.88 + (0 if side == 1 else PI)
				var from = o + Vector2(cos(dir) * 105, sin(dir) * 72 - 20)
				var to = near(s, from, 570, target) if j != 1 else target
				if to == null: to = target
				s.effect("wing", from, 0.34 + 0.06 * j, {"r": side, "target": to.pos})
				later(s, id, to.pos, r, 0.61 + 0.087 * n, 0.27 + 0.06 * j)
			if s.evolved(id): later(s, id, target.pos, r, 0.74, 0.36)
		"storm":
			var list = []
			for e in s.enemies:
				if e.h > 0 and e.pos.distance_squared_to(o) < 291600: list.append(e)
			for i in 1 + floori((n + 1) / 3.0) + s.volley():
				var to = list.pop_at(s.rng.randi_range(0, list.size() - 1)) if list else target
				var power = (0.98 + 0.125 * n) * (0.56 if i and to.uid == target.uid else 1)
				later(s, id, to.pos, r, power, 0.08 * i)
				if s.evolved(id): later(s, id, to.pos, r, power * 0.4, 0.32 + 0.08 * i)
		"dial":
			var dir = ((dial_index % 12) - 3) * TAU / 12
			dial_index += 1
			beam(s, id, o, dir, 535, (29 + 3 * n) * s.area(), 0.7 + 0.09 * n)
			if s.evolved(id): beam(s, id, o, dir + PI, 535, (29 + 3 * n) * s.area(), 0.7 + 0.09 * n)
		"seal":
			r = (260 + 22 * n) * s.area()
			s.effect("seal", o, 0.68, {"r": r})
			for e in s.enemies:
				if e.h > 0 and e.pos.distance_squared_to(o) <= r * r: s.damage(e, e.h / s.p.atk + 1 if e.k < 3 else 2.4 + 0.6 * n, id)
			if s.evolved(id):
				for gem in s.loot: gem.pull = true

func fly(s, b, d):
	if s.t < b.at: return true
	b.life -= d
	if b.life <= 0: return false
	var speed = d * b.speed * s.flight()
	var pos = s.p.pos
	if b.kind == "dart":
		if not b.lock or b.lock.h <= 0: b.lock = near(s, b.pos)
		if b.lock: b.a = lerp_angle(b.a, (b.lock.pos - b.pos).angle(), minf(1, d * 15))
	if b.kind == "bounce":
		if b.back:
			if b.pos.distance_to(pos) < 28:
				b.back = false
				b.lock = near(s, b.pos)
			else: b.a = (pos - b.pos).angle()
		if not b.back:
			if not b.lock or b.lock.h <= 0: b.lock = near(s, b.pos)
			if b.lock: b.a = (b.lock.pos - b.pos).angle()
	if b.kind == "gate":
		b.travel += speed
		var q = minf(1, b.travel / b.length)
		var bend = 4 * q * (1 - q) * b.bend
		var point = b.origin + b.travel * b.axis + Vector2(- b.axis.y, b.axis.x) * bend
		b.a = (point - b.pos).angle()
		b.pos = point
	else: b.pos += speed * Vector2.from_angle(b.a)
	if b.kind == "trace":
		var off = b.pos - pos
		var clipped = s.frontier.clip(s, b.pos, 3.0)
		var bounced = false
		if absf(off.x) > 551 or clipped.x != b.pos.x:
			b.a = PI - b.a
			b.pos.x = clampf(clipped.x, pos.x - 550, pos.x + 550)
			bounced = true
		if absf(off.y) > 285 or clipped.y != b.pos.y:
			b.a = - b.a
			b.pos.y = clampf(clipped.y, pos.y - 284, pos.y + 284)
			bounced = true
		if bounced:
			b.hit.clear()
			if s.evolved("trace"): burst(s, "trace", b.pos, 92, 0.62)
			else: s.effect("trace", b.pos, 0.17, {"r": 19})
	if b.back: return true
	var radius: float = b.wide * s.area()
	var point: Vector2 = b.pos
	for e in s.enemies:
		var dist:= point.distance_to(e.pos)
		if dist > radius + 19 or (dist > radius + 4 and not e.boss) or e.h <= 0 or e.uid in b.hit: continue
		if b.kind == "bounce":
			if b.lock and b.lock.uid != e.uid: continue
			s.damage(e, b.power * (1 + mini(5, b.returns) * 0.085 if s.evolved("bounce") else 1), "bounce")
			b.left -= 1
			if b.left == 0: return false
			b.returns += 1
			b.lock = near(s, b.pos, 360, e)
			b.back = not b.lock
			b.at = s.t + 0.055
			s.effect("bounce", b.pos, 0.17, {"r": 19})
			return true
		b.hit[e.uid] = true
		s.damage(e, b.power, b.kind)
		b.left -= 1
		if b.left == 0: return false
	return absf(b.pos.x - pos.x) < 1060 and absf(b.pos.y - pos.y) < 780

func ground(s, z, d):
	if s.t - z.at >= z.life: return false
	var r = z.r
	if z.kind == "well" and s.evolved("well"):
		z.pos = z.pos.lerp(s.p.pos, d * 0.69)
		r *= 1 + 0.38 * (s.t - z.at) / z.life
	z.draw_r = r
	if s.t >= z.next:
		z.next = s.t + 0.43
		for e in s.enemies:
			var dist = e.pos.distance_to(z.pos)
			if e.h <= 0 or dist > r or (z.kind == "forge" and dist < r * 0.62): continue
			s.damage(e, 0.21 + 0.028 * s.potency.well if z.kind == "well" else 0.29, z.kind)
	return true

func companions(s, d):
	var n = s.potency.familiar
	if not n: return
	var pos = s.p.pos
	var count = 2 if s.evolved("familiar") else 1
	for i in count:
		if i == pets.size(): pets.append({"pos": pos, "at": 0.0, "face": 1, "lock": null, "check": 0.0})
		var cat = pets[i]
		if not cat.lock or cat.lock.h <= 0 or cat.lock.pos.distance_to(pos) > 490 or cat.check <= s.t:
			cat.lock = near(s, pos, 465, pets[0].lock if i else null, true)
			if not cat.lock: cat.lock = near(s, pos, 435)
			cat.check = s.t + 0.65
		var goal = cat.lock.pos if cat.lock else pos + Vector2(47 if i else -47, 29)
		var r = cat.pos.distance_to(goal)
		if r > 7:
			if absf(goal.x - cat.pos.x) > 1: cat.face = 1 if goal.x > cat.pos.x else -1
			cat.pos = cat.pos.move_toward(goal, (285 + 19 * n) * d)
		if cat.lock and r < 37 and cat.at <= s.t:
			burst(s, "familiar", cat.pos, 49 * s.area(), (0.56 + 0.082 * n) * (0.62 if i else 1))
			cat.at = s.t + 0.8

func gate_shot(s, m, i, target, repeat):
	var off = target.pos - m.pos
	var length = maxf(1, off.length())
	var bend = (-1 if repeat else 1) * (i - (marks.size() - 1) * 0.5) * 24 * minf(1, length / 285)
	var power = (0.64 + 0.07 * s.potency.gate) * (0.7 if repeat else 1)
	fire(s, "gate", m.pos, off.angle(), power, maxf(1.32, (length + 60) / 780), 880 if repeat else 780,
		{"origin": m.pos, "axis": Vector2.from_angle(off.angle()), "length": length, "bend": bend,
			"travel": 0.0, "skin": 4 if repeat else m.skin, "at": s.t + (0.28 if repeat else 0),
			"left": 2 + floori(s.potency.gate / 3.0), "echo": repeat})

func gates(s, d):
	var n = s.potency.gate
	if not n: return
	var pos = s.p.pos
	if last == null: last = pos
	var delta = pos - last
	last = pos
	if delta.length() > 0.001 and s.p.moving:
		still = 0
		step += delta.length()
		var spacing = 65 - 2 * n
		if step >= spacing and s.t >= ready:
			step = minf(spacing, step - spacing)
			var at = pos - delta.normalized() * (spacing + step) - Vector2(0, 22)
			for j in marks.size():
				if marks[j].pos.distance_to(at) < 28:
					marks.remove_at(j)
					break
			marks.append({"pos": at, "at": s.t, "skin": serial % 5})
			serial += 1
			if marks.size() > 3 + floori(n * 0.5): marks.pop_front()
			ready = s.t + 0.145
		return
	if not marks: return
	still += d
	if still < 0.105: return
	var targets = []
	for e in s.enemies:
		if e.h > 0 and e.pos.distance_to(pos) < 650:
			e.priority = e.pos.distance_to(pos) - (3000 if e.boss else (1200 if e.k >= 3 else 0))
			targets.append(e)
	if not targets: return
	targets.sort_custom(func(a, b): return a.priority < b.priority)
	var focus = targets[0].boss or targets[0].k >= 3
	for i in marks.size():
		var m = marks[i]
		var target = targets[0 if focus else i % mini(targets.size(), 7)]
		gate_shot(s, m, i, target, false)
		var repeat = s.evolved("gate") and (i == 0 or i == marks.size() - 1)
		if repeat: gate_shot(s, m, i, target, true)
		s.effect("release", m.pos, 0.48 if repeat else 0.25, {"skin": m.skin})
	for i in s.volley():
		var m = marks[i % marks.size()]
		var extra = m.duplicate()
		extra.pos += Vector2(0, [-32, 32, -55][i])
		gate_shot(s, extra, i % marks.size(), targets[0 if focus else (i + 1) % targets.size()], false)
		s.effect("release", extra.pos, 0.25, {"skin": extra.skin})
	marks = []
	step = 0
	ready = s.t + 0.56 * s.recovery()

func advance(s, d):
	gates(s, d)
	var closest = null
	for id in CASTS:
		if not s.potency[id] or s.next[id] > s.t: continue
		if not closest: closest = near(s, s.p.pos, 560)
		if not closest: break
		cast(s, id, closest)
		s.next[id] = s.t + s.interval(id)
	var write = 0
	for x in delayed:
		if s.t < x.at:
			delayed[write] = x
			write += 1
		else: burst(s, x.kind, x.pos, x.r, x.power)
	delayed.resize(write)
	write = 0
	for z in zones:
		if ground(s, z, d):
			zones[write] = z
			write += 1
	zones.resize(write)
	write = 0
	for b in missiles:
		if fly(s, b, d):
			missiles[write] = b
			write += 1
	missiles.resize(write)
	companions(s, d)
