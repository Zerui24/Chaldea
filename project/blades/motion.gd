extends RefCounted

const CLIPS = {
	"emiya": preload("res://blades/emiya/frames.tres"),
	"okita": preload("res://blades/okita/frames.tres")
}
const FOOT = {"emiya": Vector2(133, 169), "okita": Vector2(89, 114)}
const SIZE = {"emiya": 0.78125, "okita": 1.0}
const STRIKE = {"emiya": 0.83, "okita": 0.49}

static func local_time(id: String, key: String, phase: float, ctx: Dictionary) -> float:
	match key:
		"walk": return phase * 0.7
		"idle": return phase * 1.7
		"np":
			if id == "okita":
				if ctx.has("echo_tint"): return 0.42
				if ctx.has("landing") and ctx.age < 0.14 and ctx.pos.distance_squared_to(ctx.landing) > 1.0:
					return 0.335 + 0.115 * smoothstep(0.0, 0.1, ctx.age)
			return ctx.get("age", phase * 1.35)
		"strike":
			if not ctx.has("time"): return phase * STRIKE[id]
			var t: float = ctx.time
			if id == "emiya" or t <= 0.1: return t
			var last: float = ctx.get("duration", 0.49) - 0.18
			if t >= last: return 0.31 + t - last
			return remap(t, 0.1, last, 0.1, 0.31)
	return 0.0

static func frame_at(id: String, key: StringName, seconds: float) -> int:
	var frames: SpriteFrames = CLIPS[id]
	var ticks:= maxf(0.0, seconds) * frames.get_animation_speed(key)
	var count:= frames.get_frame_count(key)
	for i in count - 1:
		var hold:= frames.get_frame_duration(key, i)
		if ticks + 1e-05 < hold: return i
		ticks -= hold
	return count - 1

static func pose(id: String, key: StringName, phase: float, ctx: Dictionary) -> Texture2D:
	var t:= local_time(id, key, phase, ctx)
	return CLIPS[id].get_frame_texture(key, frame_at(id, key, t))
