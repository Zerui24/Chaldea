extends RefCounted

const GROUPS = [
	[["kill", "歼灭敌军", 125, 155, 185], ["rush", "截击冲锋兵", 15, 18, 21], ["gems", "拾取经验结晶", 112, 132, 152]],
	[["elite", "击破精英", 4, 6, 6], ["np", "释放宝具", 5, 6, 6], ["rush", "截击冲锋兵", 55, 68, 80]],
	[["break", "击破首领血条", 2, 3, 4], ["escort", "清剿首领护卫", 32, 42, 52], ["chief", "讨伐首领", 2, 2, 2]]
]

const GIFTS = [
	["威力 +10%", "might"], ["移速 +9%", "bike"], ["暴击率 +7%", "rune"],
	["防御 +14%", "steel"], ["NP 获取 +15%", "book"], ["范围 +10%", "area"]
]
var tasks = []
var counters = {"rush": 0, "escort": 0, "break": 0, "gems": 0}
var gifts = []
var notices = []
var total = 0

func setup(s):
	if s.variant >= 0: return
	var rng = RandomNumberGenerator.new()
	rng.seed = s.rng.seed ^ 340682622290
	var ids = []
	var choices = range(GIFTS.size())
	for group in GROUPS:
		var pool = group.filter(func(row): return row[0] not in ids)
		var row = pool[rng.randi_range(0, pool.size() - 1)]
		ids.append(row[0])
		tasks.append({"id": row[0], "label": row[1], "goal": row[2 + s.part], "value": 0, "done": false,
			"gift": choices.pop_at(rng.randi_range(0, choices.size() - 1))})

func value(s, id):
	match id:
		"kill": return s.kill
		"elite": return s.elite_count
		"np": return s.casts
		"chief": return s.cleared
	return counters[id]

func tick(s):
	if not tasks: return
	if notices and s.t >= notices[0].until:
		notices.pop_front()
		if notices: notices[0].until = s.t + 3.2
	if s.pending_cups: s.flush_cups()
	if total == 3: return
	for row in tasks:
		if row.done: continue
		row.value = mini(row.goal, value(s, row.id))
		if row.value < row.goal: continue
		if not s.award_cups(1): return
		row.done = true
		total += 1
		gifts.append(row.gift)
		s.refresh_training()
		s.events.append("rare")
		notices.append({"label": row.label, "gift": row.gift, "until": s.t + 3.2})
