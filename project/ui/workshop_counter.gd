extends Control

const SILHOUETTE = [
	0, 566, 29, 569, 28, 578, 41, 581, 49, 591, 49, 595, 76, 598,
	82, 604, 71, 610, 72, 627, 94, 631, 95, 643, 85, 647,
	98, 660, 106, 673, 111, 687, 112, 703, 112, 742, 147, 742,
	181, 701, 182, 694, 186, 687, 192, 684, 201, 684, 212, 689,
	220, 698, 223, 706, 220, 715, 215, 721, 207, 723, 190, 744,
	204, 746, 211, 749, 212, 754, 209, 759, 202, 761, 200, 801,
	194, 813, 200, 809, 211, 804, 222, 800, 238, 798, 237, 793,
	234, 790, 235, 786, 243, 781, 251, 785, 253, 790, 248, 795,
	248, 799, 264, 799, 277, 804, 287, 810, 292, 816, 1672, 816,
	1672, 941, 0, 941
]
var image
var menu_rect
var edge = PackedVector2Array()
var uv = PackedVector2Array()

func install(texture, area, panel_rect):
	menu_rect = panel_rect
	image = texture
	size = area
	var dims = Vector2(texture.get_size())
	for i in range(0, SILHOUETTE.size(), 2):
		var p = Vector2(SILHOUETTE[i], SILHOUETTE[i + 1]) / dims
		uv.append(p)
		edge.append(p * area)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE

func _has_point(at):
	if menu_rect.has_point(at): return true
	return at.y >= edge[0].y and Geometry2D.is_point_in_polygon(at, edge)

func _draw():
	draw_polygon(edge, PackedColorArray([Color.WHITE]), uv, image)
