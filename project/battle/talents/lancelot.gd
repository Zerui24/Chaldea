extends "res://battle/talents/base.gd"
var fury = 0

func reset(): fury = 0

func prepare(s, c):
	if not s.trained(0) or not c.finisher: return
	c.fury = fury
	fury = 0

# The distinct talent wave follows the forward impact, not the backswing.
func impact_wave(s, c):
	if c.get("fury", 0) == 2 and s.trained(3):
		var pt = s.p.pos + Vector2.from_angle(c.angle) * 104.0
		s.effect("sigil_break", pt, 0.39, {"r": 99.0, "col": Color(s.hero.accent)})
		disk(s, pt, 99.0, s.main_hand.power(s, c.move) * 0.3, c.id)
		note("shock")

func modify(s, c, e):
	if not s.trained(0): return 1.0
	if not c.finisher:
		if not c.has("stack"):
			c.stack = true
			fury = mini(2, fury + 1)
			note("fury")
			if s.trained(1): c.push += 9.0
		if s.trained(1) and e.k < 3: e.frozen_until = maxf(e.frozen_until, s.t + 0.25)
		return 1.0
	if c.fury == 2 and not c.has("release"):
		c.release = true
		if s.trained(2): s.grant_np(5)
		if s.trained(4):
			s.p.hp = minf(s.p.max, s.p.hp + s.p.max * 0.03 * s.healing())
			s.effect("shield_hit", s.p.pos, 0.31, {"r": 48.0})
		note("release")
	return 1.0 + 0.1 * c.fury

func finish_blast(s):
	if s.trained(5):
		fury = 2
		s.main_hand.cursor = 2
		note("lake")
