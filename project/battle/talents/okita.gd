extends "res://battle/talents/base.gd"

const RADIUS = 132.0
const LINGER = 2.25
const CENTER = 16.0
var petals = []
var dash = false
var guide = {}

func reset():
	petals.clear()
	guide = {}
	dash = false

func flower(s, where, has_shade, wide = true):
	var f = {"pos": where, "at": s.t, "end": s.t + LINGER, "shade": has_shade, "passed": false}
	petals.append(f)
	if petals.size() > 3: petals.pop_front()
	var r = RADIUS if wide else 86.0
	s.effect("sakura", where, 0.62, {"r": r})
	for mob in s.enemies:
		if mob.h > 0 and mob.k < 3 and mob.pos.distance_squared_to(where) < r * r:
			mob.frozen_until = maxf(mob.frozen_until, s.t + 1.15)

func bloom(s, c, where, early):
	if c.get("flower", false): return
	c.flower = true
	s.charge_step = 0
	flower(s, where, s.trained(3))
	note("crit_bloom" if early else "bloom")

func follow(s, c):
	if not s.trained(3) or c.get("phase", 0) != 0 or c.target.h <= 0 or c.target.pot: return
	for f in petals:
		if not f.shade or f.end <= s.t: continue
		f.shade = false
		var dir = (c.target.pos - f.pos).normalized()
		if dir == Vector2.ZERO: dir = Vector2.from_angle(c.angle)
		cut(s, f.pos - dir * 18, c.target.pos + dir * 48, 31, 1.33 + 0.24 * s.potency[s.hero.weapon], s.hero.weapon, "shade")
		note("shade")
		break

func step(s, from, to):
	dash = false
	if not s.trained(2) or from == to:
		guide = {}
		return
	var dir = (to - from).normalized()
	if guide and (guide.f.end <= s.t or guide.f.passed or dir.dot(guide.dir) < 0.988):
		guide = {}
		return
	if not guide:
		var closest = INF
		for f in petals:
			if f.passed or f.end <= s.t: continue
			var delta = f.pos - from
			if delta.length() < CENTER or delta.dot(dir) < 0.943 * delta.length(): continue
			if absf(dir.cross(delta)) > CENTER or delta.length() >= closest: continue
			closest = delta.length()
			guide = {"f": f, "dir": dir}
	if not guide: return
	var dest = guide.f.pos
	var remain = dest - from
	if remain.dot(dir) <= 0 or absf(dir.cross(remain)) > CENTER:
		guide = {}
		return
	dash = true
	if (dest - to).dot(dir) <= 0:
		guide.f.passed = true
		if s.trained(4):
			cut(s, dest + dir * 12, dest - dir * 255, 40, 1.24, s.hero.weapon, "kaeshi")
			note("backcut")
		guide = {}
	else: note("pass_frames")

func advance(s, _dt):
	while petals and petals.front().end <= s.t: petals.pop_front()

const TRAVEL = 300.0
const DASH_TIME = 0.1

func destination(s, cast):
	var dir = Vector2.from_angle(cast.a)
	var length = TRAVEL
	if s.variant < 0:
		var local = cast.pos - s.origin
		for i in 2:
			if absf(dir[i]) < 1e-05: continue
			length = minf(length, (s.frontier.half[i] - signf(dir[i]) * local[i]) / absf(dir[i]))
	return s.frontier.clip(s, cast.pos + dir * maxf(0.0, length))

func thrust_pos(cast, t):
	return cast.pos.lerp(cast.landing, smoothstep(0.0, DASH_TIME, t))

func flank_center(s, c):
	var target = null
	for e in s.enemies:
		if not s.in_beam(e, c): continue
		if target == null or e.k > target.k or (e.k == target.k and e.pos.distance_to(c.pos) < target.pos.distance_to(c.pos)): target = e
	return target.pos if target != null else c.pos + Vector2.from_angle(c.a) * 176.0

func before_blast(s):
	s.events.append(["sakura_one", "sakura_two", "sakura_three"][s.np.phase])
	if not s.trained(5) or s.np.phase != 0: return
	var center = flank_center(s, s.np)
	s.np.flank = center
	var u = Vector2.from_angle(s.np.a)
	var side = Vector2(- u.y, u.x)
	reset()
	for signum in [-1, 1]: flower(s, center + side * 92 * signum, false, false)
	note("twin_bloom")

func total_power(s, e, c):
	var factor = 1.0 if s.in_beam(e, c) else 0.0
	if s.trained(5) and not e.pot:
		var center = c.flank if c.has("flank") else flank_center(s, c)
		var side = Vector2.from_angle(c.a).orthogonal()
		for signum in [-1, 1]:
			var start = center + side * (92.0 * signum)
			var u = (center - start).normalized()
			if touches(e.pos - start, u, 126.0, 32.0): factor += 2.0 * 0.19
	return s.beam_power(e) * factor

func finish_blast(s):
	if not s.np: return
	var hit = false
	s.angle = s.np.a
	if s.np.has("flank"):
		for j in 4: note("pincer")
	for e in s.enemies + s.pots:
		if e.h <= 0: continue
		var ratio = total_power(s, e, s.np)
		if ratio <= 0.0: continue
		if s.damage(e, ratio, "np") > 0.0: hit = true
	if hit:
		s.impact.stop = maxf(s.impact.stop, 0.047)
		s.events.append("sakura_finish")
