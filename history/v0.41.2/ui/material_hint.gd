extends "res://render/material_tokens.gd"

var item = {}
var box = Rect2()

func present(data):
	if item == data: return
	item = data
	visible = not item.is_empty()
	if visible: queue_redraw()

func _draw():
	if not item: return
	var info = Lib.mats.items[item.id]
	var grade = int(info.grade)
	var tone = METAL[grade]
	var mid = item.point
	var below = mid.y < 131.0
	var y = mid.y + 31.0 if below else mid.y - 111.0
	var x = clampf(mid.x - 146.0, 24.0, 836.0)
	box = Rect2(x, y, 292, 82)
	panel(box.grow(4), Color("0b0714a6"), CLEAR, 11)
	panel(box, Color("191525"), tone, 8, 2)
	var pt = Vector2(clampf(mid.x, x + 16.0, x + 276.0), y if below else y + 82.0)
	draw_colored_polygon(PackedVector2Array([pt + Vector2(-8, 0), pt + Vector2(8, 0), pt + Vector2(0, -8 if below else 8)]), tone)
	token(item.id, Vector2(x + 43, y + 41), 47, 1.4)
	txt(info.name, x + 84, y + 25, 18, CREAM, 0, SERIF, 132)
	txt(["铜素材", "银素材", "金素材"][grade], x + 276, y + 26, 14, tone, 2)
	rule(x + 84, y + 41, 191, fade(tone, 0.35))
	txt(item.caption, x + 84, y + 59, 14, PALE, 0, BODY, 192)
