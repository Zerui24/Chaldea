extends "res://qa/screens.gd"

func archive_flow():
	check(app.ui.labels.has("records"), "main menu has archive")
	await click("records", "042-records")
	check(not app.workshop.visible and not app.workshop.keeper and app.sound.scene == "archive", "dedicated archive stage and music")
	for row in app.ui.ARCHIVE_SECTIONS:
		check(app.ui.labels.has(row[0]) and app.ui.RECORD_PANE.encloses(app.ui.labels[row[0]]), "right-side entry " + row[0])
	var stand = Node2D.new()
	app.ui.set_archive_presenter(stand)
	check(app.ui.archive_host.visible and stand.get_parent() == app.ui.archive_host, "host accepts a future presenter")
	app.ui.set_archive_presenter(null)
	check(not app.ui.archive_host.visible, "illustration returns on detach")
	await click("codex/3", "042-weapons")
	check(app.tab == 3 and app.ui.window.visible and not app.workshop.visible, "weapon library")
	await key(KEY_END, "042-weapons-last")
	await click("detail/arm_heavy", "042-weapon-info")
	await click("level/6", "042-weapon-info-max")
	check(app.detail_rank == 6 and app.modal == "detail" and not app.ui.window.visible, "exclusive weapon rank comparison")
	await click("close")
	await click("combos", "042-links")
	await key(KEY_ESCAPE)
	check(app.page == "codex" and app.tab == 3 and app.scroll > 0, "link page returns to weapon scroll")
	await click("records")
	for index in 3:
		await click("codex/" + str(index), "042-gear-" + str(index))
		check(app.tab == index and app.page == "codex", "archive routing " + str(index))
		check(app.ui.book.rows.size() > 0 and not app.ui.labels.has("detail/oath"), "attack removed")
		await click("back")
	await click("combos")
	await click("back")
	check(app.page == "records", "return from links")
	await click("bestiary", "042-enemy")
	check(app.ui.stage_area.visible and app.ui.fig.is_inside_tree(), "live enemy stage")
	await click("category/3")
	await click("skill/1", "042-boss")
	check(app.preview.zones.size() > 0 and app.ui.stage_area.visible, "boss pattern preview")
	await click("back")
	await click("back")
	check(app.page == "home" and not app.ui.stage_area.visible and not app.ui.archive_host.visible, "archive closes cleanly")
	await click("bench", "042-bench")
	check(app.workshop.visible and not app.ui.labels.has("codex") and not app.ui.labels.has("combos") and not app.ui.labels.has("bestiary"), "workshop has no archive controls")
	await click("back")
	check(app.page == "home" and not app.workshop.keeper, "shop closes normally")

func lance_preview(args):
	Profile.account = Profile.blank()
	Profile.account.owned = range(9)
	Profile.account.stones = range(9)
	app.go("formation")
	app.set_hero(7)
	app.demo = 2
	app.demo_at = app.now
	await frame("042-pose", 57.0 / 116.0 * Lib.roster[7].delay)
	app.start()
	var s = app.s
	s.clear_rounds()
	s.pots.clear()
	s.t = 6.0
	s.p.crit = 0
	s.p.np = 45
	s.cd = 0
	for id in ["katana","twins","keys","chain","gate","might","book","steel","heart","magnet"]: s.gear_slot(id)
	for point in [Vector2(-132, 0),Vector2(-221, 9),Vector2(169,2),Vector2(285, -135),Vector2(-320,-128),Vector2(358,150),Vector2(-348,119)]:
		var e = s.add(0,0)
		e.pos = s.p.pos + point
		e.h = 2000
		e.max = e.h
		e.v = 0
		e.face = -sign(point.x)
	s.toast = {}
	s.main_hand.start(s)
	var c = s.attack
	for i in 116:
		var dt = (float(i) + 0.15) / 116.0 * c.duration - c.time
		s.t += dt
		s.main_hand.advance(s, dt)
		if "--movie" in args or i in [0,41,51,57,80]:
			await frame("042-sweep-%03d" % i, dt)
	s.mode = "pause"
	await frame("042-pause")
	check(s.offense().size() == 6 and s.equipped().size() == 11, "one weapon and ten cards shown")
	if "--movie" in args: return
	s.mode = "play"
	s.attack = {}
	s.cd = 0
	s.p.np = 100
	s.enemies.clear()
	for side in [Vector2.UP, Vector2.DOWN, Vector2(1,1).normalized(), Vector2.RIGHT]:
		s.texts.clear()
		s.p.face = 1
		var e = s.add(0,0)
		e.pos = s.p.pos + side*231
		e.h = 2000
		e.max = e.h
		s.main_hand.start(s)
		check(not s.attack.is_empty(), "autotarget for " + str(side))
		s.main_hand.advance(s, s.attack.duration*57.3/116)
		check(e.h < e.max, "damaged along rendered shaft " + str(side))
		await frame("042-aim-" + str(s.attack.serial))
		s.main_hand.advance(s, s.attack.duration - s.attack.time)
		s.enemies.clear()
	s.texts.clear()
	s.p.moving = true
	for i in [0, 13, 28, 42]:
		s.p.walk = i/56.0
		await frame("042-step-" + str(i))
	s.p.moving = false
	s.cast()
	s.aim.a = PI
	s.cast()
	s.np_tick(1.051)
	await frame("042-np")
	s.np_tick(0.25)
	await frame("042-np2")
	s.np_tick(0.9)
	check(s.np.is_empty(), "returns to ready after NP")

func test(controller, args):
	app = controller
	capture = "--capture" in args
	check(Profile.no_save, "isolated QA")
	await frame("042-home")
	if "--movie" not in args: await archive_flow()
	await lance_preview(args)
	print("QA042 ", OS.get_name(), " checks=", assertions, " failures=", failed)
	app.exit_game(0 if failed.is_empty() else 1)
