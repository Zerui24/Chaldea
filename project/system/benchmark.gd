extends RefCounted

const Run = preload("res://battle/run.gd")
const WARM_UP = 2.0
const DURATION = 12.0
var run
var origin
var elapsed = 0.0
var last = 0
var done = false
var frames = PackedFloat32Array()
var average = 0.0
var slow = 0.0
var tick_ms = 0.0
var peak = 0
var start_width = 0
var last_width = 0
var sim_cost = 0
var sim_ticks = 0

func _init(page_name, width):
	origin = page_name
	start_width = width
	last_width = width
	run = Run.new(4, 0, 20261221)
	run.enemies.clear()
	run.level = 59
	run.sector = 7
	run.t = 1118.0
	run.p.face = -1
	for id in [run.hero.weapon, "gate", "forge", "ink", "chain", "keys", "vinci", "mirror", "haste", "area", "duration"]:
		for i in 6: run.gear_slot(id)
	run.fused = {run.hero.weapon: true, "chain": true}
	refill()
	for j in 105:
		var a = TAU * j * 0.3856
		run.loot.append({"pos": Vector2(447 * cos(a), 211 * sin(a)) * (1 - j % 5 * 0.122), "pull": false, "double": true, "val": 2.0})
	for j in 4: run.pot(Vector2.from_angle(j * 1.57) * 244)

func refill():
	while run.enemies.size() < int(Lib.cfg.fieldCap):
		var e = run.troop(380)
		var a = e.uid * 2.39996
		var b = run.rng.randf_range(0.33, 1.02)
		e.pos = run.p.pos + Vector2(520 * cos(a), 251 * sin(a)) * b
		e.cool = run.rng.randf_range(0.01, 2.1)
	peak = maxi(peak, run.enemies.size())

func step(dt):
	if done: return
	var t0 = Time.get_ticks_usec()
	var motion = Vector2.from_angle((run.t - 1118.0) * 1.47) if fposmod(run.t - 1118.0, 1.77) < 1.3 else Vector2.ZERO
	run.tick(dt, motion)
	refill()
	sim_cost += Time.get_ticks_usec() - t0
	sim_ticks += 1

func sample(width):
	if done: return
	var stamp = Time.get_ticks_usec()
	if last:
		var ms = (stamp - last) * 0.001
		if elapsed >= WARM_UP: frames.append(ms)
		elapsed += ms * 0.001
	last = stamp
	last_width = width
	if elapsed >= WARM_UP + DURATION and frames.size() > 1:
		done = true
		var total = 0.0
		for f in frames: total += f
		frames.sort()
		average = 1000.0 * frames.size() / maxf(1.0, total)
		slow = frames[clampi(ceili(0.95 * frames.size()) - 1, 0, frames.size() - 1)]
		tick_ms = sim_cost * 0.001 / maxi(1, sim_ticks)
		print("BENCH frames=", frames.size(), " fps=", snappedf(average, 0.01), " p95=", snappedf(slow, 0.01), " logic_ms=", snappedf(tick_ms, 0.01), " peak=", peak, " resolution=", start_width, "->", last_width)

func suggestion():
	if average >= 55 and slow < 24: return "当前画质运行流畅"
	if average >= 44 and slow < 34: return "建议使用自动画质，减少密集战斗中的波动"
	return "建议使用流畅画质，关闭伤害数字并尝试小窗口"
