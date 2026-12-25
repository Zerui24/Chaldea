extends "res://ui/packaging/card_rig.gd"

const LAMINATE = preload("res://Gacha/shaders/foil.gdshader")
const ASPECT = 512.0 / 875.0
var source = null
var current_revision = -1
var opened = false

func _ready():
	super._ready()
	front = ShaderMaterial.new()
	front.shader = LAMINATE
	rear = ShaderMaterial.new()
	rear.shader = LAMINATE
	rear.set_shader_parameter("reverse", true)
	model.mesh = laminate()
	model.scale.x = ASPECT * 1.5

func outline():
	var shape_edges = PackedFloat32Array()
	for row in U + 1:
		var y = float(row) / U
		var radius = 9.0
		var delta = maxf(0.0, radius - minf(y, 1.0 - y) * 875.0)
		shape_edges.append(0.5 - (radius - sqrt(radius * radius - delta * delta)) / 512.0)
	return shape_edges

func clamp_pan(point, scale_factor):
	if scale_factor <= 1.01: return Vector2.ZERO
	var edge = ((Vector2(600.0 * ASPECT, 600.0) * scale_factor - VIEW.size) * 0.5 + Vector2(39.0, 31.0)).max(Vector2.ZERO)
	return point.clamp(- edge, edge)

func inspect(card, now, reset = true):
	card_id = card.id
	source = card
	opened = true
	var tone = card.hue
	front.set_shader_parameter("print_tex", card.sheet.get_texture())
	rear.set_shader_parameter("print_tex", card.back_tex)
	rear.set_shader_parameter("missing", not card.back_tex)
	rear.set_shader_parameter("metal", tone)
	front.set_shader_parameter("metal", tone)
	if reset:
		reset_view()
		mag = 0.84
		goal = Vector2.ZERO
		anchor = Vector2.ZERO
		started_at = now
		previous = now
	render_target_update_mode = SubViewport.UPDATE_ONCE

func stop():
	front.set_shader_parameter("print_tex", null)
	rear.set_shader_parameter("print_tex", null)
	card_id = ""
	source = null
	action = ""
	opened = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED
