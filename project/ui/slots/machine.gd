extends SubViewport

const Parts = preload("res://ui/slots/pieces.gd")
const Specs = preload("res://battle/reels.gd")
const PLATE = preload("res://ui/slots/emblem.png")
const STRIP = preload("res://ui/slots/symbols.svg.png")
const CRYSTAL = preload("res://ui/slots/crystal.svg.png")
const METAL = preload("res://ui/slots/metal.gdshader")
const LIGHTS = preload("res://ui/slots/emblem.gdshader")
const PAPER = preload("res://ui/slots/drum.gdshader")
const SIZE = Vector2(780, 536)
const INK = "200e27"
const BERRY = "650d44"
const EDGE = "eb479e"
const BRASS = "d39959"
const LIGHT = "ff67ac"
var cabinet = Node3D.new()
var lever = Node3D.new()
var drums = []
var metal = ShaderMaterial.new()
var signboard = ShaderMaterial.new()
var built = false

func _init():
	transparent_bg = true
	gui_disable_input = true
	own_world_3d = true
	size = Vector2i(1170, 804)
	render_target_update_mode = SubViewport.UPDATE_DISABLED

func setup():
	if built: return
	built = true
	var camera = Camera3D.new()
	camera.fov = rad_to_deg(2.0 * atan(268.0 / 1500.0))
	camera.near = 100.0
	camera.far = 3200.0
	camera.position = Vector3(0, 0, 1500)
	add_child(camera)
	add_child(cabinet)
	metal.shader = METAL
	signboard.shader = LIGHTS
	signboard.set_shader_parameter("emblem", PLATE)
	var body = Parts.new()
	body.box(0, -53, 12, 403, 266, 130, 32, 12, "36112d", 0.76)
	body.box(0, -61, 52, 421, 254, 75, 29, 10, BRASS, 0.91)
	body.box(0, -61, 66, 416, 248, 30, 29, 9, BERRY, 0.8)
	body.box(0, -61, 72, 401, 238, 30, 26, 10, "160d23", 0.57)
	body.box(0, -33, 73, 385, 186, 19, 16, 4, "431330", 0.63)
	body.box(0, -34, 74, 378, 177, 14, 16, 3.4, BRASS, 0.93)
	body.box(0, -34, 75, 371, 172, 14, 16, 3.4, INK, 0.36)
	body.box(0, 59, 124, 388, 26, 46, 11, 6, EDGE, 0.93)
	body.box(0, 60, 126, 373, 24, 13, 7, 3, "3b102d", 0.81)
	body.box(0, 47, 126, 363, 4, 20, 2, 1, BRASS, 0.8)
	body.box(0, -139, 119, 402, 52, 57, 14, 5, BRASS, 0.72)
	body.box(0, -139, 125, 397, 47, 19, 13, 4, INK, 0.62)
	body.box(0, -138, 128, 376, 36, 9, 12, 2, BERRY, 0.54)
	body.box(0, -138, 130, 370, 32, 6, 11, 1.4, "250e27", 0.4)
	body.box(0, -113, 125, 364, 5, 25, 2, 1, BRASS, 0.91)
	for side in [-1, 1]:
		body.box(side * 187, -34, 126, 26, 185, 48, 11, 6, EDGE, 0.9)
		body.box(side * 187, -34, 129, 21, 181, 17, 8, 3, INK, 0.72)
		body.box(side * 60, -34, 124, 15, 175, 35, 6, 3, BRASS, 0.8)
		body.box(side * 60, -34, 128, 11, 173, 9, 5, 2.3, "671543", 0.69)
		for n in 13:
			body.ball(side * 60, 39.0 - 12 * n, 129, 3.1, "ff96cf", 0.64, 1 + n)
			if n < 5 or n > 7: body.ball(side * 187, 39.0 - 12 * n, 131, 4.2, LIGHT, 0.72, 1 + n)
		var tip = [Vector2(side * 191, -21), Vector2(side * 169, -33), Vector2(side * 191, -45)]
		body.flat(tip, 135, "ffad4b", 0.85)
		body.flat([Vector2(side * 189, -25), Vector2(side * 175, -33), Vector2(side * 189, -41)], 136, "ffee81", 0.6, 3.0)
		body.gem(side * 60, -137, 133, 11, "ed3387", 1.0)
		body.gem(side * 167, -137, 133, 6, "f280bd", 3.0)
	for i in 3:
		body.heart((i - 1) * 120, -136, 133, 14, "ffd284", 0.0)
		body.heart((i - 1) * 120, -136, 134, 12, "ff307b", 100.0 + i)
	body.box(0, -185, 34, 365, 66, 157, 17, 8, BRASS, 1.0)
	body.box(0, -183, 48, 359, 61, 16, 14, 4, "400d2b", 0.62)
	body.box(0, -184, 53, 345, 47, 10, 10, 3.5, "831744", 0.58)
	body.box(0, -187, 66, 205, 22, 13, 11, 4, BRASS, 0.9)
	body.box(0, -187, 68, 192, 14, 9, 6, 2, "140b22", 0.25)
	for j in 7:
		body.box(0, -187 + j * 1.25, 69, 181, 1.1, 0.8, 0.46, 0.2, "45192c", 0.4)
	for sign in [-1, 1]:
		body.gem(sign * 131, -186, 61, 12, EDGE, 0.7)
		body.gem(sign * 151, -186, 61, 7, "f893b3", 1.0)
	body.box(0, -165, 136, 411, 20, 119, 9, 4, BRASS, 0.86)
	body.box(0, -165, 143, 404, 14, 28, 7, 3, INK, 0.83)
	for n in 33:
		body.ball(-192 + n * 12, -165, 144, 3.1, "ffc19c" if n % 2 else LIGHT, 0.63, n + 1.0)
	body.box(0, -212, 53, 376, 17, 164, 8, 3, INK, 0.77)
	body.box(0, -211, 58, 372, 5, 8, 2, 1, BRASS, 1.0)
	marquee(body)
	create_lever(body)
	body.done(cabinet, metal, "Cabinet")
	for i in 3: drums.append(drum(i))

func marquee(body):
	var edges = [34, 326, 40, 320, 47, 319, 57, 321, 57, 295, 52, 279, 41, 260, 37, 248, 39, 239, 45, 232,
		54, 228, 73, 232, 91, 231, 107, 226, 121, 223, 134, 225, 146, 230, 154, 238, 161, 251,
		172, 247, 182, 245, 194, 248, 202, 253, 209, 263, 226, 259, 248, 260, 264, 264, 274, 263,
		289, 272, 294, 255, 302, 239, 316, 227, 336, 223, 361, 231, 375, 232, 392, 228, 402, 230,
		410, 236, 414, 245, 410, 257, 399, 277, 394, 296, 392, 320, 401, 319, 410, 322, 417, 330,
		418, 340, 413, 350, 402, 360, 391, 366, 378, 369, 366, 367, 354, 363, 340, 363, 323, 362, 311, 357,
		298, 357, 151, 357, 135, 363, 103, 363, 87, 368, 75, 370, 60, 367, 47, 361, 36, 351, 31, 339, 31, 332]
	var shape = []
	var uv = []
	for i in range(0, edges.size(), 2):
		var point = Vector2(edges[i], edges[i + 1])
		shape.append(Vector2((point.x - 225) * 1.255, 224.0 - (point.y - 222) * 1.255))
		uv.append(point / Vector2(450, 769))
	var trim = []
	for a in shape: trim.append((a - Vector2(0, 126)) * Vector2(1.013, 1.031) + Vector2(0, 126))
	body.surround(trim, 127, 49, "621341", 0.78)
	body.flat(trim, 127, "f5af96", 0.87)
	body.surround(shape, 134, 7, "af1f69", 0.75)
	var front = Parts.new()
	front.flat(shape, 135, "ffffff", 0.6, 0.0, uv)
	front.done(cabinet, signboard, "BB Slots")
	for side in [-1, 1]:
		for j in 6:
			var angle = -1.4 + j * 0.47
			body.ball(side * (159.0 + 53.0 * cos(angle)), 131.0 + 76.0 * sin(angle), 73.0, 6.0, LIGHT, 0.72, 8.0 + j)

func create_lever(body):
	body.box(218, -40, 48, 53, 84, 93, 16, 7, BRASS, 0.81)
	body.box(221, -40, 55, 52, 75, 106, 12, 6, INK, 0.71)
	body.box(249, -40, 25, 36, 58, 62, 13, 7, BRASS, 0.88)
	body.ball(259, -40, 14, 26, INK, 0.68, 0, 20)
	lever.position = Vector3(258, -40, 0)
	cabinet.add_child(lever)
	var arm = Parts.new()
	arm.box(0, 54, 7, 12, 115, 14, 6, 5, BRASS, 1.0)
	arm.box(-2, 57, 8, 3, 106, 9, 1.3, 0.8, "ffdab6", 0.95)
	arm.box(0, 25, 10, 18, 35, 22, 8, 4, EDGE, 0.8)
	arm.box(0, 105, 11, 22, 17, 23, 6, 4, BRASS, 1.0)
	arm.ball(0, 137, 0, 33, "200a24", 0.87, 0, 28)
	for side in [-1, 1]:
		arm.ball(side * 11, 140, 30, 6.8, "ff3d92", 0.66, 3.0, 12)
		arm.ball(side * 11, 140, 33, 4.7, "250520", 0.22, 0, 12)
	for j in 13:
		var offset = PI * j / 12
		arm.ball(9 * cos(offset), 130.0 - 5 * sin(offset), 31, 1.4, "ff42b0", 0.37, 5.0, 6)
	arm.done(lever, metal, "Pull")

func drum(index):
	var mesh = Parts.new()
	var radius = 108.0
	var segments = 144
	for j in segments:
		var t0 = float(j) / segments
		var t1 = float(j + 1) / segments
		var a = (t0 - 0.5 / Specs.SYMBOLS) * TAU
		var b = (t1 - 0.5 / Specs.SYMBOLS) * TAU
		var v0 = Vector3(0, - sin(a), cos(a))
		var v1 = Vector3(0, - sin(b), cos(b))
		var p = Vector3(56.5, 0, 0)
		mesh.v(v0 * radius - p, v0, Vector2(0, t0))
		mesh.v(v0 * radius + p, v0, Vector2(1, t0))
		mesh.v(v1 * radius + p, v1, Vector2(1, t1))
		mesh.v(v0 * radius - p, v0, Vector2(0, t0))
		mesh.v(v1 * radius + p, v1, Vector2(1, t1))
		mesh.v(v1 * radius - p, v1, Vector2(0, t1))
	var paper = ShaderMaterial.new()
	paper.shader = PAPER
	paper.set_shader_parameter("strip", STRIP)
	paper.set_shader_parameter("crystal", CRYSTAL)
	var unit = mesh.done(cabinet, paper, "Reel" + str(index))
	unit.position = Vector3(120 * (index - 1), -33, 11)
	return unit

func pose(roll, clock):
	if not built: setup()
	var t = clock
	var hit = smoothstep(Specs.STOPS[2], Specs.STOPS[2] + 0.1, t)
	var bright = hit if roll.tier == 3 else 0.0
	var turn = 1.0 - smoothstep(0.14, 1.7, t)
	var pull = smoothstep(0.02, 0.25, t) * (1.0 - smoothstep(0.27, 0.69, t))
	lever.rotation.z = - 0.176
	lever.rotation.x = 0.116 + 1.76 * pull
	cabinet.rotation.y = - 0.047 - 0.31 * turn + 0.014 * sin(t * 1.3)
	cabinet.rotation.x = - 0.048 - 0.13 * turn - 0.027 * pull
	var thump = 0.0
	var lamps = Vector3.ZERO
	for i in 3:
		var symbol = roll.faces[i]
		var dt = t - Specs.STOPS[i]
		var settled = smoothstep(- 0.025, 0.034, dt)
		var symbol_won = roll.only_qp and symbol == Specs.CRYSTAL or not roll.only_qp and Specs.matches(roll.faces, i)
		if settled:
			thump += sin(maxf(0.0, dt) * 30.0) * exp(- maxf(dt, 0.0) * 14.0)
			lamps[i] = 0.22 + (0.78 if hit and symbol_won else 0.4)
		var obj = drums[i]
		var angle = Specs.angle(i, symbol, t)
		obj.rotation.x = angle
		var mat = obj.material_override
		mat.set_shader_parameter("qp_mode", roll.only_qp)
		mat.set_shader_parameter("blur", clampf(absf(angle - Specs.angle(i, symbol, t - 0.016)) * 2.0, 0.0, 1.0))
		mat.set_shader_parameter("shine", settled * (1.0 - smoothstep(0.0, 0.19, dt)))
		mat.set_shader_parameter("line_up", hit if symbol_won else 0.0)
		mat.set_shader_parameter("prize", hit if roll.tier > 1 or roll.only_qp else 0.0)
	cabinet.position.y = -3.0 - 6.0 * pull - 4.0 * thump
	cabinet.position.z = -42.0 * turn + 17.0 * bright * sin(t * 7.0) * exp(- maxf(0.0, t - 2.15) * 2.0)
	metal.set_shader_parameter("phase", t)
	metal.set_shader_parameter("lamps", lamps)
	metal.set_shader_parameter("win", bright)
	signboard.set_shader_parameter("phase", t)
	signboard.set_shader_parameter("win", bright)
	render_target_update_mode = SubViewport.UPDATE_ONCE
