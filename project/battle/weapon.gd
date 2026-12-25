extends RefCounted

const Staff = preload("res://battle/staff.gd")
const REF_PERIOD = 0.72
const EPS = 1e-07
var cursor = 0
var serial = 0
var last = {}
var pending = []
var audit = null

func reset():
	cursor = 0
	last = {}
	pending.clear()

func interrupt(s):
	if s.attack and not s.attack.get("hit", false): cursor = int(s.attack.get("cursor", cursor))
	last = {}
	pending.clear()

func move_for(s):
	var index = int(s.hero.order[cursor])
	if s.hero.id == "mash" and s.skill.counter: index = 1
	return Lib.motions[s.hero.id][index]

func period(s, move):
	var shot = move.shape in ["projectile", "splash"] or move.has("wave")
	return move.period * s.recovery() * (s.reload_rate() if shot else 1.0)

func delay(s):
	return period(s, last if last and (s.attack or s.cd > EPS) else move_for(s))

func power(s, move):
	return (1.27 + 0.13 * s.potency[s.hero.weapon]) * move.factor * move.period / REF_PERIOD

func reach(s, move):
	return (move.reach + move.grow * s.potency[s.hero.weapon]) * s.area()

func start(s):
	var move = move_for(s)
	var r = reach(s, move)
	var target = s.nearest(r)
	if target == null and move.has("wave"): target = s.nearest(r + 165.0 * s.flight())
	if target == null: return
	if s.hero.id == "nobu" and move.m == "shoot" and s.trained(2) and not s.p.moving:
		var foe = s.skill.priority(s, s.p.pos, r)
		if foe != null: target = foe
	last = move
	var span = period(s, move)
	var duration = span * minf(1.0, move.frames / (60.0 * move.period))
	var c = s.begin(target, s.hero.weapon, duration)
	serial += 1
	c.serial = serial
	c.cursor = cursor
	c.move = move
	c.m = move.m
	c.phase = 0
	c.back = false
	c.moving = s.p.moving
	c.point = target.pos
	c.bonus = 1.0
	c.aim = c.angle
	if move.shape == "staff": Staff.begin(s, c, r)
	s.p.delay = span
	cursor = (cursor + 1) % s.hero.order.size()
	if s.hero.id == "mash" and s.skill.counter:
		c.counter = true
		s.skill.counter = false
		c.bonus = 1.3
		cursor = 0
	if audit != null: audit.append([s.t, serial, move.m, span])
	if move.shape == "area":
		s.effect("arm_tell", c.point, duration * move.hits[0], {"r": move.width * s.area(), "a": c.angle})

func advance(s, dt):
	while pending and pending[0].at <= s.t + EPS:
		var echo = pending.pop_front()
		fire(s, echo.c, echo.n, echo.power)
	if s.hero.id == "mash" and s.skill.guarding(s): return
	if not s.attack and s.cd <= EPS:
		var remain = clampf(- s.cd, 0.0, dt - EPS) if s.cd > - dt + EPS else 0.0
		start(s)
		if s.attack: s.cd -= remain
	var c = s.attack
	if not c or not c.has("move"): return
	c.time += dt
	var move = c.move
	if move.shape == "staff":
		# Lock aim on release. The same view drives the rig and swept collision.
		if not c.hit:
			var r = reach(s, move)
			lock_on(s, c, r)
			c.staff_view = Staff.aim(c.angle, r)
			s.p.face = c.staff_view.face
		Staff.advance(s, c, power(s, move) * c.bonus)
	else:
		while c.phase < move.hits.size() and c.time + EPS >= c.duration * move.hits[c.phase]:
			strike(s, c)
			c.phase += 1
	if c.time + EPS >= c.duration:
		if s.hero.id == "emiya" and c.m == "throw": s.skill.collect_pair(s)
		s.attack = {}

func lock_on(s, c, r):
	if c.target.h <= 0 or c.target.pos.distance_squared_to(s.p.pos) > r * r:
		var other = s.nearest(r)
		if other != null: c.target = other
	if c.target.h > 0:
		var d = c.target.pos - s.p.pos
		if d.length_squared() > 0.01: c.angle = d.angle()
	s.angle = c.angle
	s.p.face = -1 if cos(c.angle) < 0 else 1

func strike(s, c):
	var move = c.move
	var n = s.potency[c.id]
	var r = reach(s, move)
	var width = move.width
	if move.shape == "arc": width = minf(205.0, width + (4.0 if move.base == "great" else 2.0) * n)
	elif move.shape in ["line", "projectile"]: width = (width + 1.6 * n) * s.area()
	if c.get("counter", false) and s.trained(1): width = 240.0
	if not c.phase and move.shape != "area":
		lock_on(s, c, r + (165.0 * s.flight() if move.has("wave") else 0.0))
	c.hit = true
	if s.hero.id == "mash":
		s.events.append("shield_sweep" if c.m == "sweep" else "shield_slam")
	elif c.m == "spin":
		if c.phase == 0: s.events.append("lance_spin")
	elif c.m == "throw":
		if c.phase == 0: s.events.append("weapon_turn")
	elif c.m != "shoot":
		s.events.append("quick_cut" if c.phase or s.hero.id in ["okita", "scathach", "medusa"] else "swing")
	c.back = c.phase > 0
	var total = power(s, move) * c.bonus * move.weights[c.phase]
	var last_hit = c.phase == move.hits.size() - 1
	c.push = move.push * (1.0 if move.hits.size() == 1 else (0.78 if last_hit else 0.22 / (move.hits.size() - 1)))
	if move.shape == "projectile":
		fire(s, c, 0, total)
		return
	var u = Vector2.from_angle(c.angle)
	var shape = move.shape
	var half = deg_to_rad(width * 0.5)
	var origin = c.point if shape == "area" else s.p.pos
	if shape in ["area", "splash"]:
		origin = c.point if shape == "area" else c.target.pos
		r = move.width * s.area()
		shape = "circle"
	var near_share = 1.0 - move.get("wave", 0.0)
	paint(s, c, origin, c.angle, r, shape, width, near_share)
	if s.hero.id == "okita" and c.phase == 0: s.skill.follow(s, c)
	if s.hero.id == "jalter": s.skill.start_round()
	if s.hero.id == "mash": s.skill.swing(s, c)
	if s.hero.id == "nobu" and s.skill.left_pair: s.skill.crossfire(s, c, total)
	var occupied = {} if move.shape == "splash" else null
	for e in s.enemies + s.pots:
		if not s.vulnerable(e): continue
		var d = e.pos - origin
		if not inside(d, u, r, shape, width, half): continue
		if occupied != null and not e.pot: occupied[e.uid] = e
		var brand = s.hero.id == "jalter" and not e.pot and (s.trained(0) or s.linked(2))
		var burst = brand and s.skill.ready_to_burst(s, e)
		var amount = total * near_share
		if c.get("counter", false) and not e.pot: s.skill.riposte(s, c, e)
		if s.hero.id == "scathach" and not e.pot: s.skill.runes(s, c, e, last_hit)
		if s.hero.id == "medusa" and not e.pot: amount *= s.skill.chain(s, c, e)
		s.hit(c, e, amount)
		if burst:
			s.skill.burst(s, e)
			if s.linked(2): e.burn = {"next": s.t + 0.16, "left": 6}
			s.effect("darkfire", e.pos, 0.32, {"r": 51.0})
			if e.h > 0 and s.trained(0): s.damage(e, amount * 0.16, c.id)
		elif brand and e.h > 0: s.skill.mark(s, e)
	if s.hero.id == "jalter": s.skill.transfer(s)
	if move.has("wave"):
		c.push = 6.0
		rays(s, c, r + 165.0 * s.flight(), (21.0 + 1.6 * n) * s.area(), total * move.wave, "wave", s.volley())
	if move.shape == "splash" and s.volley() > 0: extras(s, c, reach(s, move), total, s.volley(), occupied)

func inside(d, u, r, shape, w, half):
	if d.length_squared() > r * r + EPS: return false
	if shape == "circle": return true
	var f = d.dot(u)
	if shape == "arc": return f + EPS >= d.length() * cos(half)
	return f >= - EPS and absf(d.cross(u)) <= w + EPS

func rays(s, c, r, width, total, kind, count):
	var origin = s.p.pos
	var a = c.angle
	if c.move.get("pair", false):
		if c.back:
			var line = c.turn - origin
			r = minf(r, line.length() + 25.0)
			a = line.angle()
			s.skill.return_segment(s, c.turn, origin)
		else: c.turn = origin + Vector2.from_angle(a) * minf(r, maxf(90.0, origin.distance_to(c.target.pos) + 32.0))
		r = minf(r, origin.distance_to(c.turn) + 12.0)
	var u = Vector2.from_angle(a)
	paint(s, c, origin, a, r, kind, width, 1.0)
	var occupied = {}
	for e in s.enemies + s.pots:
		if not s.vulnerable(e): continue
		var d = e.pos - origin
		if not inside(d, u, r, "line", width, 0.0): continue
		var amount = total
		if c.move.get("pair", false):
			var lateral = d.cross(u)
			var gap = width * 0.32 * sin(PI * clampf(d.dot(u) / r, 0.0, 1.0))
			var lane = 0.5 * float(absf(lateral - gap) <= width * 0.87) + 0.5 * float(absf(lateral + gap) <= width * 0.87)
			if lane <= 0.0: continue
			amount *= lane
			s.skill.blade_hit(s, c, e)
		if not e.pot: occupied[e.uid] = e
		s.hit(c, e, amount)
	if count: extras(s, c, r, total, count, occupied)

func extras(s, c, r, power_part, count, occupied):
	var focus = c.target
	for j in count:
		var other = null
		var closest = r * r
		for e in s.enemies:
			if not s.vulnerable(e) or occupied.has(e.uid): continue
			var d = e.pos.distance_squared_to(s.p.pos)
			if d <= closest:
				closest = d
				other = e
		var portion = 1.0
		if other == null:
			portion = 0.08
			if not focus or focus.h <= 0 or not occupied.has(focus.uid):
				focus = null
				for e in occupied.values():
					if e.h > 0:
						focus = e
						break
			other = focus
		if other == null: break
		occupied[other.uid] = other
		var off = other.pos - s.p.pos
		var side = Vector2.from_angle(off.angle() + PI * 0.5) * (8.0 + 4.0 * j) * (-1 if j % 2 else 1)
		paint(s, c, s.p.pos + side, off.angle(), maxf(36.0, off.length()), "extra", 8.0, portion)
		var push = c.push
		c.push = 4.0 * portion
		s.hit(c, other, power_part * portion)
		c.push = push

func fire(s, c, beat, total):
	var r = reach(s, c.move)
	var width = (c.move.width + 1.6 * s.potency[c.id]) * s.area()
	if s.hero.id != "nobu" or c.m != "shoot":
		rays(s, c, r, width, total, "pair" if c.move.get("pair", false) else "shot", s.volley())
		return
	s.events.append("matchlock")
	var split = c.moving and s.trained(1)
	if not beat:
		c.shot_targets = {}
		if split:
			s.skill.note("ranks")
			for j in [1, 2]: pending.append({"at": s.t + 0.115 * j, "c": c, "n": j, "power": total})
		elif not c.moving and s.trained(2):
			s.skill.note("focus")
			if c.target.get("k", 0) >= 3: total *= 1.15
	else:
		var target = s.skill.closest(s, s.p.pos, r, c.shot_targets)
		if target != null:
			c.target = target
			c.angle = (target.pos - s.p.pos).angle()
	if not c.target.pot: c.shot_targets[c.target.uid] = true
	s.skill.note("beat")
	var rounds = 3 if split else 1
	rays(s, c, r, width, total / rounds, "shot", s.volley())
	if split and beat == 2 and s.trained(3):
		var side = Vector2.from_angle(c.angle + PI * 0.5)
		for signum in [-1, 1]: s.skill.left_pair.append({"pos": s.p.pos + side * signum * 46.0, "at": s.t, "a": c.angle})
		s.skill.note("hold")

func paint(s, c, pos, a, r, shape, width, share):
	var life = 0.148 if shape == "shot" else 0.25
	s.effect("weapon", pos, life, {"a": a, "r": r, "w": width, "shape": shape, "share": share,
		"m": c.m, "back": c.back, "col": Color(s.hero.accent), "evolved": s.evolved(c.id)})
