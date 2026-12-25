extends RefCounted
const Run = preload("res://battle/run.gd")
const Accounts = preload("res://system/profile.gd")
const Catalog = preload("res://system/catalog.gd")
const Crossfire = preload("res://battle/crossfire.gd")
const DT = 1.0 / 60.0

static func fresh(k, hero = 0):
	var s = Run.new(hero, -1, 6471 + k, k / 3)
	s.enemies.clear()
	s.pots.clear()
	s.sector = k
	s.entered = [0.0, 183.0, 391.0][k % 3]
	s.t = s.entered
	s.frontier.reset(s)
	s.cd = 12.0
	s.p.face = 1
	return s

static func audit(check):
	var old = Profile.account
	Profile.account = Profile.blank()
	charging(check)
	thrusts(check)
	encounters(check)
	missions(check)
	gallery(check)
	records(check)
	flash_settlement(check)
	cup_recovery(check)
	bb_prizes(check)
	Profile.account = old
	print("0.39 charge, displacement, crossfire, health locks, orders, inheritance and home audit completed")

static func charging(check):
	for k in 9:
		var s = fresh(k)
		check.call(s.frontier.half == Vector2(1024, 608), "compact border")
		s.t += 12
		var total = 0
		for j in 85:
			if s.troop().get("rusher", false): total += 1
		check.call(total >= 3, "ordinary runners in stage " + str(k))
		for pass_id in 2:
			s = fresh(k)
			var e = s.Charge.enlist(s.add(0, 0, int(Lib.route[k].light[0])))
			e.pos = Vector2(235, 0)
			e.cool = 0.0
			s.pursue(e, DT)
			check.call(e.dash and e.dash.warning >= 0.5 and e.k == 0, "red signal window")
			var before = e.pos
			var delta = e.dash.delta
			var hp = s.p.hp
			e.frozen_until = s.t + 0.4
			for frame in 20:
				s.t += DT
				s.pursue(e, DT)
			check.call(e.pos == before and e.dash.age == 0.0, "frozen dash holds")
			e.frozen_until = 0.0
			if pass_id: s.p.pos.y += 105.0
			for frame in 85:
				s.t += DT
				s.pursue(e, DT)
			check.call(not e.dash and e.pos.is_equal_approx(before + delta), "dash commits to locked point")
			check.call(s.p.hp == hp if pass_id else s.p.hp == hp - 15 - 2 * s.part, "sidestep or one contact")
			e.h = 0.0
			s.collect_dead()
			check.call(not s.chests and s.orders.counters.rush == 1 and s.elite_count == 0, "regular charger not elite loot")

static func thrusts(check):
	for j in 8:
		var angle = j * TAU / 8.0
		var axis = Vector2.from_angle(angle)
		var s = fresh(3, 1)
		var start = Vector2(45, -37)
		s.p.pos = start
		s.p.np = 100
		var e = s.add(2, 0, 13)
		e.pos = start + axis * 67.0
		e.h = 10000.0
		e.max = e.h
		s.cast()
		s.aim.a = angle
		var dest = s.skill.destination(s, s.aim)
		var predicted = s.prediction(e)
		s.cancel_aim()
		check.call(s.p.pos == start and s.p.np == 100, "aim cancel stays")
		s.cast()
		s.aim.a = angle
		s.cast()
		for frame in 81:
			s.tick(DT)
			if frame in [5, 11, 25, 39, 54, 70, 79]:
				check.call(s.p.pos.distance_to(dest) < 0.02, "Okita landed after six frames and stationary")
				check.call(e.max == e.h and not s.dealt.get("np", 0) and s.texts.is_empty(), "no early damage or numbers")
			if frame in [25, 39, 54]:
				check.call(s.np.phase == [25, 39, 54].find(frame) + 1, "three visual cues")
		check.call(absf((e.max - e.h) - predicted) < 0.02 and s.texts.size() == 1, "one settlement crossing target at final frame")
		check.call(not s.np and s.p.pos.is_equal_approx(dest) and s.camera_pos() == s.p.pos and s.p.inv > 0.3, "real displacement stays")
		var edge = s.origin + s.frontier.half * axis.sign()
		s.p.pos = edge - axis * 26
		s.p.np = 100
		s.cast()
		s.aim.a = angle
		s.cast()
		s.np_tick(1.36)
		check.call(s.p.pos.distance_to(edge) < 0.1 and s.p.pos == s.frontier.clip(s, s.p.pos), "first wall in any direction")
	for i in [0, 2, 3, 4]:
		var s = fresh(0, i)
		s.p.np = 100
		s.cast()
		s.cast()
		s.np_tick(1.36)
		check.call(s.p.pos == Vector2.ZERO, "other ultimates stay")

static func encounters(check):
	for k in 9:
		var s = fresh(k)
		s.encounter()
		var b = s.boss
		var old = Profile.account.cups
		var sum = 0.0
		check.call(b.info.bars.size() == [2, 2, 3, 2, 3, 3, 3, 3, 4][k], "stage phase count")
		for j in 3: s.escort(4.0)
		var escorts = s.enemies.filter(func(e): return e.guard and not e.get("pillar", false))
		check.call(escorts.size() >= 12 and escorts.any(func(e): return e.get("rusher", false)), "reinforcement wave and runner")
		for j in b.info.bars.size():
			sum += b.e.max
			check.call(b.bar == j and b.e.h == b.info.bars[j], "distinct HP bar")
			s.damage(b.e, 10000000.0, "normal")
			if j + 1 < b.info.bars.size():
				check.call(b.shield > 1.0 and b.bar == j + 1 and b.e.h == b.e.max, "single break and no overflow")
				s.damage(b.e, 10000000.0, "np")
				s.damage(b.e, 10000000.0, "normal")
				s.collect_dead()
				s.close_encounter()
				check.call(not s.shift and not s.cups and b.e.h == b.e.max and s.impact.end_age < 0.0 and not b.spell, "no rewards, finisher or damage during break")
				s.Boss.turn(s, b.e, 1.2)
				s.Boss.turn(s, b.e, 0.45)
				check.call(b.crossfire and b.e.h == b.e.max, "phase counterattack follows protection")
		check.call(sum == Lib.boss_health(k) and is_equal_approx(s.dealt[s.hero.weapon], sum), "only count effective damage")
		s.collect_dead()
		s.close_encounter()
		s.close_encounter()
		check.call(s.cleared == 1 and s.shift and s.cups - s.orders.total == int(b.info.reward) and Profile.account.cups == old + s.cups, "one boss prize")
		var test = fresh(k)
		test.encounter()
		var f = test.boss
		for j in Crossfire.PLAN[k].size():
			Crossfire.begin(test, f)
			var field = f.crossfire
			test.p.hp = 1000.0
			test.p.inv = 0.0
			test.shots.clear()
			for n in 36: Crossfire.advance(test, f, DT)
			check.call(test.p.hp == 1000.0 and not test.shots and field.zones, "no early damage")
			var anchored = field.zones[0].pos
			for step in 260:
				if not f.crossfire: break
				Crossfire.advance(test, f, DT)
			check.call(not f.crossfire and field.zones[0].pos == anchored, "fixed cast expires")
			check.call(test.shots.size() >= 6 if field.kind == 3 else test.p.hp < 1000.0, "active spell effect")
		var skill_early = s.Boss.spell(k, 0, Vector2.ZERO, Vector2.RIGHT * 178.0, 0)
		var skill_late = s.Boss.spell(k, 0, Vector2.ZERO, Vector2.RIGHT * 178.0, 1)
		check.call(skill_late.skill.windup < skill_early.skill.windup and skill_late.skill.recovery < skill_early.skill.recovery, "escalates after break")
	for hero in 5:
		for oc in range(1, 4):
			var s = fresh(0, hero)
			s.encounter()
			for j in 6: s.gear_slot("prism")
			s.p.np = oc * 100
			s.p.atk = 600
			s.boss.e.pos = Vector2(124, 0)
			s.cast()
			s.aim.a = 0.0
			var e = s.boss.e
			var predicted = s.prediction(e)
			s.cast()
			s.np_tick(1.36)
			check.call(absf(e.max - e.h - predicted) < 0.01 and absf(predicted - e.max * [0.0, 0.48, 0.68, 0.88][oc]) < 0.01, "NP ceiling all strikes and prediction")
			var hp = e.h
			s.damage(e, 1222.0, "np")
			check.call(is_equal_approx(hp, e.h), "late NP effect shares budget")

static func milestones(s, row, n):
	match row.id:
		"kill": s.kill = n
		"elite": s.elite_count = n
		"np": s.casts = n
		"chief": s.cleared = n
		_: s.orders.counters[row.id] = n

static func missions(check):
	var seen = []
	for k in 18:
		var s = Run.new(k % 5, -1, 8693 + 17 * k, k % 3)
		var orders = s.orders
		var before = Profile.account.cups
		var ids = []
		check.call(orders.tasks.size() == 3 and s.cups == 0 and orders.gifts.is_empty(), "three orders from clean state")
		for row in orders.tasks:
			milestones(s, row, row.goal - 1)
			check.call(row.id not in ids, "distinct goals")
			ids.append(row.id)
		orders.tick(s)
		check.call(not orders.gifts and before == Profile.account.cups, "no premature bonus")
		for i in 3:
			var row = orders.tasks[i]
			milestones(s, row, row.goal)
			orders.tick(s)
			orders.tick(s)
			if not row.gift in seen: seen.append(row.gift)
			check.call(row.done and row.value == row.goal and orders.total == i + 1 and s.cups == i + 1 and Profile.account.cups == before + i + 1 and orders.gifts.count(row.gift) == 1, "one trophy per task")
		for gear in ["bike", "rune", "book", "steel", "might", "area"]: s.gear_slot(gear)
		var ref = Run.new(k % 5, -1, 8693 + 17 * k, k % 3)
		for gear in ["bike", "rune", "book", "steel", "might", "area"]: ref.gear_slot(gear)
		var gaps = [s.boost() - ref.boost(), (s.p.speed - ref.p.speed) / s.hero.speed, s.crit_rate() - ref.crit_rate(), s.p.def - ref.p.def, (s.p.charge - ref.p.charge) / s.hero.charge, s.area() - ref.area()]
		for j in 6:
			check.call(absf(gaps[j] - ([0.1, 0.09, 7.0, 0.14, 0.15, 0.1][j] if j in orders.gifts else 0.0)) < 0.0001, "effect survives equipment refresh")
		s.finish("lost")
		s.finish("retreat")
		check.call(Profile.account.cups == before + 3 and not ref.orders.gifts, "settle without duplication")
	check.call(seen.size() == 6 and not Run.new(0, 0, 564).orders.tasks, "all gifts and no drill rewards")
	for i in 3: check.call(Lib.chapter_cups(i) == [6, 9, 14][i], "stage rewards")
	check.call(Catalog.PRICES == [34, 10, 16, 22, 28, 0, 40, 46, 52], "grail prices")
	Profile.account = Profile.blank()
	Profile.account.cups = 9
	check.call(not Profile.recruit(1) and Profile.account.cups == 9, "full first chapter below first purchase")
	Profile.account.cups += 1
	check.call(Profile.recruit(1) and Profile.account.cups == 0, "first recruit threshold")

static func gallery(check):
	var a = Accounts.new()
	var base = "user://qa-039-" + str(Time.get_ticks_usec())
	a.progress_path = base + "-new.json"
	var old = a.blank()
	old.schema = 38
	old.levels.resize(9)
	old.erase("random_show")
	old.auto_show = false
	old.qp = 5988
	old.cups = 69
	old.parts = 2
	old.owned = [0, 1, 2]
	old.levels[0] = 1
	for card in Lib.essences: old.collection[card.id] = 1
	old.collection.ce5_012 = 2
	old.showcase = ["ce5_012", "ce5_034", "ce5_012"]
	var legacy = base + "-old.json"
	check.call(a.write_file(legacy, old), "create isolated old save")
	var old_text = FileAccess.get_file_as_string(legacy)
	a.load_or_inherit([legacy])
	check.call(a.account.cups == 69 and a.account.qp == 5988 and a.account.levels[0] == 1 and a.account.owned == old.owned + [5] and a.account.parts == 2 and a.account.collection == old.collection, "v38 carried forward")
	check.call(a.account.schema == 41 and a.displayed() == old.showcase and not a.account.random_show and a.read_data(a.progress_path).schema == 41, "v38 to v40 manual setup")
	check.call(a.promote(1) and a.displayed()[0] == "ce5_034" and not a.promote(0) and not a.promote(3), "manual rear to front only")
	var manual = a.displayed().duplicate()
	a.read_progress()
	check.call(manual == a.displayed(), "manual swap persists")
	var state = a.rng.state
	a.display_rng.seed = 63923
	var different = {}
	for j in 45:
		var shown = a.displayed()
		var pick = a.draw_display(shown)
		for card in pick: different[card] = true
		check.call(pick.size() == 3 and pick[0] != shown[0] and a.shuffle_display(pick) and a.promote(2) and a.displayed()[0] == pick[2], "rear swap on random group")
	check.call(different.size() > 25 and a.rng.state == state and a.account.cups == 69 and a.account.showcase == manual and a.account.collection == old.collection, "shuffle has separate random stream")
	a.featured = []
	a.read_progress()
	check.call(a.account.random_show and a.displayed().size() == 3 and not a.shuffle_display(manual), "shuffle stores only mode, rejects duplicates")
	check.call(a.arrange(manual) and a.displayed() == manual and not a.account.random_show, "back to manual display")
	var good = a.progress_path
	a.progress_path = base + "-missing/save.json"
	check.call(not a.promote(2) and a.displayed() == manual and not a.shuffle_display(a.draw_display()) and not a.account.random_show, "rollback failed display saves")
	a.no_save = true
	a.account = a.blank()
	check.call(not a.draw_display() and not a.shuffle_display([]), "empty collection")
	a.account.collection["ce5_012"] = 4
	check.call(a.draw_display() == ["ce5_012"], "one unique card")
	a.account.collection["ce5_055"] = 1
	check.call(a.draw_display(["ce5_055"]) == ["ce5_012", "ce5_055"] and not a.shuffle_display(["ce5_066"]), "two unique cards, owned only")
	check.call(FileAccess.get_file_as_string(legacy) == old_text, "v38 unchanged")
	for file in [legacy, good, good + ".bak"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	a.free()

static func records(check):
	var a = Accounts.new()
	a.no_save = true
	var v38 = a.blank()
	v38.schema = 38
	v38.levels.resize(9)
	v38.owned = [0]
	v38.best = 3158
	v38.runs = 31
	v38.qp = 9600
	v38.cups = 12
	v38.materials = {"proof": 51, "fang": 13}
	v38.unlocked = ["first", "boss", "pair", "hundred", "draw"]
	v38.claimed = ["first", "boss", "hundred"]
	v38.erase("topups")
	for id in ["kills", "rushes", "elites", "chiefs"]: v38.erase(id)
	a.account = a.normalize(v38)
	check.call(a.account.kills == 3158 and a.account.rushes == 0 and a.account.chiefs == 0 and a.account.elites == 0 and "run_3000" in a.account.unlocked, "old best credited once with no speculative totals")
	check.call(a.account.topups == v38.claimed and a.stock("proof") == 51 and a.stock("fang") == 13 and a.account.qp == 9600, "no implicit payout")
	var duplicate = a.account.duplicate(true)
	check.call(a.normalize(duplicate) == duplicate and a.can_reward(0) and not a.can_reward(23), "same rewards after normalization")
	a.no_save = false
	a.progress_path = "user://missing-039-test-" + str(Time.get_ticks_usec()) + "/no.json"
	check.call(not a.redeem(range(24)) and a.account == duplicate, "batch rollback includes legacy payments")
	a.no_save = true
	check.call(a.reward(0) and not a.reward(0) and a.stock("proof") == 90 and a.stock("fang") == 21 and a.account.qp == 10200 and a.account.cups == 12, "only the difference and new QP")
	a.account = a.normalize(JSON.parse_string(JSON.stringify(a.account)))
	check.call(not a.reward(0) and a.can_reward(1) and a.can_reward(2), "no repeat of top-ups after reload")
	var gains = a.redeem([1, 2, 2, 10, 23, 999, -1])
	check.call(gains.count == 3 and gains.qp == 2600 and gains.items == {"proof": 157, "fang": 29} and not a.account.topups, "mix old differences and full new payments")
	check.call(Catalog.ACHIEVEMENTS.size() == 24 and Catalog.PREVIOUS_GIFTS.size() == 12, "all 24 achievements")
	var names = {}
	var expected = {}
	var total = 0
	a.account = a.blank()
	for i in Catalog.ACHIEVEMENTS.size():
		var row = Catalog.ACHIEVEMENTS[i]
		check.call(row[0] not in names and row[3] in Lib.by_id and row[5] >= 600 and row[4].size() == 2, "unique achievement and rewards")
		names[row[0]] = true
		if i >= 12:
			var partial = a.blank()
			partial[row[6]] = row[7] - 1
			a.check_records(partial)
			check.call(row[0] not in partial.unlocked, "kill milestone below target")
			partial[row[6]] += 1
			a.check_records(partial)
			a.check_records(partial)
			check.call(partial.unlocked.count(row[0]) == 1, "kill milestone exactly at target")
		for id in row[4]:
			check.call(id in Lib.mats.items and not Lib.mats.items[id].get("pending", false) and row[4][id] > 0, "valid material in each reward")
			expected[id] = expected.get(id, 0) + row[4][id]
		total += row[5]
		a.flag(row[0])
	var claimed = a.redeem(range(24))
	check.call(claimed.count == 24 and a.account.qp == total and a.account.materials == expected and a.account.cups == 0, "all rewards atomic without recruiting shortcuts")
	check.call(not a.redeem(range(24)) and a.account.qp == total and a.account.materials == expected, "no duplicate payments")
	for key in ["kills", "rushes", "elites", "chiefs", "topups"]:
		var corrupted = a.account.duplicate(true)
		corrupted[key] = -1
		check.call(not a.valid(corrupted), "invalid kill stats or claims")
	a.free()
	Profile.account = Profile.blank()
	for j in 2:
		var s = fresh(2)
		s.kill = 2700
		s.elite_count = 31
		s.orders.counters.rush = 128
		s.cleared = 2
		s.finish("lost" if not j else "retreat")
		s.finish("lost")
	check.call(Profile.account.kills == 5400 and Profile.account.best == 2700 and Profile.account.rushes == 256 and Profile.account.elites == 62 and Profile.account.chiefs == 4, "settle failure and retreat once")
	check.call("total_5000" in Profile.account.unlocked and "run_3000" not in Profile.account.unlocked and "rush_250" in Profile.account.unlocked and "elite_50" in Profile.account.unlocked, "single vs career vs specialist kills")
	var progress = Profile.account.duplicate(true)
	var drill = Run.new(1, 0, 681)
	drill.kill = 10000
	drill.finish("retreat")
	check.call(Profile.account == progress, "drill kills excluded")
	Profile.account = Profile.blank()

static func flash_settlement(check):
	Profile.account = Profile.blank()
	for trained in [false, true]:
		if trained: Profile.account.nodes = Catalog.keys_for(1)
		for k in [0, 3, 7, 8]:
			var s = fresh(k, 1)
			s.encounter()
			var e = s.boss.e
			e.pos = s.p.pos + Vector2(96.0, 0.0)
			var other = s.add(2, 0, 13)
			other.pos = Vector2(47.0, -44.0)
			var outside = s.add(2, 0, 13)
			outside.pos = Vector2(-15.0, 100.0)
			s.pot(Vector2(175, 0))
			s.p.np = 100.0
			s.cast()
			s.aim.a = 0.0
			var predicted = s.prediction(e)
			s.cast()
			s.np_tick(0.1)
			check.call(s.p.pos == Vector2(300, 0) and s.np.phase == 0 and not s.kill, "instant traverse before lights")
			s.np_tick(1.249)
			check.call(s.np.phase == 3 and s.casts == 1 and not s.dealt and e.h == e.max and other.h == other.max and not s.jars and not s.boss.bar and not s.kill, "no change before last millisecond")
			for key in ["sakura_dash", "sakura_one", "sakura_two", "sakura_three"]:
				check.call(s.events.count(key) == 1, "one effect cue " + key)
			s.np_tick(0.001)
			check.call(absf(e.max - e.h - predicted) < 0.01 and s.p.pos == Vector2(300.0, 0.0) and s.events.count("sakura_finish") == 1 and s.jars == 1 and outside.h == outside.max and other.h <= 0.0, "single end burst consistent with aim")
			var old = e.max
			e.h = 44.0
			s.p.np = 100.0
			s.cast()
			s.aim.a = PI
			s.cast()
			s.tick(1.349)
			check.call(s.boss.bar == 0 and e.h == 44.0, "no early health break")
			s.tick(0.001)
			check.call(s.boss.bar == 1 and e.max == e.h and e.max != old and s.boss.shield > 0.0 and s.p.pos.length() < 0.01, "ending hit only breaks one bar")
	Profile.account = Profile.blank()

static func cup_recovery(check):
	var path = Profile.progress_path
	var warning = Profile.warning
	var blocked = "user://qa-nonexistent-" + str(Time.get_ticks_usec()) + "/never.json"
	var prior = Profile.account
	Profile.account = Profile.blank()
	for action in 2:
		var s = fresh(0)
		var initial = Profile.account.cups
		Profile.progress_path = blocked
		Profile.no_save = false
		var row = s.orders.tasks[0]
		milestones(s, row, row.goal)
		s.orders.tick(s)
		s.award_cups(2)
		check.call(s.pending_cups == 3 and s.cups == 3 and row.done and s.orders.total == 1 and Profile.account.cups == initial, "one pending payment on temporary save error")
		Profile.no_save = true
		if action:
			s.t += 2.1
			s.orders.tick(s)
			s.orders.tick(s)
			check.call(not s.pending_cups and Profile.account.cups == initial + 3, "partial writes retried once")
		s.finish("retreat")
		check.call(not s.pending_cups and Profile.account.cups == initial + 3, "settlement retries any unpaid cups")
	Profile.progress_path = path
	Profile.warning = warning
	Profile.account = prior

static func bb_prizes(check):
	var profile = Profile.account
	Profile.account = Profile.blank()
	var spec = preload("res://battle/reels.gd")
	var rng = RandomNumberGenerator.new()
	rng.seed = 8027
	var stats = [0, 0, 0]
	var cash_mix = [0, 0, 0]
	var ok = true
	for n in 50000:
		var faces = spec.draw(rng)
		var tier = spec.count(faces)
		stats[tier - 1] += 1
		var blue = spec.draw(rng, true)
		var count = blue.count(spec.CRYSTAL)
		if count != spec.count(blue) or not count: ok = false
		else: cash_mix[count - 1] += 1
	for i in 3:
		var target = spec.ODDS[i] * 500
		check.call(absi(stats[i] - target) < 550 and absi(cash_mix[i] - target) < 550, "BB odds " + str(i))
		for symbol in spec.SYMBOLS:
			var start = spec.angle(i, symbol, 0.0)
			var end = spec.angle(i, symbol, spec.REVEAL)
			check.call(absf(wrapf(start + spec.START[i] * TAU / spec.SYMBOLS, - PI, PI)) < 1e-05 and absf(end + symbol * TAU / spec.SYMBOLS) < 1e-05, "drum alignment " + str(symbol))
	check.call(ok, "every fully upgraded spin shows the right number of crystals")
	print("BB 50k regular ", stats, " / QP ", cash_mix)
	for available in 4:
		var covered = {}
		for serial in 120:
			var s = fresh(0)
			s.rng.seed = 511 + serial
			var ids = [s.hero.weapon, "steel", "ward"]
			for id in ids:
				var goal = 5 if ids.find(id) < available else 6
				for j in 6:
					if s.gear[id] < goal: s.gear_slot(id)
			s.start_wheel()
			var tier = s.roll.tier
			if tier in covered: continue
			covered[tier] = true
			var initial = s.roll.duplicate(true)
			var before = s.gear.duplicate()
			s.start_wheel()
			check.call(s.roll == initial, "double-trigger cannot redraw")
			var elapsed = s.t
			s.events.clear()
			for j in 162: s.tick_reels(DT)
			check.call(s.mode == "spin" and s.t == elapsed and not s.pile_qp and s.gear == before and s.events == ["reel_pull", "reel_left", "reel_mid", "reel_right"], "one lever and three stop cues without early rewards")
			if (available + tier) % 2: s.advance_wheel()
			else: s.tick_reels(0.2)
			var missing = maxi(tier - available, 0)
			var plus = 0
			for id in ids:
				plus += s.gear[id] - before[id]
				check.call(s.gear[id] <= 6, "gear cap")
			check.call(s.mode == "prize" and s.roll.only_qp == (available == 0) and s.pile_qp == [0, 200, 500, 1000][missing] and plus == mini(available, tier), "aggregated QP compensation " + str(available) + "/" + str(tier))
			var sum_qp = s.earned()
			s.reveal()
			s.tick_reels(10.0)
			s.advance_wheel()
			s.advance_wheel()
			check.call(s.mode == "play" and s.chest_count == 1 and s.earned() == sum_qp and s.t == elapsed and s.next_chest > s.t, "claim just once")
			if covered.size() == 3: break
		check.call(covered.size() == 3, "all reel results covered for " + str(available) + " upgrades")
	Profile.account = profile
