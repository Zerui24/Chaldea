extends RefCounted

const HISTORY_LIMIT = 60
const LOCAL_PATH = "user://servant-simulator-041.json"
var path = ""
var data = {}
var warning = ""
var read_only = false

static func fresh():
	return {"schema": 1, "serial": 0, "pity": {}, "inventory": {}, "history": [], "files": [],
		"home": [], "visible": false, "random": false, "last_pool": "", "balance": {}, "stages": {}}

func _init(save_path = ""):
	path = save_path
	data = fresh()
	if not path: return
	var found = false
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate): continue
		found = true
		var loaded = load_snapshot(candidate)
		if not loaded.is_empty():
			data = loaded
			if candidate != path: warning = "召唤记录已从备份恢复"
			return
	if found:
		read_only = true
		warning = "召唤记录损坏，已保护原文件。请先检查模拟器存档。"

static func integer(x):
	return (x is int or x is float) and x >= 0 and x < 9007199254740991 and x == floor(x)

func load_snapshot(file):
	var f = FileAccess.open(file, FileAccess.READ)
	if not f or f.get_length() > 16 * 1024 * 1024: return {}
	var value = JSON.parse_string(f.get_as_text())
	if not value is Dictionary or value.get("schema") != 1 or not integer(value.get("serial")): return {}
	for key in ["pity", "inventory", "balance", "stages"]:
		if not value.get(key) is Dictionary: return {}
		for v in value[key].values():
			if not integer(v): return {}
	if not value.get("visible") is bool or not value.get("random") is bool or not value.get("last_pool") is String: return {}
	if not value.get("home") is Array or value.home.size() > 3 or not value.get("files") is Array: return {}
	for file_path in value.files:
		if not file_path is String or file_path.get_extension().to_lower() != "zip": return {}
	for row in value.home:
		if not row is Dictionary or not row.get("id") is String or not integer(row.get("stage")): return {}
	if not value.get("history") is Array or value.history.size() > HISTORY_LIMIT: return {}
	for batch in value.history:
		if not batch is Dictionary or not integer(batch.get("serial")) or not batch.get("pool") is String or not batch.get("items") is Array or not batch.get("name") is String: return {}
		if batch.get("ok") != true or not batch.get("time", "") is String or batch.items.size() not in [1, 10]: return {}
		for item in batch.items:
			if not item is Dictionary or not integer(item.get("stage")) or not item.get("id") is String or not item.get("first") is bool or not integer(item.get("number")) or not integer(item.get("stars")): return {}
			if item.stars > 5 or item.number < 1 or item.stage > 9999: return {}
			item.stars = int(item.stars)
			item.stage = int(item.stage)
	if value.history and value.history[0].serial != value.serial: return {}
	return value

func debit(snapshot, pool, count):
	if pool.charge or pool.main_save: return "当前仅开放免费模拟，付费或正式存档卡池暂未连接"
	return ""

func grant(snapshot, item):
	var n = int(snapshot.inventory.get(item.id, 0))
	item.first = n == 0
	item.number = n + 1
	snapshot.inventory[item.id] = n + 1
	return ""

func commit(next):
	if read_only: return false
	if path:
		var temp = path + ".new"
		var f = FileAccess.open(temp, FileAccess.WRITE)
		if not f: return false
		f.store_string(JSON.stringify(next))
		f.flush()
		var ok = f.get_error() == OK
		f.close()
		if not ok or load_snapshot(temp).is_empty(): return false
		var exists = FileAccess.file_exists(path)
		if exists and not load_snapshot(path).is_empty():
			if DirAccess.rename_absolute(path, path + ".bak") != OK: return false
		if DirAccess.rename_absolute(temp, path) != OK:
			if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
				DirAccess.copy_absolute(path + ".bak", path)
			return false
	data = next
	return true

func patch(fields):
	var next = data.duplicate(true)
	next.merge(fields, true)
	return commit(next)
