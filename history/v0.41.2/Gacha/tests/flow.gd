extends Node

var app
var view
var folder = ""
var checks = 0
var failures = []
var paths = []
var multi = false

func check(test, label):
	checks += 1
	if not test:
		failures.append(label)
		print("FAILED ", label)

func shot(key = "", dt = 0.21):
	app.now += dt
	app.ui.now = app.now
	if app.summons.screen:
		view = app.summons.screen
		view.set_process(false)
		view.step(dt)
		view.queue_redraw()
	else:
		view = null
		app.sync()
		app.ui.queue_redraw()
	for n in 3: await RenderingServer.frame_post_draw
	if folder and key:
		var dest = folder.path_join(key + ".png")
		check(get_viewport().get_texture().get_image().save_png(dest) == OK, "capture " + key)

func click(tag, key = "", dt = 0.25):
	var rect = view.hitboxes.get(tag, Rect2()) if view else app.ui.labels.get(tag, Rect2())
	var page = view.state if view else app.page
	check(rect.has_area(), "control " + tag + " / " + page)
	if not rect.has_area():
		await shot()
		return
	var p = rect.get_center()
	if view:
		check(view.hit(p) == tag, "hit " + tag)
		view.point(p, true)
		view.point(p, false)
		if app.summons.screen: app.summons.screen.motion(Vector2(7, 9))
	else:
		check(app.ui.at(p) == tag, "main hit " + tag)
		app.pointer_button(p, true)
		app.pointer_button(p, false)
	await shot(key, dt)

func test(root, args):
	app = root
	check(Profile.no_save, "no live profile")
	var account = Profile.account.duplicate(true)
	if "--out" in args:
		folder = args[args.find("--out") + 1]
		DirAccess.make_dir_recursive_absolute(folder)
	multi = "--zip-test" in args
	var service = app.summons.saved
	service.roller.rng.seed = 9082
	if multi and args[args.find("--zip-test") + 1] != "auto": service.root = args[args.find("--zip-test") + 1]
	await shot("Home")
	check(app.ui.cover.visible, "old cover")
	await click("spirit_pool", "Lobby", 1.2)
	check(view != null and not app.ui.visible and service.scanned, "screen opened")
	if not view:
		app.exit_game(1)
		return
	check(view.lib.ids.size() == (477 if multi else 1), "roster size")
	await click("import", "Packages")
	await click("rescan")
	await click("back", "Lobby", 3.0)
	await click("draw1")
	var issue = service.ledger.data.history.front().duplicate(true)
	await shot("Back", 1.32)
	check(view.state == "playing" and view.cards[0].face.texture == view.cards[0].back_tex, "class back")
	await shot("Half", 0.51)
	await shot("Open", 0.95)
	await shot("", 1.35)
	await shot("Single", 0.69)
	check(view.state == "results" and view.batch == issue, "full animation receipt")
	await click("replay")
	await click("skip")
	check(view.batch == issue and service.ledger.data.serial == 1, "skip exact")
	await shot("", 0.8)
	await click("card/0")
	await shot("Inspector", 0.9)
	check(view.table.opened and not view.table.is_back(), "inspect front")
	var start = view.stage
	if multi:
		await click("next_stage")
		check(view.stage != start, "stage changed")
		await click("prior_stage")
		check(view.stage == start, "stage restored")
	await click("flip")
	await shot("BackFace", 0.56)
	check(view.table.is_back(), "inspector back")
	view.point(Vector2(503, 399), true, true)
	view.motion(Vector2(446, 353))
	view.point(Vector2(446, 353), false, true)
	await shot("Rotate")
	check(view.table.pitch < - 0.1 and view.table.is_back(), "turn with right mouse")
	await click("reset")
	await click("plus")
	view.point(Vector2(312, 261), true)
	view.motion(Vector2(350, 302))
	view.point(Vector2(350, 302), false)
	await shot("Zoomed")
	check(view.table.anchor.y > 1 and view.table.requested > 1.3, "zoom and pan")
	await click("words")
	check(not view.show_words, "hide labels")
	await click("fit")
	await click("back")
	await click("lobby")
	await click("draw10")
	var expected = service.ledger.data.history.front().duplicate(true)
	view.request_draw(10, service.ticket())
	check(service.ledger.data.serial == 2, "no reentry")
	await click("skip")
	await shot("Ten", 1.14)
	check(view.batch == expected and expected.items.size() == 10, "ten draws")
	await click("replay")
	await shot("Circle", 0.59)
	for i in 10:
		await shot("", 1.6 if i else 2.3)
		check(view.sequence.index == i and view.cards[0].id == expected.items[i].id, "animation order " + str(i))
		view.dispatch("step")
		await shot("", 0.16)
	if view.state == "playing": view.skip()
	await shot("", 0.85)
	check(view.batch == expected and service.ledger.data.serial == 2, "replay last card")
	await click("collection", "Gallery")
	await click("history", "History")
	await click("record/0")
	await shot("", 0.86)
	check(view.batch == expected, "record order")
	for i in 3:
		if i: await click("collection")
		await click("card/" + str(i if multi else 0))
		await click("place")
		await click("put/" + str(i))
	await shot("Set", 2.9)
	check(service.session_home.size() == 3, "three slots")
	await click("home")
	await shot("Stack", 0.7)
	check(not app.summons.screen and app.ui.visible and not app.ui.cover.visible and not app.ui.deck.visible, "servants on main menu")
	for i in [2, 1]:
		var chosen = service.session_home[i].id
		await click("spirit_view/" + str(i), "Swap" + str(i), 0.27)
		check(app.summons.stack.locked(app.now), "motion")
		await shot("", 0.72)
		check(service.session_home[0].id == chosen, "promote")
	var original_stack = service.session_home.duplicate(true)
	var original_history = service.ledger.data.history.duplicate(true)
	await click("switch_display")
	check(app.ui.cover.visible and not app.summons.stack.visible, "switch to unconfigured concept art")
	await click("switch_display")
	check(app.summons.stack.visible and service.session_home == original_stack, "manual home preserved with stages")
	check(service.ledger.data.history == original_history, "switch does not pull")
	await click("spirit_view/0")
	check(view and view.state == "inspect", "front opens inspector")
	await click("back")
	check(not view, "return home")
	await click("spirit_setup")
	await click("old_home")
	await click("home")
	check(app.ui.cover.visible and not app.summons.stack.visible, "restore original cover")
	check(Profile.account == account, "game save unaffected")
	Profile.account.collection = {"ce5_009": 1, "ce5_081": 1, "ce5_048": 1}
	Profile.arrange(["ce5_009", "ce5_081", "ce5_048"])
	var arranged = Profile.displayed().duplicate()
	service.display_mode(true, true)
	await shot("Random")
	var random_stack = service.session_home.duplicate(true)
	var stream = service.roller.rng.state
	await click("switch_display")
	await click("switch_display")
	check(service.ledger.data.random and service.session_home == random_stack, "random display restored unchanged")
	check(service.roller.rng.state == stream and Profile.displayed() == arranged, "independent of draw RNG and concept set")
	await click("switch_display")
	check(Profile.displayed() == arranged and app.ui.deck.visible and not app.summons.stack.visible, "concept stack restored")
	await click("summon")
	check(app.page == "summon" and not view, "old summon")
	app.back()
	await shot()
	Profile.account = account
	print("SUMMON FLOW ", OS.get_name(), " multi=", multi, " checks=", checks, " failures=", failures)
	app.exit_game(0 if failures.is_empty() else 1)
