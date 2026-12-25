extends RefCounted

var paired = {}
var banner = {}

func reset():
	paired = {}
	banner = {}

static func ranks(a, focus = 272.0, width = 0.0):
	var u = Vector2.from_angle(a)
	var flip = -1 if u.x < 0 else 1
	var v = Vector2(- u.y, u.x) * flip
	var blend = smoothstep(0.4, 1.0, absf(u.y))
	var lines = []
	for i in 6:
		var b = (i - 2.5) * (width / 3.0 if width else 3.4)
		var h = b if width else lerpf(-66 + i * 18, [-86, -63, -40, 40, 63, 86][i], blend)
		var setback = [12, 29, 41, 48, 49, 40][i]
		var offset = 24 + 0.64 * setback if width else lerpf(setback, [-20, 0, 17, 17, 0, -20][i], blend) + 0.56 * maxf(0, 94 - focus)
		var slope = (b - h) / (offset + maxf(3, focus))
		lines.append({"pos": - u * offset + v * h, "axis": (u + v * slope).normalized(), "flip": flip})
	return lines

func track(s, c, reach):
	if c.target.h <= 0 or c.target.pos.distance_to(s.p.pos) > reach:
		var new_target = s.nearest(reach)
		if new_target != null: c.target = new_target
	return c.target.pos - s.p.pos

func slash(s, c, reach):
	var n = s.potency.oath
	var half = deg_to_rad(82 + 4 * n) * 0.5
	var u = Vector2.from_angle(c.angle)
	var f = s.effect("slash", s.p.pos, 0.23, {"a": c.angle, "r": reach, "half": half, "contacts": []})
	for e in s.enemies + s.pots:
		var delta = e.pos - f.pos
		var dist = delta.length()
		if e.h <= 0 or dist > reach + 1e-07 or delta.dot(u) + 1e-07 < dist * cos(half): continue
		f.contacts.append(e.pos)
		s.hit(c, e, 1.27 + 0.13 * n, 15)
	s.field.echo(s, "oath", f.pos, c.angle)
	c.hit = true

func oath(s, _d):
	if s.t + 1e-07 < s.next.oath: return
	var reach = (150 + 6 * s.potency.oath) * s.area()
	var target = s.nearest(reach)
	if target == null: return
	var cycle = s.begin(target, "oath", 0.0)
	slash(s, cycle, reach)
	s.next.oath = s.t + cycle.delay

func pierce(s, c, n, reach):
	var delta = track(s, c, reach)
	if c.target.h > 0: c.angle = delta.angle()
	var u = Vector2.from_angle(c.angle)
	var half = deg_to_rad(89 + 6 * n) * 0.5
	var wave = s.effect("banner", s.p.pos, 0.32, {"a": c.angle, "half": half, "r": reach, "bursts": [], "main": c.main})
	for e in s.enemies + s.pots:
		if e.h <= 0: continue
		var off = e.pos - s.p.pos
		if off.length() > reach or off.dot(u) + 1e-07 < off.length() * cos(half): continue
		var release = e.get("dragon", 0) > s.t
		s.hit(c, e, 1.15 + 0.135 * n)
		if e.pot: continue
		if release:
			e.dragon = 0
			if s.linked(2): e.burn = {"next": s.t + 0.16, "left": 6}
			if wave.bursts.size() < 3: s.field.echo(s, "banner", e.pos)
			if wave.bursts.size() < 18: wave.bursts.append(e.pos)
			if e.h > 0: s.damage(e, 0.88 + 0.18 * n, "banner")
		elif e.h > 0:
			e.dragon = s.t + 4 * s.duration()
	c.hit = true

func flag(s, d):
	var n = s.potency.banner
	var reach = (144 + 12 * n) * s.area()
	if not banner:
		if s.t + 1e-07 < s.next.banner: return
		var target = s.nearest(reach)
		if target == null: return
		banner = s.begin(target, "banner", 0.46)
		s.next.banner = s.t + banner.delay
	banner.time += d
	if not banner.hit and banner.time + 1e-07 >= banner.duration * 0.38: pierce(s, banner, n, reach)
	if banner.time + 1e-07 >= banner.duration: banner = {}

func cross(s, c, pos):
	s.field.echo(s, "twins", pos)
	var r = (54 + 4 * c.n) * c.zoom
	s.effect("cross", pos, 0.3, {"a": c.angle, "r": r})
	for e in s.enemies + s.pots:
		if e.h > 0 and e.pos.distance_to(pos) <= r: s.hit(c, e, 0.76 + 0.095 * c.n)

func twins(s, d):
	var n = s.potency.twins
	if s.t + 1e-07 >= s.next.twins and not paired:
		var target = s.nearest(224 + 17 * n)
		if target:
			paired = s.begin(target, "twins", 0.83)
			paired.n = n
			s.next.twins = s.t + paired.delay
	var c = paired
	if not c: return
	c.time += d
	if c.time < 0.14: return
	if not c.hit:
		var off = c.target.pos - s.p.pos
		var dist = clampf(off.length(), 48, 224 + 17 * c.n)
		c.angle = off.angle()
		c.hit = true
		c.pos = s.p.pos
		c.end = c.pos + Vector2.from_angle(c.angle) * dist
		c.spread = minf(88, dist * 0.34)
		c.zoom = s.area()
		c.blades = []
		c.returning = false
		var tracks = [-1.0, 1.0]
		for extra in s.volley(): tracks.append([0.0, - 0.53, 0.53][extra])
		for signum in tracks: c.blades.append({"pos": c.pos, "sign": signum, "hits": {}, "trail": []})
	var t = minf(2, (c.time - 0.14) / 0.345)
	var back = t >= 1
	c.back = back
	var q = t - 1 if back else t
	var k = sin(q * PI * 0.5)
	var point = c.end.lerp(s.p.pos, k) if back else c.pos.lerp(c.end, k)
	for blade in c.blades:
		if back and not c.returning: blade.hits.clear()
		var side = blade.sign * (-1 if back else 1) * sin(PI * q) * c.spread
		blade.trail.append(blade.pos)
		if blade.trail.size() > 7: blade.trail.pop_front()
		blade.pos = point + Vector2.from_angle(c.angle + PI / 2) * side
		var center: Vector2 = blade.pos
		var width: float = 30 * c.zoom
		for e in s.enemies + s.pots:
			if center.distance_to(e.pos) > width or e.h <= 0 or e.uid in blade.hits: continue
			blade.hits[e.uid] = true
			s.hit(c, e, 0.5 + 0.033 * c.n)
	if back and not c.returning:
		c.returning = true
		cross(s, c, c.end)
	if t >= 2:
		if c.n == 8: cross(s, c, s.p.pos)
		paired = {}

func advance(s, d):
	if s.potency.twins: twins(s, d)
	if s.potency.banner: flag(s, d)
	if s.potency.oath: oath(s, d)
