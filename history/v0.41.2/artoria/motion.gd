extends RefCounted

const FRAMES: SpriteFrames = preload("res://artoria/frames.tres")
const ANCHOR:= Vector2(110, 178)
const STRIKE_CONTACT:= 0.625
const BEAM_AT:= 0.75
const LENGTH:= {&"idle": 1.7, &"walk": 0.7, &"strike": 0.702, &"np": 1.35}

static func index(key: StringName, seconds: float) -> int:
	var ticks:= maxf(seconds, 0.0) * FRAMES.get_animation_speed(key)
	var count:= FRAMES.get_frame_count(key)
	for i in count - 1:
		var hold:= FRAMES.get_frame_duration(key, i)
		if ticks + 1e-05 < hold:
			return i
		ticks -= hold
	return count - 1

static func texture_at(key: StringName, seconds: float) -> Texture2D:
	return FRAMES.get_frame_texture(key, index(key, seconds))

static func blade(seconds: float) -> Vector4:
	if seconds < 0.275 or seconds >= 0.7:
		return Vector4.ZERO
	if seconds < 0.32:
		return Vector4(14, -95, 62, -82)
	return Vector4(15, -92, 64, -75)
