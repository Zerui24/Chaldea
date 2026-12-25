extends RefCounted

var rng = RandomNumberGenerator.new()
var hero
var index = 0
var variant = -1
var lab_label = ""
var lab_pos = -1
var lab_weapons = []
var trial_at = 2.2
var p = {}
const MAX_LEVEL = 6
const SLOT_CAP = 5
var main_hand = preload("res://battle/weapon.gd").new()
const STEPS = [0, 1, 2, 4, 5, 7, 8]

var gear = {}
var potency = {}
# The personal weapon is equipped separately. Only generic cards consume slots.
var slots = [[], []]
var weapon_slot = ""

func offense():
	return [weapon_slot] + slots[0]

func equipped():
	return offense() + slots[1]

var levels = []
var level = 1
var xp = 0.0
var kill = 0
var t = 0.0
const Catalog = preload("res://system/catalog.gd")
const DEADLINE = 600.0
const BOSS_AT = [150.0, 340.0, 525.0]
var part = 0
var sector = 0
var entered = 0.0
var spoils = preload("res://battle/spoils.gd").new()
var medals = 0
var pillars_down = 0
var event_count = 0
var event_info = {}
var event_time = 0.0
var event_bag = []
var pairs = {}
var learned = []
var petals = 0
var ward_hit = -100.0
const PATHS = [
	preload("res://battle/talents/base.gd"),
	preload("res://battle/talents/okita.gd"),
	preload("res://battle/talents/emiya.gd"),
	preload("res://battle/talents/jalter.gd"),
	preload("res://battle/talents/nobu.gd"),
	preload("res://battle/talents/mash.gd"),
	preload("res://battle/talents/scathach.gd"),
	preload("res://battle/talents/lancelot.gd"),
	preload("res://battle/talents/medusa.gd")
]
var skill
var talents = preload("res://battle/links.gd").new()
var eclipse = 0
var combo_at = -3.0
var charge_step = 0
var wind_left = 0
var sanctuary = false
var ascended_at = {}
var rifts = []
var achieved = false
var overtime = 0.0
var boss = {}
var shift = {}
var mode = "play"
var attack = {}
var np = {}
var cd = 0.0
var angle = null
var heading = null
var origin = Vector2.ZERO
var speed = 1
var enemies = []
var shots = []
var loot = []
var pots = []
var food = []
var chests = []
var deaths = []
var effects = []
var texts = []
var events = []
var next = {}
var fox_at = 0.0
const QP_REGEN = 9
const QP_HEAL = 10
const QP_CHARGE = 11
const QP_AREA = 12
const QP_SKIP = 13
const QP_BAN = 14
const REPAIR_INTERVAL = 10.0
var repair_at = REPAIR_INTERVAL

func perk(i):
	return levels[i] * Lib.perks[i][2]

var ward_at = 0.0
var pulse_at = 12.0
var brush_start = 0.0
var keys_start = -10.0
var revive_count = 0
var casts = 0
var chest_count = 0
var elite_count = 0
var next_chest = 0.0
var bounty = 0
var jars = 0
var cups = 0
var pending_cups = 0
var retry_at = 0.0
var orders = preload("res://battle/orders.gd").new()
var cleared = 0
var meals = 0
var pile_qp = 0
var dealt = {}
var result = 0
var outcome = ""
var skips = 2
var bans = 2
var excluded = {}
var cards = []
var excluding = false
var roll = {}
var claim = []
var fused = {}
var toast = {}
var uid = 0
var frontier = preload("res://battle/frontier.gd").new()
var lily_at = -10.0
var impact = preload("res://battle/impact.gd").new()
var fraction = 0.0

func setup(character, drill, random_seed, chapter = 0):
	part = clampi(chapter, 0, 2) if drill < 0 else 0
	sector = part * 3
	for j in Catalog.TREES[character].size(): learned.append(Profile.learned(character, j))
	if random_seed != 0: rng.seed = random_seed
	else: rng.randomize()
	spoils.rng.seed = rng.seed ^ 911032660
	skill = PATHS[character].new()
	index = character
	hero = Lib.roster[index]
	levels = Profile.account.levels.duplicate()
	variant = drill
	if variant >= 0:
		lab_weapons = Lib.groups[0].duplicate()
		for id in hero.covers: lab_weapons.erase(id)
		lab_weapons.append(hero.weapon)
	orders.setup(self)
	skips = int(Lib.cfg.skips + perk(QP_SKIP))
	bans = int(Lib.cfg.bans + perk(QP_BAN))
	var hp = hero.hp + 10 * levels[1]
	p = {"pos": Vector2.ZERO, "hp": hp, "max": hp, "np": 0.0, "atk": hero.attack + levels[0], "def": 0.05 * levels[2],
		"speed": hero.speed * (1 + 0.03 * levels[3]), "inv": 0.0, "charge": hero.charge, "walk": 0.0, "moving": false,
		"face": -1, "slow": 0.0, "risk": 1.0, "delay": hero.delay, "crit": 0.0}
	for it in Lib.items:
		gear[it.id] = 0
		potency[it.id] = 0
	weapon_slot = hero.weapon
	gear[weapon_slot] = 0
	potency[weapon_slot] = 0
	gear_slot(weapon_slot)
	refresh_training()
	p.crit = crit_rate()

func story():
	return t + overtime if variant < 0 else t

func step_index(): return clampi(sector - part * 3, 0, 2)

func sector_end(): return BOSS_AT[step_index()]

func seconds(): return maxf(0.0, story() - entered)

func remaining(): return maxf(0.0, DEADLINE - story())

func linked(i): return pairs.has(i)

func trained(j): return j >= 0 and j < learned.size() and learned[j]

func grant_np(amount): p.np = minf(np_cap(), p.np + amount)

func overcharge(): return clampi(floori(p.np * 0.01), 1, 3) if potency.prism == 8 else 1

func petal_cap(): return mini(7, potency.ward)

func replenish():
	if not potency.ward or petals >= petal_cap() or t < ward_at: return
	petals += 1
	ward_at = t + shield_cd() if petals < petal_cap() else t

func pair_refresh():
	for i in Catalog.PAIRS.size():
		var v = Catalog.PAIRS[i]
		var a = Catalog.pair_piece(v[0], hero)
		var b = Catalog.pair_piece(v[1], hero)
		if i not in pairs and potency.get(a, 0) and potency.get(b, 0):
			pairs[i] = true
			toast = {"text": "礼装共鸣  ·  " + v[2], "id": hero.weapon if b == hero.weapon else a, "at": t}
			events.append("rare")

func level_cost(): return 6 + ceili(level * 0.68) + ceili(maxi(0, level - 24) * 7.25) + meals * 110

func bonus(): return hero.rate * mini(5, floori(level * 0.1))

func award_cups(n):
	if variant >= 0 or n <= 0: return false
	cups += n
	pending_cups += n
	flush_cups()
	return true

func flush_cups():
	if not pending_cups or t < retry_at: return
	Profile.account.cups += pending_cups
	if Profile.save():
		pending_cups = 0
		retry_at = 0.0
	else:
		Profile.account.cups -= pending_cups
		retry_at = t + 2.0

func refresh_training():
	p.speed = hero.speed * (1 + 0.03 * levels[3] + 0.034 * potency.bike + (0.09 if 1 in orders.gifts else 0.0))
	p.charge = hero.charge * (1 + 0.01 * perk(QP_CHARGE) + 0.07 * potency.book + (0.15 if 4 in orders.gifts else 0.0))
	p.def = potency.steel * 0.055 + 0.05 * levels[2] + (0.14 if 3 in orders.gifts else 0.0)
	if hero.id == "mash": p.def += 0.01 * bonus()
	p.crit = crit_rate()

func crit_rate(): return potency.rune * 6 + 5 * levels[4] + (7 if 2 in orders.gifts else 0) + (10 + bonus() if hero.id == "okita" else 0)

func level_scale(source):
	if hero.id in ["nobu", "lancelot", "medusa", "scathach"] and source not in ["normal", hero.weapon]: return 1.0
	if hero.id == "mash": return 1.0
	if hero.id == "jalter" and source != "np": return 1.0
	if hero.id == "okita" or (hero.id == "emiya" and source in ["np", "ice"]): return 1.0
	return 1 + 0.01 * bonus()

func area(): return 1 + 0.01 * perk(QP_AREA) + 0.055 * potency.area + 0.015 * potency.box + (0.1 if 5 in orders.gifts else 0.0)

func duration(): return 1 + 0.06 * potency.duration + 0.015 * potency.box

func flight(): return 1 + 0.07 * potency.haste + 0.015 * potency.box

func boost(): return 1 + 0.035 * potency.might + 0.02 * potency.box + (0.1 if 0 in orders.gifts else 0.0)

func threat(): return 0.06 * potency.curse + (0.35 if potency.box == 8 else 0.0)

func volley(): return ceili(potency.vinci / 3.0)

func reload_rate(): return 1 - 0.009 * potency.vinci

func recovery(): return 1 - potency.mirror * 0.03

func shield_cd(): return 17 - 0.85 * potency.ward

func np_cap(): return 100 + 25 * potency.prism

func healing(): return 1 + 0.01 * perk(QP_HEAL) + potency.heal * 0.08

func evolved(id): return fused.has(id)

static func support_factor(n): return 1.0 - 0.018 * STEPS[n]
const FUSION_FACTOR = 1.32

func lily_radius():
	return (76 + 12 * gear.lily) * area() * (1.2 if evolved("lily") else 1.0)

func ink_life(): return 2 * duration() * (1.35 if evolved("ink") else 1)

func key_life(): return INF if evolved("keys") else 3 * duration()

func interval(id):
	if id == hero.weapon: return main_hand.delay(self)
	var n = potency[id]
	var base = 0.0
	match id:
		"break": base = 6.2 - 0.27 * n
		"lily": base = 0.68 - 0.05 * gear.lily
		"chain": base = 1.65 * reload_rate()
		"keys": base = (9.8 - 0.46 * n) * reload_rate()
		"gun": base = (3.6 - 0.135 * n) * reload_rate()
		"katana": base = 1.5 * reload_rate()
		"banner": base = 1.36
		"twins": base = 1.65 - 0.045 * (maxi(1, n) - 1)
		"forge": base = 9.8 - 0.46 * n
		"ink": base = 0.32
		"trace": base = 3.1 - 0.12 * n
		"bounce": base = 3.25 - 0.13 * n
		"well": base = 4.6 - 0.16 * n
		"axis": base = 3.4 - 0.15 * n
		"wings": base = 2.8 - 0.11 * n
		"dial": base = 2.65 - 0.09 * n
		"seal": base = 47 - 2.5 * n
		"storm": base = 3.2 - 0.11 * n
		"dart": base = 1.55 - 0.05 * n
		"ward": return shield_cd()
	return base * recovery() * (0.86 if id == "gun" and evolved(id) else 1.0)

func timers():
	var before = {}
	for id in next:
		if potency[id]: before[id] = interval(id)
	if potency.ward: before.ward = shield_cd()
	return before

func rescale(before, id):
	for key in next:
		if before.get(key, 0) > 0 and next[key] > t:
			next[key] = t + (next[key] - t) * interval(key) / before[key]
	if before.has("ward") and ward_at > t: ward_at = t + (ward_at - t) * shield_cd() / before.ward
	var current = interval(hero.weapon)
	var ratio = current / p.delay
	cd *= ratio
	if attack and attack.get("main", false):
		attack.delay = current
		attack.duration *= ratio
		attack.time *= ratio
	if id == "mirror":
		for e in enemies:
			if e.get("ink_at", 0) > t: e.ink_at = t + (e.ink_at - t) * ratio
	p.delay = current

func can_offer(id):
	if id in hero.covers: return false
	if id == "revive" and revive_count: return false
	if id in excluded or not gear.has(id) or gear[id] >= MAX_LEVEL: return false
	if id in Lib.weapons.masters: return id == weapon_slot
	return gear[id] > 0 or slots[int(Lib.by_id[id].type)].size() < SLOT_CAP

func gear_slot(id):
	if id == "qp" or id == "food":
		if id == "qp":
			pile_qp += 200
			popup(p.pos + Vector2(0, -62), "+200 QP", "ffda6c", 1.05)
		else: heal()
		meals += 1
		return true
	if not can_offer(id): return false
	var before = timers()
	gear[id] += 1
	var n = STEPS[gear[id]]
	potency[id] = n
	if n == 1 and id != weapon_slot:
		if id == "lily": lily_at = t
		slots[int(Lib.by_id[id].type)].append(id)
		if id != hero.weapon and interval(id) > 0: next[id] = t
	match id:
		"bike", "rune", "book", "steel": refresh_training()
		"heart":
			var old = p.max
			p.max = round((hero.hp + 10 * levels[1]) * (1 + 0.085 * n))
			p.hp = minf(p.max, p.hp + p.max - old)
		"grail": p.risk = 1.5 - 0.03 * n
		"fox":
			if n == 1: fox_at = t + 1
		"ward":
			petals = mini(petal_cap(), petals + n - STEPS[gear[id] - 1])
			if petals >= petal_cap(): ward_at = t
		"prism":
			if n == 1: grant_np(50)
		"ink":
			if n == 1: brush_start = t
	rescale(before, id)
	pair_refresh()
	return true

func weighted(pool, treasure = false):
	if pool.is_empty(): return "qp" if treasure else ""
	var weights = []
	var total = 0.0
	var mates = {}
	for id in offense(): mates[Lib.recipes[id][0]] = true
	for id in pool:
		var rarity = int(Lib.by_id[id].rarity)
		var n = 1.0
		if treasure: n = 0.36 if rarity else 1.0
		elif gear[id]: n = 1.05 if rarity else 2.8
		elif rarity: n = [1, 0.18, 0.06][rarity] * (1 + 0.15 * potency.luck)
		elif id in mates or (Lib.recipes.has(id) and gear[Lib.recipes[id][0]]): n = 1.85
		if gear[id] and fused.size() < 2:
			if Lib.recipes.has(id) and gear[Lib.recipes[id][0]] and not evolved(id): n *= 1.8
			elif id in mates and gear[id] < 4: n *= 1.7
		total += n
		weights.append(total)
	var pick = rng.randf() * total
	for i in weights.size():
		if pick < weights[i]: return pool[i]
	return pool.back()

func other_card():
	var pool = []
	for id in gear:
		if can_offer(id) and id not in cards: pool.append(id)
	return weighted(pool)

func level_up():
	xp -= level_cost()
	level += 1
	refresh_training()
	mode = "choose"
	excluding = false
	cards = []
	var owned = equipped().filter(can_offer)
	if owned and rng.randf() < 0.66: cards.append(weighted(owned))
	var n = 4 if potency.luck and rng.randf() < 0.045 * potency.luck else 3
	while cards.size() < n:
		var extra = other_card()
		if not extra: break
		cards.append(extra)
	if not cards: cards = ["food", "qp"]
	var rarity = 0
	for id in cards: rarity = maxi(rarity, Lib.by_id[id].rarity)
	events.append(["upgrade", "rare", "super"][rarity])

func choose(i):
	if mode != "choose" or i < 0 or i >= cards.size(): return
	var id = cards[i]
	if excluding:
		if not bans or id == hero.weapon or id in hero.covers or not gear.has(id):
			events.append("error")
			return
		bans -= 1
		excluded[id] = true
		excluding = false
		var extra = other_card()
		if extra: cards[i] = extra
		else: cards.remove_at(i)
		if not cards: cards = ["food", "qp"]
		events.append("confirm")
		return
	if gear_slot(id):
		events.append(["confirm", "rare", "super"][int(Lib.by_id[id].rarity)])
		mode = "play"
		cards = []

func skip_choice():
	if mode != "choose" or not skips: return
	skips -= 1
	cards = []
	excluding = false
	mode = "play"

func take_one(pool):
	var id = weighted(pool, true)
	pool.erase(id)
	return id

const Reels = preload("res://battle/reels.gd")

func start_wheel():
	if mode != "play": return
	var pool = equipped().filter(can_offer)
	var only_qp = pool.is_empty()
	var faces = Reels.draw(rng, only_qp)
	var tier = Reels.count(faces)
	var rewards = []
	for j in tier: rewards.append(take_one(pool))
	var cash = Reels.QP[rewards.count("qp")]
	roll = {"faces": faces, "tier": tier, "jackpot": tier == 3, "prizes": rewards, "age": 0.0, "cash": cash, "only_qp": only_qp}
	mode = "spin"
	events.append("chest")

func tick_reels(dt):
	if mode not in ["spin", "prize"]: return
	var before = roll.age
	roll.age += dt
	if mode != "spin": return
	if roll.age >= Reels.REVEAL:
		reveal()
		return
	if before < Reels.PULL and roll.age >= Reels.PULL: events.append("reel_pull")
	for i in 3:
		var stop = Reels.STOPS[i]
		if before < stop and roll.age >= stop: events.append(Reels.CUES[i])

func reveal():
	if mode != "spin": return
	mode = "prize"
	chest_count += 1
	roll.age = 0.0
	pile_qp += roll.cash
	var rarity = 0
	for id in roll.prizes:
		if id == "qp": continue
		gear_slot(id)
		rarity = maxi(rarity, Lib.by_id[id].rarity)
	events.append("jackpot" if roll.jackpot else "reel_pair" if roll.tier == 2 else ["upgrade", "rare", "super"][rarity])

func fusions():
	var res = []
	if fused.size() >= 2 or story() + 1e-06 < [150.0, 320.0][fused.size()]: return res
	for id in offense():
		if id in hero.covers: continue
		var mate = Lib.recipes[id][0]
		if gear[id] == MAX_LEVEL and gear[mate] >= 4 and not evolved(id) and id not in excluded and mate not in excluded: res.append(id)
	return res

func advance_wheel():
	if mode == "spin": reveal()
	elif mode == "prize":
		claim = fusions()
		roll = {}
		next_chest = t + 0.7
		mode = "fusion" if claim else "play"

func fuse(i):
	if mode != "fusion" or i >= claim.size(): return
	if i >= 0:
		var id = claim[i]
		if id not in fusions(): return
		var before = timers()
		fused[id] = true
		ascended_at[id] = t
		rescale(before, id)
		toast = {"text": Lib.recipes[id][1], "id": id, "at": t, "fusion": true}
		events.append("fusion")
	claim = []
	mode = "play"

func earned(won = false):
	var base = bounty + jars * 5 + floori((story() + 1e-07) / 60) * 100 + (800 if won else 0)
	return floori(base * (1 + 0.1 * levels[8]) * (1 + 0.055 * potency.mint + 0.035 * potency.curse) + 1e-07) + pile_qp

func finish(reason):
	if outcome: return
	outcome = reason
	mode = "result"
	if variant >= 0: return
	if reason == "win": spoils.recover()
	result = earned(reason == "win")
	achieved = Profile.conclude(self)
	if reason in ["lost", "win"]: events.append(reason)

func popup(pos, label, color, life = 0.57):
	if not Profile.prefs.numbers and not str(label).begins_with("+"): return
	if texts.size() >= 26: texts.pop_front()
	for lane in 4:
		var ok = true
		for other in texts:
			if absf(other.pos.x - pos.x) < 48 and absf(other.pos.y - 32 * (t - other.at) / other.life - pos.y) < 18:
				ok = false
				break
		if ok: break
		if lane == 3 and color != "7dffb6": return
		pos.y -= 19
	texts.append({"pos": pos, "label": str(label), "color": Color(color), "at": t, "life": life})

func heal():
	var gain = minf(p.max - p.hp, p.max * 0.28 * healing())
	p.hp += gain
	popup(p.pos - Vector2(0, 50), "+" + str(snappedf(gain, 0.1)) if gain > 0.001 else "HP 已满", "7dffb6", 0.92)
