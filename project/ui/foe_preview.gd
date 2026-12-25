extends "res://ui/front.gd"

var compact_foe = false

func _draw():
	if not compact_foe or not app or app.page != "bestiary" or not app.entries: return
	var entry = Lib.archive[app.enemy]
	var frame = Rect2(479, 168, 608, 238)
	if entry.get("pillar", false): unit_sprite({"pillar": true, "walk": now}, frame.get_center())
	elif entry.boss >= 0: boss_preview(int(entry.boss), frame)
	else: mob_preview(entry, int(entry.roles[app.role]), frame)

func mob_preview(entry, k, r):
	var id = int(entry.get("id", 0))
	var art = Lib.enemies[id]
	var dt = now - app.pose_at
	var e = {"id": id, "art": art, "k": k, "boss": false, "feet": 0, "face": 1, "walking": app.motion == 1,
		"walk": dt * (art.fps if art else 23), "scale": 1.0}
	var pos = r.get_center()
	if art:
		e.scale = minf(1.76, 191 / maxf(10, art.get("sole", 110) - art.top))
		pos.y += 93
	else: e.scale = 2.91
	ellipse(Vector2(pos.x, r.end.y - 23), 57, 8, Color("13081a98"))
	unit_sprite(e, pos)

func boss_preview(i, r):
	var art = Lib.bosses[i].art
	var dt = now - app.pose_at
	var e = {"id": 0, "art": art, "k": 5, "boss": true, "index": i, "scale": 1, "feet": art.feet, "face": 1,
		"walking": app.motion == 1, "walk": dt * (art.fps if art.air else 16)}
	if app.skill < 0:
		var n = Boss.pose(e, {})
		var cell = art.cells[n]
		var k = minf(1.9, minf(210 / cell[3], 564 / cell[2]))
		ellipse(r.get_center() + Vector2(0, 100), 71, 9, Color("16061689"))
		boss_card(i, n, r.get_center() + Vector2(0, 101), cell[2] * k, cell[3] * k)
		return
	var action = app.preview
	if not action: return
	var span = action.length + 0.94
	action.age = fposmod(dt, span)
	var q = action.age
	var pos = r.get_center() + Vector2(-59, 1)
	var scale = 0.298 if i in [4, 7, 8] else 0.455
	if not action.skill.get("dash", false):
		for z in action.zones: warning_zone(z, q, pos, scale, Color(Lib.bosses[i].hue[app.skill]), true)
	var point = pos
	if action.skill.get("dash", false): point.x += scale * action.zones[0].length * clampf((q - action.skill.windup) / 0.23, 0, 1)
	var frame = Boss.pose(e, {"index": i, "spell": action})
	var cell = art.cells[frame]
	var k = minf(0.78, minf(159 / cell[3], 350 / cell[2]))
	unit_sprite(e, point, {}, frame, Color.WHITE, k)
	if action.skill.get("dash", false) and q <= action.skill.windup + 0.23:
		var top = point.y - minf(72.0, (cell[5] - art.feet) * k)
		warning_mark(Vector2(point.x, maxf(top, 219.0)), q, action.skill.windup, false)
	var target = pos + Vector2(minf(action.skill.reach, 276) * scale, 0)
	ring(target, 10, GOLD, 1.8)
	star(target, 7, CREAM)
