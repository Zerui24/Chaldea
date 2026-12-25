extends RefCounted

const ROOT = "res://Gacha/"
const Index = preload("res://Gacha/scripts/pack_index.gd")
const MAX_CACHE = 14
const CLASSES = ["Saber", "Lancer", "Archer", "Rider", "Caster", "Assassin", "Berserker", "Avenger", "Ruler", "Alterego", "MoonCancer", "Foreigner", "Pretender", "Shielder", "Beast"]
const TITLES = ["剑阶", "枪阶", "弓阶", "骑阶", "术阶", "杀阶", "狂阶", "复仇者", "裁定者", "他人格", "月之癌", "降临者", "伪装者", "盾阶", "兽阶"]
const SPECIAL = {107: "安哥拉曼纽", 285: "杀生院祈荒(MoonCancer)", 351: "ArchetypeEarth", 417: "埃列什基伽勒(Beast)"}
var index = Index.new()
var records = {}
var by_number = {}
var sid_to_key = {}
var cards = {}
var ids = []
var pools = []
var cache = {}
var usage = []
var missing = {}
var folder = ""
var generation = 0
var image_count = 0
var group_count = 0
var duplicate_count = 0
var unknown = []
var unresolved = {}

static func title(kind):
	return TITLES[CLASSES.find(kind)] if kind in CLASSES else kind

static func canonical(kind):
	for name in CLASSES:
		if str(kind).to_lower() == name.to_lower(): return name
	return str(kind)

static func metals(stars):
	if stars in [1, 2]: return "Copper"
	if stars == 3: return "Silver"
	if stars in [4, 5]: return "Gold"
	return ""

static func resolve(entry):
	var cl = canonical(entry.get("class", ""))
	var stars = int(entry.get("rarity", -1))
	var n = int(entry.get("collection_no", -1))
	var frame = str(entry.get("frame", ""))
	var back = str(entry.get("back", ""))
	if not frame: frame = "frames/%s_%d.png" % [cl, stars]
	if not back:
		var colour = metals(stars)
		if cl == "Shielder": colour = "Gold"
		if stars == 0 and cl == "Avenger": back = "backs/安哥拉曼纽.png"
		elif SPECIAL.has(n): back = "backs/" + SPECIAL[n] + ".png"
		elif colour: back = "backs/%s_%s.png" % [colour, cl]
	return {"frame": frame, "back": back}

func read_data(path):
	var f = FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > 8 * 1024 * 1024:
		index.report("数据未找到或过大 " + path)
		return {}
	var parser = JSON.new()
	if parser.parse(f.get_as_text()) != OK or not parser.data is Dictionary:
		index.report("JSON 读取失败 " + path + " · " + str(parser.get_error_line()))
		return {}
	return parser.data

static func unsigned(value, limit = 9999999999):
	if value is String and value.length() <= 10 and value.is_valid_int(): value = int(value)
	if (value is float or value is int) and value >= 0 and value <= limit and floorf(value) == value: return int(value)
	return -1

func validate_entry(c):
	if unsigned(c.get("rarity"), 5) < 0 or unsigned(c.get("ascension", 4), 9999) < 0: return false
	if not c.get("id") is String or not c.id.strip_edges() or c["class"] not in CLASSES: return false
	for key in ["name_zh", "display_name", "frame", "back", "art"]:
		if c.has(key) and not c[key] is String: return false
	if not c.get("name_zh", "").strip_edges(): return false
	for key in ["frame", "back", "art"]:
		if c.get(key, "") and not local_ref(c[key]): return false
	var stats = c.get("base_stats", {})
	if not stats is Dictionary: return false
	for field in ["level", "atk", "hp"]:
		if stats.has(field) and unsigned(stats[field]) < 0: return false
	var layout = c.get("layout", {})
	if not layout is Dictionary: return false
	for name in ["art_size", "art_offset"]:
		if not layout.has(name): continue
		var pair = layout[name]
		if not pair is Array or pair.size() != 2: return false
		for value in pair:
			if not (value is int or value is float) or not is_finite(value) or abs(value) > 8192 or (name == "art_size" and value <= 0): return false
	if not c.get("arts", {}) is Dictionary: return false
	for n in c.get("arts", {}):
		if unsigned(n, 9999) < 0 or not c.arts[n] is String or not c.arts[n] or not local_ref(c.arts[n]): return false
	return true

func define(r, replace = false):
	if not r is Dictionary or unsigned(r.get("servant_id")) < 1:
		index.report("从者资料缺少有效 ID")
		return false
	var sid = int(r.servant_id)
	var card = records.get(sid, {}).duplicate(true)
	card.merge(r, true)
	var no = unsigned(card.get("collection_no", 0))
	if not replace and (records.has(sid) or no > 0 and by_number.has(no)):
		index.report("从者编号重复 " + str(sid))
		return false
	if no < 0 or (no > 0 and by_number.has(no) and by_number[no] != sid):
		index.report("图鉴编号冲突或无效 " + str(no))
		return false
	card.servant_id = sid
	card.collection_no = no
	card["class"] = canonical(card.get("class", ""))
	card.id = card.get("id", "svt_" + str(sid))
	if not validate_entry(card):
		index.report("从者资料无效 " + str(sid))
		return false
	card.rarity = int(card.rarity)
	if (replace and card.id in sid_to_key.values() and sid_to_key.get(sid) != card.id) or (card.id in cards and cards[card.id].servant_id != sid):
		index.report("卡片 ID 重复 " + card.id)
		return false
	if records.has(sid) and records[sid].collection_no != no: by_number.erase(records[sid].collection_no)
	if no > 0: by_number[no] = sid
	records[sid] = card
	sid_to_key[sid] = card.id
	return true

func register_card(sid, images):
	var card = records[sid].duplicate(true)
	var key = card.id
	if key in cards and cards[key].servant_id != sid:
		index.report("卡片 ID 重复 " + key)
		return
	var pair = resolve(card)
	card.frame = pair.frame
	card.back = pair.back
	card.arts = images
	card.stages = images.keys()
	card.stages.sort()
	card.ascension = int(card.get("ascension", 4))
	if not card.ascension in card.stages: card.ascension = card.stages[-1]
	card.art = images[card.ascension]
	card.display_name = str(card.get("display_name", card.name_zh))
	card.base_stats = card.get("base_stats", {})
	cards[key] = card
	ids.append(key)
	for attr in ["frame", "back", "art"]:
		var item = card[attr]
		if not item.begins_with("local:") and not has_resource(item):
			mark_missing(item, card.name_zh + " · " + attr)

func local_ref(rel):
	return index.is_picture(rel) and not rel.is_absolute_path() and not rel.contains("..") and not rel.contains(":") and not rel.contains("\\")

func has_resource(rel):
	return local_ref(rel) and (ResourceLoader.exists(ROOT + rel) or FileAccess.file_exists(folder.path_join(rel)))

func mark_missing(item, context):
	if missing.has(item): return
	missing[item] = true
	index.report(context + "　缺少或无法读取 " + item)

func texture(ref):
	if not ref: return null
	var key = str(ref)
	if missing.has(key): return null
	if cache.has(key):
		usage.erase(key)
		usage.append(key)
		return cache[key]
	var result = null
	if key.begins_with("local:"): result = index.load_image(key)
	elif local_ref(key):
		if ResourceLoader.exists(ROOT + key): result = load(ROOT + key)
		elif FileAccess.file_exists(folder.path_join(key)):
			var tag = index.register(folder.path_join(key), "")
			result = index.load_image(tag)
			index.entries.erase(tag)
	if not result:
		var descriptor = index.entries.get(key, [key, ""])
		mark_missing(key, descriptor[1].get_file() + " " + descriptor[0])
		return null
	cache[key] = result
	usage.append(key)
	while usage.size() > MAX_CACHE: cache.erase(usage.pop_front())
	return result

func refresh(location = "", selected = []):
	generation += 1
	folder = Index.base_dir() if not location else location
	records.clear()
	by_number.clear()
	sid_to_key.clear()
	cards.clear()
	ids.clear()
	pools.clear()
	cache.clear()
	usage.clear()
	missing.clear()
	unresolved.clear()
	unknown.clear()
	duplicate_count = 0
	image_count = 0
	group_count = 0
	index.scan(folder, selected)
	for r in read_data(ROOT + "data/servants.json").get("cards", []): define(r)
	var stock = {}
	var declared = {}
	var local_groups = {}
	for card in read_data(ROOT + "data/sample_cards.json").get("cards", []):
		define(card, true)
		stock[int(card.servant_id)] = {int(card.ascension): card.art}
	if FileAccess.file_exists(folder.path_join("cards.json")):
		var custom = read_data(folder.path_join("cards.json")).get("cards", [])
		if not custom is Array: index.report("cards.json 的 cards 需要是数组")
		else:
			for card in custom:
				if not define(card, true): continue
				var sid = int(card.servant_id)
				for key in ["frame", "back"]:
					if card.get(key, ""): declared[folder.path_join(card[key]).simplify_path()] = true
				var extra = card.get("arts", {}).duplicate()
				if card.get("art", ""): extra[str(int(card.get("ascension", 4)))] = card.art
				for number in extra:
					var ref = extra[number]
					var path = folder.path_join(ref).simplify_path()
					declared[path] = true
					if not stock.has(sid): stock[sid] = {}
					stock[sid][int(number)] = ref
					if not has_resource(ref):
						mark_missing(ref, records[sid].name_zh)
					elif FileAccess.file_exists(path):
						if not local_groups.has(sid): local_groups[sid] = {}
						local_groups[sid][int(number)] = ref
	for pair in index.stack:
		if not pair[1] and declared.has(pair[0].simplify_path()): continue
		var hit = index.identify(pair[0], by_number)
		if hit.is_empty() or hit[1] < 0 or hit[1] > 9999:
			if not pair[1] or not hit.is_empty(): unknown.append(pair[0].get_file())
			else: unknown.append(pair[1].get_file() + "/" + pair[0])
			continue
		var sid = hit[0]
		var stage = hit[1]
		if not records.has(sid):
			if not unresolved.has(sid): unresolved[sid] = []
			unresolved[sid].append(pair[0].get_file())
			continue
		if not local_groups.has(sid): local_groups[sid] = {}
		if local_groups[sid].has(stage):
			duplicate_count += 1
			if pair[1] != "" or not local_groups[sid][stage].begins_with("local:"): continue
		local_groups[sid][stage] = index.register(pair[0], pair[1])
	index.files_seen = index.stack.size()
	index.stack.clear()
	group_count = local_groups.size()
	for sid in local_groups:
		var items = local_groups[sid]
		image_count += items.size()
		if not stock.has(sid): stock[sid] = {}
		stock[sid].merge(items, true)
	for sid in stock: register_card(sid, stock[sid])
	ids.sort_custom(func(a, b): return cards[a].collection_no < cards[b].collection_no)
	if unknown: index.report("文件名未识别 %d 张 · %s" % [unknown.size(), unknown[0]])
	for sid in unresolved: index.report("未知 ID %d · %s" % ([sid, unresolved[sid][0]]))
	if duplicate_count: index.report("同一序号重复 %d 张，已合并" % duplicate_count)
	load_pools()
	return ids.size()

func load_pools():
	var custom_path = folder.path_join("pools.json")
	var seen = {}
	if FileAccess.file_exists(custom_path):
		var definitions = read_data(custom_path).get("pools", [])
		if definitions is Array:
			for row in definitions:
				if not row is Dictionary or str(row.get("id", "")) in ["", "local_all", "test_0290"] or seen.has(str(row.get("id", ""))):
					index.report("卡池 ID 无效或重复")
					continue
				seen[str(row.id)] = true
				var pool = row.duplicate(true)
				if row.get("source") == "available":
					pool.entries = all_entries()
				pools.append(pool)
		else: index.report("pools.json 的 pools 需要是数组")
	if group_count > 0 or ids.size() > 1:
		pools.append({"id": "local_all", "name": "全从者召唤", "test_only": true, "charge_currency": false, "persist_to_main_save": false, "draw_counts": [1, 10], "draw_with_replacement": true, "entries": all_entries()})
	pools.append(read_data(ROOT + "data/sample_pool.json"))

func all_entries():
	var entries = []
	for id in ids: entries.append({"card_id": id, "weight": 1})
	return entries

func resolve_id(key):
	var value = str(key)
	if key is int or key is float: value = str(unsigned(key))
	if cards.has(value): return value
	if value.is_valid_int() and sid_to_key.has(int(value)):
		var mapped = sid_to_key[int(value)]
		if cards.has(mapped): return mapped
	return ""

func diagnostics():
	var lines = PackedStringArray(["从者召唤 · 载入记录", "ZIP %d　图片 %d　有效卡面 %d　从者 %d　重复 %d" % [index.paths.size(), index.files_seen, image_count, group_count, duplicate_count]])
	for path in index.paths: lines.append(path.get_file())
	for item in index.problems: lines.append(item)
	for item in unknown: lines.append("未识别　" + str(item))
	for sid in unresolved:
		for item in unresolved[sid]: lines.append("编号待补　" + str(item))
	for id in ids:
		var r = cards[id]
		lines.append("%s　%d　%s　%s　%s　%s" % [id, r.servant_id, r.name_zh, r["class"], r.stages, r.frame + " · " + r.back])
	return "\n".join(lines)
