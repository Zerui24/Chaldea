extends Node

var app
var failed = []
var assertions = 0
var capture = false
var wine = false
const DT = 1.0 / 60.0

func check(ok, label):
	assertions += 1
	if not ok:
		failed.append(str(label))
		push_error("QA failed: " + str(label))

func test(controller, args):
	app = controller
	capture = "--qa-scenes" in args
	wine = "--qa-windows" in args
	if Lib.problem:
		print("Pack error ", Lib.problem)
		app.exit_game(1)
		return
	check(Profile.no_save, "isolated QA")
	check(Profile.account.owned == [5] and app.hero == 5, "new account starts on Mash")
	if "--qa-flow" in args or wine:
		await starter()
	Profile.account.owned = range(9)
	if wine: preload("res://qa/storage.gd").audit(check)
	if "--qa-art" in args:
		var art = preload("res://qa/art.gd").new()
		add_child(art)
		await art.test(self)
	elif "--qa-live" in args:
		app.set_hero(0)
		var live = preload("res://qa/live.gd").new()
		add_child(live)
		await live.test(self)
	elif "--qa-atlas" in args:
		var atlas = preload("res://qa/atlas.gd").new()
		add_child(atlas)
		app.ui.hide()
		var correct = await atlas.test()
		check(correct, "atlas pixels and anchors")
	elif "--qa-gallery" in args:
		capture = true
		await gallery()
	elif "--qa-stress" in args:
		await stress()
	else:
		await menus()
		await combat()
		if capture:
			await gallery()
	print("SCREENS ", OS.get_name(), " checks=", assertions, " failures=", failed)
	app.exit_game(0 if failed.is_empty() else 1)

func frame(id = "", advance = 0.45):
	app.now += advance
	app.ui.now = app.now
	app.pick_glow = maxf(0, app.pick_glow - advance)
	app.sync()
	app.render_world()
	app.ui.queue_redraw()
	await RenderingServer.frame_post_draw
	if app.ui.window.visible or id: await RenderingServer.frame_post_draw
	if id and (capture or wine and id in ["title", "battle", "dragon1", "return", "wheel"]):
		var path = OS.get_user_data_dir().path_join("qa-" + id + ".png")
		var img = get_viewport().get_texture().get_image()
		check(img.save_png(path) == OK, "save " + id)
		print("SNAP ", id, " ", img.get_size(), " controls=", app.ui.buttons.size())

func click(cmd, id = "", advance = 0.45):
	if not app.ui.labels.has(cmd):
		check(false, "no button " + cmd + " on " + app.current_code + " " + str(app.ui.labels.keys()))
		return
	var pos = app.ui.labels[cmd].get_center()
	check(app.ui.at(pos) == cmd, "hit " + cmd)
	app.pointer_move(pos)
	app.pointer_button(pos, true)
	app.pointer_button(pos, false)
	await frame(id, advance)

func key(code, id = ""):
	var e = InputEventKey.new()
	e.keycode = code
	e.pressed = true
	app.keyboard(e)
	await frame(id)

func starter():
	await frame()
	check(app.ui.cover.visible and not app.ui.deck.visible and not app.ui.labels.has("show_off/0"), "fresh home is the card reverse")
	await click("edit_cover")
	check(app.page == "showcase" and app.ui.cover.visible and not app.menu.draft, "no fake collection on default cover")
	await click("save_display")
	check(app.page == "home" and Profile.account.auto_show and not Profile.displayed(), "empty editor keeps automatic first draw")
	await click("formation", "first_mash")
	check(app.hero == 5 and app.ui.labels.has("stages") and app.ui.labels.has("hero/5"), "can deploy Mash")
	for i in [1, 2, 3, 4, 6, 7, 8, 0]:
		app.dispatch("hero/" + str(i))
		check(app.hero == 5 and not app.ui.labels.has("hero/" + str(i)) and Profile.prefs.hero == 5, "no locked hero preview " + str(i))
	for code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		await key(code)
		check(app.hero == 5, "one selection " + str(code))
	app.hero = 0
	app.start(0)
	check(not app.s and app.page == "formation", "locked Saber cannot enter drill")
	app.go("formation")
	await frame()
	check(app.hero == 5, "invalid selection restored")
	await click("back")
	await click("bench")
	await click("grail", "new_shop")
	app.scroll_to(4 * 114)
	await frame()
	check(not app.ui.labels.has("recruit/5"), "starter is absent from store")
	Profile.account.cups = 34
	await frame()
	await click("recruit/0")
	check(Profile.account.cups == 0 and Profile.account.owned == [5, 0] and app.hero == 0, "buy Saber once via real button")
	await click("deploy/0")
	check(app.ui.labels.has("hero/5") and app.ui.labels.has("hero/0") and not app.ui.labels.has("hero/1"), "Saber appears after purchase")
	await key(KEY_RIGHT)
	check(app.hero == 5, "arrow wraps through purchased servants")
	await key(KEY_LEFT)
	check(app.hero == 0, "arrow skips locked servants")
	await click("back")
	await click("bench")
	await click("grail")
	for id in [1, 2, 3, 4, 6, 7, 8]:
		app.scroll_to(Profile.Catalog.SHOP_IDS.find(id) * 114)
		Profile.account.cups = Profile.Catalog.PRICES[id]
		await frame()
		await click("recruit/" + str(id))
		check(Profile.account.cups == 0 and Profile.available(id) and app.ui.labels.has("deploy/" + str(id)), "live purchase " + str(id))
	app.scroll_to(4 * 114)
	await frame()
	check(Profile.account.owned.size() == 9 and app.ui.labels.has("deploy/0"), "full store redeemed")
	await click("deploy/0")
	check(app.page == "formation" and app.hero == 0 and app.ui.labels.has("stages"), "deploy purchased Saber")
	app.set_hero(5)
	Profile.account = Profile.blank()
	app.go("home")
	await frame()
	await click("settings")
	await click("testing")
	await click("drills")
	await click("practice/0")
	check(app.s and app.s.hero.id == "mash" and app.s.slots[0].is_empty() and app.s.weapon_slot == "arm_shield", "new account plays Mash")
	await key(KEY_ESCAPE)
	await click("end_drill")
	check(app.page == "home" and Profile.account.owned == [5] and app.modal == "testing", "new drill keeps the real roster locked")
	await click("close")
	await click("close")
	Profile.toggle_test()
	app.set_hero(5)
	app.start(0)
	await frame()
	await click("trial/2")
	app.preview_fusion(-1)
	await frame()
	check(app.s.lab_pos == app.s.lab_weapons.size() - 1 and app.s.fused.has("arm_shield"), "last preview is starter shield fusion")
	await click("trial_flip")
	check(not app.s.fused and app.s.gear.arm_shield == 6, "preview original shield")
	await click("trial/" + str(app.s.lab_weapons.size()))
	check(app.s.lab_pos == 0, "wrap from main weapon to first secondary")
	await click("end_drill")
	Profile.toggle_test()
	check(Profile.account.owned == [5], "fusion preview preserves starter")
	await frame()

func menus():
	await frame("title", 1.9)
	await lab_test()
	await click("records", "records")
	await click("codex/0", "codex")
	await key(KEY_END, "codex_end")
	check(app.scroll > 0 and app.scroll == app.ui.scroll_max, "codex end")
	await click("tab/1")
	check(app.scroll == 0, "separate tabs")
	await click("detail/" + Lib.groups[1][0], "detail")
	await click("level/6", "max")
	check(app.detail_rank == 6, "max item rank")
	await key(KEY_ESCAPE)
	await click("tab/3", "weapons")
	await click("detail/arm_great")
	check(app.modal == "detail" and app.detail_id == "arm_great", "master codex")
	await key(KEY_ESCAPE)
	await click("tab/2", "recipe")
	await click("tab/0")
	check(app.scroll == app.ui.scroll_max, "restore scroll")
	await click("back")
	await click("bestiary", "bestiary")
	await click("category/3")
	await click("enemy/" + str(app.entries[1]))
	await click("skill/1", "enemy", 0.93)
	check(app.skill == 1 and app.preview.zones.size() > 0, "boss archive")
	await key(KEY_ESCAPE)
	await click("back")
	await click("bench", "bench")
	var stream = app.sound.music.stream
	Profile.account.qp = 2300
	await click("shop", "shop")
	await click("buy/0")
	check(Profile.account.qp == 1900, "upgrade")
	await click("refund", "refund")
	await click("accept")
	check(Profile.account.qp == 2300 and app.sound.music.stream == stream, "refund and music")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await click("settings")
	await click("controls", "guide")
	await click("close")
	await click("testing")
	await click("drills")
	await click("hero/4")
	await click("practice/4", "gate")
	check(app.s.variant == 4, "training")
	await click("training", "training")
	await click("practice/0")
	await click("next_drill")
	check(app.s.variant == 1 and not app.s.gear.gun and app.s.gear.arm_match == 6, "alternate training has one gun on Nobu")
	await key(KEY_ESCAPE)
	await click("end_drill")
	check(app.page == "home" and Profile.account.runs == 0 and app.modal == "testing", "no drill income")
	await click("close")
	await click("close")
	print("Menus OK? ", failed.is_empty())

func warm_dragon():
	for i in 185:
		Lib.warm_stage(1)
		if Lib.job < 0: break
		await get_tree().process_frame
	check(Lib.textures.has("bosses/boss-02.webp"), "boss decoded off-thread")
	print("Jalter prefetch ", Lib.textures.has("bosses/boss-02.webp"))

func combat():
	await click("formation")
	await click("hero/0", "formation")
	await click("demo/2", "attack", 0.31)
	await key(KEY_ENTER, "stages")
	await click("start", "battle")
	var s = app.s
	check(s and app.page == "battle" and app.image.visible, "entered battle")
	s.rng.seed = 9873
	for j in 26: s.tick(DT, Vector2.LEFT)
	await click("wing/1")
	check(s.mode == "pause", "inventory wing shortcut")
	await click("resume")
	await key(KEY_F)
	check(s.speed == 2, "speed keyboard")
	await click("pause", "pause")
	check(app.sound.duck and s.mode == "pause", "pause duck")
	await click("settings", "settings")
	await click("slider/sfx")
	check(Profile.prefs.sfx == 50, "slider")
	await click("quality/3")
	check(app.surface.size == Vector2i(1920, 1080), "HD")
	await click("defaults")
	await click("close_done")
	await click("resume")
	check(not app.sound.duck and app.actual_width == 1152, "reset")
	s.p.np = 100
	await key(KEY_SPACE, "aim")
	check(s.mode == "aim", "aim")
	await key(KEY_ESCAPE)
	check(s.mode == "play" and s.p.np == 100, "cancel NP")
	await click("cast")
	app.pointer_move(Vector2(260, 390))
	await key(KEY_SPACE)
	check(not s.np.is_empty() and s.p.np == 0, "fire")
	for j in 57: s.tick(DT)
	await frame("beam")
	for j in 25: s.tick(DT)
	s.xp = s.level_cost()
	s.level_up()
	s.cards = ["chain", "gate", "forge"]
	await frame("choices")
	app.ui.hover = "choose/1"
	app.ui.cursor = Vector2(656, 258)
	app.ui.hover_age = 0.4
	await frame("foil")
	var deck = app.ui.deck
	var card = deck.cards[1]
	check(deck.visible and deck.current.size() == 3 and card.rank == 2, "three cards, prismatic middle")
	check(card.hot > 0.9 and card.look.x > 0.45 and card.look.y < - 0.26 and card.tilt.y > 0.1, "tilt on hover")
	var w = card.w
	app.pointer_button(app.ui.cursor, true)
	await frame("", 0.09)
	check(card.press > 0.8 and card.w < w, "press feedback")
	app.pointer_button(Vector2(35, 111), false)
	check(s.mode == "choose" and not app.mouse_press, "release away to cancel")
	app.ui.hover = ""
	app.ui.focus = "choose/0"
	await frame("", 0.28)
	check(deck.cards[0].hot > 0.9 and card.hot < 0.1, "keyboard focus and settle")
	await key(KEY_ESCAPE, "inspect")
	check(not deck.visible and deck.current.is_empty(), "hide deck on inspect")
	await click("detail/gate")
	check(app.detail_id == "gate", "check reward info")
	await key(KEY_ESCAPE)
	await key(KEY_ESCAPE)
	await click("exclude")
	await click("choose/0")
	check(s.bans == 1 and "chain" in s.excluded, "ban")
	s.cards.append("might")
	await frame("four")
	check(deck.current.size() == 4 and deck.cards[3].sprite.visible, "fourth card active")
	await key(KEY_2)
	check(s.gear.gate == 1 and s.mode == "play", "reward")
	check(app.pick_item == "gate" and app.pick_glow > 0 and app.pick_rank == 2 and not deck.visible, "reward glint and HUD return")
	for id in [s.hero.weapon, "area", "gate", "forge", "fox", "heart", "ice", "steel"]:
		for k in (8 if id in [s.hero.weapon, "area"] else 2): s.gear_slot(id)
	s.sector = 2
	s.t = 320.0
	for j in 201:
		s.mode = "play"
		s.start_wheel()
		if s.roll.jackpot: break
	s.roll.age = 1.45
	await frame("wheel")
	await click("wheel")
	s.roll.age = 0.9
	await frame("jackpot")
	check(s.roll.jackpot and s.mode == "prize", "jackpot")
	await key(KEY_SPACE, "fusion")
	check(s.mode == "fusion", "fusion list")
	await click("fuse/0")
	check(s.evolved("arm_great") and not s.gear.has("oath"), "Saber fuses only the equipped main sword")
	await warm_dragon()
	s.sector = 1
	s.t = 300
	s.fox_at = 301
	s.toast = {}
	s.effects.clear()
	s.texts.clear()
	s.encounter()
	var pics = []
	for j in 2:
		s.boss.spell = s.Boss.spell(1, j, s.boss.e.pos, s.p.pos)
		s.boss.spell.age = s.boss.spell.skill.windup - 0.13
		await frame("dragon" + str(j))
		pics.append(sample())
		for k in 24: s.tick(DT, Vector2.UP)
		await frame("dragon_hit" + str(j))
		pics.append(sample())
	check(pics[0] != pics[1] and pics[2] != pics[3], "both Jalter attacks animate")
	s.boss.e.h = 0
	s.tick(DT)
	for j in 6: s.tick(DT)
	await frame("vanish")
	check(s.shift and s.deaths and not s.boss, "boss dissolves")
	for j in 47: s.tick(DT)
	await frame("transition")
	await key(KEY_ESCAPE, "pause_full")
	await click("retreat", "retreat")
	await click("accept", "result")
	check(Profile.account.runs == 1 and s.outcome == "retreat", "retreat")
	await click("report", "report")
	await click("home", "return")
	check(not app.image.visible and not app.s and not app.world.run and app.page == "home" and sample() != pics[3], "cleared viewport")
	print("Jalter attacks ", pics, " current ", sample(), " mode ", app.current_code)

func sample():
	var image = get_viewport().get_texture().get_image()
	image.resize(91, 51, Image.INTERPOLATE_BILINEAR)
	return hash(image.get_data())

func gallery():
	for i in 5:
		app.set_hero(i)
		await frame("home" + str(i))
		app.start(0)
		var s = app.s
		for step in 4:
			for j in 8: s.tick(DT, Vector2.RIGHT if step < 2 else Vector2.ZERO)
			await frame("swing" + str(i) if step == 2 else "")
		s.cast()
		s.cast()
		for step in 7:
			for j in 11: s.tick(DT)
			await frame("np" + str(i) if step == 4 else "")
		app.go("home")
	for i in 9:
		app.start(i)
		for step in 5:
			for j in 28: app.s.tick(DT, Vector2.RIGHT if step < 3 else Vector2.ZERO)
			await frame("drill" + str(i) if step == 4 else "")
		app.go("home")
	app.start()
	var s = app.s
	for i in 9:
		s.part = floori(i / 3.0)
		s.sector = i
		s.encounter()
		for j in 2:
			s.boss.spell = s.Boss.spell(i, j, s.boss.e.pos, s.p.pos)
			s.boss.spell.age = s.boss.spell.skill.windup - 0.12
			await frame("chief" + str(i) if not j else "")
		Lib.clear_boss_cache()
	app.go("home")
	await frame()

func stress():
	capture = true
	var prior = Profile.account.duplicate(true)
	await frame()
	await click("settings", "home_settings")
	await click("testing")
	await click("benchmark", "stress0")
	var b = app.benchmark
	check(b != null and b.run.enemies.size() == 155 and b.run.slots[0].size() == b.run.SLOT_CAP and b.run.slots[1].size() == b.run.SLOT_CAP, "pressure scenario")
	for id in b.run.equipped(): check(b.run.gear[id] == 6, "max gear in benchmark " + id)
	var last = -1
	app.qa_hold = false
	while app.benchmark and not b.done:
		await RenderingServer.frame_post_draw
		if b.elapsed > 0.66 and last < 0:
			var img = get_viewport().get_texture().get_image()
			img.save_png(OS.get_user_data_dir().path_join("qa-stress.png"))
			last = sample()
	app.qa_hold = true
	await frame("benchmark")
	check(b.peak == 155 and b.sim_ticks > 0 and b.frames.size() > 1 and last >= 0, "pressure result")
	var after = sample()
	check(last != after and b.run.t > 1118.0 and b.run.kill > 0, "stress moves and kills")
	print("PRESSURE kills=", b.run.kill, " frames=", b.frames.size(), " steps=", b.sim_ticks, " shots=", b.run.shots.size(), " sig=", last, " ", after)
	await click("bench_stop")
	check(app.page == "home" and app.modal == "testing" and not app.s and not app.image.visible, "benchmark cleanup")
	await click("benchmark")
	await key(KEY_ESCAPE)
	check(not app.s and Profile.account == prior and not app.benchmark, "benchmark cancel no save")

func lab_test():
	var before = Profile.account.duplicate(true)
	var song = app.sound.music.stream
	await key(KEY_F8)
	check(app.ui.visible and app.page == "home" and not app.s and not app.modal, "F8 removed")
	check(app.sound.music.stream == song and before == Profile.account, "F8 preserved song and account")
