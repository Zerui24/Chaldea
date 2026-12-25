extends "res://qa/expansion.gd"
const Catalog = preload("res://system/catalog.gd")

func test(root, args):
	app = root
	shots = "--capture" in args
	verify(Profile.no_save, "isolated game profile")
	if "--qa-icons" in args:
		verify("bone" in Lib.mats.icons and "gear" in Lib.mats.icons, "replacement by name and stable ID")
		verify("scarab" not in Lib.mats.icons, "no image uses built-in artwork")
		print("ICON OVERRIDE ", OS.get_name(), " checks=", total, " failures=", fails)
		app.exit_game(1 if fails else 0)
		return
	Profile.account = Profile.blank()
	Profile.account.owned = [5, 0, 1, 2, 3]
	app.hero = 0
	await frame()
	await tap("bench", "bench", "35-lock")
	verify(app.ui.labels.get("strengthen", Rect2()).size == app.ui.labels.get("materials", Rect2()).size, "full-size workshop entry")
	await tap("strengthen", "talents", "35-before")
	app.dispatch("train_hero/4")
	verify(app.menu.stone_id == 0 and not app.ui.labels.has("train_hero/4"), "locked tree is hidden")
	verify(not app.ui.labels.has("learn") and not app.ui.labels.has("stone"), "locked preview")
	await tap("node/5", "talents")
	await tap("materials/medal", "materials")
	verify(app.menu.material == "medal", "open specific missing item")
	await tap("farm/6", "materials")
	await tap("back", "talents")
	verify(app.menu.node == 5 and app.menu.stone_id == 0, "retain node after looking up a cost")
	await tap("train_hero/1", "talents", "35-okita")
	await tap("train_hero/2", "talents", "35-emiya")
	await tap("train_hero/3", "talents", "35-other")
	verify(app.menu.node == 0 and app.menu.stone_id == 3, "switch talents")
	await tap("back", "bench")
	await tap("back", "home")
	await tap("records", "records")
	await tap("bestiary", "bestiary")
	await tap("enemy/1", "bestiary", "35-bones")
	await tap("materials/bone", "materials", "35-bone-stock")
	await tap("back", "bestiary")
	verify(app.enemy == 1, "retain selected enemy")
	var archive_id = Lib.mats.examples.grease[0]
	app.select_enemy(archive_id)
	app.scroll_to(app.ui.scroll_max)
	await frame("35-enemy")
	await tap("materials/grease", "materials", "35-grease-stock")
	await tap("back", "bestiary")
	verify(app.enemy == archive_id and app.scroll > 0, "retain late archive selection and scroll")
	await tap("back", "records")
	await tap("back", "home")
	await tap("bench", "bench")
	Profile.account.parts = 3
	Profile.account.qp = 1200
	for id in Lib.mats.items:
		if id != "scale": Profile.grant(id, 3 + int(Lib.mats.items[id].grade) * 2)
	for j in [0, 2]:
		for id in Catalog.cost(0, j): Profile.grant(id, Catalog.cost(0, j)[id])
	Profile.grant("proof", 25)
	for id in Catalog.cost(0, 4):
		if id != "scale": Profile.grant(id, Catalog.cost(0, 4)[id])
	Profile.account.owned = [5, 0, 1, 2, 3, 4]
	await frame("35-bench")
	await tap("strengthen", "talents")
	await tap("vinci", "vinci", "35-vinci")
	await tap("stone", "talents")
	app.note = ""
	await tap("learn", "talents")
	verify(Profile.learned(0, 0) and Profile.stock("proof") == 28, "paid exact initial recipe")
	await tap("node/2", "talents")
	await tap("learn", "talents")
	await tap("node/4", "talents")
	app.note = ""
	verify(not app.ui.labels.has("formula/1") and not app.ui.labels.has("learn"), "fixed costs and no early purchase")
	await frame("35-missing")
	await tap("lack/scale", "materials", "35-locator")
	verify(app.menu.material == "scale" and Profile.stock("scale") == 0, "first shortage")
	for key in Lib.mats.items:
		await tap("materials/" + key, "materials")
		verify(app.menu.material == key, "select " + key)
	await tap("materials/feather", "materials", "35-feather")
	await tap("materials/root", "materials", "35-root")
	await tap("materials/lamp", "materials", "35-pending")
	verify(not app.ui.labels.has("farm/6"), "pending material has no farm link")
	await tap("materials/dust", "materials", "35-dust")
	await tap("materials/proof", "materials", "35-stock")
	await tap("tree_return", "talents")
	verify(app.menu.node == 4, "return from inventory")
	Profile.grant("scale", 2)
	await frame("35-tree")
	await tap("learn", "talents")
	verify(Profile.learned(0, 4) and Profile.stock("scale") == 1, "spent exact gold amount")
	for id in Lib.mats.items: Profile.grant(id, 1200)
	for j in [1, 3, 5]:
		await tap("node/" + str(j), "talents")
		await tap("learn", "talents")
	app.note = ""
	await frame("35-lit")
	verify(Profile.learned(0, 5), "both talent branches converge")
	Profile.account.stones.append(1)
	await tap("train_hero/1", "talents")
	await tap("materials/seed", "materials")
	await tap("tree_return", "talents")
	verify(app.menu.node == 0 and app.menu.stone_id == 1, "retain fixed node across lookup")
	var stock = Profile.account.materials.duplicate()
	for id in Catalog.cost(1, 0): stock[id] -= Catalog.cost(1, 0)[id]
	await tap("learn", "talents")
	verify(Profile.account.materials == stock and Profile.learned(1, 0), "spend only the fixed list")
	await tap("node/4", "talents", "39-three")
	await tap("materials/feather", "materials", "39-rare")
	await tap("tree_return", "talents")
	verify(app.menu.node == 4 and app.menu.stone_id == 1, "third material lookup returns to correct node")
	await tap("train_hero/0", "talents")
	verify(app.menu.stone_id == 0 and not app.ui.labels.has("formula/0"), "fixed list after switching heroes")
	await tap("back", "vinci")
	await tap("back", "bench")
	await tap("materials", "materials")
	await tap("materials/gear", "materials", "35-gears")
	await tap("farm/4", "formation")
	verify(app.menu.chapter == 1 and not app.training, "source selects the middle part")
	await tap("stages", "stages")
	verify(app.menu.chapter == 1, "retain part")
	await tap("start", "battle")
	var s = app.s
	verify(s.part == 1, "combat launched in correct part")
	s.sector = 4
	s.t = 198
	s.entered = 168
	s.enemies.clear()
	s.pots.clear()
	s.heading = 0.0
	for j in 8:
		var e = s.add(0, 0, 15 if j % 3 else 16)
		e.pos = s.p.pos + Vector2.from_angle(j * TAU / 8) * Vector2(385, 196)
		e.face = 1 if e.pos.x < s.p.pos.x else -1
	var sample = s.add(0, 0, 16)
	sample.pos = s.p.pos + Vector2(-134, 42)
	sample.h = 0
	s.collect_dead()
	s.spoils.ground.clear()
	for pos in [Vector2(-119, 20), Vector2(245, -108)]:
		s.spoils.ground.append({"id": "gear", "pos": s.p.pos + pos, "at": s.t - 0.59, "spread": Vector2.ZERO, "pull": false})
	s.spoils.pickup("proof", s.t - 0.8)
	s.spoils.pickup("gear", s.t - 0.55)
	await frame("35-field")
	var before = Profile.stock("gear")
	for j in 90:
		s.t += 1.0 / 60
		s.objects_tick(1.0 / 60)
	verify(s.spoils.bag.get("gear", 0) == 2 and s.spoils.ground.size() == 1 and Profile.stock("gear") == before, "delayed pickup and range")
	s.start_event(3)
	for j in 60:
		s.t += 1.0 / 60
		s.objects_tick(1.0 / 60)
	verify(s.spoils.bag.get("gear", 0) == 3 and not s.spoils.ground, "collect both")
	s.spoils.add("crystal", 3)
	s.spoils.add("fang", 2)
	for id in ["seed", "lantern", "serpent", "feather", "page", "root", "shoe", "tear", "horn", "vial"]: s.spoils.add(id, 17)
	await tap("pause", "battle", "35-pause")
	for id in ["proof", "lantern", "horn"]:
		app.pointer_move(app.ui.material_hits[id].get_center())
		await frame("39-pause-" + id)
		verify(app.ui.material_tip.visible and app.ui.material_tip.item.id == id and app.ui.material_tip.z_index > app.ui.window.z_index, "material hover over list " + id)
	app.pointer_move(Vector2(200, 380))
	await frame()
	verify(not app.ui.material_tip.visible, "hint cleared when leaving")
	await tap("resume", "battle")
	verify(not app.ui.material_tip.visible, "no lingering hint")
	s.finish("retreat")
	await frame("35-results")
	verify(Profile.stock("gear") == before + 3 and Profile.account.runs == 1, "result inventory committed once")
	await tap("bench", "bench")
	await tap("strengthen", "talents")
	await tap("train_hero/4", "talents", "35-nobu")
	await tap("vinci", "vinci")
	verify(app.menu.stone_id == 4, "right stone in shop")
	await tap("back", "bench")
	await tap("back", "home")
	print("MATERIAL FLOW ", OS.get_name(), " checks=", total, " failures=", fails)
	app.exit_game(1 if fails else 0)
