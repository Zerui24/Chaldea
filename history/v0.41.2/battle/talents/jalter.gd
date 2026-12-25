extends "res://battle/talents/base.gd"

var ward = false
var restore_at = 0.0
var pyres = []
var charged = {}
var detonated = {}
var round_id = 0

func reset():
	pyres.clear()
	charged.clear()
	detonated.clear()
	ward = false
	restore_at = 0.0

func start_round():
	round_id += 1
	charged.clear()
	detonated.clear()

func mark(s, e):
	e.dragon = s.t + 4 * s.duration()
	e.mark_turn = round_id

func ready_to_burst(s, e):
	return e.get("dragon", 0) > s.t and e.get("mark_turn", -1) < round_id

func ignite(s, e):
	if not s.trained(1) or e.h <= 0 or e.get("dragon", 0) > s.t: return
	mark(s, e)
	note("brand")

func flame(s, pos, r = 122.0, long_fire = false):
	s.effect("darkfire", pos, 0.66, {"r": r})
	var field = {"pos": pos, "r": r, "end": s.t + (3.0 if long_fire else 1.64), "seen": {}}
	if pyres.size() >= 4: pyres.pop_front()
	pyres.append(field)
	for e in s.enemies:
		if e.h > 0 and e.pos.distance_squared_to(pos) < r * r: expose(s, field, e)
	note("field")

func expose(s, f, e):
	if not f.seen.has(e.uid):
		f.seen[e.uid] = true
		ignite(s, e)
	if e.get("flame_to", 0) < s.t or not e.has("next_black"): e.next_black = s.t + 0.15
	e.flame_to = maxf(e.get("flame_to", 0), f.end)
	if not e.burn: e.burn = {"brand": true, "left": 0, "next": INF}

func advance(s, _dt):
	for i in range(pyres.size() - 1, -1, -1):
		if s.t >= pyres[i].end: pyres.remove_at(i)
	for e in s.enemies:
		if e.h <= 0: continue
		for f in pyres:
			if e.pos.distance_squared_to(f.pos) < f.r * f.r: expose(s, f, e)
		if e.get("flame_to", 0.0) <= s.t:
			if e.burn.get("brand", false): e.burn = {}
		elif s.t + 1e-06 >= e.next_black:
			e.next_black += 0.5
			s.damage(e, 0.73 if e.k >= 3 and s.trained(1) else 0.38, s.hero.weapon)

func burst(s, e):
	e.dragon = 0.0
	detonated[e.uid] = true
	if s.trained(2) and not ward and s.t >= restore_at:
		ward = true
		note("shield")
		s.effect("revenge", s.p.pos, 0.38, {"r": 44})
	if s.trained(3):
		charged[e.uid] = e.pos
	note("detonate")

func transfer(s):
	if not charged: return
	for uid in charged:
		var point = charged[uid]
		var target = priority(s, point, 188, detonated, true)
		if target == null: continue
		mark(s, target)
		s.effect("transfer", point, 0.29, {"end": target.pos})
		note("transfer")
	charged.clear()

func intercept(s, b):
	if not ward or b.get("bolt", false): return false
	ward = false
	restore_at = s.t + 2.5
	s.effect("revenge", b.pos, 0.43, {"r": 71})
	note("intercept")
	if s.trained(4):
		var shooter = b.get("shooter", null)
		var to = shooter.pos if shooter != null else b.get("origin", b.pos)
		s.effect("transfer", s.p.pos, 0.32, {"end": to})
		flame(s, to, 98)
		note("counter")
	return true

func before_blast(s):
	if not s.trained(5): return
	start_round()
	for e in s.enemies:
		if not s.in_beam(e, s.np): continue
		if s.np.phase == 0:
			mark(s, e)
			note("stake")
		elif ready_to_burst(s, e):
			burst(s, e)
			s.damage(e, s.beam_power(e) * 0.76, "np")
			note("pyre_burst")

func after_blast(s):
	if not s.trained(5) or s.np.phase != 1: return
	transfer(s)
	flame(s, s.np.pos + Vector2.from_angle(s.np.a) * s.np.offset, s.np.w, true)
