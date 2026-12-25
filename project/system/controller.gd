extends Node
const Run = preload("res://battle/run.gd")
const View = preload("res://ui/view.gd")
const Battle = preload("res://render/battle.gd")
const Sound = preload("res://system/sound.gd")
const SCREEN = Vector2(1152, 648)
var page = "home"
var menu = preload("res://system/menu_actions.gd").new()
var summons = preload("res://Gacha/scripts/host.gd").new()
var modal = ""
var ui
var workshop
var world
var packet
var viewer
var sound
var s = null
var surface
var image
var file_box
var now = 0.0
var changed_at = 0.0
var demo_at = 0.0
var hero = Profile.Catalog.STARTER
var demo = 0
var training = false
var drills_from_settings = false
var test_benchmark = false
var prior_voice = 72
var book_origin = "records"
var rank = 1
var tab = 0
var detail_id = ""
var detail_rank = 1
var scroll = 0.0
var scrolls = [0.0, 0.0, 0.0, 0.0]
var category = 0
var enemy_stage = -1
var entries = []
var enemy = 0
var role = 0
var skill = -1
var preview = {}
var motion = 1
var pose_at = 0.0
var actual_width = 1152
var pending_save = {}
var note = ""
var note_until = 0.0
var pick_pos = Vector2.ZERO
var pick_glow = 0.0
var pick_duration = 0.38
var pick_rank = 0
var pick_item = ""
var dragging = false
var drag_origin = Vector2.ZERO
var scroll_drag = false
var scroll_start = 0.0
var scroll_origin = 0.0
var thumb_drag = false
var slider_key = ""
var mouse_press = ""
var stats = false
var stats_text = ""
var fps_time = 0.0
var fps_stamp = 0
var fps_count = 0
var latest_fps = 60
var pressure = 0
var preloaded_stage = -1
var current_code = ""
var qa_hold = false
var native_pending = false
var benchmark = null
var locked_once = false

func mount():
	hero = Profile.prefs.hero if Profile.available(Profile.prefs.hero) else Profile.Catalog.STARTER
	get_tree().auto_accept_quit = false
	Engine.max_fps = 60
	if DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i(768, 432)
		fullscreen(Profile.prefs.fullscreen, false)
	sound = Sound.new()
	add_child(sound)
	surface = SubViewport.new()
	surface.disable_3d = true
	surface.gui_disable_input = true
	surface.size_2d_override = Vector2i(1152, 648)
	surface.size_2d_override_stretch = true
	surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(surface)
	world = Battle.new()
	surface.add_child(world)
	image = TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.size = SCREEN
	image.texture = surface.get_texture()
	image.visible = false
	add_child(image)
	workshop = preload("res://ui/workshop_visit.gd").new()
	workshop.name = "WorkshopStage"
	workshop.size = SCREEN
	add_child(workshop)
	ui = View.new()
	ui.app = self
	add_child(ui)
	summons.mount(self)
	configure()
	get_window().size_changed.connect(configure)
	if Profile.warning: message(Profile.warning)
	sync()

func fullscreen(on, save = true):
	Profile.prefs.fullscreen = on
	if DisplayServer.get_name() != "headless":
		var target = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED
		if get_window().mode != target: get_window().mode = target
	if save: Profile.options()

func configure():
	if not surface: return
	var width = Profile.PIXELS[Profile.prefs.quality]
	if not width:
		var screen = get_window().size
		var w = clampi(roundi(minf(screen.x, screen.y * 16.0 / 9)), 1152, 1920)
		width = 1152 if pressure >= 2 else (mini(1600, w) if pressure == 1 else w)
	actual_width = 16 * roundi(width / 16.0)
	var dims = Vector2i(actual_width, roundi(actual_width * 9 / 16.0))
	if surface.size != dims: surface.size = dims
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if actual_width <= get_window().size.x else CanvasItem.TEXTURE_FILTER_LINEAR
	render_world()

func render_world():
	if not s or page != "battle": return
	world.cheap = Profile.prefs.quality == 1 or (not Profile.prefs.quality and (pressure >= 1 or s.enemies.size() > 112))
	image.pivot_offset = SCREEN * 0.5 + (s.impact.end_at - s.p.pos).limit_length(215.0) * 0.6 if s.impact.end_age >= 0.0 else SCREEN * 0.5
	image.scale = Vector2.ONE * s.impact.scale
	world.queue_redraw()
	world.flash_layer.queue_redraw()
	world.impact_layer.cheap = world.cheap
	world.impact_layer.queue_redraw()
	surface.render_target_update_mode = SubViewport.UPDATE_ONCE

func message(value, seconds = 2.2):
	note = value
	note_until = now + seconds

func change_focus():
	changed_at = now
	dragging = false
	thumb_drag = false
	scroll_drag = false
	mouse_press = ""
	slider_key = ""
	if ui:
		ui.focus = ""
		ui.hover = ""
		ui.hover_age = 0
		ui.buttons.clear()
		ui.labels.clear()
		ui.queue_redraw()

func sync():
	var tag = page + " " + modal + " " + (s.mode if s else "")
	if current_code != tag:
		current_code = tag
		change_focus()
		if workshop: workshop.sync_view(page, modal, ui.cursor)
		if ui: ui.sync_archive_host()
	var servant_home = summons.sync(self)
	if ui:
		ui.cover.visible = not servant_home and not modal and not Lib.problem and ((page == "home" and not Profile.displayed()) or (page == "showcase" and not menu.draft))
	if ui and page == "battle" and s and s.mode in ["spin", "prize"]: ui.enter_slots()
	if ui and page == "battle" and s and s.mode == "choose" and not modal:
		ui.deck.show_hand(ui, s)
	elif ui and page == "home" and not servant_home and not modal and Profile.displayed():
		ui.deck.show_prints(ui, Profile.displayed())
	elif ui and page == "showcase" and not modal and menu.draft:
		ui.deck.show_prints(ui, menu.draft)
	elif ui and page == "card" and not modal and menu.card:
		ui.deck.show_prints(ui, [menu.card])
		if menu.inspect_zoom:
			if not viewer or not viewer.card_id: menu.open_viewer(self)
			viewer.present(self)
		ui.deck.visible = not menu.inspect_zoom
	elif ui and page == "summon" and not modal: ui.deck.show_prints(ui, ui.deck.FEATURED)
	elif ui and ui.deck.visible: ui.deck.leave()
	if not sound: return
	var bus = "archive" if summons.screen else "menu"
	var quiet = false
	if workshop.visible or page in ["materials", "grail", "talents"]: bus = "workshop"
	elif page in ["records", "codex", "combos", "bestiary", "achievements", "gallery", "card", "summon", "batch", "unseal"]: bus = "archive"
	elif page == "battle" and s and not benchmark:
		bus = "ending" if s.mode in ["result", "report"] else "battle"
		quiet = s.mode == "pause" or modal == "settings"
	sound.enter(bus, quiet, s.part if s and page == "battle" else 0)
	if workshop: sound.workshop_visit(workshop.keeper != null)
	if s:
		for ev in s.events: sound.trigger(ev)
		s.events.clear()

func go(id):
	if id == "stages" and not Profile.available(hero):
		sound.trigger("error")
		message("请前往圣杯商店召入这位从者")
		return
	if id == "stages" and not Profile.playable(menu.chapter): menu.chapter = 0
	if id in ["home", "formation", "training"]: hero = Profile.current_hero(hero)
	if id == "vinci" and not Profile.vinci_open(): return
	if id in ["talents", "vinci"]: menu.stone_id = Profile.current_hero(menu.stone_id)
	if page == "battle" and id != "battle":
		if s and s.variant < 0 and not s.outcome: s.finish("retreat")
		s = null
		image.visible = false
		world.set_run(null)
		surface.render_target_update_mode = SubViewport.UPDATE_DISABLED
		Lib.clear_boss_cache()
	elif page in ["bestiary", "stages"] and id != "battle": Lib.clear_boss_cache()
	var old = page
	var was_visiting = workshop.visible
	if workshop.visible and old in ["shop", "grail"]:
		workshop.positions[old] = scroll
	if id == "home" and Profile.account.random_show and old not in ["home", "card", "showcase"]:
		Profile.featured = Profile.draw_display(Profile.featured)
	if page == "card" and id != "card" and menu.inspect_zoom: menu.close_viewer(self)
	page = id
	if old != id: note = ""
	scroll = workshop.positions.get(id, 0.0)
	modal = ""
	if id == "home": training = false
	if id == "home" or id == "formation":
		demo = 0
		demo_at = now
	if id == "materials" and workshop.visible:
		var slot = Lib.mats.items.keys().find(menu.material)
		scroll = maxf(0.0, (floori(slot / 5.0) - 1) * 70.0)
	if id == "bestiary":
		category = 0
		enemy_stage = -1
		filter_enemies()
	if id == "codex":
		book_origin = "guide" if old == "guide" else "records"
		rank = 1
		tab = 0
		scrolls = [0.0, 0.0, 0.0, 0.0]
	sync()
	if old != id and (was_visiting or not workshop.visible):
		if id == "card" and old != "unseal": sound.trigger("fan")
		else: sound.trigger("codex" if id in ["records", "codex", "bestiary"] else "confirm")

func set_hero(i):
	if not Profile.available(i): return
	hero = i
	demo = 0
	if Profile.prefs.hero != hero:
		Profile.prefs.hero = hero
		Profile.options()
	demo_at = now
	sound.trigger("confirm")
	ui.queue_redraw()

func start(drill = -1):
	if not Profile.available(hero) or (drill == -1 and not Profile.playable(menu.chapter)):
		message("该从者或篇章尚未解锁")
		sound.trigger("error")
		return
	if s and not s.outcome and s.variant < 0 and s.mode not in ["result", "report"]: return
	page = "battle"
	modal = ""
	scroll = 0.0
	pressure = 0
	preloaded_stage = -1
	pick_glow = 0.0
	pick_item = ""
	s = Run.new(hero, drill, 0, menu.chapter)
	s.speed = 1
	world.set_run(s)
	image.visible = true
	Lib.clear_boss_cache(s.sector)
	configure()
	change_focus()
	sync()
	sound.trigger("launch")

func filter_enemies():
	entries.clear()
	for i in Lib.archive.size():
		var entry = Lib.archive[i]
		if enemy_stage >= 0 and int(entry.stage) != enemy_stage: continue
		if category == 3 and entry.boss < 0: continue
		if category == 1 or category == 2:
			if entry.boss >= 0: continue
			if category == 1 and entry.roles.min() >= 3: continue
			if category == 2 and entry.roles.max() < 3: continue
		entries.append(i)
	scroll = 0.0
	if entries: select_enemy(entries[0])

func select_enemy(i):
	enemy = i
	role = 0
	var entry = Lib.archive[i]
	if category == 2 and entry.boss < 0:
		for j in entry.roles.size():
			if entry.roles[j] >= 3:
				role = j
				break
	motion = 1
	skill = -1
	preview = {}
	pose_at = now
	Lib.clear_boss_cache(int(entry.boss))

func show_skill(j):
	var i = int(Lib.archive[enemy].boss)
	if i < 0: return
	var info = Lib.bosses[i]
	skill = j
	pose_at = now
	preview = Run.Boss.spell(i, j, Vector2.ZERO, Vector2(minf(276, info.skills[j].reach), 0), 0)

func open_files(reading):
	if Profile.testing:
		message("请先退出临时测试档")
		return
	if native_pending or Profile.no_save: return
	if file_box:
		file_box.queue_free()
		file_box = null
	var fd = FileDialog.new()
	fd.access = FileDialog.ACCESS_FILESYSTEM
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE if reading else FileDialog.FILE_MODE_SAVE_FILE
	fd.title = "导入存档" if reading else "导出存档"
	fd.filters = PackedStringArray(["*.json ; 游戏存档"])
	fd.use_native_dialog = DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE)
	fd.theme = Theme.new()
	fd.theme.default_font = preload("res://body.otf")
	fd.theme.default_font_size = 16
	add_child(fd)
	file_box = fd
	var folder = OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if DirAccess.dir_exists_absolute(folder): fd.current_dir = folder
	if not reading: fd.current_file = "Chaldea-" + Time.get_date_string_from_system() + ".json"
	fd.file_selected.connect(selected_file.bind(reading))
	fd.canceled.connect(close_files)
	native_pending = true
	fd.popup_centered_ratio(0.74)

func close_files():
	native_pending = false
	if file_box: file_box.queue_free()
	file_box = null

func selected_file(path, reading):
	close_files()
	if reading:
		var data = Profile.read_data(path)
		if not Profile.valid(data):
			message("存档格式无效，原进度已保留")
			sound.trigger("error")
			return
		pending_save = Profile.normalize(data)
		modal = "import"
		sync()
	else:
		if not path.to_lower().ends_with(".json"): path += ".json"
		var ok = Profile.write_file(path, Profile.account)
		message("存档已导出" if ok else "写入失败，请检查文件夹权限")
		sound.trigger("confirm" if ok else "error")

func accepted():
	match modal:
		"refund":
			var n = Profile.refund()
			if n >= 0:
				message("已返还 " + str(n) + " QP")
				workshop.speaker.cue("refund")
			sound.trigger("buy" if n >= 0 else "error")
		"import":
			var ok = Profile.restore(pending_save)
			if ok:
				if not Profile.available(hero): set_hero(Profile.Catalog.STARTER)
				menu.chapter = 0
			message("存档已导入" if ok else "导入失败，原进度已保留")
			sound.trigger("confirm" if ok else "error")
		"retreat": s.finish("retreat")
		"exit_title":
			if page == "home" and not s:
				Profile.options()
				exit_game()
				return
		"quit":
			if s and s.variant < 0 and not s.outcome: s.finish("retreat")
			exit_game()
	modal = ""
	pending_save = {}
	sync()

func back():
	if benchmark:
		end_benchmark()
		return
	if modal:
		if modal == "settings": Profile.options()
		modal = "settings" if modal in ["controls", "testing"] else ""
		pending_save = {}
		sync()
		return
	if menu.go_back(self): return
	match page:
		"home": pass
		"formation":
			if training and drills_from_settings: return_from_drill()
			else: go("home")
		"guide", "bench", "records": go("home")
		"shop": go("bench")
		"bestiary": go("records")
		"codex": go(book_origin)
		"training", "stages": go("formation")
		"battle":
			match s.mode:
				"aim": s.cancel_aim()
				"play":
					scroll = 0
					s.mode = "pause"
				"pause":
					s.impact.stop = 0.0
					s.mode = "play"
				"spin", "prize": s.advance_wheel()
				"fusion": s.fuse(-1)
				"choose":
					if s.excluding: s.excluding = false
					else:
						scroll = 0
						s.mode = "inspect"
				"inspect": s.mode = "choose"
				"report": s.mode = "result"
				"result": go("home")
	sync()
	render_world()

func return_from_drill():
	go("home")
	if drills_from_settings:
		modal = "testing"
		drills_from_settings = false
		sync()

func alter_slider(id, value):
	if id not in ["hud", "sfx", "music", "voice"]: return
	Profile.prefs[id] = clampi(value, 70 if id == "hud" else 0, 100)
	if id in ["music", "sfx", "voice"]: Profile.prefs.muted = false

func slide(x):
	var lo = 70 if slider_key == "hud" else 0
	alter_slider(slider_key, roundi(lo + (100 - lo) * clampf((x - 438) / 328, 0, 1)))

func dispatch(cmd):
	if not cmd or native_pending: return
	var code = cmd.get_slice("/", 0)
	if not s and ui.labels.has(cmd) and code not in ["slider", "bench", "records", "buy", "learn", "stone", "recruit", "open_pack", "draw", "draw_ten", "codex", "bestiary", "mute", "skip_packet"]:
		sound.trigger("confirm")
	var arg = cmd.get_slice("/", 1)
	var i = int(arg)
	if summons.handle(self, code, i): return
	if menu.act(self, code, arg, i):
		sync()
		ui.queue_redraw()
		return
	match code:
		"benchmark": start_benchmark()
		"bench_stop": end_benchmark()
		"exit": exit_game()
		"exit_title":
			if page == "home" and not modal and not s: modal = code
		"controls":
			if modal == "settings": modal = code
		"testing":
			if modal == "settings" and page in ["home", "guide"] and not s:
				Profile.options()
				modal = code
		"voice_toggle":
			if modal == "settings":
				if Profile.prefs.voice:
					prior_voice = Profile.prefs.voice
					Profile.prefs.voice = 0
				else:
					Profile.prefs.voice = prior_voice
					Profile.prefs.muted = false
		"back", "close", "close_done", "back_album": back()
		"home", "bench", "records", "stages", "training", "shop", "guide", "bestiary": go(code)
		"codex":
			go("codex")
			tab = clampi(i, 0, 3)
		"formation", "drills":
			if code == "drills" and (s or benchmark): return
			training = code == "drills"
			drills_from_settings = training and modal == "testing"
			go("formation")
		"hero": set_hero(i)
		"demo":
			demo = clampi(i, 0, Lib.roster[hero].moves.size() + 2 + int(Lib.roster[hero].id == "mash"))
			demo_at = now
		"start": start()
		"test_last": preview_last()
		"trial": preview_fusion(i)
		"trial_flip":
			if s and s.lab_pos >= 0: preview_fusion(s.lab_pos, s.fused.is_empty())
		"continue_part":
			if s and s.outcome == "win" and s.part < 2 and Profile.playable(s.part + 1):
				menu.chapter = s.part + 1
				go("stages")
		"practice": start(i)
		"next_drill":
			if s and s.variant >= 0: start((s.variant + 1) % Lib.drills.size())
		"end_drill":
			if s and s.variant >= 0: return_from_drill()
		"buy":
			if page != "shop" or modal or i < 0 or i >= Lib.perks.size(): return
			if Profile.purchase(i):
				sound.trigger("workshop_upgrade")
				var capped = Profile.account.levels[i] >= Lib.perks[i][1]
				workshop.speaker.cue("maxed" if capped else ("heal" if i == 9 else "boost"))
			else:
				sound.trigger("error")
				workshop.speaker.cue("lack")
		"workshop_jump":
			if page == "shop": scroll = clampf(i * ui.PERK_STEP, 0.0, ui.scroll_max)
		"tab":
			scrolls[tab] = scroll
			tab = i
			scroll = scrolls[i]
		"rank": rank = clampi(i, 1, 6)
		"detail":
			detail_id = arg
			detail_rank = rank if not s or page == "codex" else clampi(s.gear.get(arg, 0) + (1 if s.mode == "inspect" else 0), 1, 6)
			if page == "codex" and tab == 2: detail_rank = 6
			modal = "detail"
		"level": detail_rank = clampi(i, 1, 6)
		"category":
			category = i
			filter_enemies()
		"stage":
			enemy_stage = posmod(enemy_stage + 1 + i, 10) - 1 if i != 0 else -1
			filter_enemies()
		"enemy": select_enemy(i)
		"motion":
			motion = i
			pose_at = now
			skill = -1
		"role":
			role = i
			pose_at = now
		"skill": show_skill(i)
		"backup": open_files(false)
		"import": open_files(true)
		"settings", "refund", "retreat": modal = code
		"accept": accepted()
		"plus", "minus":
			alter_slider(arg, Profile.prefs[arg] + (1 if code == "plus" else -1))
			if arg == "sfx": sound.trigger("confirm")
		"quality":
			Profile.prefs.quality = i
			pressure = 0
			configure()
		"sound":
			Profile.prefs.muted = not Profile.prefs.muted
			if not Profile.prefs.muted: sound.trigger("confirm")
		"numbers": Profile.prefs.numbers = not Profile.prefs.numbers
		"fullscreen": fullscreen(not Profile.prefs.fullscreen)
		"stats": stats = not stats
		"defaults":
			Profile.prefs.merge({"music": 40, "sfx": 55, "voice": 72, "quality": 0, "hud": 76, "muted": false, "numbers": true}, true)
			pressure = 0
			configure()
		"pause", "resume", "inspect", "wing": back()
		"cast":
			if s: s.cast()
		"cancel_aim":
			if s: s.cancel_aim()
		"speed":
			if s and s.mode in ["play", "aim", "pause"]: s.speed = 3 - s.speed
		"choose":
			if not s or s.mode != "choose" or i < 0 or i >= s.cards.size(): return
			if not s.excluding:
				pick_pos = ui.labels.get("choose/" + arg, Rect2(576, 324, 0, 0)).get_center()
				if ui.deck.initialized and ui.deck.stamp >= 0: pick_pos = ui.deck.art_center(i)
				pick_item = s.cards[i]
				pick_rank = int(Lib.by_id[s.cards[i]].rarity)
				pick_duration = 0.53 if pick_rank else 0.42
				pick_glow = pick_duration
			s.choose(i)
		"exclude":
			if s and s.mode == "choose" and s.bans and s.cards[0] != "food": s.excluding = not s.excluding
		"skip":
			if s and s.mode == "choose" and not s.excluding and s.cards[0] != "food": s.skip_choice()
		"wheel":
			if s: s.advance_wheel()
		"fuse":
			if s: s.fuse(i)
		"report":
			if s and s.mode == "result":
				s.mode = "report"
				scroll = 0
	sync()
	if ui: ui.queue_redraw()
	render_world()

func exit_game(code = 0):
	if locked_once: return
	locked_once = true
	qa_hold = true
	if workshop and workshop.keeper: workshop.speaker.finish()
	if sound: sound.shutdown()
	if ui: ui.hide()
	var drain = Time.get_ticks_msec() + 170
	await get_tree().create_timer(0.16).timeout
	while Time.get_ticks_msec() < drain:
		OS.delay_msec(3)
		await get_tree().process_frame
	get_tree().quit(code)

func start_benchmark():
	if s or benchmark or page not in ["home", "guide"]: return
	pressure = 0
	configure()
	test_benchmark = modal == "testing"
	benchmark = preload("res://system/benchmark.gd").new(page, actual_width)
	modal = ""
	page = "battle"
	s = benchmark.run
	scroll = 0
	world.set_run(s)
	image.visible = true
	fps_time = 0.0
	fps_stamp = 0
	fps_count = 0
	latest_fps = 0
	sync()
	render_world()

func end_benchmark():
	if not benchmark: return
	var target = benchmark.origin
	benchmark = null
	pressure = 0
	go(target)
	modal = "testing" if test_benchmark else "settings"
	test_benchmark = false
	configure()
	sync()

func preview_last():
	if not Profile.testing or page != "stages" or not Profile.playable(menu.chapter): return
	start()
	if not s: return
	s.sector = s.part * 3 + 2
	s.entered = s.sector_end() - 135
	s.level = 54
	s.pots.clear()
	var defense = "lily" if "ward" in s.hero.covers else "ward"
	for id in [s.hero.weapon, "break", defense, "prism", "heart", "might", Lib.recipes[s.hero.weapon][0]]:
		while s.can_offer(id): s.gear_slot(id)
	s.p.np = s.np_cap()
	s.fox_at = s.sector_end() + 1.0
	s.pot_at = s.sector_end() + 4.0
	s.fused = {"break": true}
	s.fused[defense] = true
	s.encounter()
	s.event_info = {}
	sync()
	render_world()

func preview_fusion(i, enhanced = true):
	if not Profile.testing or page != "battle" or not s or s.variant < 0: return
	var ids = s.lab_weapons
	var idx = posmod(i, ids.size())
	var id = ids[idx]
	var mate = Lib.recipes[id][0]
	start(0)
	s.lab_pos = idx
	s.lab_label = Lib.recipes[id][1] if enhanced else Lib.by_id[id].name
	for key in [id, mate]:
		while s.can_offer(key): s.gear_slot(key)
	if id == "break":
		for n in 6: s.gear_slot("prism")
		s.p.np = 300
	if enhanced:
		s.fused[id] = true
		s.ascended_at[id] = 0.0
		s.p.delay = s.interval(s.hero.weapon)
		sound.trigger("fusion")
	sync()
	render_world()
