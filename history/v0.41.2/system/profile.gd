extends Node
const Catalog = preload("res://system/catalog.gd")
const LEGACY = "user://progress.json"
const OLDER = "user://progress-033.json"
const PREVIOUS = "user://progress-034.json"
const V35 = "user://progress-035.json"
const V36 = "user://progress-036.json"
const V37 = "user://progress-037.json"
const V38 = "user://progress-038.json"
const V39 = "user://progress-039.json"
const V40 = "user://progress-040.json"
const CURRENT = "user://progress-041.json"
const SCHEMA = 41
const LEGACY_PERKS = 9
var progress_path = CURRENT
var testing = false
var real_account = {}
var prior_hero = Catalog.STARTER
var rng = RandomNumberGenerator.new()

var display_rng = RandomNumberGenerator.new()
var featured = []
var saved_featured = []
const PREFS = "user://preferences.json"
const MODES = ["自动", "流畅", "标准", "高清", "超清"]
const PIXELS = [0, 1152, 1600, 1920, 2560]
var account = blank()
var prefs = {"hero": Catalog.STARTER, "hud": 76, "music": 40, "sfx": 55, "voice": 72, "muted": false, "quality": 0, "fullscreen": false, "numbers": true}
var no_save = false
var warning = ""

func blank():
	var levels = []
	levels.resize(Lib.perks.size())
	levels.fill(0)
	return {"qp": 0, "cups": 0, "levels": levels, "runs": 0, "best": 0, "schema": SCHEMA,
		"parts": 0, "owned": [Catalog.STARTER], "stones": [], "nodes": [], "materials": {},
		"unlocked": [], "claimed": [], "topups": [], "kills": 0, "rushes": 0, "elites": 0, "chiefs": 0,
		"collection": {}, "showcase": [], "auto_show": true, "random_show": false, "encounters": 0}

func _ready():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qa") or arg.begins_with("--test"): no_save = true
	if no_save: return
	rng.randomize()
	display_rng.randomize()
	load_or_inherit([V40, V39, V38, V37, V36, V35, PREVIOUS, OLDER, LEGACY])
	var settings = read_data(PREFS)
	if settings is Dictionary:
		for k in prefs:
			if not settings.has(k): continue
			if prefs[k] is bool and settings[k] is bool: prefs[k] = settings[k]
			elif prefs[k] is int and (settings[k] is int or settings[k] is float):
				prefs[k] = clampi(int(settings[k]), 70 if k == "hud" else 0, Lib.roster.size() - 1 if k == "hero" else (4 if k == "quality" else 100))
	if not available(prefs.hero): prefs.hero = Catalog.STARTER

func load_or_inherit(paths):
	if FileAccess.file_exists(progress_path) or FileAccess.file_exists(progress_path + ".bak"):
		read_progress()
		return
	for path in paths:
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"): continue
		var old = read_data(path)
		if not valid(old): old = read_data(path + ".bak")
		if valid(old):
			account = normalize(old)
			if save(): warning = "已继承进度和五星收藏，原存档已保留"
		else: warning = "旧版进度和备份均无法读取，请检查存档"
		return

func read_progress():
	var d = read_data(progress_path)
	if not valid(d) and FileAccess.file_exists(progress_path + ".bak"):
		d = read_data(progress_path + ".bak")
		if valid(d): warning = "已从备份恢复工房进度"
	if valid(d): account = normalize(d)
	elif FileAccess.file_exists(progress_path): warning = "存档异常，请检查备份"

func read_data(path):
	if not FileAccess.file_exists(path): return null
	var f = FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() > 65536: return null
	var parser = JSON.new()
	if parser.parse(f.get_as_text().trim_prefix("﻿")) != OK: return null
	return parser.data

func valid(d):
	if not (d is Dictionary) or not (d.get("levels") is Array): return false
	if d.has("schema") and (not natural(d.schema) or int(d.schema) < 33 or int(d.schema) > SCHEMA): return false
	var version = int(d.get("schema", 0))
	if d.levels.size() != (Lib.perks.size() if version >= 41 else LEGACY_PERKS): return false
	for k in ["qp", "runs", "best", "cups"]:
		var n = d.get(k, 0 if k == "cups" else -1)
		if not (n is float or n is int) or n < 0 or n >= 1000000000000.0 or n != floor(n): return false
	for i in d.levels.size():
		var n = d.levels[i]
		if not (n is float or n is int) or n < 0 or n > Lib.perks[i][1] or n != floor(n): return false
	if version >= 34:
		if not d.get("materials") is Dictionary: return false
		for id in d.materials:
			if id not in Lib.mats.items or not natural(d.materials[id]): return false
	for key in ["parts", "proof", "fang", "encounters", "kills", "rushes", "elites", "chiefs"]:
		var value = d.get(key, 0)
		if not natural(value) or (key == "parts" and value > 3): return false
	for key in ["owned", "stones", "nodes", "claimed", "unlocked", "topups"]:
		var a = d.get(key, [])
		if not a is Array or a.size() > 64: return false
		for value in a:
			if key in ["owned", "stones"]:
				if not natural(value) or value >= (Lib.roster.size() if version >= 40 else 5): return false
			elif not value is String: return false
	if not d.get("collection", {}) is Dictionary: return false
	for key in d.get("collection", {}):
		if not natural(d.collection[key]): return false
	return true

func natural(n): return (n is float or n is int) and n >= 0 and n < 1000000000000.0 and n == floor(n)

func normalize(d):
	var result = blank()
	for k in ["qp", "runs", "best", "cups"]: result[k] = int(d.get(k, 0))
	for i in d.levels.size(): result.levels[i] = int(d.levels[i])
	for key in ["parts", "encounters"]: result[key] = int(d.get(key, 0))
	var bag = d.materials if int(d.get("schema", 0)) >= 34 else {"proof": d.get("proof", 0), "fang": d.get("fang", 0)}
	for id in bag:
		if id in Lib.mats.items and int(bag[id]) > 0: result.materials[id] = int(bag[id])
	result.owned = [0] if int(d.get("schema", 0)) < 40 else []
	for key in ["owned", "stones"]:
		if key == "stones" and Catalog.STARTER not in result.owned: result.owned.append(Catalog.STARTER)
		for id in d.get(key, []):
			if key == "stones" and (result.parts < 1 or int(id) not in result.owned): continue
			if int(id) not in result[key]: result[key].append(int(id))
	for id in result.stones:
		for j in Catalog.TREES[id].size():
			var ok = result.parts >= required_part(j)
			for pre in Catalog.TREES[id][j][4]:
				if Catalog.node_key(id, pre) not in result.nodes: ok = false
			var k = Catalog.node_key(id, j)
			if ok and k in d.get("nodes", []): result.nodes.append(k)
	var valid_nodes = result.nodes
	result.nodes = []
	for node in d.get("nodes", []):
		if node in valid_nodes and node not in result.nodes: result.nodes.append(node)
	var allowed = []
	for a in Catalog.ACHIEVEMENTS: allowed.append(a[0])
	for id in d.get("unlocked", []):
		if id in allowed and id not in result.unlocked: result.unlocked.append(id)
	for id in d.get("claimed", []):
		if id in result.unlocked and id not in result.claimed: result.claimed.append(id)
	for id in result.claimed:
		if int(d.get("schema", 0)) < 40 and id in Catalog.EXPANDED_GIFTS:
			var extra = Catalog.EXPANDED_GIFTS[id]
			result.materials[extra[0]] = mini(999999999999, result.materials.get(extra[0], 0) + extra[1])
		if id in Catalog.PREVIOUS_GIFTS and (int(d.get("schema", 0)) < 39 or id in d.get("topups", [])):
			result.topups.append(id)
	for key in ["kills", "rushes", "elites", "chiefs"]: result[key] = int(d.get(key, 0))
	result.kills = maxi(result.kills, result.best)
	check_records(result)
	for it in Lib.essences:
		var count = int(d.get("collection", {}).get(it.id, 0))
		if count: result.collection[it.id] = count
	result.random_show = not result.collection.is_empty() and d.get("random_show", false) == true
	var chosen = d.get("showcase", null)
	result.auto_show = d.get("auto_show", not chosen is Array) == true
	if chosen is Array:
		for id in chosen:
			if valid_print(result, id): result.showcase.append(id)
			if result.showcase.size() == 3: break
	else: result.auto_show = true
	if result.auto_show:
		for id in d.get("collection", {}):
			if id in result.collection: offer_print(result, id)
			if result.showcase.size() == 3: break
	return result

func valid_print(profile, id):
	return id is String and id in Lib.essence_by_id and profile.showcase.size() < 3 and profile.showcase.count(id) < profile.collection.get(id, 0)

func offer_print(profile, id):
	if profile.auto_show and not id in profile.showcase and valid_print(profile, id):
		profile.showcase.append(id)

func draw_display(avoid = []):
	var pool = []
	for id in account.collection:
		if id in Lib.essence_by_id and account.collection[id] > 0: pool.append(id)
	var out = []
	while out.size() < 3 and pool:
		out.append(pool.pop_at(display_rng.randi_range(0, pool.size() - 1)))
	if out.size() > 1 and avoid and out[0] == avoid[0]: out.push_back(out.pop_front())
	return out

func displayed():
	if not account.random_show: return account.showcase
	if not featured: featured = draw_display()
	return featured

func shuffle_display(ids):
	if ids.is_empty() or ids.size() > 3: return false
	var seen = []
	for id in ids:
		if id in seen or not id in Lib.essence_by_id or account.collection.get(id, 0) < 1: return false
		seen.append(id)
	if not account.random_show:
		var old = account.duplicate(true)
		account.random_show = true
		if not persist_change(old): return false
	featured = seen
	return true

func promote(i):
	var shown = displayed()
	if i < 1 or i >= shown.size(): return false
	var order = shown.duplicate()
	order[i] = shown[0]
	order[0] = shown[i]
	if account.random_show:
		featured = order
		return true
	var old = account.duplicate(true)
	account.showcase = order
	return persist_change(old)

func arrange(ids):
	if not ids is Array or ids.size() > 3: return false
	var draft = {"showcase": [], "collection": account.collection}
	for id in ids:
		if not valid_print(draft, id): return false
		draft.showcase.append(id)
	var old = account.duplicate(true)
	account.showcase = draft.showcase
	account.auto_show = false
	account.random_show = false
	return persist_change(old)

func write_file(path, contents):
	var f = FileAccess.open(path, FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(contents))
	f.flush()
	var ok = f.get_error() == OK
	f.close()
	return ok

func commit(path, d):
	if no_save or testing: return true
	var abs_path = ProjectSettings.globalize_path(path)
	if not write_file(path + ".tmp", d):
		warning = "保存失败，请检查磁盘空间"
		return false
	if FileAccess.file_exists(path) and (path != progress_path or valid(read_data(path))):
		if DirAccess.copy_absolute(abs_path, abs_path + ".bak") != OK:
			warning = "备份写入失败"
			return false
	if DirAccess.rename_absolute(abs_path + ".tmp", abs_path) != OK:
		warning = "保存失败，原文件已保留"
		return false
	return true

func save(): return commit(progress_path, account)

func options(): return commit(PREFS, prefs)

func spent():
	var n = 0
	for v in account.levels:
		for j in int(v): n += int(Lib.cfg.prices[j])
	return n

func purchase(i):
	if i < 0 or i >= Lib.perks.size(): return false
	var n = account.levels[i]
	if n >= Lib.perks[i][1] or account.qp < Lib.cfg.prices[n]: return false
	account.qp -= int(Lib.cfg.prices[n])
	account.levels[i] += 1
	if save(): return true
	account.qp += int(Lib.cfg.prices[n])
	account.levels[i] = n
	return false

func refund():
	var amount = spent()
	var old = account.levels.duplicate()
	account.qp += amount
	account.levels.fill(0)
	if save(): return amount
	account.qp -= amount
	account.levels = old
	return -1

func restore(d):
	if testing or not valid(d): return false
	var before = account
	account = normalize(d)
	if save():
		featured = []
		return true
	account = before
	return false

func available(i): return i in account.owned

func current_hero(i):
	if available(i): return i
	if available(prefs.hero): return prefs.hero
	if available(Catalog.STARTER) or account.owned.is_empty(): return Catalog.STARTER
	return account.owned.front()

func next_hero(i, side):
	var ids = account.owned
	if ids.size() < 2 or not available(i): return current_hero(i)
	return ids[posmod(ids.find(i) + side, ids.size())]

func playable(part): return part >= 0 and part < 3 and part <= account.parts

func vinci_open(): return account.parts >= 1

func required_part(j): return [1, 1, 1, 2, 2, 3][j]

func node_open(j): return j >= 0 and j < 6 and account.parts >= required_part(j)

func node_gate(j): return "通关" + Catalog.PARTS[required_part(j) - 1][0] + "后开启"

func flag(key):
	if key in account.unlocked: return false
	account.unlocked.append(key)
	return true

func persist_change(old):
	if save(): return true
	account = old
	return false

func recruit(i):
	if i not in Catalog.SHOP_IDS or available(i) or account.cups < Catalog.PRICES[i]: return false
	var old = account.duplicate(true)
	account.cups -= Catalog.PRICES[i]
	account.owned.append(i)
	return persist_change(old)

func stone(i):
	if not vinci_open() or not available(i) or i in account.stones or account.qp < Catalog.STONE[i]: return false
	var old = account.duplicate(true)
	account.qp -= Catalog.STONE[i]
	account.stones.append(i)
	return persist_change(old)

func learned(i, j): return Catalog.node_key(i, j) in account.nodes

func ready_node(i, j):
	if not node_open(j) or i not in account.stones or j < 0 or j >= Catalog.TREES[i].size() or learned(i, j): return false
	for prev in Catalog.TREES[i][j][4]:
		if not learned(i, prev): return false
	return true

func stock(id): return account.materials.get(id, 0)

func grant(id, amount):
	if amount <= 0 or id not in Lib.mats.items or Lib.mats.items[id].get("pending", false): return
	account.materials[id] = stock(id) + amount

func can_pay(cost):
	if not cost: return false
	for id in cost:
		if stock(id) < cost[id]: return false
	return true

func affordable(i, j):
	return can_pay(Catalog.cost(i, j))

func train(i, j):
	if not ready_node(i, j): return false
	var cost = Catalog.cost(i, j)
	if not can_pay(cost): return false
	var old = account.duplicate(true)
	for id in cost:
		var left = stock(id) - cost[id]
		if left > 0: account.materials[id] = left
		else: account.materials.erase(id)
	account.nodes.append(Catalog.node_key(i, j))
	flag("talent")
	return persist_change(old)

func check_records(data):
	for a in Catalog.ACHIEVEMENTS:
		if a.size() < 8 or data[a[6]] < a[7] or a[0] in data.unlocked: continue
		data.unlocked.append(a[0])

func can_reward(i):
	if i < 0 or i >= Catalog.ACHIEVEMENTS.size(): return false
	var id = Catalog.ACHIEVEMENTS[i][0]
	return id in account.unlocked and (id not in account.claimed or id in account.topups)

func prize(i):
	var row = Catalog.ACHIEVEMENTS[i]
	var items = row[4].duplicate()
	if row[0] in account.topups:
		var prior = Catalog.PREVIOUS_GIFTS[row[0]]
		items.proof -= prior[0]
		items.fang -= prior[1]
	return {"items": items, "qp": row[5]}

func redeem(indices):
	var old = account.duplicate(true)
	var gains = {"count": 0, "qp": 0, "items": {}}
	for i in indices:
		if not can_reward(i): continue
		var key = Catalog.ACHIEVEMENTS[i][0]
		var pay = prize(i)
		for id in pay.items:
			grant(id, pay.items[id])
			gains.items[id] = gains.items.get(id, 0) + pay.items[id]
		account.qp += pay.qp
		gains.qp += pay.qp
		gains.count += 1
		account.topups.erase(key)
		if key not in account.claimed: account.claimed.append(key)
	if not gains.count or not persist_change(old): return {}
	return gains

func reward(i):
	return not redeem([i]).is_empty()

func recruit_batch(count):
	if count not in [1, 10] or account.cups < count or Lib.essences.is_empty(): return []
	var old = account.duplicate(true)
	var previous = rng.state
	var result = []
	for step in count:
		var id = Lib.essences[rng.randi_range(0, Lib.essences.size() - 1)].id
		var copies = account.collection.get(id, 0) + 1
		account.collection[id] = copies
		offer_print(account, id)
		result.append({"id": id, "first": copies == 1, "quantity": copies})
	account.cups -= count
	flag("draw")
	if persist_change(old): return result
	rng.state = previous
	return []

func recruit_card():
	var items = recruit_batch(1)
	return items[0].id if items else ""

func conclude(s):
	var old = account.duplicate(true)
	account.qp += s.result
	account.cups += s.pending_cups
	account.runs += 1
	account.best = maxi(account.best, s.kill)
	account.kills += s.kill
	account.rushes += s.orders.counters.rush
	account.elites += s.elite_count
	account.chiefs += s.cleared
	account.encounters += s.event_count
	for id in s.spoils.bag: grant(id, s.spoils.bag[id])
	if s.outcome != "retreat": flag("first")
	check_records(account)
	if s.cleared: flag("boss")
	if s.pairs: flag("pair")
	if s.fused.size() >= 2: flag("double")
	if s.pillars_down: flag("column")
	if s.outcome == "win" and playable(s.part):
		account.parts = maxi(account.parts, s.part + 1)
		flag(["upper", "middle", "lower"][s.part])
	s.medals = account.unlocked.size() - old.unlocked.size()
	if not persist_change(old):
		s.medals = 0
		return false
	s.pending_cups = 0
	return true

func toggle_test():
	if testing:
		account = real_account
		featured = saved_featured
		saved_featured = []
		real_account = {}
		prefs.hero = prior_hero
		testing = false
		return
	saved_featured = featured
	featured = []
	real_account = account
	prior_hero = prefs.hero
	account = account.duplicate(true)
	testing = true
	account.parts = 3
	account.cups += 999
	account.qp += 100000
	for id in Lib.mats.items: grant(id, 1500)
	account.owned = range(Lib.roster.size())
	account.stones = account.owned.duplicate()
	account.nodes = []
	for i in Lib.roster.size(): account.nodes.append_array(Catalog.keys_for(i))
	for it in Lib.essences: account.collection[it.id] = maxi(1, account.collection.get(it.id, 0))
	for id in ["ce5_048", "ce5_081", "ce5_009"]: offer_print(account, id)
	for a in Catalog.ACHIEVEMENTS: flag(a[0])

func test_reset_tree(i):
	if not testing or not available(i): return
	for key in Catalog.keys_for(i): account.nodes.erase(key)
	account.stones.erase(i)
