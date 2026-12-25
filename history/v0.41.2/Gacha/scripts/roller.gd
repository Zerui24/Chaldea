extends RefCounted

var rng = RandomNumberGenerator.new()

func _init(fixed_seed = -1):
	if fixed_seed < 0: rng.randomize()
	else: rng.seed = fixed_seed

static func positive(x):
	return (x is float or x is int) and is_finite(float(x)) and x > 0 and x <= 1000000000000.0

static func whole(x, lo, hi):
	return (x is float or x is int) and x >= lo and x <= hi and floorf(x) == x

static func failed(text): return {"ok": false, "error": text}

func prepare(pool, library):
	if not pool is Dictionary or not pool.get("id") is String or pool.id.strip_edges().is_empty(): return failed("卡池缺少编号")
	if not pool.get("name", "") is String or not pool.get("cost", {}) is Dictionary: return failed("卡池名称或消耗格式有误")
	for flag in ["charge_currency", "persist_to_main_save", "test_only"]:
		if pool.has(flag) and not pool[flag] is bool: return failed("卡池开关格式有误　" + flag)
	if not pool.get("entries") is Array or pool.entries.is_empty(): return failed("卡池里没有可召唤的从者")
	if pool.get("draw_with_replacement", true) != true: return failed("当前仅支持可重复抽取的卡池")
	var choices = pool.get("draw_counts", [1, 10])
	if not choices is Array or choices.is_empty(): return failed("没有可用的召唤次数")
	for num in choices:
		if not whole(num, 1, 10) or int(num) not in [1, 10]: return failed("仅支持单抽与十连")
	var boosts = pool.get("up", {})
	var rarity = pool.get("rarity_weights", {})
	if not (boosts is Dictionary and rarity is Dictionary): return failed("UP 和星级权重格式有误")
	var rates = {}
	var featured = {}
	for key in boosts:
		var id = library.resolve_id(key)
		if not id or featured.has(id) or not positive(boosts[key]): return failed("UP 编号或倍率无效　" + str(key))
		if boosts[key] < 1.0: return failed("UP 倍率不能小于 1")
		featured[id] = float(boosts[key])
	for k in rarity:
		if str(k) not in ["0", "1", "2", "3", "4", "5"] or not positive(rarity[k]): return failed("星级权重无效　" + str(k))
		rates[int(k)] = float(rarity[k])
	var entries = []
	var seen = {}
	var totals = {}
	for row in pool.entries:
		if not row is Dictionary: return failed("卡池中存在无效条目")
		var key = row.get("card_id", row.get("servant_id", ""))
		var id = library.resolve_id(key)
		if not id: return failed("卡图尚未导入　" + str(key))
		if id in seen: return failed("卡池有重复条目　" + id)
		if not positive(row.get("weight")): return failed("权重必须为有限正数　" + id)
		var stars = int(library.cards[id].rarity)
		if rates and not rates.has(stars): return failed("缺少 %d 星的权重" % stars)
		var w = float(row.weight) * featured.get(id, 1.0)
		seen[id] = true
		totals[stars] = totals.get(stars, 0.0) + w
		entries.append({"id": id, "rarity": stars, "weight": w, "featured": featured.has(id)})
	for key in featured:
		if key not in seen: return failed("UP 从者未列入当前卡池　" + key)
	for stars in rates:
		if stars not in totals: return failed("%d 星没有可用从者" % stars)
	var total = 0.0
	for row in entries:
		if rates: row.weight = row.weight / totals[row.rarity] * rates[row.rarity]
		total += row.weight
	if not is_finite(total) or total <= 0.0: return failed("总权重无效")
	for row in entries: row.probability = row.weight / total
	var pity = pool.get("pity", {})
	var guarantee = pool.get("ten_guarantee", {})
	for g in [pity, guarantee]:
		if not g is Dictionary: return failed("保底配置格式有误")
		if not g: continue
		if not whole(g.get("min_rarity"), 0, 5) or not g.get("featured_only", false) is bool: return failed("保底星级或 UP 条件无效")
		if eligible(entries, g).is_empty(): return failed("保底条件下没有可召唤的从者")
	if pity:
		if not whole(pity.get("after"), 1, 1000000): return failed("保底次数无效")
		if not pity.get("group", pool.id) is String or str(pity.get("group", pool.id)).strip_edges().is_empty(): return failed("保底分组无效")
		if guarantee and eligible(eligible(entries, pity), guarantee).is_empty(): return failed("十连与累计保底无法同时满足")
	var allowed = []
	for n in choices: allowed.append(int(n))
	return {"ok": true, "id": pool.id, "name": str(pool.get("name", pool.id)), "entries": entries,
		"pity": pity, "ten": guarantee, "group": pity.get("group", pool.id), "choices": allowed,
		"cost": pool.get("cost", {}), "charge": pool.get("charge_currency", false), "main_save": pool.get("persist_to_main_save", false),
		"test_only": pool.get("test_only", true), "up": featured}

func meets(row, g):
	return not g.is_empty() and row.rarity >= g.min_rarity and (not g.get("featured_only", false) or row.featured)

func eligible(entries, g):
	if not g: return entries
	var valid = []
	for row in entries:
		if meets(row, g): valid.append(row)
	return valid

func pick(rows):
	var total = 0.0
	for row in rows: total += row.weight
	var target = rng.randf() * total
	for row in rows:
		target -= row.weight
		if target < 0.0: return row
	return rows[-1]

func plan(pool, count, streak):
	if not pool.ok: return pool
	if count not in pool.choices: return failed("这个卡池不支持本次召唤数量")
	var sequence = []
	var ten_met = false
	for i in count:
		var force_pity = not pool.pity.is_empty() and streak + 1 >= int(pool.pity.after)
		var force_ten = count == 10 and i == 9 and not ten_met and not pool.ten.is_empty()
		var options = pool.entries
		if force_pity: options = eligible(options, pool.pity)
		if force_ten: options = eligible(options, pool.ten)
		if options.is_empty(): return failed("没有满足保底条件的从者")
		var chosen = pick(options)
		if pool.pity: streak = 0 if meets(chosen, pool.pity) else streak + 1
		if meets(chosen, pool.ten): ten_met = true
		sequence.append({"id": chosen.id, "stars": chosen.rarity, "featured": chosen.featured, "guaranteed": force_pity or force_ten})
	return {"ok": true, "items": sequence, "streak": streak}
