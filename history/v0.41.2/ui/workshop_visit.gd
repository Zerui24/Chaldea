extends Control

const COUNTER = "res://art/workshop/counter.png"
const ACTOR = "res://shopkeeper_46/Shopkeeper.tscn"
const PANEL = Rect2(804, 22, 322, 604)
const STONE_ACTION = Rect2(828, 484, 274, 48)
const ART_RECT = Rect2(-16, 71, 822, 500)
const VISIBLE_PAGES = ["bench", "vinci"]
const SUBPAGES = ["shop", "codex", "bestiary", "grail", "talents", "materials", "combos", "achievements"]
const WIDE_PANEL = Rect2(626, 22, 500, 604)
var speaker = preload("res://shopkeeper_46/dialogue.gd").new()
var positions = {}
var ease = 0.0
const HOVER_DELAY = 0.16

var keeper
var backdrop
var aperture
var counter
var page = ""
var hint = ""
var dwell = 0.0
var acknowledged = false
var entry_pointer = Vector2.INF

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(speaker)
	hide()

func panel_rect():
	return WIDE_PANEL if page in SUBPAGES else PANEL

func _process(dt):
	if not visible or not keeper: return
	var target = 1.0 if page in SUBPAGES else 0.0
	if ease == target: return
	ease = move_toward(ease, target, dt / 0.34)
	var f = smoothstep(0.0, 1.0, ease)
	var slot = keeper.get_parent()
	slot.pivot_offset = Vector2(0, ART_RECT.size.y)
	slot.scale = Vector2.ONE * (1.0 - 0.1 * f)
	slot.position = ART_RECT.position - Vector2(87.0 * f, 0.0)

func _notification(what):
	if what == NOTIFICATION_WM_MOUSE_EXIT and visible:
		hint = ""
		acknowledged = false
		dwell = 0.0

func _mount():
	ease = 0.0
	backdrop = load(COUNTER)
	aperture = Control.new()
	aperture.name = "BehindCounter"
	aperture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aperture.size = size
	add_child(aperture)
	var slot = Control.new()
	slot.name = "ActorSlot"
	slot.position = ART_RECT.position
	slot.size = ART_RECT.size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aperture.add_child(slot)
	keeper = load(ACTOR).instantiate()
	keeper.autoplay = false
	slot.add_child(keeper)
	keeper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	counter = preload("res://ui/workshop_counter.gd").new()
	counter.name = "Foreground"
	counter.install(backdrop, size, PANEL)
	add_child(counter)
	keeper.tapped.connect(speaker.cue.bind("tap"))
	keeper.start_visit()
	speaker.begin(keeper)
	queue_redraw()

func sync_view(next, modal, cursor):
	var changed = page != next
	var arriving = next in VISIBLE_PAGES or (next in SUBPAGES and (visible or next in ["shop", "achievements"]))
	hint = ""
	dwell = 0.0
	acknowledged = false
	entry_pointer = cursor if arriving else Vector2.INF
	page = next
	if arriving:
		if not keeper: _mount()
		elif changed: speaker.pane(page)
		counter.menu_rect = panel_rect()
		keeper.interaction_enabled = modal == ""
		show()
		return
	hide()
	if keeper:
		positions.clear()
		speaker.finish()
		keeper.end_visit()
		aperture.queue_free()
		counter.queue_free()
		counter = null
		keeper = null
		aperture = null
		backdrop = null
		queue_redraw()

func _draw():
	if backdrop:
		draw_texture_rect(backdrop, Rect2(Vector2.ZERO, size), false)

func point_at(key, cursor, keyboard, dt):
	if not visible or not keeper.interaction_enabled: return
	if not keyboard and cursor == entry_pointer: return
	entry_pointer = Vector2.INF
	if page == "vinci" and not key and STONE_ACTION.has_point(cursor): key = "stone"
	if page in SUBPAGES and key.contains("/"): key = ""
	if key != hint:
		hint = key
		dwell = 0.0
		acknowledged = false
	if not hint or acknowledged: return
	if keeper.phase == &"responding":
		acknowledged = true
		return
	dwell += dt
	if dwell >= HOVER_DELAY and keeper.phase == &"idle":
		acknowledged = keeper.respond()
