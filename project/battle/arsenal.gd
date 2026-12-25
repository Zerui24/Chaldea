extends RefCounted
var ink = []
var brush = {}
var flame = {}
var stabs = []
var bullets = []
var chains = []
var keys = []
const CHECK_TILES = [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]

var points:= PackedVector2Array()

func positions(targets: Array):
	points.resize(targets.size())
	for i in targets.size(): points[i] = targets[i].pos

func reset():
	ink = []
	brush = {}
	flame = {}
	stabs = []
	bullets = []
	chains = []
	keys = []

func stroke(s):
	if not s.potency.ink: return
	var a = ((s.t - s.brush_start) * TAU / 2.65) * s.flight() - 0.7
	brush = {"pos": s.p.pos + Vector2.from_angle(a) * 174, "a": a, "at": s.t}
	if not ink or s.t - ink.back().at >= 0.025 - 1e-08 or brush.pos.distance_to(ink.back().pos) >= 11:
		ink.append(brush.duplicate())
	var life = s.ink_life()
	while ink and s.t - ink.front().at >= life - 1e-08: ink.pop_front()
	if s.evolved("ink"):
		for q in ink: q.pos = q.pos.lerp(s.p.pos, 0.004)
	var r: float = (15 + 3 * s.potency.ink) * s.area()
	var r2:= r * r
	var bias:= Vector2.ONE * r
	var cells = {}
	var lo: Vector2 = ink[0].pos
	var hi:= lo
	for q in ink:
		var pt: Vector2 = q.pos
		var tile:= Vector2i((pt / (2 * r)).floor())
		lo = lo.min(pt)
		hi = hi.max(pt)
		if not cells.has(tile): cells[tile] = []
		cells[tile].append(pt)
	lo -= bias
	hi += bias
	for e in s.enemies + s.pots:
		if e.h <= 0: continue
		e.in_ink = false
		var point: Vector2 = e.pos
		if point.x < lo.x or point.y < lo.y or point.x > hi.x or point.y > hi.y: continue
		var low:= Vector2i(((point - bias) / (2 * r)).floor())
		for tile: Vector2i in CHECK_TILES:
			var bucket = cells.get(low + tile)
			if bucket == null: continue
			for pt: Vector2 in bucket:
				if point.distance_squared_to(pt) > r2: continue
				e.in_ink = true
				if e.get("ink_at", 0) <= s.t + 1e-07:
					s.damage(e, 0.235 + 0.021 * s.potency.ink, "ink")
					e.ink_at = s.t + s.interval("ink")
				break
			if e.in_ink: break

func spin(s):
	var n = s.potency.forge
	if s.t + 1e-08 >= s.next.forge:
		var a = s.forward()
		flame = {"at": s.t, "r": (94 + n * 14) * s.area(), "a": a, "angle": a, "hit": {}, "q": 0.0}
		s.next.forge = s.t + s.interval("forge")
		s.events.append("weapon_turn")
	if not flame: return
	var age = s.t - flame.at
	if age >= 1.02:
		flame = {}
		return
	if flame.q >= 1: return
	var old = flame.angle
	flame.q = minf(1, age / 0.78)
	flame.angle = flame.a + TAU * flame.q
	if flame.q >= 1 and s.evolved("forge"):
		s.field.zones.append({"kind": "forge", "pos": s.p.pos, "r": flame.r, "at": s.t, "next": s.t, "life": 1.6})
	var half = (flame.angle - old) * 0.5
	var mid = flame.angle - half
	for e in s.enemies + s.pots:
		if e.h <= 0 or e.uid in flame.hit: continue
		var delta = e.pos - s.p.pos
		var r = delta.length()
		if r > flame.r: continue
		if r > 24 and absf(angle_difference(mid, delta.angle())) > half + asin(minf(1, 22 * s.area() / r)): continue
		flame.hit[e.uid] = true
		s.damage(e, 0.66 + 0.055 * n, "forge")
		if e.h > 0: e.burn = {"left": roundi(6 * s.duration()), "next": s.t + 0.5}

func stab(s):
	var zoom = s.area()
	if s.t >= s.next.katana:
		var a = s.forward()
		var count = 3 + s.volley()
		for i in count:
			stabs.append({"a": a + (float(i) / (count - 1) - 0.5) * PI / 3 * (1 if cos(a) >= 0 else -1),
				"at": s.t + i * 0.1, "r": 190 + 21 * s.potency.katana, "w": 24 * zoom})
		if s.evolved("katana"): stabs.append({"a": a, "at": s.t + count * 0.1, "r": 395, "w": 46 * zoom})
		s.next.katana = s.t + s.interval("katana")
	while stabs and stabs[0].at <= s.t:
		var lance = stabs.pop_front()
		var axis = Vector2.from_angle(lance.a)
		s.effect("stab", s.p.pos, 0.21, {"a": lance.a, "r": lance.r, "w": lance.w, "main": false})
		for e in s.enemies + s.pots:
			var delta = e.pos - s.p.pos
			var q = axis.dot(delta)
			if q >= 0 and q <= lance.r and absf(axis.cross(delta)) <= lance.w: s.damage(e, 0.58 + 0.032 * s.potency.katana, "katana")

func bullets_tick(s):
	if s.t >= s.next.gun:
		s.events.append("gun_volley")
		for i in 4 + s.potency.gun + s.volley():
			var a = s.rng.randf() * TAU
			bullets.append({"a": a, "at": s.t + i * 0.075, "axis": Vector2.from_angle(a), "hit": {}, "r": 16 * s.area()})
		s.next.gun = s.t + s.interval("gun")
	var speed = s.flight()
	var limit = 1.2 if s.evolved("gun") else 1.02
	var targets = s.enemies + s.pots
	while bullets and (s.t - bullets.front().at) * speed >= limit: bullets.pop_front()
	if not bullets: return
	positions(targets)
	for b in bullets:
		if b.at > s.t: continue
		if not b.has("pos"): b.pos = s.p.pos - 64 * b.axis
		b.travel = (s.t - b.at) * 750 * speed
		var axis: Vector2 = b.axis
		var origin: Vector2 = b.pos
		var travel: float = b.travel
		var radius: float = b.r
		for i in points.size():
			var delta: Vector2 = points[i] - origin
			if absf(delta.dot(axis) - travel) > radius + 3 or absf(axis.cross(delta)) > radius: continue
			var e: Dictionary = targets[i]
			if e.h <= 0 or e.uid in b.hit: continue
			b.hit[e.uid] = true
			s.damage(e, 0.88, "gun")

func chains_tick(s):
	var targets = s.enemies + s.pots
	if s.t >= s.next.chain:
		var near = []
		for e in targets:
			if e.h > 0 and e.pos.distance_to(s.p.pos) < 495: near.append(e)
		for i in s.potency.chain + s.volley():
			var chosen = near.pop_at(s.rng.randi_range(0, near.size() - 1)) if near else null
			var a = (chosen.pos - s.p.pos).angle() if chosen else s.rng.randf() * TAU
			chains.append({"pos": s.p.pos, "a": a, "axis": Vector2.from_angle(a), "at": s.t, "hit": {}})
		s.next.chain = s.t + s.interval("chain")
	var speed = s.flight()
	var w: float = 17 * s.area()
	while chains and (s.t - chains.front().at) * speed >= 0.87: chains.pop_front()
	if not chains: return
	positions(targets)
	var extra = s.evolved("chain")
	for b in chains:
		var age = (s.t - b.at) * speed
		b.head = minf(520, age * 800)
		b.tail = maxf(0, (age - 0.65) * 2400)
		var axis: Vector2 = b.axis
		var origin: Vector2 = b.pos
		var low: float = b.tail - 12
		var high: float = b.head + 12
		for i in points.size():
			var delta: Vector2 = points[i] - origin
			if absf(delta.cross(axis)) > w: continue
			var q: float = delta.dot(axis)
			if q < low or q > high: continue
			var e: Dictionary = targets[i]
			if e.h <= 0 or e.uid in b.hit: continue
			b.hit[e.uid] = true
			s.damage(e, 0.65 + (0.27 if extra and e.k >= 3 else 0), "chain")
			if extra and e.k < 3: e.frozen_until = s.t + 0.43

func lily(s):
	var radius = s.lily_radius()
	var r2 = radius * radius
	var count = 0
	var exalt = s.evolved("lily")
	var pulse = exalt and s.t >= s.next.lily
	if pulse:
		s.next.lily = s.t + 3.0
		s.effect("garden", s.p.pos, 0.44, {"r": radius})
		for j in range(s.shots.size() - 1, -1, -1):
			var b = s.shots[j]
			if not b.get("bolt", false) and b.pos.distance_squared_to(s.p.pos) <= r2: s.shots.remove_at(j)
	for e in s.enemies + s.pots:
		if e.h <= 0 or e.pos.distance_squared_to(s.p.pos) > r2: continue
		if pulse and not e.pot: s.impulse(e, "lily", false, 30.0)
		if s.t + 1e-06 < e.get("petal_at", 0.0): continue
		e.petal_at = s.t + s.interval("lily")
		s.damage(e, 0.38 + 0.06 * s.gear.lily, "lily")
		if count < 3:
			s.effect("petal_hit", e.pos, 0.24, {"r": 34})
			count += 1

func black_keys(s):
	if s.t >= s.next["keys"]:
		s.keys_start = s.t
		s.next["keys"] = s.t + s.interval("keys")
	keys.clear()
	if s.t - s.keys_start >= s.key_life(): return
	var targets = []
	var zoom: float = s.area()
	var center: Vector2 = s.p.pos
	for e in s.enemies + s.pots:
		if e.h > 0 and center.distance_to(e.pos) <= 144 * zoom: targets.append(e)
	var count = s.potency["keys"] + 1 + s.volley()
	var angle = (s.t - s.keys_start) * 4.4 * s.flight()
	for i in count:
		var a = angle + TAU * i / count
		var pos: Vector2 = center + 98 * zoom * Vector2.from_angle(a)
		var u: Vector2 = Vector2.from_angle(a + 1.16)
		keys.append({"pos": pos, "a": a + 1.16})
		for e in targets:
			if e.h <= 0: continue
			var off: Vector2 = e.pos - pos
			if absf(off.x) > 45 * zoom or absf(off.y) > 45 * zoom: continue
			var q = clampf(off.dot(u), -12.6 * zoom, 15.6 * zoom)
			if (off - q * u).length() >= 28.8 * zoom: continue
			if not e.has("touched"): e.touched = {}
			if e.touched.get(i, -1) > s.t: continue
			e.touched[i] = s.t + 0.28
			s.damage(e, 0.25, "keys")

func advance(s):
	if s.potency.forge: spin(s)
	if s.potency.katana: stab(s)
	if s.potency.gun: bullets_tick(s)
	if s.potency.chain: chains_tick(s)
	if s.gear.lily: lily(s)
	if s.potency["keys"]: black_keys(s)
