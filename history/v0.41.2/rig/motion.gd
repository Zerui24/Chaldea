extends RefCounted

const STYLES = ["greatsword", "katana", "paired", "standard"]
const CONTACT = [0.635, 0.515, 0.58, 0.575]
const TIP = [67.0, 56.0, 34.0, 77.0]
const DURATION = [0.99, 0.7, 0.87, 1.04]
const GEARS = ["双手剑", "单手刀", "双刀", "旗枪"]
const TRACKS = [
	[
		[0.0, -15.0, 14.0, -159.0], [0.09, -16.0, 15.0, -161.0], [0.23, -17.0, -8.0, -105.0],
		[0.39, -5.0, -28.0, -9.0], [0.48, -2.0, -31.0, 0.0], [0.53, -2.0, -30.0, 0.0],
		[0.57, -6.0, -28.0, -35.0], [0.61, -18.0, -19.0, -115.0], [0.635, -23.0, 0.0, -176.0],
		[0.685, -19.0, 14.0, -224.0], [0.762, -17.0, 14.0, -228.0], [0.9, -16.0, 16.0, -188.0],
		[1.0, -15.0, 14.0, -159.0]
	], [
		[0.0, -6.0, 1.0, -22.0, -11.0, 10.0, -172.0], [0.16, 1.0, 0.0, -27.0, -14.0, 9.0, -165.0],
		[0.335, 6.0, 5.0, -10.0, -15.0, 6.0, -163.0], [0.405, 1.0, 7.0, -182.0, -14.0, 6.0, -162.0],
		[0.515, -28.0, 2.0, -178.0, 5.0, 15.0, -179.0], [0.59, -28.0, 2.0, -178.0, 9.0, 18.0, -181.0],
		[0.73, -16.0, 4.0, -185.0, -1.0, 15.0, -174.0], [0.815, -4.0, 5.0, -190.0, -8.0, 11.0, -170.0],
		[0.89, -4.0, 4.0, -20.0, -10.0, 11.0, -170.0], [1.0, -6.0, 1.0, -22.0, -11.0, 10.0, -172.0]
	], [
		[0.0, 8.0, 25.0, -220.0, -17.0, 21.0, -208.0], [0.14, 11.0, 19.0, -252.0, -17.0, 17.0, -190.0],
		[0.3, 16.0, -5.0, -325.0, -20.0, 8.0, -167.0], [0.4, 3.0, -16.0, -404.0, -26.0, 6.0, -179.0],
		[0.49, -12.0, -12.0, -476.0, -22.0, 17.0, -203.0], [0.58, -25.0, 4.0, -545.0, -17.0, 15.0, -146.0],
		[0.638, -21.0, 13.0, -574.0, -25.0, 0.0, -110.0], [0.695, -17.0, 19.0, -594.0, -12.0, -11.0, -63.0], [0.78, -8.0, 24.0, -612.0, -21.0, -4.0, -122.0],
		[0.91, 6.0, 25.0, -593.0, -15.0, 16.0, -190.0], [1.0, 8.0, 25.0, -580.0, -17.0, 21.0, -208.0]
	], [
		[0.0, -13.0, 14.0, -90.0], [0.14, -14.0, 12.0, -82.0], [0.32, -14.0, 5.0, -92.0],
		[0.455, -11.0, -4.0, -143.0], [0.575, -20.0, 0.0, -177.0], [0.64, -19.0, 3.0, -181.0],
		[0.735, -17.0, 8.0, -192.0], [0.84, -14.0, 12.0, -142.0], [1.0, -13.0, 14.0, -90.0]
	]
]

static func handles(style: int, t: float) -> Array:
	var rows = TRACKS[style]
	var hi = 1
	while hi < rows.size() - 1 and rows[hi][0] < t: hi += 1
	var left = rows[hi - 1]
	var right = rows[hi]
	var amount = clampf((t - left[0]) / (right[0] - left[0]), 0.0, 1.0)
	var out = [t]
	for j in range(1, left.size()):
		if style == 1 and j == 3 and hi in [3, 8]: out.append(left[j] if t < (0.377 if hi == 3 else 0.86) else right[j])
		else: out.append(lerpf(left[j], right[j], amount))
	return out

static func gait(t: float, amplitude: float) -> Vector2:
	var f = fposmod(t, 1.0)
	if f < 0.55: return Vector2(lerpf(- amplitude, amplitude, f / 0.55), 0)
	var q = (f - 0.55) / 0.45
	return Vector2(lerpf(amplitude, - amplitude, smoothstep(0.0, 1.0, q)), -6.8 * sin(q * PI))

static func targets(spec, style: int, clip: String, t: float) -> Dictionary:
	var walking = clip == "walk"
	var striking = clip == "strike" or clip == "np"
	var f = clampf(t, 0.0, 1.0) if striking else 0.0
	var beat = CONTACT[style]
	var lunge = smoothstep(beat - 0.24, beat + 0.02, f) * (1.0 - smoothstep(beat + 0.13, 1.0, f))
	var back = sin(PI * smoothstep(0.03, beat - 0.055, f))
	var cycle = TAU * t
	var wind = sin(PI * f)
	var breath = 0.0 if striking else (sin(cycle * 2.0) * 0.85 if walking else 0.58 * sin(cycle))
	var hip = Vector2(-6.6 * lunge + back, - spec.hip_height + 0.48 * breath + 3.1 * lunge)
	var root = Vector2(hip.x - 1.5 - 4.0 * lunge + 1.8 * back - 1.2 * int(walking), hip.y - 24.1 + 0.52 * breath + 2.35 * lunge - 1.8 * back)
	var chin = root + Vector2(-1.15, - (100.0 - 100.0 / spec.heads - spec.hip_height - 24.1))
	var a = handles(style, f)
	var rest = Vector2.ZERO
	if walking: rest = Vector2(0.95 * sin(cycle - 0.41), 0.47 * cos(cycle - 0.1))
	var main = root + Vector2(a[1], a[2]) + rest
	var angle = deg_to_rad(a[3] + (1.4 * sin(cycle - 0.55) if walking else 0.0))
	var both = style == 0 or style == 3
	var off = main + Vector2.from_angle(angle) * spec.hand_gap if both else root + Vector2(a[4], a[5]) - rest * 0.68
	var off_angle = angle if both else deg_to_rad(a[6]) - 0.028 * rest.x
	var front = Vector2(-10.0 - 13.0 * lunge, -4.0 - 2.2 * wind)
	var rear = Vector2(11.0, -4.0)
	if walking:
		front = Vector2(-3.5, -4) + gait(t, spec.pace)
		rear = Vector2(3.5, -4) + gait(t + 0.5, spec.pace)
	elif striking: front.y = -4.0 - 3.1 * sin(PI * smoothstep(beat - 0.3, beat, f)) - 1.8 * sin(PI * smoothstep(beat + 0.2, 1.0, f))
	return {"hip": hip, "body": root, "neck": chin, "main": main, "off": off, "angle": angle, "off_angle": off_angle,
		"rear": rear, "front": front, "both": both, "roll": style == 3 and f > 0.245 and f < 0.918,
		"sway": 0.14 + 0.37 * wind + 0.31 * int(walking) + 0.073 * sin(cycle - 0.43), "phase": t, "wind": wind,
		"grip_change": style == 1 and f >= 0.377 and f < 0.86}
