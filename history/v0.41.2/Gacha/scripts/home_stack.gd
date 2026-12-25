extends Node2D

const Card = preload("res://Gacha/scenes/CardView.tscn")
const CENTER = Vector2(806.0, 285.0)
const W = 237.0
const TIME = 0.58
var service
var nodes = []
var switched = -100.0
var promoted = 0
var prior = -1.0
var targets = [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]

func _ready():
	hide()
	for j in 3:
		var card = Card.instantiate()
		nodes.append(card)
		add_child(card)

func locked(t): return promoted > 0 and t - switched < TIME

func change(slot, t):
	if locked(t) or not service.promote(slot): return false
	var old = nodes[0]
	nodes[0] = nodes[slot]
	nodes[slot] = old
	promoted = slot
	switched = t
	return true

func location(t, i, n):
	var side = 0.0 if i == 0 else (-1.0 if i == 1 else 1.0)
	var x = side * 133.0
	if n == 2: x = 48.0 if i == 0 else -84.0
	var q = t * 1.32 + i * 0.84
	return [CENTER + Vector2(x + 1.35 * sin(q * 0.77), 5.4 * sin(q) + 10.0 * absf(side)), side * 0.164, 405.0 * (1.0 - 0.076 * absf(side)) * (1.0 + 0.005 * cos(q))]

func present(ui):
	var rows = service.session_home
	var n = rows.size()
	var t = ui.now
	var swap = locked(t)
	var step = clampf(t - prior, 0.001, 0.08)
	var can_click = not swap
	prior = t
	for i in range(2, -1, -1):
		var card = nodes[i]
		if i >= n:
			if card.id: card.clear()
			continue
		var row = rows[i]
		card.bind(service.library, row.id, int(row.stage))
		var pos = location(t, i, n)
		var cmd = "spirit_view/" + str(i)
		var hot = can_click and (ui.hover == cmd or ui.focus == cmd)
		var z = 3 - i
		var drift = 0.0
		if swap and i in [0, promoted]:
			var from = location(t, promoted if i == 0 else 0, n)
			var f = clampf((t - switched) / TIME, 0.0, 1.0)
			var v = smoothstep(0.0, 1.0, f)
			var d = sin(PI * v)
			var sign_side = -1 if promoted == 1 else 1
			var dir = sign_side * (1 if i == 0 else -1)
			pos[0] = from[0].lerp(pos[0], v) + Vector2(dir * 116.0 * d, (-42.0 if i == 0 else 8.0) * d)
			pos[1] = lerpf(from[1], pos[1], v) + 0.09 * dir * d
			pos[2] = lerpf(from[2], pos[2], v) + (18.0 if i == 0 else -31.0) * d
			drift = dir * d * 0.24
			if v < 0.48: z = 3 - (promoted if i == 0 else 0)
		var target = Vector2.ZERO
		if hot: target = ((ui.cursor - pos[0]) / Vector2(W * 0.5, 190.0)).clamp(- Vector2.ONE, Vector2.ONE)
		targets[i] = targets[i].lerp(target, 1.0 - exp(- step * 13.0))
		card.z_index = z
		card.pose(pos[0], pos[2], drift + targets[i].x * 0.21, - targets[i].y * 0.145, pos[1], 1.0, fposmod(t * 0.32 + 0.33 * i, 3.2) - 0.55, 0.46)
		if can_click:
			var half = Vector2(W, pos[2]) * 0.5
			var points = PackedVector2Array()
			for dir in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: points.append(pos[0] + (dir * half).rotated(pos[1]))
			var pick = Rect2(pos[0] - half, half * 2.0)
			if i != 0:
				pick.size.x = 66
				pick.position.x = pos[0].x + (-96 if i == 1 else 30)
			ui.register(cmd, pick)
			if ui.labels.has(cmd): ui.buttons.back().polygon = points
	var title_slot = promoted if swap and t - switched < TIME * 0.45 else 0
	if title_slot >= n: title_slot = 0
	return service.library.cards[rows[title_slot].id].name_zh
