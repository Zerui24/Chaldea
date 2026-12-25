extends "res://battle/talents/base.gd"
var echo = false

func reset(): echo = false

func runes(s, c, e, last_hit):
	if not s.trained(0): return
	var active = e.get("rune_until", 0.0) > s.t
	var power = s.main_hand.power(s, c.move)
	if c.m == "strike":
		if active and e.k >= 3 and s.trained(2) and not c.has("god"):
			c.god = true
			s.damage(e, power * 0.16, c.id)
			note("divine")
		e.rune_until = s.t + 4.0
		if echo:
			echo = false
			cut(s, s.p.pos, s.p.pos + Vector2.from_angle(c.angle) * 330, 26.0, power * 0.35, c.id)
			note("spear_echo")
		return
	if not last_hit or not active: return
	e.rune_until = 0.0
	s.damage(e, power * 0.35 * c.move.weights[-1], c.id)
	s.effect("sigil_break", e.pos, 0.32, {"r": 59.0, "col": Color(s.hero.accent)})
	note("rune")
	if s.trained(1):
		for mob in s.enemies:
			if mob.k < 3 and mob.pos.distance_squared_to(e.pos) <= 76.0 * 76.0: mob.frozen_until = maxf(mob.frozen_until, s.t + 0.65)
	if s.trained(3): echo = true
	if s.trained(4) and not c.has("rune_np"):
		c.rune_np = true
		s.grant_np(6)
		note("rune_np")

func before_blast(s):
	for e in s.enemies:
		if not s.in_beam(e, s.np): continue
		if not s.np.phase and e.k < 3: e.frozen_until = maxf(e.frozen_until, s.t + 0.9)
		if s.trained(5): e.rune_until = s.t + 4.0

func finish_blast(s):
	if s.trained(5):
		s.main_hand.cursor = 2
		note("gates")
