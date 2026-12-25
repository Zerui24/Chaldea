extends RefCounted

const HALF = Vector2(1024, 608)
const TIDE_SHRINK = Vector2(390, 228)
const NAMES = ["冬木余烬", "飞龙吐息", "罗马方阵", "大洋潮汐", "伦敦魔雾", "前线炮台", "日轮裁决", "黑泥侵蚀", "魔神柱干涉"]
const TIPS = ["离开火星标记", "离开龙息路径", "穿过盾列缺口", "逆潮移动可抵消推力", "靠近灯火驱散迷雾", "守住阵地呼叫炮击", "进入蓝色庇护圈", "边界向内收缩", "击破魔神柱或离开射线"]
const WARN = [1.75, 2.0, 1.6, 1.75, 1.6, 2.0, 2.55, 2.8, 2.2]
const SPAN = [1.8, 1.44, 4.4, 2.4, 7.8, 5.8, 0.75, 2.4, 1.0]
const INTERVAL = [24.0, 24.0, 26.0, 20.0, 26.0, 25.0, 21.0, 24.0, 21.0]
var half = HALF
var active = {}
var due = 12.0
var turns = 0
var map_id = -1
var hint_end = 0.0

func reset(s):
	map_id = s.sector
	half = HALF
	turns = 0
	active = {}
	due = s.t + 12.0
	hint_end = s.t + 3.25

func clip(s, pos: Vector2, margin = 0.0):
	if s.variant >= 0: return pos
	var limit = half - Vector2.ONE * margin
	return pos.clamp(s.origin - limit, s.origin + limit)

func place(s, delta: Vector2):
	if s.variant >= 0: return s.p.pos + delta
	var rel = s.p.pos - s.origin
	var bound = half - Vector2(11, 11)
	if absf(rel.x + delta.x) > bound.x: delta.x = - delta.x
	if absf(rel.y + delta.y) > bound.y: delta.y = - delta.y
	return clip(s, s.p.pos + delta, 9.0)

func safe_displacement(s, delta):
	var pos = place(s, delta)
	if pos.distance_squared_to(s.p.pos) < 70 * 70:
		pos = place(s, Vector2(126, 47))
	return pos

func tide(s):
	if not active or s.sector != 3: return Vector2.ZERO
	var q = (s.t - active.hit) / SPAN[3]
	if q <= 0.0 or q >= 1.0: return Vector2.ZERO
	return active.dir * (106.0 * sin(PI * q))

func move_drops(s):
	for items in [s.loot, s.food, s.pots, s.spoils.ground, s.chests]:
		for obj in items: obj.pos = clip(s, obj.pos, 5.0)

func update_border(s):
	if s.variant >= 0: return
	if s.sector != map_id: reset(s)
	if map_id != 7 or s.boss: return
	var n = turns
	var phase = 0.0
	if active:
		n -= 1
		phase = smoothstep(active.hit, active.until, s.t)
	var f = minf(1.0, (n + phase) / 6.0)
	var next_half = HALF - TIDE_SHRINK * f
	if next_half != half:
		half = next_half
		move_drops(s)

func signal_event(s):
	var i = s.sector
	var dir = 1.0 if turns % 2 == 0 else -1.0
	var here = s.p.pos
	var at = s.t
	active = {"at": at, "hit": at + WARN[i], "until": at + WARN[i] + SPAN[i], "pos": here,
		"dir": Vector2(dir, 0), "once": false, "tick": 0.0, "spots": [], "progress": 0.0, "captured": false}
	var ev = active
	turns += 1
	due = at + INTERVAL[i]
	match i:
		0:
			ev.spots.append(here)
			for j in 3:
				ev.spots.append(place(s, Vector2.from_angle(turns * 1.613 + TAU * j / 3.0) * (139.0 + 19.0 * j)))
		1:
			ev.dir = Vector2.from_angle((- 0.39 if turns % 2 else 0.37) + (PI if turns % 3 == 0 else 0.0))
		2:
			var side = 1.0 if here.x - s.origin.x > 0.0 else -1.0
			ev.dir = Vector2(side, 0)
			ev.pos = clip(s, here - ev.dir * 448.0, 24.0)
			ev.gap = clampf(here.y + (79 if turns % 2 else -79), s.origin.y - half.y + 86.0, s.origin.y + half.y - 86.0)
			for j in range(-6, 7):
				var y = ev.gap + j * 63.0
				if abs(j) <= 1 or absf(y - s.origin.y) >= half.y - 23: continue
				ev.spots.append(Vector2(ev.pos.x, y))
		3:
			ev.dir = Vector2(dir, 0.36 if turns % 3 else - 0.36).normalized()
		4:
			ev.pos = safe_displacement(s, Vector2(157 * dir, -93))
		5:
			ev.pos = safe_displacement(s, Vector2(120 * dir, 72))
		6:
			ev.pos = safe_displacement(s, Vector2(132 * dir, -74 if turns % 3 else 74))
		7:
			ev.future = HALF - TIDE_SHRINK * minf(1.0, turns / 6.0)
		8:
			var source = null
			for e in s.enemies:
				if e.h > 0 and e.get("pillar", false):
					source = e
					break
			if not source: source = s.make_pillar(dir)
			ev.pillar = source
			ev.pos = source.pos - Vector2(0, 42)
			ev.dir = ev.pos.direction_to(here)
			if ev.dir.length_squared() < 0.01: ev.dir = Vector2.RIGHT
	if i != 7: s.events.append("field_warning")

func deploy(s):
	var ev = active
	for pt in ev.spots:
		if s.enemies.size() >= Lib.cfg.fieldCap: break
		var soldier = s.add(0, 0.0, 9 if absf(pt.y - ev.gap) < 185 else 11)
		soldier.pos = pt
		soldier.v = maxf(137.0, soldier.v)
		soldier.face = signi(int(ev.dir.x))
		soldier.march = {"dir": ev.dir, "end": ev.until}

func artillery(s, ev):
	ev.captured = true
	ev.until = s.t + 1.26
	ev.pos = s.p.pos
	s.events.append("field_strike")
	for j in 7:
		var pos = ev.pos if not j else clip(s, ev.pos + Vector2.from_angle(j * PI / 3.0) * 159.0)
		ev.spots.append(pos)
		s.effect("cannon", pos, 0.67, {"r": 98.0})
	for e in s.enemies:
		if e.boss or e.pot or e.h <= 0 or e.pos.distance_squared_to(ev.pos) > 259.0 * 259.0: continue
		e.h -= minf(e.max * (1.0 if e.k < 3 else 0.2), s.p.atk * 7.5)
		e.impact_kind = "forge"
		e.flare_until = s.impact.clock + 0.13
		s.impact.force(s, e, "forge", false, 42.0)

func tick(s, d):
	if s.variant >= 0 or s.boss: return
	if not active:
		if s.t >= due and s.story() + WARN[map_id] + SPAN[map_id] < s.sector_end():
			signal_event(s)
		return
	var ev = active
	if map_id == 8 and ev.pillar.h <= 0:
		s.effect("interrupt", ev.pos, 0.6, {"r": 82.0})
		active = {}
		return
	if s.t >= ev.until:
		active = {}
		return
	var since = s.t - ev.hit
	if since < 0.0: return
	var pos = s.p.pos
	var gap = pos.distance_to(ev.pos)
	var lateral = absf((pos - ev.pos).cross(ev.dir))
	if not ev.once:
		ev.once = true
		if map_id in [0, 1, 6, 8]: s.events.append("field_strike")
		match map_id:
			2: deploy(s)
			6:
				if gap > 88: s.hurt(22)
				else: s.grant_np(5)
			8:
				if lateral < 43.0 and (pos - ev.pos).dot(ev.dir) >= -12.0: s.hurt(18, true)
	match map_id:
		0:
			if s.t >= ev.tick:
				for pt in ev.spots:
					if pt.distance_squared_to(pos) < 58.0 * 58.0:
						s.hurt(10)
						ev.tick = s.t + 0.87
						break
		1:
			if lateral < 56.0 and s.t >= ev.tick:
				s.hurt(13)
				ev.tick = s.t + 0.81
		3:
			var flow = tide(s) * d
			for e in s.enemies:
				if e.k < 3 and e.h > 0: e.pos += flow * (1.45 if e.k < 2 else 0.85)
		5:
			if not ev.captured:
				ev.progress = clampf(ev.progress + (d if gap <= 97.0 else - d * 0.45), 0.0, 1.36)
				if ev.progress >= 1.36: artillery(s, ev)
