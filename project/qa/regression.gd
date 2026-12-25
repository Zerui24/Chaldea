extends RefCounted
const Run = preload("res://battle/run.gd")
const DT = 1.0 / 60
var passed = 0
var failed = []
var test_hp = 0
var seen = []

func check(ok, label):
	if not ok:
		failed.append(label)
		print("FAIL  ", label)
	else: passed += 1

func suite():
	Profile.no_save = true
	Profile.account = Profile.blank()
	check(preload("res://qa/spells.gd").audit(), "boss reference zones")
	preload("res://qa/storage.gd").audit(check)
	preload("res://qa/migrate_0412.gd").audit(check)
	preload("res://qa/essences.gd").audit(check)
	preload("res://qa/changes_038.gd").audit(check)
	preload("res://qa/changes_039.gd").audit(check)
	preload("res://qa/changes_040.gd").audit(check)
	preload("res://qa/changes_0401.gd").audit(check)
	preload("res://qa/changes_042.gd").audit(check)
	var expected_bundles = {"actions": int(Lib.bundles.actions.entries), "actors": 44, "art": 85,
		"essences": Lib.essences.size(), "fx": 30, "maps": 11, "music": 6, "part1": 53, "sweep":7}
	var file_total:= 0
	for group in expected_bundles:
		file_total += int(expected_bundles[group])
		check(Lib.packs.has(group) and Lib.packs[group].get_files().size() == expected_bundles[group], "bundle " + group)
	check(Lib.problem == "" and Lib.packs.size() == expected_bundles.size() and Lib.paths.size() == file_total, "all bundles")
	for cue in ["door_wood", "door_bell", "workshop_level", "paper_rip", "ui_click", "blade_swing",
		"blade_quick", "shield_sweep", "shield_slam", "weapon_turn", "weapon_twirl", "matchlock"]:
		check(Lib.paths.get(cue + ".ogg") == "fx", "v0.41.2 effect " + cue)
	var take = preload("res://Gacha/audio/card_take.ogg")
	check(not take.loop and absf(take.get_length() - 0.293) < 0.01, "shared card sound")
	check(Lib.roster.size() == 9 and Lib.archive.size() == 65 and Lib.items.size() == 46 and Lib.recipes.size() == 31, "content counts")
	check(Lib.groups[0].size() == 22 and Lib.groups[1].size() == 24, "slot counts")
	for i in Lib.roster.size():
		var s = Run.new(i, -1, 9 + i)
		check(s.slots[0].is_empty() and s.weapon_slot == s.hero.weapon and s.gear[s.hero.weapon] == 1, "weapon " + str(i))
		var rig = Lib.poses.get(s.hero.id, {})
		for kind in (["strike", "idle", "walk"] if rig else []):
			for idx in rig.clips[kind]:
				var pose = rig.pose[int(idx)]
				check(pose[0] < rig.coords.size() and pose[1] < rig.coords.size(), "frame " + str(i) + " " + kind + str(idx))
		s.enemies = []
		s.pots = []
		var target = s.add(5, 0)
		target.pos = Vector2(85, 0)
		target.v = 0
		target.h = 10000000.0
		target.max = target.h
		for j in 120: s.tick(DT)
		check(s.p.np > 0 and s.dealt.get(s.hero.weapon, 0) > 0, "primary " + s.hero.id)
		s.p.np = 100
		s.cast()
		var predicted = s.prediction(target)
		var before = target.h
		var start = s.t
		check(s.mode == "aim" and s.in_beam(target, s.aim), "aim " + s.hero.id)
		s.cast()
		for j in roundi(s.hero.np_time / DT): s.tick(DT)
		check(not s.np and absf(s.t - start) < 1e-05 and absf(before - target.h - predicted) < 0.02, "np " + s.hero.id)
		var frame_count = 0
		for key in Lib.forms:
			if key.begins_with(s.hero.id + "_"): frame_count += Lib.forms[key].frames
		print("Hero ", s.hero.id, " ", frame_count, " clip refs, hit/NP damage ", s.dealt)
	for i in 9:
		var s = Run.new(i, i, 192)
		for j in 410:
			if j == 170:
				s.cast()
				s.cast()
			s.tick(DT, Vector2.RIGHT if j < 90 else Vector2.ZERO)
		check(s.casts == 1 and s.p.np == 100 and s.dealt.size() > 0 and s.mode == "play", "drill " + str(i))
	for id in Lib.groups[0]:
		var s = Run.new(0, 0, 19)
		var mate = Lib.recipes[id][0]
		for i in 6: s.gear_slot(id)
		for i in 4: s.gear_slot(mate)
		check(s.gear[id] == 6 and not s.can_offer(id) and s.gear[mate] == 4, "equip " + id)
		s.t = 149.0
		check(not s.fusions(), "early " + id)
		s.t = 150.0
		s.claim = s.fusions()
		s.mode = "fusion"
		check(id in s.claim, "recipe " + id)
		s.fuse(s.claim.find(id))
		check(s.evolved(id) and s.gear[mate] == 4 and not s.fusions(), "evolve " + id)
		for j in 240: s.tick(DT, Vector2.RIGHT if j < 100 else Vector2.ZERO)
	for item in Lib.items:
		var s = Run.new(0 if item.id == "gun" else 4, -1, 100)
		for j in 6: s.gear_slot(item.id)
		check(s.gear[item.id] == 6 and item.desc.size() == 6, "rank " + item.id)
	var a = Run.new(0, -1, 723)
	for id in ["gate", "haste", "area", a.hero.weapon, "wings", "vinci"]:
		for j in 6: a.gear_slot(id)
	a.t = 300
	a.claim = a.fusions()
	a.mode = "fusion"
	a.fuse(0)
	check(not a.fusions(), "first fusion time")
	a.t = 600
	a.claim = a.fusions()
	a.mode = "fusion"
	a.fuse(0)
	check(a.fused.size() == 2 and not a.fusions(), "fusion cap")
	a.gear_slot("fox")
	a.gear_slot("ward")
	a.hurt(200)
	check(a.p.hp == a.p.max and a.ward_at > a.t, "shield")
	a.p.inv = 0
	a.gear_slot("revive")
	a.hurt(200)
	check(a.p.hp > 0 and a.revive_count == 1 and not a.can_offer("revive"), "revive")
	a = Run.new(2, -1, 77)
	a.xp = a.level_cost()
	a.tick(DT)
	var old = a.t
	a.tick(DT)
	check(a.mode == "choose" and a.t == old and a.level == 2 and a.cards.size() == 3, "level freeze")
	a.excluding = true
	var id = a.cards[0] if a.cards[0] != a.hero.weapon else a.cards[1]
	a.choose(a.cards.find(id))
	check(id in a.excluded and id not in a.cards and not a.can_offer(id) and a.bans == 1, "exclude")
	a.skip_choice()
	check(a.mode == "play" and a.skips == 1, "skip")
	var elite = a.add(3, 0)
	a.damage(elite, 50, "twins")
	a.collect_dead()
	check(a.chests.size() == 1 and a.deaths.size() == 1 and a.kill == 1, "elite death")
	for j in 20:
		if a.mode == "choose": a.skip_choice()
		a.tick(DT)
	check(a.mode == "spin" and not a.deaths, "slots and dissolve")
	var balance = a.gear[a.hero.weapon]
	var n_prizes = a.roll.tier
	a.advance_wheel()
	var stash = a.pile_qp
	a.reveal()
	check(a.gear[a.hero.weapon] == balance + 1 and a.pile_qp == [0, 200, 500][n_prizes - 1] and a.pile_qp == stash, "only award once")
	a.advance_wheel()
	var hits = [0, 0, 0]
	for i in 1000:
		a.mode = "play"
		a.start_wheel()
		var faces = a.roll.faces
		var expected = 1
		if faces[0] == faces[1] or faces[0] == faces[2] or faces[1] == faces[2]: expected = 2
		if faces[0] == faces[1] and faces[0] == faces[2]: expected = 3
		hits[expected - 1] += 1
		check(faces.size() == 3 and a.roll.prizes.size() == expected and a.roll.tier == expected and a.roll.jackpot == (expected == 3), "reel payout " + str(i))
	check(hits[2] > 60 and hits[2] < 143 and hits[1] > 140 and hits[1] < 260, "pair and triple frequencies")
	print("BB reels sample ", hits, " / 1000")
	var total_cups = 0
	for j in 9:
		if j % 3 == 0: a = Run.new(0, -1, 1634 + j, floori(j / 3.0))
		a.t = a.sector_end() - a.overtime - DT
		a.tick(DT)
		check(a.boss and a.boss.index == j, "boss spawn " + str(j))
		var f = a.boss
		check(absf(a.story() - a.sector_end()) < 0.1, "boss clock " + str(j))
		a.p.inv = 1000
		f.e.h = 100000000.0
		for i in 600:
			if a.mode == "choose": a.choose(0)
			a.tick(DT)
		check(f.turn >= 2, "two real casts " + str(j))
		f.e.h = 0
		a.tick(DT)
		var cups = Profile.account.cups
		a.close_encounter()
		check(a.cleared == j % 3 + 1 and a.shift and a.deaths.size() >= 1 and Profile.account.cups == cups, "boss death " + str(j))
		for i in 136: a.tick(DT)
		if j % 3 == 2:
			total_cups += a.cups - a.orders.total
			check(a.outcome == "win" and a.cleared == 3 and a.story() <= 600, "chapter " + str(j))
	check(Profile.account.parts == 3 and total_cups == 29 and Profile.account.runs == 3, "all three parts")
	var original = Profile.account.duplicate(true)
	a.finish("lost")
	check(original == Profile.account and a.outcome == "win", "single settlement")
	var b = Run.new(0, -1, 922)
	b.p.hp = 1
	b.hurt(22)
	b.tick(DT)
	check(b.mode == "result" and b.outcome == "lost", "loss")
	var valid = {"qp": 9100, "best": 45, "runs": 4, "levels": [0, 0, 0, 0, 0, 0, 0, 0, 0]}
	check(Profile.restore(valid) and Profile.account.cups == 0, "old save")
	check(Profile.purchase(0) and Profile.account.qp == 8700 and Profile.spent() == 400, "shop")
	check(Profile.refund() == 400 and Profile.account.qp == 9100, "refund")
	valid.levels[0] = 100
	check(not Profile.restore(valid) and Profile.account.levels[0] == 0, "invalid save ignored")
	Profile.account = Profile.blank()
	preload("res://qa/mechanics.gd").audit(check)
	preload("res://qa/materials.gd").audit(check)
	preload("res://qa/talents.gd").new().audit(check)
	print("Regression checks ", passed, " failures ", failed)
	return not failed

var pilot = preload("res://qa/pilot.gd").new()
var record_path = false
var focus_pairs = false

func track_recipes(s, label):
	var progress = []
	for id in s.offense():
		var mate = Lib.recipes[id][0]
		if s.gear[mate]: progress.append("%s:%d/%s:%d" % [id, s.gear[id], mate, s.gear[mate]])
	print(label, " ", roundi(s.story()), " ", " ".join(progress), " ready=", s.fusions())

func auto_input(s, invincible = false):
	if s.mode == "choose":
		var best = -1
		var high = -100
		var priority = ["ink", "gate", "chain", "well", "keys", "storm", "forge", "ward", "heart", "steel", "fox", "magnet", "mirror", "might", "area", "rune"]
		for i in s.cards.size():
			var id = s.cards[i]
			var w = 27 if id == s.hero.weapon else (23 - priority.find(id) if id in priority else (5 if s.gear.get(id, 0) > 0 else 0))
			if focus_pairs and s.fused.size() < 2:
				if Lib.recipes.has(id) and s.gear[Lib.recipes[id][0]]: w += 29
				for weapon in s.offense():
					if Lib.recipes[weapon][0] == id and not s.evolved(weapon) and s.gear[id] < 4: w += 32
			if w > high:
				best = i
				high = w
		if record_path: print("LV ", s.level, " ", s.cards, " -> ", s.cards[best])
		s.choose(best)
	if s.mode == "spin": s.reveal()
	if s.mode == "prize":
		if record_path: track_recipes(s, "CHEST")
		s.advance_wheel()
	if s.mode == "fusion": s.fuse(0)
	var locked = pilot.adaptive and s.boss and s.boss.shield > 0.0
	if not locked and s.p.np >= 100 and not s.shift and not s.np and (s.boss or s.enemies.size() > 65 or s.p.np >= s.np_cap()):
		s.cast()
		s.cast()
	if not invincible:
		s.tick(DT, pilot.decide(s))
		return
	s.p.inv = 20
	var motion = Vector2.from_angle(s.t * 1.07)
	if s.boss:
		var delta = s.boss.e.pos - s.p.pos
		motion = delta.normalized().rotated(0.93) if delta.length() > 154 else delta.normalized().rotated(PI * 0.53)
	else:
		var near = null
		if s.chests: near = s.chests[0].pos
		elif s.loot and fposmod(s.t, 5.0) < 3: near = s.loot[0].pos
		if near != null and near.distance_to(s.p.pos) > 0.01: motion = (near - s.p.pos).normalized()
	s.tick(DT, motion)

func endurance(hero, invincible = false):
	Profile.account = Profile.blank()
	if "--upgrades" in OS.get_cmdline_user_args(): Profile.account.levels = [5, 5, 2, 2, 3, 3, 2, 2, 1, 0, 0, 0, 0, 0, 0]
	print("Levels ", Profile.account.levels)
	var args = OS.get_cmdline_user_args()
	record_path = "--record-path" in args
	focus_pairs = "--focus-pairs" in args
	var chapter = int(args[args.find("--part") + 1]) if "--part" in args else 0
	var seed_id = int(args[args.find("--seed-id") + 1]) if "--seed-id" in args else 801 + hero
	var s = Run.new(hero, -1, seed_id, chapter)
	s.spoils.audit = {}
	var peak = 0
	var dt = Time.get_ticks_usec()
	var start = dt
	var next = 0
	var tmax = 0
	for i in 38000:
		if s.mode == "result": break
		var old = Time.get_ticks_usec()
		auto_input(s, invincible)
		var cost = Time.get_ticks_usec() - old
		tmax = maxi(tmax, cost)
		peak = maxi(peak, s.enemies.size())
		if i >= next:
			var stamp = Time.get_ticks_usec()
			print("TIME ", i, " t=", snappedf(s.t, 0.01), " stage=", s.sector, " boss=", s.boss.get("index", -1), " level=", s.level, " hp=", snappedf(s.p.hp, 0.1), " clear=", s.cleared, " units=", s.enemies.size(), " peak=", peak, " kills=", s.kill, " us/tick=", roundi((stamp - dt) / 3600.0))
			dt = stamp
			next = i + 3600
		if i % 200 == 0: s.events.clear()
	if record_path: track_recipes(s, "LAST")
	print("DROPLOG ", JSON.stringify({"trials": s.spoils.audit, "part": chapter, "seed": seed_id, "hero": hero, "kills": s.kill, "bag": s.spoils.bag, "outcome": s.outcome, "left": s.spoils.ground.size()}))
	print("MATERIALS picks=", s.spoils.bag, " rolls=", s.spoils.rolls, " uncollected=", s.spoils.ground.size())
	print("LEVELS ", s.gear)
	print("END hero=", s.hero.id, " invincible=", invincible, " outcome=", s.outcome, " story=", s.story(), " realSim=", s.t, " bosses=", s.cleared, " cups=", s.cups, " level=", s.level, " peak=", peak, " kill=", s.kill, " chests=", s.chest_count, " fusions=", s.fused, " gear=", s.slots, " elapsedSec=", (Time.get_ticks_usec() - start) * 1e-06, " maxTickMs=", tmax / 1000.0)
	return s.outcome == "win"
