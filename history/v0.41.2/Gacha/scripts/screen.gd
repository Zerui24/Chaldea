extends "res://Gacha/scripts/pages.gd"

signal close_requested
signal draw_requested(pool_id, count)
signal batch_committed(receipt)
signal cue_requested(event)
signal display_changed
var input_locked = false
var standalone = false
var ui_dialog
var gallery_return = "lobby"
var from_record = false
var record_page = 0
var old_choice = 0
var local_audio
var last_input = -100.0
var pressed_serial = -1
var gone = false
var last_click = Vector2(-10, -10)

func _ready():
	standalone = model == null
	if standalone:
		model = Service.new()
		local_audio = AudioStreamPlayer.new()
		add_child(local_audio)
		cue_requested.connect(simple_cue)
	if not model.scanned: model.rescan()
	lib = model.library
	for i in 10:
		var node = Card.instantiate()
		node.name = "Card%02d" % (i + 1)
		cards.append(node)
		add_child(node)
	table = Table.new()
	add_child(table)
	table.name = "ServantViewer3D"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	get_window().files_dropped.connect(on_drop)
	if model.ledger.warning: toast(model.ledger.warning, 4.0)
	if open_intent is Dictionary:
		if open_intent.get("state") == "arrange":
			origin_home = true
			go("arrange")
		elif open_intent.get("state") == "import": go("import")
		elif open_intent.get("state") == "inspect":
			origin_home = true
			inspect(open_intent.id, open_intent.stage, "home")
	queue_redraw()

func simple_cue(key):
	if key == "fan":
		local_audio.stream = preload("res://Gacha/audio/card_take.ogg")
		local_audio.volume_db = linear_to_db(0.45)
		local_audio.play()
		return
	if key not in ["launch", "unjewel", "rare", "super", "confirm", "codex", "cancel"]: return
	local_audio.volume_db = 0.0
	var hz = {"launch": 220.0, "unjewel": 659.25, "rare": 880.0, "super": 987.77, "codex": 587.33, "confirm": 523.25, "cancel": 349.23} [key]
	var bytes = PackedByteArray()
	bytes.resize(13600)
	for i in 6800:
		var t = i / 22050.0
		var s = sin(TAU * t * hz) + 0.38 * sin(TAU * t * hz * 1.5) + 0.24 * sin(TAU * t * hz * 2.003)
		bytes.encode_s16(i * 2, int(s * 2400.0 * minf(t * 160.0, 1.0) * exp(-16.0 * t)))
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = 22050
	wav.data = bytes
	local_audio.stream = wav
	local_audio.play()

func go(where):
	if state == "inspect" and table: table.stop()
	state = where
	since = now
	focus = ""
	held = ""
	focus_by_key = false
	hitboxes.clear()
	if where == "lobby": origin_home = false
	if where == "pools":
		info_page = 0
		old_choice = model.choice
	queue_redraw()

func dismiss():
	if gone: return
	gone = true
	set_process_input(false)
	if table: table.stop()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if get_window().files_dropped.is_connected(on_drop): get_window().files_dropped.disconnect(on_drop)
	if standalone: get_tree().quit()
	else: close_requested.emit()

func inspect(id, number = -1, source = ""):
	if not lib.cards.has(id):
		toast("卡图未载入，请检查本地卡包")
		return
	if not source: source = state
	detail_from = source
	chosen = id
	show_words = true
	stage = int(number) if int(number) in lib.cards[id].stages else model.stage_for(id)
	go("inspect")
	update_inspect(true)
	cue_requested.emit("fan")

func update_inspect(reset = false):
	cards[0].bind(lib, chosen, stage, show_words)
	cards[0].visible = false
	table.inspect(cards[0], now, reset)
	table.present(self)

func choose_art(delta):
	arrow_step(delta)
	update_inspect(false)
	cue_requested.emit("fan")

func request_draw(count, expected = -1):
	var plan = model.pool()
	if gone or state not in ["lobby", "results"] or input_locked or now < busy_time: return
	if not plan.ok:
		toast(plan.error)
		return
	if state == "results" and batch.get("pool") != plan.id: return
	if expected != -1 and expected != model.ticket(): return
	input_locked = true
	var serial = model.ticket()
	draw_requested.emit(plan.id, count)
	var result = model.draw(count, serial)
	if not result.ok:
		input_locked = false
		toast(result.error, 3.0)
		return
	from_record = false
	batch_committed.emit(result.duplicate(true))
	present_batch(result, false)
	input_locked = false

func present_batch(receipt, watch_again):
	batch = receipt.duplicate(true)
	replay = watch_again
	for rec in batch.items:
		if not lib.cards.has(rec.id):
			go("results")
			toast("此批包含未载入的卡图，请重新关联原始卡包")
			return
	sequence.start(batch)
	cards[0].bind(lib, batch.items[0].id, int(batch.items[0].stage))
	notice_end = 0.0
	go("playing")
	consume_cues()

func consume_cues():
	for key in sequence.events: cue_requested.emit(key)
	sequence.events.clear()
	if state == "playing" and not sequence.active:
		show_results(batch)

func show_results(receipt):
	batch = receipt.duplicate(true)
	busy_time = now + 0.56
	go("results")

func skip():
	if state != "playing": return
	sequence.finish()
	consume_cues()

func step(delta):
	if gone: return
	now += delta
	if state == "playing":
		sequence.tick(delta)
		consume_cues()
	elif state == "inspect": table.present(self)
	elif state == "lobby":
		var target = Vector2.ZERO
		if hit(mouse) == "preview": target = ((mouse - Vector2(806, 291)) / Vector2(145.0, 220.0)).clamp(- Vector2.ONE, Vector2.ONE)
		tilt = tilt.lerp(target, 1.0 - exp(- delta * 12.0))
	queue_redraw()

func _process(delta):
	step(minf(0.1, delta))

func _draw():
	if not model or gone: return
	used = 0
	hitboxes.clear()
	reveal_fx = 0.0
	match state:
		"lobby": lobby()
		"playing": playing()
		"results": gallery(true)
		"collection": gallery(false)
		"inspect": inspect_screen()
		"history": records()
		"pools": probabilities()
		"import": library_screen()
		"arrange", "place": staging()
	for i in cards.size():
		if not (used & (1 << i)): cards[i].hide()
		if used & (1 << i):
			cards[i].face.self_modulate = Color(1.0 + reveal_fx * 0.47, 1.0 + reveal_fx * 0.49, 1.0 + reveal_fx * 0.56)
	banner()

func back():
	match state:
		"lobby": dismiss()
		"playing": skip()
		"inspect":
			if detail_from == "home": dismiss()
			elif detail_from == "pools":
				var p = info_page
				var old = old_choice
				go("pools")
				info_page = p
				old_choice = old
			else: go(detail_from)
		"place": inspect(chosen, stage, detail_from)
		"pools":
			model.choice = old_choice
			highlight = ""
			go("lobby")
		"results":
			if from_record:
				index_page = record_page
				go("history")
			else: go("lobby")
		"arrange":
			if origin_home: dismiss()
			else: go("lobby")
		"collection": go(gallery_return if gallery_return in ["results", "arrange"] else "lobby")
		"import":
			go("lobby")
		_: go("lobby")

func select_display(i):
	if not model.place(chosen, stage, i):
		toast("收藏张数不足或未能保存，请先移除同名展示")
		return
	display_changed.emit()
	cue_requested.emit("confirm")
	go("arrange")
	toast("已保存主页展示")

func scan_extra(list):
	if state == "playing": return
	var paths = model.ledger.data.files.duplicate()
	var added = 0
	for s in list:
		if s.get_extension().to_lower() == "zip" and s not in paths and FileAccess.file_exists(s):
			paths.append(s)
			added += 1
	if not added:
		toast("请选择 ZIP 文件，已关联的卡包可重新扫描")
		return
	if not model.ledger.patch({"files": paths}):
		toast("未能保存卡包路径")
		return
	rescan()

func on_drop(files):
	if gone or state == "playing" or (ui_dialog and ui_dialog.visible): return
	scan_extra(files)

func rescan():
	go("import")
	for c in cards: c.clear()
	model.rescan()
	highlight = ""
	display_changed.emit()
	cue_requested.emit("confirm")
	toast("已识别 %d 位本地从者，共 %d 张卡面" % [lib.group_count, lib.image_count])

func select_zips():
	if not ui_dialog:
		ui_dialog = FileDialog.new()
		ui_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
		ui_dialog.access = FileDialog.ACCESS_FILESYSTEM
		ui_dialog.use_native_dialog = true
		ui_dialog.title = "选择从者 ZIP 卡包"
		ui_dialog.filters = PackedStringArray(["*.zip,*.ZIP ; ZIP"])
		ui_dialog.files_selected.connect(scan_extra)
		add_child(ui_dialog)
	ui_dialog.popup_centered_ratio(0.78)

func export_report():
	var filename = "user://servant-import.txt"
	var f = FileAccess.open(filename, FileAccess.WRITE)
	if not f:
		toast("检查记录写入失败")
		return
	f.store_string(lib.diagnostics())
	f.close()
	toast("已导出至模拟器存档目录")
	OS.shell_open(OS.get_user_data_dir())

func arrange_action(type, n):
	var rows = model.ledger.data.home.duplicate(true)
	if n < 0 or n >= rows.size(): return
	if type == "look":
		inspect(rows[n].id, rows[n].stage, "arrange")
		return
	if type == "remove": rows.remove_at(n)
	else:
		var dst = n + (-1 if type == "raise" else 1)
		if dst < 0 or dst >= rows.size(): return
		var old = rows.pop_at(n)
		rows.insert(dst, old)
	if not model.set_home(rows): toast("未能保存主页展示")
	else: display_changed.emit()

func show_record(n):
	var log = model.ledger.data.history
	if n >= log.size(): return
	from_record = true
	record_page = index_page
	replay = true
	show_results(log[n])

func dispatch(tag, serial = -1):
	if not tag or gone or input_locked: return
	var cmd = tag.get_slice("/", 0)
	var n = int(tag.get_slice("/", 1)) if tag.contains("/") else 0
	if state == "playing":
		if cmd == "skip": skip()
		elif cmd == "step":
			sequence.advance()
			consume_cues()
		return
	if cmd not in ["draw1", "draw10", "again", "replay", "turn", "flip", "rate", "card", "open_result", "preview"]: cue_requested.emit("confirm")
	match cmd:
		"back": back()
		"home": dismiss()
		"lobby":
			highlight = ""
			go("lobby")
		"draw1", "draw10", "again":
			if (cmd == "again") != (state == "results"): return
			gallery_return = "lobby"
			request_draw(batch.items.size() if cmd == "again" else (10 if cmd == "draw10" else 1), serial)
		"replay":
			if state == "results" and batch: present_batch(batch, true)
		"history":
			index_page = 0
			go(cmd)
		"pools", "import", "arrange": go(cmd)
		"collection":
			gallery_return = state
			index_page = 0
			go("collection")
		"prev_pool", "next_pool":
			var k = -1 if cmd == "prev_pool" else 1
			model.choice = posmod(model.choice + k, model.plans.size())
			info_page = 0
			highlight = ""
		"prev", "next", "prev_hero", "next_hero":
			arrow_step(-1 if cmd.begins_with("prev") else 1)
		"preview":
			var id = active_example()
			if id: inspect(id)
		"rate":
			var options = model.pool().entries
			if n < options.size(): inspect(options[n].id)
		"card", "open_result":
			if state == "results" and n < batch.items.size():
				var card = batch.items[n]
				inspect(card.id, card.stage)
			elif state == "collection" and n + index_page * PER_PAGE < model.collected().size():
				inspect(model.collected()[n + index_page * PER_PAGE])
		"record": show_record(n)
		"prior_stage", "next_stage": choose_art(1 if cmd == "next_stage" else -1)
		"flip":
			table.flip(now)
			cue_requested.emit("fan")
		"plus": table.zoom_to(table.requested * 1.33)
		"minus": table.zoom_to(table.requested / 1.33)
		"fit": table.zoom_to(1.0)
		"turn": table.turning = not table.turning
		"reset": table.reset_view()
		"words":
			show_words = not show_words
			update_inspect()
		"place":
			if state == "inspect" and model.ledger.data.inventory.get(chosen, 0) > 0: go("place")
		"assign", "put":
			if state == "place": select_display(n)
		"look", "raise", "lower", "remove": arrange_action(cmd, n)
		"old_home", "random_home", "manual_home":
			if model.display_mode(cmd != "old_home", cmd == "random_home"):
				display_changed.emit()
				toast("已切换主页展示")
			else: toast("请先在收藏中选择一张卡面")
		"rescan": rescan()
		"clear_paths":
			if model.ledger.patch({"files": []}): rescan()
		"choose_files": select_zips()
		"folder":
			if DirAccess.make_dir_recursive_absolute(lib.folder) == OK: OS.shell_open(lib.folder)
			else: toast("文件夹无法创建，可以直接选择 ZIP")
		"report": export_report()
	queue_redraw()

func point(pos, down, right = false):
	mouse = pos
	focus_by_key = false
	if state == "inspect":
		if down and table.VIEW.has_point(pos):
			table.drag_begin(pos, right)
			held = ""
			return
		if not down and table.action:
			table.action = ""
			return
	if right:
		if down: back()
		return
	var target = hit(pos)
	if state == "playing" and not target: target = "step"
	if down:
		held = target
		pressed_serial = model.ticket()
		last_click = pos
		return
	var key = held
	held = ""
	if target != key or last_click.distance_to(pos) > 29.0: return
	if now - last_input < 0.105: return
	last_input = now
	dispatch(key, pressed_serial)

func motion(pos):
	mouse = pos
	focus_by_key = false
	if state == "inspect" and table.action: table.drag(pos)
	var cursor = Input.CURSOR_POINTING_HAND if hit(pos) else Input.CURSOR_ARROW
	if state == "inspect" and table.VIEW.has_point(pos): cursor = Input.CURSOR_DRAG
	Input.set_default_cursor_shape(cursor)

func key_event(event):
	if not event.pressed or event.echo or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
	var k = event.keycode if event.keycode else event.physical_keycode
	if k == KEY_ESCAPE:
		back()
		return
	if state == "playing":
		if k in [KEY_SPACE, KEY_S]: skip()
		elif k in [KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]: dispatch("step")
		return
	if k == KEY_TAB:
		var all_keys = hitboxes.keys()
		if all_keys:
			var i = all_keys.find(focus)
			if not focus_by_key: i = 0 if event.shift_pressed else -1
			focus = all_keys[posmod(i + (-1 if event.shift_pressed else 1), all_keys.size())]
			focus_by_key = true
		return
	if k in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER] and focus_by_key and hitboxes.has(focus):
		dispatch(focus)
		return
	if state == "inspect":
		match k:
			KEY_F, KEY_SPACE: dispatch("flip")
			KEY_HOME, KEY_R: dispatch("reset")
			KEY_0: dispatch("fit")
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD: dispatch("plus")
			KEY_MINUS, KEY_KP_SUBTRACT: dispatch("minus")
			KEY_BRACKETLEFT: choose_art(-1)
			KEY_BRACKETRIGHT: choose_art(1)
			KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
				table.slide = false
				if k in [KEY_LEFT, KEY_RIGHT]: table.yaw += 0.22 if k == KEY_RIGHT else - 0.22
				else: table.pitch = clampf(table.pitch + (0.11 if k == KEY_DOWN else - 0.11), - 0.96, 0.96)
		return
	if state == "lobby":
		if k == KEY_1: dispatch("draw1")
		if k == KEY_0: dispatch("draw10")
	if k in [KEY_LEFT, KEY_RIGHT]: arrow_step(1 if k == KEY_RIGHT else -1)

func _input(event):
	if gone or not visible or (ui_dialog and ui_dialog.visible): return
	if event is InputEventKey:
		if event.keycode == KEY_F11: return
		key_event(event)
	elif event is InputEventMouseMotion: motion(event.position)
	elif event is InputEventMouseButton:
		var pos = event.position
		match event.button_index:
			MOUSE_BUTTON_LEFT: point(pos, event.pressed)
			MOUSE_BUTTON_RIGHT: point(pos, event.pressed, true)
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					var d = 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
					if state == "inspect": table.zoom_to(table.requested * pow(1.21, d * event.factor), pos)
					else: arrow_step(- d)
	elif event is InputEventScreenTouch and event.index == 0: point(event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == 0: motion(event.position)
	else: return
	get_viewport().set_input_as_handled()

func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		held = ""
		if table: table.action = ""
