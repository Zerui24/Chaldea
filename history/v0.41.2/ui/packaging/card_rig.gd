extends SubViewport

const VIEW = Rect2(0, 0, 888, 648)
const FIT = Vector2(400.0, 600.0)
const DEPTH = 0.011
const DIST = 7.6
const EXTENT = Vector2(2.0, 3.0)
const U = 444
var camera = Camera3D.new()
var model = MeshInstance3D.new()
var front = ShaderMaterial.new()
var rear = ShaderMaterial.new()
var shape = {}
var card_id = ""
var yaw = 0.0
var pitch = 0.0
var requested = 1.0
var mag = 1.0
var anchor = Vector2.ZERO
var goal = Vector2.ZERO
var turning = false
var previous = -1.0
var action = ""
var last = Vector2.ZERO
var from = 0.0
var to = 0.0
var lean = 0.0
var started = -10.0
var slide = false
var started_at = -1.0

func _ready():
	transparent_bg = true
	own_world_3d = true
	gui_disable_input = true
	size = Vector2i(VIEW.size)
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(camera)
	add_child(model)
	camera.current = true
	camera.position.z = DIST
	model.extra_cull_margin = 12.0

func surface(mesh, verts, norms, uv, idx, mat):
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(mesh.get_surface_count() - 1, mat)

func outline():
	var bounds = PackedFloat32Array()
	for row in U + 1:
		var y = float(row) / U
		var radius = 54.0
		var distance = maxf(0.0, radius - minf(y, 1.0 - y) * 1330.5)
		var inset = radius - sqrt(maxf(0.0, radius * radius - distance * distance))
		bounds.append(0.5 - inset / 887.0)
	return bounds

func laminate():
	var mesh = ArrayMesh.new()
	var bounds = outline()
	var contour = PackedVector2Array()
	for row in U + 1:
		contour.append(Vector2(bounds[row], 0.5 - float(row) / U) * EXTENT)
	for row in range(U, -1, -1):
		contour.append(Vector2(- bounds[row], 0.5 - float(row) / U) * EXTENT)
	for side in [1.0, -1.0]:
		var vert = PackedVector3Array()
		var normal = PackedVector3Array()
		var uv = PackedVector2Array()
		var idx = PackedInt32Array()
		for row in U + 1:
			var v = float(row) / U
			var width = bounds[row]
			for s in [-1.0, 1.0]:
				var x = width * s
				vert.append(Vector3(x * EXTENT.x, (0.5 - v) * EXTENT.y, DEPTH * side))
				normal.append(Vector3(0, 0, side))
				uv.append(Vector2(0.5 + x * side, v))
			if row == U: break
			var k = row * 2
			if side > 0.0: idx.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
			else: idx.append_array(PackedInt32Array([k, k + 2, k + 1, k + 1, k + 2, k + 3]))
		surface(mesh, vert, normal, uv, idx, front if side > 0.0 else rear)
	var rim = StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	rim.albedo_color = Color("eeb967")
	var vv = PackedVector3Array()
	var ns = PackedVector3Array()
	var uvs = PackedVector2Array()
	var indices = PackedInt32Array()
	for i in contour.size():
		var point = contour[i]
		var delta = (contour[(i + 1) % contour.size()] - point).normalized()
		for z in [- DEPTH, DEPTH]:
			vv.append(Vector3(point.x, point.y, z))
			ns.append(Vector3(- delta.y, delta.x, 0.0))
			uvs.append(Vector2(z, point.y))
		var k = i * 2
		var n = (k + 2) % int(2 * contour.size())
		indices.append_array(PackedInt32Array([k, k + 1, n, k + 1, n + 1, n]))
	surface(mesh, vv, ns, uvs, indices, rim)
	return mesh

func clamp_pan(point, scale_factor):
	var max_move = (FIT * scale_factor - VIEW.size) * 0.5 + Vector2(39.0, 31.0)
	if scale_factor <= 1.01: return Vector2.ZERO
	max_move = max_move.max(Vector2.ZERO)
	return point.clamp(- max_move, max_move)

func zoom_to(value, pos = VIEW.size * 0.5):
	var k = clampf(value, 1.0, 5.0)
	var pivot = pos - VIEW.size * 0.5 if VIEW.has_point(pos) else Vector2.ZERO
	goal = clamp_pan(pivot - (pivot - goal) * (k / requested), k)
	requested = k

func flip(time):
	if slide:
		yaw = lerpf(from, to, smoothstep(0.0, 0.57, time - started))
	started = time
	from = yaw
	lean = pitch
	to = (floorf(yaw / PI + 0.5) + 1.0) * PI
	slide = true
	action = ""

func reset_view():
	slide = false
	action = ""
	yaw = 0.0
	pitch = 0.0
	turning = false
	zoom_to(1.0)

func drag_begin(pos, right):
	if not VIEW.has_point(pos): return
	action = "turn" if right or turning or requested <= 1.01 else "pan"
	slide = false
	last = pos

func drag(pos):
	if not action: return
	var step = pos - last
	last = pos
	if action == "turn":
		yaw = wrapf(yaw + step.x * 0.0108, - PI, PI)
		pitch = clampf(pitch + step.y * 0.005, - 0.96, 0.96)
	else:
		goal = clamp_pan(goal + step, requested)
		anchor = goal

func is_back(): return cos(yaw) < 0.0

func present(app):
	if not card_id: return
	var scale_ratio = clampf(minf(get_window().size.x / 1152.0, get_window().size.y / 648.0), 1.0, 2.0)
	var dims = Vector2i((VIEW.size * scale_ratio).round())
	if size != dims: size = dims
	var clock = app.now
	var dt = maxf(0.0, clock - previous)
	previous = clock
	var q = 1.0 - exp(- dt * 15.0)
	anchor = anchor.lerp(goal, q)
	mag = lerpf(mag, requested, q)
	var f = 0.0
	if slide:
		var k = smoothstep(0.0, 0.57, clock - started)
		yaw = lerpf(from, to, k)
		pitch = lean * (1.0 - k)
		f = sin(k * PI)
		if k >= 1.0:
			yaw = wrapf(to, - PI, PI)
			slide = false
	var scale_factor = mag / (1.0 + f * 0.31)
	var ratio = (EXTENT.y / FIT.y) / scale_factor
	camera.fov = rad_to_deg(2.0 * atan(ratio * 324.0 / DIST))
	camera.position = Vector3(- anchor.x * ratio, anchor.y * ratio, DIST)
	model.rotation = Vector3(pitch - 0.077 * f, yaw, 0.038 * f)
	front.set_shader_parameter("look", Vector2(sin(yaw), sin(pitch)))
	front.set_shader_parameter("seconds", clock)
	rear.set_shader_parameter("clock", clock - started_at)
	render_target_update_mode = SubViewport.UPDATE_ONCE
