extends RefCounted

const CLASP = preload("res://ui/locks/clasp.svg.png")
const PLATE = preload("res://ui/locks/seal.svg.png")
const LINK = preload("res://ui/locks/link.svg.png")

static func square(canvas: CanvasItem, tex: Texture2D, at: Vector2, side: float, tint: Color):
	var size = Vector2.ONE * side
	canvas.draw_texture_rect(tex, Rect2(at - size * 0.5, size), false, tint)

static func end_pin(canvas: CanvasItem, pos: Vector2, r: float, tint: Color):
	var outer = PackedVector2Array([pos + Vector2.UP * r, pos + Vector2.RIGHT * r, pos + Vector2.DOWN * r, pos + Vector2.LEFT * r])
	canvas.draw_colored_polygon(outer, Color("170e21"))
	outer.append(outer[0])
	canvas.draw_polyline(outer, Color("f5cf83") * tint, maxf(1.0, r * 0.27), true)
	if r > 3.0: canvas.draw_circle(pos, r * 0.29, Color("ffefbf") * tint, true, -1.0, true)

static func strand(canvas: CanvasItem, center: Vector2, tip: Vector2, start: float, pitch: float, tint: Color):
	var delta = tip - center
	var distance = delta.length() - start
	if distance < 1.0: return
	var count = maxi(1, roundi(distance / pitch))
	var k = distance / (20.0 * count)
	canvas.draw_set_transform(center + delta.normalized() * start, delta.angle(), Vector2.ONE * k)
	for j in count:
		canvas.draw_texture_rect(LINK, Rect2(20.0 * j - 2.0, -6.0, 24.0, 12.0), false, tint)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	end_pin(canvas, tip, clampf(pitch * 0.26, 2.2, 6.0), tint)

static func draw_cross(canvas: CanvasItem, center: Vector2, span: Vector2, size: float, tint = Color.WHITE):
	var half_span = span * 0.5
	var pitch = clampf(size * 0.36, 9.0, 22.0)
	for diagonal in [1, -1]:
		var tone = tint if diagonal == -1 else tint * Color("e6d4be")
		for side in [-1, 1]:
			var tip = center + half_span * Vector2(side, side * diagonal)
			strand(canvas, center, tip, size * 0.28, pitch, tone)
	square(canvas, PLATE, center, size, tint)
	square(canvas, CLASP, center, roundf(size * 0.475), tint)
