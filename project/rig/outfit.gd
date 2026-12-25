extends RefCounted

const TRAINING = "res://rig/training"
const SUIT = [
	["Mantle", "mantle", 2, -90], ["Hem", "hem", 1, -90],
	["ThighR", "thigh", 3, -90], ["FootR", "foot", 4, 180], ["ShinR", "shin", 5, -90],
	["ThighL", "thigh", 6, -90], ["FootL", "foot", 7, 180], ["ShinL", "shin", 8, -90],
	["UpperL", "upper", 9, -90], ["LowerL", "lower", 10, -90],
	["Spine", "torso", 12, 90], ["Belt", "belt", 13, -90], ["Head", "head", 14, 90],
	["UpperR", "upper", 15, -90], ["LowerR", "lower", 16, -90],
	["HandL", "hand", 19, 0], ["HandR", "hand", 20, 0],
	["Secondary", "white", 11, 0], ["FlagRoot", "flag_a", 0, 0], ["FlagEnd", "flag_b", 0, 0],
	["banner", "roll", 18, 0]
]
const PRIMARY = ["sword", "katana", "black", "shaft"]
var regions = {}
var unit = 0.5

func load_atlas(base: String, per_pixel: float = 0.5) -> bool:
	var texture = load(base + ".png")
	var map = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if not texture is Texture2D or not map is Dictionary or per_pixel <= 0.0: return false
	var lookup = {}
	for id in map:
		var a = map[id]
		if not a is Array or a.size() != 6: return false
		var region = Rect2(a[0], a[1], a[2], a[3])
		if not region.has_area() or not Rect2(Vector2.ZERO, texture.get_size()).encloses(region): return false
		var tile = AtlasTexture.new()
		tile.atlas = texture
		tile.region = region
		tile.filter_clip = true
		lookup[id] = [tile, Vector2(a[4], a[5])]
	regions = lookup
	unit = per_pixel
	return true

func dress(rig, slots):
	for a in slots:
		if not regions.has(a[1]) or not (rig.bones.has(a[0]) or rig.mounts.has(a[0])): return false
	for a in slots:
		var piece = regions[a[1]]
		var item = rig.attach(a[0], piece[0], piece[1], unit, a[2], deg_to_rad(a[3]))
		if a[0] in ["ThighR", "FootR", "ShinR", "UpperL", "LowerL", "Secondary"]: item.modulate = Color("b7b0ca")
	return true

func equip(rig, index):
	return dress(rig, [["Weapon", PRIMARY[index], 17, 0]])
