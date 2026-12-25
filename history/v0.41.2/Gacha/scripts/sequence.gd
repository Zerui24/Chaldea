extends RefCounted

const INTRO = 1.14
const DURATION = 2.62
const FLIP_AT = 0.72
const OPEN = 1.38
var current = {}
var index = 0
var t = 0.0
var active = false
var events = []
var flipped = false
var emitted = false

func start(batch):
	current = batch.duplicate(true)
	index = 0
	t = - INTRO
	active = true
	events = ["launch"]
	flipped = false
	emitted = false

func tick(delta):
	if not active: return
	t += delta
	if t >= 0.02 and not emitted:
		emitted = true
		events.append("unjewel")
	if t >= FLIP_AT and not flipped:
		flipped = true
		events.append("fan")
	if t >= OPEN - 0.14 and flipped and t - delta < OPEN - 0.14:
		events.append("super" if current.items[index].stars == 5 else "rare")
	if t >= DURATION:
		if index + 1 >= current.items.size():
			finish()
		else:
			index += 1
			t = 0.0
			emitted = false
			flipped = false

func advance():
	if not active: return
	if t < 0.0:
		tick(- t + 0.38)
	elif t < OPEN: tick(OPEN + 0.12 - t)
	else: tick(DURATION - t + 0.01)

func finish():
	active = false
	events.clear()
	events.append("codex")

func turn():
	return smoothstep(FLIP_AT, OPEN, t)
