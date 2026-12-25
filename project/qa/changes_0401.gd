extends RefCounted

const Run = preload("res://battle/run.gd")
const Catalog = preload("res://system/catalog.gd")
const OMIT = {"saber": "", "okita": "katana", "emiya": "twins", "jalter": "banner", "nobu": "gun",
	"mash": "ward", "scathach": "katana", "lancelot": "", "medusa": "twins"}
const HANDS = 200

static func audit(check):
	var old = Profile.account
	selectors(check)
	Profile.account = Profile.blank()
	var global_pool = Lib.groups[0].duplicate()
	for i in Lib.roster.size():
		var h = Lib.roster[i]
		var key = OMIT[h.id]
		var s = Run.new(i, -1, 40100 + i)
		check.call(h.covers == ([key] if key else []) and (not key or global_pool.has(key)), "intrinsic attack " + h.id)
		check.call(not s.gear_slot(key) and s.gear.get(key, 0) == 0 and s.potency.get(key, 0) == 0 and not s.next.has(key), "no duplicate equipment " + h.id)
		check.call(s.bans == Lib.cfg.bans and not s.excluded, "free filter " + h.id)
		for id in global_pool:
			check.call(s.can_offer(id) == (id != key), "selective exclusion " + h.id + "/" + id)
		check.call(s.can_offer(h.weapon) and Lib.groups[1].all(s.can_offer), "main and all passives " + h.id)
		s.cards = s.gear.keys()
		s.cards.erase(key)
		check.call(not s.other_card(), "no refill fallback " + h.id)
		var good = true
		var seen = {}
		for j in HANDS:
			s.xp = s.level_cost()
			s.level_up()
			if key in s.cards or s.cards.size() != 3: good = false
			for id in s.cards: seen[id] = true
		check.call(good and seen.has(h.weapon), "legal natural hands " + h.id)
		s.cards = ["chain", "lily", "book"]
		s.excluding = true
		s.choose(0)
		check.call(s.bans == Lib.cfg.bans - 1 and s.excluded.size() == 1 and "chain" in s.excluded and not key in s.cards, "manual ban independent " + h.id)
		s.mode = "play"
		s.start_wheel()
		check.call(not key in s.roll.prizes and h.weapon in s.roll.prizes, "slot machine " + h.id)
		s.advance_wheel()
		check.call(s.gear.get(key, 0) == 0 and s.gear[h.weapon] == 2, "slot settlement " + h.id)
		for j in Lib.drills.size():
			var d = Run.new(i, j, 40100 + i * 10 + j)
			var plan = Lib.drill_for(h, j)
			var valid = key not in d.slots[0] and d.gear.get(key, 0) == 0 and not d.next.has(key) and d.slots[0].size() <= 5
			for equipped in plan.preset:
				if d.gear.get(equipped, 0) != 6: valid = false
			check.call(valid and key not in d.lab_weapons and d.lab_weapons.back() == h.weapon and d.lab_weapons.size() == global_pool.size() + 1 - h.covers.size(), "practice " + h.id + "/" + str(j))
		for item in ["lily", "katana", "twins", "banner", "gun", "ward"]:
			if item == key: continue
			var other = Run.new(i, -1, 40104)
			for n in 6: other.gear_slot(item)
			for n in 4: other.gear_slot(Lib.recipes[item][0])
			other.t = 150.0
			check.call(other.fusions() == [item], "other servants can fuse " + h.id + "/" + item)
	check.call(Lib.groups[0] == global_pool and global_pool.size() == 22 and "oath" not in Lib.by_id and "oath" not in Lib.recipes, "retired oath globally")
	check.call(Lib.essences.size() == 88, "separate collection")
	for id in Lib.weapons.masters:
		var img = Image.new()
		var decoded = img.load_png_from_buffer(Lib.bytes("equipment/" + Lib.weapons.masters[id].icon + ".png")) == OK
		check.call(decoded and img.get_size() == Vector2i(256, 256) and img.get_pixel(0, 0).a == 0.0 and img.get_pixel(128, 128).a > 0.95, "class icon " + id)
	resonance(check)
	Profile.account = old
	print("0.40.1 per-hero equipment: ", HANDS * Lib.roster.size(), " hands, 81 drills, nine personal weapons, shared recipes")

static func selectors(check):
	var preferred = Profile.prefs.hero
	Profile.prefs.hero = 0
	Profile.account = Profile.blank()
	for mask in 256:
		var ids = [Catalog.STARTER]
		for slot in Catalog.SHOP_IDS.size():
			if mask & (1 << slot): ids.append(Catalog.SHOP_IDS[slot])
		Profile.account.owned = ids
		var focus = Profile.current_hero(-1)
		var valid = focus in ids and Profile.current_hero(0) in ids
		var order = []
		for step in ids.size():
			order.append(focus)
			var target = Profile.next_hero(focus, 1)
			if target not in ids or Profile.next_hero(target, -1) != focus: valid = false
			focus = target
		check.call(valid and focus == order.front() and ids.all(func(i): return i in order), "visible roster " + str(mask))
	Profile.prefs.hero = preferred

static func resonance(check):
	for i in [0, 2, 3, 5, 7, 8]:
		var s = Run.new(i, -1, 40111 + i)
		s.enemies.clear()
		s.pots.clear()
		s.t = 10.0
		var e = s.add(3, 0)
		e.pos = Vector2(-65, 0)
		e.max = 10000.0
		e.h = e.max
		s.p.crit = 0
		var pair = {0: 0, 7: 0, 2: 1, 8: 1, 5: 1, 3: 2} [i]
		var mate = "twins" if i == 5 else Catalog.PAIRS[pair][1]
		check.call(Catalog.pair_label(mate, s.gear, s.hero) == Catalog.PAIRS[pair][2], "main partner tag " + s.hero.id)
		s.gear_slot(mate)
		check.call(s.linked(pair) and not s.toast.id in s.hero.covers and s.hero.covers.all(func(id): return not s.gear[id]), "main resonance " + s.hero.id)
		if i == 5:
			s.p.face = -1
			s.skill.advance(s, 0.25)
			var blocked = s.skill.intercept(s, Vector2(-65, 0), Vector2.ZERO)
			check.call(blocked and e.h < e.max and not s.petals, "Mash shield response without petals")
		if i == 8:
			s.hurt(20.0)
			check.call(e.h < e.max and s.p.hp == s.p.max, "paired daggers guard counter")
		if i == 7:
			s.p.np = 0.0
			var hit = s.begin(e, s.hero.weapon, 1.0)
			hit.m = "strike"
			s.talents.contact(s, hit, e)
			check.call(s.p.np == 0.0, "opening sweep has no resonance bonus")
			hit.finisher = true
			s.talents.contact(s, hit, e)
			s.talents.contact(s, hit, e)
			check.call(s.p.np == 2.0, "one resonance bonus per third sweep")
