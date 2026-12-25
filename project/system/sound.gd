extends Node

var music = AudioStreamPlayer.new()
var release_voice = AudioStreamPlayer.new()
var release_start = 0.0
var release_time = 0.0
var fade_start = 0.0
var fade_time = 0.0
var fade_length = 0.15
var wanted = -1.0
var bank = {}
var fx_bank = {}
var voices = []
var scene = ""
var duck = false
var gain = 0.0
var next_fx = {}
var history = []
var pending = []
var disabled = false
var narrating = false

const ENTRY = ["door_wood", "door_bell"]
var visiting = false
const SETS = {
	"workshop_entry": [["door_wood", 0.0, 0.37, 1.0], ["door_bell", 0.0, 0.55, 1.0]],
	"workshop_upgrade": [["workshop_level", 0.0, 0.315, 1.0]],
	"swing": [["blade_swing", 0.0, 0.49, 1.0]],
	"quick_cut": [["blade_quick", 0.0, 0.57, 1.0]],
	"shield_sweep": [["shield_sweep", 0.0, 0.31, 1.0]],
	"shield_slam": [["shield_slam", 0.0, 0.33, 1.0]],
	"weapon_turn": [["weapon_turn", 0.0, 0.29, 1.0]],
	"lance_spin": [["weapon_twirl", 0.0, 0.33, 1.1]],
	"matchlock": [["matchlock", 0.0, 0.43, 1.0]],
	"gun_volley": [["matchlock", 0.0, 0.27, 1.1]],
	"field_warning": [["gem", 0.0, 0.16, 0.78], ["seal", 0.13, 0.14, 0.71]],
	"field_strike": [["burst", 0.0, 0.19, 0.7], ["boss", 0.06, 0.24, 0.95]],
	"unwrap": [["open", 0.0, 0.29, 0.88], ["gem", 0.1, 0.18, 1.13]],
	"rip": [["paper_rip", 0.0, 0.9, 1.0]],
	"unjewel": [["warp", 0.0, 0.22, 1.22], ["gem", 0.06, 0.15, 0.91]],
	"fan": [["card_take", 0.0, 0.59, 1.0]],
	"critical": [["gem", 0.0, 0.16, 1.65], ["burst", 0.015, 0.14, 1.26]],
	"steel_hit": [["arm", 0.0, 0.115, 1.43], ["burst", 0.026, 0.12, 1.72]],
	"missile_hit": [["choose", 0.0, 0.07, 1.69]],
	"finisher": [["tier", 0.0, 0.36, 0.64], ["burst", 0.08, 0.46, 0.72]],
	"launch": [["arm", 0.0, 0.37, 0.92], ["warp", 0.12, 0.26, 1.03]],
	"codex": [["open", 0, 0.25, 1]],
	"upgrade": [["choose", 0, 0.22, 1.03]],
	"rare": [["gem", 0, 0.24, 1.1], ["ok", 0.08, 0.23, 1.15]],
	"super": [["gem", 0, 0.25, 0.87], ["rare", 0.07, 0.31, 1.13], ["gem", 0.28, 0.2, 1.48]],
	"boss": [["boss", 0, 0.46, 0.54], ["burst", 0.15, 0.23, 0.62]],
	"sakura_dash": [["warp", 0.0, 0.3, 1.58], ["arm", 0.02, 0.19, 1.13]],
	"sakura_one": [["blade_quick", 0.0, 0.38, 1.2], ["gem", 0.016, 0.08, 1.57]],
	"sakura_two": [["blade_quick", 0.0, 0.41, 1.32], ["gem", 0.01, 0.11, 1.76]],
	"sakura_three": [["blade_swing", 0.0, 0.45, 1.06], ["tier", 0.01, 0.18, 1.23]],
	"sakura_finish": [["burst", 0.0, 0.5, 0.81], ["gem", 0.019, 0.2, 1.51]],
	"np": [["arm", 0, 0.34, 0.75], ["burst", 0.34, 0.42, 0.69], ["tier", 0.4, 0.21, 0.88]],
	"chest": [["box", 0, 0.44, 1.02], ["coins", 0.15, 0.34, 0.9]],
	"reel_pull": [["arm", 0.0, 0.3, 0.79], ["riffle", 0.03, 0.31, 1.25]],
	"reel_left": [["arm", 0.0, 0.17, 1.42], ["gem", 0.02, 0.19, 0.92]],
	"reel_mid": [["arm", 0.0, 0.17, 1.49], ["gem", 0.02, 0.23, 1.15]],
	"reel_right": [["arm", 0.0, 0.2, 1.56], ["gem", 0.02, 0.26, 1.38]],
	"reel_pair": [["coins", 0.0, 0.34, 1.18], ["gem", 0.07, 0.26, 1.26], ["rare", 0.19, 0.34, 1.37]],
	"jackpot": [["coins", 0, 0.42, 1], ["gem", 0, 0.25, 0.96], ["gem", 0.11, 0.26, 1.21], ["gem", 0.22, 0.26, 1.44], ["win", 0.32, 0.39, 1.45]],
	"fusion": [["seal", 0, 0.26, 0.91], ["tier", 0.08, 0.36, 0.91], ["gem", 0.25, 0.31, 1.33]],
	"shift": [["warp", 0, 0.28, 0.82]],
	"boss_down": [["boss", 0, 0.4, 0.84], ["gem", 0.19, 0.31, 0.95]],
	"win": [["win", 0, 0.36, 1.1], ["gem", 0.18, 0.25, 1.18]],
	"lost": [["cancel", 0, 0.32, 0.55], ["boss", 0.09, 0.28, 0.67]],
	"buy": [["coins", 0, 0.24, 1.1]],
	"confirm": [["ui_click", 0.0, 0.32, 1.0]],
	"error": [["error", 0, 0.15, 0.9]],
	"revive": [["tier", 0, 0.38, 1.22]],
}

func _ready():
	add_child(music)
	add_child(release_voice)
	music.volume_db = -80
	if Lib.problem != "": return
	for i in 8:
		var player = AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	fx_bank.card_take = preload("res://Gacha/audio/card_take.ogg")
	for name in Lib.packs.fx.get_files():
		fx_bank[name.get_basename()] = AudioStreamOggVorbis.load_from_buffer(Lib.packs.fx.read_file(name))

func track(key):
	if bank.has(key): return bank[key]
	if key in ["battle", "battle2", "battle3", "workshop"]:
		for old_key in ["battle", "battle2", "battle3", "workshop"]: bank.erase(old_key)
		var pcm = AudioStreamWAV.new()
		pcm.format = AudioStreamWAV.FORMAT_16_BITS
		pcm.mix_rate = 48000
		pcm.stereo = true
		pcm.data = Lib.bytes("music/" + key + ".pcm")
		pcm.loop_begin = roundi(Lib.audio[key].loopIn * 48000)
		pcm.loop_end = roundi(Lib.audio[key].loopOut * 48000)
		pcm.loop_mode = AudioStreamWAV.LOOP_FORWARD
		bank[key] = pcm
	else:
		var mp3 = AudioStreamMP3.load_from_buffer(Lib.bytes("music/" + key + ".mp3"))
		mp3.loop = true
		bank[key] = mp3
	return bank[key]

func level():
	if Profile.prefs.muted: return 0.0
	var value = Profile.prefs.music * 0.01
	if scene == "archive": value *= 1.2
	if scene == "workshop": value *= 0.46 if narrating else 0.92
	return value * Lib.audio.pauseGain if duck else value

func adjust(seconds):
	fade_start = gain
	fade_time = 0.0
	wanted = level()
	fade_length = seconds

var battle_key = "battle"

func enter(where, quiet = false, part = 0):
	if disabled or Lib.problem != "": return
	var key = ["battle", "battle2", "battle3"][clampi(part, 0, 2)]
	var battle = where in ["battle", "ending"]
	if scene == where and (not battle or battle_key == key):
		if quiet != duck:
			duck = quiet
			adjust(0.24 if duck else 0.38)
		return
	var ending = where == "ending"
	if battle: battle_key = key
	var next_track = track(key if battle else where) if where else null
	release_voice.stop()
	var old = music
	music = release_voice
	release_voice = old
	release_start = gain
	release_time = 0
	pending.clear()
	scene = where
	duck = quiet
	gain = 0.0
	adjust(0.28 if ending else 0.15)
	music.volume_db = -80
	if not next_track: return
	music.stream = next_track
	if ending or where == "battle":
		music.stream.loop_mode = AudioStreamWAV.LOOP_DISABLED if ending else AudioStreamWAV.LOOP_FORWARD
	music.play(Lib.audio[key].loopOut if ending else 0.0)

func workshop_visit(inside):
	if visiting == inside: return
	visiting = inside
	if inside:
		next_fx.erase("workshop_entry")
		trigger("workshop_entry")
		return
	for i in range(pending.size() - 1, -1, -1):
		if pending[i][1][0] in ENTRY: pending.remove_at(i)
	for player in voices:
		if player.stream != null and player.stream in [fx_bank.get("door_wood"), fx_bank.get("door_bell")]:
			player.stop()
			player.stream = null

func trigger(event):
	if event == "workshop_entry" and not visiting: return
	if disabled or Profile.prefs.muted or Profile.prefs.sfx == 0 or not SETS.has(event): return
	var now = Time.get_ticks_msec() * 0.001
	if now < next_fx.get(event, -1): return
	var gap = 0.8 if event in ["upgrade", "rare", "super"] else 0.16
	if event == "workshop_upgrade": gap = 0.44
	if event in ["matchlock", "quick_cut", "confirm"]: gap = 0.085
	next_fx[event] = now + gap
	for note in SETS[event]: pending.append([now + note[1], note])
	if history.size() >= 32: history.pop_front()
	history.append(event)

func _process(dt):
	if disabled: return
	var pf = Profile.prefs
	if pf.muted or not pf.sfx:
		pending.clear()
		for player in voices:
			if player.playing: player.stop()
	if release_voice.playing:
		release_time += dt
		if release_time >= 0.18 or pf.muted or pf.music == 0:
			release_voice.stop()
			release_voice.stream = null
		else: release_voice.volume_db = linear_to_db(maxf(1e-05, release_start * (1.0 - release_time / 0.18)))
	if wanted != level(): adjust(0.27 if scene == "workshop" and wanted > gain else 0.09)
	fade_time += dt
	gain = lerpf(fade_start, wanted, minf(1.0, fade_time / fade_length))
	music.volume_db = linear_to_db(maxf(1e-05, gain))
	var now = Time.get_ticks_msec() * 0.001
	for i in range(pending.size() - 1, -1, -1):
		if now < pending[i][0]: continue
		var e = pending[i][1]
		pending.remove_at(i)
		if pf.muted or not pf.sfx: continue
		for v in voices:
			if v.playing: continue
			v.stream = fx_bank[e[0]]
			v.volume_db = linear_to_db(maxf(1e-05, e[2] * pf.sfx * 0.01))
			v.pitch_scale = e[3]
			v.play()
			break

func shutdown():
	disabled = true
	pending.clear()
	for player in voices:
		player.stop()
		player.stream = null
	music.stop()
	music.stream = null
	release_voice.stop()
	release_voice.stream = null
	bank.clear()
	fx_bank.clear()
