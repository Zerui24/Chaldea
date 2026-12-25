extends "res://battle/talents/base.gd"
var linked = 0

func reset(): linked = 0

func chain(s, c, e):
	if not s.trained(0) or not c.back or not c.seen.has(e.uid): return 1.0
	if not c.has("link"):
		c.link = true
		linked += 1
		note("bind")
		if s.trained(1):
			s.effect("attract", e.pos, 0.33, {"r": 116, "a": c.angle})
			for mob in s.enemies:
				if mob.h > 0 and mob.k < 3 and mob != e and mob.pos.distance_to(e.pos) < 116:
					mob.pos = mob.pos.move_toward(e.pos, 42.0)
		if linked >= 3:
			linked = 0
			if s.trained(4):
				s.p.hp = minf(s.p.max, s.p.hp + s.p.max * 0.04 * s.healing())
				s.effect("shield_hit", s.p.pos, 0.31, {"r": 54.0})
				note("blood")
	if e.k >= 3: return 1.3 if s.trained(2) else 1.12
	e.frozen_until = maxf(e.frozen_until, s.t + (0.8 if s.trained(3) else 0.45))
	s.effect("sigil_break", e.pos, 0.32, {"r": 38.0, "col": Color(s.hero.accent)})
	return 1.0

func destination(s, cast):
	var u = Vector2.from_angle(cast.a)
	var distance = 380.0
	if s.variant < 0:
		var local = cast.pos - s.origin
		for i in 2:
			if absf(u[i]) > 1e-05: distance = minf(distance, (s.frontier.half[i] - signf(u[i]) * local[i]) / absf(u[i]))
	return s.frontier.clip(s, cast.pos + u * maxf(0.0, distance))

func mount(s):
	s.np.landing = destination(s, s.np)

func ride(s):
	var c = s.np
	s.p.pos = c.pos.lerp(c.landing, smoothstep(61.0, 95.0, c.age * 60.0))

func before_blast(s):
	if not s.trained(5): return
	for mob in s.enemies:
		if mob.k < 3 and s.in_beam(mob, s.np): mob.frozen_until = maxf(mob.frozen_until, s.t + 1.2)

func finish_blast(s):
	s.p.pos = s.np.landing
	s.heading = s.np.a
	s.p.inv = maxf(s.p.inv, 0.36)
	if s.trained(5):
		disk(s, s.p.pos, 122.0, s.blast_factor() * 0.16, "np")
		s.effect("sigil_break", s.p.pos, 0.43, {"r": 122.0, "col": Color(s.hero.accent)})
		note("pegasus")
