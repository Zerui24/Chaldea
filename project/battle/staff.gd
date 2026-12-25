extends RefCounted
# One coordinate system for drawing and collision. Art is in 2x, left-facing
# pixels anchored at the feet. The camera follows the centre of the player.
const HERO_SCALE = 1.17
const SCALE = HERO_SCALE / 2.0
const FEET = Vector2(0, 94)
const FIRST = 44
const CONTACT = 57
const LAST = 60
const FRAMES = 116

static func v(q):
	return Vector2(q[0], q[1])

static func sample_frame(fraction):
	return clampi(floori(fraction * FRAMES + 0.00001), 0, FRAMES - 1)

static func grip_shift(grip, direction):
	# Pull the hands in towards the chest for an overhead or downward strike.
	return Vector2((-12.0 - grip.x) * absf(direction.y), direction.y * 21.0)

static func aim(angle, radius):
	# atan2 on a Vector2 rounds to float32. Near vertical, use one stable
	# facing for both an exact angle and a recomputed target direction.
	var facing = -1 if cos(angle) < -0.00001 else 1
	var dir = Vector2(-absf(cos(angle)), sin(angle))
	var p = Lib.staff.pose.strike[CONTACT]
	var g = v(p.grip)
	var neutral = v(p.tip) - g
	var target = dir * (radius / SCALE) - FEET - g - grip_shift(g, dir)
	return {"dir":dir, "turn":neutral.angle_to(target), "length":target.length() / neutral.length(),
		"face":facing}

static func pose(motion, n, view = {}):
	var p = Lib.staff.pose[motion][n]
	var g = v(p.grip)
	var offset = Vector2.ZERO
	var rot = 0.0
	var stretch = 1.0
	if view and motion == "strike":
		var blend = smoothstep(14.0, 42.0, float(n)) * (1.0 - smoothstep(74.0, 112.0, float(n)))
		offset = grip_shift(g, view.dir) * blend
		rot = view.turn * blend
		stretch = lerpf(1.0, view.length, blend)
	var pivot = g + offset
	var base = pivot + (v(p.base) - g).rotated(rot)
	var lead = pivot + (v(p.lead) - g).rotated(rot)
	return {"grip":pivot, "tail":pivot + (v(p.tail) - g).rotated(rot) * stretch,
		"tip":pivot + (v(p.tip) - g).rotated(rot) * stretch, "base":base, "lead":lead,
		"near_elbow":v(p.reach) + (base - v(p.base)) * 0.49,
		"far_elbow":v(p.far) + (lead - v(p.lead)) * 0.49, "art":p}

static func segment(n, view):
	var q = pose("strike", n, view)
	var k = Vector2(-view.face, 1) * SCALE
	return [(q.tail + FEET) * k, (q.grip + FEET) * k, (q.tip + FEET) * k]

static func inside_triangle(p, a, b, c):
	# Exclude zero-area triangles when the pole is held still.
	var ab = (b - a).cross(p - a)
	var bc = (c - b).cross(p - b)
	var ca = (a - c).cross(p - c)
	return (ab > 0.0 and bc > 0.0 and ca > 0.0) or (ab < 0.0 and bc < 0.0 and ca < 0.0)

static func near_segment(p, a, b, r2):
	var ab = b - a
	var t = clampf((p - a).dot(ab) / maxf(0.000001, ab.length_squared()), 0.0, 1.0)
	return p.distance_squared_to(a + t * ab) <= r2

static func swept(p, a, b, r):
	# Two swept half-shafts avoid the self-intersection of a quad whose
	# ends move in opposite directions. Rounded edges include the end caps.
	var r2 = r * r
	if near_segment(p, a[0], a[2], r2) or near_segment(p, b[0], b[2], r2): return true
	for end in [0, 2]:
		if near_segment(p, a[end], b[end], r2): return true
		if inside_triangle(p, a[1], a[end], b[end]) or inside_triangle(p, a[1], b[end], b[1]): return true
		if near_segment(p, a[1], b[end], 0.000001): return true
	return near_segment(p, a[1], b[1], r2)

static func core_radius(e):
	if e.pot: return 9.0
	if e.boss: return 22.0
	return clampf(e.get("feet", 47.0) * 0.26, 8.0, 18.0)

static func begin(s, c, radius):
	c.finisher = c.cursor == 2
	c.staff_view = aim(c.angle, radius)
	s.p.face = c.staff_view.face
	c.staff_seen = {}
	c.staff_previous = {}
	c.staff_frame = 0
	c.staff_origin = s.p.pos

static func advance(s, c, amount):
	var frame = sample_frame(c.time / c.duration)
	var prev = c.staff_frame
	var origin = c.staff_origin
	c.staff_frame = frame
	c.staff_origin = s.p.pos
	if prev > LAST: return
	if frame < FIRST:
		# Last wind-up positions for an enemy entering or leaving at release.
		for e in s.enemies: c.staff_previous[e.uid] = e.pos
		return
	if not c.hit:
		c.hit = true
		c.phase = 1
		c.push = c.move.push
		s.events.append("swing")
		s.skill.prepare(s, c)
	var start = maxi(prev, FIRST)
	var stop = mini(frame, LAST)
	var a = segment(start, c.staff_view)
	var targets = s.enemies + s.pots
	# Integrate every crossed authored frame, even at low FPS or high attack
	# speeds. Resolve relative movement of player and enemies over this tick.
	var step_count = maxi(1, frame - prev)
	var t0 = float(start - prev) / step_count
	for i in range(start + 1, maxi(stop, start + 1) + 1):
		var b = segment(mini(i, stop), c.staff_view)
		var t1 = 1.0 if frame == prev else float(mini(i, stop) - prev) / step_count
		for e in targets:
			if c.staff_seen.has(e.uid) or not s.vulnerable(e): continue
			var was = c.staff_previous.get(e.uid, e.pos) - origin
			var now = e.pos - s.p.pos
			var p = was.lerp(now, t0)
			var shift = p - was.lerp(now, t1)
			var end = [b[0] + shift, b[1] + shift, b[2] + shift]
			var r = core_radius(e) + c.move.width * SCALE * 0.5
			if not swept(p, a, end, r): continue
			c.staff_seen[e.uid] = true
			var power = amount if e.pot else amount * s.skill.modify(s, c, e)
			s.hit(c, e, power)
		a = b
		t0 = t1
	if prev < CONTACT and frame >= CONTACT:
		s.skill.impact_wave(s, c)
	for e in targets: c.staff_previous[e.uid] = e.pos
