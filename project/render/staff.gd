extends "res://render/material_tokens.gd"

const Staff = preload("res://battle/staff.gd")
const STAFF_ATLAS = "combat/lance_gear.png"

# The hero is already drawn in a mirrored local transform. Mapping a four
# vertex texture in that space keeps all the joints attached at every zoom.
func staff_piece(key, anchor, axis, k, tint):
	var a = Lib.staff.pieces[key]
	var tex = Lib.sheet(STAFF_ATLAS)
	var size = tex.get_size()
	var u = axis * (0.25 * k.x)
	var v = Vector2(-axis.y, axis.x) * (0.25 * k.y)
	var p = anchor * 0.5 - u * a[4] - v * a[5]
	var uv = Vector2(a[0], a[1]) / size
	var w = Vector2(a[2], 0) / size
	var h = Vector2(0, a[3]) / size
	u *= a[2]
	v *= a[3]
	draw_polygon(PackedVector2Array([p, p+u, p+u+v, p+v]), PackedColorArray([tint]),
		PackedVector2Array([uv, uv+w, uv+w+h, uv+h]), tex)

func staff_arm(a, b, fore, tint):
	var q = b - a
	var length = q.length()
	if length < 0.5: return
	staff_piece("fore" if fore else "upper", a, Vector2(q.y, -q.x) / length, Vector2(1.0, length / 34.0), tint)

func staff_triangle(a, b, c, color):
	if absf((b-a).cross(c-a)) > 0.0001:
		draw_colored_polygon(PackedVector2Array([a,b,c]), color)

func staff_wake(n, view, tint, boost):
	if n < Staff.FIRST or n >= 76: return
	var alpha = smoothstep(44.0, 51.0, float(n)) * (1.0 - smoothstep(60.0, 76.0, float(n)))
	var first = Staff.FIRST + floori(12.0 * smoothstep(56.0, 76.0, float(n)))
	var last = mini(n, Staff.LAST)
	if first >= last: return
	var pts = PackedVector2Array()
	for j in range(first, last + 1):
		pts.append(Staff.pose("strike", j, view).tip * 0.5)
	var head = pts[-1]
	var c = Color("f2245f") if not boost else Color("f88892")
	glow(head, 65, fade(c, 0.53 * alpha) * tint)
	# Use adjacent quads for the tapered edge. Their centreline is the actual
	# trace of the tip, including the sweep's foreshortening and reversal.
	for band in [[17.0, Color(c, 0.18)], [10.0, Color(c, 0.35)], [6.6, Color("1f0e29")], [4.0,c], [1.4,Color("ffc1a8")], [0.62,Color("fffddb")]]:
		var left = pts[0]
		var right = left
		for j in range(1, pts.size()):
			var u = float(j) / (pts.size() - 1)
			var tangent = (pts[mini(j+1, pts.size()-1)] - pts[j-1]).normalized()
			var span = Vector2(-tangent.y, tangent.x) * band[0] * (0.18 + sin(1.9 * u) * 0.82)
			var p = pts[j]
			var col = band[1] * tint * Color(1, 1, 1, alpha * minf(1.0, u * 3.5))
			if j == 1:
				staff_triangle(left, p+span, p-span, col)
			else:
				# The tapered edge can fold back near peak extension.
				staff_triangle(left, p+span, p-span, col)
				staff_triangle(left, p-span, right, col)
			left = p + span
			right = p - span
	for i in 17:
		var idx = 1 + (i * 3 + 1) % (pts.size() - 1)
		var axis = (pts[idx] - pts[idx-1]).normalized()
		var pt = pts[idx] + Vector2(-axis.y, axis.x) * sin(i * 1.4) * (7 + i * 0.5)
		line(pt - axis * (5 + 13 * absf(sin(i * 2.9))), pt, fade(c if i % 3 else CREAM, 0.78 * alpha) * tint, 0.85)
	if n >= 55:
		var age = n - 55.0
		for i in 13:
			var dir = Vector2.from_angle(i * 2.4)
			var pos = head + dir * (3.0 + age * (0.9 + (i % 5) * 0.54))
			line(pos, pos + dir * 4.0, fade(c if i % 2 else CREAM, alpha * 0.87) * tint, 0.96)
		star(head, 23.0 * alpha, tint * Color("ffeecc"))

func staff_actor(clip, motion, n, ctx, tint, draw_body):
	var ultimate = motion == "np"
	var frame = int(Lib.staff.np[n]) if ultimate else n
	var key = "strike" if ultimate else motion
	var view = ctx.get("staff_view", {})
	if ultimate and ctx.has("a"): view = Staff.aim(ctx.a, 248.0)
	var x = Staff.pose(key, frame, view)
	var a = x.art
	var rear = Staff.v(a.rear)
	var front = Staff.v(a.front)
	var hot = ctx.get("finisher", false) or ultimate
	var angle = (x.tip - x.tail).normalized()
	if key == "strike" and frame >= 25 and frame < 73:
		glow(x.tip * 0.5, 21 + 16 * a.energy, fade(Color("f12b53"), 0.65 * a.energy) * tint)
	if key == "strike" and frame >= 45 and frame < 57:
		for i in [2,1]:
			var trail = Staff.pose(key, frame - i, view)
			var offset = trail.tip - trail.tail
			staff_piece("flare", trail.tail, offset.normalized(), Vector2(offset.length()/397.0, 1.0), tint * Color(1,0.5,0.64,0.19/i))
	staff_arm(rear, x.far_elbow, false, tint)
	if not a.cross: staff_arm(x.far_elbow, x.lead, true, tint)
	draw_body.call(clip.actor, n, tint)
	if a.cross: staff_arm(x.far_elbow, x.lead, true, tint)
	staff_arm(front, x.near_elbow, false, tint)
	staff_piece("pauldron", front, Vector2.from_angle(a.pauldron), Vector2.ONE, tint)
	staff_arm(x.near_elbow, x.base, true, tint)
	var length = x.tip.distance_to(x.tail)
	var k = Vector2(length / 397.0, 1.0)
	staff_piece("staff", x.tail, angle, k, tint)
	if a.energy > 0.01: staff_piece("flare", x.tail, angle, k, tint * Color(1,1,1,a.energy))
	if angle.x < 0.0: angle = -angle
	staff_piece("lead", x.lead, angle, Vector2.ONE * a.lead[2], tint)
	staff_piece("base", x.base, angle, Vector2.ONE * a.base[2], tint)
	if key == "strike": staff_wake(frame, view, tint, hot)
