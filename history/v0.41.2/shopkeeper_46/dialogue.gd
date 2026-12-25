extends AudioStreamPlayer

const Acting = preload("acting.gd")
const DIRECTORY = "res://shopkeeper_46/voice/"
const RELEASE = 0.085
const FPS = 30.0
var lines = {}
var keeper
var current = {}
var category = ""
var previous = {}
var last_at = {}
var serial = 0
var clock = 0.0
var elapsed = 0.0
var duration = 0.0
var pending = ""
var due = 0.0
var fading = false
var importance = 0
var fade_begin = 0.0
var rng = RandomNumberGenerator.new()
var silent_clock = false
var enabled = true
var audible = false
var latest_menu = ""
var latency = 0.0
var lead_in = 0.0

func _ready():
	name = "JapaneseDialogue"
	max_polyphony = 1
	rng.randomize()
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://data/workshop_voice.json"))
	latency = AudioServer.get_output_latency()
	set_process(false)

func begin(actor):
	keeper = actor
	last_at.clear()
	latest_menu = ""
	set_process(true)
	_say("entry")

func finish():
	stop()
	stream = null
	current = {}
	pending = ""
	category = ""
	fading = false
	audible = false
	lead_in = 0.0
	if is_instance_valid(keeper): keeper.perform("", 0.0, 0.0, 0.0)
	keeper = null
	set_process(false)

func subtitle():
	return current.get("zh", "")

func _rank(event):
	if event in ["tap", "entry"]: return 2
	if event in ["boost", "maxed", "learn", "claim", "heal", "recruit", "refund", "lack"]: return 3
	return 1

func pane(event):
	latest_menu = event
	if pending and _rank(pending) == 1: pending = ""
	if current and importance == 1 and category != event and not fading:
		fading = true
		fade_begin = clock
	if not lines.has(event) or clock - last_at.get(event, -30.0) < 16.0: return
	if pending: return
	var item_gesture = lines[event][0].style in Acting.HAND_CUES
	if current and importance > 1 and not item_gesture: return
	pending = event
	due = clock + 0.34
	if keeper and keeper.phase == &"intro" and item_gesture:
		due = maxf(due, clock + 4.42 - keeper.elapsed)
	if current and importance > 1: due = maxf(due, clock + duration + 0.31 - elapsed)

func cue(event):
	if not keeper or event not in lines: return
	var cooldown = 2.6 if event == "tap" else (4.0 if event == "lack" else 1.5)
	if clock - last_at.get(event, -30.0) < cooldown: return
	var rank_value = _rank(event)
	if pending and _rank(pending) > rank_value: return
	if current and importance >= 3 and (elapsed < 0.95 or rank_value < 3): return
	if current and category == "tap" and event == "tap": return
	pending = event
	due = clock
	if current:
		if not fading: fade_begin = clock
		fading = true
	else: _say(event)

func _volume():
	if not enabled or Profile.prefs.muted: return 0.0
	return Profile.prefs.voice * 0.01

func _say(event):
	pending = ""
	fading = false
	stop()
	var group = lines[event]
	var n = 0
	if event in previous and group.size() > 1:
		n = (previous[event] + rng.randi_range(1, group.size() - 1)) % group.size()
	previous[event] = n
	current = group[n]
	serial += 1
	category = event
	importance = _rank(event)
	last_at[event] = clock
	elapsed = 0.0
	var path = DIRECTORY + current.id + ".ogg"
	stream = load(path) if ResourceLoader.exists(path) else null
	duration = stream.get_length() if stream else current.mouth.size() / FPS
	audible = stream != null and _volume() > 0.0
	volume_db = linear_to_db(maxf(1e-05, _volume()))
	lead_in = 0.245 if event == "entry" and Profile.prefs.sfx > 0 and audible else 0.0
	if audible and not lead_in: play()
	keeper.perform(current.style, 0.0, duration, 0.0)

func _process(dt):
	clock += dt
	if pending and _rank(pending) == 1:
		if pending != latest_menu or clock > due + 1.5: pending = ""
		elif current and importance == 1 and category != pending and clock >= due and not fading:
			fading = true
			fade_begin = clock
	if current:
		var fade = 1.0 - smoothstep(0.0, RELEASE, clock - fade_begin) if fading else 1.0
		var gain = _volume()
		if gain <= 0.0 and audible:
			stop()
			audible = false
		volume_db = linear_to_db(maxf(1e-05, gain * fade))
		if lead_in > 0.0 and not fading:
			lead_in = maxf(0.0, lead_in - dt)
			if lead_in == 0.0 and audible: play()
			return
		if playing and not silent_clock:
			var t = get_playback_position() + AudioServer.get_time_since_last_mix() - latency
			elapsed = maxf(elapsed, minf(t, duration))
		else: elapsed += dt
		if fade < 0.001 or elapsed >= duration + 0.28:
			stop()
			current = {}
			category = ""
			fading = false
			audible = false
			keeper.perform("", 0.0, 0.0, 0.0)
		else:
			var frame = maxf(0.0, elapsed * FPS - 0.5)
			var k = floori(frame)
			var a = current.mouth
			var value = 0.0
			if k < a.size():
				value = lerpf(a[k], a[mini(a.size() - 1, k + 1)], frame - k) * 0.01
			keeper.perform(current.style, elapsed, duration, value * fade, fade)
	if not current and pending and clock >= due: _say(pending)
