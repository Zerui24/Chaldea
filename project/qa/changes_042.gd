extends RefCounted

const Legacy = preload("res://qa/changes_040.gd")
const Staff = preload("res://battle/staff.gd")

static func audit(check):
	var account = Profile.account
	var numbers = Profile.prefs.numbers
	Profile.prefs.numbers = false
	ownership(check)
	geometry(check)
	fight(check)
	interruptions(check)
	Profile.account = account
	Profile.prefs.numbers = numbers
	print("0.42.0 independent weapon slots, five-card capacity, sweep geometry, motion and one-hit checks completed")

static func ownership(check):
	var unique = {}
	for i in Lib.roster.size():
		var s = Legacy.run_for(i)
		var id = s.hero.weapon
		var item = Lib.by_id[id]
		var tag = " / " + s.hero.id
		check.call(id == s.weapon_slot and item.slot == "weapon" and item.owner == s.hero.id and not unique.has(id), "personal weapon" + tag)
		unique[id] = true
		check.call(s.gear[id] == 1 and s.offense() == [id] and s.slots[0].is_empty() and s.slots[1].is_empty(), "free initial weapon" + tag)
		check.call(not s.can_offer("oath") and not s.gear_slot("oath") and not s.gear.has("oath") and not Lib.groups[0].has(id), "separate pool" + tag)
		var count = s.bans
		s.cards = [id]
		s.mode = "choose"
		s.excluding = true
		s.choose(0)
		check.call(s.bans == count and not s.excluded and s.gear[id] == 1, "cannot ban personal weapon" + tag)
		s.mode = "play"
		s.excluding = false
		s.cards.clear()
		var partner = Lib.recipes[id][0]
		for group in 2:
			var pool = Lib.groups[group].filter(s.can_offer)
			if group == 1:
				pool.erase(partner)
				pool.push_front(partner)
			for key in pool.slice(0, 5):
				for j in 6: s.gear_slot(key)
			check.call(s.slots[group] == pool.slice(0, 5) and not s.gear_slot(pool[5]) and not s.can_offer(pool[5]), "hard cap on generic slots " + str(group) + tag)
		check.call(s.equipped().size() == 11 and s.offense().size() == 6 and s.can_offer(id) and s.other_card() == id, "weapon still upgrades when full" + tag)
		s.start_wheel()
		check.call(s.roll.prizes.count(id) == 1 and not s.roll.only_qp, "BB recognizes weapon after other ten maxed" + tag)
		s.advance_wheel()
		check.call(s.gear[id] == 2 and s.slots[0].size() == 5, "BB upgrades weapon exactly once" + tag)
		for j in 4: s.gear_slot(id)
		s.t = 151.0
		check.call(s.fusions().has(id) and s.slots[0].size() == 5 and s.weapon_slot == id, "fully equipped fusion" + tag)
	check.call(unique.size() == 9 and Lib.roster[0].weapon == "arm_great" and Lib.motions.saber[0].base == "great", "nine weapons and Saber greatsword")
	check.call(not Lib.forms.has("lancelot_cut") and Lib.motions.lancelot.size() == 1 and Lib.motions.lancelot[0].shape == "staff", "only long staff for Lancelot")
	check.call(Lib.motions.mash[0].shape != "staff" and Lib.weapons.types.heavy.period == 1.2, "shield parameters untouched")

static func geometry(check):
	for j in 16:
		var angle = j * TAU / 16.0
		for radius in [248.0, 283.0, 422.0]:
			var view = Staff.aim(angle, radius)
			var tag = "%d/%d" % [j, int(radius)]
			var contact = Staff.segment(Staff.CONTACT, view)
			check.call(contact[2].distance_to(Vector2.from_angle(angle) * radius) < 0.001, "tip ends at full range " + tag)
			var attached = true
			var continuous = true
			var prev = Staff.segment(Staff.FIRST, view)
			for n in range(Staff.FIRST, Staff.LAST + 1):
				var q = Staff.pose("strike", n, view)
				var geometry_now = Staff.segment(n, view)
				for hand in [q.base, q.lead]:
					if Geometry2D.get_closest_point_to_segment(hand,q.tail,q.tip).distance_to(hand) > 0.001: attached = false
				# Independent conversion of the two local endpoints to screen space.
				for idx in [0,2]:
					var end = q.tip if idx == 2 else q.tail
					var screen = end * Vector2(-view.face, 1) * 0.5 * 1.17 + Vector2(0, 47 * 1.17)
					if screen.distance_to(geometry_now[idx]) > 0.001: attached = false
				for f in [0.2,0.5,0.8]:
					var a = prev[0].lerp(geometry_now[0], f)
					var b = prev[2].lerp(geometry_now[2], f)
					for u in [0.0, 0.1, 0.5, 0.9, 1.0]:
						if not Staff.swept(a.lerp(b,u), prev, geometry_now, 3.0): continuous = false
				prev = geometry_now
			check.call(attached, "hands, shaft and collision stay registered " + tag)
			check.call(continuous, "no skipped sections between frames " + tag)
	var a = [Vector2(-40,0), Vector2.ZERO, Vector2(160,0)]
	var b = [Vector2(0,-40), Vector2.ZERO, Vector2(0,160)]
	check.call(Staff.swept(Vector2(55,65), a,b,3) and Staff.swept(Vector2(-15,-15), a,b,3), "both ends of the sweep collide")
	check.call(not Staff.swept(Vector2(-20,30),a,b,3) and not Staff.swept(Vector2(50,-15),a,b,3), "no phantom triangles at the grip")
	check.call(Staff.swept(Vector2(163,0),a,a,3) and not Staff.swept(Vector2(164,0),a,a,3), "stationary end cap")

static func fight(check):
	for j in 12:
		var angle = j * TAU / 12
		var u = Vector2.from_angle(angle)
		var side = Vector2(-u.y,u.x)
		for fps in [1, 15, 60, 144]:
			var s = Legacy.run_for(7)
			if j % 2: s.gear_slot("area")
			if j % 3 == 1:
				for i in 5: s.gear_slot(s.weapon_slot)
			if j % 3 == 2:
				for i in 6: s.gear_slot("mirror")
			var move = s.main_hand.move_for(s)
			var radius = s.main_hand.reach(s, move)
			var view = Staff.aim(angle,radius)
			var hit = Legacy.target(s,u * (radius - 1.0))
			s.main_hand.start(s)
			var c = s.attack
			var wing = Legacy.target(s, Staff.segment(46,view)[2])
			var mid = Legacy.target(s, Staff.segment(53,view)[2].lerp(Staff.segment(53,view)[1],0.37))
			var far = Legacy.target(s,u * (radius + 28.0))
			var miss = Legacy.target(s,side * 156.0)
			var expected = s.p.atk * s.main_hand.power(s,move)
			var np = s.p.charge * c.delay
			var steps = 1 if fps == 1 else ceili(c.duration * fps)
			for k in steps: s.main_hand.advance(s, c.duration/steps)
			var tag = "%d degrees %d ticks/s" % [j*30,fps]
			check.call(not s.attack and c.staff_seen.size() == 3 and c.seen.size() == 3, "only contacts are counted " + tag)
			check.call(is_equal_approx(hit.max-hit.h,expected) and is_equal_approx(wing.max-wing.h,expected) and is_equal_approx(mid.max-mid.h,expected), "one full hit per enemy " + tag)
			check.call(far.h == far.max and miss.h == miss.max, "off path and over range unharmed " + tag)
			check.call(absf(s.p.np-np) < 0.00002, "NP only once " + tag)

static func interruptions(check):
	var s = Legacy.run_for(7)
	var target = Legacy.target(s,Vector2(-181,0))
	s.main_hand.start(s)
	var c = s.attack
	check.call(c.duration == 1.8 and is_equal_approx(s.main_hand.power(s,c.move),4.06), "heavy timing and damage")
	s.main_hand.advance(s, c.duration * 43.1 / 116)
	check.call(not c.hit and target.h == target.max, "windup cannot hit")
	s.main_hand.interrupt(s)
	s.attack = {}
	s.cd = 1.0
	s.main_hand.advance(s,0.5)
	check.call(s.main_hand.cursor == 0 and target.h == target.max, "cancelled swing cannot hit")
	s.main_hand.start(s)
	c = s.attack
	s.main_hand.advance(s, c.duration*44.5/116)
	var angle = c.angle
	var mid = Staff.segment(46,c.staff_view)[2]
	target.pos = Vector2(100,165)
	s.p.pos += Vector2(13,4)
	var moving = Legacy.target(s,mid + s.p.pos)
	s.main_hand.advance(s,c.duration*2/116)
	check.call(c.angle == angle and target.h == target.max and moving.h < moving.max, "aim stays locked and follows the moving player")
	var point = Staff.segment(46,c.staff_view)[1] + s.p.pos
	var passing = Legacy.target(s,point + Vector2(0,72))
	s.main_hand.advance(s,0.0001)
	passing.pos = point - Vector2(0,72)
	s.main_hand.advance(s,0.0001)
	check.call(passing.h < passing.max, "moving target crosses held shaft between ticks")
	s.main_hand.advance(s, c.duration*0.2)
	var late = Legacy.target(s, s.p.pos + Staff.segment(76,c.staff_view)[2])
	s.main_hand.advance(s, c.duration - c.time)
	check.call(late.h == late.max, "recovery cannot hit")
	var empowered = Legacy.run_for(7, true)
	var victim = Legacy.target(empowered, Vector2(-100,0))
	empowered.skill.fury = 2
	empowered.main_hand.cursor = 2
	empowered.main_hand.start(empowered)
	var last = empowered.attack
	empowered.main_hand.advance(empowered, last.duration*46/116)
	check.call(victim.h == victim.max and not empowered.skill.audit.has("shock"), "talent does not fire during the rear sweep")
	empowered.main_hand.advance(empowered, last.duration*11/116)
	check.call(empowered.skill.audit.get("shock",0) == 1 and last.staff_seen.has(victim.uid), "talent wave appears at forward contact")
	empowered.main_hand.advance(empowered,last.duration-last.time)
	check.call(empowered.skill.audit.shock == 1, "one talent wave")
