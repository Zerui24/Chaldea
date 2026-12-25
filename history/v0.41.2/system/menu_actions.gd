extends RefCounted
const Catalog = preload("res://system/catalog.gd")
var chapter = 0
var achievement_page = 0
var stone_id = Catalog.STARTER
var node = 0
var tree_origin = "bench"
var stock_origin = "bench"
var material = "bone"
var archive_state = {}

const ORDER = [0, 1, 3, 5, 4, 2]
var turn_from = 0.0
var turn_to = 0.0
var turn_at = -2.0
var turn_time = 0.32
var learn_at = -2.0

func turn_fraction(clock):
	return clampf((clock - turn_at) / turn_time, 0.0, 1.0)

func spin(clock):
	var t = turn_fraction(clock)
	if t >= 1: return turn_to
	var eased = smoothstep(0.0, 0.84, t) + 0.035 * sin(clampf((t - 0.59) / 0.41, 0, 1) * PI)
	return lerpf(turn_from, turn_to, eased)

func select_node(i, clock):
	var here = spin(clock)
	var step = - ORDER.find(i) * TAU / 6.0
	var diff = wrapf(step - here, - PI, PI)
	turn_from = here
	turn_to = here + diff
	turn_time = 0.23 + 0.14 * absf(diff) / PI
	turn_at = clock
	learn_at = -2.0
	node = i

func view_talents(app, i, origin):
	if not Profile.available(i): return
	stone_id = i
	tree_origin = origin
	node = 0
	for j in Catalog.TREES[i].size():
		if Profile.ready_node(i, j):
			node = j
			if Profile.affordable(i, j): break
	turn_to = - ORDER.find(node) * TAU / 6.0
	turn_from = turn_to
	turn_at = app.now - 1
	learn_at = -2.0
	app.go("talents")

func view_materials(app, key):
	if key not in Lib.mats.items: return
	material = key
	if app.page == "materials":
		app.sound.trigger("confirm")
		return
	stock_origin = app.page
	if app.page == "bestiary":
		archive_state = {"stage": app.enemy_stage, "category": app.category, "enemy": app.enemy, "role": app.role, "motion": app.motion, "scroll": app.scroll}
	app.go("materials")

func close_materials(app):
	app.go(stock_origin)
	if stock_origin == "bestiary":
		app.enemy_stage = archive_state.stage
		app.category = archive_state.category
		app.filter_enemies()
		app.select_enemy(archive_state.enemy)
		app.role = archive_state.role
		app.motion = archive_state.motion
		app.scroll = archive_state.scroll

var display_origin = "home"
var display_scroll = 0.0
var draft = []
var layer = 0
var display_choices = []
var random_draft = false

func edit_display(app):
	display_origin = app.page
	display_scroll = app.scroll
	random_draft = Profile.account.random_show and app.page != "card"
	draft = Profile.displayed().duplicate()
	layer = draft.size() if draft.size() < 3 else 0
	display_choices.clear()
	for it in Lib.essences:
		if Profile.account.collection.get(it.id, 0) > 0: display_choices.append(it.id)
	if display_origin == "card" and card in display_choices:
		if card in draft: layer = draft.find(card)
		else:
			if layer == draft.size(): draft.append(card)
			else: draft[layer] = card
	app.go("showcase")
	if display_origin == "card" and card in display_choices:
		app.scroll = floori(display_choices.find(card) / 4.0) * 201.0

func place_print(app, id):
	if id not in display_choices or layer < 0 or layer > mini(2, draft.size()): return
	random_draft = false
	if draft.count(id) >= Profile.account.collection.get(id, 0):
		var other = draft.find(id)
		if other < 0: return
		if layer == draft.size(): layer = other
		else:
			draft[other] = draft[layer]
			draft[layer] = id
	elif layer == draft.size():
		draft.append(id)
		layer = mini(2, draft.size())
	else: draft[layer] = id
	app.sound.trigger("confirm")

func shift_layer(app, cmd, i):
	if i < 0 or i >= draft.size(): return
	random_draft = false
	if cmd == "remove_layer":
		draft.remove_at(i)
		layer = mini(i, draft.size())
	else:
		var target = i + (-1 if cmd == "raise_layer" else 1)
		if target < 0 or target >= draft.size(): return
		var entry = draft.pop_at(i)
		draft.insert(target, entry)
		layer = target
	app.sound.trigger("confirm")

var from_page = "home"
var card_origin = "summon"
var card = ""
var draw_new = false
var reveal = 0.0
var slot_pos = 0.0
var draw_time = -2.0
var inspect_zoom = false
var return_to = "bench"
var summons = 0
var batch = []
var batch_at = -10.0
var opening_at = -10.0
var pending_card = ""
const Pack = preload("res://ui/packaging/unseal.gd")

func start_packet(app, chosen = ""):
	pending_card = chosen
	opening_at = app.now
	if not app.packet:
		app.packet = Pack.new()
		app.add_child(app.packet)
	app.packet.start(1 if chosen else 10)
	app.go("unseal")
	app.sound.trigger("unwrap")

func animate_packet(app):
	if app.page != "unseal": return
	var t = app.now - opening_at
	if t >= app.packet.finish_time():
		finish_packet(app)
		return
	var last = app.packet.previous
	if last < Pack.CRACK and t >= Pack.CRACK: app.sound.trigger("rip")
	if last < 1.64 and t >= 1.64: app.sound.trigger("unjewel")
	if last < Pack.FAN and t >= Pack.FAN:
		app.sound.trigger("fan")
		if pending_card: app.sound.trigger("rare")
	app.packet.present(t)

func finish_packet(app):
	if app.page != "unseal": return
	app.packet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var result = pending_card
	pending_card = ""
	if result:
		open_card(app, result, "summon", true)
	else:
		batch_at = opening_at + Pack.DEAL if app.now >= opening_at + Pack.DEAL else app.now
		app.go("batch")
	app.sound.trigger("super")

func denied(app, msg):
	app.sound.trigger("error")
	app.message(msg)
	return true

func feedback(app, done, msg):
	if not done: return denied(app, "未能完成，请检查材料与购买条件")
	app.sound.trigger("buy")
	app.message(msg)
	return true

func go_back(app):
	match app.page:
		"grail", "vinci": app.go(from_page)
		"talents": app.go(tree_origin)
		"materials": close_materials(app)
		"achievements": app.go("bench")
		"summon": app.go("home")
		"gallery", "batch": app.go("summon")
		"showcase":
			app.go(display_origin)
			app.scroll = display_scroll
		"unseal": finish_packet(app)
		"card":
			if inspect_zoom:
				close_viewer(app)
				app.sync()
				return true
			app.go(card_origin)
			if card_origin == "gallery": app.scroll = slot_pos
		"combos":
			var book = app.book_origin
			var tab = app.tab
			var rank = app.rank
			var positions = app.scrolls.duplicate()
			app.go(return_to)
			if return_to == "codex":
				app.book_origin = book
				app.tab = tab
				app.rank = rank
				app.scrolls = positions
				app.scroll = positions[tab]
		_: return false
	return true

func open_viewer(app, reverse = false):
	if not card or app.page != "card": return
	if not app.viewer:
		app.viewer = preload("res://ui/packaging/inspection.gd").new()
		app.add_child(app.viewer)
	inspect_zoom = true
	app.viewer.show_card(app, reverse)
	app.ui.deck.hide()
	app.change_focus()

func close_viewer(app):
	inspect_zoom = false
	if app.viewer: app.viewer.stop()
	app.ui.deck.show()
	app.change_focus()

func open_card(app, id, source, acquired):
	if not Lib.essence_by_id.has(id): return
	slot_pos = app.scroll if source == "gallery" else 0.0
	card_origin = source
	card = id
	draw_new = acquired
	reveal = app.now
	inspect_zoom = false
	app.ui.deck.leave()
	app.go("card")

func act(app, cmd, id, i):
	if app.page == "battle": return false
	match cmd:
		"showcase":
			if app.page in ["home", "card", "gallery"]: edit_display(app)
		"edit_cover":
			if app.page == "home" and not Profile.displayed(): edit_display(app)
		"show_off":
			if app.page != "home" or app.ui.deck.shifting(app.now): return true
			var shown = Profile.displayed()
			if i == 0 and shown:
				open_card(app, shown[0], "home", false)
			elif i > 0 and i < shown.size():
				if not Profile.promote(i): return denied(app, "换位未保存，已恢复原顺序")
				app.ui.deck.promote(app.ui, Profile.displayed(), i, app.now)
				app.sound.trigger("fan")
		"shuffle_home":
			if app.page != "home" or app.ui.deck.shifting(app.now): return true
			var draw = Profile.draw_display(Profile.displayed())
			if not draw: return denied(app, "先在礼装召唤中收藏卡片")
			if not Profile.shuffle_display(draw): return denied(app, "随机展示设置未保存")
			app.sound.trigger("confirm")
		"random_preview":
			if app.page != "showcase" or not display_choices: return true
			random_draft = not random_draft
			draft = Profile.draw_display(draft) if random_draft else Profile.account.showcase.duplicate()
			layer = 0
			app.sound.trigger("confirm")
		"choose_preview", "choose_layer":
			if app.page == "showcase" and i >= 0 and i <= mini(draft.size(), 2): layer = i
		"place_print":
			if app.page == "showcase": place_print(app, id)
		"raise_layer", "lower_layer", "remove_layer":
			if app.page == "showcase": shift_layer(app, cmd, i)
		"clear_display":
			if app.page == "showcase":
				draft.clear()
				random_draft = false
				layer = 0
				app.sound.trigger("confirm")
		"save_display":
			if app.page != "showcase": return true
			if not Profile.account.collection:
				app.go("home")
				return true
			var saved = Profile.shuffle_display(draft) if random_draft else Profile.arrange(draft)
			if not saved: return denied(app, "陈列未保存，原有展示保持不变")
			if app.summons.active.ledger.data.visible and not app.summons.active.display_mode(false): return denied(app, "已保存礼装，展示切换未保存")
			app.go("home")
			app.message("随机展示已开启，自选顺序已保留" if random_draft else ("已保存主页展示" if draft else "已恢复默认卡背"))
		"unlock_test":
			if app.page not in ["home", "guide"] or app.modal != "testing" or app.s: return true
			Profile.toggle_test()
			chapter = 0
			app.hero = Profile.current_hero(Profile.prefs.hero)
			stone_id = app.hero
			app.demo = 0
			app.demo_at = app.now
			app.note = ""
			app.change_focus()
			app.sound.trigger("fusion" if Profile.testing else "confirm")
		"part":
			if not Profile.playable(i): return denied(app, "通关" + Catalog.PARTS[i - 1][0] + "后解锁")
			chapter = i
			app.sound.trigger("confirm")
		"tree_return": close_materials(app)
		"strengthen":
			view_talents(app, app.hero if Profile.available(app.hero) else Catalog.STARTER, "bench")
		"train_hero":
			if app.page == "talents": view_talents(app, i, tree_origin)
		"materials", "lack": view_materials(app, id if id in Lib.mats.items else material)
		"farm":
			if app.page != "materials" or i not in Lib.mats.locations[material]: return true
			var part = i / 3
			if not Profile.playable(part): return denied(app, "通关" + Catalog.PARTS[part - 1][0] + "后开放")
			chapter = part
			app.training = false
			if not Profile.available(app.hero): app.set_hero(Catalog.STARTER)
			app.go("formation")
		"grail", "vinci":
			if cmd == "vinci" and not Profile.vinci_open(): return denied(app, "通关第一部上篇后解锁强化石商店")
			if app.page not in ["vinci", "talents", "grail"]: from_page = app.page
			if app.page == "talents": from_page = "bench"
			else: stone_id = app.hero if Profile.available(app.hero) else Catalog.STARTER
			app.go(cmd)
		"deploy":
			if app.page != "grail" or not Profile.available(i): return true
			app.training = false
			app.set_hero(i)
			app.go("formation")
		"recruit":
			if app.page != "grail": return true
			if Profile.recruit(i):
				app.set_hero(i)
				app.message("已召入  ·  " + Lib.roster[i].name)
				app.workshop.speaker.cue("recruit")
				app.sound.trigger("fusion")
			else: return denied(app, "所需圣杯不足或已召入")
		"stone_id":
			if app.page != "vinci" or not Profile.available(i): return true
			stone_id = i
			app.sound.trigger("confirm")
		"stone":
			if app.page != "vinci": return true
			if Profile.stone(stone_id):
				app.message("获得强化石  ·  已开启天赋树")
				view_talents(app, stone_id, "vinci")
				app.workshop.speaker.cue("boost")
				app.sound.trigger("workshop_upgrade")
			else: return denied(app, "请先召入从者并备足 QP")
		"talents":
			if not stone_id in Profile.account.stones: return denied(app, "先购买对应的强化石")
			view_talents(app, stone_id, "vinci")
		"node", "node_link":
			if app.page != "talents" or i < 0 or i >= Catalog.TREES[stone_id].size(): return true
			select_node(i, app.now)
			app.sound.trigger("confirm")
		"learn":
			if app.page != "talents": return true
			if turn_fraction(app.now) < 0.88: return true
			var done = Profile.train(stone_id, node)
			if done:
				learn_at = app.now
				app.workshop.speaker.cue("learn")
				app.sound.trigger("workshop_upgrade")
				return true
			return denied(app, "点亮失败，请检查素材和前置天赋")
		"test_tree":
			Profile.test_reset_tree(stone_id)
			app.go("vinci")
		"achievements":
			achievement_page = 0
			app.go(cmd)
		"summon": app.go(cmd)
		"achievement_tab":
			if app.page == "achievements" and i in [0, 1]:
				achievement_page = i
				app.scroll = 0
		"gallery":
			var recent = app.page == "card" and draw_new and card in Lib.essence_by_id
			app.go("gallery")
			if recent:
				var idx = Lib.essences.find(Lib.essence_by_id[card])
				app.scroll = maxf(0.0, floori(float(idx) / app.ui.ALBUM_COLUMNS) * app.ui.ALBUM_STEP - 117.0)
		"combos":
			if app.page == "codex": app.scrolls[app.tab] = app.scroll
			return_to = app.page
			app.go("combos")
		"reward", "reward_all":
			if app.page != "achievements": return true
			var indices = range(Catalog.ACHIEVEMENTS.size()) if cmd == "reward_all" else [i]
			var gain = Profile.redeem(indices)
			if not gain: return denied(app, "未能领取，请检查成就状态和存档")
			app.workshop.speaker.cue("claim")
			var awards = []
			for mat in gain.items: awards.append(Lib.mats.items[mat].name + " ×" + str(gain.items[mat]))
			var items = "   ".join(awards) if awards.size() <= 2 else "%d 种素材入库" % awards.size()
			return feedback(app, true, "领取 %d 项   ·   %s   ·   +%s QP" % [gain.count, items, app.ui.comma(gain.qp)])
		"skip_packet": finish_packet(app)
		"roll_ten":
			if app.page not in ["summon", "batch"] or app.now - draw_time < 0.8: return true
			if Profile.account.cups < 10: return denied(app, "十连召唤需要 10 个圣杯")
			var chosen = Profile.recruit_batch(10)
			if not chosen: return denied(app, "存档写入失败，未扣除圣杯")
			batch = chosen
			draw_time = app.now
			summons += 10
			start_packet(app)
		"batch_detail":
			if app.page == "batch" and i >= 0 and i < batch.size():
				open_card(app, batch[i].id, "batch", false)
		"batch_return":
			if app.page == "card" and card_origin == "batch": app.go("batch")
		"roll_card":
			if app.page not in ["summon", "card"] or app.now - draw_time < 0.7: return true
			if Profile.account.cups < 1: return denied(app, "圣杯不足，击败首领或完成任务可获得圣杯")
			var result = Profile.recruit_card()
			if not result: return denied(app, "存档写入失败，未扣除圣杯")
			summons += 1
			draw_time = app.now
			start_packet(app, result)
		"display_card":
			if id in Profile.account.collection: open_card(app, id, "gallery", false)
		"inspect_card", "enlarge":
			if inspect_zoom: close_viewer(app)
			else: open_viewer(app)
		"viewer_exit":
			if inspect_zoom: close_viewer(app)
		"turn_card":
			if inspect_zoom: app.viewer.flip(app.now)
			else: open_viewer(app, true)
			app.sound.trigger("fan")
		"viewer_mode":
			if inspect_zoom: app.viewer.turning = not app.viewer.turning
		"zoom_plus", "zoom_minus", "fit_card", "reset_card":
			if inspect_zoom:
				match cmd:
					"fit_card": app.viewer.zoom_to(1.0)
					"reset_card": app.viewer.reset_view()
					_: app.viewer.zoom_to(app.viewer.requested + (0.5 if cmd == "zoom_plus" else - 0.5))
		_: return false
	return true
