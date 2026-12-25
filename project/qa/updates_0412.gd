extends "res://qa/screens.gd"

func wheel(count):
	var e = InputEventMouseButton.new()
	e.position = app.ui.scroll_rect.get_center()
	e.button_index = MOUSE_BUTTON_WHEEL_DOWN if count > 0 else MOUSE_BUTTON_WHEEL_UP
	e.factor = abs(count)
	e.pressed = true
	app.qa_hold = false
	app._input(e)
	app.qa_hold = true
	await frame()

func drag_to(a, b):
	app.pointer_move(a)
	app.pointer_button(a, true)
	app.pointer_move(b)
	app.pointer_button(b, false)
	await frame()

func check_growth():
	var legacy = Profile.blank()
	legacy.schema = 40
	legacy.levels.resize(9)
	legacy.levels[3] = 2
	legacy.qp = 2131
	check(Profile.valid(legacy), "schema 40 accepted")
	var upgraded = Profile.normalize(legacy)
	check(legacy.levels.size() == 9 and legacy.schema == 40, "migration does not change the old dictionary")
	check(upgraded.schema == 41 and upgraded.levels.size() == 15 and upgraded.levels[3] == 2 and upgraded.qp == 2131, "profile carries old upgrades")
	check(upgraded.levels.slice(9) == [0, 0, 0, 0, 0, 0], "new slots default to zero")
	check(Profile.valid(upgraded), "schema 41 accepted")
	upgraded.levels[9] = 6
	check(not Profile.valid(upgraded), "regen cap checked on import")
	Profile.account = Profile.blank()
	Profile.account.qp = 500000
	for i in Lib.perks.size():
		for j in int(Lib.perks[i][1]): check(Profile.purchase(i), "purchase %d-%d" % [i, j])
		check(not Profile.purchase(i), "reject over cap " + str(i))
	var run = preload("res://battle/run.gd").new(5, -1, 357)
	check(is_equal_approx(run.p.charge, run.hero.charge * 1.15) and is_equal_approx(run.area(), 1.1), "charge and area")
	check(run.skips == Lib.cfg.skips + 2 and run.bans == Lib.cfg.bans + 2, "skip and ban counters")
	run.p.hp = 15.0
	run.t = 9.99
	run.statuses()
	check(run.p.hp == 15.0, "first tick not early")
	run.t = 10.0
	run.statuses()
	run.statuses()
	check(is_equal_approx(run.p.hp, 21.0), "single regen tick with healing bonus")
	run.p.hp = run.p.max - 1
	run.t = 20.0
	run.statuses()
	check(run.p.hp == run.p.max, "healing cap")
	run.t = 30.0
	run.statuses()
	run.p.hp = 9.0
	run.t = 31.0
	run.statuses()
	check(run.p.hp == 9.0, "no banking")
	run.p.hp = 0.0
	run.t = 40.0
	run.statuses()
	check(run.p.hp == 0.0, "no resurrection")
	var spent = Profile.spent()
	check(Profile.refund() == spent and Profile.spent() == 0 and Profile.account.qp == 500000, "all upgrades refundable")

func test(controller, args):
	app = controller
	capture = "--capture" in args
	check(Profile.no_save, "test storage")
	check_growth()
	preload("res://qa/migrate_0412.gd").audit(check)
	Profile.account = Profile.blank()
	Profile.account.qp = 34500
	Profile.account.cups = 59
	await frame("412-home")
	for cmd in ["grail", "achievements", "drills", "guide", "unlock_test"]:
		check(not app.ui.labels.has(cmd), "removed home link " + cmd)
	await key(KEY_F8)
	check(not app.modal and app.page == "home" and app.ui.visible, "no rig inspector")
	await click("switch_display", "412-empty")
	check(app.ui.labels.has("spirit_empty"), "home toggle into uncollected mode")
	await click("switch_display")
	check(not app.ui.labels.has("spirit_empty"), "home toggle back")
	await click("exit_title", "412-quit")
	await click("close")
	check(app.page == "home" and not app.modal, "cancel exit")
	await click("settings", "412-settings")
	var volume = Profile.prefs.voice
	await click("voice_toggle")
	check(Profile.prefs.voice == 0, "disable dialogue")
	await click("voice_toggle")
	check(Profile.prefs.voice == volume, "remember voice level")
	await click("controls", "412-controls")
	await click("close")
	await click("testing", "412-tests")
	await click("drills")
	await click("back")
	check(app.modal == "testing" and not app.training, "drill selector back")
	await click("close")
	await click("close")
	await click("bench", "412-workshop")
	var stage = app.workshop
	var actor = stage.keeper
	var music = app.sound.music
	var dialogue = stage.speaker
	dialogue.silent_clock = true
	check(app.sound.visiting and app.sound.history.count("workshop_entry") == 1, "workshop arrival")
	check(dialogue.category == "entry" and dialogue.stream != null and dialogue.audible, "greeting")
	for series in dialogue.lines.values():
		for entry in series:
			var file = load(dialogue.DIRECTORY + entry.id + ".ogg")
			check(not file.loop and absf(file.get_length() - entry.mouth.size() / 30.0) < 0.08 and entry.zh, "voice file " + entry.id)
	await click("shop", "412-qp")
	var serial = dialogue.serial
	await wheel(2)
	check(app.scroll > 0 and dialogue.serial == serial, "mouse wheel does not speak")
	await click("workshop_jump/9", "412-extra")
	check(app.ui.labels.has("buy/9"), "new upgrades visible")
	var funds = Profile.account.qp
	var start_y = app.scroll
	var pos = app.ui.labels["buy/10"].get_center()
	await drag_to(pos, pos - Vector2(0, 29))
	check(app.scroll > start_y and Profile.account.qp == funds, "dragging across the price never buys")
	var thumb = app.ui.scroll_handle.get_center()
	await drag_to(thumb, thumb - Vector2(0, 500))
	check(is_zero_approx(app.scroll) and app.ui.labels.has("buy/0") and not app.ui.labels.has("buy/10"), "drag scroll thumb and clip hidden upgrades")
	await click("workshop_jump/9")
	app.ui.focus = "buy/9"
	await key(KEY_HOME)
	await key(KEY_ENTER)
	check(Profile.account.qp == funds and app.ui.focus == "", "scrolling away cannot buy a hidden item")
	await click("workshop_jump/9")
	await click("buy/9")
	check(Profile.account.levels[9] == 1, "heal upgrade")
	check(app.sound.history.has("workshop_upgrade"), "outside-battle upgrade cue")
	dialogue._process(0.25)
	check(dialogue.category == "heal", "repair voice")
	await key(KEY_END, "412-more")
	check(app.ui.labels.has("buy/14"), "last upgrade accessible")
	await click("buy/14")
	await click("refund")
	await click("accept")
	check(Profile.account.qp == 34500, "refund via UI")
	var old_y = app.scroll
	await click("bench")
	await click("shop")
	check(is_equal_approx(app.scroll, old_y) and app.ui.labels.has("buy/14"), "restore list position on in-visit return")
	await click("bench")
	await click("grail", "412-grail")
	await click("recruit/1")
	check(Profile.available(1), "recruit on right")
	await key(KEY_END, "412-grail-more")
	check(stage.visible and app.sound.music == music and stage.keeper == actor, "same visit and music")
	await click("back")
	Profile.account.unlocked.append(Profile.Catalog.ACHIEVEMENTS[0][0])
	await click("achievements", "412-medals")
	await click("reward/0")
	check(Profile.account.claimed.size() == 1, "claim individual prize")
	await click("achievement_tab/1", "412-kills")
	await key(KEY_END)
	await click("back")
	for name in ["materials", "strengthen"]:
		await click(name, "412-" + name)
		check(stage.visible and stage.keeper == actor and music == app.sound.music and app.sound.scene == "workshop", "same visit " + name)
		for cmd in app.ui.labels:
			if cmd != "back": check(stage.panel_rect().encloses(app.ui.labels[cmd]), "contained in pane " + name + " " + cmd)
		if name == "strengthen":
			await click("node/5")
			await click("materials/" + Profile.Catalog.cost(app.menu.stone_id, 5).keys()[0])
			check(app.ui.labels.has("materials/" + app.menu.material), "selected material visible when reached from a cost")
			await click("tree_return")
			check(app.page == "talents" and app.menu.node == 5, "same selected talent after material inquiry")
		await click("back")
	await click("back")
	check(not app.sound.visiting, "end of visit cancels the bell")
	check(not stage.keeper and not dialogue.playing and dialogue.current.is_empty(), "leave stops speaker")
	check(not stage.positions and not app.ui.stage_area.visible, "visit state cleared")
	await click("bench")
	await click("shop")
	check(is_zero_approx(app.scroll), "fresh visit starts at the top")
	await click("back")
	await click("back")
	await click("records")
	for name in ["combos", "codex", "bestiary"]:
		await click("codex/0" if name == "codex" else name, "412-" + name)
		check(not stage.visible and not stage.keeper and app.sound.scene == "archive", "separate archive " + name)
		for cmd in app.ui.labels:
			if cmd != "back": check(app.ui.RECORD_PANE.encloses(app.ui.labels[cmd]), "contained in archive " + name + " " + cmd)
		if name == "codex":
			await click("detail/" + Lib.groups[0][0], "412-item")
			await click("level/6")
			check(app.modal == "detail" and app.detail_rank == 6 and not stage.keeper, "in-pane rank comparison")
			await click("close")
		elif name == "bestiary":
			check(app.ui.stage_area.visible and app.ui.fig.is_inside_tree(), "clipped live mob stage")
			await click("category/3")
			await click("skill/1", "412-spell")
			check(app.preview.zones.size() > 0 and app.ui.stage_area.visible, "live spell example")
		await click("back")
	await click("back")
	print("WORKSHOP CHECKS ", assertions, " FAIL ", failed)
	app.exit_game(1 if failed else 0)
