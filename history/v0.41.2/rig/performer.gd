extends "res://rig/humanoid.gd"

signal contact(clip: String, main: Transform2D, off: Transform2D)
signal recovered(clip: String)
var _clip = ""
var _elapsed = 0.0
var _duration = 0.0
var _at = 0.0
var _released = false
var _loop = 0.0
var _walking = false
var _locked_face = -1

func strike(special = false, seconds = 0.0, hit_phase = -1.0) -> bool:
	if not initialized or _clip != "": return false
	_clip = "np" if special else "strike"
	_elapsed = 0.0
	_duration = seconds if seconds > 0 else Motion.DURATION[style]
	_at = Motion.CONTACT[style] if hit_phase < 0 else clampf(hit_phase, 0.0, 1.0)
	_released = false
	_locked_face = face
	pose(style, _clip, 0.0, face)
	return true

func stop():
	_clip = ""
	_loop = 0.0
	_walking = false
	pose(style, "idle", 0.0, face)

func advance(delta: float, moving = false, direction = 0):
	if not initialized: return
	var dt = maxf(delta, 0.0)
	if _clip != "":
		_elapsed += dt
		if not _released and _elapsed >= _at * _duration:
			_released = true
			pose(style, _clip, _at, _locked_face)
			contact.emit(_clip, mounts.edge.global_transform, mounts.off_edge.global_transform if style == 2 else mounts.off_grip.global_transform)
			if not _clip: return
		if _elapsed < _duration:
			pose(style, _clip, _elapsed / _duration, _locked_face)
			return
		dt = _elapsed - _duration
		var previous = _clip
		_clip = ""
		pose(style, previous, 1.0, _locked_face)
		recovered.emit(previous)
		if _clip: return
		_loop = 0.0
	if moving != _walking: _loop = 0.0
	_walking = moving
	_loop = fposmod(_loop + dt / (0.83 if moving else 2.42), 1.0)
	pose(style, "walk" if moving else "idle", _loop, face if direction == 0 else direction)
