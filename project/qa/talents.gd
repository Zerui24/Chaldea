extends RefCounted
const Run = preload("res://battle/run.gd")
const Catalog = preload("res://system/catalog.gd")
const DT = 1.0 / 60
var check: Callable

func ready(i, n = 6):
	Profile.account = Profile.blank()
	Profile.account.nodes = Catalog.keys_for(i).slice(0, n)
	var s = Run.new(i, -1, 581)
	s.clear_rounds()
	s.skill.audit = {}
	s.pots = []
	s.p.crit = 0.0
	s.t = 10.0
	return s

func target(s, pos = Vector2(113, 0), k = 0):
	var e = s.add(k, 0)
	e.pos = pos
	e.h = 1000000.0
	e.max = e.h
	e.cool = 99.0
	return e

func start_np(s):
	s.p.np = 100
	s.cast()
	s.cast()
	check.call(not s.np.is_empty(), "NP starts")

func bolt(s, e, boss_spell = false):
	s.shots.append({"pos": s.p.pos, "v": Vector2.ZERO, "bolt": boss_spell, "life": 1.0, "power": 13, "slow": false, "shooter": e})
	s.objects_tick(0.01)

func audit(profile_check):
	check = profile_check
	storage()
	hurt_feedback()
	okita()
	emiya()
	jalter()
	nobu()
	Profile.account = Profile.blank()
	print("All 54 talent nodes, 54 fixed costs, save migration and combat triggers checked")

func storage():
	var profile = preload("res://system/profile.gd").new()
	var name = "user://check-36-" + str(Time.get_ticks_usec())
	var prior = name + "-035.json"
	var latest = name + "-040.json"
	profile.progress_path = latest
	var v35 = profile.blank()
	v35.schema = 35
	v35.levels.resize(9)
	v35.parts = 3
	v35.owned = [0, 1, 2, 3, 4]
	v35.stones = v35.owned.duplicate()
	v35.materials = {"gear": 17, "bone": 80}
	v35.nodes = Catalog.keys_for(0) + ["1/0", "2/0", "3/0", "4/0"]
	profile.write_file(prior, v35)
	var h = FileAccess.get_sha256(prior)
	profile.load_or_inherit([prior])
	check.call(profile.account.schema == 41 and profile.account.nodes == v35.nodes and profile.account.materials == v35.materials, "existing Saber + 4 roots survive v35")
	check.call(FileAccess.get_sha256(prior) == h and FileAccess.file_exists(latest), "migration leaves original intact")
	profile.account.nodes.clear()
	profile.account.materials.clear()
	profile.account.owned = range(9)
	profile.account.stones = range(9)
	for i in 9:
		check.call(Catalog.TREES[i].size() == 6 and Catalog.DETAIL[i].size() == 6, "six complete talents")
		for j in [0, 2, 4, 1, 3, 5]:
			var cost = Catalog.cost(i, j)
			for id in cost: profile.grant(id, cost[id])
			if j == 1: check.call(not profile.ready_node(i, 5), "capstone needs BOTH finished branches")
			var expected = profile.account.nodes.size() + 1
			check.call(profile.train(i, j) and profile.account.nodes.size() == expected, "train %d/%d" % [i, j])
			check.call(not profile.train(i, j), "one debit only %d/%d" % [i, j])
			for id in cost: check.call(profile.stock(id) == 0, "exact material debit " + id)
	var trained = profile.account.duplicate(true)
	profile.account = profile.blank()
	profile.load_or_inherit([prior])
	check.call(profile.account == trained and profile.account.nodes.size() == 54, "all fifty-four read from disk")
	profile.free()
	for f in [prior, latest]:
		for ext in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(f + ext): DirAccess.remove_absolute(ProjectSettings.globalize_path(f + ext))

func hurt_feedback():
	var s = ready(0, 0)
	var hp = s.p.hp
	var ago = s.hurt_age
	s.sanctuary = true
	s.hurt(35)
	check.call(s.hurt_age == ago and s.p.hp == hp, "sanctuary doesn't draw red health")
	s.p.inv = 0
	s.gear_slot("ward")
	s.hurt(35)
	check.call(s.hurt_age == ago and s.p.hp == hp, "flower guard does not count as damage")
	s.p.inv = 0
	s.hurt(24)
	check.call(s.hurt_age == 0 and s.hp_before_hit == hp and s.hurt_duration < 2.0, "show actual health loss")
	s.t += 0.25
	s.advance_hurt_label(0.25)
	s.hurt(24)
	check.call(s.hurt_age == 0.25 and s.p.hp == hp - 24, "invulnerable hit never resets health popup")
	s.t += 0.5
	s.advance_hurt_label(0.5)
	s.p.inv = 0
	s.hurt(70)
	check.call(s.hurt_age == 0 and s.hp_before_hit == hp - 24 and s.hurt_duration == 3.0, "repeat hit refreshes same low-health indicator")
	s.speed = 2
	for n in 120: s.advance_hurt_label(DT)
	check.call(is_equal_approx(s.hurt_age, 1.0), "same reading time at double speed")
	s.mode = "pause"
	s.tick(0.03)
	check.call(is_equal_approx(s.hurt_age, 1.0), "pause preserves health label")
	for n in 245: s.advance_hurt_label(DT)
	check.call(s.hurt_age >= s.hurt_duration, "health label expires")
	s.p.inv = 0
	s.gear_slot("revive")
	s.hurt(s.p.max)
	check.call(s.p.hp > 0 and s.hurt_age == 0 and s.hurt_duration == 3.0, "revive shows restored HP")

func okita():
	var s = ready(1)
	var e = target(s)
	var elite = target(s, Vector2(115, 2), 4)
	var c = s.begin(e, s.hero.weapon, 0.56)
	s.p.crit = 100
	for n in 4: s.hit(c, e, 1.0, 0)
	check.call(s.skill.petals.size() == 1 and s.charge_step == 0 and e.frozen_until > s.t and elite.frozen_until == 0, "Okita critical only once per round, elite not trapped")
	s.charge_step = 2
	s.hit(s.begin(e, s.hero.weapon, 0.56), e, 1.0, 0)
	check.call(s.skill.petals.size() == 2 and s.skill.audit.bloom == 1, "guarantee shares critical proc")
	e.h = 0
	var b = target(s, Vector2(180, 0))
	c = s.begin(b, s.hero.weapon, 0.56)
	c.index = 0
	s.skill.follow(s, c)
	check.call(b.h < b.max and s.skill.audit.shade == 1, "shade uses new round target")
	var start = s.p.pos
	s.skill.step(s, start, start + Vector2.RIGHT * 15)
	var close = target(s, Vector2(9, 0))
	s.pursue(close, DT)
	check.call(s.skill.dash and s.p.hp == s.p.max, "dash ignores ordinary body")
	bolt(s, close)
	check.call(s.p.hp < s.p.max, "dash still takes projectiles")
	s.skill.step(s, start, start)
	check.call(not s.skill.dash, "stop cancels dash")
	s.skill.step(s, start, Vector2(14, 0))
	s.skill.step(s, Vector2(14, 0), Vector2(14, 5))
	check.call(not s.skill.dash, "turn cancels dash")
	s.skill.step(s, start, Vector2(128, 0))
	check.call(s.skill.audit.backcut == 1 and close.h < close.max, "reverse strike along entry")
	s.clear_rounds()
	e = target(s)
	start_np(s)
	s.np_tick(0.44)
	check.call(s.skill.petals.size() == 2 and not s.skill.audit.has("pincer"), "two flank routes on thrust one")
	s.np_tick(0.9)
	check.call(e.h == e.max and s.np.phase == 3 and not s.skill.audit.has("pincer"), "all blade flashes precede main and paired damage")
	s.np_tick(0.01)
	check.call(absf(e.max - e.h - 1.76 * 48.0 * s.p.atk) < 0.01, "four pincer strikes paid once with main attack")
	check.call(s.skill.audit.pincer == 4 and s.skill.petals.size() == 2, "two subsequent pincers and walkable flowers")
	s.t += 2.3
	s.skill.advance(s, DT)
	check.call(s.skill.petals.is_empty(), "petals expire")
	s = ready(1, 1)
	s.p.crit = 100
	e = target(s)
	s.hit(s.begin(e, s.hero.weapon, 1), e, 1)
	check.call(s.skill.petals.is_empty() and s.charge_step == 1, "old Okita root without branch")

func emiya():
	var s = ready(2)
	var e = target(s, Vector2(150, 0), 5)
	e.boss = true
	var mob = target(s, Vector2(164, 93))
	var elite = target(s, Vector2(192, 46), 3)
	var point = elite.pos
	s.main_hand.cursor = 2
	s.main_hand.start(s)
	var c = s.attack
	check.call(c.m == "throw", "throw is the third attack")
	s.skill.blade_hit(s, c, e)
	c.back = true
	s.skill.blade_hit(s, c, e)
	s.skill.blade_hit(s, c, mob)
	check.call(s.skill.audit.gather == 1 and e.pos == Vector2(150, 0) and elite.pos == point and mob.pos.y < 80, "single attraction without moving elite or boss")
	s.p.pos = Vector2(0, 100)
	s.skill.collect_pair(s)
	check.call(s.skill.audit.third_slash == 1 and s.effects.back().pos == s.p.pos and s.effects.back().end.y < 0, "third cut follows catch position")
	s.gear_slot("lily")
	s.damage(e, 1.0, "lily")
	s.damage(e, 1.0, "lily")
	s.skill.plant(s, e.pos)
	check.call(s.skill.stakes.size() == 1, "one planted sword per twin round")
	for j in 3:
		s.begin(e, s.hero.weapon, 0.8)
		s.skill.plant(s, Vector2(60 + j * 47, 40))
	check.call(s.skill.stakes.size() == 3 and s.skill.stakes[0].pos == Vector2(60, 40), "plant cap replaces oldest")
	s.skill.return_segment(s, Vector2(200, 40), Vector2(0, 40))
	s.skill.return_segment(s, Vector2(200, 40), Vector2(0, 40))
	check.call(not s.skill.stakes and s.skill.audit.broken == 3, "swept return spends each sword once")
	s.p.pos = Vector2.ZERO
	var old = e.h
	start_np(s)
	s.np_tick(1.1)
	var before = e.h
	s.np_tick(s.hero.np_time - 1.1)
	check.call(e.h < before and before < old and s.skill.audit.rain_sword == 3 and s.skill.audit.converge == 1 and not s.skill.stakes, "three swords converge in one explosion")
	s.clear_rounds()
	start_np(s)
	s.np_tick(s.hero.np_time)
	check.call(s.skill.stakes.size() == 3 and s.skill.audit.converge == 1, "keep NP swords if target area empty")

func jalter():
	var s = ready(3)
	var e = target(s, Vector2(100, 0))
	var remote = target(s, Vector2(201, 20), 1)
	var boss = target(s, Vector2(231, 0), 5)
	boss.boss = true
	s.skill.start_round()
	s.skill.flame(s, e.pos)
	check.call(not s.skill.ready_to_burst(s, e) and e.dragon > s.t, "black flame stamps only next flag")
	s.skill.start_round()
	check.call(s.skill.ready_to_burst(s, e), "dragon can burst next round")
	s.skill.burst(s, e)
	s.skill.transfer(s)
	check.call(boss.get("dragon", 0) > s.t and not s.skill.ready_to_burst(s, boss) and e.get("dragon", 0) == 0, "priority transfer, cannot bounce in same strike")
	check.call(s.skill.ward and s.skill.audit.shield == 1, "one revenge ward")
	bolt(s, boss, true)
	check.call(s.skill.ward and s.p.hp < s.p.max, "skill projectile bypasses revenge")
	s.p.inv = 0
	remote.h = 0
	var hp = s.p.hp
	bolt(s, remote)
	check.call(s.p.hp == hp and not s.skill.ward and s.skill.pyres.back().pos == remote.pos and s.skill.audit.counter == 1, "counter at departed shooter")
	s.skill.burst(s, boss)
	check.call(not s.skill.ward, "no immediate rearm during cooldown")
	s.t += 3
	s.skill.burst(s, e)
	check.call(s.skill.ward, "ward rearmed")
	s.clear_rounds()
	e = target(s)
	for j in 3: s.skill.flame(s, e.pos)
	s.t += 0.16
	s.skill.advance(s, DT)
	s.statuses()
	check.call(is_equal_approx(e.max - e.h, s.p.atk * 0.38), "overlapping fields share one tick")
	s.clear_rounds()
	e = target(s)
	start_np(s)
	s.np_tick(0.54)
	check.call(e.dragon > s.t and not s.skill.pyres, "NP first stage marks")
	s.np_tick(0.42)
	check.call(s.skill.pyres.size() == 1 and s.skill.ward and s.skill.audit.pyre_burst == 1, "NP second stage bursts into one field")

func nobu():
	var s = ready(4)
	var e = target(s, Vector2(130, 0))
	var b = target(s, Vector2(260, 22), 5)
	b.boss = true
	var elite = target(s, Vector2(104, -130), 3)
	s.p.moving = true
	s.main_hand.cursor = 2
	s.main_hand.advance(s, 0.59)
	var c = s.attack
	check.call(c.moving and c.shot_targets.size() == 1 and s.main_hand.pending.size() == 2, "one burst immediately")
	s.p.moving = false
	for n in 2:
		s.t += 0.12
		s.main_hand.advance(s, 0.12)
	check.call(c.shot_targets.size() == 3 and s.skill.audit.beat == 3 and s.charge_step == 1, "three retargeted shots are one round")
	check.call(s.skill.left_pair.size() == 2, "only the last pair remains")
	s.p.pos += Vector2(50, 40)
	s.cd = 0
	s.attack = {}
	s.charge_step = 2
	s.main_hand.advance(s, 0.36)
	check.call(s.attack.m == "strike" and not s.skill.left_pair and s.skill.audit.crossfire == 1, "blade releases stored pair")
	s.attack = {}
	s.cd = 0.0
	s.main_hand.cursor = 2
	s.main_hand.advance(s, 0.59)
	check.call(s.attack.target.uid == b.uid and s.skill.audit.focus == 1, "stationary bullet prioritizes boss")
	check.call(not s.skill.fence.is_empty(), "standstill clear creates fence")
	var f = s.skill.fence
	var pos = f.pos + f.u * 9
	check.call(s.skill.stop_at_fence(pos, pos - f.u * 3).distance_to(f.pos) > 7.9, "fence blocks trash")
	elite.pos = pos
	s.pursue(elite, 0.06)
	check.call(elite.pos.distance_to(f.pos) < 7.9, "fence lets elites through")
	s.clear_rounds()
	e = target(s)
	s.p.moving = true
	s.cd = 0
	s.main_hand.cursor = 2
	s.main_hand.advance(s, 0.59)
	var alone = s.attack
	for n in 2:
		s.t += 0.12
		s.main_hand.advance(s, 0.12)
	check.call(alone.shot_targets.size() == 1 and s.skill.audit.beat == 7, "all three shots repeat if alone")
	s.clear_rounds()
	e = target(s)
	start_np(s)
	s.np_tick(s.hero.np_time)
	check.call(s.skill.flanks.size() == 6 and s.skill.audit.flank_spread == 1, "NP summons six flanking rifles")
	s.t += 0.39
	s.skill.advance(s, 0.39)
	check.call(s.skill.audit.flank_focus == 1 and not s.skill.flanks and not s.skill.left_pair, "one focused followup without new shadows")
