extends RefCounted

const PILLAR_ID = -1
const GRADES = ["铜", "银", "金"]
var items = {}
var by_enemy = {}
var locations = {}
var examples = {}
var icons = {}

func setup(data, route, archive):
	items = data
	for key in data:
		var m = data[key]
		m.color = Color(m.tint)
		locations[key] = []
		examples[key] = []
		for mob in m.ids: by_enemy[int(mob)] = key
		if m.has("pillars"): by_enemy[PILLAR_ID] = key
	for stage in route.size():
		var row = route[stage]
		var ids = row.light + row.ranged + row.heavy
		for entry in row.elite: ids.append(entry[2])
		if stage == 8: ids.append(PILLAR_ID)
		for raw_id in ids:
			var key = by_enemy.get(int(raw_id), "")
			if key and stage not in locations[key]: locations[key].append(stage)
	for idx in archive.size():
		var entry = archive[idx]
		if entry.boss >= 0: continue
		var key = source(entry)
		if key: examples[key].append(idx)

func source(entry):
	if entry.get("boss", -1) is bool:
		if entry.boss: return ""
	elif entry.get("boss", -1) >= 0: return ""
	return by_enemy.get(PILLAR_ID if entry.get("pillar", false) else int(entry.get("id", 0)), "")

func chance(id, role, pillar = false):
	if not id: return 0
	return int(items[id].pillars if pillar else (items[id].elite if role >= 3 else items[id].normal))

func rate_label(rate):
	if rate % 100 == 0: return "%d%%" % [rate / 100]
	return ("%.1f%%" if rate % 10 == 0 else "%.2f%%") % [float(rate) * 0.01]

func preload_icons(root):
	if DisplayServer.get_name() == "headless": return
	for key in items:
		for name in [items[key].name, key]:
			if key in icons: break
			for ext in [".png", ".webp"]:
				var path = root.path_join("materials").path_join(name + ext)
				if not FileAccess.file_exists(path): continue
				var f = FileAccess.open(path, FileAccess.READ)
				if not f or f.get_length() > 4194304: continue
				var img = Image.new()
				var bytes = f.get_buffer(f.get_length())
				var err = img.load_png_from_buffer(bytes) if ext == ".png" else img.load_webp_from_buffer(bytes)
				if err != OK or img.is_empty(): continue
				var edge = maxi(img.get_height(), img.get_width())
				if edge > 256:
					var ratio = 256.0 / edge
					img.resize(maxi(1, roundi(ratio * img.get_width())), maxi(1, roundi(ratio * img.get_height())), Image.INTERPOLATE_LANCZOS)
				icons[key] = ImageTexture.create_from_image(img)
				break
