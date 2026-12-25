extends RefCounted

const PUSH = {
	"arm_heavy": 42.0, "banner": 27.0, "katana": 15.0, "twins": 9.0, "forge": 30.0,
	"keys": 12.0, "chain": 12.0, "gun": 7.0, "lily": 15.0, "ink": 6.0, "break": 6.0,
	"trace": 8.0, "gate": 10.0, "well": 5.0, "axis": 17.0, "wings": 13.0,
	"dial": 7.0, "seal": 26.0, "bounce": 8.0, "storm": 15.0, "dart": 6.0,
	"ward": 38.0, "familiar": 14.0, "np": 42.0, "ice": 3.0, "burn": 3.0
}
const HEAVY = ["arm_heavy", "banner", "katana", "forge", "ward"]
var stop = 0.0
var next_stop = -1.0
var next_crit = -1.0
var next_hit = -1.0
var clock = 0.0
var end_age = -1.0
var end_at = Vector2.ZERO
var scale = 1.0
var sparks = []

func force(s, e, id, critical, amount = 0.0):
	if e.pot or e.get("pillar", false) or e.h <= 0 or e.get("dash", {}): return
	var factor = 1.0
	if e.boss:
		if s.boss.get("spell", {}): return
		factor = 0.055
	elif e.k >= 3:
		if e.get("dash", {}) or e.v == 0: return
		factor = 0.21
	elif e.k == 2: factor = 0.77
	var u = (e.pos - s.p.pos).normalized()
	if u == Vector2.ZERO: u = Vector2.from_angle(s.heading if s.heading != null else (0.0 if s.p.face > 0 else PI))
	var d = (amount if amount > 0.0 else PUSH.get(id, 7.0)) * (1.0 + 0.06 * s.potency.heal) * factor
	if critical: d *= 1.27
	var prior: Vector2 = e.get("recoil", Vector2.ZERO)
	e.recoil = (prior + u * d).limit_length(50.0 * factor)

func contact(s, e, id, crit, push = 0.0):
	force(s, e, id, crit, push)
	var offset: Vector2 = e.pos - s.p.pos
	if absf(offset.x) > 620 or absf(offset.y) > 383: return
	var big = id in HEAVY or push >= 18.0
	var dead = e.h <= 0
	e.flare_until = maxf(e.get("flare_until", 0.0), clock + (0.105 if crit else 0.074))
	e.impact_kind = id
	if dead and id == "np" and e.boss and end_age < 0:
		end_age = 0.0
		end_at = e.pos
		stop = 0.063
		s.events.append("finisher")
	if id == "np": return
	if (big or crit) and s.t >= next_stop and not s.np and (dead or crit or e.k >= 3):
		stop = 0.039 if big else 0.021
		next_stop = s.t + (0.54 if id == "katana" else 0.42)
	if crit and s.t >= next_crit:
		next_crit = s.t + 0.25
		s.events.append("critical")
	elif s.t >= next_hit and id not in ["ice", "burn", "well", "ink", "lily"]:
		next_hit = s.t + (0.23 if big else 0.29)
		s.events.append("steel_hit" if big else "missile_hit")
	if (dead or crit or big) and sparks.size() < 36 and clock >= e.get("flash_at", 0.0):
		e.flash_at = clock + 0.08
		sparks.append({"at": clock, "pos": e.pos, "a": offset.angle(), "crit": crit, "type": id, "kill": dead})

func motion(e, d):
	if not e.has("recoil"): return
	var move = e.recoil * minf(1.0, d * 24.0)
	e.pos += move
	e.recoil -= move
	if e.recoil.length_squared() < 0.06: e.erase("recoil")

func animation_tick(d):
	clock += d
	while sparks and clock - sparks[0].at > 0.29: sparks.pop_front()

func presentation_dt(dt):
	if stop > 0:
		var skip = minf(stop, dt)
		stop -= skip
		dt -= skip
	if end_age >= 0.0:
		end_age += dt
		var phase = clampf(end_age / 0.64, 0.0, 1.0)
		scale = 1.0 + 0.12 * sin(PI * phase)
		if phase >= 1.0:
			end_age = -1.0
			scale = 1.0
		else: dt *= 0.24 + 0.76 * smoothstep(0.44, 1.0, phase)
	return dt
