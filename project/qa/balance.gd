extends RefCounted

const Run = preload("res://battle/run.gd")
const Catalog = preload("res://system/catalog.gd")
const Auto = preload("res://qa/regression.gd")
const DT = 1.0 / 60.0

func get_list(args, key, default_ids):
	var at = args.find(key)
	if at < 0 or at + 1 >= args.size(): return default_ids
	var out = []
	for k in args[at + 1].split(","): out.append(int(k))
	return out

func fresh(i, chapter, seed_id, rank):
	Profile.account = Profile.blank()
	if "--upgrades" in OS.get_cmdline_user_args(): Profile.account.levels = [5, 5, 2, 2, 3, 3, 2, 2, 1, 0, 0, 0, 0, 0, 0]
	Profile.account.owned = [i]
	Profile.account.stones = [i]
	Profile.account.nodes = Catalog.keys_for(i).slice(0, rank)
	var s = Run.new(i, -1, seed_id, chapter)
	s.spoils.audit = {}
	s.skill.audit = {}
	return s

func snapshot(s):
	var v = {}
	for k in s.dealt: v[k] = roundi(s.dealt[k])
	return {"missions": s.orders.total, "cups": s.cups, "rank": s.learned.count(true), "hero": s.index, "part": s.part, "outcome": s.outcome, "kills": s.kill, "level": s.level,
		"damage": v, "casts": s.casts, "fused": s.fused, "revives": s.revive_count, "time": snappedf(s.story(), 0.01),
		"hp": snappedf(s.p.hp, 0.01), "max": s.p.max, "triggers": s.skill.audit}

func campaign(i, chapter, seed_id, rank):
	var s = fresh(i, chapter, seed_id, rank)
	var a = Auto.new()
	var high = 0
	var total = 0.0
	var wounds = 0
	var fights = [0.0, 0.0, 0.0]
	var cpu = Time.get_ticks_msec()
	for frame in 38000:
		if s.mode == "result": break
		var hp = s.p.hp
		if s.boss and s.mode == "play": fights[s.step_index()] += DT
		a.auto_input(s, false)
		if s.p.hp < hp:
			total += hp - s.p.hp
			wounds += 1
		high = maxi(high, s.enemies.size())
		if frame % 300 == 0: s.events.clear()
	for k in 3: fights[k] = snappedf(fights[k], 0.01)
	var out = snapshot(s)
	out.merge({"seed": seed_id, "peak": high, "cleared": s.cleared, "boss": fights, "lost_hp": snappedf(total, 0.01),
		"elites": s.elite_count, "rushes": s.orders.counters.rush, "wounds": wounds, "cpu": (Time.get_ticks_msec() - cpu) * 0.001, "trials": s.spoils.audit,
		"left": s.spoils.ground.size(), "bag": s.spoils.bag, "slots": s.slots})
	print("CAMPAIGN ", JSON.stringify(out))
	return s.mode == "result" and s.outcome in ["lost", "win", "timeout"]

func dummy(i, seed_id, rank, lv, with_np):
	var s = fresh(i, 0, seed_id, rank)
	s.clear_rounds()
	s.pots = []
	s.level = 1 if lv == 1 else 50
	for n in range(1, lv): s.gear_slot(s.hero.weapon)
	s.p.crit = s.crit_rate()
	var e = s.add(5, 0)
	e.pos = Vector2(90, 0)
	e.h = 10000000.0
	e.max = e.h
	var duration_sec = 120
	for n in duration_sec * 60:
		if with_np and s.p.np >= 100 and not s.np:
			s.cast()
			s.cast()
		if s.np:
			s.np_tick(DT)
			if not s.np: s.p.pos = Vector2.ZERO
		else:
			s.t += DT
			s.cd -= DT
			if s.trained(0): s.skill.advance(s, DT)
			s.statuses()
			s.main_hand.advance(s, DT)
			s.primary.advance(s, DT)
		if n % 30 == 0:
			s.events.clear()
			s.texts.clear()
			s.effects.clear()
			s.sparks.clear()
	var out = snapshot(s)
	out.merge({"seed": seed_id, "lv": lv, "np": with_np, "seconds": duration_sec, "dps": snappedf((e.max - e.h) / duration_sec, 0.01)})
	print("DUMMY ", JSON.stringify(out))
	return e.h < e.max

func duel(i, chapter, seed_id, rank):
	var s = fresh(i, chapter, seed_id, rank)
	var policy = Auto.new()
	s.sector = chapter * 3 + 2
	s.entered = 340.0
	s.level = 50
	for j in 5: s.gear_slot(s.hero.weapon)
	for id in ["chain", "well", "ink"]:
		for j in 6: s.gear_slot(id)
	var defense = "lily" if "ward" in s.hero.covers else "ward"
	for id in ["rune", "area", defense, "book", "mirror"]:
		for j in 4: s.gear_slot(id)
	s.p.crit = s.crit_rate()
	s.p.np = 0.0
	s.cd = 0.0
	s.pots.clear()
	s.encounter()
	var hp = Lib.boss_health(s.sector)
	var lost = 0.0
	var hits = 0
	var start = s.story()
	for step in 4560:
		if not s.boss or s.mode == "result": break
		var before = s.p.hp
		policy.auto_input(s)
		if before > s.p.hp:
			hits += 1
			lost += before - s.p.hp
		if step % 220 == 0: s.events.clear()
	var out = snapshot(s)
	out["outcome"] = "win" if not s.boss else s.outcome
	out.merge({"seed": seed_id, "boss_seconds": snappedf(s.story() - start, 0.01),
		"initial_hp": hp, "lost_hp": snappedf(lost, 0.01), "hits": hits})
	print("DUEL ", JSON.stringify(out))
	return out.outcome in ["win", "lost", "timeout"]

func run(args):
	Profile.no_save = true
	Profile.prefs.numbers = false
	var ok = not Lib.problem
	var heroes = get_list(args, "--heroes", range(Lib.roster.size()))
	var chapters = get_list(args, "--parts", range(3))
	var seeds = get_list(args, "--seeds", [801])
	var ranks = get_list(args, "--ranks", [6])
	for rank in ranks:
		for seed_id in seeds:
			for i in heroes:
				if "--dummy" in args:
					for lv in [1, 6]:
						for with_np in [false, true]:
							if not dummy(i, seed_id, rank, lv, with_np): ok = false
				else:
					for chapter in chapters:
						if "--duel" in args:
							if not duel(i, chapter, seed_id, rank): ok = false
						elif not campaign(i, chapter, seed_id, rank): ok = false
	return ok
