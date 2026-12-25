extends RefCounted

static func enlist(e):
	if e.k != 0 or e.get("rusher", false): return e
	e.rusher = true
	e.max = roundf(e.max * 2.65)
	e.h = e.max
	e.v *= 1.29
	e.cool = 0.24
	return e

static func turn(s, e, delta, distance, d):
	if e.rest > s.t:
		e.walking = false
		return true
	var dash = e.dash
	var elite = e.k == 3
	if dash:
		dash.age += d
		var progress = (dash.age - dash.warning) / dash.duration
		e.walking = progress >= 0.0
		if progress < 0.0: return true
		var dest = s.frontier.clip(s, dash.pos + clampf(progress, 0.0, 1.0) * dash.delta)
		var stop = false
		if s.index == 4 and not elite and s.skill.fence:
			var held = s.skill.stop_at_fence(e.pos, dest)
			stop = not held.is_equal_approx(dest)
			dest = held
		if s.index == 5 and not elite and s.skill.intercept(s, e.pos, dest):
			e.dash = {}
			e.rest = s.t + 0.67
			e.cool = 1.96
			return true
		var nearest = e.pos
		if not dest.is_equal_approx(e.pos):
			nearest = Geometry2D.get_closest_point_to_segment(s.p.pos, e.pos, dest)
		if not dash.hit and s.p.pos.distance_to(nearest) < (37.0 if elite else 28.0):
			dash.hit = true
			if elite or s.index != 1 or not s.skill.dash: s.hurt((25 if elite else 15) + s.part * 2)
		stop = stop or (progress > 0.02 and e.pos.is_equal_approx(dest))
		e.pos = dest
		e.walk = fposmod(e.walk + d * 31.0, 12.0 if e.art else 24.0)
		if stop or progress >= 1.0:
			e.dash = {}
			e.rest = s.t + (0.51 if elite else 0.67)
			e.cool = 1.43 if elite else 1.96
		return true
	e.cool -= d
	if distance <= (332.0 if elite else 305.0) and absf(delta.y) < 201.0 and e.cool <= 0 and s.t >= s.next_dash:
		var dir = delta / distance if delta.length_squared() > 0.001 else Vector2(e.face, 0.0)
		var length = clampf(distance + 116.0, 178.0, 430.0 if elite else 385.0)
		e.dash = {"pos": e.pos, "delta": dir * length, "age": 0.0, "hit": false,
			"warning": (0.59 if elite else 0.68) - 0.055 * s.part - 0.025 * s.step_index(),
			"duration": length / (1100.0 + 55.0 * s.part if elite else 995.0 + 60.0 * s.part)}
		s.next_dash = s.t + (0.27 if s.boss else 0.32) - 0.032 * s.part
		e.erase("recoil")
		e.walking = false
		if absf(delta.x) > 1.0: e.face = -1 if delta.x < 0 else 1
		return true
	return false
