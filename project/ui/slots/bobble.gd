extends RefCounted

const Hair = preload("res://ui/slots/bb_hair.svg.png")
const Bow = preload("res://ui/slots/bb_ribbon.svg.png")
const Face = preload("res://ui/slots/bb_head.svg.png")
const Body = preload("res://ui/slots/bb_body.svg.png")
const Fingers = preload("res://ui/slots/bb_hand.svg.png")
const Reels = preload("res://battle/reels.gd")
const FEET = Vector2(117.0, 253.0)
const NECK = Vector2(110.0, 139.0)
const CLIP = Vector2(158.0, 56.0)
const ELBOW = Vector2(78.0, 186.0)
const CHEEK = Vector2(80.0, 118.0)
const SIZE = Vector2(240.0, 268.0)

static func kick(dt: float, w = 15.0, damp = 3.7):
	return 0.0 if dt < 0.0 else exp(- damp * dt) * sin(dt * w)

static func shake(t: float, amount):
	var angle = 0.108 * sin(5.35 * t - 0.5) + 0.108 * kick(t, 14.0, 2.6) + 0.35 * kick(t - 0.18)
	for i in 3:
		angle += [- 0.22, 0.24, - 0.32][i] * kick(t - Reels.STOPS[i], 15.0, 3.1)
	angle += amount * kick(t - Reels.REVEAL, 15.0, 3.5)
	return angle

static func layer(ui, texture, anchor, pivot, k, angle):
	ui.draw_set_transform(anchor, angle, Vector2.ONE * k)
	ui.draw_texture_rect(texture, Rect2(- pivot, SIZE), false)

static func draw(ui, base: Vector2, k: float, t: float, tier: int):
	var prize = maxf(0.0, t - Reels.REVEAL)
	var kickback = [0.0, 0.19, 0.32, 0.44][tier]
	var swing = shake(t, kickback)
	var body = - 0.043 + 0.034 * sin(5.35 * t - 0.3) + 0.048 * kick(t - 0.15, 15.0) - 0.08 * kick(prize, 16.0)
	var head = body - 0.163 + swing
	var hair = body - 0.102 + shake(t - 0.07, kickback) * 0.69
	var ribbon = head + 0.55 * (shake(t - 0.105, kickback) - swing) + 0.052 * sin(7.0 * t)
	var hop = 0.0
	if tier > 1 and prize > 0.0 and prize < 0.84:
		hop = (11.0 if tier == 2 else 22.0) * absf(sin(PI * prize / 0.42)) * exp(- prize * 2.8)
	var anchor = base + Vector2(0.0, k * (- hop + 0.9 * sin(5.35 * t) - 3.5 * kick(t - 0.16, 12.0)))
	var neck = anchor + (NECK - FEET).rotated(body) * k
	var bow = neck + (CLIP - NECK).rotated(head) * k
	var palm = anchor + (ELBOW - FEET).rotated(body) * k
	var cheek = neck + (CHEEK - NECK).rotated(head) * k
	var reach = cheek - palm
	var hand_angle = reach.angle() - (CHEEK - ELBOW).angle()
	var hand_scale = clampf(reach.length() / CHEEK.distance_to(ELBOW), 0.83 * k, 1.16 * k)
	layer(ui, Hair, neck, NECK, k, hair)
	layer(ui, Bow, bow, CLIP, k, ribbon)
	layer(ui, Body, anchor, FEET, k, body)
	layer(ui, Face, neck, NECK, k, head)
	layer(ui, Fingers, palm, ELBOW, hand_scale, hand_angle)
	ui.home_transform()
