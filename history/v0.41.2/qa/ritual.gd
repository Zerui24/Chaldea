extends "res://qa/expansion.gd"
const Catalog = preload("res://system/catalog.gd")
var fps = 24
var count = 0
var target_dir = ""

func stage(hero):
	app.go("home")
	app.hero = hero
	app.menu.chapter = 0
	app.start()
	var s = app.s
	s.rng.seed = 9062 + hero
	s.t = 118.0
	s.pots.clear()
	s.enemies.clear()
	s.event_info = {}
	s.level = 31
	s.kill = 687
	s.p.np = 100
	s.xp = 58
	s.p.hp = s.p.max * 0.79
	for j in 7: s.gear_slot(s.hero.weapon)
	for id in ["gate", "ink", "well", "chain", "forge", "rune", "area", "ward", "book", "steel", "mirror"]:
		for j in 1 + posmod(23 * id.length() + 3 * hero, 6): s.gear_slot(id)
		if id in s.next: s.next[id] = s.t + 5.0
	s.fused[s.hero.weapon] = true
	s.p.face = -1
	s.charge_step = 2
	for i in 31:
		var e = s.troop()
		var a = TAU * i / 11.0 + 0.24
		var r = 152.0 + fposmod(i * 137.0, 340.0)
		e.pos = Vector2(cos(a) * r, sin(a) * r * 0.51)
		e.h = 900
		e.max = e.h
	for j in 18:
		s.loot.append({"pos": Vector2(440 * cos(j * 4.42), 187 * sin(j * 5.65)), "pull": false, "at": s.t - 1, "val": 1, "double": false})
	if hero == 1:
		s.skill.flower(s, Vector2(-150, 26), true)
	if hero == 2:
		s.skill.plant(s, Vector2(-98, 45))
	if hero == 3:
		s.skill.flame(s, Vector2(-138, 19))
		s.skill.ward = true
	return s

func screen(name = "", dt = 0.42):
	await frame(name, dt)
	if app.page == "talents":
		for j in 6:
			var cmd = "node/" + str(j)
			var r = app.ui.labels.get(cmd, Rect2())
			verify(r.has_area() and app.ui.at(r.get_center()) == cmd, "all icons remain selectable " + cmd)
		verify(not app.ui.labels.has("formula/0") and not app.ui.labels.has("formula/1"), "single fixed list without legacy tabs")
		var rows = preload("res://system/catalog.gd").cost(app.menu.stone_id, app.menu.node)
		for id in rows:
			var label = "materials/" + id
			var area = app.ui.labels.get(label, Rect2())
			verify(area.has_area() and app.ui.at(area.get_center()) == label and area.end.y < 496, "material row selectable " + id)

func test(root, args):
	app = root
	shots = "--capture" in args
	verify(Profile.no_save, "isolated account")
	Profile.account = Profile.blank()
	Profile.toggle_test()
	Profile.prefs.quality = 1
	app.configure()
	if "--reel" in args:
		await reel()
		return
	if "--sample" in args:
		app.menu.view_talents(app, 1, "bench")
		await tap_start()
		return
	app.menu.view_talents(app, 1, "bench")
	await screen("36-okita")
	var wallet = Profile.account.materials.duplicate()
	for hero in Lib.roster.size():
		if hero != 1 or app.menu.stone_id != hero: await tap("train_hero/" + str(hero), "talents")
		var order = [1, 3, 4, 2, 0, 5]
		for j in order:
			var old = app.menu.spin(app.now)
			var r = app.ui.labels["node/" + str(j)]
			app.pointer_button(r.get_center(), true)
			app.pointer_button(r.get_center(), false)
			verify(app.menu.node == j and is_equal_approx(app.menu.spin(app.now), old), "spin starts at last position")
			if j == 3 and hero == 1:
				await frame("36-turn", 0.12)
				verify(absf(old - app.menu.spin(app.now)) > 0.01, "travel is animated")
			await screen(("36-tree" + str(hero)) if j == 5 else "")
			var pt = app.ui.labels["node/" + str(j)].get_center()
			verify(pt.distance_to(Vector2(365, 377.5)) < 1.0, "selected icon enlarged at front")
		await tap("node_link/3", "talents")
		verify(app.menu.node == 3, "prerequisite jumps to selected branch")
	verify(Profile.account.materials == wallet, "selection never spends")
	for i in Lib.roster.size():
		Profile.prefs.hud = [70, 76, 88, 100, 82][i % 5]
		var s = stage(i)
		if i == 0: await frame("36-base")
		for j in 36:
			s.tick(1.0 / 60, Vector2.LEFT)
		await frame("36-field" + str(i))
		for cmd in ["wing/0", "wing/1", "cast", "pause", "speed"]:
			var rect = app.ui.labels.get(cmd, Rect2())
			verify(rect.has_area() and app.ui.at(rect.get_center()) == cmd, "HUD target " + cmd + " " + str(i))
		await tap("wing/0")
		verify(s.mode == "pause" and app.sound.duck, "wing pauses and music ducks")
		await tap("resume")
		await tap("speed")
		verify(s.speed == 2, "speed key")
		await tap("cast")
		verify(s.mode == "aim", "aim NP")
		await tap("cast")
		var length = s.hero.np_time
		var frames = ceili(length * 60.0 - 1e-06)
		for step in frames - 1:
			s.tick(1.0 / 60.0)
			if step == frames / 2: await frame("36-np" + str(i))
		verify(not s.np.is_empty(), "NP holds until its own last frame " + str(i))
		s.tick(1.0 / 60.0)
		await frame("36-finish" + str(i))
		verify(not s.np, "NP ends on schedule " + str(i))
		s.encounter()
		await frame("36-boss" if i == 3 else "")
		s.clear_rounds()
		verify(s.shots.is_empty(), "round cleanup")
	app.go("home")
	Profile.toggle_test()
	print("RITUAL ", OS.get_name(), " checks=", total, " failures=", fails)
	app.exit_game(1 if fails else 0)

func tap_start():
	Profile.account.nodes.erase("1/5")
	await frame()
	await tap("node/5", "talents", "36-simple")
	await tap("learn", "talents", "36-check")
	for i in [1, 4]:
		Profile.prefs.hud = 76 if i == 1 else 100
		var s = stage(i)
		s.event_time = 320.0
		s.event_info = {}
		s.toast = {}
		for n in 36: s.tick(1.0 / 60, Vector2.LEFT)
		await frame("36-mini" + str(i))
		s.petals = 0
		s.p.inv = 0
		s.hurt(24)
		for j in 12: s.tick(1.0 / 60, Vector2.LEFT)
		await frame("36-hurt" + str(i))
		await tap("wing/0", "battle", "36-pause" + str(i))
		await tap("resume")
		s.encounter()
		await frame("36-boss" + str(i))
	print("SAMPLE ", OS.get_name(), " checks=", total, " failures=", fails)
	app.exit_game(1 if fails else 0)

func reel_frame():
	app.now += 1.0 / fps
	app.ui.now = app.now
	app.sync()
	app.render_world()
	app.ui.queue_redraw()
	await RenderingServer.frame_post_draw
	var shot = get_viewport().get_texture().get_image()
	var dest = target_dir.path_join("%04d.jpg" % count)
	verify(shot.save_jpg(dest, 0.974) == OK, "save frame " + str(count))
	count += 1

func click_once(key):
	var r = app.ui.labels.get(key, Rect2())
	verify(r.has_area() and app.ui.at(r.get_center()) == key, "reel " + key)
	app.pointer_button(r.get_center(), true)
	app.pointer_button(r.get_center(), false)
	app.pointer_move(Vector2(-50, -50))

func orbit_demo():
	app.go("home")
	app.menu.view_talents(app, 1, "bench")
	Profile.account.nodes.erase("1/5")
	await frame()
	var actions = {18: "node/1", 44: "node/4", 75: "node/5", 115: "learn"}
	for j in fps * 6:
		if actions.has(j): click_once(actions[j])
		await reel_frame()
	verify(Profile.learned(1, 5), "learn in reel")

func fight_demo(i):
	var s = stage(i)
	s.xp = 12
	s.event_time = 320.0
	s.toast = {}
	s.event_info = {}
	s.p.inv = 9.0
	s.next.gate = s.t + 5.0
	s.phase = Lib.route[s.sector].elite.size()
	s.next_band = s.t + 6.0
	s.next_chest = s.t + 6.0
	for e in s.enemies:
		e.v *= 0.63
		e.cool = 20
	if i == 3: s.p.hp = s.p.max * 0.41
	await frame()
	for j in 84:
		var v = Vector2.LEFT.rotated(0.82 * sin(0.085 * j))
		if i == 2: v = Vector2.UP.rotated(0.024 * j)
		if i == 4 and j in range(19, 49): v = Vector2.ZERO
		if i in [0, 3] and j == 11:
			s.p.inv = 0.0
			s.petals = 0
			s.hurt(31)
			verify(s.hurt_age == 0.0 and s.low_hp() == (i == 3), "hurt state")
			s.p.inv = 7.0
		if i in [1, 2, 4] and j == 36:
			s.cast()
			s.cast()
			verify(not s.np.is_empty(), "cast in reel")
		var frames = floori((j + 1) * 60.0 / fps) - floori(j * 60.0 / fps)
		for k in frames: s.tick(1.0 / 60, v)
		await reel_frame()
	verify(s.mode == "play" and not s.np, "uninterrupted demo " + str(i))

func reel():
	target_dir = OS.get_environment("CHALDEA_REEL")
	if not target_dir or not DirAccess.dir_exists_absolute(target_dir):
		push_error("CHALDEA_REEL must be an empty directory")
		app.exit_game(2)
		return
	if DirAccess.get_files_at(target_dir).size():
		app.exit_game(2)
		return
	Profile.prefs.hud = 76
	app.pointer_move(Vector2(-50, -50))
	await fight_demo(0)
	await orbit_demo()
	for i in [1, 2, 3, 4]: await fight_demo(i)
	app.go("home")
	Profile.toggle_test()
	print("REEL ", OS.get_name(), " count=", count, " checks=", total, " failures=", fails)
	app.exit_game(1 if fails else 0)
