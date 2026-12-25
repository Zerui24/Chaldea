extends "res://battle/director.gd"

func _init(character, drill = -1, random_seed = 0, chapter = 0):
	primary = preload("res://battle/primary.gd").new()
	gear_fx = preload("res://battle/arsenal.gd").new()
	field = preload("res://battle/field.gd").new()
	setup(character, drill, random_seed, chapter)
	frontier.reset(self)
	if variant < 0:
		for offset in [Vector2(-235, 94), Vector2(320, -125), Vector2(-425, -155), Vector2(402, 185)]: pot(offset)
		schedule_event()
		for i in 9: troop(170 + i * 34, i if sector > 0 else 0)
	else:
		p.np = 100
		for id in Lib.drill_for(hero, variant).preset:
			for n in 6: gear_slot(id)
		if gear.forge: next.forge = 0.66
		if gear.gun: next.gun = 0.55
		if gear.katana: next.katana = 0.35
		targets()

func step_fx(d):
	var write = 0
	for death in deaths:
		death.age += d
		if death.age < death.life:
			deaths[write] = death
			write += 1
	deaths.resize(write)

func tick(d, movement = Vector2.ZERO):
	if mode != "play": return
	if variant < 0 and not shift and story() >= DEADLINE - 1e-06:
		if boss and boss.e.h <= 0 and step_index() == 2:
			np = {}
			close_encounter()
		else: finish("timeout")
		return
	impact.animation_tick(d)
	step_fx(d)
	if shift:
		transition(d)
		return
	if np:
		if variant < 0: overtime += minf(d, remaining())
		var phase_before = np.phase
		np_tick(d)
		if not np or (index != 1 and np.phase != phase_before): collect_dead()
		if not np: orders.tick(self)
		if boss and not np and boss.e.h <= 0: close_encounter()
		return
	if variant < 0:
		d = minf(d, remaining())
		if not boss: d = minf(d, maxf(0, sector_end() - story()))
	t += d
	cd -= d
	advance_hurt_label(d)
	p.inv -= d
	p.slow -= d
	for i in range(effects.size() - 1, -1, -1):
		if t - effects[i].at >= effects[i].life: effects.remove_at(i)
	for i in range(texts.size() - 1, -1, -1):
		if t - texts[i].at >= texts[i].life: texts.remove_at(i)
	while sparks and t - sparks.front().at >= 0.15: sparks.pop_front()
	if toast and t - toast.at >= 2: toast = {}
	p.moving = movement.length_squared() > 0.0001
	if p.moving: heading = movement.angle()
	if not attack and movement.x: p.face = signi(roundi(signf(movement.x)))
	var rate = p.speed * (0.73 if p.slow > 0 else 1)
	var from = p.pos
	frontier.update_border(self)
	p.pos = frontier.clip(self, p.pos + (movement.normalized() * rate + frontier.tide(self)) * d)
	if p.pos.is_equal_approx(from): p.moving = false
	if index == 1: skill.step(self, from, p.pos)
	if trained(0) or index == 5: skill.advance(self, d)
	p.walk = fposmod(p.walk + d * rate / 126, 1) if p.moving else 0.0
	replenish()
	if lab_pos >= 0 and gear.ward and t >= trial_at:
		trial_at = t + 2.3
		hurt(1)
	if boss:
		escort(d)
		supplies()
	elif variant < 0:
		supplies()
		waves(d)
		check_event()
		frontier.tick(self, d)
	elif enemies.size() < 3:
		enemies.clear()
		targets()
	statuses()
	gear_fx.stroke(self)
	var low = origin - frontier.half
	var high = origin + frontier.half
	for e in enemies:
		pursue(e, d)
		if variant < 0: e.pos = e.pos.clamp(low, high)
	main_hand.advance(self, d)
	primary.advance(self, d)
	talents.advance(self)
	gear_fx.advance(self)
	field.advance(self, d)
	collect_dead()
	objects_tick(d)
	orders.tick(self)
	if variant >= 0:
		p.np = np_cap()
		return
	if p.hp <= 0: finish("lost")
	elif boss and boss.e.h <= 0: close_encounter()
	elif not boss and story() >= sector_end() - 1e-08: encounter()
	else:
		collect_chest(d)
		if mode == "play" and xp >= level_cost(): level_up()
