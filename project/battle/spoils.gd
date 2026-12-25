extends RefCounted

var rng = RandomNumberGenerator.new()
var ground = []
var bag = {}
var notices = []
var rolls = 0
var audit = null

func add(id, count = 1):
	if count > 0: bag[id] = bag.get(id, 0) + count

func roll(e, now, arena = null):
	var pillar = e.get("pillar", false)
	var key = Lib.mats.source(e)
	var rate = Lib.mats.chance(key, e.k, pillar)
	if rate <= 0: return
	rolls += 1
	if audit != null: audit[key] = audit.get(key, 0) + 1
	if rng.randi_range(0, 9999) >= rate: return
	var spread = Vector2(rng.randf_range(-22, 22), rng.randf_range(-8, 17))
	var point = e.pos + Vector2(0, e.feet * 0.44) + spread
	if arena: point = arena.frontier.clip(arena, point, 5.0)
	ground.append({"id": key, "pos": point, "at": now, "spread": spread, "pull": false})

func pull_all():
	for obj in ground: obj.pull = true

func recover():
	for obj in ground: add(obj.id)
	ground.clear()
	notices.clear()

func pickup(key, now):
	add(key)
	for info in notices:
		if info.id == key and now - info.at < 1.35:
			info.count += 1
			info.at = now
			return
	notices.push_front({"id": key, "count": 1, "at": now})
	if notices.size() > 3: notices.pop_back()

func tick(pos, d, now, radius):
	for j in range(notices.size() - 1, -1, -1):
		if now - notices[j].at >= 1.9: notices.remove_at(j)
	if not ground: return
	var write = 0
	for obj in ground:
		var age = now - obj.at
		if age >= 0.46:
			var dist2 = obj.pos.distance_squared_to(pos)
			if dist2 < 784:
				pickup(obj.id, now)
				continue
			if dist2 < radius * radius or age >= 6.0: obj.pull = true
			if obj.pull:
				obj.pos = obj.pos.move_toward(pos, d * (650 + minf(720, age * 96)))
		ground[write] = obj
		write += 1
	ground.resize(write)
