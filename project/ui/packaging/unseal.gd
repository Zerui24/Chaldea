extends SubViewport

const FOIL = preload("res://ui/packaging/foil.gdshader")
const INK = preload("res://ui/packaging/packet.png")
const STAMP = preload("res://ui/packaging/packet_relief.png")
const BACK = preload("res://ui/packaging/reverse.png")
const CREST = preload("res://ui/packaging/reverse_relief.png")
const DURATION = 3.88
const DEAL = 3.96
const BATCH_END = 4.68
const CRACK = 0.91
const LENGTH = 0.54
const FAN = 2.72
const H = 2.52
const W = 1.68
const CORNER = W * 54.0 / 887.0
var pouch = Node3D.new()
var stack = Node3D.new()
var eye = Camera3D.new()
var cards = []
var inks = []
var body = []
var previous = -1.0
var count = 1
var cover
var crease = PackedFloat32Array()
var glint = Vector2.ZERO
var edge_gleam = Vector2.ZERO

func _ready():
	size = Vector2i(1152, 648)
	transparent_bg = true
	own_world_3d = true
	msaa_3d = Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.fov = 36.0
	eye.position.z = 6.6
	eye.current = true
	add_child(pouch)
	add_child(stack)
	for i in 129:
		var x = float(i) / 128.0
		crease.append(0.163 + 0.0035 * sin(x * 58.0) + 0.003 * sin(x * 41.0) + 0.0038 * sin(i * 2.71) + 0.0012 * sin(i * 18.0))
	for strip in [false, true]:
		for side in [-1.0, 1.0]:
			var ink = foil(false)
			ink.set_shader_parameter("strip", strip)
			ink.set_shader_parameter("side", side)
			var shell = sheet(strip, side)
			shell.material_override = ink
			body.append(shell)
			pouch.add_child(shell)
	cover = foil(true)
	cover.set_shader_parameter("shaped", true)
	var book = gilt_card()
	for i in 10:
		var card = MeshInstance3D.new()
		card.mesh = book
		cards.append(card)
		stack.add_child(card)

func foil(card):
	var ink = ShaderMaterial.new()
	ink.shader = FOIL
	ink.set_shader_parameter("card", card)
	ink.set_shader_parameter("print_tex", BACK if card else INK)
	ink.set_shader_parameter("relief_tex", CREST if card else STAMP)
	inks.append(ink)
	return ink

func surface(mesh, verts, uvs, indices, normals, uv2 = PackedVector2Array()):
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_TEX_UV] = uvs
	if uv2.size(): a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

func sheet(strip, side):
	var m = ArrayMesh.new()
	var rows = 25 if strip else 80
	var vv = PackedVector3Array()
	var ns = PackedVector3Array()
	var uv = PackedVector2Array()
	var uv2 = PackedVector2Array()
	var idx = PackedInt32Array()
	for j in rows + 1:
		var y = float(j) / rows
		for i in 129:
			var u = float(i) / 128.0
			var v = lerpf(0.0, crease[i], y) if strip else lerpf(crease[i], 1.0, y)
			vv.append(Vector3((u - 0.5) * 2.2, (0.5 - v) * 3.28, side * 0.1))
			ns.append(Vector3(0, 0, side))
			uv.append(Vector2(u, v))
			uv2.append(Vector2(abs(v - crease[i]), abs(u * 2.0 - 1.0)))
			if i < 128 and j < rows:
				var k = j * 129 + i
				if side > 0: idx.append_array(PackedInt32Array([k, k + 1, k + 129, k + 1, k + 130, k + 129]))
				else: idx.append_array(PackedInt32Array([k, k + 129, k + 1, k + 1, k + 129, k + 130]))
	surface(m, vv, uv, idx, ns, uv2)
	var obj = MeshInstance3D.new()
	obj.mesh = m
	obj.extra_cull_margin = 4.0
	return obj

func gilt_card():
	var m = ArrayMesh.new()
	var outline = PackedVector2Array()
	for i in 4:
		var a = Vector2.from_angle((i + 0.5) * PI * 0.5).sign() * (Vector2(W, H) * 0.5 - Vector2.ONE * CORNER)
		for j in 9: outline.append(a + Vector2.from_angle((i + j / 8.0) * PI * 0.5) * CORNER)
	var size_n = outline.size()
	var vv = PackedVector3Array([Vector3(0, 0, 0.008)])
	var ns = PackedVector3Array([Vector3.BACK])
	var uv = PackedVector2Array([Vector2(0.5, 0.5)])
	var idx = PackedInt32Array()
	for i in size_n:
		var pt = outline[i]
		vv.append(Vector3(pt.x, pt.y, 0.008))
		ns.append(Vector3.BACK)
		uv.append(pt / Vector2(W, - H) + Vector2(0.5, 0.5))
		idx.append_array(PackedInt32Array([0, (i + 1) % size_n + 1, i + 1]))
	surface(m, vv, uv, idx, ns)
	m.surface_set_material(0, cover)
	vv.clear()
	ns.clear()
	uv.clear()
	idx.clear()
	for i in size_n:
		var pt = outline[i]
		var after = outline[(i + 1) % size_n]
		var n = (after - pt).normalized()
		for z in [0.008, - 0.008]:
			vv.append(Vector3(pt.x, pt.y, z))
			ns.append(Vector3(n.y, - n.x, 0))
			uv.append(Vector2(0, z))
		var j = i * 2
		var k = ((i + 1) % size_n) * 2
		idx.append_array(PackedInt32Array([j, j + 1, k, j + 1, k + 1, k]))
	surface(m, vv, uv, idx, ns)
	var rim = StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	rim.albedo_color = Color("ffdc87")
	m.surface_set_material(1, rim)
	return m

func start(total):
	previous = -1.0
	count = total
	for ink in inks: ink.set_shader_parameter("stack_depth", 0.008 + 0.009 * (total - 1))
	for i in cards.size(): cards[i].visible = i < total
	present(0.0)

func finish_time():
	return DURATION if count == 1 else BATCH_END

func present(t):
	if previous == t: return
	previous = t
	var entry = 1.0 - pow(1.0 - clampf(t / 0.51, 0.0, 1.0), 3.0)
	var strain = smoothstep(0.66, 0.94, t) - smoothstep(0.94, 1.38, t)
	var front = lerpf(- 0.05, 1.27, smoothstep(0.0, 1.0, (t - CRACK) / LENGTH))
	var peel = pow(smoothstep(1.27, 1.88, t), 1.5)
	var opening = smoothstep(0.95, 1.65, t)
	var lift = smoothstep(1.5, 2.28, t)
	var drop = smoothstep(1.65, 2.46, t)
	var settle = smoothstep(1.93, 2.56, t)
	var wide = 1.0 - pow(1.0 - clampf((t - FAN) / 0.71, 0.0, 1.0), 3.0)
	var end = smoothstep(3.51, DURATION, t)
	var multi = count == 10
	for ink in inks:
		ink.set_shader_parameter("clock", t)
		if ink == cover: continue
		ink.set_shader_parameter("front", front)
		ink.set_shader_parameter("peel", peel)
		ink.set_shader_parameter("open", opening)
		ink.set_shader_parameter("lift", lift)
	pouch.rotation = Vector3(- 0.39 * (1.0 - entry) + 0.16 * sin(t * 3.0) + 0.39 * opening + 0.26 * drop,
		1.35 * (1.0 - entry) + 0.5 * cos(t * 5.2 - 0.41) + 0.17 * strain - 0.47 * drop,
		- 0.29 * (1.0 - entry) + 0.055 * sin(t * 4.0) - 0.084 * strain + 0.21 * drop)
	pouch.position = Vector3(- 0.95 * (1.0 - entry) + 0.085 * sin(t * 4.0) - 0.35 * drop, -1.83 * (1.0 - entry) + 0.055 * sin(t * 4.4) - 4.45 * drop, - 0.8 * (1.0 - entry) + 0.08 * cos(t * 6.0))
	pouch.visible = t < 2.37
	for i in [2, 3]:
		body[i].position = Vector3(peel * 0.92, peel * 0.68 + drop * 6.0, 0.0)
		body[i].visible = t < 1.82
	glint = eye.unproject_position(pouch.to_global(Vector3((clampf(front, 0.0, 1.0) - 0.5) * 1.926, 1.108, 0.1)))
	edge_gleam = eye.unproject_position(pouch.to_global(Vector3(- 0.9, 1.105, 0.24)))
	stack.visible = t > 1.05
	var swivel = smoothstep(1.78, 2.53, t)
	var anchor = pouch.transform * Vector3(0.0, - 0.026 + 0.92 * lift + 3.7 * drop, 0.0)
	stack.position = anchor.lerp(Vector3(0, 0.06, 1.45), swivel)
	stack.position.z += 0.21 * settle - (2.16 if multi else 0.09) * wide + (0.0 if multi else end * 0.31)
	stack.position.y -= 0.26 * wide if multi else 0.055 * wide
	stack.rotation = pouch.rotation.lerp(Vector3(0.035, - 0.24, 0), swivel)
	stack.rotation.y += 0.56 * sin((t - 2.46) * 3.78) * settle * (1.0 - wide * 0.9)
	stack.rotation.x += 0.18 * sin((t - 2.15) * 3.0) * swivel
	if not multi:
		stack.position.x -= 0.99 * end
		stack.rotation.y += 0.52 * wide - 0.2 * wide * sin(5.0 * t) - 1.72 * end
		stack.rotation.z = 0.06 * sin(t * 3.0) * wide + stack.rotation.z * (1.0 - wide)
	else:
		stack.rotation.y = lerpf(stack.rotation.y, 0.0, wide)
		stack.rotation.x *= 1.0 - wide
	for i in count:
		var c = cards[i]
		var q = (i - 4.5) / 4.5 if multi else 0.0
		var a = q * 0.69 * wide
		var flip_at = DEAL + 0.048 * i
		var travel = smoothstep(flip_at - 0.47, flip_at, t) if multi else 0.0
		var flip = smoothstep(flip_at - 0.16, flip_at, t) if multi else 0.0
		c.visible = flip < 0.999
		c.rotation = Vector3(0.0, - PI * 0.5 * flip, - a * (1.0 - travel))
		var from = Vector3(sin(a) * 3.54, 0.33 * wide * (1.0 if multi else 0.0) - 3.54 * (1.0 - cos(a)),
			(i - (count - 1) * 0.5) * (0.018 + 0.006 * wide))
		var target = Vector2(186 + 195 * (i % 5), 207 + 225 * floori(float(i) / 5))
		var to = stack.to_local(eye.project_position(target, 6.61 - i * 0.001))
		c.scale = Vector3.ONE.lerp(Vector3(0.52, 0.52, 1.0), travel)
		c.position = from.lerp(to, travel)
		c.position.z += 0.39 * sin(PI * travel)
	render_target_update_mode = SubViewport.UPDATE_ONCE
