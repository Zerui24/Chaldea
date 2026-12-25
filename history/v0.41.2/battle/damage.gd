extends "res://battle/rules.gd"
const Boss = preload("res://battle/boss.gd")
const REGEN = [0, 0.4, 0.63, 0.85, 1.06, 1.27, 1.48, 1.7, 1.95]
const NP_TIME = 1.35
var aim = {}
var sparks = []
var pot_at = 5.0
var hurt_age = 3.0
var hurt_duration = 0.0
var hp_before_hit = 0.0

func low_hp():
	return p.hp <= p.max * 0.28

func advance_hurt_label(dt):
	if hurt_age < hurt_duration: hurt_age += dt / speed

func effect(kind, pos, life, data = {}):
	var f = {"kind": kind, "pos": pos, "at": t, "life": life}
	f.merge(data)
	effects.append(f)
	return f

func nearest(distance):
	var target = null
	if boss and boss.e.h > 0 and boss.e.pos.distance_to(p.pos) <= distance: return boss.e
	var best = distance * distance
	for e in enemies:
		if e.h <= 0: continue
		var r = e.pos.distance_squared_to(p.pos)
		if r <= best:
			best = r
			target = e
	if target != null: return target
	for e in pots:
		if e.h <= 0: continue
		var r = e.pos.distance_squared_to(p.pos)
		if r <= best:
			best = r
			target = e
	return target

func forward():
	if attack and not attack.hit: return attack.angle
	var best = 590 * 590
	var target = null
	for e in enemies:
		if e.h <= 0: continue
		var r = e.pos.distance_squared_to(p.pos)
		if r < best:
			best = r
			target = e
	if target != null: return (target.pos - p.pos).angle()
	if angle != null: return angle
	return 0.0 if p.face > 0 else PI

func begin(target, id, length):
	var a = (target.pos - p.pos).angle()
	var main = hero.weapon == id
	var cycle = {"main": main, "id": id, "angle": a, "delay": interval(id), "target": target,
		"time": 0.0, "duration": length, "seen": {}, "hit": false, "charged": false}
	if main:
		if index == 2: skill.cast_pair(cycle)
		p.face = -1 if cos(a) < 0 else 1
		angle = a
		attack = cycle
		cd = cycle.delay
	return cycle

func vulnerable(e):
	return e.h > 0 and not (e.boss and boss and boss.shield > 0.0)

func hit(cycle, e, power, _push = 9.0):
	if not vulnerable(e): return
	var primary = cycle.main and not e.pot and not cycle.seen.has(e.uid)
	if primary:
		cycle.seen[e.uid] = true
		if not cycle.charged:
			p.np = minf(np_cap(), round((p.np + p.charge * cycle.delay) * 100000.0) / 100000.0)
			cycle.charged = true
	if not e.pot: talents.contact(self, cycle, e)
	damage(e, power, "normal" if primary else cycle.id, cycle)

func shield_response(source):
	if not linked(1): return
	var target = nearest(400)
	if target: talents.cross(self, target.pos, source)

func impulse(e, id, critical_hit, amount = 0.0):
	impact.force(self, e, id, critical_hit, amount)

func critical():
	var rate = clampf(p.crit, 0, 200)
	var die = rng.randf()
	if rate >= 100: return 2.0 if die < (rate - 100) / 100 else 1.5
	return 1.5 if die < rate / 100 else 1.0

func damage(e, ratio, source, cycle = null):
	if not vulnerable(e): return 0
	if e.pot:
		shatter(e)
		return 0
	var ice = source == "ice"
	var special = source == "np"
	var broken = potency["break"] and e.broken_until > t
	var modifier = 1 + 0.02 * potency["break"] if broken and not ice else 1.0
	var die = 1.0 if special or ice else critical()
	var crit = die + potency.flower * 0.075 if die > 1 else 1.0
	var scale = 1.0 if special or ice else 1 + 0.1 * levels[5]
	var amount = (e.max * ratio * (0.1 if e.k >= 3 else 1) if ice else p.atk * ratio * modifier * crit * scale * boost()) * level_scale(source)
	var key = hero.weapon if source == "normal" else ("forge" if source == "burn" else source)
	if evolved(key):
		amount *= FUSION_FACTOR
		if t >= ascended_at.get("spark_" + key, -1):
			ascended_at["spark_" + key] = t + 0.32
			effect("ascend", e.pos, 0.39, {"id": key, "a": (e.pos - p.pos).angle(), "r": 65})
	elif key != hero.weapon and potency.has(key) and Lib.by_id[key].rarity == 0:
		amount *= support_factor(gear[key])
	if die > 1 and linked(4) and t >= combo_at and p.hp > 0 and p.hp < p.max:
		p.hp = minf(p.max, p.hp + 1)
		combo_at = t + 2
		popup(p.pos + Vector2(45, -78), "+1", "8affbf")
	if e.boss and boss:
		if special:
			amount = minf(amount, np_limit(e))
			boss.np_hit = boss.get("np_hit", 0.0) + amount
		amount = minf(e.h, amount)
		if amount <= 0.0: return 0
	dealt[key] = dealt.get(key, 0) + minf(e.h, amount)
	e.h -= amount
	if e.boss and e.h <= 1e-08: Boss.break_bar(self, e)
	impact.contact(self, e, source if source == "burn" else key, crit > 1, cycle.get("push", 0.0) if cycle != null and cycle.main else 0.0)
	if absf(e.h) < 1e-08: e.h = 0
	if source == "normal" and potency.ice:
		if not e.frost or e.frost.until < t - 1e-07: e.frost = {"n": 0, "next": t + 1}
		e.frost.n = mini(8, e.frost.n + ceili(potency.ice * 0.5))
		e.frost.until = t + 3 * duration()
	var offset = e.pos - p.pos
	if absf(offset.x) < 620 and absf(offset.y) < 350:
		var primary = source in ["normal", "np", "forge", "ice", "burn"]
		if Profile.prefs.numbers and (primary or ((crit > 1 or e.k >= 3) and t >= e.pop_at)):
			var color = "ffffff"
			if ice: color = "8bf8ff"
			elif source == "burn": color = "ff9268"
			elif die == 2: color = "ff8970"
			elif crit > 1 or special: color = "ffdf78"
			elif broken: color = "8bebff"
			popup(e.pos + Vector2(36 if e.broken_until > t else 14, -24 * Lib.cfg.troopSize[e.k]), str(snappedf(amount, 0.1)) + ("!" if crit > 1 else ""), color)
			e.pop_at = t + 0.19
		if source != "normal" and not special and t - e.spark_time > 0.048 and sparks.size() < 140:
			e.spark_time = t
			var color = {"ice": "82edff", "burn": "ff9a46", "gun": "ff9a46", "chain": "ffe295", "keys": "ffbbdf"}.get(source, "ce9cff")
			sparks.append({"pos": e.pos, "at": t, "color": Color(color)})
	if index == 1 and cycle != null and cycle.main and die > 1 and trained(1):
		skill.bloom(self, cycle, e.pos, true)
	elif index == 2 and trained(2) and not skill.planted and source != "twins" and source in Lib.groups[0] and potency[source]:
		skill.plant(self, e.pos)
	return amount

func statuses():
	var gain = 0.0
	if levels[QP_REGEN] and t + 1e-07 >= repair_at:
		var periods = 1 + floori((t + 1e-07 - repair_at) / REPAIR_INTERVAL)
		repair_at += REPAIR_INTERVAL * periods
		gain += periods * perk(QP_REGEN)
	if potency.fox and t + 1e-07 >= fox_at:
		fox_at += 1
		gain += REGEN[potency.fox]
	if gain > 0 and p.hp > 0 and p.hp < p.max:
		var before = p.hp
		p.hp = minf(p.max, p.hp + gain * healing())
		if p.hp - before > 0.05: popup(p.pos + Vector2(45, -78), "+" + str(snappedf(p.hp - before, 0.1)), "82ffc2", 0.64)
	if not potency.forge and not potency.ice and not (index == 3 and trained(0)): return
	for e in enemies:
		var b = e.burn
		var f = e.frost
		if b and not b.get("brand", false) and b.next <= t + 1e-07:
			damage(e, 0.14 + 0.022 * potency.forge, "burn")
			b.next += 0.5
			b.left -= 1
			if b.left <= 0: e.burn = {}
		if f:
			if f.next <= t + 1e-07 and f.next <= f.until + 1e-07:
				damage(e, (0.004 + 0.0005 * potency.ice) * f.n, "ice")
				f.next += 1
			if t >= f.until - 1e-07: e.frost = {}

func hurt(n, debuff = false):
	if (variant >= 0 and (lab_pos < 0 or not petals)) or p.inv > 0 or (np and np.age >= 0.65 and np.age < 1.12): return
	if sanctuary:
		sanctuary = false
		p.inv = 0.8
		effect("avalon", p.pos, 0.64, {"r": 123})
		return
	if petals > 0:
		if petals == petal_cap(): ward_at = t + shield_cd()
		petals -= 1
		ward_hit = t
		p.inv = 0.42
		effect("rose", p.pos, 0.55, {"r": 176 if evolved("ward") else 72})
		if evolved("ward"):
			for e in enemies:
				if e.pos.distance_to(p.pos) < 176: damage(e, 2.2, "ward")
		shield_response("ward")
		return
	var before = p.hp
	p.hp = maxf(0, p.hp - n * p.risk / (1 + p.def))
	if p.hp < before:
		hp_before_hit = before
		hurt_age = 0.0
	if not p.hp and potency.revive and not revive_count:
		revive_count += 1
		p.hp = ceil(p.max * (0.15 + 0.055 * potency.revive))
		p.inv = 1.2 + 0.15 * potency.revive
		hurt_duration = 3.0
		popup(p.pos - Vector2(0, 117), "战斗续行", "ffcf66", 1.5)
		events.append("revive")
		return
	if p.hp < before: hurt_duration = 3.0 if low_hp() else 1.85
	p.inv = 0.64
	if debuff: p.slow = 1.55

func pot(pos):
	uid += 1
	pots.append({"pos": frontier.clip(self, pos, 9.0), "h": 1, "pot": true, "uid": uid, "k": 0, "max": 1, "boss": false})

func shatter(e):
	if e.h <= 0: return
	e.h = 0
	jars += 1
	popup(e.pos - Vector2(0, 19), "+5 QP", "ffcf64", 0.82)
	effect("jar", e.pos, 0.36)
	if rng.randf() < 0.21 + potency.luck * 0.012: food.append({"pos": e.pos, "at": t})

func supplies():
	for i in range(pots.size() - 1, -1, -1):
		if pots[i].h <= 0 or pots[i].pos.distance_squared_to(p.pos) > 846400: pots.remove_at(i)
	for i in range(food.size() - 1, -1, -1):
		var dist = food[i].pos.distance_to(p.pos)
		if dist >= 920: food.remove_at(i)
		elif t - food[i].at > 0.12 and dist < 65 * (1 + 0.1 * levels[6] + 0.09 * potency.magnet) and p.hp < p.max:
			heal()
			food.remove_at(i)
	if not boss and t >= pot_at:
		pot_at = t + 3 + rng.randf() * 2
		if pots.size() < 10:
			for j in 10:
				var a = rng.randf() * TAU
				var r = 195 + rng.randf() * 270
				var pos = frontier.place(self, Vector2(r * cos(a), minf(213, r) * sin(a)))
				var ok = true
				for o in pots:
					if o.pos.distance_to(pos) <= 90: ok = false
				if ok:
					pot(pos)
					break

func in_beam(e, beam):
	if e.h <= 0: return false
	var offset = e.pos - beam.pos
	var u = Vector2.from_angle(beam.a)
	if beam.offset: return (offset - u * beam.offset).length() <= beam.w + 1e-05
	var f = offset.dot(u)
	return f >= - 1e-05 and f <= 750 and absf(u.cross(offset)) <= beam.w + 1e-05

func blast_factor():
	var oc = np.get("oc", aim.get("oc", overcharge()))
	return hero.blast.power * (1 + 0.085 * potency.grail) * [0, 1.0, 2.2, 3.6][oc]

func np_coefficient(e):
	if e.boss and boss: return 0.95
	return 2.0 if e.k == 5 else 1.0

func beam_power(e):
	return blast_factor() * np_coefficient(e)

func np_limit(e, preview = false):
	var oc = overcharge() if preview else boss.get("np_oc", 1)
	var spent = 0.0 if preview else boss.get("np_hit", 0.0)
	return maxf(0.0, e.max * [0.0, 0.48, 0.68, 0.88][oc] - spent)

func prediction(e):
	var c = aim if aim else np
	var ratio = skill.total_power(self, e, c) if index == 1 and c else beam_power(e)
	var raw = p.atk * ratio * (1 + 0.02 * potency["break"] if e.broken_until > t else 1.0) * level_scale("np") * boost()
	if not e.boss or not boss: return raw
	if boss.shield > 0.0: return 0.0
	return minf(e.h, minf(raw, np_limit(e, true)))

func cast():
	if mode == "aim":
		if boss:
			boss.np_hit = 0.0
			boss.np_oc = aim.oc
		p.np -= aim.oc * 100
		cd = 0
		main_hand.interrupt(self)
		attack = {}
		p.moving = false
		casts += 1
		np = aim
		if index == 1:
			np.landing = skill.destination(self, np)
			skill.dash = false
			skill.guide = {}
		if index == 8: skill.mount(self)
		if index == 5: skill.cancel_guard()
		aim = {}
		p.face = 1 if cos(np.a) >= 0 else -1
		mode = "play"
		events.append("sakura_dash" if index == 1 else "np")
		return
	if mode != "play" or shift or p.np < 100 or np: return
	var winner = null
	for e in enemies:
		var delta = e.pos - p.pos
		if e.h <= 0 or e.k < 3 or absf(delta.x) >= 575 or absf(delta.y) >= 280: continue
		if winner == null or e.k > winner.k or (e.k == winner.k and delta.length() < winner.pos.distance_to(p.pos)): winner = e
	var a = (winner.pos - p.pos).angle() if winner != null else forward()
	aim = {"oc": overcharge(), "pos": p.pos, "w": hero.blast.radius * area() * (1 + 0.17 * (overcharge() - 1)), "offset": hero.blast.get("offset", 0), "a": a, "age": 0.0, "phase": 0}
	mode = "aim"
	events.append("confirm")

func cancel_aim():
	if mode != "aim": return
	aim = {}
	mode = "play"

func camera_pos():
	if index != 1 or not np or not np.has("landing"): return p.pos
	var focus = np.pos.lerp(np.landing, smoothstep(0.0, 0.32, np.age))
	focus.y = clampf(focus.y, p.pos.y - 158.0, p.pos.y + 158.0)
	return focus

func np_tick(d):
	np.age += d
	var times = hero.blast.times
	if index == 1 and np.has("landing"): p.pos = skill.thrust_pos(np, np.age)
	if index == 8: skill.ride(self)
	while np.phase < times.size() and np.age + 1e-07 >= times[np.phase]:
		angle = np.a
		skill.before_blast(self)
		if index != 1:
			for e in enemies + pots:
				if in_beam(e, np): damage(e, beam_power(e) / times.size(), "np")
		skill.after_blast(self)
		np.phase += 1
	if np.age >= hero.np_time - 1e-07:
		talents.after_np(self)
		if index == 1 and np.has("landing"):
			if np.landing.distance_squared_to(np.pos) > 1.0: p.inv = maxf(p.inv, 0.32)
			p.pos = np.landing
			heading = np.a
		np = {}
		if variant >= 0: p.np = np_cap()
