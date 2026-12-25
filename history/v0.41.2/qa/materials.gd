extends RefCounted
const Run = preload("res://battle/run.gd")
const Catalog = preload("res://system/catalog.gd")

static func saved_data(check):
	var sample = preload("res://system/profile.gd").new()
	var base = "user://qa-materials-%d-%s" % [OS.get_process_id(), str(Time.get_ticks_usec())]
	var path = base + "-039.json"
	var prior = base + "-033.json"
	var old = {"schema": 33, "qp": 5498, "cups": 13, "levels": [1, 0, 0, 0, 0, 0, 1, 0, 0], "parts": 3, "runs": 4, "best": 3024,
		"proof": 16, "fang": 8, "owned": [0, 2], "stones": [0, 2], "nodes": ["0/0", "0/2", "2/0"], "collection": {"oath": 2},
		"claimed": ["first"], "unlocked": ["first", "talent"], "encounters": 3}
	sample.progress_path = path
	sample.write_file(prior + ".bak", old)
	sample.write_file(prior, {"bad": true})
	sample.load_or_inherit([prior])
	check.call(sample.account.schema == 41 and sample.account.materials == {"proof": 16, "fang": 8}, "v33 -> v41 inventory")
	check.call(sample.account.owned == [0, 2, 5] and sample.account.nodes == old.nodes and sample.account.collection.is_empty() and sample.account.claimed == old.claimed and sample.account.parts == 3, "v33 progression retained")
	check.call(sample.read_data(prior).has("bad") and sample.read_data(prior + ".bak").proof == 16 and sample.read_data(prior + ".bak").collection.oath == 2, "leave v33 intact")
	var saved = sample.account.duplicate(true)
	check.call(not sample.train(0, 3) and saved == sample.account, "one locked prerequisite")
	check.call(not sample.train(0, 1) and sample.account == saved, "old small stock cannot pay new cost")
	for id in Catalog.cost(0, 1): sample.grant(id, Catalog.cost(0, 1)[id])
	check.call(sample.train(0, 1) and sample.stock("proof") == 16 and sample.stock("fang") == 8, "pay two exact amounts")
	sample.grant("gear", Catalog.cost(0, 3).gear + 2)
	check.call(not sample.train(0, 3) and sample.stock("gear") == Catalog.cost(0, 3).gear + 2, "no partial deduction on missing item")
	sample.grant("lantern", Catalog.cost(0, 3).lantern)
	var incomplete = sample.account.duplicate(true)
	check.call(not sample.affordable(0, 3) and not sample.train(0, 3) and sample.account == incomplete, "two items out of three cannot be used")
	sample.grant("crystal", Catalog.cost(0, 3).crystal)
	var copy = sample.account.duplicate(true)
	sample.progress_path = base + "/bad_write"
	check.call(not sample.train(0, 3) and sample.account == copy, "all materials restored on failed save")
	sample.progress_path = path
	check.call(sample.train(0, 3) and not sample.train(0, 3) and sample.stock("gear") == 2 and sample.stock("lantern") == 0 and sample.stock("crystal") == 0, "debit once")
	copy = sample.account.duplicate(true)
	sample.account = sample.blank()
	sample.load_or_inherit([prior])
	check.call(copy == sample.account, "v39 takes precedence over legacy backup")
	for broken in [{"invalid": 1}, {"gear": -3}, {"fang": 0.5}, {"claw": "6"}, {"dust": 1e+16}, null]:
		var trial = copy.duplicate(true)
		trial.materials = broken
		check.call(not sample.valid(trial), "reject invalid materials " + str(broken))
	sample.toggle_test()
	sample.grant("scarab", 7)
	sample.test_reset_tree(0)
	sample.save()
	sample.toggle_test()
	check.call(sample.account == copy and sample.normalize(sample.read_data(path)) == copy, "test account isolated from inventory")
	var imported = base + "-new-036.json"
	var current = base + "-034.json"
	var v34 = copy.duplicate(true)
	v34.schema = 34
	v34.levels.resize(9)
	v34.owned = [0, 2]
	v34.materials = {"crystal": 5, "proof": 12, "fang": 6, "dust": 17, "bone": 22, "scale": 2}
	sample.write_file(current, v34)
	var old_hash = FileAccess.get_sha256(current)
	sample.progress_path = imported
	sample.account = sample.blank()
	sample.load_or_inherit([current, prior])
	check.call(sample.account.schema == 41 and sample.account.materials == v34.materials and sample.account.nodes == v34.nodes, "v34 materials and talents migrate before v33")
	check.call(sample.read_data(current).schema == 34 and FileAccess.get_sha256(current) == old_hash, "old v34 file unchanged")
	sample.account.nodes.erase("2/0")
	sample.grant("root", 1)
	sample.grant("gear", 21)
	var reserve = sample.account.duplicate(true)
	check.call(not sample.affordable(2, 0) and not sample.train(2, 0) and sample.account == reserve, "legacy substitute does not pay for a node")
	for id in Catalog.cost(2, 0): sample.grant(id, Catalog.cost(2, 0)[id])
	check.call(sample.affordable(2, 0) and sample.train(2, 0) and not sample.train(2, 0) and sample.account.materials == reserve.materials, "spend fixed list once without touching unused stock")
	sample.free()
	for file in [path, prior, current, imported]:
		for ext in ["", ".tmp", ".bak"]:
			if FileAccess.file_exists(file + ext): DirAccess.remove_absolute(ProjectSettings.globalize_path(file + ext))

static func sources(check):
	var db = Lib.mats
	var spent = {}
	var seen = {}
	var emblems = preload("res://ui/talent_marks.gd").new()
	var used_marks = {}
	for tree in Catalog.TREES:
		for item in tree:
			var id_mark = item[2]
			var unique = id_mark in emblems.PATHS and id_mark not in used_marks
			check.call(unique, "each talent has an independent outline " + item[0])
			if unique:
				used_marks[id_mark] = true
				var valid = true
				var strokes = emblems.contours(id_mark)
				for stroke in strokes:
					if stroke.size() < 2: valid = false
					for position in stroke:
						if not position.is_finite() or position.length() > 23: valid = false
				check.call(valid and strokes.size() > 0, "outline respects icon limits " + item[0])
			for id in item[3]:
				spent[id] = spent.get(id, 0) + item[3][id]
				check.call(id in db.items and db.locations[id] and item[3][id] > 0, "recipe has live source " + id)
	for hero in Catalog.TREES.size():
		for j in Catalog.TREES[hero].size():
			var cost = Catalog.cost(hero, j)
			var max_stage = [2, 2, 2, 5, 5, 8][j]
			check.call(cost.size() == (2 if j < 3 else 3), "one fixed material list " + Catalog.node_key(hero, j))
			for mat in cost:
				var data = db.items[mat]
				check.call(db.locations[mat].min() <= max_stage, "material farmable by unlock chapter " + mat)
				if j < 3: check.call(data.normal > 0 and data.grade < 2, "early tiers need no elite-only or gold items " + mat)
				elif not data.normal: check.call(cost[mat] == 1, "at most one rare elite item per entry " + mat)
	check.call(db.items.size() == 27 and spent.size() == 25, "27 pixel icons / 25 usable items")
	check.call(db.by_enemy[18] == "root" and db.by_enemy[19] == "crystal", "guardian is distinct from golem")
	check.call(not db.items.has("shell") and not db.by_enemy.has(25), "no event crab or invented sea monster drop")
	var earned = {}
	for a in Catalog.ACHIEVEMENTS:
		if a.size() < 8: continue
		for id in a[4]: earned[id] = earned.get(id, 0) + a[4][id]
	for key in spent:
		if not db.items[key].normal:
			check.call(earned.get(key, 0) >= spent[key], "elite-only requirements available through achievement milestones " + key)
	var grades = [0, 0, 0]
	for key in db.items:
		var m = db.items[key]
		grades[int(m.grade)] += 1
		check.call(Lib.paths.has("materials/" + key + ".png"), "built-in material icon exists " + key)
		if m.get("pending", false):
			check.call(key in ["hair", "lamp"] and not key in spent and not m.ids and not db.examples[key] and not db.locations[key], "pending excluded from combat and costs " + key)
			continue
		check.call(key in spent and db.locations[key].size() <= 5 and db.examples[key], "item useful and visible " + key)
		var planned = 0
		var chapters = []
		if m.grade == 2 and not m.normal:
			for stage in db.locations[key]:
				for event in Lib.route[stage].elite:
					if db.by_enemy.get(int(event[2]), "") == key:
						planned += 1
						if int(stage / 3) not in chapters: chapters.append(int(stage / 3))
			check.call(chapters.size() == 1 and planned in [3, 4, 5], "rare hunting schedule " + key)
			var p = float(m.elite) / 10000.0
			check.call(planned * p >= 0.74 and planned * p <= 1.06 and 1.0 - pow(1.0 - p, planned) > 0.55, "usable gold odds per full hunt " + key)
		var target = [1000, 500, 200][int(m.grade)]
		for kind in ["normal", "elite", "pillars"]:
			var expected = target
			if m.grade == 2 and kind == "elite": expected = {3: 3500, 4: 2500, 5: 1500}.get(planned, 1500)
			if m.get(kind, 0) > 0: check.call(int(m[kind]) == expected, "per-kill tier odds " + key + " / " + kind)
		for id in m.ids:
			check.call(int(id) not in seen and int(id) < Lib.enemies.size(), "unambiguous source " + str(id))
			seen[int(id)] = key
	check.call(grades == [6, 10, 11], "grade split")
	var observed = {}
	for record in Lib.archive:
		if record.has("id"): observed[int(record.id)] = true
	for new_id in range(29, 51):
		check.call(new_id in observed and Lib.paths.has("enemies/mob-%02d.png" % new_id), "new unit art and archive " + str(new_id))
	for new_id in range(29, 32):
		check.call(db.by_enemy[new_id] == "seed" and db.by_enemy[new_id + 19] == "feather", "amazon rank and its drop")
	for idx in Lib.route.size():
		var row = Lib.route[idx]
		for g in [row.light, row.ranged, row.heavy]:
			for id in g:
				var key = db.by_enemy.get(int(id), "")
				check.call(key and db.chance(key, 0) > 0 and idx in db.locations[key], "ordinary enemy " + str(id))
		for e in row.elite:
			var id = int(e[2])
			var key = db.by_enemy.get(id, "")
			check.call((id == 25 and not key) or (key and db.chance(key, int(e[1])) > 0 and idx in db.locations[key]), "elite source " + str(id))
	for entry in Lib.archive:
		var key = db.source(entry)
		if entry.boss >= 0 or int(entry.get("id", 0)) == 25:
			check.call(key == "", "no invented drop " + entry.name)
		else:
			for role in entry.roles:
				check.call(db.chance(key, int(role), entry.get("pillar", false)) > 0, "archive link " + entry.name)
	check.call(db.rate_label(75) == "0.75%" and db.rate_label(4500) == "45%" and db.rate_label(10000) == "100%", "display rates")

static func pickups(check):
	var prev = Profile.account
	Profile.account = Profile.blank()
	var s = Run.new(0, -1, 37)
	s.enemies.clear()
	var e = s.add(0, 0, 0)
	var seed_before = s.rng.state
	var start = 0
	while s.spoils.ground.is_empty() and start < 3000:
		s.spoils.roll(e, s.t)
		start += 1
	check.call(s.spoils.ground.size() == 1 and s.spoils.ground[0].id == "bone" and s.rng.state == seed_before, "actual skeleton roll and independent RNG")
	s.objects_tick(0.016)
	check.call(not s.spoils.bag and s.spoils.ground, "landing time")
	s.t = 0.52
	s.p.pos = s.spoils.ground[0].pos
	s.objects_tick(0.016)
	check.call(s.spoils.bag == {"bone": 1} and not s.spoils.ground and not Profile.stock("bone"), "pickup is pending")
	s.spoils.pickup("bone", s.t)
	check.call(s.spoils.notices.size() == 1 and s.spoils.notices[0].count == 2, "grouped notices")
	var far = {"id": "claw", "pos": s.p.pos + Vector2(605, 0), "at": s.t, "spread": Vector2.ZERO, "pull": false}
	s.spoils.ground.append(far)
	s.t += 1.0
	s.objects_tick(0.016)
	check.call(not far.pull, "far item stays visible")
	s.start_event(3)
	check.call(far.pull, "magnet event")
	for j in 120:
		s.t += 1.0 / 60
		s.objects_tick(1.0 / 60)
	check.call(s.spoils.bag.claw == 1 and not s.spoils.ground, "magnetic pickup")
	far.pos = s.p.pos + Vector2(750, 0)
	far.pull = false
	s.spoils.ground.append(far)
	s.t += 7
	s.objects_tick(0.016)
	check.call(far.pull and far.pos.distance_to(s.p.pos) < 750, "auto attraction")
	s.finish("retreat")
	s.finish("win")
	check.call(Profile.account.runs == 1 and Profile.account.materials == {"bone": 2, "claw": 1}, "retreat credits only picked items once")
	var before = Profile.account.duplicate(true)
	s = Run.new(0, 0, 99)
	for target in s.enemies: target.h = 0
	s.collect_dead()
	s.finish("lost")
	check.call(not s.spoils.rolls and not s.spoils.bag and Profile.account == before, "no drill rewards")
	s = Run.new(0, -1, 891)
	for a in s.enemies:
		a.h = 0
		a.despawn = true
	e = s.add(0)
	e.guard = true
	e.h = 0
	s.collect_dead()
	check.call(not s.spoils.rolls and not s.spoils.ground, "guards and despawns excluded")
	s.sector = 8
	for j in 256:
		s.make_pillar(1)
		s.enemies.back().h = 0
		s.collect_dead()
	var dropped = s.spoils.ground.size()
	print("PILLAR ", s.spoils.rolls, " trials, ", dropped, " picked")
	check.call(s.spoils.rolls == 256 and dropped > 3 and dropped < 64, "pillar rolls are independent, with no cap or guarantee")
	s.encounter()
	check.call(not s.spoils.ground.is_empty() and s.spoils.ground[0].pull, "boss attracts remaining loot")
	s.boss.e.h = 0
	s.close_encounter()
	check.call(not s.spoils.ground and s.spoils.bag.get("dust", 0) == dropped, "bank at sector end")
	s.finish("win")
	s.finish("lost")
	check.call(Profile.stock("dust") == dropped and Profile.stock("proof") == 1 and Profile.stock("fang") == 1, "single full settlement")
	Profile.account = prev

static func new_enemy_drops(check):
	var prev = Profile.account
	Profile.account = Profile.blank()
	var s = Run.new(0, -1, 719)
	var expected = {}
	for record in Lib.archive:
		if record.boss >= 0 or record.get("pillar", false): continue
		var id = int(record.get("id", 0))
		var key = Lib.mats.source(record)
		if not key or expected.has(key): continue
		s.sector = int(record.stage)
		var e = s.add(int(record.roles[0]), 0, id)
		for j in 8000:
			s.spoils.roll(e, s.t)
			if s.spoils.ground: break
		check.call(s.spoils.ground.size() == 1 and s.spoils.ground[0].id == key, "live drop " + key)
		s.spoils.recover()
		expected[key] = 1
	check.call(s.spoils.bag == expected and expected.size() == 25 and not Profile.account.materials, "recover all 25 types into local bag only")
	s.finish("retreat")
	check.call(Profile.account.materials == expected, "all live material IDs commit")
	Profile.account = prev

static func new_enemy_lifecycle(check):
	var prev = Profile.account
	Profile.account = Profile.blank()
	var s = Run.new(0, -1, 1832)
	s.enemies.clear()
	var n = 0
	for entry in Lib.archive:
		var id = int(entry.get("id", 0))
		if id < 29: continue
		s.sector = int(entry.stage)
		s.part = s.sector / 3
		var key = Lib.mats.source(entry)
		var role = int(entry.roles.front())
		var e = s.add(role, 175, id)
		var live = s.enemies.size()
		var deaths = s.deaths.size()
		var boxes = s.chests.size()
		var rolls = s.spoils.rolls
		var old_walk = e.walk
		s.pursue(e, 0.045)
		check.call(e.walk != old_walk or not e.walking, "moves or holds ranged stance " + entry.name)
		e.h = 0
		s.collect_dead()
		s.collect_dead()
		check.call(s.enemies.size() == live - 1 and s.deaths.size() == deaths + 1 and is_equal_approx(s.deaths[-1].life, 0.18), "single dissolve " + entry.name)
		check.call(s.chests.size() == boxes + int(role >= 3) and s.spoils.rolls == rolls + 1, "one roll plus elite chest " + entry.name)
		var count = s.spoils.ground.size()
		for trial in 8000:
			s.spoils.roll(e, s.t)
			if s.spoils.ground.size() > count: break
		check.call(s.spoils.ground.size() == count + 1 and s.spoils.ground.back().id == key, "drop identity " + entry.name)
		n += 1
	check.call(n == 22, "all new combat units covered")
	Profile.account = prev

static func odds_audit(check):
	var spoils = preload("res://battle/spoils.gd").new()
	spoils.rng.seed = 351
	const TRIALS = 50000
	for entry in [[0, 0, 1000], [41, 0, 500], [22, 1, 200], [0, 3, 1000], [19, 4, 500], [2, 3, 2500], [36, 3, 3500], [21, 4, 1500], [22, 3, 1500], [-1, 4, 1000]]:
		var foe = {"id": entry[0], "pillar": entry[0] == -1, "k": entry[1], "pos": Vector2.ZERO, "feet": 66}
		var key = Lib.mats.source(foe)
		var rate = float(entry[2]) * 0.0001
		var before = spoils.rolls
		for k in TRIALS: spoils.roll(foe, 1.0)
		var count = spoils.ground.size()
		var sigma = sqrt(TRIALS * rate * (1.0 - rate))
		check.call(spoils.rolls - before == TRIALS and abs(count - TRIALS * rate) <= 5.0 * sigma, "observed rate " + key)
		print("DROPTEST ", key, " ", entry[1], " ", count, "/", TRIALS)
		spoils.recover()

static func audit(check):
	saved_data(check)
	sources(check)
	pickups(check)
	odds_audit(check)
	new_enemy_drops(check)
	new_enemy_lifecycle(check)
	print("Materials persistence, costs, drops, pickup and settlement audit completed")
