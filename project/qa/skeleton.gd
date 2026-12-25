extends SceneTree
const Rig = preload("res://rig/humanoid.gd")
var failed = {}
var total = 0
var samples = 0
var grip_error = 0.0
var bind_error = 0.0
var sole_error = 0.0
var stretch_error = 0.0
var largest_adjustment = 0.0
var key = ""

func _initialize(): call_deferred("audit")

func check(ok, msg):
	total += 1
	if not ok and not failed.has(msg): failed[msg] = key

func audit():
	var rig = Rig.new()
	root.add_child(rig)
	check(rig.bones.size() == 24 and rig.mounts.size() == 9, "bone and socket count")
	for body in [0, 1]:
		if body:
			rig.profile.body_height = 113.0
			rig.profile.heads = 5.25
			rig.profile.shoulder_span = 14.0
			rig.profile.hand_gap = 8.1
			rig.profile.upper_arm = 19.4
			rig.profile.thigh = 25.0
		check(rig.profile.valid(), "body dimensions")
		for style in 4:
			var correction = 0.0
			var peak = ""
			for clip in ["idle", "walk", "strike", "np"]:
				var first = {}
				var last = {}
				var angles = {}
				var n = 84 if clip in ["strike", "np"] else 48
				for j in n + 1:
					var t = float(j) / n
					var prev = null
					for side in [-1, 1]:
						samples += 1
						key = "%s %d %s %.3f %d" % [style, body, clip, t, side]
						rig.pose(style, clip, t, side)
						for id in ["UpperR", "LowerR", "UpperL", "LowerL", "ThighL", "ThighR", "ShinL", "ShinR", "Weapon", "Head"]:
							var node = rig.bones[id]
							var at = rig.to_local(node.global_position)
							var drift = rig.point(id).distance_to(at)
							bind_error = maxf(bind_error, drift)
							check(at.is_finite() and drift < 0.001, "local parent transform")
							var l = rig.lengths[id]
							if id.begins_with("Upper"): l = rig.profile.upper_arm
							if id.begins_with("Lower"): l = rig.profile.forearm
							if id.begins_with("Thigh"): l = rig.profile.thigh
							if id.begins_with("Shin"): l = rig.profile.shin
							if id == "Weapon": l = rig.Motion.TIP[style]
							if id == "Head": l = 100.0 / rig.profile.heads
							var tip = rig.to_local(node.to_global(Vector2(l, 0.0)))
							var gap = tip.distance_to(rig.ends[id])
							stretch_error = maxf(stretch_error, gap)
							check(gap < 0.001, "rigid length")
						if side == -1:
							for id in ["UpperL", "UpperR", "LowerL", "LowerR"]:
								var angle = rig.model[id].get_rotation()
								check(absf(wrapf(angle - angles.get(id, angle), - PI, PI)) < deg_to_rad(50.0), "joint reversal " + id)
								angles[id] = angle
						check(rig.ends.Weapon.y < 0.0, "weapon clipped through floor")
						if style == 1:
							var pointing_left = rig.ends.Weapon.x < rig.point("Weapon").x
							check(pointing_left == rig.target.grip_change, "regrip direction")
						var marker = rig.to_local(rig.mounts.edge.global_position)
						check(marker.distance_to(rig.ends.Weapon) < 0.001, "weapon tip")
						check(rig.point("Weapon").distance_to(rig.point("main_grip")) < 0.001, "main grip")
						if rig.target.both:
							var slip = rig.point("off_grip").distance_to(rig.point("support"))
							grip_error = maxf(grip_error, slip)
							check(slip < 0.001, "off-hand slip")
						var hovering = absf(maxf(rig.point("FootL").y, rig.point("FootR").y) + 4)
						sole_error = maxf(sole_error, hovering)
						check(hovering < 0.01, "stance needs one planted foot")
						var point = rig.mounts.edge.global_position
						if side == 1: check(point.distance_to(Vector2(- prev.x, prev.y)) < 0.001, "reflected edge")
						prev = point
						if side == -1:
							if j == 0: first = rig.ends.duplicate()
							if j == n: last = rig.ends.duplicate()
						if correction < rig.max_correction:
							correction = rig.max_correction
							peak = key
						if style == 3 and clip == "strike" and j == n / 2: check(rig.target.roll, "flag wrap")
						if style == 1 and clip == "strike" and j == n / 2: check(rig.target.grip_change, "katana regrip")
				for id in first: check(first[id].distance_to(last[id]) < 0.001, "repeatable " + id)
			print("body=", body, " style=", style, " max hand adjustment=", correction, " at ", peak)
			largest_adjustment = maxf(largest_adjustment, correction)
	play_test()
	print("SKELETON poses=", samples, " checks=", total, " grip=", grip_error, " parent=", bind_error, " sole=", sole_error, " lengths=", stretch_error, " failures=", failed)
	rig.free()
	quit(0 if not failed else 1)

var hits = []
var recovered = 0

func play_test():
	var unit = preload("res://rig/performer.gd").new()
	var art = preload("res://rig/outfit.gd").new()
	root.add_child(unit)
	unit.position = Vector2(144, 509)
	unit.rotation = 0.134
	check(art.load_atlas(art.TRAINING), "texture atlas")
	check(art.dress(unit, art.SUIT), "training skin")
	unit.contact.connect(func(clip, main, off): hits.append([clip, main, off, unit.phase]))
	unit.recovered.connect(func(_clip): recovered += 1)
	for style in 4:
		art.equip(unit, style)
		for speed in [1.0 / 60.0, 0.131, 1.98]:
			for side in [-1, 1]:
				key = "weapon %d dt %.3f side %d" % [style, speed, side]
				hits.clear()
				recovered = 0
				unit.pose(style, "idle", 0.0, side)
				unit.advance(0.3, true, side)
				check(unit.mode == "walk", "walk loop")
				check(unit.strike(style == 3), "play action")
				check(not unit.strike(), "reentrant attack")
				for frame in 150:
					unit.advance(speed, true, - side)
					if unit.mode == "walk": break
				check(unit.mode == "walk" and unit.face == - side, "resume walk")
				check(hits.size() == 1 and recovered == 1, "one shot")
				if hits.size() == 1:
					unit.pose(style, "strike", unit.Motion.CONTACT[style], side)
					check(hits[0][3] == unit.phase, "contact time")
					check(hits[0][1].origin.distance_to(unit.mounts.edge.global_position) < 0.001, "world attachment")
					check(unit.skins.Weapon.to_global(Vector2(unit.Motion.TIP[style] * 2.0, 0.0)).distance_to(hits[0][1].origin) < 0.002, "skin matches blade")
					check(unit.skins.banner.visible == (style == 3) and not unit.skins.FlagEnd.visible, "wrapped flag")
					check(unit.skins.Secondary.visible == (style == 2), "twin visibility")
				unit.stop()
				check(unit.skins.FlagEnd.visible == (style == 3), "banner rest")
	unit.free()
