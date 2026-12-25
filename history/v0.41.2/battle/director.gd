extends "res://battle/damage.gd"
const Charge = preload("res://battle/charge.gd")
var next_dash = 0.0
var stride_seed = 0
var phase = 0
var next_band = 22.0
var credit = 0.0
var opening = [0, 0, 0]
var gear_fx
var field
var primary

func add(k, r = 680.0, id = 0):
	var a = rng.randf() * TAU
	var health = Lib.troop_health(sector, k, threat())
	var pace = [78, 98, 115][step_index()] + 9 * part
	var v = [pace, 91, pace * 0.78, pace + 43, pace + 3, 112][k] * (1 + threat() * 0.23)
	var art = Lib.enemies[id]
	var human = (not id or art.has("bodyTop")) and k != 5
	var scale = 1.5
	var feet = 47
	var head = 57
	if human:
		if art: scale = 96.0 / (art.sole - art.bodyTop)
	else:
		scale = art.scale if art else Lib.cfg.troopSize[k]
		var h = round((110 - art.top) * scale) if art else 69 * scale
		feet = round(h * 0.46)
		head = h - feet + 8
	uid += 1
	var e = {"uid": uid, "id": id, "k": k, "art": art, "pos": frontier.place(self, Vector2.from_angle(a) * r), "v": v, "h": float(health), "max": float(health),
		"scale": scale, "feet": feet, "head": head, "cool": 0.68 if k == 3 else 2.0, "walk": float(stride_seed * 7 % 24), "walking": true,
		"face": -1 if cos(a) > 0 else 1, "boss": false, "guard": false, "pot": false, "despawn": false, "dash": {}, "rest": 0.0,
		"frozen_until": 0.0, "in_ink": false, "frost": {}, "burn": {}, "broken_until": 0.0, "pop_at": 0.0, "spark_time": -1.0}
	stride_seed += 1
	enemies.append(e)
	return e

func troop(r = 680, slot = -1):
	var stage = Lib.route[sector]
	var k = 0
	if slot >= 0:
		if slot == 2 or slot == 6: k = 2
		elif slot == 4 and stage.ranged: k = 1
	elif story() * 0.5 > 19 and stage.ranged and rng.randf() < 0.13: k = 1
	elif story() * 0.5 > 30 and rng.randf() < 0.21: k = 2
	var pool = [stage.light, stage.ranged, stage.heavy][k]
	var i = opening[k] if slot >= 0 else rng.randi_range(0, pool.size() - 1)
	if slot >= 0: opening[k] += 1
	var mob = add(k, r, int(pool[i % pool.size()]))
	if k == 0 and slot < 0 and seconds() > 6.0 and rng.randf() < 0.145 + 0.024 * step_index() + 0.022 * part:
		Charge.enlist(mob)
	return mob

func waves(d):
	var local = seconds()
	var stage = Lib.route[sector]
	if phase < stage.elite.size() and local + 1e-07 >= stage.elite[phase][0]:
		var plan = stage.elite[phase]
		add(int(plan[1]), 350, int(plan[2]))
		phase += 1
	credit += d * ([3.35, 5.1, 7.1][step_index()] + part * 0.5) * (0.85 + 0.42 * local / 150) * (0.58 + 0.42 * minf(1, local / 65) if not step_index() else 1) * (1 + threat())
	var count = floori(credit)
	credit -= count
	for j in count:
		if enemies.size() >= Lib.cfg.fieldCap: break
		troop(580 + rng.randf() * 55)
	if local + 1e-06 < next_band: return
	next_band += 21 - step_index() * 2 - part
	var start = heading if heading != null else rng.randf() * TAU
	var wing = 1 if rng.randf() < 0.5 else -1
	var size = 4 + step_index() * 3 + part
	for j in size:
		if enemies.size() >= Lib.cfg.fieldCap: break
		var a = start + 0.7 * wing + (j - (size - 1) * 0.5) * 0.124
		var e = troop(600)
		e.pos = frontier.place(self, Vector2(cos(a) * 630, sin(a) * 410))
		if j % 3 == 0: Charge.enlist(e)
		e.v *= 1.11

func targets():
	for j in 11:
		var e = add(5 if j == 0 else (2 if j % 3 == 2 else 0), 0)
		var a = j * TAU / 11
		e.pos = p.pos + Vector2(cos(a) * (215 + (j % 2) * 130 if j else 305), sin(a) * (185 + (j % 2) * 28 if j else 0))
		if not variant and not j: e.pos.x = p.pos.x + 136
		if variant == 2:
			a = 0 if j == 0 else ((j - 3.5) * 0.18 if j <= 6 else 1.5 + (j - 7) * 1.07)
			e.pos = p.pos + Vector2.from_angle(a) * (280 + (j % 2) * 62 if j else 225)
		e.h = 800.0 if j else 6400.0
		e.max = e.h
		e.v = 18
		e.cool = 1000
	angle = 0
	p.face = 1

func pursue(e: Dictionary, d: float):
	impact.motion(e, d)
	if e.get("parcel", false) and e.h > 0 and t >= e.expires:
		e.parcel = false
	if e.get("pillar", false):
		pillar_turn(e, d)
		return
	if e.boss:
		Boss.turn(self, e, d)
		return
	if e.h <= 0: return
	if e.frozen_until > t:
		e.walking = false
		return
	var delta: Vector2 = p.pos - e.pos
	var r:= maxf(0.01, delta.length())
	if e.has("march"):
		if t < e.march.end:
			e.walking = true
			e.pos += e.march.dir * e.v * d * (0.6 if e.in_ink or e.frost else 1.0)
			e.walk = fposmod(e.walk + d * e.art.fps, 12)
			if r < 31: hurt(13)
			return
		e.erase("march")
	if r > 930 and e.k < 3:
		e.despawn = true
		e.h = 0
		return
	if r > 800 and e.k >= 3:
		e.pos += delta * 0.35
		return
	if variant < 0 and (e.k == 3 or e.get("rusher", false)):
		if Charge.turn(self, e, delta, r, d): return
	var reduce:= 0.0
	if e.in_ink: reduce = 0.14 if e.k >= 3 else 0.36
	if e.frost: reduce = maxf(reduce, minf(0.2 if e.k >= 3 else 0.6, e.frost.n * 0.065))
	var step: float = 0.0 if e.k == 1 and r < 255 else minf(e.v * d * (1 - reduce), maxf(0, r - 6))
	if absf(delta.x) > 1: e.face = -1 if delta.x < 0 else 1
	e.walking = step > 0
	if e.art:
		var pace = 1.0 if e.art.get("air", false) else minf(1.28, step / maxf(1e-05, d * e.v))
		e.walk = fposmod(e.walk + d * e.art.fps * pace, 12)
	else: e.walk = fposmod(e.walk + step * 24 / (44 * e.scale), 24)
	var next_pos = e.pos + delta / r * step
	if index == 4 and e.k < 3 and skill.fence: next_pos = skill.stop_at_fence(e.pos, next_pos)
	e.pos = next_pos
	if r < (42 if e.k >= 3 else 25) and not (index == 1 and e.k < 3 and skill.dash):
		hurt(22 if e.k >= 3 else (15 if e.k == 2 else (8 if sector == 0 and t < 65 else 10)))
	if (e.k == 1 or e.k >= 4) and r < 520:
		e.cool -= d
		if e.cool <= 0:
			e.cool = 1.55 if e.k == 5 else (2.65 if e.k == 4 else 3.15)
			var n = 12 if e.k == 5 else (6 if e.k == 4 else 1)
			for j in n:
				var a = delta.angle() + TAU * j / n
				shots.append({"pos": e.pos, "shooter": e, "v": Vector2((157 + 4 * sector) * cos(a), 145 * sin(a)), "life": 3.6,
					"bolt": false, "slow": e.k >= 4, "round": e.id in [14, 15, 17], "orb": e.id == 24, "a": a, "power": 11})

func clear_rounds():
	frontier.active = {}
	next_dash = t
	skill.reset()
	enemies.clear()
	shots.clear()
	rifts.clear()
	for j in range(effects.size() - 1, -1, -1):
		if effects[j].kind == "tear": effects.remove_at(j)
	attack = {}
	main_hand.reset()
	if primary: primary.reset()
	if field: field.reset(self)

func encounter():
	var info = Lib.bosses[sector]
	t = maxf(t, sector_end() - overtime)
	for chest in chests: chest.pull = true
	spoils.pull_all()
	clear_rounds()
	cd = 0
	var e = add(5, 0)
	e.boss = true
	e.pos = frontier.place(self, Vector2(p.face * 296, -40))
	e.face = -1 if e.pos.x > p.pos.x else 1
	e.art = info.art
	e.feet = e.art.feet
	e.head = e.art.walkBox[2] - e.feet + 4
	e.spacing = [90, 119, 98, 111, 122, 107, 121, 115, 119][sector]
	e.v = info.speed
	e.h = float(info.bars[0])
	e.max = e.h
	e.walking = false
	e.walk = info.art.start
	e.index = sector
	boss = {"info": info, "e": e, "index": sector, "age": 0.0, "wait": 0.87, "turn": 0, "spell": {},
		"bar": 0, "shield": 0.0, "reinforce": 0.85, "waves": 0, "pillars": 12.0,
		"crossfire": {}, "next_pattern": 2.05, "pattern": 0}
	if sector == 8:
		make_pillar(-1)
		make_pillar(1)
	events.append("boss")

func escort(d):
	var f = boss
	if sector == 8:
		f.pillars -= d
		if f.pillars <= 0.0:
			f.pillars = 12.0
			var existing = []
			for mob in enemies:
				if mob.get("pillar", false) and mob.h > 0: existing.append(mob.side)
			if existing.size() < 2: make_pillar(-1 if -1 not in existing else 1)
	f.reinforce -= d
	if f.reinforce > 0: return
	f.reinforce = maxf(1.72, 3.15 - 0.23 * part - 0.19 * step_index() - 0.28 * f.bar)
	var stage = Lib.route[sector]
	var size = 4 + step_index() + part + mini(f.bar, 2)
	var cap = 22 + step_index() * 5 + part * 5 + f.bar * 4
	var angle = rng.randf() * TAU
	for j in size:
		if enemies.size() >= cap: break
		var role = 2 if j == 2 else (1 if stage.ranged and j % 5 == 3 else 0)
		var pool = [stage.light, stage.ranged, stage.heavy][role]
		var e = add(role, 0, int(pool[rng.randi_range(0, pool.size() - 1)]))
		var axis = angle + PI * (j % 2) + floori(j * 0.5) * 0.39
		e.pos = frontier.place(self, Vector2.from_angle(axis) * Vector2(485.0, 364.0))
		e.guard = true
		if j == 0 or (f.bar > 0 and j == 5): Charge.enlist(e)
	f.waves += 1

func dissolve(e):
	if e.get("dead_fx", false): return
	e.dead_fx = true
	e.ash = e.get("impact_kind", "")
	var frame = Boss.pose(e, boss) if e.boss else -1
	deaths.append({"e": e, "frame": frame, "age": 0.0, "life": 0.24 if e.boss else 0.18})

func collect_dead():
	var write = 0
	for e in enemies:
		if e.h > 0:
			enemies[write] = e
			write += 1
			continue
		if e.despawn: continue
		dissolve(e)
		if e.boss: continue
		kill += 1
		if variant >= 0: continue
		if e.k == 3 or e.get("rusher", false): orders.counters.rush += 1
		if boss and e.guard and not e.get("pillar", false): orders.counters.escort += 1
		if e.get("pillar", false):
			pillars_down += 1
			spoils.roll(e, t, self)
			grant_np(10)
			continue
		if e.get("parcel", false):
			chests.append({"pos": e.pos, "at": t, "pull": true})
			spoils.add("fang")
			if event_info.get("id", -1) == 1:
				event_info.name = "宝物库奖励"
				event_info.desc = "已获得龙之牙，宝箱正向你飞来"
				event_info.until = t + 2.6
		if boss or e.guard: continue
		spoils.roll(e, t, self)
		var prize = int(Lib.cfg.qp[e.k])
		bounty += prize
		if e.k >= 3:
			elite_count += 1
			if elite_count % 2 == 0: spoils.add("proof")
			chests.append({"pos": e.pos, "at": t, "pull": false})
			popup(e.pos - Vector2(0, 65), "+" + str(prize) + " QP", "ffda7a", 1.05)
		loot.append({"pos": e.pos, "val": Lib.cfg.xp[e.k] * (2 if step_index() > 0 else 1), "double": step_index() > 0, "pull": false})
	enemies.resize(write)

func close_encounter():
	if not boss or boss.e.h > 0 or np or outcome or p.hp <= 0: return
	dissolve(boss.e)
	spoils.recover()
	var n = int(boss.info.reward)
	spoils.add("fang")
	spoils.add("proof")
	boss = {}
	cleared += 1
	if not award_cups(n): n = 0
	bounty += 60
	kill += 1
	orders.tick(self)
	clear_rounds()
	effects.clear()
	events.append("boss_down")
	shift = {"age": - 0.25, "to": sector + 1, "swapped": false, "reward": n}

func transition(d):
	shift.age += d
	if shift.age < 0: return
	if shift.to == part * 3 + 3:
		shift = {}
		finish("win")
		return
	if not shift.get("sounded", false):
		events.append("shift")
		shift.sounded = true
	if shift.age >= 1 and not shift.swapped:
		shift.swapped = true
		sector = shift.to
		entered = story()
		event_info = {}
		schedule_event()
		origin = p.pos
		frontier.reset(self)
		frontier.move_drops(self)
		clear_rounds()
		if gear_fx: gear_fx.reset()
		effects.clear()
		sparks.clear()
		texts.clear()
		p.slow = 0
		p.walk = 0
		p.moving = false
		phase = 0
		next_band = 13
		credit = 0
		opening = [0, 0, 0]
		for j in 10: troop(225 + j * 24, j)
		if sector == 8: make_pillar(1)
	if shift.age >= 2 - 1e-08: shift = {}

func collect_chest(d):
	for i in chests.size():
		var b = chests[i]
		if t - b.at < 0.32: continue
		var r = b.pos.distance_to(p.pos)
		if r > 103 + 12 * potency.magnet and not b.pull: continue
		if r > 32:
			b.pull = true
			b.pos = b.pos.move_toward(p.pos, d * 720)
			continue
		if t < next_chest: continue
		chests.remove_at(i)
		start_wheel()
		return

func objects_tick(d):
	for i in range(shots.size() - 1, -1, -1):
		var b = shots[i]
		var previous = b.pos
		b.pos += b.v * d
		b.life -= d
		if index == 5 and not b.bolt and not b.get("shooter", {}).get("boss", false) and skill.intercept(self, previous, b.pos):
			shots.remove_at(i)
			continue
		if b.pos.distance_to(p.pos) < (35 if petals else (17 if b.bolt else 21)):
			if index != 3 or not skill.intercept(self, b): hurt(b.power, b.slow)
			shots.remove_at(i)
		elif b.life <= 0 or (variant < 0 and frontier.clip(self, b.pos) != b.pos): shots.remove_at(i)
	var pickup = 171 * (1 + 0.1 * levels[6] + 0.105 * potency.magnet)
	if potency.magnet == 8 and t >= pulse_at:
		spoils.pull_all()
		for gem in loot: gem.pull = true
		pulse_at = t + 24
	var write = 0
	for gem in loot:
		var r2 = gem.pos.distance_squared_to(p.pos)
		if r2 < 676:
			orders.counters.gems += 1
			xp += gem.val * (1 + 0.05 * levels[7] + 0.044 * potency.crown) * (2 if event_live(0) else 1)
			continue
		if gem.pull or r2 < pickup * pickup: gem.pos = gem.pos.move_toward(p.pos, 490 * d)
		if gem.pull or r2 < 1822500:
			loot[write] = gem
			write += 1
	loot.resize(write)
	spoils.tick(p.pos, d, t, pickup + 52.0)

const EVENT_CARDS = [
	["灵脉奔涌", "20 秒内拾取结晶获得双倍经验", "crown", 20],
	["宝物库来客", "击破金色标记的敌人，获得宝箱与龙之牙", "luck", 19],
	["迦勒底补给", "恢复生命，获得两枚英雄之证", "heart", 5],
	["星之汇聚", "吸引结晶与素材，获得 50% NP", "prism", 5],
	["停滞领域", "所有杂兵停滞 7 秒", "dial", 7]
]

func schedule_event():
	if not event_bag:
		for i in EVENT_CARDS.size(): event_bag.append(i)
	event_time = entered + rng.randf_range(41, 92)
	if event_time > sector_end() - 27: event_time = maxf(entered + 3, sector_end() - 27)

func event_live(id):
	return event_info and event_info.id == id and t < event_info.until

func check_event():
	if event_info:
		if event_live(4):
			for e in enemies:
				if e.k <= 2: e.frozen_until = maxf(e.frozen_until, event_info.until)
		return
	if story() < event_time: return
	var id = event_bag.pop_at(rng.randi_range(0, event_bag.size() - 1))
	start_event(id)

func start_event(id):
	var data = EVENT_CARDS[id]
	event_info = {"id": id, "at": t, "until": t + data[3], "name": data[0], "desc": data[1], "icon": data[2]}
	event_count += 1
	events.append("rare")
	match id:
		1:
			var guest = troop(249)
			guest.parcel = true
			guest.v = 71
			guest.h = guest.max * 3
			guest.max = guest.h
			guest.expires = event_info.until
		2:
			heal()
			spoils.add("proof", 2)
		3:
			grant_np(50)
			spoils.pull_all()
			for gem in loot: gem.pull = true
	effect("encounter", p.pos, 0.96, {"r": 128, "id": data[2]})

func pillar_location(e, delta):
	var best = frontier.place(self, delta)
	var clearance = -1.0
	for offset in [delta, Vector2(116, 342) * e.side, Vector2(375, 209) * e.side, Vector2(-205, 284) * e.side, Vector2(469, -75) * e.side]:
		var candidate = frontier.place(self, offset)
		var nearest = INF
		for other in enemies:
			if is_same(e, other) or other.h <= 0 or not (other.boss or other.get("pillar", false)): continue
			nearest = minf(nearest, candidate.distance_squared_to(other.pos))
		if nearest >= 156.0 * 156.0: return candidate
		if nearest > clearance:
			clearance = nearest
			best = candidate
	return best

func make_pillar(side):
	var e = add(4, 0, 0)
	e.pillar = true
	e.side = side
	e.guard = true
	e.h = 550.0 if boss else 390.0
	e.max = e.h
	e.pos = pillar_location(e, Vector2(side * 361, side * 95))
	e.head = 122
	e.feet = 95
	e.cool = 1.8 if side < 0 else 3.2
	e.v = 0
	e.face = -1 if e.pos.x > p.pos.x else 1
	e.walking = false
	e.walk = 0
	return e

func pillar_turn(e, d):
	if e.h <= 0: return
	var delta = p.pos - e.pos
	if delta.length() > 760:
		e.pos = pillar_location(e, Vector2(e.side * 420, e.side * 108))
		e.face = -1 if e.pos.x > p.pos.x else 1
		e.cool = 2.5
		return
	if delta.length() < 47: hurt(14)
	e.walk += d
	e.cool -= d
	if e.cool > 0: return
	e.cool = 4.0
	var eye = e.pos - Vector2(0, 46)
	for j in [-1, 0, 1]:
		var a = (p.pos - eye).angle() + j * 0.22
		shots.append({"pos": eye, "shooter": e, "v": Vector2.from_angle(a) * 154, "life": 4.4, "bolt": false,
			"slow": false, "round": true, "orb": false, "a": a, "power": 13})
