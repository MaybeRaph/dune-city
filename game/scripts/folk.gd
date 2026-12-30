class_name Folk
## The rules of the desert people. They have always lived here, behind a door in the rock that nobody sees (`hold`), and they watch what a refuge does. Every few days
## some of them come and stand at its edge, and the player says how they are met. What they think of the refuge is one number (`bond`), and at three points they share
## something: how to weave suits that keep a body's water, how to walk without rhythm, and how to ride the worm. Plain numbers and fixed steps, all kept in Refuge.
## The desert is that of the films: water is the gift that counts, whoever calls the worm calls it on everyone, and the teeth of a worm belong to the desert.
const LEVELS := [
	{name = "Strangers", at = 0.0, brings = "", word = ""},
	{name = "Known", at = 20.0, brings = "Their door, trade, and weaving halls for dew suits", word = "The desert people know you now. They have shown you their door, and how to weave suits that keep a body's water."},
	{name = "Guests", at = 50.0, brings = "Sand tents, walking without rhythm, and a guide for every convoy", word = "You are guests of the desert people. They have shown your people how to lie out a storm under the sand and how to walk without rhythm, and one of them will go with every convoy."},
	{name = "Friends", at = 80.0, brings = "Riding the worm to your city", word = "The desert people call you friends. With hooks made of worm teeth, they will teach your people to ride the worm."}]
const WORST := -30.0
const WRONGED := -9.0           # below this they come by night, for water
const WAITS := 900              # steps they stand there for an answer
const LEAVE := 34.0             # metres from the hearth where they stop
const STRIDE := 0.8             # metres a step: they are quick on their feet, and no worm hears them
const VOW := 3                  # days of quiet they ask for
const KEPT := 16.0              # what they think of a promise that was kept
const BROKEN := -12.0           # and of one that was not
const STIRRED := -3.0           # and of every worm the refuge wakes
const TOOTH := 7.0              # and of each tooth that comes back to them
const SOLD := -6.0              # and of each that goes to the city
const FOUND := 13.0             # and of someone brought home from the sand
const GIFT := 60                # water a party carries to their door
const THANKS := 9.0             # what they think of that, less each time in a row
const FADES := 0.25             # a day: how soon such a gift is a gift again
const TRADE := 8                # suits they give for as much water
const HOOKS := 4                # teeth in a set of hooks for one crew of riders
const FORGE := 60               # and the supplies it takes
const NEAR := 120.0             # metres their door is from the hearth, at least
const LIKES := 270.0            # and how long the walk there should be
## What brings them, what the player may answer, and what that costs and changes. Everything they ask for grows with the refuge (measure).
const KINDS := {
	thirst = {n = 3, title = "Strangers stand at your rock", text = "Three people of the desert. Their water is gone. They don't ask for any.", answers = [
		{how = "water", words = "Give them water", water = 40, bond = 10.0}, {how = "more", words = "Water, and food for the way", water = 40, supplies = 40, bond = 14.0}, {how = "no", words = "Send them away", bond = -8.0}]},
	hurt = {n = 4, title = "They bring someone who is hurt", text = "A storm caught her in the open. Spice in water would bring her back.", answers = [
		{how = "spice", words = "Give her spice and water", spice = 10, water = 20, bond = 13.0}, {how = "bed", words = "Give her a bed and water", water = 20, bond = 6.0}, {how = "no", words = "Send them on", bond = -8.0}]},
	vow = {n = 3, title = "They speak of your noise", text = "What your refuge calls out of the sand comes to their door too. They ask you for three quiet days.", answers = [
		{how = "vow", words = "Promise it", bond = 0.0}, {how = "gift", words = "Give them water for their trouble", water = 50, bond = 5.0}, {how = "no", words = "Tell them to get used to it", bond = -8.0}]},
	teeth = {n = 5, title = "They have seen the teeth", text = "The teeth of a worm belong to the desert, they say. They would carry them home.", answers = [
		{how = "give", words = "Give the teeth back", bond = 0.0}, {how = "no", words = "Keep them", bond = -4.0}]},
	barter = {n = 5, title = "Traders from the rock", text = "They lay out what they have in the shade, and look at your cisterns.", answers = [
		{how = "suits", words = "Water for dew suits", water = 40, suits = 5, bond = 2.0}, {how = "spice", words = "Water for spice", water = 40, gives = 35, bond = 2.0}, {how = "no", words = "Nothing today", bond = 0.0}]},
	lead = {n = 1, title = "One of them knows a place", text = "She has seen something out in the sand that your people would want. She is thirsty.", answers = [
		{how = "lead", words = "Give her water, and let her show you", water = 20, bond = 3.0}, {how = "no", words = "Not today", bond = 0.0}]},
	stay = {n = 4, title = "Some of them would stay", text = "Four of their young want to see how you live. They would sleep here, and work.", answers = [
		{how = "yes", words = "Give them beds", people = 4, bond = 4.0}, {how = "no", words = "There is no room", bond = -2.0}]}}
const IGNORED := {thirst = -3.0, hurt = -4.0, vow = -2.0, teeth = -2.0, barter = 0.0, lead = 0.0, stay = 0.0}
static func level(s: Refuge) -> int:
	if s.bond < WRONGED: return -1
	var n := 0; for i in LEVELS.size(): if s.bond >= LEVELS[i].at: n = i
	return n
static func named(s: Refuge) -> String: var n := level(s); return "Wronged" if n < 0 else LEVELS[n].name
## How far it is to the next level, 0 to 1.
static func share(s: Refuge) -> float:
	var n := level(s); if n < 0: return 0.0
	return 1.0 if n >= LEVELS.size() - 1 else clampf((s.bond - LEVELS[n].at) / (LEVELS[n + 1].at - LEVELS[n].at), 0.0, 1.0)
static func measure(s: Refuge, n: float) -> int: return roundi(n * (1.0 + 0.5 * s.stage) / 5.0) * 5 if n >= 5.0 else int(n)

# ---- what they think ----
static func feel(s: Refuge, by: float) -> void:
	if by == 0.0: return
	var was := level(s); s.bond = clampf(s.bond + by, WORST, 100.0); var now := level(s); if now == was: return
	if now > s.taught: s.taught = now; s.map_changed = true; s._say(1, LEVELS[now].word)
	elif now < was: s._say(1, "You have wronged the desert people. They will not forget it soon." if now < 0 else "The desert people trust you less now. To them you are %s again." % ["strangers", "known", "guests"][now])
## A worm came because of the refuge.
static func woken(s: Refuge) -> void:
	if s.hold.is_empty(): return
	if s.vow.is_empty(): feel(s, STIRRED if s.taught > 0 or s.bond > 0.0 else 0.0); return
	s.vow = {}; s._say(1, "You promised the desert people quiet, and a worm has come."); feel(s, BROKEN)

# ---- where they live ----
## Looks for a cliff that could hide a door, some at a time: far enough from the hearth, and not too long a walk.
static func _seek(s: Refuge) -> void:
	const SIDE := 57; const FROM := 112; const STEP := 4
	var fire := s.middle(s.hearth())
	for n in 40:
		if s.sought >= SIDE * SIDE: _settle(s); return
		var at := Vector2i(FROM + s.sought % SIDE * STEP, FROM + s.sought / SIDE * STEP); s.sought += 1; var m := Vector2((at.x + 0.5) * Sim.CELL - Sim.HALF, (at.y + 0.5) * Sim.CELL - Sim.HALF); var far := m.distance_to(fire); if far < NEAR or far > Refuge.LONGEST: continue
		var f := s.plot("rockhall", at); if not f.fits or s._nearest(f.area) < 14: continue
		var d := door(f.area, f.q); var long := 0.0; var from := d; for w in s.trail(d): long += from.distance_to(w); from = w
		if long < NEAR or long > Refuge.LONGEST * 1.3: continue
		var off := absf(long - LIKES) + (1.0 - _rock(s, f.area, f.q)) * 150.0; if s.maybe.is_empty() or off < s.maybe.off: s.maybe = {off = off, x = d.x, z = d.y, area = f.area, q = f.q}
## How much of the ground right behind and beside its back is steep rock: against a real cliff nobody notices a door.
static func _rock(s: Refuge, r: Rect2i, q: int) -> float:
	var out: Vector2i = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)][q]; var side := Vector2i(out.y, out.x); var m := r.get_center() - out * ((r.size.y if q % 2 == 0 else r.size.x) / 2); var n := 0; var all := 0
	for i in range(-5, 6): for j in range(-1, 5): var c := m + side * i - out * j; all += 1; n += s.cliff[clampi(c.y, 0, Sim.N - 1) * Sim.N + clampi(c.x, 0, Sim.N - 1)]
	return float(n) / all
static func _settle(s: Refuge) -> void:
	s._ways(); if s.maybe.is_empty(): var g := Refuge._mid(s.gate) if s.gate >= 0 else s.middle(s.hearth()); s.maybe = {off = 0.0, x = g.x, z = g.y, area = Rect2i(), q = 0} # no cliff to be found: they come from beyond this land
	s.hold = s.maybe; s.maybe = {}; s.map_changed = true; s.visit_at = maxi(s.visit_at, s.tick + s.chance.randi_range(Sim.DAY * 3 / 10, Sim.DAY))
static func door(r: Rect2i, q: int) -> Vector2:
	var m := (Vector2(r.position) + Vector2(r.size) * 0.5) * Sim.CELL - Vector2.ONE * Sim.HALF; var out: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][q]; return m + out * ((r.size.y if q % 2 == 0 else r.size.x) * 0.5 + 1.0) * Sim.CELL
static func known(s: Refuge) -> bool: return s.taught > 0 and not s.hold.is_empty()

# ---- visits ----
static func pulse(s: Refuge, part: float) -> void:
	if s.hold.is_empty(): _seek(s); return
	s.gifts = maxf(s.gifts - FADES * part, 0.0)
	if not s.vow.is_empty() and s.tick >= s.vow.until: s.vow = {}; s._say(0, "Three quiet days have passed. The desert people have noticed."); feel(s, KEPT)
	if s.tick < s.visit_at or not s.visit.is_empty() or s.storm() or s.storm_at - s.tick < Sim.DAY / 2 or s.hushed or s.circling or not s.sands.worm.is_empty(): return
	s.visit_at = s.tick + s.chance.randi_range(Sim.DAY * 22 / 10, Sim.DAY * 4)
	if level(s) < 0 and s.chance.randf() < 0.5: _steal(s)
	else: _comes(s, _why(s))
static func _why(s: Refuge) -> String:
	var n := level(s); var all := [["thirst", 3.0]]
	if n >= 0:
		all.append(["hurt", 2.0]); if s.vow.is_empty() and (s.loud > s.bears() or s.tick - s.woke < Sim.DAY * 4): all.append(["vow", 5.0])
		if s.teeth > 0: all.append(["teeth", 3.0])
	if n >= 1: all.append(["barter", 3.0]); if s.finds.size() < 5 + s.stage: all.append(["lead", 2.0])
	if n >= 2 and s.homes >= s.people + 4: all.append(["stay", 2.0])
	var sum := 0.0; for a in all: if a[0] == s.last: a[1] *= 0.25
	for a in all: sum += a[1]
	var r := s.chance.randf() * sum; for a in all: r -= a[1]; if r <= 0.0: return a[0]
	return "thirst"
static func _comes(s: Refuge, kind: String) -> void:
	var from := Vector2(s.hold.x, s.hold.z); var way := s.trail(from); if way.is_empty(): return
	s.last = kind; var fire := s.middle(s.hearth()); var out := PackedVector2Array(); var at := from # they stop before the first of the buildings
	for w in way:
		var end := at; while at.distance_to(w) > 0.1 and not _close(s, at.move_toward(w, 4.0), fire): at = at.move_toward(w, 4.0)
		if at != end: out.append(at)
		if at.distance_to(w) > 0.1: break
	if out.is_empty(): out.append(from)
	var back := out.duplicate(); back.reverse(); back.remove_at(0); back.append(from); var id := s.next_id; s.next_id += 1
	s.visit = {id = id, kind = kind, n = KINDS[kind].n, x = from.x, z = from.y, dir = (out[0] - from).angle(), path = out, home = back, state = Refuge.OUT, due = 0}
static func _close(s: Refuge, p: Vector2, fire: Vector2) -> bool:
	if p.distance_to(fire) < LEAVE: return true
	var c := Vector2i(floori((p.x + Sim.HALF) / Sim.CELL), floori((p.y + Sim.HALF) / Sim.CELL)); for j in range(c.y - 3, c.y + 4): for i in range(c.x - 3, c.x + 4): if i >= 0 and j >= 0 and i < Sim.N and j < Sim.N and s.built[j * Sim.N + i]: return true
	return false
static func step(s: Refuge) -> void:
	var v := s.visit; if v.is_empty(): return
	if v.state == Refuge.AT_IT:
		v.due -= 1; if v.due <= 0: s._say(1, "Nobody came out to the desert people. They have gone." if IGNORED[v.kind] < 0.0 else "The desert people have gone again."); feel(s, IGNORED[v.kind]); _leave(s)
		return
	var at := Vector2(v.x, v.z); var pace := STRIDE
	while v.path.size() and pace > 0.0:
		var d: float = at.distance_to(v.path[0]); if d > 0.01: v.dir = (v.path[0] - at).angle()
		if d > pace: at = at.move_toward(v.path[0], pace); pace = 0.0
		else: at = v.path[0]; pace -= d; v.path.remove_at(0)
	v.x = at.x; v.z = at.y; if v.path.size(): return
	if v.state == Refuge.BACK: s.visit = {}; return
	v.state = Refuge.AT_IT; v.due = WAITS; s.cry.append({level = 1, text = KINDS[v.kind].title + ".", asks = true})
static func _leave(s: Refuge) -> void: s.visit.state = Refuge.BACK; s.visit.path = s.visit.home
static func _steal(s: Refuge) -> void:
	var n := floorf(minf(s.water * 0.25, maxf(s.water - s.used, 0.0))); if n < 5.0: return
	s.water -= n; s._say(1, "In the night someone emptied %d water from your cisterns. The desert people have not forgiven you." % n)
## What may be answered now: the entries of KINDS with their real price, and `why` when the refuge can't pay it.
static func answers(s: Refuge) -> Array:
	if s.visit.get("state", -1) != Refuge.AT_IT: return []
	var out := []
	for a: Dictionary in KINDS[s.visit.kind].answers:
		var q := a.duplicate(); q.why = ""; for t in ["water", "supplies", "spice", "suits", "gives"]: if q.has(t): q[t] = measure(s, q[t])
		if s.water < q.get("water", 0): q.why = "You have only %d water" % int(s.water)
		elif s.money < q.get("supplies", 0): q.why = "You have only %d supplies" % int(s.money)
		elif s.stock < q.get("spice", 0): q.why = "You have only %d spice" % int(s.stock)
		elif q.get("people", 0) > s.homes - s.people: q.why = "There are no beds for them"
		if a.how == "give": q.bond = minf(s.teeth * TOOTH, 28.0)
		out.append(q)
	return out
static func reply(s: Refuge, how: String) -> int:
	var all := answers(s).filter(func(q): return q.how == how and q.why == ""); if all.is_empty(): return 0
	var a: Dictionary = all[0]; s.water -= a.get("water", 0); s.money -= a.get("supplies", 0); s.stock -= a.get("spice", 0); s.suits += a.get("suits", 0); s.stock = minf(s.stock + a.get("gives", 0), maxf(s.jars, s.stock))
	match how:
		"vow": s.vow = {until = s.tick + VOW * Sim.DAY}; s._say(0, "You have given your word: no worm for three days.")
		"give": s.teeth = 0; s._say(0, "They carry the teeth away wrapped in cloth, and say nothing.")
		"lead": s._uncover("teeth" if s.chance.randf() < 0.4 else "spice", 1.5); s._say(0, "She points out over the sand. Something lies there.")
		"yes": s._move(a.people)
	feel(s, a.bond); _leave(s); return 1

# ---- at their door ----
## Why nobody can go there now with this, "" if they can. what: "water", "teeth", "trade".
static func can_bring(s: Refuge, what: String) -> String:
	if not known(s): return "Nobody knows where they live."
	if s.parties.any(func(p): return p.kind == "gift"): return "Your people are on their way there already."
	if s.parties.filter(func(p): return p.kind != "convoy").size() >= s.most_parties(): return "All your parties are out."
	if s.people - s.away() < Refuge.CREW + Refuge.STAY: return "It takes %d people, and too few would be left here." % Refuge.CREW
	if s.storm(): return "Nobody can go out in this storm."
	if s.hushed: return "Everyone lies still."
	if what == "trade" and level(s) < 1: return "They don't trade with you now."
	if what == "teeth": return "You have no teeth to give back." if s.teeth < 1 else ""
	return "That takes %d water. You have %d." % [GIFT, int(s.water)] if s.water < GIFT else ""
static func bring(s: Refuge, c: Dictionary) -> int:
	var what: String = c.get("what", ""); if not what in ["water", "teeth", "trade"] or can_bring(s, what) != "": return 0
	var way := s.trail(Vector2(s.hold.x, s.hold.z)); if way.is_empty(): return 0
	way.reverse(); way.append(Vector2(s.hold.x, s.hold.z)); var a := way[0]; way.remove_at(0); var id := s.next_id; s.next_id += 1; var n := s.teeth if what == "teeth" else GIFT
	if what == "teeth": s.teeth = 0
	else: s.water -= n
	s.parties.append({id = id, who = c.get("who", 0), n = Refuge.CREW, find = 0, kind = "gift", what = what, load = float(n), x = a.x, z = a.y, dir = (way[0] - a).angle(), path = way, state = Refuge.OUT, soft = false, tent = s.tented()}); return id
## A party stands at their door.
static func handed(s: Refuge, p: Dictionary) -> void:
	match p.what:
		"water": s._say(0, "The desert people have taken your water, and drunk it in front of your people."); feel(s, THANKS / (1.0 + s.gifts) * p.load / GIFT); s.gifts += 1.0; p.load = 0.0
		"teeth": s._say(0, "The desert people have their teeth back."); feel(s, minf(floorf(p.load + 0.01) * TOOTH, 28.0)); p.load = 0.0
		"trade": p.what = "suits"; p.load = floorf(TRADE * p.load / GIFT); feel(s, 1.0)
	s._call_home(p.id)
static func can_forge(s: Refuge) -> String:
	if s.taught < 3: return "Only friends of the desert people learn how."
	if s.teeth < HOOKS: return "A set takes %d worm teeth. You have %d." % [HOOKS, s.teeth]
	return "That takes %d supplies." % FORGE if s.money < FORGE else ""
static func forge(s: Refuge) -> int:
	if can_forge(s) != "" or not s.built_any("crafthall"): return 0
	s.teeth -= HOOKS; s.money -= FORGE; s.hooks += 1; s._say(0, "Your crafters have made a set of hooks for one crew of riders."); return 1
static func save(s: Refuge) -> Dictionary: return {bond = s.bond, taught = s.taught, hold = s.hold.duplicate(), maybe = s.maybe.duplicate(), sought = s.sought, visit = s.visit.duplicate(true), visit_at = s.visit_at, last = s.last, vow = s.vow.duplicate(), gifts = s.gifts, woke = s.woke, teeth = s.teeth, suits = s.suits, hooks = s.hooks}
static func restore(s: Refuge, d: Dictionary) -> void:
	s.bond = d.get("bond", 0.0); s.taught = d.get("taught", 0); s.hold = d.get("hold", {}).duplicate(); s.maybe = d.get("maybe", {}).duplicate(); s.sought = d.get("sought", 0); s.visit = d.get("visit", {}).duplicate(true); s.visit_at = d.get("visit_at", 0); s.last = d.get("last", ""); s.vow = d.get("vow", {}).duplicate(); s.gifts = d.get("gifts", 0.0); s.woke = d.get("woke", -99999); s.teeth = d.get("teeth", 0); s.suits = d.get("suits", 0.0); s.hooks = d.get("hooks", 0)
