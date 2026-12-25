extends Node

var roster = data("roster")
var forms = data("forms")
var staff = data("staff")
var weapons = data("weapons")

var motions = {}
var weapon_owners = {}
var active_actor = ""
var sheets = {}
var queue = []
var items = data("items")
var essences = data("essences")
var essence_by_id = {}
var recipes = data("recipes")
var cfg = data("config")
var perks = data("perks")
var drills = data("drills")
var route = data("route")
var archive = data("archive")
var enemies = data("enemies")
var bosses = data("bosses")
var poses = data("poses")
var lobby = data("lobby")
var stamps = data("stamps")
var terrain = data("terrain")
var audio = data("audio")
var bundles = data("bundles")
var mats = preload("res://system/materials.gd").new()
var by_id = {}
var groups = [[], []]
var packs = {}
var textures = {}
var crowd = preload("res://system/crowd.gd").new()
var paths = {}
var problem = ""
var ver = "v" + str(ProjectSettings.get_setting("application/config/version"))
var folder = ""

func data(id):
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + id + ".json"))

func overlap_text(h):
	var names = []
	for id in h.covers: names.append("「" + by_id[id].name + "」")
	return "本局不抽取" + "、".join(names) if names else ""

func covered_by(id, ids, weapon = ""):
	var names = []
	for i in ids:
		var h = roster[i]
		if id in h.covers and (not weapon or weapon == h.weapon): names.append(h.name)
	return names

func drill_for(h, slot):
	var plan = drills[slot]
	if plan.has("alternate"):
		for id in plan.preset:
			if id in h.covers: return plan.alternate
	return plan

func _ready():
	for item in weapons.masters.values():
		by_id[item.id] = item
		recipes[item.id] = item.link
	for h in roster:
		weapon_owners[h.weapon] = h
		if not h.has("covers"): h.covers = []
		var moves = []
		for partial in h.moves:
			var move = weapons.types[partial.base].duplicate(true)
			move.merge(partial, true)
			move.frames = forms[h.id + "_" + move.m].frames
			moves.append(move)
		motions[h.id] = moves
	for it in essences:
		essence_by_id[it.id] = it
	for it in items:
		groups[int(it.type)].append(it.id)
		by_id[it.id] = it
	for extra in [["qp", "一堆 QP", "结算时增加 200 QP"], ["food", "烤鸡腿", "立即恢复 28% 生命"]]:
		by_id[extra[0]] = {"id": extra[0], "name": extra[1], "type": 2, "rarity": 0, "max": 1, "brief": extra[2], "desc": [extra[2]]}
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://").path_join("../release/resources").simplify_path()
		if not OS.get_environment("CHALDEA_PACKS").is_empty(): folder = OS.get_environment("CHALDEA_PACKS")
	else:
		folder = OS.get_executable_path().get_base_dir().path_join("resources")
	mats.setup(data("materials"), route, archive)
	mats.preload_icons(folder.get_base_dir())
	for group in bundles:
		var zip_path = folder.path_join(group + ".pak")
		var info = bundles[group]
		if not FileAccess.file_exists(zip_path):
			problem += group + ".pak　缺失\n"
			continue
		if FileAccess.get_sha256(zip_path) != info.sha256:
			problem += group + ".pak　版本不匹配\n"
			continue
		var zip = ZIPReader.new()
		if zip.open(zip_path) != OK or zip.get_files().size() != int(info.entries):
			problem += group + ".pak　损坏\n"
			continue
		packs[group] = zip
		for key in zip.get_files(): paths[key] = group
	if not problem.is_empty(): push_error("资源包不完整 " + problem)
	else:
		if DisplayServer.get_name() != "headless": crowd.prepare(self)
		print("Chaldea ", ver, " · ", OS.get_name(), " · ", paths.size(), " resources · ", roster.size(), " heroes · ", items.size(), " items · ", essences.size(), " collectibles")

func bytes(key):
	if not paths.has(key):
		push_error("Missing " + key)
		return PackedByteArray()
	return packs[paths[key]].read_file(key)

func pic(key):
	if key in ["combat/lancelot_portrait.png", "combat/lancelot_stand.png"]: key = key.replace("lancelot_", "lance_")
	if textures.has(key): return textures[key]
	var img = Image.new()
	var raw = bytes(key)
	var err = img.load_webp_from_buffer(raw) if key.ends_with(".webp") else img.load_png_from_buffer(raw)
	if err != OK:
		push_error("Bad image " + key)
		return icon_fallback()
	if key.begins_with("equipment/") or key.ends_with("_portrait.png") or key.ends_with("_stand.png") or key == "fx/impact.png": img.generate_mipmaps()
	textures[key] = ImageTexture.create_from_image(img)
	return textures[key]

func icon_fallback():
	var image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	image.fill(Color.MAGENTA)
	return ImageTexture.create_from_image(image)

func icon(id):
	if id == "qp": return pic("ui/qp.png")
	if id == "food": return pic("fx/food.png")
	if id in weapons.masters: id = weapons.masters[id].icon
	return pic("equipment/" + id + ".png")

func mob(id):
	if not id: return pic("enemies/bones.png")
	return pic("enemies/mob-%02d.png" % int(id))

func boss(i):
	return pic("bosses/boss-%02d.webp" % (int(i) + 1))

func actor(id):
	return pic("actors/" + id + ".webp")

func boss_health(i):
	return int(bosses[i].hp)

func chapter_cups(part):
	var total = 0
	for j in 3: total += int(bosses[part * 3 + j].reward)
	return total

func troop_health(i, k, pressure = 0.0):
	var tier = i % 3 + floori(i / 3.0) * 0.72
	return roundi(cfg.health[k] * pow(cfg.hpGrowth, tier) * (1 + pressure * 0.58))

func stage(i):
	return route[i].name if i < 8 else "冠位时间神殿"

var job = -1
var pending_key = ""
var decoded = null
var cancelled = false

func warm(key):
	if job >= 0 or key in textures or not key in paths: return
	pending_key = key
	cancelled = false
	decoded = Image.new()
	var unpack = decoded.load_webp_from_buffer if key.ends_with(".webp") else decoded.load_png_from_buffer
	job = WorkerThreadPool.add_task(unpack.bind(bytes(key)), false, "Decode " + key)

func _process(_delta):
	if crowd.task >= 0 and WorkerThreadPool.is_task_completed(crowd.task): crowd.finish()
	if job < 0:
		while queue and job < 0: warm(queue.pop_front())
		return
	if not WorkerThreadPool.is_task_completed(job): return
	WorkerThreadPool.wait_for_task_completion(job)
	if not cancelled and not decoded.is_empty() and not textures.has(pending_key):
		textures[pending_key] = ImageTexture.create_from_image(decoded)
	decoded = null
	pending_key = ""
	job = -1

func sheet(key):
	if not sheets.has(key):
		var canvas = CanvasTexture.new()
		canvas.diffuse_texture = pic(key)
		canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sheets[key] = canvas
	return sheets[key]

func select_actor(id):
	if active_actor == id: return
	active_actor = id
	sheets.clear()
	if pending_key.begins_with("combat/") and pending_key.ends_with(".webp"): cancelled = true
	for key in textures.keys():
		if key.begins_with("combat/") and key.ends_with(".webp"): textures.erase(key)
	queue.clear()
	if id == "": return
	var actions = ["idle", "walk"]
	for part in motions[id]: actions.append(part.m)
	if id == "mash": actions.append("guard")
	actions.append("np")
	for action in actions:
		var clip = forms[id + "_" + action]
		for layer in ["actor", "front", "back"]:
			if clip.has(layer):
				for key in clip[layer].pages:
					if key not in queue: queue.append(key)

func portrait(id):
	return pic("combat/" + id + "_portrait.png")

func warm_stage(index):
	if job >= 0 or index < 0 or index > 8: return
	var targets = ["bosses/boss-%02d.webp" % (index + 1), "maps/shift.webp"]
	if index % 3 != 2: targets.append("maps/%d.png" % (index + 1))
	if index == 7: targets.append("bosses/boss-09.webp")
	for key in targets:
		if not textures.has(key):
			warm(key)
			return

func clear_boss_cache(keep = -1):
	if pending_key.begins_with("bosses/") and pending_key != "bosses/boss-%02d.webp" % (keep + 1): cancelled = true
	for i in 9:
		if i != keep: textures.erase("bosses/boss-%02d.webp" % (i + 1))

func _exit_tree():
	crowd.finish(false)
	if job >= 0: WorkerThreadPool.wait_for_task_completion(job)
	for z in packs.values(): z.close()
	packs.clear()
	sheets.clear()
	textures.clear()
	portraits.clear()
	miniatures.clear()

var portraits = {}
var miniatures = {}

func _portrait_image(id: String):
	var root = ProjectSettings.globalize_path("res://").path_join("../release") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	for ext in [".png", ".webp", ".jpg"]:
		var path = root.path_join("cards").path_join(id + ext)
		if not FileAccess.file_exists(path): continue
		var f = FileAccess.open(path, FileAccess.READ)
		if not f or f.get_length() > 24 * 1024 * 1024: continue
		f.close()
		var custom = Image.load_from_file(path)
		if not custom or custom.is_empty(): continue
		var longest = maxi(custom.get_width(), custom.get_height())
		if longest > 2048:
			var scale_factor = 2048.0 / longest
			custom.resize(maxi(1, roundi(custom.get_width() * scale_factor)), maxi(1, roundi(custom.get_height() * scale_factor)), Image.INTERPOLATE_LANCZOS)
		return custom
	var image = Image.new()
	if image.load_png_from_buffer(bytes("essences/" + id + ".png")) != OK:
		push_error("Unreadable collectible " + id)
		return null
	return image

func collectible(id: String, small:= false):
	if not essence_by_id.has(id): return null
	var cache = miniatures if small else portraits
	if cache.has(id): return cache[id]
	var image = _portrait_image(id)
	if not image: return null
	if small and image.get_height() > 266:
		image.resize(maxi(1, roundi(266.0 * image.get_width() / image.get_height())), 266, Image.INTERPOLATE_BILINEAR)
	if not small and portraits.size() >= 6: portraits.erase(portraits.keys()[0])
	image.generate_mipmaps()
	var art = ImageTexture.create_from_image(image)
	cache[id] = art
	return art
