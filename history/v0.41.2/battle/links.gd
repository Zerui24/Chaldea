extends RefCounted

func contact(s, cycle, e):
	if e.k >= 3 and s.linked(0) and not cycle.get("blood", false):
		var sword = cycle.main and "oath" in s.hero.covers and cycle.get("m", "slash") in ["slash", "cut"]
		if cycle.id == "oath" or sword:
			s.grant_np(2)
			cycle.blood = true
	if s.index >= 5 or not cycle.main or cycle.get("talent", false) or not s.trained(0): return
	cycle.talent = true
	if s.wind_left: s.wind_left -= 1
	else:
		s.charge_step += 1
		if s.charge_step < 3: return
		s.charge_step = 0
	match s.index:
		0:
			s.skill.note("wind")
			if s.trained(2): s.grant_np(8)
			var lanes = [-1.0, 0.0, 1.0] if s.trained(1) else [0.0]
			for j in s.volley(): lanes.append([- 0.48, 0.48, 1.48][j])
			for k in lanes:
				var a = cycle.angle + k * 0.49
				var u = Vector2.from_angle(a)
				var point = s.p.pos
				var reach = 337 * s.area()
				s.effect("wind_cut", point, 0.34, {"a": a, "r": reach})
				for mob in s.enemies:
					var delta = mob.pos - point
					if mob.h > 0 and delta.dot(u) >= 0 and delta.dot(u) <= reach and absf(u.cross(delta)) <= 38:
						s.damage(mob, 0.95 if k == 0 else 0.66, s.hero.weapon)
				if s.trained(3): clear_bolts(s, point, u, reach, 62)
		1: s.skill.bloom(s, cycle, e.pos, false)
		2:
			s.skill.note("projection")
			cross(s, e.pos, s.hero.weapon)
			s.skill.plant(s, e.pos)
		3: s.skill.flame(s, e.pos)
		4:
			s.skill.note("clear")
			s.skill.fence_at(s, cycle)
			s.effect("salute", cycle.get("pos", s.p.pos), 0.42, {"a": cycle.angle, "r": 410})
			clear_bolts(s, cycle.get("pos", s.p.pos), Vector2.from_angle(cycle.angle), 410, 185, true)

func clear_bolts(s, pos, u, reach, width, ordinary = false):
	for j in range(s.shots.size() - 1, -1, -1):
		if ordinary and s.shots[j].get("bolt", false): continue
		var off = s.shots[j].pos - pos
		if off.dot(u) >= 0 and off.dot(u) <= reach and absf(u.cross(off)) < width: s.shots.remove_at(j)

func cross(s, pos, source):
	s.effect("cross", pos, 0.31, {"r": 94, "a": 0.0})
	for mob in s.enemies:
		if mob.h > 0 and mob.pos.distance_squared_to(pos) < 94 * 94: s.damage(mob, 1.6, source)

func after_np(s):
	s.skill.finish_blast(s)
	if s.linked(3): s.grant_np(20)
	if s.index == 0:
		if s.trained(4): s.sanctuary = true
		if s.trained(5): s.wind_left = 3

func make_rift(s, target):
	var dir = (target.pos - s.p.pos).angle()
	var n = s.potency["break"]
	var r = (94 + 5 * n) * s.area()
	var life = 2 * s.duration()
	var pos = target.pos
	s.rifts.append({"pos": pos, "life": life, "at": s.t, "next": s.t, "a": dir, "r": r})
	s.effect("tear", pos, life, {"r": r, "a": dir, "id": "break"})

func advance(s):
	if not s.potency["break"]: return
	var n = s.potency["break"]
	if s.next["break"] <= s.t:
		var target = s.field.near(s, s.p.pos, 545)
		if s.boss and s.boss.e.h > 0 and s.boss.e.pos.distance_to(s.p.pos) < 585: target = s.boss.e
		if target:
			make_rift(s, target)
			s.next["break"] = s.t + s.interval("break")
	for idx in range(s.rifts.size() - 1, -1, -1):
		var f = s.rifts[idx]
		if s.t + 1e-06 >= f.at + f.life:
			s.rifts.remove_at(idx)
			if s.evolved("break"):
				s.effect("collapse", f.pos, 0.67, {"r": f.r * 1.58, "a": f.a})
				for e in s.enemies:
					if e.h > 0 and e.pos.distance_to(f.pos) < f.r * 1.58: s.damage(e, 3.15, "break")
			if s.linked(5):
				if s.field.marks.size() >= 3 + floori(s.potency.gate * 0.5): s.field.marks.pop_front()
				s.field.marks.append({"pos": f.pos, "at": s.t, "skin": 4})
			continue
		if f.next > s.t + 1e-06: continue
		f.next += 0.4
		for e in s.enemies:
			if e.h <= 0 or e.pos.distance_squared_to(f.pos) > f.r * f.r: continue
			s.damage(e, 0.4 + 0.05 * n, "break")
			e.broken_until = s.t + 4 * s.duration()
