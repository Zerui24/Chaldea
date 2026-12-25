extends RefCounted
const Run = preload("res://battle/run.gd")
const Accounts = preload("res://system/profile.gd")
const Catalog = preload("res://system/catalog.gd")
const DT = 1.0 / 60.0

static func field(k, hero = 0):
	var s = Run.new(hero, -1, 3852, k / 3)
	s.enemies.clear()
	s.pots.clear()
	s.sector = k
	s.entered = [0.0, 180.0, 375.0][k % 3]
	s.t = s.entered
	s.frontier.reset(s)
	s.cd = 0.0
	s.p.face = 1
	return s

static func audit(check: Callable):
	var old = Profile.account
	Profile.account = Profile.blank()
	gates(check)
	draws(check)
	edges(check)
	hazards(check)
	combat(check)
	Profile.account = old
	print("0.38 validation: profile, 88-card collection, ten-pull, 9 frontiers, field hazards, projectiles and impact")

static func gates(check):
	var sample = Accounts.new()
	sample.no_save = true
	for i in Lib.roster.size():
		sample.account = sample.blank()
		if not sample.available(i): sample.account.owned.append(i)
		sample.account.qp = 1200
		check.call(not sample.stone(i) and not sample.vinci_open(), "closed before first chapter " + str(i))
		for stage in range(1, 4):
			sample.account.parts = stage
			if stage == 1:
				check.call(sample.stone(i) and sample.account.qp == 0 and not sample.stone(i), "buy once " + str(i))
			for j in 6:
				if sample.learned(i, j): continue
				var expected = stage >= [1, 1, 1, 2, 2, 3][j]
				var recipe = Catalog.cost(i, j)
				for id in recipe: sample.grant(id, recipe[id])
				var stock = sample.account.materials.duplicate()
				check.call(sample.train(i, j) == expected, "talent gate %d/%d/%d" % [stage, i, j])
				if not expected: check.call(sample.account.materials == stock, "no cost for locked node")
			check.call(sample.account.nodes.size() == [0, 3, 5, 6][stage], "tree size")
			check.call(sample.normalize(sample.account).nodes == sample.account.nodes, "node roundtrip " + str(stage))
	sample.free()

static func draws(check):
	var sample = Accounts.new()
	var path = "user://qa038-" + str(OS.get_process_id()) + "-" + str(Time.get_ticks_usec())
	sample.progress_path = path + ".json"
	var source = sample.blank()
	source.schema = 37
	source.levels.resize(9)
	source.owned = [0]
	source.erase("showcase")
	source.erase("auto_show")
	source.collection = {"ce5_088": 4}
	source.qp = 1234
	source.cups = 110
	sample.write_file(path + ".old", source)
	var original = FileAccess.get_file_as_bytes(path + ".old")
	sample.load_or_inherit([path + ".old"])
	check.call(sample.account.schema == 41 and sample.account.collection == source.collection and sample.account.qp == 1234, "37 to 41")
	check.call(sample.account.auto_show and sample.account.showcase == ["ce5_088"], "legacy display starts with owned prints")
	sample.rng.seed = 742097
	var start = sample.rng.state
	var before = sample.account.duplicate(true)
	sample.progress_path = path + "-absent/failed.json"
	check.call(not sample.recruit_batch(10) and sample.rng.state == start and sample.account == before, "roll back ten on write failure")
	sample.progress_path = path + ".json"
	check.call(not sample.arrange(["ce5_001"]) and not sample.arrange(["ce5_088", "ce5_088", "ce5_088", "ce5_088"]) and sample.account == before, "reject unavailable and fourth slot")
	var totals = source.collection.duplicate()
	var repeated = 0
	for j in 11:
		var results = sample.recruit_batch(10)
		check.call(results.size() == 10 and sample.account.cups == 100 - 10 * j, "ten draw cost")
		for row in results:
			var id = row.id
			var old = totals.get(id, 0)
			check.call(id in Lib.essence_by_id and row.first == (old == 0) and row.quantity == old + 1, "copy count and first appearance " + id)
			totals[id] = old + 1
			if old: repeated += 1
	check.call(repeated > 0 and totals == sample.account.collection, "duplicate credits")
	var loaded = Accounts.new()
	loaded.progress_path = path + ".json"
	loaded.read_progress()
	check.call(loaded.account.collection == totals and loaded.account.cups == 0 and loaded.account.qp == 1234, "saved collection")
	var automatic = sample.account.showcase.duplicate()
	check.call(automatic.size() == 3 and automatic == loaded.account.showcase and automatic[0] == "ce5_088", "first three distinct prints")
	var manual = [automatic[1], automatic[0], automatic[0]]
	sample.progress_path = path + "-absent/failed.json"
	check.call(not sample.arrange(manual) and sample.account.showcase == automatic and sample.account.auto_show, "rollback failed display save")
	sample.progress_path = path + ".json"
	check.call(sample.arrange(manual), "set two copies")
	loaded.read_progress()
	check.call(loaded.account.showcase == manual and not loaded.account.auto_show and loaded.account.collection == totals, "manual order persisted")
	loaded.toggle_test()
	loaded.arrange([])
	loaded.toggle_test()
	check.call(loaded.account.showcase == manual, "test display isolated")
	var damaged = sample.account.duplicate(true)
	damaged.showcase = ["old", 42, "ce5_088", null, "ce5_088"]
	check.call(sample.normalize(damaged).showcase == ["ce5_088", "ce5_088"], "skip bad cosmetic values")
	check.call(sample.arrange([]), "restore default card back")
	loaded.read_progress()
	check.call(not loaded.account.showcase and not loaded.account.auto_show, "manual empty persists")
	loaded.free()
	check.call(FileAccess.get_file_as_bytes(path + ".old") == original, "previous save unaffected")
	check.call(not sample.recruit_batch(10) and not sample.recruit_batch(0) and not sample.recruit_batch(-1), "reject insufficient and invalid")
	sample.free()
	for suffix in [".old", ".json", ".json.bak", ".json.tmp"]:
		var absolute = ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(absolute): DirAccess.remove_absolute(absolute)

static func edges(check):
	for k in 9:
		var s = field(k)
		s.origin = Vector2(97, -178)
		for side in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			var limit = s.origin + side * s.frontier.half
			s.p.pos = limit
			s.tick(DT, side)
			check.call(s.p.pos.is_equal_approx(limit), "map clamp " + str(k))
			for angle in 8:
				var pos = s.frontier.place(s, Vector2.from_angle(angle * PI / 4) * 605.0)
				check.call(pos.distance_to(s.p.pos) > 570.0 and pos.is_equal_approx(s.frontier.clip(s, pos)), "reflect spawns")
			s.pot(limit + side * 100.0)
			check.call(s.pots[-1].pos.is_equal_approx(s.frontier.clip(s, s.pots[-1].pos)), "pot inside")
		s.encounter()
		check.call(s.boss.e.pos.is_equal_approx(s.frontier.clip(s, s.boss.e.pos)) and s.boss.e.pos.distance_to(s.p.pos) > 280.0, "boss inside")
		check.call(not s.frontier.active, "field suspended during boss")
		for e in s.enemies:
			if e.has("pillar"): check.call(e.pos.is_equal_approx(s.frontier.clip(s, e.pos)), "pillar inside")
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var temple = field(8)
		temple.p.pos = corner * temple.frontier.half
		temple.encounter()
		var pillars = temple.enemies.filter(func(e): return e.get("pillar", false))
		check.call(pillars.size() == 2 and pillars[0].pos.distance_to(pillars[1].pos) >= 155.0, "corner pillar separation")
		for e in pillars:
			check.call(e.pos.distance_to(temple.boss.e.pos) >= 155.0 and e.pos.distance_to(temple.p.pos) > 280.0, "pillar clear of player and boss")
		temple.p.pos *= -1.0
		for e in pillars: temple.pillar_turn(e, DT)
		check.call(pillars[0].pos.distance_to(pillars[1].pos) >= 155.0, "relocated pillar separation")
	var drill = Run.new(0, 0, 222, 0)
	check.call(drill.frontier.clip(drill, Vector2(1900.0, 1900.0)) == Vector2(1900.0, 1900.0), "free laboratory")
	var wave = field(0)
	wave.p.pos.x = wave.frontier.half.x - 4.0
	wave.field.fire(wave, "trace", wave.p.pos, 0.0, 0.2, 2.0, 410.0, {"left": 100})
	var b = wave.field.missiles[0]
	wave.field.fly(wave, b, DT)
	check.call(cos(b.a) < 0.0 and b.pos.x <= wave.frontier.half.x, "projectile bounces at border")

static func hazards(check):
	for i in 9:
		var s = field(i)
		var f = s.frontier
		s.t += 12.0
		f.tick(s, DT)
		check.call(not f.active.is_empty() and f.map_id == i, "field event starts " + str(i))
		var ev = f.active
		var health = s.p.hp
		s.t = ev.hit - 0.003
		f.tick(s, DT)
		check.call(s.p.hp == health, "no damage during warning " + str(i))
		s.mode = "pause"
		var was = s.t
		s.tick(0.3, Vector2.RIGHT)
		check.call(s.t == was and s.p.pos.is_zero_approx(), "hazard on hold")
		s.mode = "play"
		s.t = ev.hit + 0.01
		f.tick(s, DT)
		match i:
			0, 1, 6, 8: check.call(s.p.hp < health, "field damage " + str(i))
			2:
				check.call(s.enemies.size() >= 6, "phalanx")
				for e in s.enemies: check.call(e.has("march") and absf(e.pos.y - ev.gap) > 80.0, "clear passage")
			3:
				s.t = ev.hit + 1.0
				var e = s.add(0, 0)
				var v = f.tide(s)
				f.tick(s, 0.1)
				check.call(v.length() > 75.0 and e.pos.dot(v) > 0.0, "tidal current")
			4: check.call(ev.pos.distance_to(s.p.pos) < 245.0, "reachable lantern")
			5:
				s.p.pos = ev.pos
				var e = s.add(0, 0)
				for frame in 88:
					s.t += DT
					f.tick(s, DT)
				check.call(ev.captured and e.h <= 0 and ev.spots.size() == 7, "artillery capture")
			7:
				s.loot.append({"pos": f.half})
				s.t = ev.until - 0.001
				f.update_border(s)
				check.call(f.half.x < 1230.0 and f.half.y < 755.0 and f.clip(s, s.loot[0].pos) == s.loot[0].pos, "black mud carries loot")
		s.t = ev.until + 0.05
		f.tick(s, DT)
		check.call(not f.active, "event ends " + str(i))
	for k in [0, 1, 6, 8]:
		var s = field(k)
		var hp = s.p.hp
		s.frontier.signal_event(s)
		var ev = s.frontier.active
		if k in [0, 1]: s.p.pos = Vector2(0, -255)
		elif k == 6: s.p.pos = ev.pos
		else: ev.pillar.h = 0.0
		s.t = ev.hit + 0.03
		s.frontier.tick(s, DT)
		check.call(s.p.hp == hp, "evade or interrupt " + str(k))

static func combat(check):
	check.call(not Lib.by_id.has("dagger") and Lib.by_id.has("lily") and Lib.recipes["lily"][0] == "steel", "lily replaces removed sword")
	for card in Lib.items:
		var s = field(0, 1 if card.id == "oath" else 0)
		var key = card.id
		for j in 6:
			if s.gear[key] < 6: s.gear_slot(key)
		check.call(s.gear[key] == 6 and s.potency[key] == 8 and not s.gear_slot(key) and card.desc.size() == 6, "six levels " + key)
	for level in range(7):
		var extra = [0, 1, 1, 2, 2, 3, 3][level]
		for k in ["trace", "bounce", "dart", "wings", "storm", "oath", "gate", "katana", "chain", "keys", "gun", "twins", "okita"]:
			var s = field(0, 1 if k in ["okita", "oath"] else 0)
			for j in level: s.gear_slot("vinci")
			if k != "okita": s.gear_slot(k)
			var e = s.add(0, 0)
			e.h = 100000.0
			e.pos = Vector2(109.0, 0)
			var count = 0
			var basic = 1
			match k:
				"okita":
					s.main_hand.start(s)
					s.main_hand.strike(s, s.attack)
					for spark in s.effects:
						if spark.kind == "weapon" and spark.shape in ["extra", "wave"]: count += 1
				"katana":
					s.gear_fx.stab(s)
					count = s.gear_fx.stabs.size() + 1
					basic = 3
				"twins":
					s.primary.twins(s, 0.155)
					count = s.primary.paired.blades.size()
					basic = 2
				"oath":
					s.fused.oath = true
					s.field.echo(s, k, s.p.pos)
					count = s.field.missiles.size()
				"chain":
					s.gear_fx.chains_tick(s)
					count = s.gear_fx.chains.size()
				"keys":
					s.gear_fx.black_keys(s)
					count = s.gear_fx.keys.size()
					basic = 2
				"gun":
					s.gear_fx.bullets_tick(s)
					count = s.gear_fx.bullets.size()
					basic = 5
				"gate":
					s.field.marks = [{"pos": Vector2(0.0, 44.0), "at": s.t, "skin": 1}]
					s.field.gates(s, 0.14)
					count = s.field.missiles.size()
				_:
					s.field.cast(s, k, e)
					if k in ["wings", "dart"]: basic = 2
					count = s.field.delayed.size() if k in ["wings", "storm"] else s.field.missiles.size()
			check.call(s.volley() == extra and count == basic + extra, "%s adds projectiles at %d" % ([k, level]))
	var run = field(0)
	run.gear_slot("lily")
	var near = run.add(0, 0)
	var far = run.add(0, 0)
	far.pos = Vector2(120.0, 0.0)
	near.pos = Vector2(55.0, 0.0)
	near.h = 1000.0
	run.gear_fx.lily(run)
	var left = near.h
	run.gear_fx.lily(run)
	check.call(near.h < 1000 and near.h == left and far.h == far.max and near.recoil.length() > 0, "lily enter and cooldown")
	run.t += run.interval("lily") + 0.01
	run.gear_fx.lily(run)
	check.call(near.h < left, "lily continuous damage")
	run.fused.lily = true
	run.shots = [{"pos": near.pos, "bolt": false}, {"pos": near.pos, "bolt": true}]
	run.gear_fx.lily(run)
	check.call(run.shots.size() == 1 and run.shots[0].bolt, "garden cancels normal rounds")
	for key in run.impact.PUSH:
		near.recoil = Vector2.ZERO
		run.impact.force(run, near, key, false)
		check.call(near.recoil.length() > 0.0, "push source " + key)
	check.call(run.impact.PUSH.oath > run.impact.PUSH.gun and run.impact.PUSH.katana > run.impact.PUSH.twins, "higher melee impulse")
	run.impact.contact(run, near, "oath", true)
	check.call(run.impact.stop > 0.03 and near.flare_until > 0.0 and not run.impact.sparks.is_empty(), "critical feedback")
	run.encounter()
	run.boss.bar = run.boss.info.bars.size() - 1
	run.boss.e.h = 1.0
	run.damage(run.boss.e, 10.0, "np")
	check.call(run.impact.end_age == 0.0 and run.impact.presentation_dt(DT) < DT, "finishing hit")
	for j in 59: run.impact.presentation_dt(DT)
	check.call(run.impact.end_age < 0.0 and is_equal_approx(run.impact.scale, 1.0), "finishing zoom resets")
