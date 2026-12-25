extends "res://battle/talents/base.gd"

var left_pair = []
var fence = {}
var flanks = []
var focus_at = -1.0
var wing_power = 0.0

func reset():
	left_pair.clear()
	fence = {}
	flanks.clear()
	focus_at = -1.0

func closest(s, origin, r, skip):
	var near = null
	var best = r * r
	for e in s.enemies:
		if e.h <= 0 or e.uid in skip: continue
		var d = e.pos.distance_squared_to(origin)
		if d <= best:
			best = d
			near = e
	return near

func fence_at(s, c):
	if not s.trained(4) or c.get("moving", s.p.moving): return
	var u = Vector2.from_angle(c.angle)
	fence = {"pos": c.get("pos", s.p.pos) + u * 98, "u": u, "at": s.t, "end": s.t + 2.4}
	note("fence")

func stop_at_fence(from, to):
	if not fence: return to
	var u = fence.u
	var before = (from - fence.pos).dot(u)
	if absf(before) > 32: return to
	var after = (to - fence.pos).dot(u)
	if absf((to - fence.pos).cross(u)) > 135: return to
	if before * after <= 0 or (absf(after) < 8.0 and absf(before) > absf(after)):
		note("blocks")
		return to + u * (8.0 * (-1 if before < 0 else 1) - after)
	return to

func fire_echo(s, muzzle, point, power, reach, source = "gun"):
	var dir = (point - muzzle).normalized()
	if dir == Vector2.ZERO: dir = Vector2.RIGHT
	cut(s, muzzle, muzzle + dir * reach, 17 * s.area(), power, source, "matchlock")

func advance(s, _dt):
	if fence and s.t >= fence.end: fence = {}
	if flanks and s.t >= focus_at:
		var target = priority(s, s.p.pos, 625)
		var pos = target.pos if target != null else s.p.pos + Vector2.from_angle(s.angle) * 280
		for gun in flanks:
			fire_echo(s, gun.pos, pos, wing_power * 0.154, 840, "np")
		flanks.clear()
		note("flank_focus")

func before_blast(s):
	s.events.append("matchlock")

func finish_blast(s):
	if not s.trained(5) or not s.np: return
	wing_power = s.blast_factor()
	var u = Vector2.from_angle(s.np.a)
	var v = Vector2(- u.y, u.x)
	flanks.clear()
	var skip = {}
	for side in [-1, 1]:
		for j in 3:
			var pos = s.p.pos + v * side * (85 + 36 * j) - u * (64 - 18 * j)
			var target = closest(s, s.p.pos, 620, skip)
			var point = pos + u.rotated(side * (0.2 + 0.13 * j)) * 630
			if target != null:
				skip[target.uid] = true
				point = target.pos
			fire_echo(s, pos, point, wing_power * 0.045, 820, "np")
			flanks.append({"pos": pos, "a": (point - pos).angle(), "at": s.t})
	focus_at = s.t + 0.32
	note("flank_spread")

func crossfire(s, c, power):
	if left_pair: s.events.append("matchlock")
	for muzzle in left_pair:
		fire_echo(s, muzzle.pos, c.target.pos, power * 0.16, 410.0, c.id)
	left_pair.clear()
	note("crossfire")
