extends "res://qa/expansion.gd"

const FPS = 16
var folder = ""
var seq = 0
var stills = false

func record(root):
	app = root
	folder = OS.get_environment("CHALDEA_REEL")
	if not Profile.no_save or not folder or not DirAccess.dir_exists_absolute(folder):
		app.exit_game(2)
		return
	stills = "--stills" in OS.get_cmdline_user_args()
	Profile.account = Profile.blank()
	Profile.account.parts = 3
	var stock = [18, 35, 14, 9, 3, 6, 9, 5, 4, 2, 3, 7, 2, 6, 4, 3, 2, 1, 4, 2, 1, 2, 1, 1, 2]
	var i = 0
	for id in Lib.mats.items:
		if Lib.mats.items[id].get("pending", false): continue
		Profile.grant(id, stock[i])
		i += 1
	app.hero = 0
	app.menu.stock_origin = "bench"
	app.now = 0.0
	app.go("materials")
	for id in ["feather", "root"]:
		app.menu.material = id
		for j in 52:
			app.now += 1.0 / FPS
			await take("captain" if id == "feather" else "stock", j, 19 if id == "feather" else 31)
	for stage in [3, 5]:
		app.go("home")
		app.menu.chapter = 1
		app.start()
		var s = app.s
		s.sector = stage
		s.t = 74.6 if stage == 3 else 428.7
		s.entered = 0.0 if stage == 3 else 366.0
		s.level = 15 if stage == 3 else 43
		s.kill = 215 if stage == 3 else 1517
		s.cleared = 0 if stage == 3 else 2
		s.enemies.clear()
		s.pots.clear()
		s.p.face = 1
		s.heading = 0.0
		s.spoils.rng.seed = 1951
		s.rng.seed = 34355
		var lineup = [
			[30, 1, -475, -96], [48, 3, -285, -170], [33, 1, -446, 161], [12, 0, -90, 223],
			[39, 0, 423, 4], [31, 0, 285, 175], [29, 0, 221, -166], [34, 2, 8, -204]
		] if stage == 3 else [
			[27, 1, -437, -90], [36, 3, -365, 149], [18, 3, -84, -165], [17, 0, -126, 207],
			[35, 4, 305, -143], [26, 0, 438, 82], [28, 2, 208, 181]
		]
		for data in lineup:
			var e = s.add(data[1], 0, data[0])
			e.pos = s.p.pos + Vector2(data[2], data[3])
			e.face = 1 if data[2] < 0 else -1
			e.cool = 60.0
		var drops = [
			[29, 0, -202, 3], [48, 3, 120, -57], [12, 0, -83, -99], [33, 1, 188, 61], [39, 0, -170, 115]
		] if stage == 3 else [
			[18, 3, 131, -62], [35, 4, -219, -15], [36, 3, 190, 66], [17, 0, -102, 93], [28, 2, 52, 138]
		]
		for d in drops:
			var mob = {"boss": false, "id": d[0], "k": d[1], "feet": 0, "pos": s.p.pos + Vector2(d[2], d[3])}
			var before = s.spoils.ground.size()
			for trial in 10000:
				s.spoils.roll(mob, s.t)
				if s.spoils.ground.size() > before: break
			verify(s.spoils.ground.size() == before + 1, "loot roll " + str(d[0]))
		await frame("", 0.01)
		for j in 55:
			var dt = 1.0 / FPS
			app.now += dt
			s.t += dt
			if j == 34: s.spoils.pull_all()
			for e in s.enemies:
				s.pursue(e, dt * 0.31)
				if e.walking: e.walk = fposmod(e.walk + e.art.fps * dt * 0.51, 12.0)
			s.spoils.tick(s.p.pos, dt, s.t, 64)
			await take("sea" if stage == 3 else "north", j, 17)
		verify(s.spoils.ground.is_empty() and s.spoils.bag.size() == drops.size(), "all ground drops picked up")
	print("MATERIAL REEL ", seq, " samples / ", total, " checks / failures=", fails)
	app.exit_game(1 if fails else 0)

func take(group, j, poster):
	if stills and j != poster: return
	app.ui.now = app.now
	app.sync()
	app.render_world()
	app.ui.queue_redraw()
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	if not stills: verify(image.save_jpg(folder.path_join("%04d.jpg" % seq), 0.975) == OK, "frame " + str(seq))
	if j == poster: verify(image.save_png(folder.path_join(group + ".png")) == OK, "still " + group)
	seq += 1
	if seq % 52 == 0: print("Frames ", seq)
