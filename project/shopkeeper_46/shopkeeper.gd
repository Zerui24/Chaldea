extends Control

signal phase_changed(new_phase: StringName)
signal tapped
signal greeting_finished
signal response_finished

const Pose:= preload("pose.gd")
const ART:= preload("art.png")
const EXPRESSIONS:= preload("expressions.png")
const SKIN_SHADER:= preload("shopkeeper.gdshader")
const OPENING_SECONDS:= 4.6
const RESPONSE_SECONDS:= 5.32
const IDLE_SECONDS:= 12.0
const STAGE:= Vector2(1792.0, 1080.0)

@export var autoplay:= true

@export_range (672, 1792, 112) var render_width:= 1120

@export var interaction_enabled:= true

var phase: StringName = &"stopped"
var elapsed:= 0.0
var response_time:= -1.0
var _pose:= Pose.new()
var _projection:= preload("projection.gd").new()
var _buffer: SubViewport
var _rig_material: ShaderMaterial
var _inside_window:= true
var _pointer:= Vector2.INF
var _test_click:= false
var _hit_checked:= false
var _hit:= false
var _area:= Rect2()

func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_PASS
	_buffer = SubViewport.new()
	_buffer.name = "TransparentCharacter"
	_buffer.size = Vector2i(render_width, roundi(render_width * STAGE.y / STAGE.x))
	_buffer.disable_3d = true
	_buffer.transparent_bg = true
	_buffer.gui_disable_input = true
	_buffer.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_buffer)
	var mesh:= MeshInstance2D.new()
	mesh.name = "LayeredRig"
	mesh.mesh = Pose.DATA.mesh
	mesh.texture = ART
	mesh.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mesh.scale = Vector2(_buffer.size) / STAGE
	_rig_material = ShaderMaterial.new()
	_rig_material.shader = SKIN_SHADER
	_rig_material.set_shader_parameter("expressions", EXPRESSIONS)
	mesh.material = _rig_material
	_buffer.add_child(mesh)
	add_child(_projection)
	var composite:= CanvasItemMaterial.new()
	composite.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	composite.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = composite
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	resized.connect(_resize)
	visibility_changed.connect(_sync_activity)
	_resize()
	if autoplay:
		start_visit()
	else:
		_sync_activity()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_inside_window = false
		_pointer = Vector2.INF
	elif what == NOTIFICATION_WM_MOUSE_ENTER or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_inside_window = true

func _resize() -> void:
	_pointer = Vector2.INF
	var dims:= STAGE * minf(size.x / STAGE.x, size.y / STAGE.y)
	_area = Rect2(Vector2((size.x - dims.x) * 0.5, size.y - dims.y), dims)
	_projection.position = _area.position
	_projection.scale = dims / STAGE
	_sync_activity()
	queue_redraw()

func _sync_activity() -> void:
	if not is_instance_valid(_buffer):
		return
	var on:= is_visible_in_tree() and phase != &"stopped" and _area.has_area()
	set_process(on)
	set_process_input(on)
	_buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		_test_click = false
		_pointer = Vector2.INF

func _draw() -> void:
	if phase != &"stopped" and _area.has_area() and is_instance_valid(_buffer):
		draw_texture_rect(_buffer.get_texture(), _area, false)

func _phase(next: StringName) -> void:
	if phase != next:
		phase = next
		phase_changed.emit(phase)

func start_visit() -> void:
	if phase != &"stopped":
		return
	_pose = Pose.new()
	elapsed = 0.0
	response_time = -1.0
	_phase(&"intro")
	if is_instance_valid(_rig_material):
		_paint(0.0)
	_sync_activity()
	queue_redraw()

func end_visit() -> void:
	_projection.hide()
	response_time = -1.0
	elapsed = 0.0
	_phase(&"stopped")
	_sync_activity()
	queue_redraw()

func perform(style, t, seconds, level, weight = 1.0):
	_pose.performance(style, t, seconds, level, weight)

func respond() -> bool:
	if phase != &"idle" or not interaction_enabled or not is_visible_in_tree():
		return false
	response_time = 0.0
	_phase(&"responding")
	return true

func _process(delta: float) -> void:
	if phase == &"stopped":
		return
	elapsed += delta
	var step:= delta
	if phase == &"intro" and elapsed + 1e-08 >= OPENING_SECONDS:
		elapsed = maxf(elapsed - OPENING_SECONDS, 0.0)
		step = elapsed
		_phase(&"idle")
		greeting_finished.emit()
	elif phase == &"responding":
		response_time += delta
		if response_time + 1e-08 >= RESPONSE_SECONDS:
			response_time = -1.0
			_phase(&"idle")
			response_finished.emit()
	if phase != &"intro":
		elapsed = fposmod(elapsed, IDLE_SECONDS)
	_paint(step)

func _paint(dt: float) -> void:
	var point:= Vector2.ZERO
	var tracking:= false
	if _area.has_area() and phase != &"intro" and interaction_enabled and _inside_window:
		var cursor:= get_viewport().get_mouse_position() if _pointer == Vector2.INF else _pointer
		tracking = get_viewport_rect().has_point(cursor)
		var local:= get_global_transform_with_canvas().affine_inverse() * cursor
		point = (local - _area.position) / _area.size * STAGE
	var params:= _pose.solve(phase == &"intro", elapsed, response_time, dt, point, tracking)
	_rig_material.set_shader_parameter("P", params)
	_projection.follow(_pose.acting, params[16])

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_inside_window = true
		_pointer = event.position
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_test_click = event.pressed and phase != &"stopped" and interaction_enabled
		_hit_checked = false
		if _test_click:
			_clear_test.call_deferred()

func _clear_test() -> void:
	_test_click = false

func _has_point(point: Vector2) -> bool:
	if not _test_click or not _area.has_point(point):
		return false
	if not _hit_checked:
		_hit = hit_test(point)
		_hit_checked = true
	return _hit

func hit_test(point: Vector2) -> bool:
	if phase == &"stopped" or not interaction_enabled or not is_visible_in_tree() or not _area.has_point(point):
		return false
	if DisplayServer.get_name() == "headless":
		return false
	var img:= _buffer.get_texture().get_image()
	if img == null or img.is_empty():
		return false
	var loc:= Vector2i((point - _area.position) / _area.size * Vector2(img.get_size()))
	return img.get_pixelv(loc.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).a > 0.12

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _test_click and _hit_checked and _hit:
			if phase != &"intro":
				respond()
				tapped.emit()
			accept_event()
