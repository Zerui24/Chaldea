extends RefCounted
const Catalog = preload("res://Gacha/scripts/catalog.gd")
const Roller = preload("res://Gacha/scripts/roller.gd")
const Ledger = preload("res://Gacha/scripts/ledger.gd")
var library = Catalog.new()
var ledger
var roller
var plans = []
var choice = 0
var busy = false
var scanned = false
var root = ""
var session_home = []
var parked_home = []
var session_rng = RandomNumberGenerator.new()
var demo_only = false

func _init(storage = null, seed_value = -1, folder = ""):
	ledger = storage if storage else Ledger.new()
	root = folder
	roller = Roller.new(seed_value)
	session_rng.randomize()

static func open_saved(memory = false):
	return Ledger.new("" if memory else Ledger.LOCAL_PATH)

func rescan():
	if busy: return
	library.refresh(root, ledger.data.files)
	plans.clear()
	choice = 0
	for i in library.pools.size():
		var config = library.pools[i]
		var p = roller.prepare(config, library)
		plans.append(p)
		if not p.ok: library.index.report("卡池配置　" + p.error)
		if p.ok and p.id == ledger.data.last_pool: choice = i
	if library.group_count and choice > 0 and plans[choice].get("id", "") == "test_0290": choice = 0
	if not plans[choice].ok:
		for i in plans.size():
			if plans[i].ok:
				choice = i
				break
	scanned = true
	update_home()

func pool():
	if not scanned: rescan()
	return plans[choice]

func ticket(): return int(ledger.data.serial) + 1

func draw(count, serial):
	if busy: return Roller.failed("上一批召唤尚未结算")
	if not scanned: rescan()
	if serial != ticket():
		if serial == ticket() - 1 and ledger.data.history:
			var saved = ledger.data.history[0]
			if saved.pool == pool().get("id") and saved.items.size() == count: return saved.duplicate(true)
		return Roller.failed("这次请求已经结束")
	busy = true
	var state = roller.rng.state
	var reply = settle(pool(), count, serial)
	if not reply.ok: roller.rng.state = state
	busy = false
	return reply

func settle(plan, count, serial):
	if not plan.ok: return plan
	if count not in [1, 10] or count not in plan.choices: return Roller.failed("召唤次数无效")
	var next = ledger.data.duplicate(true)
	var refusal = ledger.debit(next, plan, count)
	if refusal: return Roller.failed(refusal)
	var rolled = roller.plan(plan, count, int(next.pity.get(plan.group, 0)))
	if not rolled.ok: return rolled
	for item in rolled.items:
		var card = library.cards[item.id]
		item.stage = int(card.ascension)
		var denied = ledger.grant(next, item)
		if denied: return Roller.failed(denied)
	if next.visible and not next.home and not next.random:
		var first = rolled.items[0]
		next.home = [{"id": first.id, "stage": first.stage}]
	if plan.pity: next.pity[plan.group] = rolled.streak
	next.serial = serial
	next.last_pool = plan.id
	var batch = {"ok": true, "serial": serial, "pool": plan.id, "name": plan.name, "items": rolled.items, "time": Time.get_datetime_string_from_system(false, true)}
	next.history.push_front(batch)
	if next.history.size() > Ledger.HISTORY_LIMIT: next.history.pop_back()
	if not ledger.commit(next): return Roller.failed("未能保存本批召唤，已撤销结算")
	if next.visible and not session_home: update_home()
	return batch.duplicate(true)

func collected():
	var ids = []
	for id in library.ids:
		if ledger.data.inventory.get(id, 0) > 0: ids.append(id)
	return ids

func stage_for(id):
	if not library.cards.has(id): return 0
	var c = library.cards[id]
	var s = int(ledger.data.stages.get(id, c.ascension))
	return s if s in c.stages else c.ascension

func update_home():
	session_home = []
	if not ledger.data.visible: return
	if ledger.data.random:
		var owned = collected()
		for i in mini(3, owned.size()):
			var id = owned.pop_at(session_rng.randi_range(0, owned.size() - 1))
			session_home.append({"id": id, "stage": stage_for(id)})
	else:
		for row in ledger.data.home:
			if not library.cards.has(row.id) or ledger.data.inventory.get(row.id, 0) < 1: continue
			var card = library.cards[row.id]
			session_home.append({"id": row.id, "stage": int(row.stage) if int(row.stage) in card.stages else card.ascension})

func place(id, stage, slot):
	if not library.cards.has(id) or ledger.data.inventory.get(id, 0) < 1 or int(stage) not in library.cards[id].stages or slot < 0 or slot >= 3: return false
	var items = ledger.data.home.duplicate(true)
	var row = {"id": id, "stage": int(stage)}
	var found = -1
	for i in items.size():
		if items[i].id == id and int(items[i].stage) == int(stage): found = i
	slot = mini(slot, items.size())
	var count = 0
	for row_item in items:
		if row_item.id == id: count += 1
	if count >= int(ledger.data.inventory.get(id, 0)):
		if slot < items.size() and items[slot].id == id: found = slot
		if found < 0:
			for i in items.size():
				if items[i].id == id:
					found = i
					break
		items.remove_at(found)
		items.insert(mini(slot, items.size()), row)
	elif slot == items.size(): items.append(row)
	else: items[slot] = row
	return set_home(items, row)

func set_home(rows, preferred = null):
	if rows.size() > 3: return false
	var counts = {}
	for r in rows:
		if not r is Dictionary or not r.get("id") is String or not Ledger.integer(r.get("stage")): return false
		counts[r.id] = counts.get(r.id, 0) + 1
		if counts[r.id] > ledger.data.inventory.get(r.id, 0): return false
	var fields = {"home": rows.duplicate(true), "random": false, "visible": not rows.is_empty()}
	if preferred:
		fields.stages = ledger.data.stages.duplicate()
		fields.stages[preferred.id] = int(preferred.stage)
	if not ledger.patch(fields): return false
	update_home()
	return true

func display_mode(on, random = false):
	if on and (not collected() or (not random and not ledger.data.home)): return false
	if not ledger.patch({"visible": on, "random": random if on else ledger.data.random}): return false
	update_home()
	return true

func toggle_display():
	if ledger.data.visible:
		parked_home = session_home.duplicate(true)
		return display_mode(false)
	if not scanned: rescan()
	var changes = {"visible": true}
	if not ledger.data.home and not ledger.data.random:
		var row = first_display()
		if row: changes.home = [row]
	if not ledger.patch(changes): return false
	update_home()
	if ledger.data.random and parked_home.size() == session_home.size() and parked_home:
		var fits = true
		for item in parked_home:
			if not library.cards.has(item.id) or not ledger.data.inventory.get(item.id, 0) or not int(item.stage) in library.cards[item.id].stages:
				fits = false
		if fits: session_home = parked_home.duplicate(true)
	return true

func first_display():
	for receipt in ledger.data.history:
		for item in receipt.items:
			if library.cards.has(item.id) and ledger.data.inventory.get(item.id, 0) > 0:
				return {"id": item.id, "stage": stage_for(item.id)}
	var ids = collected()
	if ids: return {"id": ids[0], "stage": stage_for(ids[0])}
	return {}

func promote(slot):
	if slot < 1 or slot >= session_home.size(): return false
	var front = session_home[0]
	var other = session_home[slot]
	if ledger.data.random:
		session_home[0] = other
		session_home[slot] = front
		return true
	var full = ledger.data.home.duplicate(true)
	var positions = []
	for i in full.size():
		if library.cards.has(full[i].id) and ledger.data.inventory.get(full[i].id, 0) > 0: positions.append(i)
	if positions.size() <= slot: return false
	var tmp = full[positions[0]]
	full[positions[0]] = full[positions[slot]]
	full[positions[slot]] = tmp
	return set_home(full)
