extends RefCounted

const SYMBOLS = 6
const QP = [0, 200, 500, 1000]
const CRYSTAL = 0
const ODDS = [70, 20, 10]
const STOPS = [1.22, 1.68, 2.14]
const CUES = ["reel_left", "reel_mid", "reel_right"]
const REVEAL = 2.86
const PULL = 0.24
const START = [4, 0, 1]

static func count(faces):
	if faces[0] == faces[1]: return 3 if faces[1] == faces[2] else 2
	return 2 if faces[2] in [faces[0], faces[1]] else 1

static func matches(faces, i):
	return faces[i] == faces[(i + 1) % 3] or faces[i] == faces[(i + 2) % 3]

static func draw(rng, only_qp = false):
	var roll = rng.randi_range(0, 99)
	var first = CRYSTAL if only_qp else rng.randi_range(0, SYMBOLS - 1)
	var strip = [first, first, first]
	if roll >= ODDS[0] + ODDS[1]: return strip
	var bag = range(SYMBOLS)
	bag.erase(first)
	var other = bag.pop_at(rng.randi_range(0, bag.size() - 1))
	if roll >= ODDS[0]:
		strip[rng.randi_range(0, 2)] = other
	else:
		strip[1] = other
		strip[2] = bag[rng.randi_range(0, bag.size() - 1)]
		if only_qp:
			var at = rng.randi_range(0, 2)
			strip[0] = strip[at]
			strip[at] = CRYSTAL
	return strip

static func angle(i, symbol, t):
	var finish = - symbol * TAU / SYMBOLS
	var span = (2 + i + posmod(START[i] - symbol, SYMBOLS) / float(SYMBOLS)) * TAU
	var dt = t - STOPS[i]
	if dt >= 0.0:
		if dt >= 0.21: return finish
		return finish + 0.093 * sin(35.0 * dt) * exp(-13.0 * dt) * (1.0 - smoothstep(0.12, 0.21, dt))
	var u = clampf((t - PULL) / (STOPS[i] - PULL), 0.0, 1.0)
	var travel: float
	if u < 0.13: travel = 0.5 * u * u / 0.13
	elif u < 0.67: travel = u - 0.065
	else: travel = 0.77 - 0.5 * (1.0 - u) * (1.0 - u) / 0.33
	return finish - span * (1.0 - travel / 0.77)
