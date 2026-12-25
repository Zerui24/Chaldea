extends RefCounted
const Run = preload("res://battle/run.gd")
const Catalog = preload("res://system/catalog.gd")
const DT = 1.0 / 60

static func practice(hero = 0):
	var s = Run.new(hero, -1, 501)
	s.enemies.clear()
	s.pots.clear()
	var e = s.add(3)
	e.pos = Vector2(71, 0)
	e.h = 100000.0
	e.max = e.h
	s.p.crit = 0
	return s

static func profile_checks(check: Callable):
	var pr = preload("res://system/profile.gd").new()
	pr.progress_path = "user://unavailable-%s/account.json" % str(Time.get_ticks_usec())
	pr.account.cups = 248
	pr.account.qp = 10900
	var copy = pr.account.duplicate(true)
	check.call(not pr.recruit(1) and pr.account == copy, "rollback: recruitment")
	check.call(pr.recruit_card() == "" and pr.account == copy, "rollback: draw")
	pr.no_save = true
	check.call(not pr.stone(0) and not pr.playable(1) and not pr.reward(0), "lock before clear")
	check.call(pr.account.owned == [5] and not pr.recruit(5), "only Mash at launch")
	for i in Catalog.SHOP_IDS:
		check.call(pr.recruit(i) and not pr.recruit(i), "recruit once " + str(i))
	check.call(pr.account.cups == 0 and not pr.recruit_card() and not pr.recruit(0), "currency cap")
	pr.account.parts = 3
	pr.no_save = false
	check.call(not pr.stone(0) and not pr.account.stones, "rollback: stone")
	pr.no_save = true
	for i in 9: check.call(pr.stone(i) and not pr.stone(i), "stone once " + str(i))
	check.call(not pr.train(0, 0) and not pr.train(0, 5), "material check")
	for tree in Catalog.TREES:
		for talent in tree:
			for id in talent[3]: pr.grant(id, talent[3][id])
	check.call(not pr.train(0, 5) and not pr.train(0, 2), "talent requires parents")
	pr.no_save = false
	copy = pr.account.duplicate(true)
	check.call(not pr.train(0, 0) and pr.account == copy, "rollback: talent")
	pr.no_save = true
	for i in 9:
		for j in Catalog.TREES[i].size():
			check.call(pr.train(i, j) and not pr.train(i, j), "training once %d.%d" % [i, j])
	check.call(pr.account.materials.is_empty() and pr.account.qp == 100, "material totals")
	check.call(pr.reward(11) and not pr.reward(11), "claim training")
	pr.account.cups = 600
	pr.rng.seed = 397
	for k in 600: pr.recruit_card()
	var count = 0
	for n in pr.account.collection.values(): count += n
	check.call(pr.account.cups == 0 and pr.account.collection.size() == 88 and count == 600, "88 five-star cards and duplicates")
	var data = JSON.parse_string(JSON.stringify(pr.account))
	var loaded = pr.normalize(data)
	if loaded != pr.account:
		for k in loaded:
			if pr.account[k] != loaded[k]: print("Inconsistent property ", k)
	check.call(pr.valid(data) and loaded == pr.account, "full v40 JSON round trip")
	copy = pr.account.duplicate(true)
	pr.toggle_test()
	pr.test_reset_tree(0)
	pr.account.qp = 0
	check.call(not pr.learned(0, 5) and not pr.restore(copy) and pr.testing, "sandbox isolation")
	pr.toggle_test()
	check.call(pr.account == copy, "sandbox restoration")
	data.nodes = ["0/5", "3/0"]
	data.claimed = ["boss", "first", "talent"]
	var filtered = pr.normalize(data)
	check.call(filtered.nodes == ["3/0"] and filtered.claimed == ["talent"], "remove invalid nodes and medals")
	for key in ["parts", "proof", "fang", "materials", "encounters", "collection", "nodes", "owned", "stones", "unlocked"]:
		var invalid = copy.duplicate(true)
		invalid[key] = [null]
		check.call(not pr.valid(invalid), "reject invalid " + key)
	pr.free()

static func chapters(check: Callable):
	Profile.account = Profile.blank()
	var expired = Run.new(0, -1, 904, 0)
	expired.t = 599.99
	expired.encounter()
	expired.p.np = 100
	expired.cast()
	expired.cast()
	expired.tick(DT)
	expired.tick(DT)
	check.call(expired.outcome == "timeout" and is_equal_approx(expired.story(), 600.0) and not Profile.playable(1), "time cap during NP")
	for part in 3:
		var s = Run.new(0, -1, 909 + part, part)
		check.call(Profile.playable(part) and not Profile.playable(part + 1) and Profile.vinci_open() == (part > 0), "part lock " + str(part))
		var encountered = []
		for n in 3:
			check.call(s.sector == part * 3 + n and s.sector_end() == [150, 340, 525][n], "chapter route " + str(s.sector))
			s.t = s.event_time + 0.001
			s.check_event()
			check.call(not s.event_info.id in encountered and s.event_count == n + 1, "events without replacement")
			encountered.append(s.event_info.id)
			s.encounter()
			if s.sector == 8:
				check.call(s.enemies.size() == 3 and s.enemies[1].pillar and s.enemies[2].pillar, "2 pillars vs Goetia")
				var pillar = s.enemies[1]
				s.pillar_turn(pillar, 2)
				check.call(s.shots.size() == 3, "pillar fire")
				pillar.h = 0
				s.collect_dead()
				s.escort(13.1)
				check.call(s.enemies.filter(func(e): return e.get("pillar", false)).size() == 2 and s.enemies.size() > 3 and s.pillars_down == 1, "pillar respawn with escorts")
			s.boss.e.h = 0
			s.close_encounter()
			for j in 143:
				if s.shift: s.transition(DT)
		check.call(s.outcome == "win" and s.cleared == 3 and Profile.account.parts == part + 1, "part unlock " + str(part))
		var before = Profile.account.duplicate(true)
		s.finish("win")
		check.call(Profile.account == before, "conclude once")
	check.call(Profile.vinci_open() and "column" in Profile.account.unlocked and "encounter" in Profile.account.unlocked, "post-game access")
	Profile.account = Profile.blank()
	var s = practice()
	s.loot = [{"pos": Vector2.ZERO, "val": 4, "pull": false}]
	s.start_event(0)
	s.objects_tick(DT)
	check.call(s.xp == 8, "XP event")
	s.start_event(1)
	s.enemies.back().h = 0
	s.collect_dead()
	check.call(s.chests and s.chests[0].pull and s.spoils.bag.get("fang") == 1, "guest event")
	s.p.hp = 5
	s.start_event(2)
	check.call(s.spoils.bag.get("proof") == 2 and s.p.hp > 5, "supply event")
	s.start_event(3)
	check.call(s.p.np == 50 and s.loot.front().pull, "collection event")
	s.start_event(4)
	var small = s.troop()
	s.check_event()
	check.call(small.frozen_until >= 7 and not s.enemies[0].frozen_until, "freeze event")
	Profile.account = Profile.blank()

static func links(check: Callable):
	for i in Catalog.PAIRS.size():
		var pair = Catalog.PAIRS[i]
		var test = practice(1 if i == 0 else 0)
		test.gear_slot(pair[0])
		test.gear_slot(pair[1])
		check.call(test.linked(i) and test.pairs.size() == 1 and not test.fused, "automatic link " + pair[2])
	var s = practice()
	var e = s.enemies[0]
	s.gear_slot("might")
	var cycle = s.begin(e, s.hero.weapon, 1.0)
	for j in 3: s.talents.contact(s, cycle, e)
	check.call(s.p.np == 2, "one bonus per swing")
	s.gear_slot("twins")
	for j in 6: s.gear_slot("ward")
	check.call(s.petals == 7 and s.petal_cap() == 7, "7 petals")
	s.hurt(20)
	s.hurt(20)
	check.call(s.petals == 6 and s.p.hp == s.p.max and e.h < e.max, "i-frames + retaliation")
	s.t = s.ward_at - 0.01
	s.replenish()
	check.call(s.petals == 6, "petal cooldown")
	s.t += 0.02
	s.replenish()
	check.call(s.petals == 7, "petal restoration")
	s = practice(3)
	e = s.enemies[0]
	s.gear_slot("forge")
	for j in 2:
		s.main_hand.start(s)
		s.main_hand.strike(s, s.attack)
	check.call(e.burn.get("left", 0) == 6, "banner ignition")
	s = practice()
	e = s.enemies[0]
	s.gear_slot("prism")
	check.call(s.p.np == 50 and s.np_cap() == 125, "first Kaleidoscope")
	for j in 4: s.gear_slot("prism")
	s.grant_np(300)
	s.cast()
	check.call(s.aim.oc == 1 and s.p.np == 275, "pre-max NP storage")
	s.cancel_aim()
	s.gear_slot("prism")
	s.gear_slot("grail")
	s.grant_np(25)
	s.cast()
	var predicted = s.prediction(e)
	check.call(s.aim.oc == 3 and s.p.np == 300, "OC3")
	s.cast()
	for j in 81: s.tick(DT)
	check.call(not s.np and s.p.np == 20 and abs(e.max - e.h - predicted) < 0.01, "OC damage and NP refund")
	s = practice()
	e = s.enemies[0]
	s.gear_slot("flower")
	s.gear_slot("rune")
	s.p.hp -= 20
	s.p.crit = 100
	for j in 4: s.damage(e, 1.0, "normal")
	check.call(s.p.max - s.p.hp == 19, "crit heal shared cooldown")
	s = practice()
	e = s.enemies[0]
	s.gear_slot("gate")
	s.gear_slot("break")
	s.fused["break"] = true
	s.talents.advance(s)
	check.call(s.rifts.size() == 1 and e.broken_until >= 4, "rift break")
	var hp = e.h
	s.t = 2.01
	s.talents.advance(s)
	check.call(s.field.marks.size() == 1 and e.h < hp and s.rifts.is_empty(), "collapse with golden gate")
	for i in 5:
		Profile.account.nodes = Catalog.keys_for(i)
		s = practice(i)
		e = s.enemies[0]
		s.shots = [{"pos": Vector2(80, 4)}, {"pos": Vector2(-40, 0)}]
		var mob = s.troop()
		mob.pos = Vector2(85, 0)
		for k in 3:
			cycle = s.begin(e, s.hero.weapon, 0.67)
			s.talents.contact(s, cycle, e)
			s.talents.contact(s, cycle, e)
			if k < 2: check.call(s.charge_step == k + 1, "one talent tick per cycle")
		match i:
			0:
				check.call(s.p.np == 8 and s.shots.size() == 1 and s.effects.size() == 3, "Saber three cutting winds")
				s.talents.after_np(s)
				s.hurt(200)
				check.call(s.wind_left == 3 and not s.sanctuary and s.p.hp == s.p.max, "Saber release & shield")
				for j in 3: s.talents.contact(s, s.begin(e, s.hero.weapon, 1), e)
				check.call(s.wind_left == 0 and s.charge_step == 0 and s.p.np == 32, "Saber 3 empowered swings")
			1: check.call(mob.frozen_until > 0, "Okita freeze")
			2: check.call(e.h < e.max, "EMIYA cross")
			3: check.call(e.burn.get("brand", false), "Jalter flame")
			4: check.call(s.shots.size() == 1 and s.shots[0].pos.x < 0, "Nobu clears incoming projectiles")
	Profile.account = Profile.blank()

static func fusions(check: Callable):
	for id in Lib.groups[0]:
		var s = practice(1 if id == "oath" else 0)
		var e = s.enemies[0]
		var mate = Lib.recipes[id][0]
		for n in 6: s.gear_slot(id)
		for n in 3: s.gear_slot(mate)
		s.t = 150.0
		check.call(not s.fusions(), "support lv4 needed " + id)
		s.gear_slot(mate)
		s.t = 149.9
		check.call(not s.fusions(), "fusion locked early " + id)
		s.t = 150.0
		s.p.crit = 0
		var before = s.damage(e, 1.0, id)
		s.mode = "prize"
		s.advance_wheel()
		s.fuse(0)
		var after = s.damage(e, 1.0, id)
		check.call(s.fused.has(id) and after >= before * 1.3199, "fusion bonus " + id)
		s.fused["dummy"] = true
		s.t = 555.0
		check.call(not s.fusions(), "2-fusion limit " + id)

static func audit(check: Callable):
	profile_checks(check)
	chapters(check)
	links(check)
	fusions(check)
	print("v0.33 campaign, economy, events, talents, combat, fusion and gallery audit completed")
