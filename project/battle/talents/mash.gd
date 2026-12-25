extends "res://battle/talents/base.gd"

var guard_at = -10.0
var next_guard = 0.0
var stopped = 0.0
var ready = true
var facing = -1
var counter = false
var walls = []
var shocks = []
var wall_push = false
var refund = 0.0

func reset():
	guard_at = -10.0
	next_guard = 0.0
	stopped = 0.0
	ready = true
	counter = false
	walls.clear()
	shocks.clear()
	wall_push = false
	refund = 0.0

func guarding(s): return s.t - guard_at < 0.8

func cancel_guard(): guard_at = -10.0

func advance(s, dt):
	for i in range(walls.size() - 1, -1, -1):
		if s.t >= walls[i].until: walls.remove_at(i)
	for i in range(shocks.size() - 1, -1, -1):
		var f = shocks[i]
		if s.t + 1e-06 < f.at: continue
		disk(s, f.pos, 56.0, f.power, s.hero.weapon)
		s.effect("shield_hit", f.pos, 0.33, {"r": 56.0})
		shocks.remove_at(i)
		note("shock")
	if s.p.moving:
		stopped = 0.0
		ready = true
		cancel_guard()
		return
	stopped += dt
	if ready and stopped >= 0.25 - 1e-06 and not s.attack:
		ready = false
		if s.t < next_guard or counter: return
		guard_at = s.t
		next_guard = s.t + 6.0
		facing = s.p.face
		note("guard")

func wall(s, axis, full):
	var pos = s.p.pos + axis * (69.0 if full else 42.0)
	walls.append({"pos": pos, "u": axis, "until": s.t + (3.0 if full else 2.0), "full": full, "spent": false,
		"half": 127.0 if full else 48.0, "start": s.t})
	s.effect("shield_hit", pos, 0.4, {"r": 110.0 if full else 48.0})
	note("castle" if full else "wall")

func intercept(s, from, to):
	for i in range(walls.size() - 1, -1, -1):
		var f = walls[i]
		var before = (from - f.pos).dot(f.u)
		var after = (to - f.pos).dot(f.u)
		if before < 0 or after > 0 or before <= after or s.t >= f.until: continue
		var impact = from.lerp(to, before / (before - after))
		if absf((impact - f.pos).cross(f.u)) > f.half: continue
		if s.trained(4) and not f.spent:
			if s.np: refund += 6.0
			else: s.grant_np(6)
			note("wall_np")
		f.spent = true
		if not f.full: walls.remove_at(i)
		s.effect("shield_hit", impact, 0.31, {"r": 37.0})
		note("wall_block")
		return true
	if not guarding(s): return false
	var u = Vector2(facing, 0)
	var d = from - s.p.pos
	if d.dot(u) < d.length() * 0.5 or u.dot(to - from) >= 0: return false
	var contact = Geometry2D.get_closest_point_to_segment(s.p.pos, from, to) if from != to else to
	if contact.distance_to(s.p.pos) > 50.0: return false
	cancel_guard()
	counter = s.trained(0)
	if s.trained(2): wall(s, u, false)
	s.effect("shield_hit", contact, 0.4, {"r": 60.0})
	s.events.append("shield_slam")
	s.shield_response("twins")
	note("block")
	return true

func riposte(s, c, e):
	if e.k < 3 and s.trained(1) and e.dash:
		e.dash = {}
		e.rest = s.t + 0.48
		e.cool = 1.7
		note("interrupt")
	if e.k >= 3 and s.trained(3) and not c.has("shock"):
		c.shock = true
		shocks.append({"at": s.t + 0.35, "pos": e.pos, "power": s.main_hand.power(s, c.move) * 0.6})

func swing(s, c):
	if not wall_push or not c.get("counter", false): return
	wall_push = false
	for f in walls:
		if not f.full: continue
		var power = s.main_hand.power(s, Lib.motions.mash[0]) * 0.6
		for e in s.enemies:
			if e.h <= 0: continue
			var d = e.pos - f.pos
			if absf(d.cross(f.u)) > f.half or d.dot(f.u) < -24.0 or d.dot(f.u) > 126.0: continue
			s.damage(e, power, s.hero.weapon)
			s.impulse(e, s.hero.weapon, false, 33.0)
		s.effect("shield_hit", f.pos + f.u * 63, 0.35, {"r": 112.0})
		note("wall_push")
		break

func after_blast(s):
	wall(s, Vector2.from_angle(s.np.a), true)
	if s.trained(5):
		wall_push = true
		counter = true

func finish_blast(s):
	if refund:
		s.grant_np(refund)
		refund = 0.0
