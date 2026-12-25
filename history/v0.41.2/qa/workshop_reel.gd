extends "res://qa/workshop.gd"

class QAArrow extends Node2D:
	var flash = 0.0
	const POINTER = [Vector2.ZERO, Vector2(1, 18), Vector2(5, 14), Vector2(9, 21), Vector2(12, 19.5), Vector2(8, 12), Vector2(14, 12), Vector2.ZERO]
	func _draw():
		if flash > 0: draw_arc(Vector2.ZERO, 15 - 10 * flash, 0, TAU, 36, Color(1, 0.9, 0.66, 0.9 * flash), 2.0, true)
		var arrow = PackedVector2Array(POINTER)
		draw_polyline(arrow, Color("211727"), 2.8, true)
		arrow.resize(arrow.size() - 1)
		draw_colored_polygon(arrow, Color("fff6e3"))

const FPS = 30
const LENGTH = 20
const COURSE = [
	[0.0, 81, 228], [1.0, 81, 228], [2.45, 628, 379], [3.08, 628, 379],
	[4.09, 760, 126], [4.95, 760, 126], [5.74, 90, 352], [5.93, 90, 352],
	[6.64, 1014, 405], [8.48, 1014, 405], [8.84, 1011, 292], [9.85, 1011, 292],
	[10.38, 940, 181], [11.38, 940, 181], [12.21, 80, 43], [12.53, 80, 43],
	[13.21, 402, 237], [13.65, 402, 237], [14.24, 389, 342], [14.53, 389, 342],
	[15.41, 48, 275], [16.08, 48, 275], [16.98, 731, 129], [17.26, 731, 129],
	[18.12, 649, 456], [18.86, 649, 456], [19.53, 393, 234], [20.0, 393, 234]
]

func cursor_at(sec):
	for j in range(1, COURSE.size()):
		var a = COURSE[j - 1]
		var b = COURSE[j]
		if sec <= b[0]:
			var t = smoothstep(a[0], b[0], sec)
			return Vector2(a[1], a[2]).lerp(Vector2(b[1], b[2]), t)
	return Vector2.ZERO

func record(root):
	app = root
	var folder = OS.get_environment("CHALDEA_REEL")
	if not Profile.no_save or not folder or not DirAccess.dir_exists_absolute(folder) or DirAccess.get_files_at(folder).size():
		app.exit_game(2)
		return
	Profile.account = Profile.blank()
	Profile.account.parts = 3
	Profile.account.qp = 3800
	Profile.account.cups = 4
	Profile.account.owned = [0, 1, 2, 3]
	Profile.account.stones = [0, 2]
	await frame("", 0)
	await open_workshop()
	var arrow = QAArrow.new()
	app.add_child(arrow)
	var original = actor
	var xmin = 1152.0
	var xmax = 0.0
	var ymin = 648.0
	for i in FPS * LENGTH:
		var time = i / float(FPS)
		var position = cursor_at(time)
		if i in [291, 321, 373, 403, 433]:
			click(position)
			arrow.flash = 1.0
		else: mouse(position)
		if i == 291: verify(app.page == "vinci" and actor == original and actor.phase == &"responding", "continuous shop response")
		if i == 321: verify(app.menu.stone_id == 1, "choose stone")
		if i == 373: verify(app.page == "bench" and actor == original, "continuous return")
		if i == 403: verify(actor.phase == &"responding" and starts == 2, "click actor")
		if i == 433: verify(starts == 2 and actor.response_time > 0.95, "second click ignored")
		if not app.workshop.visible:
			push_error("Unexpected destination " + app.page)
			app.exit_game(3)
			return
		if i: advance(1.0 / FPS)
		arrow.position = app.ui.cursor
		arrow.flash = maxf(0, arrow.flash - 0.13)
		arrow.queue_redraw()
		await RenderingServer.frame_post_draw
		var shot = get_viewport().get_texture().get_image()
		verify(shot.save_jpg(folder.path_join("%04d.jpg" % i), 0.979) == OK, "frame " + str(i))
		if i % 2 == 0:
			var pixels = actor._buffer.get_texture().get_image()
			var used = pixels.get_used_rect()
			var first = actor_point(Vector2(used.position) / Vector2(pixels.get_size()))
			var last = actor_point(Vector2(used.end) / Vector2(pixels.get_size()))
			xmin = minf(xmin, first.x)
			xmax = maxf(xmax, last.x)
			ymin = minf(ymin, first.y)
		if i % 60 == 0: print("frame ", i, " ", app.page, " ", actor.phase, " ", app.workshop.hint, " extents ", Vector3(xmin, xmax, ymin))
	verify(openings == 1 and starts == 2 and replies == 2 and actor.phase == &"idle", "complete reel transitions")
	verify(xmin > 0 and xmax <= app.workshop.PANEL.position.x and ymin > 64, "hand, staff and hair in frame")
	print("WORKSHOP REEL ", FPS * LENGTH, " frames at ", FPS, " fps. Left/right/top ", Vector3(xmin, xmax, ymin), " issues=", fails)
	app.exit_game(1 if fails else 0)
