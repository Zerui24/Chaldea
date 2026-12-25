extends Node

var app
var checks
const DT = 1.0 / 60

func press(code, down = true):
	var e = InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func tap(code):
	press(code)
	press(code, false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw

func test(tester):
	checks = tester
	app = tester.app
	var before = Profile.account.duplicate(true)
	app.qa_hold = false
	await tap(KEY_F8)
	checks.check(app.ui.visible and app.page == "home" and not app.modal, "F8 does not open the lab")
	await tap(KEY_ENTER)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	await tap(KEY_ENTER)
	checks.check(app.s and app.hero == 1, "real keyboard starts Okita")
	if not app.s: return
	press(KEY_D)
	for j in 11: await get_tree().physics_frame
	press(KEY_D, false)
	var s = app.s
	checks.check(s.t > 0 and s.p.pos.x > 0, "actual physics moves player")
	await tap(KEY_F)
	await tap(KEY_ESCAPE)
	var frozen = s.t
	for j in 5: await get_tree().physics_frame
	checks.check(s.t == frozen and s.mode == "pause" and app.sound.duck and s.speed == 2, "pause time and audio")
	await tap(KEY_ESCAPE)
	await get_tree().physics_frame
	await get_tree().physics_frame
	checks.check(s.t > frozen and not app.sound.duck, "continue without catch-up")
	s.p.np = 100
	await tap(KEY_SPACE)
	var cast_from = s.p.pos
	checks.check(s.mode == "aim" and app.ui.labels.has("cancel_aim") and app.ui.labels.has("cast"), "Okita input enters stop time")
	app.pointer_move(Vector2(576, 22))
	checks.check(s.skill.destination(s, s.aim).distance_to(cast_from - Vector2(0.0, 300.0)) < 0.01, "full upward pointer travel")
	await tap(KEY_ESCAPE)
	checks.check(s.mode == "play" and s.p.pos == cast_from and s.p.np == 100, "cancel with ESC")
	await tap(KEY_SPACE)
	var pointer = Vector2(576, 625)
	app.pointer_move(pointer)
	checks.check(app.ui.at(pointer) == "" and s.skill.destination(s, s.aim).distance_to(cast_from + Vector2(0.0, 300.0)) < 0.01, "bottom edge stays actionable")
	app.pointer_button(pointer, true)
	app.pointer_button(pointer, false)
	checks.check(s.np and s.np.landing.distance_to(cast_from + Vector2(0.0, 300.0)) < 0.01, "pointer casts")
	for j in 9: await get_tree().physics_frame
	checks.check(s.p.pos.distance_to(cast_from + Vector2(0.0, 300.0)) < 0.01 and s.np and s.np.phase == 0, "real physics reaches landing before any flash")
	for j in 53: await get_tree().physics_frame
	checks.check(not s.np and s.p.pos.distance_to(cast_from + Vector2(0.0, 300.0)) < 0.01 and s.casts == 1, "player remains at landing")
	app.qa_hold = true
	app.go("home")
	checks.check(Profile.account.runs == before.runs + 1, "settled")
	tester.capture = "--capture" in OS.get_cmdline_user_args()
	app.hero = 4
	app.start(0)
	s = app.s
	for i in 4:
		for k in 84: s.tick(DT)
		s.p.np = 100
		s.cast()
		s.aim.a = i * PI / 2
		s.cast()
		for j in 55: s.tick(DT)
		await tester.frame("aimed" + str(i))
		checks.check(s.np and s.np.phase >= 1, "aimed shot " + str(i))
	app.go("home")
	app.start()
	s = app.s
	var count = 0
	for entry in Lib.archive:
		if entry.boss >= 0: continue
		for role in entry.roles:
			var e = s.make_pillar(1) if entry.get("pillar", false) else s.add(int(role), 0, int(entry.get("id", 0)))
			e.pos = Vector2((count % 10 - 4.5) * 99, (floori(count * 0.1) - 2) * 88)
			e.h = 0
			count += 1
	s.collect_dead()
	checks.check(s.deaths.size() == count, "every enemy category")
	s.step_fx(0.084)
	await tester.frame("ash")
	s.step_fx(0.12)
	checks.check(s.deaths.is_empty(), "normal death duration")
	var total = 0
	var cups = 0
	var missions = 0
	for part in 3:
		if part:
			await tester.click("continue_part")
			checks.check(app.page == "stages" and app.menu.chapter == part, "next chapter selection")
			await tester.click("start")
			s = app.s
			if not s: return
		checks.check(s.part == part and s.t == 0 and s.level == 1, "new part reset " + str(part))
		s.chests.clear()
		s.loot.clear()
		s.pots.clear()
		s.p.inv = 800
		for local in 3:
			var i = part * 3 + local
			if not s.boss: s.encounter()
			var b = s.boss
			checks.check(b.index == i, "chapter boss " + str(i))
			b.spell = s.Boss.spell(i, 1, b.e.pos, s.p.pos)
			b.spell.age = b.spell.skill.windup - 0.06
			await tester.frame()
			b.e.h = 0
			s.tick(DT)
			for j in 6: s.tick(DT)
			checks.check(s.shift and s.deaths.size() == 1 and s.deaths[0].frame >= 0, "boss death " + str(i))
			await tester.frame("vanish_final" if i == 8 else "")
			for j in 130: s.tick(DT)
			checks.check(s.cleared == local + 1 and not s.deaths, "next wave " + str(i))
		total += s.cleared
		cups += s.cups
		missions += s.orders.total
		await tester.frame("victory" + str(part))
		checks.check(s.outcome == "win" and s.cups == [6, 9, 14][part] + s.orders.total, "rendered victory " + str(part))
		checks.check(Profile.account.parts == part + 1 and Profile.vinci_open(), "unlock after part " + str(part))
	checks.check(total == 9 and cups == 29 + missions and Profile.account.cups == before.cups + 29 + missions, "campaign total")
	await tester.click("home")
	checks.check(not app.s and not app.image.visible, "return from final")
	await tester.click("bench")
	await tester.click("vinci")
	checks.check(app.page == "vinci", "first clear opens Da Vinci")
	print("LIVE hero input OK, mobs=", count, " bosses=", total, " cups=", cups)
