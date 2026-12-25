extends RefCounted

static func audit(check: Callable):
	var sample = preload("res://system/profile.gd").new()
	var path = "user://qa-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	sample.progress_path = path
	var old = {"qp": 15000, "levels": [3, 1, 0, 0, 0, 1, 0, 0, 0], "best": 1073, "runs": 6}
	check.call(sample.restore(old) and sample.account.cups == 0, "restore web JSON from before cups")
	var backup = sample.account.duplicate(true)
	var newdata = old.duplicate(true)
	newdata.cups = 18
	newdata.qp = 78000
	check.call(sample.restore(newdata), "overwrite game progress")
	check.call(sample.normalize(sample.read_data(path + ".bak")) == backup, ".bak contains previous valid profile")
	check.call(sample.normalize(sample.read_data(path)) == sample.normalize(newdata), "new JSON on disk")
	sample.write_file(path, {"levels": []})
	sample.account = sample.blank()
	sample.read_progress()
	check.call(sample.account == backup and sample.warning != "", "recovery when damaged")
	check.call(sample.restore(newdata) and sample.normalize(sample.read_data(path + ".bak")) == backup, "preserve valid backup")
	sample.progress_path = path + ".missing/progress.json"
	check.call(not sample.purchase(0) and sample.account == sample.normalize(newdata), "failed purchase rolls back")
	check.call(sample.refund() == -1 and sample.account == sample.normalize(newdata), "refund rolls back")
	check.call(not sample.restore(old) and sample.account == sample.normalize(newdata), "restore rolls back")
	sample.free()
	for suffix in ["", ".bak", ".tmp"]:
		var item = ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(item): DirAccess.remove_absolute(item)
	print("Disk QA ", OS.get_name(), " completed")
