extends RefCounted

const Run = preload("res://battle/run.gd")
const Accounts = preload("res://system/profile.gd")
const Catalog = preload("res://system/catalog.gd")
const DT = 1.0 / 60.0

static func audit(check):
	var account = Profile.account
	var numbers = Profile.prefs.numbers
	Profile.prefs.numbers = false
	inheritance(check)
	animations(check)
	for i in Lib.roster.size():
		equipment(i, check)
		strokes(i, check)
		ultimate(i, check)
	shield(check)
	talents(check)
	Profile.prefs.numbers = numbers
	Profile.account = account
	print("0.40 roster, atlases, timelines, slots, fusions, charge limits, talents, shop and saved progress checked")

static func inheritance(check):
	var sample = Accounts.new()
	var name = "user://test-040-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var old_path = name + "-039.json"
	sample.progress_path = name + "-040.json"
	var first = sample.blank()
	check.call(first.owned == [5] and sample.prefs.hero == 5 and Catalog.STARTER == 5 and Lib.roster[5].id == "mash", "starter without preferences")
	check.call(Catalog.SHOP_IDS == [1, 2, 3, 4, 0, 6, 7, 8] and sample.normalize(first).owned == [5], "empty 040 has only Mash")
	check.call(not sample.recruit(-1) and not sample.recruit(5) and not sample.recruit(9), "invalid merchant IDs")
	var old = sample.blank()
	old.schema = 39
	old.levels.resize(9)
	old.owned = [0, 3, 1, 2, 4]
	old.stones = [0, 1, 3]
	old.nodes = Catalog.keys_for(0) + ["1/0", "3/0"]
	old.qp = 89378
	old.cups = 81
	old.parts = 3
	old.best = 3000
	old.kills = 9346
	old.elites = 51
	old.chiefs = 30
	old.levels[0] = 2
	old.materials = {"proof": 93, "bone": 6, "scarab": 3}
	old.unlocked = ["boss_30", "elite_50", "run_1500", "run_3000"]
	old.claimed = old.unlocked.duplicate()
	old.collection = {"ce5_001": 7, "ce5_019": 1, "ce5_088": 3}
	old.auto_show = false
	old.showcase = ["ce5_019", "ce5_001", "ce5_088"]
	sample.write_file(old_path, old)
	var previous = FileAccess.get_sha256(old_path)
	sample.load_or_inherit([old_path])
	var d = sample.account
	check.call(d.schema == 41 and d.owned == old.owned + [5] and d.stones == old.stones and d.nodes == old.nodes, "v39 to v41 keeps each owned hero, stone and node")
	check.call(d.levels == old.levels + [0, 0, 0, 0, 0, 0], "old upgrades and new zero levels")
	for key in ["qp", "cups", "parts", "best", "kills", "elites", "chiefs", "claimed", "collection", "auto_show", "showcase"]:
		check.call(old[key] == d[key], "legacy field " + key)
	check.call(d.materials == {"proof": 93, "bone": 6, "scarab": 5, "tear": 1, "horn": 2, "root": 2}, "v39 grants only the elite material difference")
	var kept = d.duplicate(true)
	sample.account = sample.blank()
	sample.load_or_inherit([old_path])
	check.call(kept == sample.account and FileAccess.get_sha256(old_path) == previous, "v39 file untouched and difference credited just once")
	sample.account = sample.blank()
	sample.account.cups = 33
	check.call(not sample.recruit(0) and sample.account.cups == 33 and not sample.available(0), "Saber cannot be deployed or purchased below price")
	sample.account.cups = 34
	check.call(sample.recruit(0) and sample.account.cups == 0 and not sample.recruit(0) and sample.account.owned == [5, 0], "buy Saber once")
	sample.account = sample.blank()
	sample.read_progress()
	check.call(sample.account.owned == [5, 0] and sample.account.cups == 0, "Saber persists after restart")
	sample.toggle_test()
	check.call(sample.account.owned == range(9), "temporary account all nine")
	sample.toggle_test()
	check.call(sample.account.owned == [5, 0], "sandbox cannot unlock the rest")
	sample.account = sample.blank()
	sample.account.cups = Catalog.PRICES.reduce(func(a, b): return a + b, 0)
	for i in Catalog.SHOP_IDS:
		var before = sample.account.cups
		check.call(sample.recruit(i) and sample.account.cups == before - Catalog.PRICES[i] and not sample.recruit(i), "shop price and no repeat " + str(i))
		var after = sample.account.duplicate(true)
		sample.account = sample.blank()
		sample.read_progress()
		check.call(sample.account == after and sample.available(i), "permanent unlock " + str(i))
	check.call(sample.account.cups == 0 and sample.account.owned == [5] + Catalog.SHOP_IDS, "all eight purchased")
	var latest = sample.progress_path
	sample.free()
	for tmp in [old_path, latest]:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(tmp + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp + suffix))

static func animations(check):
	check.call(Lib.forms.size() == 41 and Lib.weapons.types.size() == 9 and Lib.weapons.masters.size() == 9, "41 clips, independent weapons, new staff rig")
	var frames = 0
	var pages = {}
	for key in Lib.forms:
		var clip = Lib.forms[key]
		frames += int(clip.frames)
		for layer in ["actor", "front", "back"]:
			if not clip.has(layer): continue
			var bank = clip[layer]
			var valid = bank.frames.size() == clip.frames and bank.pages.size() > 0 and bank.scale >= 1
			for file in bank.pages:
				valid = valid and Lib.paths.get(file) == ("sweep" if clip.id == "lancelot" else "actions")
				pages[file] = true
			for rect in bank.frames:
				if rect == null and layer != "actor": continue
				valid = valid and rect != null and rect.size() == 7 and rect[0] >= 0 and rect[0] < bank.pages.size() and rect[1] >= 0 and rect[2] >= 0 and rect[3] > 0 and rect[4] > 0
			check.call(valid, "sheet bank " + key + "/" + layer)
	check.call(frames == 3344 and pages.size() == 89 and Lib.paths.has("combat/lance_gear.png"), "complete sheet coverage including stills and icons")
	for hero in Lib.roster:
		var id = hero.id
		for action in ["idle", "walk", "np"]:
			var clip = Lib.forms[id + "_" + action]
			check.call(clip.loop == (action != "np") and (action != "np" or roundi(hero.np_time * 60.0) == clip.frames), id + " timeline " + action)
		for suffix in ["_portrait.png", "_stand.png"]:
			check.call(Lib.paths.get("combat/" + ("lance" if id == "lancelot" else id) + suffix) == ("sweep" if id == "lancelot" else "actions"), id + " " + suffix)
		check.call(hero.weapon in Lib.weapons.masters and Lib.paths.get("equipment/" + Lib.weapons.masters[hero.weapon].icon + ".png") == ("sweep" if id == "lancelot" else "actions"), id + " icon")
		check.call(Lib.motions[id].size() == hero.moves.size() and hero.order.min() >= 0 and hero.order.max() < hero.moves.size(), id + " order")
	check.call(Lib.forms.has("mash_guard") and Lib.forms.has("saber_np") and Lib.forms.saber_np.has("front"), "guard and blade light")

static func run_for(i, full = false):
	Profile.account = Profile.blank()
	if full:
		Profile.account.owned = range(9)
		Profile.account.stones = range(9)
		Profile.account.parts = 3
		Profile.account.nodes = Catalog.keys_for(i)
	var s = Run.new(i, -1, 4000 + i)
	s.clear_rounds()
	s.skill.audit = {}
	s.pots.clear()
	s.t = 7.0
	s.p.crit = 0.0
	s.p.atk = 22.0
	s.cd = 0.0
	return s

static func target(s, pos = Vector2(-68, 0), k = 0):
	var e = s.add(k, 0)
	e.pos = pos
	e.v = 0.0
	e.max = 1000000.0
	e.h = e.max
	return e

static func equipment(i, check):
	var s = run_for(i)
	var item = s.hero.weapon
	var companion = Lib.recipes[item][0]
	for j in 3:
		var pair = Catalog.PAIRS[j]
		var expect = pair[2] if i in [[0, 7], [2, 8], [3]][j] else ""
		check.call(Catalog.pair_label(pair[1], s.gear, s.hero) == expect, "primary resonance hint " + s.hero.id + "/" + pair[1])
	for key in Lib.weapons.masters:
		check.call((key == item) == s.gear.has(key) and (key == item) == s.can_offer(key), "no foreign primary " + key + " / " + s.hero.id)
	var upgrades = 0
	for j in 5:
		if s.gear_slot(item): upgrades += 1
	check.call(not s.gear_slot(item) and s.potency[item] == 8 and s.weapon_slot == item and s.slots[0].is_empty() and s.offense() == [item], "one master slot " + item)
	for j in 3:
		if s.gear_slot(companion): upgrades += 1
	s.t = 150.0
	check.call(not s.fusions(), "master requires level 4 partner")
	if s.gear_slot(companion): upgrades += 1
	s.claim = s.fusions()
	s.mode = "fusion"
	check.call(s.claim == [item], "valid recipe " + item)
	s.fuse(0)
	s.t = 326.0
	check.call(s.evolved(item) and not s.fusions(), "no double fusion " + item)
	for type in 2:
		for id in Lib.groups[type]:
			if id == "revive": continue
			while s.can_offer(id):
				if not s.gear_slot(id): break
				upgrades += 1
		check.call(s.slots[type].size() == 5, "five slots " + str(type))
	check.call(upgrades == 65 and s.weapon_slot == item and item not in s.slots[0] and not s.other_card(), "exactly 65 upgrades " + s.hero.id)
	s.start_wheel()
	check.call(s.roll.only_qp and s.roll.prizes.all(func(id): return id == "qp"), "cash after equipment cap")
	s.reveal()
	check.call(s.pile_qp == [200, 500, 1000][s.roll.tier - 1], "correct full-build cash")

static func strokes(i, check):
	var s = run_for(i)
	var item = s.hero.weapon
	var e = target(s)
	for step in s.hero.order.size():
		var index = int(s.hero.order[step])
		var move = Lib.motions[s.hero.id][index]
		var sum = 0.0
		var valid = move.hits.size() == move.weights.size() and move.hits.size() > 0
		var last = 0.0
		for k in move.hits.size():
			valid = valid and move.weights[k] > 0 and last < move.hits[k] and move.hits[k] < 1.0
			last = move.hits[k]
			sum += move.weights[k]
		check.call(valid and is_equal_approx(sum, 1.0), s.hero.id + " weights")
		s.cd = 0.0
		s.main_hand.start(s)
		var c = s.attack
		var before = e.h
		var energy = s.p.np
		check.call(c.m == move.m and c.serial == step + 1 and c.id == item, "rotation " + s.hero.id + str(step))
		var previous = 0.0
		for n in move.hits.size():
			var at = move.hits[n] * c.duration
			if move.shape == "staff":
				# The exact contact depends on target position within the sweep.
				s.main_hand.advance(s, c.duration * (44.0 / 116.0) - 0.0001)
				check.call(absf(e.h - before) < 1e-06 and not c.hit, "wind-up does not hit")
				s.main_hand.advance(s, at - c.time)
				check.call(e.h < before and c.hit and c.staff_seen.has(e.uid), "staff makes contact during swing")
				previous = at
				continue
			var hp = e.h
			s.main_hand.advance(s, at - previous - 0.0001)
			check.call(absf(e.h - hp) < 1e-06 and c.phase == n, "no early payment " + c.m)
			s.main_hand.advance(s, 0.0001)
			check.call(e.h < hp and c.phase == n + 1, "one contact " + c.m)
			previous = at
		s.main_hand.advance(s, c.duration - previous)
		var expected = 22.0 * 1.4 * move.factor * move.period / 0.72
		check.call(not s.attack and absf(before - e.h - expected) < 0.0001, "single motion combat budget " + c.m)
		check.call(absf(s.p.np - energy - s.p.charge * c.delay) < 2e-05, "NP once per cycle " + c.m)
	var p = run_for(i)
	var a = target(p)
	var b = target(p, Vector2(-73.0, 1.0))
	for j in 6: p.gear_slot("vinci")
	p.p.crit = 0.0
	p.main_hand.cursor = p.hero.order.size() - 1
	p.main_hand.start(p)
	var start = p.attack
	p.main_hand.advance(p, start.duration)
	var move = start.move
	var expected = 22.0 * 1.4 * move.factor * move.period / 0.72
	var portion = 1.0 if move.shape == "projectile" else move.get("wave", 0.0)
	var ratio = 1.0 + 0.24 * portion
	check.call(absf((a.max - a.h + b.max - b.h) / expected - (1.0 + ratio)) < 0.0001, "only projectile share gets extra rays " + p.hero.id)
	check.call(absf(p.p.np - p.p.charge * start.delay) < 2e-05, "extra rays cannot double NP " + p.hero.id)
	var n = run_for(i)
	target(n)
	n.main_hand.advance(n, 0.03)
	var fraction = n.attack.time / n.attack.duration
	var old = n.attack.duration
	n.gear_slot("mirror")
	check.call(n.attack.duration < old and is_equal_approx(fraction, n.attack.time / n.attack.duration), "haste preserves phase " + n.hero.id)
	n.p.np = 100.0
	n.cast()
	n.cast()
	check.call(n.np and not n.attack and n.main_hand.cursor == 0, "cancel unspent attack " + n.hero.id)

static func ultimate(i, check):
	var s = run_for(i, true)
	s.encounter()
	var e = s.boss.e
	e.pos = Vector2(-105.0, 0.0)
	e.h = 2000.0
	e.max = e.h
	s.p.np = 100.0
	s.p.atk = 1200.0
	s.cast()
	var expected = s.prediction(e)
	check.call(s.in_beam(e, s.aim) and is_equal_approx(expected, 960.0), s.hero.id + " NP aim cap")
	s.cast()
	for n in roundi(s.hero.np_time * 60.0):
		s.np_tick(DT)
	check.call(not s.np and is_equal_approx(e.max - e.h, expected) and is_equal_approx(s.boss.np_hit, expected), "multi-stage NP shares bar cap " + s.hero.id)
	s.p.np = 0.0
	s.boss.shield = 0.75
	e.pos = s.p.pos + Vector2(-60.0, 0.0)
	var hp = e.h
	s.main_hand.start(s)
	s.main_hand.advance(s, s.attack.duration)
	check.call(hp == e.h and s.p.np == 0.0, "no charge from protected boss " + s.hero.id)

static func shield(check):
	var s = run_for(5, true)
	var a = target(s, Vector2(-68.0, 0.0))
	var b = target(s, Vector2(-95.0, -1.0), 3)
	s.p.face = -1
	s.skill.advance(s, 0.24)
	check.call(not s.skill.guarding(s), "no early guard")
	s.skill.advance(s, 0.01)
	check.call(s.skill.guarding(s) and not s.skill.intercept(s, Vector2(60, 0), Vector2.ZERO), "120 degree front only")
	check.call(not s.skill.intercept(s, Vector2(-16, -64), Vector2.ZERO), "flank open")
	check.call(s.skill.intercept(s, Vector2(-65, 0), Vector2.ZERO) and s.skill.counter and not s.skill.guarding(s) and s.skill.walls.size() == 1, "block arms counter and short wall")
	check.call(s.skill.intercept(s, Vector2(-67, 0), Vector2.ZERO) and s.p.np == 6.0 and not s.skill.walls, "short wall consumes one")
	s.main_hand.start(s)
	var c = s.attack
	a.dash = {"age": 0.2}
	check.call(c.m == "sweep" and c.counter and not s.skill.counter and c.bonus == 1.3, "sweep replaces next push")
	s.main_hand.advance(s, c.duration)
	check.call(not a.dash and s.skill.shocks.size() == 1, "interrupt runner once and shock elite")
	var old = b.h
	s.t += 0.36
	s.skill.advance(s, DT)
	check.call(b.h < old and s.skill.shocks.is_empty(), "one delayed slam")
	s.p.np = 100.0
	s.cast()
	s.cast()
	s.np_tick(s.hero.np_time)
	check.call(s.skill.counter and s.skill.wall_push and s.skill.walls.size() == 1 and s.skill.walls[0].full, "Mash NP wall")
	for n in 2: check.call(s.skill.intercept(s, Vector2(-160, 0), Vector2.ZERO), "castle multi-block")
	check.call(s.p.np == 6.0, "one NP refund per wall")
	s.main_hand.start(s)
	s.main_hand.advance(s, s.attack.duration)
	check.call(not s.skill.wall_push and s.skill.audit.get("wall_push", 0) == 1, "first counter after Lord Camelot")
	s.t += 3.01
	s.skill.advance(s, DT)
	check.call(not s.skill.walls, "wall expires")
	var r = run_for(5)
	r.skill.advance(r, 0.25)
	r.p.moving = true
	r.skill.advance(r, DT)
	check.call(not r.skill.guarding(r), "walking cancels guard")

static func talents(check):
	for i in [6, 7, 8]:
		var s = run_for(i, true)
		var e = target(s, Vector2(-75.0, 0.0))
		var boss = target(s, Vector2(-74.0, 0.0), 3)
		var extra = target(s, Vector2(-99.0, 72.0))
		s.p.hp = s.p.max * 0.5
		var health = s.p.hp
		for j in 3:
			s.cd = 0.0
			s.main_hand.start(s)
			s.main_hand.advance(s, s.attack.duration)
		var log = s.skill.audit
		if i == 6:
			check.call(log.get("rune", 0) >= 2 and log.get("rune_np", 0) == 1 and log.get("divine", 0) == 1, "Scathach spear / rune detonation and NP refund")
			check.call(s.skill.echo and e.frozen_until > s.t and boss.frozen_until < s.t, "rune locks mobs only")
			s.cd = 0.0
			s.main_hand.start(s)
			s.main_hand.advance(s, s.attack.duration)
			check.call(log.get("spear_echo", 0) == 1, "one delayed spear")
		elif i == 7:
			check.call(log.get("fury", 0) == 2 and log.get("release", 0) == 1 and log.get("shock", 0) == 1 and not s.skill.fury, "two club beats spend two stacks once")
			check.call(s.p.hp > health and e.frozen_until > s.t and boss.frozen_until < s.t, "knight heal / trash stagger")
		else:
			check.call(log.get("bind", 0) == 3 and log.get("blood", 0) == 1 and s.p.hp > health and extra.pos.y < 72.0, "paired daggers and lifesteal once per three attacks")
			check.call(e.frozen_until > s.t and boss.frozen_until < s.t, "petrify only mobs")
		s.p.np = 100.0
		if i == 8: s.p.pos = Vector2(s.frontier.half.x - 9.0, 0.0)
		s.cast()
		s.aim.a = 0.0 if i == 8 else PI
		var expected = s.skill.destination(s, s.aim) if i == 8 else s.p.pos
		s.cast()
		s.np_tick(s.hero.np_time)
		if i == 8: check.call(s.p.pos.is_equal_approx(expected) and s.p.pos.x <= s.frontier.half.x and s.p.inv > 0.0 and log.get("pegasus", 0) == 1, "clamped Pegasus landing matches aim")
		else: check.call(s.main_hand.cursor == 2 and (e.get("rune_until", 0) > s.t if i == 6 else s.skill.fury == 2), "capstone changes the next action")
