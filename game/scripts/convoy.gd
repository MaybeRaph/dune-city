class_name Convoy
## The rules of a convoy: people from a refuge who haul spice to their city on foot and come home with what it gives them. The way takes days, and what happens on it
## is put to the player: each answer has its price. Plain numbers and fixed steps, run by Planet; in a shared world only the host's copy rolls the dice.
## The desert is that of the films: a worm comes to rhythm, so people walk unevenly, stand still or give it a thumper; nobody lives through a great storm in the open;
## and water is never left behind, not even that of the dead.
## One is {id, who, from, to, n, guests, spice, teeth, cloth, supplies, water, thumpers, dressed, led, hooks, way, wise, want, back, t, next, state, ask, due, hold, dice, said, paid}.
## from: the refuge, to: the city. teeth and cloth: worm teeth and dew suits to sell. dressed: how many wear one. led: one of the desert people walks with them. tent: they carry sand tents. hooks: they can ride (Folk).
enum {OPEN, ROCK, RIDE}          # the short way over open sand, the long one along the rock, or on the back of a worm
const CARRY := 15.0              # what one person hauls, whatever it is
const LEAST := 6                 # people in one
const MOST := 20
const LONGER := 1.5              # how much longer the way along the rock is
const BOW := 0.16                # and how far it swings out, as a share of the distance
const QUICK := 0.3               # and how much shorter the way is for riders
const CALLS := 2                 # thumpers it takes to call a worm, there and back
const PAYS := 40.0               # money the city's buyers give for one spice from the deep
const TOOTH := 700.0             # for the tooth of a worm
const CLOTH := 150.0             # and for a dew suit
const COSTS := 15.0              # and what one supply costs there
const ANSWER := 600              # steps the player has to decide
const DUG := [300, 600]          # steps they lie dug in while a storm goes over
const STILL := [220, 420]        # and lie still for a worm
const LOOK := 150                # and steps it takes to look at a find
const SLOW := 0.08               # how much worse it goes when nobody tells them what to do
const DRUMS := 2                 # thumpers one can take along
const DRUM := 30                 # supplies one of them costs
const TEARS := 4.0               # water the desert gives back for each of the dead, where a storm took them. A worm leaves nothing
const FOUND := [25, 70]          # what lies in the sand
const TRAP := 0.25               # chance that a worm hears them while they dig it out
## What can happen, and what the player may answer: how, words on the button, what it costs. The chance that it goes well is in odds().
const KINDS := {
	worm = {title = "A worm has their trail", text = "The sand trembles under your convoy. It heard their steps.", answers = [["still", "Lie still"], ["thump", "Set a thumper"], ["run", "Run for the rock"]]},
	storm = {title = "A storm is coming at them", text = "A wall of dust stands across the way of your convoy. Out in the open it strips flesh from bone.", answers = [["dig", "Dig in"], ["on", "Race it to the rock"]]},
	find = {title = "Something lies in the sand", text = "Your convoy has seen something dark between the dunes. Digging makes noise.", answers = [["look", "Take a look"], ["past", "Walk on"]]},
	tire = {title = "Their worm grows tired", text = "It slows, and the edges of its rings sink shut. It wants to go down into the sand.", answers = [["down", "Climb down and walk"], ["hold", "Hold on"]]}}
const BY_THEMSELVES := {worm = "still", storm = "dig", find = "past", tire = "down"}
static func hauls(n: int) -> int: return int(CARRY * n)
static func load_of(c: Dictionary) -> float: return c.spice + c.supplies + c.water + c.get("teeth", 0) + c.get("cloth", 0)
static func long(p: Planet, from: int, to: int, way: int) -> float: return Planet.CAMPS + Planet.apart(p.cities[from].f.y, p.cities[to].f.y) / Planet.WALK * [1.0, LONGER, QUICK][way]
static func span(p: Planet, c: Dictionary) -> float: return long(p, c.from, c.to, c.way)
## How far it has come, 0 at the refuge and 1 at the city.
static func part_of(p: Planet, c: Dictionary, more := 0.0) -> float:
	if c.state == "there": return 1.0
	var x := clampf((c.t + (more if c.state == "go" else 0.0)) / span(p, c), 0.0, 1.0); return 1.0 - x if c.back else x
## A spot on the way: a direction. The way along the rock swings out to one side.
static func spot(p: Planet, from: int, to: int, way: int, x: float) -> Vector3:
	var a: Vector3 = p.cities[from].f.y; var b: Vector3 = p.cities[to].f.y; var d := a.slerp(b, x); if way != ROCK: return d
	var side := a.cross(b).normalized(); return (d + side * sin(PI * x) * BOW * a.angle_to(b)).normalized()
## The chance that an answer goes well.
static func odds(c: Dictionary, how: String) -> float:
	var rock: bool = c.way == ROCK; var suits := float(c.get("dressed", 0)) / maxf(c.n, 1.0); var led: bool = c.get("led", false)
	match how:
		"thump": return 0.96
		"still": return (0.95 if rock else 0.85) + (0.04 if led else 0.0)
		"run": return (0.80 if rock else 0.55) - (0.2 if load_of(c) > hauls(c.n) * 0.6 else 0.0)
		"dig": return 0.99 if c.get("tent", false) else (0.97 if rock else 0.92) + 0.02 * suits
		"on": return (0.85 if c.way == RIDE else 0.65 if rock else 0.45) + 0.10 * suits
		"hold": return 0.72
	return 1.0
## A number from 0 to 1, always the same one after the same steps: whole numbers only, so every computer agrees.
static func _roll(c: Dictionary) -> float: c.dice = (int(c.dice) * 1103515245 + 12345) & 0x7fffffff; return float((int(c.dice) >> 8) & 0xffff) / 65536.0
static func _between(c: Dictionary, a: Array) -> int: return a[0] + int(_roll(c) * (a[1] - a[0] + 1))
## {id, from, to, n, spice, way, want, wise, seed}: it has left the refuge's land.
static func start(p: Planet, o: Dictionary) -> int:
	for q in ["id", "from", "to", "n", "way", "wise", "seed"]: if not o.get(q) is int: return 0
	var who := int(o.get("who", 0)); if o.from < 0 or o.to < 0 or o.from >= p.cities.size() or o.to >= p.cities.size() or not Planet.deep(o.from) or Planet.deep(o.to) or p.cities[o.from].who != who or p.cities[o.to].who != who or not o.get("want") is Dictionary: return 0
	if o.n < 1 or o.n > MOST or known(p, o.from, o.id): return 0
	var want := {}; for q in ["supplies", "water", "people"]: want[q] = maxi(int(o.want.get(q, 0)), 0)
	var c := {id = o.id, who = who, from = o.from, to = o.to, n = o.n, guests = 0, thumpers = clampi(int(o.get("thumpers", 0)), 0, DRUMS), spice = clampf(float(o.get("spice", 0)), 0.0, hauls(o.n)), teeth = clampi(int(o.get("teeth", 0)), 0, hauls(o.n)), cloth = clampi(int(o.get("cloth", 0)), 0, hauls(o.n)), dressed = clampi(int(o.get("dressed", 0)), 0, o.n), led = o.get("led", false) == true, tent = o.get("tent", false) == true, hooks = o.get("hooks", false) == true, supplies = 0.0, water = 0.0, way = clampi(o.way, OPEN, RIDE if o.get("hooks", false) else ROCK), wise = o.wise, want = want, back = false, t = 0.0, next = 0.0, more = 0, state = "go", ask = "", due = 0, hold = 0, dice = o.seed & 0x7fffffff, said = {n = 0, level = 0, text = ""}, paid = 0}
	_set_out(p, c); p.convoys.append(c); p.rev += 1; return 1
## Whether this convoy is on its way, or its return waits to be taken in.
static func known(p: Planet, from: int, id: int) -> bool: return p.convoys.any(func(c): return c.from == from and c.id == id) or p.mail.get(from, []).any(func(m): return m.load.get("convoy", 0) == id)
static func of(p: Planet, who: int, id: int) -> Dictionary:
	for c in p.convoys: if c.who == who and c.id == id: return c
	return {}
static func _set_out(p: Planet, c: Dictionary) -> void:
	c.t = 0.0; c.state = "go"; c.ask = ""; if c.way == RIDE: c.more = int(_roll(c) < 0.65); _plan(p, c); return
	c.more = 1 + int(_roll(c) < 0.6) + int(_roll(c) < 0.25) if c.way == OPEN else int(_roll(c) < 0.75) + int(_roll(c) < 0.3); _plan(p, c)
static func _plan(p: Planet, c: Dictionary) -> void: var all := span(p, c); c.next = c.t + all * (0.12 + 0.22 * _roll(c)) if c.more > 0 else all * 9.0
static func step(p: Planet, c: Dictionary) -> void:
	if p.resting.has(c.who): return # its player isn't here: it waits in the shade of a rock
	match c.state:
		"go":
			var all := span(p, c)
			if p.waits: c.t = minf(c.t + 1.0, minf(c.next, all)); return # the host says what happens and when
			if c.t < all: c.t += 1.0
			if c.t >= c.next and c.t < all * 0.96: _happens(p, c)
			elif c.t >= all: _arrive(p, c)
		"ask": if c.due > 0: c.due -= 1; if c.due == 0 and not p.waits: _answer(p, c, "")
		"hold":
			if c.hold > 0: c.hold -= 1
			if c.hold == 0 and not p.waits: c.state = "go"; _plan(p, c); p.rev += 1
static func _say(p: Planet, c: Dictionary, level: int, text: String) -> void: c.said = {n = c.said.n + 1, level = level, text = text}; p.rev += 1
static func _happens(p: Planet, c: Dictionary) -> void:
	c.more -= 1; if c.way == RIDE: _raise(p, c, "tire" if _roll(c) < 0.6 else "storm"); return
	var worm: float = (0.22 + 0.022 * c.n if c.way == OPEN else 0.05 + 0.008 * c.n) * (0.5 if c.get("led", false) else 1.0); var r := _roll(c); _raise(p, c, "worm" if r < worm else "storm" if r < worm + (1.0 - worm) * 0.55 else "find")
static func _raise(p: Planet, c: Dictionary, kind: String) -> void:
	if kind == "find" and load_of(c) > hauls(c.n) - FOUND[0]: kind = "storm" # no room for it anyway
	c.state = "ask"; c.ask = kind; c.due = ANSWER; if kind == "storm" and c.wise >= 3: _answer(p, c, "dig"); return # earned with the Hidden city
	_say(p, c, 2 if kind != "find" else 1, KINDS[kind].title + ".")
## What may be answered now, as [how, words, chance].
static func answers(c: Dictionary) -> Array:
	if c.state != "ask": return []
	return KINDS[c.ask].answers.filter(func(a): return a[0] != "thump" or c.thumpers > 0).map(func(a): return [a[0], a[1], odds(c, a[0])])
## The player's word, or none when `how` is empty: then they do the careful thing, a little too late.
static func answer(p: Planet, c: Dictionary, how: String) -> int:
	if not answers(c).any(func(a): return a[0] == how): return 0
	_answer(p, c, how); return 1
static func _answer(p: Planet, c: Dictionary, how: String) -> void:
	var late := how == ""; if late: how = BY_THEMSELVES[c.ask]
	var well := _roll(c) < odds(c, how) - (SLOW if late and how != "down" else 0.0); c.ask = ""; c.due = 0; c.state = "hold"; c.hold = 1
	match how:
		"still", "dig":
			c.hold = _between(c, STILL if how == "still" else DUG); if late: c.hold = c.hold * 3 / 2
			if well: _say(p, c, 0, "Your convoy lies still, and the worm has lost it." if how == "still" else "Your convoy lies under the sand in its tents and waits for the storm to pass." if c.get("tent", false) else "Your convoy has dug in and waits for the storm to pass.")
			else: _suffer(p, c, 0.25, 0.5, "The worm found your convoy" if how == "still" else "The storm buried part of your convoy")
			if c.way == RIDE: _down(p, c) # no worm waits for them
		"down": _down(p, c); _say(p, c, 0, "Your riders have climbed down. They walk the rest of the way.")
		"hold":
			if well: _say(p, c, 0, "They held on, and the worm goes on.")
			else: _suffer(p, c, 0.2, 0.4, "The worm went down with some of your riders"); _down(p, c)
		"thump":
			c.thumpers -= 1; c.hold = LOOK
			if well: _say(p, c, 0, "The thumper beats far behind your convoy, and the worm goes for that.")
			else: _suffer(p, c, 0.25, 0.5, "The worm let the thumper be and found your convoy")
		"run", "on":
			if well: _say(p, c, 0, "Your convoy has reached firm ground. The worm turns away." if how == "run" else "Your convoy reached the rock before the storm did.")
			else: _suffer(p, c, 0.3, 0.6 if how == "run" else 0.7, "The worm caught your convoy" if how == "run" else "The storm caught your convoy in the open")
		"look":
			c.hold = LOOK; var what := "supplies" if c.back else "spice"; var n := mini(_between(c, FOUND), int(hauls(c.n) - load_of(c))); c[what] += n
			_say(p, c, 0, "Your convoy found %d %s in the sand." % [n, what]); if _roll(c) < TRAP: _raise(p, c, "worm"); return
	p.rev += 1
## From the back of a worm down to the sand: the rest of the way on foot.
static func _down(p: Planet, c: Dictionary) -> void:
	var x: float = c.t / span(p, c); c.way = OPEN; c.t = x * span(p, c); c.more = int(_roll(c) < 0.5); p.rev += 1
static func _suffer(p: Planet, c: Dictionary, a: float, b: float, what: String) -> void:
	var k := clampi(ceili(c.n * (a + (b - a) * _roll(c))), 1, c.n); var rest: float = float(c.n - k) / c.n; c.n -= k; c.guests = floori(c.guests * rest); for q in ["spice", "supplies", "water", "teeth", "cloth"]: c[q] = floorf(c.get(q, 0) * rest)
	c.dressed = mini(c.get("dressed", 0), c.n)
	var kept := k * TEARS if c.n and what.begins_with("The storm") else 0.0; c.water += kept
	_say(p, c, 2, "%s. %s" % [what, "Nobody is left." if c.n == 0 else "%d %s lost, and what they hauled.%s" % [k, "person is" if k == 1 else "people are", " The others carry their water home." if kept else ""]]); if c.n == 0: _home(p, c)
static func _arrive(p: Planet, c: Dictionary) -> void:
	if c.back:
		if not p.closed.has(c.from): _home(p, c) # with a storm over the refuge they wait outside
		return
	c.t = span(p, c); c.state = "there"; if worth(c) >= 1: p._hand_over(c.to, c.from, {spice = 0, water = 0, money = worth(c), fresh = 0, sold = wares(c)}); c.paid = p.sent[c.to]
	c.spice = 0.0; c.teeth = 0; c.cloth = 0; p.rev += 1
## What the city's buyers give for a load, and what it is, in words.
static func worth(c: Dictionary) -> int: return roundi(c.spice * PAYS + c.get("teeth", 0) * TOOTH + c.get("cloth", 0) * CLOTH)
static func some(what: String, n: int) -> String: return "%d %s" % [n, {teeth = "worm tooth", cloth = "dew suit"}[what] if n == 1 and what in ["teeth", "cloth"] else {teeth = "worm teeth", cloth = "dew suits"}.get(what, what)]
static func wares(c: Dictionary) -> String:
	var all := []; for q in ["spice", "teeth", "cloth"]: if c.get(q, 0) >= 1: all.append(some(q, roundi(c[q])))
	return all[0] if all.size() == 1 else ", ".join(all.slice(0, -1)) + " and " + all[-1] if all.size() else "nothing"
## The city has given them what it could: {supplies, water, people}. They set out for home.
static func turn(p: Planet, c: Dictionary, got: Dictionary) -> int:
	if c.state != "there": return 0
	var room := hauls(c.n); c.supplies = float(clampi(int(got.get("supplies", 0)), 0, mini(c.want.supplies, room))); c.water = float(clampi(int(got.get("water", 0)), 0, mini(c.want.water, room - int(c.supplies)))); c.guests = clampi(int(got.get("people", 0)), 0, c.want.people)
	c.back = true; if c.get("hooks", false): c.way = RIDE
	_set_out(p, c); p.rev += 1; return 1
static func _home(p: Planet, c: Dictionary) -> void: p.convoys.erase(c); p._hand_over(c.from, c.to, {spice = c.spice, water = c.water, money = 0, fresh = 0, convoy = c.id, n = c.n, guests = c.guests, supplies = c.supplies, dressed = c.get("dressed", 0), hooks = c.get("hooks", false), last = c.said.text})
