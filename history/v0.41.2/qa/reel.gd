extends Node

var app
var seq = 0
var folder = ""

func take(frames: int, action = ""):
	for j in frames:
		app.now += 0.05
		app.ui.now = app.now
		if action == "holo":
			app.ui.hover = "inspect_card"
			app.pointer_move(Vector2(427 + 117 * sin(j * 0.136), 325 + 139 * cos(j * 0.143)))
			if j == 34: app.menu.inspect_zoom = true
		if action == "tree":
			app.menu.node = 0 if j < 16 else (1 if j < 32 else 5)
		if action == "cast" and j in [22, 34]: app.s.cast()
		if app.s:
			for substep in 3:
				var movement = Vector2.ZERO
				if action == "gate" and j < 24: movement = Vector2.LEFT
				if action == "cast" and j > 64: movement = Vector2.RIGHT
				app.s.tick(1.0 / 60.0, movement)
		app.sync()
		app.render_world()
		app.ui.queue_redraw()
		await RenderingServer.frame_post_draw
		var image = get_viewport().get_texture().get_image()
		if image.save_jpg(folder.path_join("%04d.jpg" % seq), 0.95) != OK:
			app.exit_game(2)
			return
		seq += 1
		if seq % 20 == 0: print("Reel ", seq)

func record(root):
	folder = OS.get_environment("CHALDEA_REEL")
	app = root
	if not Profile.no_save or not folder or not DirAccess.dir_exists_absolute(folder):
		app.exit_game(2)
		return
	Profile.account = Profile.blank()
	Profile.account.cups = 7
	app.hero = 0
	app.demo_at = app.now
	await take(30)
	app.go("stages")
	await take(31)
	app.go("grail")
	await take(31)
	app.go("home")
	Profile.toggle_test()
	app.menu.stone_id = 0
	app.go("vinci")
	await take(28)
	app.go("talents")
	await take(53, "tree")
	app.go("combos")
	await take(31)
	app.go("summon")
	await take(26)
	Profile.account.collection.erase("ce5_009")
	Profile.account.cups -= 1
	Profile.account.collection["ce5_009"] = 1
	app.menu.open_card(app, "ce5_009", "summon", true)
	await take(58, "holo")
	app.go("home")
	app.menu.chapter = 0
	app.start()
	var s = app.s
	s.sector = 2
	s.t = 354
	s.level = 45
	s.pots.clear()
	s.pot_at = 360
	for id in [s.hero.weapon, "area", "break", "might", "gate", "haste", "ward", "heart"]:
		for j in 6: s.gear_slot(id)
	s.encounter()
	s.boss.e.pos = s.p.pos + Vector2(-168, 0)
	s.claim = s.fusions()
	s.mode = "fusion"
	await take(31)
	s.fuse(0)
	await take(51)
	app.go("home")
	app.start(0)
	app.preview_fusion(app.s.lab_weapons.find("gate"))
	await take(60, "gate")
	app.go("home")
	app.menu.chapter = 2
	app.go("stages")
	app.preview_last()
	await take(87, "cast")
	print("Reel total=", seq)
	app.exit_game(0)
