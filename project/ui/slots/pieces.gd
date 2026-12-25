extends RefCounted

var surface = SurfaceTool.new()
var paint = Color.WHITE
var settings = Vector2.ONE
const FRONT = Vector3(0, 0, 1)

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func done(parent, mat, label):
	var inst = MeshInstance3D.new()
	inst.name = label
	inst.mesh = surface.commit()
	inst.material_override = mat
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(inst)
	return inst

func v(p, n, uv = null):
	surface.set_normal(n)
	surface.set_color(paint)
	surface.set_uv(settings if uv == null else uv)
	surface.add_vertex(p)

func wall(a, b, c, d, na, nb, nc, nd):
	v(a, na)
	v(b, nb)
	v(c, nc)
	v(a, na)
	v(c, nc)
	v(d, nd)

func xyz(p, z):
	return Vector3(p.x, p.y, z)

func flat(coords, z, color, gloss = 0.52, lamp = 0.0, uvs = null):
	var shape = PackedVector2Array(coords)
	var indices = Geometry2D.triangulate_polygon(shape)
	paint = Color(color)
	settings = Vector2(gloss, lamp)
	for idx in indices:
		v(xyz(shape[idx], z), FRONT, null if uvs == null else uvs[idx])

func surround(coords, z, deep, col, gloss = 0.8):
	paint = Color(col)
	settings = Vector2(gloss, 0.0)
	for i in coords.size():
		var a = coords[i]
		var b = coords[(i + 1) % coords.size()]
		var n = xyz((b - a).orthogonal().normalized(), 0.0)
		wall(xyz(a, z), xyz(b, z), xyz(b, z - deep), xyz(a, z - deep), n, n, n, n)

func box(x, y, front, w, h, deep, rad, edge, color, gloss = 0.5, lamp = 0.0):
	var r = minf(minf(w, h) * 0.49, rad)
	var bevel = minf(edge, r * 0.96)
	var outline = []
	var dirs = []
	var center = Vector2(x, y)
	var extent = 0.5 * Vector2(w, h) - Vector2.ONE * r
	var pieces = 6 if r > 5 else 3
	for j in 4:
		var pt = center + extent * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][j]
		for i in pieces + 1:
			var normal = Vector2.from_angle(PI * 0.5 * (j + float(i) / pieces))
			outline.append(pt + normal * r)
			dirs.append(normal)
	paint = Color(color)
	settings = Vector2(gloss, lamp)
	for i in outline.size():
		var j = (i + 1) % outline.size()
		var a = outline[i]
		var b = outline[j]
		var na = xyz(dirs[i], 0.0)
		var nb = xyz(dirs[j], 0.0)
		var u = xyz(a - dirs[i] * bevel, front)
		var wv = xyz(b - dirs[j] * bevel, front)
		v(Vector3(x, y, front), FRONT)
		v(wv, FRONT)
		v(u, FRONT)
		for step in 3:
			var t = step * PI / 6.0
			var end = (step + 1) * PI / 6.0
			var dz = front - bevel
			var k = xyz(a, dz) - na * bevel
			var l = xyz(b, dz) - nb * bevel
			var m1 = FRONT * cos(t) + na * sin(t)
			var m2 = FRONT * cos(t) + nb * sin(t)
			var m3 = FRONT * cos(end) + nb * sin(end)
			var m4 = FRONT * cos(end) + na * sin(end)
			wall(k + m1 * bevel, l + m2 * bevel, l + m3 * bevel, k + m4 * bevel, m1, m2, m3, m4)
		wall(xyz(a, front - bevel), xyz(b, front - bevel), xyz(b, front - deep), xyz(a, front - deep), na, nb, nb, na)

func arc(a, b):
	return Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))

func ball(x, y, z, r, color, gloss = 1.0, lamp = 0.0, segments = 9):
	paint = Color(color)
	settings = Vector2(gloss, lamp)
	var p = Vector3(x, y, z)
	var sides = segments / 2 + 1
	for i in segments:
		var u = TAU * i / segments
		var v_end = TAU * (i + 1) / segments
		for j in sides:
			var start = PI * (float(j) / sides - 0.5)
			var end = PI * (float(j + 1) / sides - 0.5)
			var a = arc(u, start)
			var b = arc(v_end, start)
			var c = arc(v_end, end)
			var d = arc(u, end)
			wall(p + a * r, p + b * r, p + c * r, p + d * r, a, b, c, d)

func gem(x, y, z, r, col, code = 0.0):
	var rim = [Vector2(x, y + r), Vector2(x + r * 0.8, y), Vector2(x, y - r), Vector2(x - r * 0.8, y)]
	flat(rim, z, "ffd481", 0.8)
	for j in 4: rim[j] = Vector2(x, y).lerp(rim[j], 0.73)
	flat(rim, z + 0.4, col, 0.5, code)

func heart(x, y, z, r, col, code):
	var points = []
	for i in 48:
		var a = i * TAU / 48.0
		points.append(Vector2(x, y) + Vector2(16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)) * r / 16.0)
	flat(points, z, col, 0.5, code)
