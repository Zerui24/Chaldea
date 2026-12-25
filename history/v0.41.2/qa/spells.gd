extends RefCounted
const Boss = preload("res://battle/boss.gd")

static func audit():
	var expected = Lib.data("spells_test")
	var n = 0
	var bad = []
	var error = 0.0
	for b in 9:
		for j in 2:
			var actual = Boss.spell(b, j, Vector2(3, -17), Vector2(191, 53)).zones
			var zones = expected[b][j]
			if zones.size() != actual.size():
				bad.append([b, j, "size"])
				continue
			for i in zones.size():
				n += 1
				var z = actual[i]
				for k in zones[i]:
					var v = zones[i][k]
					var got = z.pos.x if k == "x" else (z.pos.y if k == "y" else z.get(k))
					if v is float and (got is int or got is float):
						error = maxf(error, absf(v - got))
						if absf(v - got) < 0.0002: continue
					if got != v: bad.append([b, j, i, k, v, got])
	print("Boss parity 9 encounters / 18 skills / ", n, " zones; max delta ", error, "; errors ", bad)
	return bad.is_empty()
