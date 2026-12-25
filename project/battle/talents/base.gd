extends RefCounted

var audit = null

func note(key):
	if audit != null: audit[key] = audit.get(key, 0) + 1

func advance(_s, _dt): pass

func reset(): pass

func before_blast(_s): pass

func after_blast(_s): pass

func finish_blast(_s): pass

func priority(s, point, r, skip = {}, unmarked = false):
	var best = null
	var best_rank = -1
	var near = INF
	for e in s.enemies:
		if e.h <= 0 or e.uid in skip or (unmarked and e.get("dragon", 0) > s.t): continue
		var d = e.pos.distance_squared_to(point)
		if d > r * r: continue
		var rank = 2 if e.boss else (1 if e.k >= 3 else 0)
		if rank > best_rank or (rank == best_rank and d < near):
			best = e
			best_rank = rank
			near = d
	return best

func amount(s, e, power, source):
	return power * s.np_coefficient(e) if source == "np" else power

func touches(delta, axis, dist, width):
	if dist < 1.0: return delta.length() <= width
	var along = delta.dot(axis)
	return along >= - width * 0.4 and along <= dist + width * 0.4 and absf(axis.cross(delta)) <= width

func cut(s, start, end, width, power, source, fx = "link_slice", side = 0):
	var delta = end - start
	var dist = delta.length()
	var axis = delta / maxf(1e-05, dist)
	if not (s.np and fx == "shade"):
		s.effect(fx, start, 0.29, {"end": end, "w": width, "a": delta.angle(), "side": side})
	for e in s.enemies:
		if e.h <= 0: continue
		if touches(e.pos - start, axis, dist, width):
			s.damage(e, amount(s, e, power, source), source)

func disk(s, where, r, power, source):
	for e in s.enemies:
		if e.h > 0 and e.pos.distance_squared_to(where) <= r * r: s.damage(e, amount(s, e, power, source), source)
