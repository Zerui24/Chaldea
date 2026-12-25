extends RefCounted

const Screen = preload("res://Gacha/scenes/GachaScreen.tscn")
const Service = preload("res://Gacha/scripts/service.gd")
const Stack = preload("res://Gacha/scripts/home_stack.gd")
var screen
var saved
var demo
var active
var stack

func mount(app):
	stack = Stack.new()
	stack.name = "ServantDisplay"
	app.ui.add_child(stack)
	saved = Service.new(Service.open_saved(Profile.no_save))
	demo = Service.new()
	active = saved
	if saved.ledger.data.visible: saved.rescan()

func sync(app):
	if not stack: return false
	var latest = demo if Profile.testing else saved
	if active != latest:
		active = latest
		stack.promoted = 0
		for c in stack.nodes: c.clear()
	stack.service = active
	var should = not screen and app.page == "home" and not app.modal and not Lib.problem and active.ledger.data.visible
	if should and not active.session_home:
		for card in stack.nodes:
			if card.id: card.clear()
	stack.visible = should
	return should

func enter(app, intent = null):
	if screen or app.page != "home" or app.modal or app.s or app.benchmark or app.native_pending or Lib.problem: return
	app.mouse_press = ""
	app.dragging = false
	app.ui.hide()
	if not intent or not active.scanned: active.rescan()
	screen = Screen.instantiate()
	screen.model = active
	screen.open_intent = intent
	screen.close_requested.connect(leave.bind(app), CONNECT_ONE_SHOT)
	screen.cue_requested.connect(app.sound.trigger)
	app.add_child(screen)
	app.sound.enter("archive")

func leave(app):
	if not screen: return
	screen.hide()
	screen.queue_free()
	screen = null
	app.ui.show()
	app.change_focus()
	app.ui.cursor = app.get_viewport().get_mouse_position()
	app.fps_stamp = 0
	stack.promoted = 0
	app.sound.trigger("cancel")
	app.sync()
	app.ui.queue_redraw()

func handle(app, code, slot):
	if screen: return true
	if app.page != "home" or app.modal: return false
	match code:
		"spirit_pool": enter(app)
		"spirit_empty", "empty_spirit_card":
			enter(app, {"state": "import"} if active.ledger.data.inventory else null)
		"switch_display":
			if stack.locked(app.now) or app.ui.deck.shifting(app.now): return true
			if not active.toggle_display():
				app.message("未能保存展示设置")
				return true
			stack.promoted = 0
			app.sound.trigger("fan")
			app.change_focus()
		"spirit_setup": enter(app, {"state": "arrange"})
		"spirit_view":
			if stack.locked(app.now) or slot < 0 or slot >= active.session_home.size(): return true
			if slot == 0:
				var r = active.session_home[0]
				enter(app, {"state": "inspect", "id": r.id, "stage": r.stage})
			elif stack.change(slot, app.now): app.sound.trigger("fan")
		"spirit_shuffle":
			if not stack.locked(app.now):
				var old = active.session_home.duplicate(true)
				if not active.display_mode(true, true):
					app.message("切换未保存")
				elif old and active.session_home.size() > 1 and old[0].id == active.session_home[0].id:
					active.session_home.push_back(active.session_home.pop_front())
		_: return false
	app.sync()
	return true
