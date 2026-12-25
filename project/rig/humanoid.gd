extends Skeleton2D

const ProfileData = preload("res://rig/profile.gd")
const Motion = preload("res://rig/motion.gd")
const TREE = [
	["Hips", ""], ["Spine", "Hips"], ["Chest", "Spine"], ["Neck", "Chest"], ["Head", "Neck"],
	["UpperL", "Chest"], ["LowerL", "UpperL"], ["HandL", "LowerL"],
	["UpperR", "Chest"], ["LowerR", "UpperR"], ["HandR", "LowerR"],
	["ThighL", "Hips"], ["ShinL", "ThighL"], ["FootL", "ShinL"],
	["ThighR", "Hips"], ["ShinR", "ThighR"], ["FootR", "ShinR"],
	["Weapon", "HandR"], ["Secondary", "HandL"], ["Mantle", "Chest"], ["Hem", "Mantle"],
	["Belt", "Hips"], ["FlagRoot", "Weapon"], ["FlagEnd", "FlagRoot"]
]
const SOCKETS = {"main_grip": "HandR", "off_grip": "HandL", "edge": "Weapon", "off_edge": "Secondary",
	"support": "Weapon", "banner": "FlagRoot", "back": "Mantle", "eyes": "Head", "feet": "Hips"}
@export var profile: Resource = ProfileData.new()
var bones = {}
var mounts = {}
var lengths = {}
var model = {}
var ends = {}
var target = {}
var style = 0
var mode = "idle"
var phase = 0.0
var face = -1
var initialized = false
var skins = {}
var max_correction = 0.0

func _ready():
	if initialized: return
	for entry in TREE:
		var bone = Bone2D.new()
		bone.name = entry[0]
		bone.set_autocalculate_length_and_angle(false)
		bone.set_length(1.0)
		bone.set_bone_angle(0.0)
		bone.rest = Transform2D.IDENTITY
		var parent = self if entry[1] == "" else bones[entry[1]]
		parent.add_child(bone)
		bones[entry[0]] = bone
	for id in SOCKETS:
		var socket = Marker2D.new()
		socket.name = id
		bones[SOCKETS[id]].add_child(socket)
		mounts[id] = socket
	initialized = true
	pose(0, "idle", 0.0)
	for node in bones.values(): node.rest = node.transform

func attach(id: String, tex: Texture2D, pivot: Vector2, units_per_px: float, order: int, angle = 0.0, displacement = Vector2.ZERO):
	if not bones.has(id) and not mounts.has(id): return null
	var part = Sprite2D.new()
	part.centered = false
	part.offset = - pivot
	part.position = displacement
	part.rotation = angle
	part.z_index = order
	part.scale = Vector2.ONE * units_per_px
	part.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	part.texture = tex
	if skins.has(id):
		skins[id].hide()
		skins[id].queue_free()
	var socket = bones.get(id, mounts.get(id))
	socket.add_child(part)
	skins[id] = part
	return part

func segment(id, a: Vector2, b: Vector2):
	var delta = b - a
	model[id] = Transform2D(delta.angle(), a)
	ends[id] = b
	lengths[id] = delta.length()

func reachable(h: Vector2, w: Vector2, a: float, b: float):
	var d = w - h
	var n = d.length()
	var span = clampf(n, absf(a - b) + 0.01, a + b - 0.01)
	return h + (d / n if n > 0.0001 else Vector2.DOWN) * span

func two_link(first, second, from: Vector2, to: Vector2, a: float, b: float, bend: float):
	var end = reachable(from, to, a, b)
	var d = end - from
	var joint_dist = (d.length_squared() + a * a - b * b) / maxf(0.0001, 2.0 * d.length())
	var offset = sqrt(maxf(0.0, a * a - joint_dist * joint_dist))
	var elbow = from + d.normalized() * joint_dist + d.normalized().rotated(PI * 0.5) * bend * offset
	segment(first, from, elbow)
	segment(second, elbow, end)
	return end

func pose(weapon_index: int, clip: String, t: float, direction = -1):
	if not initialized: return
	style = clampi(weapon_index, 0, 3)
	mode = clip
	phase = clampf(t, 0.0, 1.0)
	face = 1 if direction > 0 else -1
	scale = Vector2(- face, 1.0) * profile.body_height * 0.01
	var q = Motion.targets(profile, style, mode, phase)
	target = q
	var hip = q.hip
	var chest = q.body
	segment("Hips", hip, hip + Vector2(8, 0))
	segment("Spine", hip, hip.lerp(chest, 0.58))
	segment("Chest", ends.Spine, chest)
	segment("Neck", chest, q.neck)
	segment("Head", q.neck, q.neck + Vector2(0, -100.0 / profile.heads))
	segment("Belt", hip, hip + Vector2(3 + q.sway * 6, 18))
	var span = profile.shoulder_span * 0.5
	var near = chest + Vector2(span, - 0.3)
	var far = chest - Vector2(span, - 0.3)
	var a = profile.upper_arm
	var b = profile.forearm
	var hand = q.main
	var axis = Vector2.from_angle(q.angle)
	var space = axis * profile.hand_gap
	if q.both:
		for j in 8:
			hand = reachable(near, hand, a, b)
			hand = reachable(far, hand + space, a, b) - space
	var right = two_link("UpperR", "LowerR", near, hand, a, b, -1)
	var left = two_link("UpperL", "LowerL", far, right + space if q.both else q.off, a, b, -1)
	max_correction = maxf(right.distance_to(q.main), left.distance_to(q.off))
	var axis2 = Vector2.from_angle(q.off_angle)
	segment("HandR", right, right + axis * 3.6)
	segment("HandL", left, left + axis2 * 3.6)
	segment("Weapon", right, right + axis * Motion.TIP[style])
	segment("Secondary", left, left + axis2 * Motion.TIP[2])
	for id in ["L", "R"]:
		var x = -1 if id == "L" else 1
		var base = hip + Vector2(x * profile.hip_span * 0.5, 0.0)
		var foot = q.front if id == "L" else q.rear
		var joint = two_link("Thigh" + id, "Shin" + id, base, foot, profile.thigh, profile.shin, 1.0)
		var tilt = clampf((-4.0 - foot.y) * 0.052, 0.0, 0.38)
		segment("Foot" + id, joint, joint + Vector2.LEFT.rotated(tilt) * 8.0)
	var cape = chest + Vector2(3, -1.4)
	segment("Mantle", cape, cape + Vector2.from_angle(1.25 - q.sway * 0.74) * profile.cape_length * 0.51)
	segment("Hem", ends.Mantle, ends.Mantle + Vector2.from_angle(1.15 - q.sway * 0.87 + 0.13 * cos(t * TAU)) * profile.cape_length * 0.49)
	var at = ends.Weapon - axis * 7.0
	var across = Vector2(- axis.y, axis.x)
	segment("FlagRoot", at, at + across.rotated(0.08 + 0.12 * sin(t * TAU)) * 39)
	segment("FlagEnd", ends.FlagRoot, ends.FlagRoot + across.rotated(- 0.06 + 0.24 * sin((t - 0.37) * TAU)) * 38)
	for pair in TREE:
		var name_key = pair[0]
		var parent = pair[1]
		var node = bones[name_key]
		node.transform = model[name_key] if parent == "" else model[parent].affine_inverse() * model[name_key]
		node.set_length(lengths[name_key])
	mounts.banner.rotation = model.Weapon.get_rotation() - model.FlagRoot.get_rotation()
	mounts.edge.position = Vector2(Motion.TIP[style], 0)
	mounts.off_edge.position = Vector2(Motion.TIP[2], 0)
	mounts.support.position = Vector2(profile.hand_gap, 0)
	mounts.eyes.position = Vector2(100.0 / profile.heads * 0.44, -4.0)
	mounts.feet.position = - hip
	for id in ["FlagRoot", "FlagEnd"]:
		if skins.has(id): skins[id].visible = style == 3 and not q.roll
	if skins.has("banner"): skins.banner.visible = style == 3 and q.roll
	if skins.has("Secondary"): skins.Secondary.visible = style == 2

func point(id):
	return model[id].origin if model.has(id) else model[SOCKETS[id]] * mounts[id].position
