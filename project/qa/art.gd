extends Node

var reviews
var app

func test(tester):
	reviews = tester
	app = tester.app
	var prior = Profile.account.duplicate(true)
	var snapshots = 0
	for i in Lib.roster.size():
		app.hero = i
		app.start(0)
		var run = app.s
		run.enemies.clear()
		run.pots.clear()
		run.p.np = 100.0
		run.cast()
		run.aim.a = [PI - 1.1, 0.73, PI + 0.03, - 0.68, PI * 0.5, PI, -1.1, 1.7, PI * 0.85][i]
		run.cast()
		var seq = [0.005, 0.09, 0.23, 0.3, 0.38, 0.51, 0.64, 0.78, 0.82, 0.96, 1.09, 1.25, run.hero.np_time * 0.83, run.hero.np_time - 0.003]
		for hit in run.hero.blast.times:
			seq.append_array([hit - 0.12, hit - 0.119999, hit - 0.07, hit - 0.001, hit, hit + 0.0001, hit + 0.1])
		seq.sort()
		var images = {}
		for age in seq:
			run.np.age = age
			if i == 1: run.p.pos = run.skill.thrust_pos(run.np, age)
			if i == 8: run.skill.ride(run)
			await tester.frame("", 0.01)
			if snapshots % 5 == 0: images[tester.sample()] = true
			snapshots += 1
		reviews.check(images.size() >= 3, "distinct rendered frames " + run.hero.id)
		app.go("home")
	app.hero = 0
	app.start(0)
	var s = app.s
	s.enemies.clear()
	s.pots.clear()
	for k in 5:
		s.field.marks.append({"skin": k, "pos": Vector2(90 + k * 77, -33), "at": s.t - 0.29})
	var first = reviews.sample()
	for a in [- 0.35, PI + 0.6]:
		for j in 4:
			s.t += 0.34
			s.effects = []
			var clock = s.t - j * 0.055
			var p = Vector2.from_angle(a) * 119.0
			var h = s.effect("slash", Vector2.ZERO, 0.23, {"a": a, "r": 173.0, "half": 0.92, "contacts": [p]})
			h.at = clock
			s.effect("banner", Vector2(40, 65), 0.32, {"a": a + 0.27, "half": 1.03, "r": 176.0, "main": true, "bursts": [p + Vector2(57, 133)]}).at = clock
			s.effect("release", Vector2(212, 128), 0.28, {"skin": 1}).at = clock
			s.field.missiles.clear()
			s.field.fire(s, "gate", Vector2(-98, 165), a, 1.0, 0.9, 480.0, {"at": clock, "skin": 3, "echo": true})
			s.field.fire(s, "bounce", Vector2(-201, 81), a, 1.0, 0.9, 480.0, {"at": clock})
			s.field.fire(s, "katana", Vector2(210, 92), a, 1.0, 0.9, 480.0, {"at": clock, "wide": 45})
			await tester.frame("technique" if j == 1 and a > 1.0 else "", 0.1)
			snapshots += 1
			reviews.check(reviews.sample() != first, "equipment effect in both directions")
	s.field.missiles = []
	s.field.marks = []
	for size in [70, 100]:
		Profile.prefs.hud = size
		for id in ["gate", "heart"]:
			s.mode = "choose"
			s.cards = [id]
			await tester.frame("", 0.01)
			await tester.frame("", 0.5)
			var type = int(Lib.by_id[id].type)
			var origin = app.ui.deck.art_center(0)
			await tester.click("choose/0", "", 0.15)
			reviews.check(app.pick_pos.distance_to(origin) < 0.01 and app.pick_item == id and app.pick_glow > 0, "inventory flight " + id)
			var idx = s.slots[type].find(id)
			var dest = Vector2(576, 648) * (1.0 - size * 0.01) + app.ui.slot_point(type, idx) * size * 0.01
			reviews.check(idx >= 0 and dest.y > 560 and ((dest.x < 576) == (type == 0)), "HUD side " + id)
			await tester.frame("", app.pick_duration * 0.53)
			await tester.frame("", 0.45)
			reviews.check(app.pick_glow == 0.0, "clear feedback")
	s.mode = "choose"
	s.cards = ["food", "qp"]
	await tester.frame()
	await tester.frame()
	reviews.check(app.ui.deck.current.size() == 2 and not app.ui.labels.has("exclude"), "supply without exclusion")
	await tester.click("choose/1", "", 0.06)
	reviews.check(s.mode == "play" and s.pile_qp == 200, "take coins")
	app.go("home")
	reviews.check(Profile.account == prior, "no progression")
	print("ART frames=", snapshots, " attacks=9 equipment=6 UI scales 70/100")
