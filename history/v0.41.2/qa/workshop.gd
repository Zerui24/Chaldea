extends "res://qa/expansion.gd"

const Catalog = preload("res://system/catalog.gd")
var actor
var openings = 0
var replies = 0
var starts = 0

func mouse(pos):
	var ev = InputEventMouseMotion.new()
	ev.position = pos
	ev.global_position = pos
	app.qa_hold = false
	get_viewport().push_input(ev, true)
	app.qa_hold = true

func click(pos):
	mouse(pos)
	app.qa_hold = false
	for down in [true, false]:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = 1 if down else 0
		ev.position = pos
		ev.global_position = pos
		ev.pressed = down
		get_viewport().push_input(ev, true)
	app.qa_hold = true
	if app.workshop.keeper:
		actor = app.workshop.keeper
		actor.set_process(false)

func centre(key):
	var r = app.ui.labels.get(key, Rect2())
	verify(r.has_area() and app.ui.at(r.get_center()) == key, "target " + key + " at " + app.page)
	return r.get_center()

func advance(dt):
	var steps = maxi(1, ceili(dt * 60))
	for j in steps:
		app.qa_hold = false
		app._process(dt / steps)
		app.qa_hold = true
		if app.workshop.visible:
			app.workshop.speaker._process(dt / steps)
			actor._process(dt / steps)

func on_phase(phase):
	if phase == &"responding": starts += 1

func actor_point(uv):
	return actor.global_position + actor._area.position + actor._area.size * uv

func snap(tag, dt = 0.0):
	if dt: advance(dt)
	await frame(tag, 0.0)
	if app.workshop.visible:
		var pixels = actor._buffer.get_texture().get_image()
		var used = pixels.get_used_rect()
		print(tag, " ", actor.phase, " ", actor.elapsed, " reply ", actor.response_time, " [", actor_point(Vector2(used.position) / Vector2(pixels.get_size())), ",", actor_point(Vector2(used.end) / Vector2(pixels.get_size())), "]")

func open_workshop():
	click(centre("bench"))
	verify(app.page == "bench" and actor.phase == &"intro", "entry")
	app.workshop.speaker.silent_clock = true
	app.workshop.speaker.set_process(false)
	actor.greeting_finished.connect(func(): openings += 1)
	actor.response_finished.connect(func(): replies += 1)
	actor.phase_changed.connect(on_phase)
	verify(app.workshop.get_index() < app.ui.get_index(), "buttons drawn in foreground")
	verify(actor._buffer.transparent_bg and actor.render_width == 1120, "transparent rig")
	await frame("", 0.0)

func face():
	return actor_point(Vector2(0.51, 0.34))

func check_layout():
	for key in app.ui.labels:
		var button = app.ui.labels[key]
		verify(Rect2(0, 0, 1152, 648).encloses(button), key + " fits")
		if key == "back": continue
		verify(app.workshop.PANEL.encloses(button) and app.workshop.counter._has_point(button.get_center()), "menu gets first click " + key)
		verify(app.ui.workshop_help(key) != "", "hover text for " + key)
		for other in app.ui.labels:
			if other != key: verify(not button.intersects(app.ui.labels[other]), "non-overlap " + key + "/" + other)

func run_checks():
	verify(not app.workshop.keeper, "lazy mount")
	await open_workshop()
	var old = actor
	var audio = app.sound.music
	verify(app.sound.scene == "workshop", "workshop music")
	verify(app.ui.labels.size() == 11, "nine destinations, battle and back")
	check_layout()
	var account = Profile.account.duplicate(true)
	await snap("37-intro", 0.67)
	click(face())
	mouse(Vector2(1098, 582))
	await snap("37-welcome", 1.2)
	verify(actor.phase == &"intro" and not actor.respond(), "intro ignores face clicks")
	verify(not app.workshop.speaker.previous.has("tap"), "entry tap did not steal a response")
	verify(actor._pose.iris == Vector3.ZERO and actor._pose.head == Vector3.ZERO and actor._pose.torso == Vector3.ZERO, "intro no tracking")
	mouse(centre("codex"))
	await snap("37-hint", 1.12)
	verify(app.workshop.hint == "codex" and actor.phase == &"intro" and actor._pose.iris.is_zero_approx(), "intro hover text, no interruption")
	mouse(Vector2(34, 242))
	advance(1.609)
	verify(actor.phase == &"intro" and openings == 0, "4.599")
	advance(0.001)
	verify(actor.phase == &"idle" and openings == 1, "4.600")
	mouse(Vector2(1136, 124))
	await snap("37-idle", 0.65)
	verify(actor._pose.iris.x > 0.6 and actor._pose.head.x > 0.5 and actor._pose.torso.x > 0.4, "right tracking")
	var blank = actor_point(Vector2(0.09, 0.18))
	verify(not actor.hit_test(blank - actor.global_position), "clear margin")
	click(blank)
	click(Vector2(436, 580))
	click(Vector2(174, 557))
	verify(actor.phase == &"idle" and starts == 0, "transparent margin, counter and brass jar ignore clicks")
	verify(actor.hit_test(face() - actor.global_position), "face has alpha")
	click(face())
	verify(actor.phase == &"responding" and starts == 1, "native GUI click")
	mouse(Vector2(10, 148))
	await snap("37-click", 1.31)
	verify(actor._pose.iris.x < - 0.6 and actor._pose.head.x < - 0.5 and actor._pose.torso.x < - 0.4, "tracks left while speaking")
	verify(actor._pose._p[28] > 0.97 and app.workshop.speaker.category == "tap" and is_equal_approx(actor._pose._p[21], clampf(actor._pose.vowel * 0.98 + 0.014, 0.0, 1.0)), "hand on hip and lips follow tap dialogue")
	var clock = actor.elapsed
	for i in 7: click(face())
	verify(is_equal_approx(actor.response_time, 1.31) and is_equal_approx(clock, actor.elapsed) and starts == 1, "no reset from repeated click")
	mouse(centre("vinci"))
	await snap("37-response", 1.22)
	verify(actor._pose.iris.x > 0.6 and actor._pose.head.x > 0.5 and actor._pose.torso.x > 0.4 and app.workshop.hint == "vinci", "right while responding")
	advance(2.789)
	verify(actor.phase == &"responding" and replies == 0, "5.319")
	advance(0.001)
	verify(actor.phase == &"idle" and replies == 1 and is_equal_approx(actor.elapsed, 5.97), "5.320 and continuous breathing")
	advance(0.6)
	verify(actor.phase == &"idle" and starts == 1, "held row does not replay")
	click(centre("vinci"))
	await frame("", 0.0)
	verify(app.page == "bench" and Profile.account == account, "locked stone store")
	for key in ["strengthen", "shop", "grail", "vinci", "materials", "codex", "bestiary", "combos", "achievements", "formation"]:
		mouse(centre(key))
		advance(0.05)
		verify(app.workshop.hint == key, "hover changes immediately " + key)
	verify(starts == 1, "passing over rows doesn't start an action")
	advance(0.23)
	verify(starts == 2 and actor.phase == &"responding", "hover response")
	mouse(centre("materials"))
	await snap("37-materials", 1.88)
	verify(app.workshop.hint == "materials" and starts == 2 and actor.response_time > 1.88, "move between rows without reset")
	Profile.account.parts = 3
	Profile.account.qp = 1400
	Profile.account.owned = [5, 0, 1, 2]
	click(centre("vinci"))
	await snap("37-stone", 0.41)
	check_layout()
	verify(app.page == "vinci" and old == actor and actor.response_time > 2.29 and starts == 2, "one actor through store")
	verify(app.sound.music == audio and not app.workshop.hint, "no music restart or stale hint")
	var chosen = app.menu.stone_id
	app.dispatch("stone_id/3")
	await frame("", 0)
	verify(not app.ui.labels.has("stone_id/3") and app.menu.stone_id == chosen, "unrecruited characters have no stone selector")
	click(centre("stone_id/1"))
	await snap("37-select", 0.5)
	verify(app.menu.stone_id == 1 and starts == 2, "change selection while responding")
	advance(3.1)
	mouse(Vector2(743, 245))
	await frame("", 0)
	verify(actor.phase == &"idle" and replies == 2, "settles in store")
	app.modal = "settings"
	app.sync()
	await frame("", 0)
	click(face())
	verify(not actor.interaction_enabled and actor.phase == &"idle", "blocking dialog")
	app.back()
	await frame("", 0)
	verify(actor.interaction_enabled, "restores interaction")
	click(centre("stone"))
	await frame("", 0)
	verify(app.page == "talents" and Profile.account.stones == [1] and Profile.account.qp == 200, "single purchase exactly once")
	verify(actor.is_processing_input() and app.workshop.visible and actor._buffer.render_target_update_mode != SubViewport.UPDATE_DISABLED, "talents keep the actor active")
	click(centre("back"))
	await frame("", 0)
	verify(app.page == "vinci" and actor == old and app.ui.labels.has("talents") and not app.ui.labels.has("stone"), "owned stone and talent entry")
	click(centre("stone_id/2"))
	await frame("", 0)
	verify(not app.ui.labels.has("stone") and not Profile.stone(2) and not Profile.stone(1) and Profile.account.qp == 200, "insufficient QP and no double purchase")
	var locked_button = app.workshop.STONE_ACTION.get_center()
	mouse(locked_button)
	advance(0.08)
	verify(app.workshop.hint == "stone" and app.ui.workshop_help("stone").contains("1,000"), "unaffordable stone hint")
	click(locked_button)
	verify(app.page == "vinci" and Profile.account.qp == 200, "explain a disabled button without activating it")
	click(centre("back"))
	await frame("", 0)
	verify(app.page == "bench" and old == actor and openings == 1, "back from store no intro")
	for key in ["shop", "bestiary", "materials", "codex", "grail", "combos", "strengthen", "achievements"]:
		var elapsed = actor.elapsed
		click(centre(key))
		await frame("", 0)
		verify(app.page == ("talents" if key == "strengthen" else key) and app.workshop.visible, "open " + key)
		app.back()
		actor.set_process(false)
		await frame("", 0)
		verify(app.page == "bench" and actor == old and actor.elapsed == elapsed and app.sound.music == audio, "resume from " + key)
	click(centre("back"))
	await frame("", 0)
	verify(app.page == "home" and not app.workshop.keeper and not app.workshop.visible and app.sound.scene == "menu", "released on exit")
	await open_workshop()
	verify(is_zero_approx(actor.elapsed) and actor.phase == &"intro", "re-entry replays")
	advance(0.56)
	click(centre("vinci"))
	await frame("", 0)
	verify(app.page == "vinci" and actor.elapsed > 0.55 and actor.phase == &"intro", "store during opening")
	mouse(centre("stone_id/1"))
	advance(4.04)
	verify(actor.phase == &"idle" and openings == 2, "complete second opening")
	advance(0.06)
	verify(actor.phase == &"responding" and starts == 3, "steady hover replies when opening ends")
	click(centre("back"))
	await frame("", 0)
	click(centre("formation"))
	await frame("", 0)
	verify(app.page == "formation" and not app.workshop.keeper, "no keeper in formation")

func test(root, args):
	app = root
	shots = "--capture" in args
	verify(Profile.no_save, "isolated profile")
	Profile.account = Profile.blank()
	await frame("37-home")
	if "--live" in args:
		await live_windows()
		return
	await run_checks()
	print("WORKSHOP checks=", total, " openings=", openings, " starts=", starts, " replies=", replies, " failures=", fails)
	app.exit_game(1 if fails else 0)

func live_windows():
	Profile.account.parts = 3
	Profile.account.owned = [5, 0, 1, 2, 3, 4]
	Profile.account.qp = 6000
	await open_workshop()
	app.workshop.speaker.silent_clock = false
	app.workshop.speaker.set_process(true)
	actor.set_process(true)
	app.qa_hold = false
	var original = actor
	var deadline = Time.get_ticks_msec() + 390000
	for dims in [Vector2i(1600, 900), Vector2i(1280, 800), Vector2i(768, 432)]:
		get_window().size = dims
		for j in 4: await RenderingServer.frame_post_draw
		var view = get_viewport().get_texture().get_image()
		var actual = view.get_size()
		print("viewport ", dims, " actual ", actual, " scale ", get_viewport().get_screen_transform())
		var factor = minf(dims.x / 1152.0, dims.y / 648.0)
		var expected = Vector2(1152, 648) * factor
		var mapping = get_viewport().get_screen_transform()
		verify((Vector2(actual) - expected).length() < 2, "content size " + str(dims))
		verify(mapping.origin.distance_to((Vector2(dims) - expected) * 0.5) < 2, "letterbox " + str(dims))
		var raw = InputEventMouseMotion.new()
		raw.position = mapping * centre("codex")
		raw.global_position = raw.position
		get_viewport().push_input(raw, false)
		print("pointer ", raw.position, " -> ", app.ui.cursor, " target ", app.ui.at(app.ui.cursor))
		verify(app.ui.at(app.ui.cursor) == "codex", "pointer mapping " + str(dims))
		mouse(Vector2(82, 220))
		app.qa_hold = false
		check_layout()
		if shots: verify(view.save_jpg("user://new-37-" + str(dims.x) + ".jpg", 0.96) == OK, "capture window")
	while actor.phase == &"intro" and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
	print("greeting ", actor.phase, " ", actor.elapsed)
	verify(actor.phase == &"idle" and openings == 1, "engine clock completes greeting")
	mouse(centre("vinci"))
	app.qa_hold = false
	while actor.phase == &"idle" and Time.get_ticks_msec() < deadline: await get_tree().process_frame
	print("hover ", actor.phase, " ", actor.response_time)
	verify(starts == 1, "engine hover")
	click(centre("vinci"))
	actor.set_process(true)
	app.qa_hold = false
	await RenderingServer.frame_post_draw
	verify(actor == original and actor.phase == &"responding" and app.page == "vinci", "live store")
	mouse(Vector2(50, 307))
	app.qa_hold = false
	while actor.phase == &"responding" and Time.get_ticks_msec() < deadline: await get_tree().process_frame
	print("recovery ", actor.phase, " ", actor._pose.iris)
	verify(actor.phase == &"idle" and replies == 1 and actor._pose.iris.x < - 0.6, "live recovery")
	await RenderingServer.frame_post_draw
	click(face())
	actor.set_process(true)
	app.qa_hold = false
	verify(starts == 2, "live click at new size")
	while actor.phase == &"responding" and Time.get_ticks_msec() < deadline: await get_tree().process_frame
	app.qa_hold = true
	verify(openings == 1 and replies == 2 and actor.phase == &"idle", "native clocks finish")
	print("LIVE checks=", total, " openings=", openings, " replies=", replies, " failures=", fails)
	app.exit_game(1 if fails else 0)
