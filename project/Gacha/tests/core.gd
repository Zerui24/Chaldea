extends RefCounted

const Service = preload("res://Gacha/scripts/service.gd")
const Catalog = preload("res://Gacha/scripts/catalog.gd")
const Ledger = preload("res://Gacha/scripts/ledger.gd")
const Roller = preload("res://Gacha/scripts/roller.gd")
const Sequence = preload("res://Gacha/scripts/sequence.gd")
const EXAMPLE = "0290_04"
const ART = "cards/0290/04_full.png"
var failures = []
var checks = 0
var sandbox_path = ""

class RefuseGrant extends Ledger:
	var reject = true
	func grant(snapshot, item):
		if reject and snapshot.inventory.get(item.id, 0) == 4: return "QA: grant refused"
		return super.grant(snapshot, item)

func check(passed, label):
	checks += 1
	if not passed:
		failures.append(label)
		print("FAILED ", label)

func run(args):
	if "--qa-summon-core" not in args: return false
	sandbox_path = "user://qa-summon-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var model = Service.new(null, 24, sandbox_path)
	model.rescan()
	pairs(model.library)
	var empty = Service.new(null, 182, sandbox_path)
	check(empty.toggle_display() and empty.ledger.data.visible and empty.session_home.is_empty(), "switch before collecting a card")
	check(empty.draw(1, 1).ok and empty.session_home.size() == 1 and empty.session_home[0].id == EXAMPLE, "first servant fills empty home")
	check(empty.toggle_display() and not empty.ledger.data.visible and not empty.session_home and empty.ledger.data.home.size() == 1, "hide without erasing slots")
	check(empty.toggle_display() and empty.session_home[0].id == EXAMPLE, "switch back to servant")
	transactions(model)
	weights(model.library)
	storage()
	if "--zip-test" in args:
		var folder = args[args.find("--zip-test") + 1]
		big_packs("" if folder == "auto" else folder)
	print("SUMMON CORE ", OS.get_name(), " checks=", checks, " failures=", failures)
	return failures.is_empty()

func pairs(lib):
	check(lib.ids == [EXAMPLE] and lib.records.size() == 477, "offline roster")
	var example = lib.cards[EXAMPLE]
	check(example.art == ART and example.ascension == 4 and example.servant_id == 104500, "No.290 sample")
	check(example.frame == "frames/Saber_4.png" and example.back == "backs/Gold_Saber.png", "layered saber")
	check(example.layout.art_offset == [0.0, 26.0] and example.layout.art_size == [512.0, 724.0], "original layout")
	check(lib.index.problems.is_empty(), "no missing sample")
	check(lib.resolve_id("104500") == EXAMPLE and lib.resolve_id(104500.0) == EXAMPLE, "number vs ID")
	for sid in lib.records:
		var entry = lib.records[sid]
		var pair = lib.resolve(entry)
		check(lib.has_resource(pair.frame), "frame " + str(sid))
		check(lib.has_resource(pair.back), "back " + str(sid))
		check(lib.by_number[entry.collection_no] == sid, "ID mapping " + str(sid))
	for n in Catalog.SPECIAL:
		var raw = lib.records[lib.by_number[n]].duplicate()
		raw.erase("back")
		check(lib.resolve(raw).back == "backs/" + Catalog.SPECIAL[n] + ".png", "special " + str(n))
	check(lib.resolve({"rarity": 3, "class": "SHIELDER"}).back == "backs/Gold_Shielder.png", "shield")
	check(lib.resolve({"rarity": 2, "class": "Saber"}).back == "backs/Copper_Saber.png", "copper")
	check(lib.resolve({"rarity": 3, "class": "Lancer"}).back == "backs/Silver_Lancer.png", "silver")
	check(lib.resolve({"rarity": 0, "class": "Avenger"}).frame == "frames/Avenger_0.png", "zero frame")
	check(lib.resolve({"rarity": 5, "class": "AlterEgo", "back": "manual.png"}).back == "manual.png", "explicit override")
	var files = {"100100_6.png": [100100, 6], "nested/001_4.webp": [800100, 4], "104500b@2.png": [104500, 4], "290/04_full.png": [104500, 4], "folder/0290_4_full.png": [104500, 4], "100100/3.jpg": [100100, 3], "x.png": []}
	for f in files: check(lib.index.identify(f, lib.by_number) == files[f], "filename " + f)
	check(not lib.local_ref("../escape.png") and not lib.local_ref("res://icon.png"), "relative references")
	check(not lib.validate_entry({"id": "x", "class": "Saber", "name_zh": "QA", "rarity": 4, "layout": {"art_size": [0, 11]}}), "invalid layout")

func transactions(model):
	var single = model.draw(1, model.ticket())
	check(single.ok and single.items.size() == 1 and single.items[0].first, "single")
	var ten = model.draw(10, model.ticket())
	check(ten.ok and ten.items.size() == 10 and ten.items[9].number == 11, "ten")
	check(model.draw(10, 2) == ten and model.ledger.data.serial == 2, "same ticket")
	check(not model.draw(1, 2).ok and not model.draw(1, 1).ok and not model.draw(2, 3).ok, "invalid requests")
	model.busy = true
	check(not model.draw(1, 3).ok, "reentry")
	model.busy = false
	var clip = Sequence.new()
	clip.start(ten)
	for i in 2010:
		if not clip.active: break
		clip.tick(1.0 / 60.0)
	check(not clip.active and clip.index == 9 and clip.current == ten, "uninterrupted reveal")
	clip.start(ten)
	clip.advance()
	clip.finish()
	check(clip.current == ten and model.ledger.data.inventory[EXAMPLE] == 11, "skip has no side effects")
	ten.items.clear()
	check(model.ledger.data.history[0].items.size() == 10, "immutable receipt")
	for i in 3: check(model.place(EXAMPLE, 4, i), "copy in slot " + str(i))
	check(model.promote(2) and model.session_home.size() == 3, "promote")
	check(not model.set_home(model.session_home + model.session_home), "fourth slot rejected")
	check(model.display_mode(false) and not model.session_home and model.ledger.data.home.size() == 3, "preserve arrangement")
	check(model.display_mode(true, true) and model.session_home.size() == 1, "random without duplicates")
	for i in 62: model.draw(1, model.ticket())
	check(model.ledger.data.history.size() == 60 and model.ledger.data.serial == 64, "bounded history")
	var mock = RefuseGrant.new()
	var retry = Service.new(mock, 12, sandbox_path)
	retry.rescan()
	var before = retry.roller.rng.state
	check(not retry.draw(10, 1).ok and retry.roller.rng.state == before and mock.data == Ledger.fresh(), "grant rollback")
	mock.reject = false
	mock.read_only = true
	check(not retry.draw(10, 1).ok and retry.roller.rng.state == before and mock.data == Ledger.fresh(), "commit rollback")
	mock.read_only = false
	retry.plans[0].charge = true
	check(not retry.draw(1, 1).ok and mock.data == Ledger.fresh(), "charged pool blocked")
	retry.plans[0].charge = false
	retry.plans[0].main_save = true
	check(not retry.draw(1, 1).ok and mock.data == Ledger.fresh(), "main wallet blocked")
	retry.plans[0].main_save = false
	check(retry.draw(10, 1).ok and mock.data.inventory[EXAMPLE] == 10, "retry")
	retry.library.cards[EXAMPLE].stages = [1, 2, 3, 4, 5, 6]
	check(retry.place(EXAMPLE, 6, 0) and retry.stage_for(EXAMPLE) == 6, "home honors sixth face")
	retry.ledger.data.inventory[EXAMPLE] = 1
	check(retry.place(EXAMPLE, 3, 1) and retry.session_home.size() == 1 and retry.session_home[0].stage == 3, "replace art on a single owned copy")

func weights(lib):
	for sid in [100100, 100200, 800100]: lib.register_card(sid, {4: ART})
	var rng = Roller.new(461)
	var config = JSON.parse_string("{\"id\":\"qa\",\"entries\":[{\"servant_id\":100100,\"weight\":1},{\"servant_id\":100200,\"weight\":1},{\"servant_id\":800100,\"weight\":1},{\"card_id\":\"0290_04\",\"weight\":1}],\"up\":{\"100200\":3},\"rarity_weights\":{\"3\":60,\"4\":30,\"5\":10}}")
	var plan = rng.prepare(config, lib)
	check(plan.ok, "rarity plan")
	if not plan.ok: return
	var target = [0.1, 0.225, 0.6, 0.075]
	for i in 4: check(is_equal_approx(plan.entries[i].probability, target[i]), "rarity/UP " + str(i))
	var tally = {}
	for i in 10000:
		var key = rng.pick(plan.entries).id
		tally[key] = tally.get(key, 0) + 1
	for i in 4: check(absf(tally.get(plan.entries[i].id, 0) / 10000.0 - target[i]) < 0.02, "seeded sample " + str(i))
	var invalids = [{"entries": []}, {"entries": [{"card_id": "?"}]}, {"entries": [{"card_id": EXAMPLE, "weight": 0}]},
		{"entries": [config.entries[0], config.entries[0]]}, {"up": {"100200": -1}}, {"draw_counts": [11]},
		{"rarity_weights": {"2": 11}}, {"pity": {"after": 0, "min_rarity": 4}}, {"pity": {"after": 6, "min_rarity": 5, "featured_only": true}},
		{"charge_currency": "no"}, {"draw_with_replacement": false}, {"ten_guarantee": {"min_rarity": 6}}]
	for invalid in invalids:
		var bad = config.duplicate(true)
		bad.merge(invalid, true)
		check(not rng.prepare(bad, lib).ok, "invalid pool " + str(invalid.keys()))
	config.rarity_weights = {"3": 10000000000.0, "4": 1, "5": 1}
	config.pity = {"after": 6, "min_rarity": 4, "featured_only": true, "group": "shared"}
	config.ten_guarantee = {"min_rarity": 4}
	var with_pity = rng.prepare(config, lib)
	var hit = rng.plan(with_pity, 10, 0)
	check(hit.items[5].guaranteed and hit.items[5].featured and hit.streak == 4, "pity and reset")
	var another = config.duplicate(true)
	another.id = "second"
	var shared = rng.prepare(another, lib)
	var gateway = Service.new(null, 334, sandbox_path)
	gateway.library = lib
	gateway.plans = [with_pity, shared]
	gateway.scanned = true
	check(gateway.draw(10, 1).ok and gateway.ledger.data.pity.shared == 4, "stored pity")
	gateway.choice = 1
	check(gateway.draw(1, 2).ok and gateway.draw(1, 3).items[0].guaranteed and gateway.ledger.data.pity.shared == 0, "shared across pools")
	another.erase("pity")
	var ten = rng.plan(rng.prepare(another, lib), 10, 0)
	check(ten.items[9].guaranteed and ten.items[9].stars >= 4, "ten floor")

func storage():
	var path = sandbox_path + ".json"
	if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak"):
		check(false, "unexpected existing QA ledger")
		return
	var game = Service.new(Ledger.new(path), 11, sandbox_path)
	game.rescan()
	check(game.draw(10, 1).ok and game.draw(1, 2).ok and game.draw(1, 3).ok, "three disk batches")
	check(game.place(EXAMPLE, 4, 0) and game.place(EXAMPLE, 4, 1), "disk home")
	var next = Service.new(Ledger.new(path), 12, sandbox_path)
	next.rescan()
	check(next.ticket() == 4 and next.session_home.size() == 2 and next.ledger.data.inventory.get(EXAMPLE) == 12, "restart")
	var historic = next.draw(1, 3)
	check(historic.ok and historic.items[0].number == 12 and next.ticket() == 4, "retry on restart")
	check(FileAccess.file_exists(path + ".bak"), "backup present")
	var f = FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string("{}")
		f.close()
		var recover = Ledger.new(path)
		check(recover.warning != "" and not recover.read_only and recover.data.serial == 3, "restore prior valid file")
		check(recover.patch({"visible": false}) and Ledger.new(path).data.serial == 3, "save after restore")
		var broken = recover.data.duplicate(true)
		broken.history.front().items[0].erase("stage")
		check(not recover.commit(broken) and Ledger.new(path).data.serial == 3, "bad history blocked")
	for suffix in ["", ".bak"]:
		f = FileAccess.open(path + suffix, FileAccess.WRITE)
		if f:
			f.store_string("{}")
			f.close()
	var protected = Ledger.new(path)
	check(protected.read_only and not protected.commit(Ledger.fresh()), "protect damaged originals")
	for suffix in ["", ".bak", ".new"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(path + suffix)

func big_packs(folder):
	var service = Service.new(null, 1, folder)
	var memory = OS.get_static_memory_usage()
	var when = Time.get_ticks_msec()
	service.rescan()
	var lib = service.library
	print("ZIP BENCH time_ms=", Time.get_ticks_msec() - when, " memory_delta=", OS.get_static_memory_usage() - memory, " archives=", lib.index.paths.size(), " files=", lib.index.files_seen, " groups=", lib.group_count, " reads=", lib.index.reads)
	check(lib.index.paths.size() == 2 and lib.index.files_seen == 2002 and lib.index.reads == 0, "ZIP directory scan")
	check(lib.group_count == 477 and lib.ids.size() == 477 and lib.image_count == 2002 and lib.index.problems.is_empty(), "all registered")
	if lib.ids.size() != 477: return
	check(service.pool().id == "local_all" and service.pool().entries.size() == 477, "auto-select local pool")
	check(lib.cards.svt_100100.stages == [1, 2, 3, 4, 5, 6] and lib.cards.svt_100100.ascension == 4, "keep six")
	for id in lib.ids.slice(0, 21):
		var pic = lib.texture(lib.cards[id].art)
		check(pic and pic.get_size() == Vector2(512, 724), "decoded " + id)
	check(lib.cache.size() == Catalog.MAX_CACHE, "LRU is bounded")
	var reads = lib.index.reads
	lib.texture(lib.cards[lib.ids[20]].art)
	check(reads == lib.index.reads, "cache hit")
	check(service.draw(10, 1).ok and service.collected().size() >= 7, "batch from ZIP")
	service.rescan()
	check(service.pool().id == "local_all" and service.collected().size() >= 7, "stable after rescan")
	lib.index.clear()
