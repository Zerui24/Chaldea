extends RefCounted

var steps = 0
var motion = Vector2.ZERO

var adaptive = "--adaptive" in OS.get_cmdline_user_args()
var watching = {}
var boss_cue = -1
var chief_dir = Vector2.ZERO
var chief_from = Vector2.ZERO
var dirs = []

func _init():
	for i in 12: dirs.append(Vector2.from_angle(TAU * i / 12.0))
	dirs.append(Vector2.ZERO)

func decide(s):
	steps += 1
	if steps % 6 != 1 or s.np or s.shift: return motion
	var center = s.p.pos
	var near = []
	var bolts = []
	var danger = []
	var target = null
	var best = INF
	var ideal = clampf(s.main_hand.reach(s, s.main_hand.move_for(s)) * 0.7, 90.0, 165.0)
	if s.boss: ideal = 117.0
	if s.boss and s.boss.spell:
		for z in s.boss.spell.zones:
			if not z.fired and z.type != "bolt" and z.trigger - s.boss.spell.age < 0.7: danger.append(z)
	var runners = []
	var zones = []
	if adaptive and s.boss:
		var cast = s.boss.spell
		if cast and cast.skill.get("dash", false):
			danger.clear()
			if boss_cue != s.boss.turn:
				boss_cue = s.boss.turn
				chief_from = s.boss.e.pos
				chief_dir = chief_from.direction_to(center)
			if cast.age <= cast.skill.windup + 0.16: runners.append([chief_from, chief_dir, cast.skill.windup - cast.age, 71.0])
		var field = s.boss.crossfire
		if field:
			for z in field.zones:
				if z.spent or field.age < z.delay or field.age > z.end: continue
				var delay = z.trigger - field.age
				if delay > 0.94: continue
				if z.type == "bead":
					if center.distance_squared_to(z.pos) < 150000 and delay < 0.45:
						bolts.append({"pos": z.pos - z.dir * delay * 206.0, "v": z.dir * 206.0})
				else: zones.append([z, delay])
	if adaptive and watching.size() > 160: watching.clear()
	for e in s.enemies:
		if adaptive and e.dash:
			if not e.uid in watching or e.dash.age < 0.1:
				watching[e.uid] = [e.pos, e.pos.direction_to(center)]
			var seen = watching[e.uid]
			runners.append([seen[0], seen[1], e.dash.warning - e.dash.age, 54.0])
		elif adaptive: watching.erase(e.uid)
		var dist = e.pos.distance_to(center)
		var rank = dist - (275 if e.boss else (110 if e.k >= 3 else 0))
		if rank < best:
			best = rank
			target = e
		if dist < 224 and not e.boss:
			var v = (center - e.pos).normalized() * e.v if e.k != 1 else Vector2.ZERO
			near.append([e.pos, v, 65.0 if e.k >= 3 else 49.0])
	for shot in s.shots:
		if shot.pos.distance_squared_to(center) < 54000: bolts.append(shot)
	var prize = null
	var rank = INF
	for food in s.food:
		var dist = food.pos.distance_to(center)
		if s.p.hp < s.p.max * 0.6 and dist - 275 < rank:
			rank = dist - 275
			prize = food.pos
	for chest in s.chests:
		if chest.pull: continue
		var dist = chest.pos.distance_to(center) - 135
		if dist < rank:
			rank = dist
			prize = chest.pos
	if not s.boss:
		for drop in s.loot:
			var d = drop.pos.distance_to(center)
			if d > 172 and d < rank:
				rank = d
				prize = drop.pos
	var before = motion
	var lowest = INF
	for dir in dirs:
		var velocity = dir * s.p.speed
		var pos = center + velocity * 0.38
		var cost = 3.0 * (1.0 - dir.dot(before))
		if adaptive:
			var edge = s.frontier.half - abs(pos - s.origin)
			cost += maxf(0.0, 80.0 - minf(edge.x, edge.y)) * 1.32
			pos = s.frontier.clip(s, pos)
			for mark in runners:
				var axis = mark[1]
				var gap = absf((pos - mark[0]).cross(axis))
				cost += maxf(0.0, mark[3] - gap) * 19.0
				if gap < mark[3] + 16.0: cost += absf(dir.dot(axis)) * 63.0
			for pair in zones:
				var z = pair[0]
				var dt = pair[1]
				var sample = center.lerp(pos, clampf(dt / 0.38, 0.14, 1.0))
				if s.Boss.Crossfire.inside(z, sample): cost += 810.0 - dt * 380.0
				if s.Boss.Crossfire.inside(z, pos): cost += 432.0
			var f = s.frontier.active
			if f:
				match s.sector:
					0:
						for pit in f.spots: cost += maxf(0.0, 75.0 - pos.distance_to(pit)) * 9.0
					1:
						var r = absf(f.dir.cross(pos - f.pos))
						cost += maxf(0.0, 90.0 - r) * 13.0
					2: cost += absf(pos.y - f.gap) * 1.4
					5: cost += minf(255.0, pos.distance_to(f.pos)) * 0.39
					6: cost += maxf(0.0, pos.distance_to(f.pos) - 62.0) * 2.2
					8:
						if f.has("pillar") and f.pillar.h > 0: cost += maxf(0.0, 76.0 - absf(f.dir.cross(pos - f.pos))) * 10.0
		if target:
			var dist = pos.distance_to(target.pos)
			cost += absf(dist - ideal) * (0.72 if s.boss else 0.28)
		if prize != null: cost += (pos.distance_to(prize) - center.distance_to(prize)) * (0.68 if rank < 280 else 0.21)
		for z in danger:
			var remain = z.trigger - s.boss.spell.age
			if s.Boss.contains(z, center + velocity * clampf(remain, 0.05, 0.46)): cost += 825
		for b in bolts:
			var v = b.v - velocity
			var offset = b.pos - center
			var left = clampf(- offset.dot(v) / maxf(1, v.length_squared()), 0.05, 0.46)
			var d = (offset + v * left).length()
			cost += maxf(0, 35 - d) * 26
		for mob in near:
			var v = mob[1] - velocity
			var offset = mob[0] - center
			var left = clampf(- offset.dot(v) / maxf(1, v.length_squared()), 0.06, 0.4)
			var d = (offset + v * left).length()
			cost += maxf(0, mob[2] - d) * 12 + maxf(0, mob[2] + 25 - pos.distance_to(mob[0])) * 0.45
		if cost < lowest:
			lowest = cost
			motion = dir
	return motion
