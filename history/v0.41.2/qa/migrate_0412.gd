extends RefCounted

static func audit(check: Callable):
	var sample = preload("res://system/profile.gd").new()
	var root = "user://qa-0412-%d-%d/" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path = ProjectSettings.globalize_path(root)
	if DirAccess.make_dir_absolute(path) != OK:
		check.call(false, "create migration sandbox")
		sample.free()
		return
	var prior = root + "progress-040.json"
	var next = root + "progress-041.json"
	sample.progress_path = next
	var d = sample.blank()
	d.schema = 40
	d.levels = [7, 4, 1, 3, 2, 3, 5, 4, 2]
	d.qp = 15022
	d.cups = 119
	d.parts = 3
	d.owned = [5, 1, 0, 8, 7]
	d.stones = [8, 1]
	d.nodes = [sample.Catalog.node_key(1, 0)]
	d.collection = {"ce5_009": 2, "ce5_081": 1, "ce5_048": 3}
	d.showcase = ["ce5_048", "ce5_009", "ce5_081"]
	d.auto_show = false
	d.materials = {"proof": 90, "fang": 7}
	d.unlocked = [sample.Catalog.ACHIEVEMENTS[0][0]]
	d.claimed = d.unlocked.duplicate()
	check.call(sample.write_file(prior, d), "create previous profile")
	var old_text = FileAccess.get_file_as_string(prior)
	sample.load_or_inherit([prior])
	check.call(sample.account.schema == 41 and sample.account.levels == d.levels + [0, 0, 0, 0, 0, 0], "disk upgrade has 15 slots")
	for field in ["cups", "qp", "owned", "parts", "stones", "nodes", "materials", "showcase", "collection", "claimed", "unlocked"]:
		check.call(sample.account[field] == d[field], "retain " + field)
	check.call(sample.purchase(9) and sample.purchase(14), "purchase new upgrades after migration")
	var expected = sample.account.duplicate(true)
	sample.account = sample.blank()
	sample.load_or_inherit([prior])
	check.call(sample.account == expected, "restart loads 041 instead of remigrating")
	check.call(sample.read_data(next + ".bak").levels[9] == 1, "progress backup contains healing")
	sample.write_file(next, {"schema": 41})
	sample.account = sample.blank()
	sample.load_or_inherit([prior])
	check.call(sample.account.levels[9] == 1 and sample.account.levels[14] == 0, "damaged new save recovers from fresh backup")
	check.call(FileAccess.get_file_as_string(prior) == old_text, "prior save byte-identical after migration, upgrades and recovery")
	sample.free()
	for file in [prior, next, next + ".bak", next + ".tmp"]:
		if FileAccess.file_exists(file): DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	DirAccess.remove_absolute(path)
