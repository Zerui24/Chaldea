extends RefCounted

const NAMES = ["封锁线", "追猎烙印", "交叉火网", "合围弹幕"]
const PLAN = [
	[0, 1, 2], [1, 3, 0], [2, 0, 1],
	[3, 1, 0], [0, 2, 3], [1, 2, 0],
	[2, 3, 0], [3, 0, 1], [0, 3, 2, 1]
]

static func lane(at, dir, width, delay, lead, span):
	return {"type": "lane", "pos": at - dir * 965.0, "a": dir.angle(), "length": 1930.0, "width": width,
		"delay": delay, "trigger": delay + lead, "end": delay + lead + span, "spent": false}

static func begin(s, f):
	var plan = PLAN[f.index]
	var kind = plan[f.pattern % plan.size()]
	var origin = s.p.pos
	var towards = f.e.pos.direction_to(origin)
	if towards.length_squared() < 0.5: towards = Vector2.RIGHT
	var side = -1.0 if f.pattern % 2 else 1.0
	var dir = towards.rotated(side * (0.31 + f.pattern * 0.38))
	var normal = dir.orthogonal()
	var lead = 1.24 - 0.062 * s.part - 0.068 * f.bar
	var zones = []
	var field = {"kind": kind, "age": 0.0, "name": NAMES[kind], "zones": zones, "next": 0.0,
		"power": 17 + s.part * 3 + f.bar * 2, "lead": lead, "limit": 1.0, "fired": false, "side": side}
	match kind:
		0:
			for j in [0, 1, -1, 2, -2]:
				zones.append(lane(origin + normal * j * 204.0, dir, 81.0 + 5.0 * f.bar, absf(j) * 0.14, lead, 1.05 + 0.09 * f.bar))
			field.limit = zones[-1].end
		1:
			field.count = 3 + mini(f.bar, 2)
			field.limit = (field.count - 1) * 0.56 + lead + 1.2
		2:
			zones.append(lane(origin, dir, 86.0, 0.0, lead, 0.82))
			for j in [-1, 1]:
				zones.append(lane(origin + normal * j * 218.0, dir, 74.0, 0.0, lead, 0.82))
			for j in [-1, 0, 1]:
				zones.append(lane(origin + dir * j * 219.0, normal, 76.0, 0.58, lead, 1.0))
			field.limit = zones[-1].end
		3:
			var inward = origin.direction_to(s.origin)
			if inward.length_squared() < 0.5: inward = - towards
			dir = - inward
			normal = dir.orthogonal()
			for row in (2 if f.bar > 0 else 1):
				var hole = side * (1 if row == 0 else -1)
				var delay = row * 0.94
				for j in range(-7, 8):
					if absf(j - hole) <= 1.0: continue
					var at = origin - dir * 294.0 + normal * j * 46.0
					if s.frontier.clip(s, at).distance_squared_to(at) > 0.01: continue
					zones.append({"type": "bead", "pos": at, "dir": dir, "delay": delay,
						"trigger": delay + lead * 0.87, "end": delay + lead * 0.87 + 0.2, "spent": false})
			field.limit = lead * 0.87 + (0.94 if f.bar > 0 else 0.0) + 0.26
	f.crossfire = field
	f.pattern += 1
	f.next_pattern = f.age + maxf(field.limit + 0.86, 5.95 - 0.41 * s.part - 0.46 * f.bar - 0.17 * s.step_index())

static func inside(z, point):
	if z.type == "disk": return point.distance_squared_to(z.pos) <= z.r * z.r
	if z.type != "lane": return false
	var v = Vector2.from_angle(z.a)
	var diff = point - z.pos
	return absf(v.cross(diff)) <= z.width * 0.5 and v.dot(diff) >= 0.0 and v.dot(diff) <= z.length

static func advance(s, f, d):
	if not f.crossfire:
		if f.age < f.next_pattern: return
		begin(s, f)
	var field = f.crossfire
	field.age += d
	if field.kind == 1 and field.zones.size() < field.count and field.age >= field.next:
		var mark = s.p.pos
		var time = field.age
		var at = time + field.lead * 0.84
		field.zones.append({"type": "disk", "pos": mark, "r": 69.0 + f.bar * 4.0, "inner": 0.0,
			"delay": time, "trigger": at, "end": at + 1.26, "spent": false})
		field.next = time + 0.56
	for z in field.zones:
		if z.spent or field.age < z.trigger or field.age > z.end: continue
		if z.type == "bead":
			z.spent = true
			s.shots.append({"pos": z.pos, "v": z.dir * (191.0 + 13.0 * f.bar + 8.0 * s.part), "a": z.dir.angle(),
				"life": 4.2, "bolt": true, "orb": true, "round": true, "power": field.power, "slow": false})
		elif s.p.inv <= 0.0 and inside(z, s.p.pos):
			z.spent = true
			s.hurt(field.power)
	if field.age >= field.limit: f.crossfire = {}
