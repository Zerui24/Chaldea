extends RefCounted

const DATA:= preload("rig.res")
const STRIDE:= 49
const DIGITS:= [
	[-2, 2, 6, -4, 4, 16, 93, -0.04],
	[0, 5, 9, -1, 10, 22, 101, 0.01],
	[3, 7, 12, 2, 14, 26, 92, 0.03],
	[6, 10, 16, 7, 19, 32, 71, 0.06]
]
var eyes:= Vector2(928, 362)
var iris:= Vector3.ZERO
var head:= Vector3.ZERO
var torso:= Vector3.ZERO
var locks:= Vector3.ZERO
var ends:= Vector3.ZERO
var cape:= Vector3.ZERO
var _p:= PackedFloat32Array()
var _add:= PackedFloat32Array()
var _params:= PackedVector4Array()
var acting:= preload("acting.gd").new()

func _init() -> void:
	_params.resize(26)
	_p.resize(STRIDE)
	_add.resize(STRIDE)

func _sample(table: PackedFloat32Array, time: float, out: PackedFloat32Array) -> void:
	var f:= maxf(0.0, time * 60.0)
	var i:= mini(floori(f), int(table.size() / float(STRIDE)) - 2)
	var u:= minf(f - i, 1.0)
	var offset:= i * STRIDE
	for n in STRIDE:
		out[n] = lerpf(table[offset + n], table[offset + n + STRIDE], u)

func _apply_response(age: float) -> void:
	_sample(DATA.response, age, _add)
	var live:= _add[29]
	_p[20] *= 1.0 - live
	_p[26] *= 1.0 - 0.58 * live
	_p[27] *= 1.0 - 0.57 * live
	for n in [23, 24]:
		_p[n] = maxf(_p[n] * (1.0 - live), _add[n])
	for n in STRIDE:
		if n != 23 and n != 24:
			_p[n] += _add[n]

func _focus(dt: float, point: Vector2, tracking: bool) -> void:
	var goal:= Vector3.ZERO
	if tracking:
		var d:= point - eyes
		goal = Vector3(d.x / Vector3(297, d.x, d.y * 0.38).length(), d.y / Vector3(245, d.y, d.x * 0.28).length(), 1.0)
	var steps:= maxi(1, ceili(dt * 120.0))
	var h:= dt / steps
	var ki:= 1.0 - exp(- (24.0 if tracking else 6.5) * h)
	var kh:= 1.0 - exp(-10.4 * h)
	var kt:= 1.0 - exp(-6.3 * h)
	var kl:= 1.0 - exp(-10.8 * h)
	var ke:= 1.0 - exp(-7.6 * h)
	var kc:= 1.0 - exp(-5.8 * h)
	for j in steps:
		iris = iris.lerp(goal, ki)
		head = head.lerp(iris, kh)
		torso = torso.lerp(head, kt)
		locks = locks.lerp(head, kl)
		ends = ends.lerp(locks, ke)
		cape = cape.lerp(torso, kc)
	if iris.z + head.z + torso.z < 1e-05:
		return
	var speak:= _p[29]
	var w:= 1.0 - speak
	_p[2] += 12.0 * torso.x
	_p[3] = _p[3] * (1.0 - 0.47 * torso.z * w) + 0.046 * torso.x
	_p[7] += 3.5 * torso.x
	_p[4] = _p[4] * (1.0 - 0.64 * torso.z * w) + 0.39 * torso.x
	_p[6] -= 6.3 * torso.y
	_p[5] += 0.021 * torso.y
	_p[8] = _p[8] * (1.0 - 0.37 * head.z * w) + 0.031 * head.x - 0.016 * head.y
	_p[9] = _p[9] * (1.0 - (0.935 - 0.19 * speak) * head.z) + 0.953 * head.x
	_p[10] = _p[10] * (1.0 - 0.81 * head.z * w) + 0.946 * head.y
	_p[11] -= 0.15 * head.y
	var eye_axis:= Vector2(17.55 * iris.x, 11.85 * iris.y).rotated(- (_p[3] + _p[8]))
	_p[26] = lerpf(_p[26], 0.21 * _p[9], iris.z) + clampf(eye_axis.x / 14.89, -1.19, 1.19)
	_p[27] = lerpf(_p[27], 0.1 * _p[10], iris.z) + clampf(eye_axis.y / 8.92, -1.35, 1.35)
	var dx:= locks.x - head.x
	var dy:= locks.y - head.y
	var tip:= ends.x - head.x
	for j in [32, 36]:
		_p[j] += 9.0 * dx
		_p[j + 1] += 15.0 * dx + 6.0 * tip
		_p[j + 2] += 22.0 * tip
		_p[j + 3] += 10.0 * dy
	var wind:= cape.x - torso.x
	_p[40] += 18.0 * wind
	_p[41] += 38.0 * wind
	_p[42] += 6.0 * dx
	_p[43] += 11.0 * wind
	_p[44] += 5.0 * dy

static func _g(x: float) -> float:
	return exp(- x * x)

func _dress(x: float, y: float) -> Vector2:
	var q:= _p[0]
	var u:= x - 864.0
	var up:= 1.0 - smoothstep(359.0, 930.0, y)
	var outer:= smoothstep(141.0, 371.0, absf(u)) * smoothstep(389.0, 700.0, y)
	var wind:= outer * smoothstep(418.0, 1012.0, y)
	var hem:= smoothstep(566.0, 1001.0, y)
	var depth:= (113.0 + 62.0 * _g((y - 580.0) / 108.0)) * _g(u / 224.0) * (0.62 + 0.38 * up)
	var yaw:= _p[4] * 0.31
	var z:= sin(yaw) * (depth - 36.0 * outer - 46.0)
	var ripple:= sin(3.0 * q + x * 0.006 + y * 0.003)
	var breath:= _p[1] * _g((y - 574.0) / 165.0) * (1.0 - outer)
	var neck:= (1.0 - smoothstep(275.0, 394.0, y)) * _g(u / 145.0)
	var billow:= 24.0 * sin(3.0 * q - 0.65) + 9.0 * sin(5.0 * q + 0.84)
	var h:= u * (1.0 - (1.0 - cos(yaw)) * (0.6 + 0.4 * up)) * (1.0 + 0.05 * _p[5] * up) + z * (0.45 + 0.55 * up)
	h += wind * (lerpf(_p[40], _p[41] * 0.83 + _p[40] * 0.23, hem) + signf(u) * billow + 14.0 * ripple) + breath * u * 0.012 + neck * (_p[9] * 9.0 + _p[8] * 39.0)
	var v:= y - 854.0 + up * (41.0 * _p[5] - _p[6]) + _p[7] * clampf(u / 190.0, -1.0, 1.0) * up
	v += - breath * 5.0 + outer * (wind * 9.0 * ripple + 5.0 * sin(q * 3.0 + 0.8)) - 16.0 * neck
	var tie:= _g((x - 897.0) / 103.0) * _g((y - 505.0) / 64.0)
	h += (_p[47] * 5.0 + _p[46] * 30.0 + 1.5 * sin(q * 5.0)) * tie
	v += tie * (3.0 * sin(5.0 * q - 1.3) + _p[48] * 10.0)
	return Vector2(908.0 + _p[2], 1026.0 - 0.86 * hem * sin(_p[3]) * h) + Vector2(h, v).rotated(_p[3])

var expression = ""
var speech_time = 0.0
var length_s = 0.0
var vowel = 0.0
var strength = 1.0
var staff_lift = 0.0
var glint = 0.0
var performing = false

func performance(style, t, seconds, level, weight):
	performing = true
	expression = style
	speech_time = t
	length_s = seconds
	vowel = level
	strength = weight

func _gesture(intro: bool, time: float):
	staff_lift = 0.0
	glint = 0.0
	if not performing: return
	var t = speech_time
	var duration = maxf(1.0, length_s)
	var x = t / duration
	var w = strength * smoothstep(0.0, 0.19, t) * (1.0 - smoothstep(duration - 0.13, duration + 0.255, t))
	_p[21] = 0.018
	_p[22] = 0.0
	if expression == "":
		if not intro and _p[29] < 0.03:
			var glance = _g((time - 8.1) / 0.43)
			_p[8] -= 0.043 * glance
			_p[27] -= 0.5 * glance
			_p[11] += 0.3 * glance
			staff_lift = 9.0 * glance
		return
	var beat = _g((t - 0.33) / 0.139)
	var echo = _g((t - 0.69) / 0.18)
	var end_hit = _g((x - 0.79) / 0.115)
	var lift = 0.0
	var shake = 0.0
	var lean = 0.0
	var joy = 0.62
	var brow = 0.2
	var wrist = 0.0
	match expression:
		"welcome":
			var bow = _g((t - 0.46) / 0.28)
			_p[5] += 0.19 * w * bow
			_p[10] += 0.36 * w * bow
			_p[8] += 0.052 * w * end_hit
			lift = 12.0 * echo - 7.0 * bow
			joy = 0.94
			glint = w * end_hit
		"proud":
			lift = 13.0 + 7.0 * beat + 4.0 * echo
			lean = - 0.047
			_p[8] -= w * (0.068 + 0.03 * end_hit)
			_p[10] -= w * (0.46 + 0.12 * beat)
			_p[24] = maxf(_p[24], w * smoothstep(0.53, 0.67, x) * (1.0 - smoothstep(0.77, 0.86, x)))
			_p[28] = lerpf(_p[28], 1.0, w * 0.88)
			brow = 0.46
			joy = 0.97
			glint = w * end_hit
		"success":
			var nod = beat + 0.76 * echo
			lift = -12.0 * nod + 11.0 * _g((t - 0.51) / 0.115) + 6.0
			_p[10] += w * (0.48 * nod - 0.22)
			_p[8] += 0.078 * w * end_hit
			wrist = 0.52 * beat + end_hit
			staff_lift = w * (37.0 * beat + 20.0 * echo)
			joy = 1.0
			brow = 0.54
			glint = w * (beat + 0.76 * echo)
		"refuse":
			shake = 0.63 * sin((t - 0.06) * 10.5) * exp(-1.43 * maxf(0.0, t - 0.47))
			lean = - 0.024 + 0.031 * shake
			_p[8] += w * (0.093 * shake - 0.083 * end_hit)
			_p[28] = maxf(_p[28], 0.94 * w)
			_p[10] += 0.17 * w
			brow = - 0.23
			joy = 0.15 + 0.47 * end_hit
		"think":
			var ponder = smoothstep(0.03, 0.31, t) * (1.0 - smoothstep(0.56, 0.77, x))
			shake = - 0.42 * ponder
			_p[26] = lerpf(_p[26], - 0.71, ponder * w)
			_p[27] = lerpf(_p[27], - 0.95, ponder * w)
			_p[8] -= 0.114 * w * ponder
			_p[10] -= 0.29 * w * ponder
			wrist = 0.9 * ponder
			lift = 14.0 * end_hit
			brow = 0.59
			joy = 0.35 + 0.54 * end_hit
			glint = w * end_hit
		"explain":
			lean = 0.044
			shake = 0.43 * (1.0 - smoothstep(0.49, 0.83, x))
			_p[26] = lerpf(_p[26], 0.94, w * 0.74)
			_p[8] += w * (0.072 - 0.12 * end_hit)
			_p[10] += w * 0.26 * echo
			staff_lift = w * (23.0 + 9.0 * beat)
			wrist = 0.66 * echo
	_p[2] += w * lean * 154.0
	_p[3] += w * lean
	_p[4] += w * shake * 0.4
	_p[6] += w * lift
	_p[9] = clampf(_p[9] * (1.0 - 0.47 * w) + w * shake, -1.14, 1.14)
	_p[10] = clampf(_p[10], -1.11, 1.11)
	_p[11] = lerpf(_p[11], brow, w)
	_p[20] = lerpf(_p[20], joy, w)
	_p[21] = clampf(vowel * 0.98 + 0.014, 0.0, 1.0)
	_p[22] = minf(0.8, vowel * (0.34 + 0.29 * sin(15.9 * t)))
	_p[31] += w * wrist
	var tip = w * (sin(10.5 * (t - 0.2)) * exp(-1.12 * t) * 10.0 + shake * 12.0)
	_p[35] += tip
	_p[39] -= tip
	_p[40] += tip * 0.54
	_p[43] += tip * 0.35

func _arms(intro: bool, time: float, age: float) -> void:
	var q:= _p[0]
	var h:= _p[28]
	var arc:= _p[31]
	var sh_a:= _dress(678, 465)
	var sh_b:= _dress(1050, 467)
	var size:= 1.0 + _p[5] * 0.067
	var s:= size * (1.0 - 0.018 * _p[4])
	var ls:= 0.875 * s
	var rs:= 0.873 * size * (1.0 + 0.03 * _p[4])
	var impact:= h * _g((age - 0.94) / 0.12)
	var wrist:= _dress(711, 562).lerp(_dress(700, 750), h)
	wrist.x += (1.0 - h) * 4.0 * sin(q * 2.0 + 0.6) - 29.0 * arc + 2.0 * impact
	wrist.y += (1.0 - h) * 3.0 * sin(q * 3.0 + 0.2) - 12.0 * arc + 4.0 * impact
	var axis:= deg_to_rad(lerpf(119.4, 137.5, h) + 2.3 * sin(q * 2.0 - 0.45) - 1.8 * impact + 2.4 * arc) + _p[3] * 0.68
	var reach:= acting.reach
	axis = lerp_angle(axis, deg_to_rad(acting.arm.x) + _p[3] * 0.6, reach)
	var elbow:= sh_a + Vector2.from_angle(axis) * (296.0 + 28.0 * h) * s
	var distance:= wrist.distance_to(elbow)
	var spin:= (wrist - elbow).angle()
	var palm:= deg_to_rad(lerpf(-35.2, 23.0, h) + 1.6 * (1.0 - h) * sin(q * 3.0 - 0.4) - 4.0 * arc + 1.7 * impact + 0.7 * _p[30]) + _p[3] * 0.6
	if reach > 0.0:
		spin = lerp_angle(spin, deg_to_rad(acting.arm.y) + 0.36 * _p[3], reach)
		distance = lerpf(distance, acting.arm.w * s, reach)
		wrist = elbow + Vector2.from_angle(spin) * distance
		palm = lerp_angle(palm, deg_to_rad(acting.arm.z) + 0.54 * _p[3], reach)
	var sh:= axis - Vector2(-155, 289).angle()
	var scale_a:= elbow.distance_to(sh_a) / Vector2(155, 289).length()
	var open:= false
	if intro:
		var u:= smoothstep(2.62, 4.54, time)
		var v:= smoothstep(2.76, 4.34, time)
		var old:= sh_a + Vector2(-150, 253).rotated(_p[12] + _p[3] * 0.3) * ls
		old += Vector2(-5, 36).rotated(_p[13]) * ls * (0.6 + 0.4 * _p[15])
		elbow = old.lerp(elbow, v) - Vector2(29, 4) * sin(PI * u)
		sh = (elbow - sh_a).angle() - Vector2(-155, 289).angle()
		scale_a = elbow.distance_to(sh_a) / Vector2(155, 289).length()
		var prior:= Vector2(-220, -231).angle() + _p[13] + TAU
		var rest:= spin
		spin = lerpf(prior, spin, u)
		open = spin > PI * 0.5
		distance = lerpf(Vector2(231, 220).length() * ls * _p[15], distance, u) - 14.0 * sin(PI * u)
		wrist = elbow + Vector2.from_angle(spin) * distance
		if open:
			var spread:= _p[14] + _p[45] * 0.42 + deg_to_rad(193.0) - prior
			palm = spin - deg_to_rad(193.0) + spread * (1.0 - smoothstep(0.025, 0.455, u))
		else:
			palm = spin + (palm - rest) * smoothstep(0.48, 0.94, u)
	var gather:= (1.0 - h)
	var curl_return:= 0.0
	if not open:
		var settle:= smoothstep(3.66, 4.36, time) if intro else 1.0
		var trail:= 5.6 * _g((time - 4.05) / 0.19) - 1.7 * _g((time - 4.39) / 0.105) if intro else 0.0
		if age > 0.0:
			trail += 4.1 * _g((age - 4.84) / 0.25) - 1.1 * _g((age - 5.17) / 0.1)
		var bend:= angle_difference(spin, palm) + deg_to_rad(trail)
		palm = spin + clampf(bend, deg_to_rad(-16.0 - 6.0 * reach), deg_to_rad(17.0 + 10.0 * reach))
		gather *= settle
		curl_return = 6.5 * _g((time - 4.13) / 0.17) if intro else 0.0
		if age > 0.0: curl_return += 5.0 * _g((age - 4.8) / 0.23)
	var contact:= clampf(gather * (1.0 - reach) + acting.together, 0.0, 1.0)
	var thumb:= clampf(0.125 + 0.256 * contact + 0.61 * acting.fold + 0.365 * h, 0.0, 0.87)
	_params[25] = Vector4(thumb, acting.staff_light, acting.spin, contact)
	var flash:= _g((time - 3.01) / 0.28) + 0.35 * _g((time - 1.83) / 0.22) if intro else _g((time - 7.89) / 0.4) + _g((time - 3.88) / 0.36)
	_params[12] = Vector4(_p[48], impact, maxf(flash, glint), 1.0 if open else 0.0)
	_params[13] = Vector4(sh_a.x, sh_a.y, sh, scale_a)
	_params[17] = Vector4(elbow.x, elbow.y, spin, distance)
	var hand_scale:= ls * 1.045 if open else 0.943 * s
	_params[18] = Vector4(wrist.x, wrist.y, palm, hand_scale)
	var length_b:= rs * _p[19]
	var end:= sh_b + Vector2(102, 326).rotated(_p[17] + _p[3] * 0.4) * rs + Vector2(217, -76).rotated(_p[18]) * length_b
	var handle:= Vector2(1479.0 + 0.35 * (end.x - 1360.0) + 35.0 * _p[4] + 65.0 * _p[3], 860.0 + 0.47 * (end.y - 880.0))
	handle.y -= staff_lift
	handle.x += acting.staff_shift
	if handle.x > 1508.0:
		handle.x = 1508.0 + 13.0 * tanh((handle.x - 1508.0) / 13.0)
	var staff_wrist:= handle + Vector2((1267.0 - 1140.0 - 169.62162162) * 1.075, 74.0) * 0.864
	var span:= staff_wrist.distance_to(sh_b)
	var upper:= rs * Vector2(102, 326).length()
	var lower:= length_b * Vector2(217, 76).length()
	var cosine:= (span * span + upper * upper - lower * lower) / (2.0 * span * upper)
	var shoulder_angle:= (staff_wrist - sh_b).angle() + acos(clampf(cosine, -1.0, 1.0)) - Vector2(102, 326).angle()
	var elbow_b:= sh_b + Vector2(102, 326).rotated(shoulder_angle) * rs
	var angle_b:= (staff_wrist - elbow_b).angle() - Vector2(217, -76).angle()
	_params[14] = Vector4(sh_b.x, sh_b.y, shoulder_angle, rs)
	_params[15] = Vector4(elbow_b.x, elbow_b.y, angle_b, staff_wrist.distance_to(elbow_b) / Vector2(217, 76).length())
	_params[16] = Vector4(handle.x, handle.y, axis, s)
	for j in 4:
		var d: Array = DIGITS[j]
		var pressure:= h * (1.0 - 0.04 * _p[30])
		var curl:= float(d[7]) * sin(q * 2.0 + j * 0.7) * 0.44
		_params[21 + j] = Vector4(
			deg_to_rad(lerpf(d[0], d[3], h)) + curl * (1.0 - 0.9 * h),
			deg_to_rad(lerpf(d[1], d[4], pressure) + (1.5 + _p[30] * 2.0) * sin(q * 2.0) + curl_return * (0.23 + 0.08 * j)) + curl,
			deg_to_rad(lerpf(d[2], d[5], pressure) + 2.0 * _p[30] + curl_return * (0.55 + 0.13 * j)) + curl,
			float(d[6]) * (1.0 - 0.103 * h) / 103.0)
		var digit:= _params[21 + j]
		var arc0:= deg_to_rad(- 0.8 + 1.18 * j)
		var rest:= Vector4(arc0, arc0 + 0.046, arc0 + 0.079 + 0.018 * j, digit.w * 0.99)
		digit = digit.lerp(rest, contact)
		if acting.fold > 0.0:
			var curl_to:= Vector4(- 0.035, 0.031, 0.089, 1.0)
			if j > 0:
				curl_to = Vector4(0.18 + 0.056 * j, 0.86 + 0.12 * j, 1.24 + 0.15 * j, digit.w * (0.55 - 0.044 * j))
			digit = digit.lerp(curl_to, acting.fold)
		_params[21 + j] = digit
	if acting.ornament in ["read", "inspect"]:
		acting.anchor = wrist + Vector2(102.0, 3.0).rotated(palm) * hand_scale
	else:
		var first:= _params[21]
		var tip:= Vector2(88, -29.2) + Vector2.from_angle(first.x * 0.42 + first.y * 0.33 + first.z * 0.25) * 99.0 * first.w
		acting.anchor = wrist + tip.rotated(palm) * hand_scale

func solve(intro: bool, time: float, age: float, dt: float, point: Vector2, tracking: bool) -> PackedVector4Array:
	_sample(DATA.intro if intro else DATA.idle, time, _p)
	if not intro:
		if age >= 0.0:
			_apply_response(age)
		_focus(minf(dt, 0.4), point, tracking)
	_gesture(intro, time)
	acting.play(self, intro, time, age, dt)
	for j in 12:
		_params[j] = Vector4(_p[4 * j], _p[4 * j + 1], _p[4 * j + 2], _p[4 * j + 3])
	_arms(intro, time, age)
	var collar:= _dress(864, 366)
	var lean:= _p[3] + _p[8]
	var yaw:= _p[9] * 0.316
	var pitch:= _p[10] * 0.177
	var center:= collar + Vector2(sin(lean) * 152.0 + _p[9] * 6.0 - 6.0, -181.0 + _p[5] * 16.0 + 3.0 * _p[10])
	_params[19] = Vector4(center.x, center.y, yaw, pitch)
	eyes = center + Vector2(204.4 * sin(yaw), 27 * cos(pitch) + 204.4 * cos(yaw) * sin(pitch)).rotated(lean) * 0.575
	var pin:= _dress(912, 521)
	var swing:= (_p[43] * 0.62 + 3.8 * sin(4.0 * _p[0] - 0.75) + _p[3] * 31.0) * 0.022
	_params[20] = Vector4(pin.x, pin.y, _p[3] - swing, 1.0 + 0.017 * _p[5])
	return _params
