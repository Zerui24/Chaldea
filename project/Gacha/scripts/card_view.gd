extends Node2D
const PrintLayer = preload("res://Gacha/scripts/print_layer.gd")
const PAPER = preload("res://Gacha/shaders/card.gdshader")
const SIZE = Vector2(512.0, 875.0)
var sheet = SubViewport.new()
var layers = PrintLayer.new()
var face = Sprite2D.new()
var film = ShaderMaterial.new()
var id = ""
var stage = -1
var words = true
var back_tex
var revision = 0
var library
var hue = Color("ffce72")

func _ready():
	sheet.size = Vector2i(512, 875)
	sheet.disable_3d = true
	sheet.gui_disable_input = true
	sheet.transparent_bg = true
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sheet.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.add_child(layers)
	add_child(sheet)
	film.shader = PAPER
	face.material = film
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	face.texture = sheet.get_texture()
	add_child(face)
	visible = false

static func tone(stars):
	if stars >= 4: return Color("ffd17d")
	if stars == 3: return Color("b8eaff")
	if stars == 0: return Color("bb91ff")
	return Color("ffa778")

func bind(source, key, number = -1, lettering = true):
	if not source.cards.has(key):
		clear()
		return false
	var entry = source.cards[key]
	if not number in entry.stages: number = entry.ascension
	if key == id and stage == number and words == lettering and library == source and revision == source.generation: return true
	library = source
	revision = source.generation
	id = key
	stage = number
	words = lettering
	layers.entry = entry
	layers.stage = stage
	layers.illustration = source.texture(entry.arts[stage])
	layers.frame = source.texture(entry.frame)
	layers.show_words = lettering
	back_tex = source.texture(entry.back)
	hue = tone(entry.rarity)
	film.set_shader_parameter("hue", hue)
	layers.queue_redraw()
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	return true

func clear():
	visible = false
	id = ""
	library = null
	back_tex = null
	face.texture = sheet.get_texture()
	layers.entry = {}
	layers.frame = null
	layers.illustration = null

func pose(pos, height, spin = 0.0, lean = 0.0, roll = 0.0, alpha = 1.0, shine = -2.0, energy = 0.0):
	if not id or height < 1.0 or alpha < 0.005:
		visible = false
		return
	visible = true
	position = pos
	rotation = roll
	scale = Vector2.ONE * height / SIZE.y
	var rear = cos(spin) < 0.0
	face.texture = back_tex if rear and back_tex else sheet.get_texture()
	face.modulate = Color(1.0, 1.0, 1.0, clampf(alpha, 0.0, 1.0))
	film.set_shader_parameter("yaw", spin)
	film.set_shader_parameter("pitch", lean)
	film.set_shader_parameter("energy", energy)
	film.set_shader_parameter("glint", shine)
	film.set_shader_parameter("missing_reverse", rear and not back_tex)
