extends "res://battle/talents/base.gd"
var stakes = []
var planted = false
var cross_at = {}

func reset():
	stakes.clear()
	planted = false
	cross_at = {}

func cast_pair(c):
	planted = false
	c.outbound = {}
	cross_at = {}

func plant(s, point, via_np = false):
	if not via_np:
		if not s.trained(2) or planted: return
		planted = true
	if stakes.size() >= 3: stakes.pop_front()
	stakes.append({"pos": point, "at": s.t, "n": stakes.size()})
	if not via_np:
		s.effect("projected", point, 0.35, {"r": 56})
		disk(s, point, 56, 0.72, s.hero.weapon)
		note("plant")

func blade_hit(s, c, e):
	if e.pot or not s.trained(1) or cross_at: return
	if not c.back:
		c.outbound[e.uid] = true
		return
	if not c.outbound.has(e.uid): return
	var center = e.pos
	cross_at = {"pos": center}
	for mob in s.enemies:
		if mob.h <= 0 or mob.k >= 3 or mob.uid == e.uid: continue
		if mob.pos.distance_squared_to(center) < 140 * 140:
			mob.pos = mob.pos.move_toward(center, minf(74, mob.pos.distance_to(center) * 0.72))
	s.effect("attract", center, 0.36, {"r": 140, "a": c.angle})
	note("gather")
	if not s.trained(3): return
	var side = Vector2.from_angle(c.angle + PI / 2)
	for signum in [-1, 1]:
		cut(s, center + side * signum * 119, center - side * signum * 14, 34, 0.49, s.hero.weapon, "crane", signum)

func collect_pair(s):
	if cross_at and s.trained(3):
		var delta = cross_at.pos - s.p.pos
		cut(s, s.p.pos, cross_at.pos + delta.normalized() * 45, 40, 1.57, s.hero.weapon, "crane")
		note("third_slash")
	cross_at = {}

func return_segment(s, a, b):
	if not stakes or not s.trained(4): return
	for j in range(stakes.size() - 1, -1, -1):
		var pos = stakes[j].pos
		var edge = b - a
		var closest = a + edge * clampf((pos - a).dot(edge) / maxf(0.001, edge.length_squared()), 0.0, 1.0)
		if closest.distance_squared_to(pos) > 32 * 32: continue
		stakes.remove_at(j)
		s.effect("shatter_sword", pos, 0.44, {"r": 96})
		disk(s, pos, 96, 1.19, s.hero.weapon)
		note("broken")

func before_blast(s):
	if not s.trained(5): return
	var pos = s.np.pos + Vector2.from_angle(s.np.a) * s.np.offset
	var angle = s.np.a - PI / 2 + s.np.phase * TAU / 3
	plant(s, pos + Vector2.from_angle(angle) * s.np.w * 0.63, true)
	note("rain_sword")

func finish_blast(s):
	if not s.trained(5) or not s.np or not stakes: return
	var center = s.np.pos + Vector2.from_angle(s.np.a) * s.np.offset
	var target = priority(s, center, s.np.w)
	if target == null: return
	var point = target.pos
	for sword in stakes:
		s.effect("converge", sword.pos, 0.32, {"end": point, "a": (point - sword.pos).angle()})
	var n = stakes.size()
	stakes.clear()
	s.effect("shatter_sword", point, 0.64, {"r": 152, "final": true})
	disk(s, point, 152, s.blast_factor() * 0.202 * n, "np")
	note("converge")
