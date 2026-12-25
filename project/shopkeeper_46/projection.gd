extends Node2D

const INK:= Color("352446")
const BRASS:= Color("aa5524")
const GOLD:= Color("ffbd46")
const CREAM:= Color("fff2b8")
const ICE:= Color("95fcff")
const BLUE:= Color("4f7ae2")
const RED:= Color("b63b4e")
const LIME:= Color("9dffcb")
const O:= Vector2.ZERO
var _glow:= GradientTexture2D.new()
var _cue:= ""
var _phase:= 0.0
var _time:= 0.0
var _at:= O
var _weight:= 0.0

func _ready():
	name = "WorkshopProjections"
	var ramp:= Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.22, 0.56, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.62), Color(1, 1, 1, 0.15), Color(1, 1, 1, 0)])
	_glow.gradient = ramp
	_glow.width = 128
	_glow.height = 128
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(1.0, 0.5)
	hide()

func follow(action, handle: Vector4):
	_weight = action.opacity
	if _weight < 0.004 or not action.ornament:
		hide()
		return
	_cue = action.ornament
	_phase = action.u
	_time = action.seconds
	_at = action.anchor
	if _cue in ["heal", "burst", "salute"]:
		_at = Vector2(handle.x, handle.y - 474.336)
	modulate.a = _weight
	show()
	queue_redraw()

func _light(p: Vector2, r: float, c: Color):
	draw_texture_rect(_glow, Rect2(p - Vector2.ONE * r, Vector2.ONE * 2.0 * r), false, c)

func _ellipse(p: Vector2, rx: float, ry: float, c: Color):
	var pts:= PackedVector2Array()
	for i in 32: pts.append(p + Vector2.from_angle(i * TAU / 32.0) * Vector2(rx, ry))
	draw_colored_polygon(pts, c)

func _spark(p: Vector2, r: float, c: Color, rotation_rad:= 0.0):
	var pts:= PackedVector2Array()
	for i in 8:
		var radius:= r * (0.2 if i % 2 else (1.0 if i % 4 else 0.68))
		pts.append(p + Vector2.from_angle(i * PI * 0.25 + rotation_rad) * radius)
	draw_colored_polygon(pts, c)

func _paint(points: Array, c: Color, border:= 0.0, edge:= INK):
	var pts:= PackedVector2Array(points)
	draw_colored_polygon(pts, c)
	if border > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, edge, border, true)

func _dial():
	_light(O, 166.0, Color(0.11, 0.06, 0.31, 0.88))
	_light(O, 126.0, Color(0.08, 0.5, 1.0, 0.72))
	draw_circle(O, 86.0, Color(0.07, 0.08, 0.22, 0.52), true, -1.0, true)
	draw_arc(O, 83.0, 0.0, TAU, 72, Color(ICE, 0.76), 2.0, true)
	for i in 4:
		var a:= i * PI * 0.5 + 0.52 * _time
		draw_arc(O, 91.0, a + 0.07, a + 1.4, 19, CREAM, 2.6, true)
		var p:= Vector2.from_angle(a) * 91.0
		_spark(p, 11.0, CREAM, a)
		_light(p, 24.0, Color(ICE, 0.61))

func _cup():
	for sign_x in [-1.0, 1.0]:
		var p:= Vector2(45.0 * sign_x, -16.0)
		draw_arc(p, 21.0, - 0.68 * PI, 1.32 * PI, 28, INK, 14.0, true)
		draw_arc(p, 21.0, - 0.68 * PI, 1.32 * PI, 28, GOLD, 8.0, true)
		draw_arc(p, 22.0, PI, 1.88 * PI, 19, CREAM, 3.0, true)
	_paint([Vector2(-9, 9), Vector2(9, 9), Vector2(8, 42), Vector2(32, 52),
		Vector2(32, 60), Vector2(-32, 60), Vector2(-32, 52), Vector2(-8, 42)], GOLD, 4.0)
	draw_line(Vector2(-4, 12), Vector2(-4, 42), CREAM, 4.0, true)
	_ellipse(Vector2(0, 52), 32, 6, CREAM)
	_ellipse(Vector2(0, 51), 20, 3, BRASS)
	_paint([Vector2(-49, -46), Vector2(49, -46), Vector2(38, -7), Vector2(26, 9),
		Vector2(0, 23), Vector2(-26, 9), Vector2(-38, -7)], GOLD, 4.0)
	_paint([Vector2(7, -43), Vector2(43, -43), Vector2(28, 0), Vector2(0, 19)], BRASS)
	_paint([Vector2(-37, -43), Vector2(-18, -43), Vector2(-12, 3), Vector2(-24, -5)], CREAM)
	_ellipse(Vector2(0, -46), 52, 12, CREAM)
	_ellipse(Vector2(0, -46), 43, 8, BRASS)
	_ellipse(Vector2(0, -43), 36, 5, ICE)
	_paint([Vector2(-13, -7), Vector2(0, -25), Vector2(13, -7), Vector2(0, 10)], BLUE, 4.0, CREAM)
	_spark(Vector2(0, -11), 9.0, Color.WHITE)
	_light(Vector2(0, -49), 65.0, Color(1.0, 0.96, 0.53, 0.54))
	_spark(Vector2(-41.0 + 75.0 * _phase, -51.0), 18.0, Color.WHITE)

func _medal():
	for s in [-1, 1]:
		_paint([Vector2(0, 11), Vector2(36 * s, 12), Vector2(50 * s, 70), Vector2(29 * s, 57),
			Vector2(14 * s, 72)], RED, 3.0, CREAM)
	var pts:= []
	for i in 32: pts.append(Vector2(0, -13) + Vector2.from_angle(TAU * i / 32.0) * (58.0 if i % 2 else 48.0))
	_paint(pts, GOLD, 3.0, CREAM)
	draw_circle(Vector2(0, -13), 40.0, BRASS, true, -1.0, true)
	draw_circle(Vector2(0, -13), 32.0, INK, true, -1.0, true)
	pts.clear()
	for i in 10: pts.append(Vector2(0, -13) + Vector2.from_angle(TAU * i / 10.0 - PI * 0.5) * (14.0 if i % 2 else 29.0))
	_paint(pts, CREAM, 3.0, GOLD)
	_spark(Vector2.from_angle(_time * 4.0) * 45.0 + Vector2(0, -13), 17.0, Color.WHITE)

func _cog(p: Vector2, r: float, num: int, c: Color, turn: float):
	for i in num:
		var v:= Vector2.from_angle(turn + i * TAU / num) * r
		draw_line(p + v * 0.8, p + v * 1.19, c, r * 0.3, true)
	draw_arc(p, r * 0.83, 0.0, TAU, 44, c, r * 0.37, true)
	draw_arc(p, r * 0.92, 0.0, TAU, 44, CREAM, 2.8, true)
	for i in 3:
		var v:= Vector2.from_angle(turn + i * PI / 3.0) * r * 0.72
		draw_line(p - v, p + v, c, 6.0, true)
	draw_circle(p, r * 0.29, c, true, -1.0, true)
	draw_circle(p, r * 0.14, INK, true, -1.0, true)

func _gem(p: Vector2, r: float, bright: Color, shade: Color):
	var a:= Vector2(r * 0.17 * sin(5.0 * _time), - r)
	var b:= Vector2(0.63 * r, 0.0)
	var mid:= p + Vector2(r * 0.32 * sin(_time * 4.0), - 0.1 * r)
	_paint([p - a, p + b, p + a, p - b], shade, 5.0, INK)
	_paint([p + a, p - b, mid], Color.WHITE)
	_paint([p + a, p + b, mid], bright)
	_paint([p - b, p - a, mid], bright.darkened(0.19))
	draw_polyline(PackedVector2Array([p - a, p + b, p + a, p - b, p - a]), bright, 3.0, true)
	_spark(p + a * 0.83 - b * 0.17, r * 0.35, Color.WHITE)

func _crystals():
	if _cue == "jewel":
		_gem(O, 66.0, ICE, Color("8154d9"))
		return
	var mix_in:= smoothstep(0.36, 0.625, _phase)
	var d:= Vector2.from_angle(- 0.5 + mix_in) * 43.0 * (1.0 - mix_in)
	if mix_in < 1.0:
		_gem(- d, 42.0, ICE, BLUE)
		_gem(d, 37.0, Color("ffb7e8"), Color("923cc9"))
	if mix_in > 0.84:
		var k:= smoothstep(0.84, 1.0, mix_in)
		_gem(O, 40.0 + 21.0 * k, CREAM, GOLD)
		var flare:= exp(- pow((_phase - 0.616) / 0.046, 2.0))
		_light(O, 167.0, Color(1.0, 0.83, 0.36, flare))
		_spark(O, 96.0 * flare + 0.25, Color(Color.WHITE, flare))

func _book():
	draw_set_transform(_at + Vector2(-45.0, -60.0), - 0.09 + 0.05 * sin(4.0 * _time), Vector2.ONE * (0.91 + 0.09 * _weight))
	_light(O, 185.0, Color(0.13, 0.055, 0.14, 0.68))
	for s in [-1.0, 1.0]:
		_paint([Vector2(-2 * s, -48), Vector2(119 * s, -74), Vector2(117 * s, 50), Vector2(0, 77)], Color("611f3e"), 7.0, INK)
		draw_line(Vector2(113 * s, 43), Vector2(0, 68), GOLD, 5.0, true)
		_paint([Vector2(0, -46), Vector2(49 * s, -63), Vector2(109 * s, -59),
			Vector2(106 * s, 35), Vector2(48 * s, 37), Vector2(0, 56)], CREAM, 3.0, BRASS)
		_paint([Vector2(0, -46), Vector2(15 * s, -51), Vector2(11 * s, 51), Vector2(0, 56)], Color("d4a664"))
		for i in 5:
			var y:= -28.0 + i * 13.0
			draw_line(Vector2(s * 21, y), Vector2(s * (86.0 - (i % 3) * 11.0), y - 10), Color("9d674d"), 3.0, true)
		draw_line(Vector2(102 * s, 32), Vector2(44 * s, 34), Color.WHITE, 3.0, true)
	_paint([Vector2(79, 32), Vector2(95, 31), Vector2(91, 78), Vector2(84, 68), Vector2(76, 79)], RED, 2.0, BRASS)
	var turn:= smoothstep(0.34, 0.71, _phase)
	if turn > 0.001 and turn < 0.999:
		var x:= cos(PI * turn) * 102.0
		var lift:= sin(PI * turn) * 41.0
		if absf(x) > 0.9:
			_paint([Vector2(0, -44), Vector2(x * 0.46, -62 - lift), Vector2(x, -60 - 0.79 * lift),
				Vector2(x, 32 - 0.98 * lift), Vector2(x * 0.52, 34 - lift), Vector2(0, 54)], Color("fff8e2"), 2.0, GOLD)
		draw_line(Vector2(0, -45), Vector2(x * 0.46, -62.0 - lift), Color.WHITE, 3.5, true)
	_spark(Vector2(-108.0, -51.0), 12.0, CREAM)

func _lens():
	draw_set_transform(_at, - 0.49 + 0.13 * sin(_time * 4.4))
	var c:= Vector2(0.0, -137.0)
	draw_line(Vector2(0.0, -8.0), Vector2(0.0, -91.0), INK, 23.0, true)
	draw_line(Vector2(0.0, -8.0), Vector2(0.0, -88.0), BRASS, 15.0, true)
	draw_line(Vector2(2.0, -9.0), Vector2(2.0, -88.0), GOLD, 5.0, true)
	draw_line(Vector2(-13.0, -56.0), Vector2(13.0, -56.0), CREAM, 8.0, true)
	_light(c, 115.0, Color(0.26, 0.74, 1.0, 0.5))
	draw_circle(c, 63.0, Color(0.07, 0.38, 0.82, 0.42), true, -1.0, true)
	draw_arc(c, 64.0, 0.0, TAU, 64, INK, 18.0, true)
	draw_arc(c, 64.0, 0.0, TAU, 64, GOLD, 12.0, true)
	draw_arc(c, 66.0, PI, 1.82 * PI, 28, CREAM, 5.0, true)
	draw_arc(c, 50.0, 3.56, 4.63, 15, Color(ICE, 0.88), 6.0, true)
	var p:= c + Vector2.from_angle(4.1 + 0.77 * sin(5.0 * _time)) * 62.0
	_spark(p, 20.0, Color.WHITE)

func _staff():
	draw_set_transform(_at)
	var heal:= _cue == "heal"
	var color:= LIME if heal else CREAM
	var pulse:= exp(- pow((_phase - 0.571) / 0.116, 2.0))
	_light(O, 239.0 + pulse * 72.0, Color(color, 0.24 + 0.39 * pulse))
	var r:= 128.0 + 68.0 * smoothstep(0.27, 0.86, _phase)
	for i in 3:
		var a:= TAU * i / 3.0 - _time * 1.75
		draw_arc(O, r, a, a + 1.54, 32, Color(color, 0.8), 3.0, true)
		_spark(Vector2.from_angle(a) * r, 19.0, color, a)
	for i in 8:
		var q:= fposmod(_time * 0.72 + i * 0.618, 1.0)
		var p:= Vector2.from_angle(i * 2.4 + 0.32 * _time) * (116.0 + 60.0 * q)
		var amp:= sin(q * PI)
		p.y -= 42.0 * q
		_light(p, 44.0, Color(color, 0.62 * amp))
		if heal and i % 2 == 0:
			draw_line(p - Vector2(12, 0), p + Vector2(12, 0), Color(color, amp), 7.0, true)
			draw_line(p - Vector2(0, 12), p + Vector2(0, 12), Color(color, amp), 7.0, true)
		elif amp > 0.01: _spark(p, 20.0 * amp, color)
	_spark(O, 22.0 + 72.0 * pulse, Color.WHITE, 0.12)

func _draw():
	match _cue:
		"read": _book()
		"inspect": _lens()
		"heal", "salute", "burst": _staff()
		"spark":
			draw_set_transform(_at + Vector2(0, -58.0))
			_light(O, 95.0, Color(1.0, 0.7, 0.15, 0.77))
			_spark(O, 49.0, GOLD, 0.34)
			_spark(O, 41.0, Color.WHITE, 0.34)
			for i in 3:
				var d:= Vector2.from_angle(- 0.78 - 0.82 * i)
				draw_line(d * 50.0, d * 72.0, CREAM, 6.0, true)
		_:
			var center:= _at + Vector2(0.0, -112.0 - 5.0 * sin(_time * 5.0))
			draw_set_transform(center, 0.0, Vector2.ONE * (0.7 + 0.3 * _weight))
			_dial()
			match _cue:
				"chalice": _cup()
				"medal": _medal()
				"gears":
					_cog(Vector2(-23.0, 13.0), 44.0, 12, GOLD, _time * 1.7)
					_cog(Vector2(39.0, -31.0), 28.0, 8, ICE, -2.55 * _time + 0.19)
				"fuse", "jewel": _crystals()
			_spark(Vector2(0.0, 108.0), 9.0, ICE)
