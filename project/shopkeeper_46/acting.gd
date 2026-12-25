extends RefCounted

const HAND_CUES = ["listen", "think", "eureka", "gears", "chalice", "medal", "jewel", "read", "fuse", "inspect"]
const STYLES = ["welcome", "returning", "proud", "listen", "eureka", "gears", "explain", "think",
	"chalice", "medal", "jewel", "read", "fuse", "inspect", "success", "mend", "salute", "refuse",
	"comfort", "flourish"]
var reach:= 0.0
var arm:= Vector4.ZERO
var fold:= 0.0
var together:= 0.0
var ornament:= ""
var opacity:= 0.0
var anchor:= Vector2.ZERO
var staff_shift:= 0.0
var staff_light:= 0.0
var spin:= 0.0
var u:= 0.0
var seconds:= 0.0
var resting:= ""
var _w:= 0.0
var _target:= Vector4.ZERO
var _fold_goal:= 0.0
var _together_goal:= 0.0

static func arch(f: float) -> float:
	return exp(- f * f)

static func window(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))

func _look(p: PackedFloat32Array, x: float, y: float, weight: float) -> void:
	var w:= clampf(weight, 0.0, 1.0)
	p[26] = lerpf(p[26], x, w)
	p[27] = lerpf(p[27], y, w)
	p[9] = lerpf(p[9], 0.78 * x, 0.87 * w)
	p[10] = lerpf(p[10], 0.76 * y, 0.86 * w)
	p[4] = lerpf(p[4], 0.3 * x, 0.6 * w)

func _smile(p: PackedFloat32Array, amount: float) -> void:
	p[23] = maxf(p[23], amount)
	p[24] = maxf(p[24], amount)
	p[20] = lerpf(p[20], 1.0, amount)

func _hand(amount: float, a: float, b: float, c: float, length: float, curl: float = 0.0, gather: float = 0.0) -> void:
	_w = clampf(amount, 0.0, 1.0)
	_target = Vector4(a, b, c, length)
	_fold_goal = curl
	_together_goal = gather

func _effect(kind: String, alpha: float) -> void:
	ornament = kind
	opacity = clampf(alpha, 0.0, 1.0)

func _float_item(p: PackedFloat32Array, style: String, w: float, beat: float, soft: float) -> void:
	var show:= window(u, 0.03, 0.29, 0.78, 1.03)
	var sweep:= sin((u - 0.22) * TAU)
	var trace:= style == "gears" or style == "fuse"
	var turn:= sweep if trace else - 0.34 + smoothstep(0.35, 0.77, u) * 0.5
	_hand(show * w, 126.0 + 4.8 * turn, -95.0 + (9.0 if trace else 3.7) * turn,
		-82.0 + 10.0 * turn, 258.0 + 9.0 * beat + 6.0 * sweep, 0.93, 0.08)
	p[8] += w * (0.078 - 0.122 * soft)
	_look(p, - 0.93, - 0.22, window(u, 0.045, 0.225, 0.54, 0.81) * w)
	p[6] += w * (8.0 * beat + 4.0 * soft)
	p[7] += w * show * 8.0
	p[11] = lerpf(p[11], 0.73, w * beat)
	p[20] = lerpf(p[20], 0.86, w * soft)
	staff_shift = -16.0 * show * w
	_effect(style, w * window(u, 0.19, 0.35, 0.73, 0.92))

func _quiet(p: PackedFloat32Array, phase: float, age: float, can_idle: bool) -> void:
	if not can_idle or age >= 0.0: return
	var adjust:= window(phase, 2.2, 2.85, 3.68, 4.43)
	var watch:= window(phase, 7.2, 7.98, 9.3, 10.1)
	if adjust > 0.001:
		resting = "ribbon"
		var tug:= arch((phase - 3.14) / 0.16) + 0.55 * arch((phase - 3.59) / 0.16)
		_hand(adjust, 116.0, -53.0 + 5.0 * tug, -31.0 + 3.0 * tug, 264.0 - 9.0 * tug, 0.22, 0.56)
		_look(p, - 0.22, 0.94, adjust)
		p[8] -= 0.067 * adjust
		p[10] += 0.19 * adjust
		p[46] -= tug * 0.55
		p[48] += tug * 0.82
	elif watch > 0.001:
		resting = "watch"
		_look(p, 1.04, - 0.32, watch)
		p[8] += 0.104 * watch
		p[11] += 0.28 * watch
		staff_shift = -53.0 * watch
		staff_light = 0.33 * watch
		spin = - 0.24 * watch

func play(rig, intro: bool, time: float, age: float, dt: float) -> void:
	var p: PackedFloat32Array = rig._p
	var style: String = rig.expression
	seconds = rig.speech_time
	u = clampf(seconds / maxf(1.0, rig.length_s), 0.0, 1.3)
	_w = 0.0
	_fold_goal = 0.0
	_together_goal = 0.0
	staff_shift = 0.0
	staff_light = 0.0
	spin = 0.0
	opacity = 0.0
	ornament = ""
	resting = ""
	var w: float = rig.strength * window(u, 0.0, 0.14, 0.91, 1.075)
	var beat:= arch((u - 0.3) / 0.128)
	var soft:= arch((u - 0.75) / 0.156)
	var hold:= window(u, 0.02, 0.245, 0.74, 1.03)
	var lean:= 0.0
	var lift:= 0.0
	var flick:= 0.0
	match style:
		"": _quiet(p, time, age, not intro and rig.performing)
		"welcome", "returning":
			var repeat_visit:= style == "returning"
			var wave:= sin((u - 0.17) * TAU * 1.6) * window(u, 0.12, 0.3, 0.64, 0.88)
			if intro:
				p[12] += 0.048 * wave * w
				p[13] += 0.13 * wave * w
				p[14] += 0.27 * wave * w
				p[16] = lerpf(p[16], 0.64 + 0.22 * wave, w * 0.67)
			if repeat_visit:
				lean = - 0.045 * beat
				p[8] += w * (0.11 * soft - 0.06 * beat)
				_smile(p, w * window(u, 0.12, 0.21, 0.31, 0.405))
				lift = 10.0 * soft
			staff_shift = -16.0 * w * soft
		"listen":
			_hand(w * hold, 130.0, -69.0, -81.0, 278.0, 0.08, 0.8)
			_look(p, - 0.18, 0.12, w * 0.59)
			p[8] -= w * (0.147 * hold + 0.024 * soft)
			lean = - 0.045 * hold
			p[11] += w * 0.41
			p[5] += w * 0.16 * hold
			_smile(p, w * window(u, 0.68, 0.73, 0.78, 0.85))
		"think":
			_hand(w * hold, 116.0, -57.0, -45.0, 285.0, 0.61, 0.4)
			p[8] -= w * 0.048
			_look(p, - 0.71, - 0.85, w * hold)
		"eureka":
			var pop:= arch((u - 0.318) / 0.103)
			_hand(w * hold, 121.0 - 4.0 * pop, -89.0 - 9.0 * beat, -92.0 - 6.0 * beat, 269.0 + 23.0 * pop, 1.0)
			_look(p, - 0.85, - 0.56, w * window(u, 0.06, 0.21, 0.42, 0.71))
			p[8] += w * (0.142 * hold - 0.088 * soft)
			p[11] += w * 0.62 * beat
			p[20] = lerpf(p[20], 0.98, w * hold)
			lift = 26.0 * pop - 9.0 * arch((u - 0.12) / 0.085)
			staff_shift = 11.0 * w * hold
			_effect("spark", w * window(u, 0.2, 0.31, 0.56, 0.77))
		"gears", "chalice", "medal", "jewel", "fuse":
			_float_item(p, style, w, beat, soft)
			if style == "medal":
				p[24] = maxf(p[24], w * window(u, 0.58, 0.65, 0.74, 0.8))
				lean = - 0.035 * soft
			elif style == "chalice":
				p[8] -= w * 0.083 * beat
				p[10] += 0.12 * w * soft
				lift = 11.0 * soft
			elif style == "fuse":
				lift = 19.0 * arch((u - 0.64) / 0.095) - 9.0 * arch((u - 0.51) / 0.08)
				lean = 0.053 * beat
			elif style == "jewel": staff_light = 0.65 * w * hold
		"read", "inspect":
			var scan:= sin((u - 0.38) * TAU * 1.23)
			var read:= style == "read"
			var turn:= arch((u - 0.55) / 0.094)
			if read: _hand(w * hold, 132.0, -62.0 + 4.0 * turn, -39.0 + 13.0 * turn, 245.0, 0.14, 0.34)
			else: _hand(w * hold, 123.0, -82.0 + 6.0 * scan, -70.0 + 7.0 * scan, 259.0, 0.56, 0.67)
			_look(p, (- 0.54 if read else - 0.85) + 0.22 * scan, 0.84 if read else 0.02, w * hold)
			p[8] += w * (0.075 * scan + (0.044 if read else - 0.093))
			p[10] += w * 0.27 * hold if read else 0.0
			p[5] += w * (0.21 if read else 0.11) * hold
			lean = - 0.041 * hold
			lift = -10.0 * hold + 8.0 * soft
			_effect(style, w * window(u, 0.145, 0.305, 0.744, 0.942))
		"mend", "flourish", "success":
			var heal:= style == "mend"
			var charge:= window(u, 0.015, 0.32, 0.48, 0.825)
			var pulse:= arch((u - 0.585) / 0.106)
			var second:= arch((u - 0.786) / 0.11)
			if style != "success":
				_hand(w * hold, 115.5, -42.0 - 11.0 * pulse, -28.0 - 5.0 * pulse, 243.0 + 13.0 * pulse, 0.04, 0.74)
				_look(p, 0.97, - 0.43, w * charge)
				p[8] += w * (0.128 * charge - 0.062 * soft)
				p[20] = lerpf(p[20], 1.0, hold * w)
				lean = - 0.038 * charge + 0.027 * pulse
				lift = 9.0 * charge - 12.0 * pulse + 5.0 * second
				_smile(p, w * window(u, 0.435, 0.515, 0.61 if heal else 0.55, 0.7))
			rig.staff_lift += w * (68.0 * charge - 25.0 * pulse + 12.0 * second)
			staff_shift = w * (-64.0 * charge + 5.0 * pulse)
			staff_light = w * (0.6 * charge + pulse + 0.24 * second)
			spin = w * (0.36 * charge - 0.18 * second)
			_effect("heal" if heal else "burst", w * window(u, 0.12, 0.35, 0.73, 0.976))
		"salute", "comfort":
			var formal:= style == "salute"
			var bow:= window(u, 0.055, 0.337, 0.49, 0.89) if formal else 0.48 * beat + 0.3 * soft
			_hand(hold * w, 116.0, -48.0 + 8.0 * bow, -32.0 + 5.0 * bow, 235.0, 0.02, 0.88)
			_look(p, 0.03, 0.73 * bow, w * hold)
			p[5] += 0.42 * w * bow
			p[10] += 0.44 * w * bow
			p[8] += w * (0.04 * bow if formal else - 0.14 * hold)
			p[20] = lerpf(p[20], 0.95, w * hold)
			lift = -29.0 * bow + 5.0 * soft
			_smile(p, w * window(u, 0.2, 0.36, 0.51, 0.645) if formal else w * arch((u - 0.63) / 0.08))
			staff_shift = -20.0 * w * bow
			rig.staff_lift -= 13.0 * w * bow
			if formal: _effect("salute", w * window(u, 0.4, 0.54, 0.8, 0.96))
		"explain":
			_hand(w * hold, 122.0, -33.0 + 9.0 * beat, -22.0 + 7.0 * beat, 259.0, 0.22, 0.31)
			staff_shift = -17.0 * w * hold
			spin = 0.17 * w * hold
	p[2] += w * lean * 160.0
	p[3] += w * lean
	p[6] += w * lift
	flick = w * (lean * 66.0 + lift * 0.32 + staff_shift * 0.13)
	p[34] += flick * 0.9
	p[38] -= flick
	p[41] += flick * 0.74
	p[44] += flick * 0.42
	p[9] = clampf(p[9], -1.15, 1.15)
	p[10] = clampf(p[10], -1.11, 1.11)
	if intro: _w *= smoothstep(4.12, 4.59, time)
	var rate:= 1.0 - exp(- maxf(dt, 0.001) * 18.0)
	if _w > 0.001:
		arm = arm.lerp(_target, rate) if reach > 0.02 else _target
	if dt > 0.0:
		reach = lerpf(reach, _w, rate)
		fold = lerpf(fold, _w * _fold_goal, rate)
		together = lerpf(together, _w * _together_goal, rate)
	if reach < 0.0001: reach = 0.0
	if style in HAND_CUES:
		opacity *= smoothstep(0.12, 0.65, reach)
	p[28] *= 1.0 - reach
