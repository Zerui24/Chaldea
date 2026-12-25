extends RefCounted

const ProfileData = preload("res://system/profile.gd")
const DisplayFont = preload("res://display.otf")

static func audit(check: Callable):
	check.call(Lib.essences.size() == 88 and Lib.essence_by_id.size() == 88, "unique catalog ids")
	var seen = {}
	for item in Lib.essences:
		var key = "essences/" + item.id + ".png"
		var title_ok = not item.name.is_empty() and not item.name in seen
		for i in item.name.length():
			title_ok = title_ok and DisplayFont.has_char(item.name.unicode_at(i))
		check.call(title_ok and item.rarity == 2 and item.stars == 5 and item.id not in Lib.by_id, "unique five-star title " + item.id)
		seen[item.name] = true
		var image = Image.new()
		var ok = Lib.paths.get(key) == "essences" and image.load_png_from_buffer(Lib.bytes(key)) == OK
		check.call(ok and image.get_size() in [Vector2i(300, 513), Vector2i(351, 600)], "built-in original " + item.id)
	for item in Lib.items:
		check.call(Lib.collectible(item.id) == null, "retired album entry " + item.id)
	var sample = ProfileData.new()
	var path = "user://qa-foil-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var source = path + "-036.json"
	sample.progress_path = path + "-039.json"
	var old = sample.blank()
	old.schema = 36
	old.levels.resize(9)
	old.parts = 3
	old.owned = [0, 1, 2]
	old.stones = [0]
	old.nodes = ["0/0"]
	old.materials = {"proof": 13, "dust": 4}
	old.qp = 26800
	old.cups = 2
	old.unlocked = ["first", "draw"]
	old.claimed = ["first"]
	old.collection = {"oath": 12, "ward": 1}
	sample.write_file(source, old)
	var original = FileAccess.get_sha256(source)
	sample.load_or_inherit([source])
	var expected = old.duplicate(true)
	expected.schema = 41
	expected.levels.append_array([0, 0, 0, 0, 0, 0])
	expected.owned.append(5)
	expected.collection = {}
	expected.topups = ["first"]
	check.call(sample.account == expected and FileAccess.file_exists(sample.progress_path), "v36 inherited outside the retired album")
	sample.rng.seed = 12345
	var id = sample.recruit_card()
	sample.rng.seed = 12345
	check.call(id in Lib.essence_by_id and sample.recruit_card() == id, "duplicate uses its stable id")
	check.call(sample.recruit_card() == "" and sample.account.cups == 0 and sample.account.collection.get(id) == 2, "no draw without a cup")
	var saved = sample.account.duplicate(true)
	sample.account = sample.blank()
	sample.load_or_inherit([source])
	check.call(sample.account == saved and FileAccess.get_sha256(source) == original, "reload without touching earlier progress")
	sample.toggle_test()
	check.call(sample.account.collection.size() == 88 and sample.account.collection.get(id) == 2, "test unlock includes every print")
	sample.toggle_test()
	check.call(sample.account == saved, "test unlock restores real inventory")
	var actual = sample.progress_path
	sample.free()
	for f in [source, actual, actual + ".bak", actual + ".tmp"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
