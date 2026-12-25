extends "res://system/controller.gd"

var card_press_pos = Vector2.ZERO
var card_dragged = false

func _ready():
	var args = OS.get_cmdline_user_args()
	if "--qa-summon-core" in args:
		var tests = preload("res://Gacha/tests/core.gd").new()
		get_tree().quit(0 if tests.run(args) else 1)
		return
	if "--qa-balance" in args:
		var run_balance = preload("res://qa/balance.gd").new()
		get_tree().quit(0 if run_balance.run(args) else 1)
		return
	if "--qa-cpu" in args:
		var report = preload("res://qa/cpu.gd").new()
		get_tree().quit(0 if report.run() else 1)
		return
	if "--qa" in args or "--qa-long" in args or "--qa-player" in args:
		var qa = preload("res://qa/regression.gd").new()
		var ok = true
		if "--qa-long" in args: ok = qa.endurance(3, true)
		elif "--qa-player" in args:
			var id = args.find("--hero")
			qa.endurance(clampi(int(args[id + 1]), 0, Lib.roster.size() - 1) if id >= 0 and id + 1 < args.size() else 4, false)
		else: ok = qa.suite()
		get_tree().quit(0 if ok else 1)
		return
	mount()
	if "--qa-042" in args:
		qa_hold = true
		var review = preload("res://qa/update_042.gd").new()
		add_child(review)
		review.test(self, args)
		return
	if "--qa-0412" in args:
		qa_hold = true
		var check_update = preload("res://qa/updates_0412.gd").new()
		add_child(check_update)
		check_update.test(self, args)
		return
	if "--qa-summon" in args:
		qa_hold = true
		var flow = preload("res://Gacha/tests/flow.gd").new()
		add_child(flow)
		flow.test(self, args)
		return
	if "--summon" in args:
		summons.enter(self)
		return
	if "--qa-037" in args and "--reel" in args:
		qa_hold = true
		var recorder = preload("res://qa/workshop_reel.gd").new()
		add_child(recorder)
		recorder.record(self)
		return
	if "--qa-037" in args:
		qa_hold = true
		var visit = preload("res://qa/workshop.gd").new()
		add_child(visit)
		visit.test(self, args)
		return
	if "--qa-036" in args:
		qa_hold = true
		var ritual = preload("res://qa/ritual.gd").new()
		add_child(ritual)
		ritual.test(self, args)
		return
	if "--qa-035-sheet" in args:
		qa_hold = true
		var contact = preload("res://qa/part_one_sheet.gd").new()
		contact.capture(self)
		return
	if "--qa-035-demo" in args:
		qa_hold = true
		var demo_reel = preload("res://qa/part_one_reel.gd").new()
		add_child(demo_reel)
		demo_reel.record(self)
		return
	if "--qa-reel" in args:
		qa_hold = true
		var reel = preload("res://qa/reel.gd").new()
		add_child(reel)
		reel.record(self)
		return
	if "--qa-035" in args or "--qa-034" in args or "--qa-icons" in args:
		qa_hold = true
		var flow = preload("res://qa/material_flow.gd").new()
		add_child(flow)
		flow.test(self, args)
		return
	if "--qa-033" in args:
		qa_hold = true
		var flow = preload("res://qa/expansion.gd").new()
		add_child(flow)
		flow.test(self, args)
		return
	if "--qa-speech" in args:
		qa_hold = true
		var speech = preload("res://qa/speech.gd").new()
		add_child(speech)
		speech.test(self)
		return
	if "--qa-audio" in args:
		qa_hold = true
		var tester = preload("res://qa/audio_test.gd").new()
		add_child(tester)
		tester.test(self)
		return
	if "--qa-art" in args or "--qa-scenes" in args or "--qa-windows" in args or "--qa-stress" in args or "--qa-flow" in args or "--qa-gallery" in args or "--qa-atlas" in args or "--qa-live" in args:
		qa_hold = true
		var runner = preload("res://qa/screens.gd").new()
		add_child(runner)
		runner.test(self, args)

func _notification(what):
	if not is_node_ready() or not ui or qa_hold: return
	if what == NOTIFICATION_WM_MOUSE_EXIT and workshop and workshop.visible:
		ui.cursor = Vector2(-30, -30)
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if s and not s.outcome and s.variant < 0:
			if s.mode == "play": s.mode = "pause"
			modal = "quit"
			sync()
		else:
			Profile.options()
			exit_game()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		dragging = false
		mouse_press = ""
		if viewer: viewer.action = ""
		if benchmark:
			end_benchmark()
		elif not modal and s and s.mode == "play":
			scroll = 0
			s.mode = "pause"
			sync()

func direction():
	var right = Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var left = Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var up = Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down = Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	return Vector2(int(right) - int(left), int(down) - int(up))

func _physics_process(dt):
	if not s or qa_hold or modal or s.mode != "play" or page != "battle": return
	if benchmark:
		if not benchmark.done:
			benchmark.step(dt)
			render_world()
		return
	if s.variant < 0 and not s.boss and not s.shift and s.sector_end() - s.story() < 45.0 and preloaded_stage != s.sector:
		Lib.warm_stage(s.sector)
		if Lib.job < 0: preloaded_stage = s.sector
	var old_sector = s.sector
	var movement = direction()
	if dragging:
		movement = ui.cursor - drag_origin
		if movement.length() < 5: movement = Vector2.ZERO
	s.fraction += s.impact.presentation_dt(dt) * s.speed
	while s.fraction + 1e-06 >= dt:
		s.fraction = maxf(0.0, s.fraction - dt)
		s.tick(dt, movement)
		if s.mode != "play" or s.impact.stop > 0.0:
			s.fraction = 0.0
			break
	if old_sector != s.sector: Lib.clear_boss_cache(s.sector)
	sync()
	render_world()

func _process(dt):
	if not ui or qa_hold or summons.screen: return
	now += dt
	ui.now = now
	if page == "unseal": menu.animate_packet(self)
	if page == "card" and menu.inspect_zoom and viewer: viewer.present(self)
	if benchmark: benchmark.sample(actual_width)
	if Profile.warning:
		message(Profile.warning, 4)
		Profile.warning = ""
	if s and not modal:
		if s.mode == "spin" or s.mode == "prize":
			s.tick_reels(dt)
			if s.events: sync()
		if pick_glow > 0: pick_glow = maxf(0, pick_glow - dt)
	var over = "" if workshop.visible and ui.focus else ui.at(ui.cursor)
	if over != ui.hover:
		ui.hover = over
		ui.hover_age = 0
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over else Input.CURSOR_ARROW)
	ui.hover_age += dt
	if workshop.visible:
		var key = ui.focus if ui.focus else over
		if key == "back": key = ""
		workshop.point_at(key, ui.cursor, ui.focus != "", dt)
	sound.narrating = workshop.visible and workshop.speaker.audible
	var stamp = Time.get_ticks_usec()
	fps_time += (stamp - fps_stamp) * 1e-06 if fps_stamp else dt
	fps_stamp = stamp
	fps_count += 1
	if fps_time >= 0.96:
		latest_fps = roundi(fps_count / fps_time)
		fps_time = 0.0
		fps_count = 0
		if s and page == "battle" and s.mode == "play" and not modal and Profile.prefs.quality == 0 and (not benchmark or not benchmark.done):
			var before = pressure
			if latest_fps < 43: pressure = mini(2, pressure + 1)
			elif latest_fps > 57 and s.enemies.size() < 65: pressure = maxi(0, pressure - 1)
			if pressure != before: configure()
		stats_text = str(latest_fps) + " FPS    /    " + str(actual_width) + " × " + str(roundi(actual_width * 9 / 16.0))
		if s: stats_text += "    /    " + str(s.enemies.size()) + " 敌人"
	ui.queue_redraw()

func scroll_to(p):
	var next = clampf(p, 0.0, ui.scroll_max)
	if next != scroll and workshop.visible:
		ui.focus = ""
		mouse_press = ""
	scroll = next
	ui.queue_redraw()

func pointer_move(pos):
	ui.cursor = pos
	ui.focus = ""
	if page == "card" and menu.inspect_zoom and viewer and viewer.action:
		viewer.drag(pos)
		return
	if mouse_press == "inspect_card" and pos.distance_to(card_press_pos) > 7: card_dragged = true
	if slider_key:
		slide(pos.x)
		return
	if scroll_drag:
		var dy = pos.y - scroll_origin
		if thumb_drag:
			scroll_to(scroll_start + dy * ui.scroll_max / maxf(1, ui.scroll_rect.size.y - ui.scroll_handle.size.y))
		elif absf(dy) > 4:
			mouse_press = ""
			scroll_to(scroll_start - dy)
	if s and s.mode == "aim" and not modal and not ui.at(pos) and pos.distance_to(Vector2(576, 324)) > 12:
		s.aim.a = (pos - Vector2(576, 324)).angle()
		render_world()

func pointer_button(pos, down):
	ui.cursor = pos
	if page == "card" and menu.inspect_zoom and viewer:
		if down and viewer.VIEW.has_point(pos):
			viewer.drag_begin(pos, false)
			mouse_press = ""
			return
		if not down and viewer.action:
			viewer.action = ""
			mouse_press = ""
			return
	var action = ui.at(pos)
	if page == "unseal": action = "skip_packet"
	if down:
		mouse_press = action
		if action == "inspect_card":
			card_dragged = false
			card_press_pos = pos
		if action.begins_with("slider/"):
			slider_key = action.get_slice("/", 1)
			slide(pos.x)
			return
		if ui.scroll_max > 0 and (ui.scroll_rect.has_point(pos) or ui.scroll_track.has_point(pos)):
			scroll_drag = true
			thumb_drag = ui.scroll_track.has_point(pos)
			if thumb_drag and not ui.scroll_handle.has_point(pos):
				scroll_to((pos.y - ui.scroll_rect.position.y - ui.scroll_handle.size.y * 0.5) * ui.scroll_max / maxf(1, ui.scroll_rect.size.y - ui.scroll_handle.size.y))
				mouse_press = ""
			scroll_origin = pos.y
			scroll_start = scroll
			return
		if not action and s and not modal and not benchmark:
			if s.mode == "play":
				if pos.y < 648 - 108 * Profile.prefs.hud * 0.01 or absf(pos.x - 576) > 562 * Profile.prefs.hud * 0.01:
					dragging = true
					drag_origin = pos
			elif s.mode == "aim":
				if pos.distance_to(Vector2(576, 324)) > 12: s.aim.a = (pos - Vector2(576, 324)).angle()
				mouse_press = "@aim"
			elif s.mode == "spin" or s.mode == "prize": mouse_press = "@wheel"
		return
	dragging = false
	scroll_drag = false
	thumb_drag = false
	var pressed = mouse_press
	mouse_press = ""
	if slider_key:
		slide(pos.x)
		if slider_key == "sfx": sound.trigger("confirm")
		slider_key = ""
		Profile.options()
		return
	if pressed == "inspect_card" and (card_dragged or pos.distance_to(card_press_pos) > 7): return
	if pressed == "@aim" and s and s.mode == "aim" and not action: dispatch("cast")
	elif pressed == "@wheel" and s and s.mode in ["spin", "prize"]: dispatch("wheel")
	elif action and pressed == action: dispatch(action)

func keyboard(e):
	if e.alt_pressed or e.ctrl_pressed or e.meta_pressed: return
	var key = e.keycode if e.keycode else e.physical_keycode
	if key == KEY_F11 and not e.echo:
		dispatch("fullscreen")
		return
	if page == "card" and not modal and not e.echo:
		if key == KEY_F:
			dispatch("turn_card")
			return
		if menu.inspect_zoom:
			match key:
				KEY_LEFT, KEY_RIGHT:
					viewer.slide = false
					viewer.yaw += PI / 12.0 * (-1 if key == KEY_LEFT else 1)
					return
				KEY_UP, KEY_DOWN:
					viewer.slide = false
					viewer.pitch = clampf(viewer.pitch + (- 0.1 if key == KEY_UP else 0.1), - 0.96, 0.96)
					return
				KEY_PLUS, KEY_EQUAL, KEY_KP_ADD:
					dispatch("zoom_plus")
					return
				KEY_MINUS, KEY_KP_SUBTRACT:
					dispatch("zoom_minus")
					return
				KEY_0, KEY_KP_0:
					dispatch("reset_card")
					return
	if key == KEY_TAB and not e.echo:
		ui.next_focus(e.shift_pressed)
		return
	if benchmark:
		if not e.echo and key in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]: end_benchmark()
		return
	if ui.scroll_max > 0 and not modal and key in [KEY_UP, KEY_DOWN, KEY_PAGEUP, KEY_PAGEDOWN, KEY_HOME, KEY_END]:
		scroll_to(scroll + {KEY_UP: -65, KEY_DOWN: 65, KEY_PAGEUP: -328, KEY_PAGEDOWN: 328, KEY_HOME: -1000000.0, KEY_END: 1000000.0} [key])
		return
	if e.echo: return
	if key in [KEY_ENTER, KEY_KP_ENTER] and ui.focus and ui.labels.has(ui.focus):
		dispatch(ui.focus)
		return
	if key == KEY_ESCAPE or key == KEY_P:
		back()
		return
	if modal:
		if key == KEY_ENTER or key == KEY_KP_ENTER:
			if modal in ["settings", "testing", "controls", "detail", "exit_title"]: back()
			else: dispatch("accept")
		if modal == "detail" and key in [KEY_LEFT, KEY_RIGHT]: detail_rank = clampi(detail_rank + (-1 if key == KEY_LEFT else 1), 1, 6)
		return
	if Lib.problem:
		if key == KEY_ENTER: exit_game()
		return
	var confirm = key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	if page != "battle":
		if key in [KEY_RIGHT, KEY_LEFT, KEY_UP, KEY_DOWN]:
			var side = -1 if key in [KEY_UP, KEY_LEFT] else 1
			if page == "formation":
				var target = Profile.next_hero(hero, side)
				if target != hero: set_hero(target)
			elif page == "stages": dispatch("part/" + str(posmod(menu.chapter + side, mini(Profile.account.parts + 1, 3))))
			elif page == "codex": dispatch("tab/" + str(posmod(tab + side, scrolls.size())))
			elif page == "bestiary" and entries:
				var i = posmod(entries.find(enemy) + side, entries.size())
				select_enemy(entries[i])
				scroll_to(i * 57 - 35)
		if confirm:
			match page:
				"home": dispatch("formation")
				"formation": dispatch("practice/0" if training else "stages")
				"stages": dispatch("start")
				"card": dispatch("inspect_card")
				"unseal": dispatch("skip_packet")
				"training": dispatch("practice/0")
		return
	if not s: return
	if key == KEY_F: dispatch("speed")
	if s.mode == "aim":
		if confirm: dispatch("cast")
		else:
			var dir = direction()
			if dir.length_squared() > 0.01:
				s.aim.a = dir.angle()
				render_world()
		return
	if s.mode == "play" and confirm: dispatch("cast")
	elif s.mode == "pause" and confirm: dispatch("resume")
	elif s.mode in ["spin", "prize"] and confirm: dispatch("wheel")
	elif s.mode == "result" and confirm: dispatch("start")
	elif key >= KEY_1 and key <= KEY_6:
		if s.mode == "choose": dispatch("choose/" + str(key - KEY_1))
		elif s.mode == "fusion": dispatch("fuse/" + str(key - KEY_1))

func _input(event):
	if not ui or native_pending or qa_hold: return
	if summons.screen:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F11:
			fullscreen(not Profile.prefs.fullscreen)
		return
	if event is InputEventKey:
		if event.pressed: keyboard(event)
	elif event is InputEventMouseMotion: pointer_move(event.position)
	elif event is InputEventMouseButton:
		if page == "card" and not modal:
			if menu.inspect_zoom and viewer and event.button_index == MOUSE_BUTTON_RIGHT:
				if event.pressed: viewer.drag_begin(event.position, true)
				else: viewer.action = ""
				return
			if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
				if not menu.inspect_zoom and event.button_index == MOUSE_BUTTON_WHEEL_UP:
					dispatch("enlarge")
				elif menu.inspect_zoom and viewer:
					viewer.zoom_to(viewer.requested * pow(1.21, (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1) * event.factor), event.position)
				return
		match event.button_index:
			MOUSE_BUTTON_LEFT: pointer_button(event.position, event.pressed)
			MOUSE_BUTTON_RIGHT:
				if event.pressed: back()
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP:
				if event.pressed and ui.scroll_max > 0: scroll_to(scroll + (-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1) * 85 * event.factor)
	elif event is InputEventScreenTouch and event.index == 0: pointer_button(event.position, event.pressed)
	elif event is InputEventScreenDrag and event.index == 0: pointer_move(event.position)
