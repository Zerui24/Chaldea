extends "res://ui/packaging/card_rig.gd"
const ART = preload("res://ui/packaging/art.gdshader")
const FOIL = preload("res://ui/packaging/foil.gdshader")
const BACK = preload("res://ui/packaging/reverse.png")
const CREST = preload("res://ui/packaging/reverse_relief.png")

func _ready():
	super._ready()
	front.shader = ART
	rear.shader = FOIL
	rear.set_shader_parameter("card", true)
	rear.set_shader_parameter("print_tex", BACK)
	rear.set_shader_parameter("relief_tex", CREST)

func show_card(app, flip_first = false):
	card_id = app.menu.card
	var rarity = int(Lib.essence_by_id[card_id].rarity)
	var frame = app.ui.deck.COLLECTIBLE_FRAMES[rarity]
	if not shape.has(rarity): shape[rarity] = laminate()
	model.mesh = shape[rarity]
	front.set_shader_parameter("relic", Lib.collectible(card_id))
	front.set_shader_parameter("words", app.ui.deck.surface.get_texture())
	front.set_shader_parameter("frame", frame)
	front.set_shader_parameter("engraving", app.ui.deck.INLAY)
	rear.set_shader_parameter("shaped", true)
	front.set_shader_parameter("rank", float(rarity))
	yaw = 0.0
	pitch = 0.0
	action = ""
	requested = 1.0 if flip_first else 2.0
	mag = 0.85
	anchor = Vector2.ZERO
	goal = Vector2.ZERO if flip_first else Vector2(0, 79.0)
	turning = flip_first
	slide = false
	started_at = app.now
	previous = app.now
	if flip_first: flip(app.now)
	present(app)

func stop():
	front.set_shader_parameter("relic", null)
	front.set_shader_parameter("words", null)
	action = ""
	card_id = ""
	render_target_update_mode = SubViewport.UPDATE_DISABLED
