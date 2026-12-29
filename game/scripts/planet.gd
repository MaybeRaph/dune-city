class_name Planet
## The rules of the whole planet: who holds which city, and the freighters that carry goods between them. Plain numbers and fixed steps like Sim. In a shared
## world the host's copy decides and the others follow it. A place is a direction from the planet's middle; a city's frame is a Basis with x east, y up,
## z south there. (Also in art/planet.py.)
const R := 100000.0            # radius: 628 km round, about 126,000 square km of land
## Where a city can stand so far. pre: its land files in assets. air, spice and work: what wells catch, what spice is worth and what jobs pay there, against the first.
## deep: in the deep desert, where only a refuge can stand (Refuge). There air is the dew, work the crafts, and quiet how much noise the sand bears.
const SITES := [
	{pre = "", lat = 38.0, lon = 0.0, name = "Your city", land = "The High Shelf", air = 1.0, spice = 1.0, work = 1.0, about = "A bit of everything. No great wealth, no great want."},
	{pre = "s2", lat = 6.0, lon = 34.0, name = "Second city", land = "The Red Basin", air = 0.6, spice = 1.5, work = 1.0, about = "The richest spice on the planet, and hardly any water in the air."},
	{pre = "s3", lat = 8.0, lon = -30.0, name = "Third city", land = "The Crossing", air = 0.85, spice = 0.8, work = 1.35, about = "The old trade roads meet here, so every job pays more."},
	{pre = "s4", lat = 66.0, lon = 50.0, name = "Fourth city", land = "The North Rim", air = 1.6, spice = 0.55, work = 1.0, about = "Cold, damp air fills the wells. The spice is poor."},
	{pre = "d1", lat = -7.0, lon = 9.0, name = "Refuge", land = "The Broken Crown", deep = true, air = 1.0, spice = 1.0, work = 1.0, quiet = 1.0, about = "A wide bowl inside a ring of dark peaks, with one gate to the south."},
	{pre = "d2", lat = -22.0, lon = 39.0, name = "Refuge", land = "The Long Shadow", deep = true, air = 1.4, spice = 1.0, work = 1.0, quiet = 0.8, about = "A cleft that hardly sees the sun, so the dew stays. The sand in it carries every sound."},
	{pre = "d3", lat = -28.0, lon = -30.0, name = "Refuge", land = "The Hidden Rooms", deep = true, air = 0.8, spice = 1.0, work = 1.0, quiet = 1.2, about = "Small hollows joined by narrow ways. Hard to find, short of room, and dry."},
	{pre = "d4", lat = 2.0, lon = 63.0, name = "Refuge", land = "The Quiet Teeth", deep = true, air = 1.0, spice = 1.0, work = 1.4, quiet = 1.8, about = "Lone towers in open sand. Nothing keeps the worm out, but the loose sand swallows sound."}]
const SPEED := 40.0            # metres a step: 400 m a second
const START := 90.0            # steps to reach that speed, and to slow down
const LOAD := 230.0            # steps before it moves off, the last RISE of them spent rising straight up
const RISE := 110.0            # and as many to come down again at the other end
const HOLD := 800.0            # spice and water a freighter can carry together. Money weighs nothing
const DOCK := Vector2(-250.0, 640.0) # where a city's own freighter stands: on the sand south of it. Visitors land in a row to the west
const PLAYERS := 4
const WALK := 55.0             # metres a step for people on their way through the deep desert, by light craft at night
const CAMPS := 260.0           # and steps they need at both ends
const NOTHING := {spice = 0, water = 0, money = 0, fresh = 0}
var cities := []               # {name, pre, f, who}: who holds it, -1 for bare land
var ships := []                # {id, who, home, a, b, t, busy, back, load, again}: a goes to b; t counts steps since it came down at a; again: the load it keeps running
var players := []              # {name}, in the order they came. The host is the first
var treks := []                # {id, who, from, to, t}: people on their way to found a refuge
var convoys := []             # people hauling goods between a refuge and its city (Convoy)
var resting := {}             # players who are not in the game: their convoys wait for them
var mail := {}                 # city -> goods that have arrived for it: {n, from, load}. Kept until that city is known to have them
var sent := {}                 # city -> how many deliveries it has had in all
var tick := 0; var rev := 0    # rev goes up with every change another copy could not work out by itself
var waits := false             # this copy follows a host: it lets the host say when goods have arrived
var closed := {}               # cities with a sandstorm over them: ships wait above or on the ground. The host works this out
static func frame(lat: float, lon: float) -> Basis:
	var a := deg_to_rad(lat); var o := deg_to_rad(lon); var up := Vector3(cos(a) * sin(o), sin(a), cos(a) * cos(o)); var e := Vector3(cos(o), 0, -sin(o)); return Basis(e, up, e.cross(up))
## The frame of the spot x, z metres from the middle of a frame, carried there without turning.
static func at(f: Basis, x: float, z: float) -> Basis:
	var r := Vector2(x, z).length(); return f if r < 0.001 else f * Basis(Vector3(z, 0, -x) / r, r / R)
## And back: where a direction lies, in metres from the middle of a frame.
static func where(f: Basis, d: Vector3) -> Vector2:
	var q := d * f; var l := Vector2(q.x, q.z).length(); return Vector2.ZERO if l < 1e-9 else Vector2(q.x, q.z) / l * atan2(l, q.y) * R
static func apart(a: Vector3, b: Vector3) -> float: return 2.0 * asin(clampf(a.distance_to(b) * 0.5, 0.0, 1.0)) * R
func _init() -> void: for s in SITES: var c: Dictionary = s.duplicate(); c.f = frame(s.lat, s.lon); c.who = -1; cities.append(c)
static func deep(j: int) -> bool: return j >= 0 and j < SITES.size() and SITES[j].get("deep", false)
## Playing alone: one city is yours.
static func alone() -> Planet:
	var p := Planet.new(); p.players = [{name = "You"}]; p.claim(0, 0, "Your city"); return p
## A player takes a piece of bare land. A freighter comes with a city, never with a refuge.
func claim(j: int, who: int, name: String) -> bool:
	if j < 0 or j >= cities.size() or cities[j].who >= 0: return false
	cities[j].who = who; cities[j].name = name; rev += 1
	if not deep(j): ships.append({id = j + 1, who = who, home = j, a = j, b = j, t = 0.0, busy = false, back = false, load = NOTHING.duplicate(), again = {}})
	return true
func held(who: int) -> Array: return range(cities.size()).filter(func(j): return cities[j].who == who)
## The refuge a player holds, or is on the way to: -1 for none.
func refuge(who: int) -> int:
	for j in cities.size(): if deep(j) and cities[j].who == who: return j
	return -1
func trek_of(who: int) -> Dictionary:
	for t in treks: if t.who == who: return t
	return {}
func trek_long(from: int, to: int) -> float: return 2.0 * CAMPS + apart(cities[from].f.y, cities[to].f.y) / WALK
## Where such a party is: a direction. It keeps still while it packs up and while it looks for a way into the rock.
func trek_at(t: Dictionary, part := 0.0) -> Vector3: var long := trek_long(t.from, t.to); return cities[t.from].f.y.slerp(cities[t.to].f.y, clampf((t.t + part - CAMPS) / (long - 2.0 * CAMPS), 0.0, 1.0))
func ship(id: int) -> Dictionary:
	for s in ships: if s.id == id: return s
	return {}
func ship_of(j: int) -> Dictionary:
	for s in ships: if s.home == j: return s
	return {}
## Where a ship stands at a city: its own place at home, one of the visitors' places elsewhere, so two never land on each other.
func dock(i: int, home := -1) -> Vector3:
	var slot := 0 if home < 0 or home == i else 1 + (home if home < i else home - 1); return at(cities[i].f, DOCK.x - 110.0 * slot, DOCK.y).y
func ends(s: Dictionary) -> Array: return [dock(s.a, s.home), dock(s.b, s.home)]
func leg(s: Dictionary) -> float: var e := ends(s); return apart(e[0], e[1])
func takes(s: Dictionary) -> float: return leg(s) / SPEED + START # steps on its way
func whole(s: Dictionary) -> float: return LOAD + takes(s) + RISE # and from the first crate to touching down
## Steps from loading to landing, from one city to another.
func trip(i: int, j: int) -> float: return LOAD + apart(dock(i), dock(j, i)) / SPEED + START + RISE
## What players may do on the planet. As in Sim, every change comes through here, with who asks for it. The goods are taken from the city before this is called.
func order(c: Dictionary) -> int:
	if c.get("do", "") == "found": # {from, to}: send people into the deep desert. One refuge for each player
		var from: int = c.from if c.get("from") is int else -1; var to: int = c.to if c.get("to") is int else -1; var who := int(c.get("who", 0))
		if from < 0 or from >= cities.size() or cities[from].who != who or deep(from) or not deep(to) or cities[to].who >= 0 or refuge(who) >= 0 or not trek_of(who).is_empty() or treks.any(func(t): return t.to == to): return 0
		treks.append({id = who + 1, who = who, from = from, to = to, t = 0.0}); rev += 1; return 1
	match c.get("do", ""):
		"convoy": return Convoy.start(self, c)
		"answer": # {id, how}: what a convoy should do
			var q := Convoy.of(self, int(c.get("who", 0)), int(c.get("id", 0))); return 0 if q.is_empty() else Convoy.answer(self, q, str(c.get("how", "")))
		"turn": # {id, got}: the city has loaded it
			var q := Convoy.of(self, int(c.get("who", 0)), int(c.get("id", 0))); return 0 if q.is_empty() or not c.get("got") is Dictionary else Convoy.turn(self, q, c.got)
	var s := ship(int(c.get("ship", 0))); if s.is_empty() or s.who != int(c.get("who", 0)): return 0
	match c.get("do", ""):
		"fly": # {ship, to, load, again}
			var j := int(c.to); if s.busy or j == s.home or j < 0 or j >= cities.size() or deep(j) or cities[j].who < 0 or not c.load is Dictionary: return 0
			var l := NOTHING.duplicate(); for q in l: l[q] = maxi(int(c.load.get(q, 0)), 0)
			if l.spice + l.water > HOLD + 0.5 or l.spice + l.water + l.money < 1: return 0
			s.a = s.home; s.b = j; s.t = 0.0; s.busy = true; s.back = false; s.load = l; if c.has("again"): s.again = {spice = l.spice, water = l.water, money = l.money, to = j} if c.again else {}
			rev += 1; return 1
		"again": # {ship, on}: stop or start running the same load over and over
			s.again = {spice = s.load.spice, water = s.load.water, money = s.load.money, to = s.b} if c.on and s.busy and not s.back else {}; rev += 1; return 1
	return 0
func step() -> void:
	tick += 1
	for t in treks.duplicate():
		t.t += 1.0; var long := trek_long(t.from, t.to); if t.t < long: continue
		if waits: t.t = long; continue # the host says when they are there
		treks.erase(t); claim(t.to, t.who, SITES[t.to].land); rev += 1
	for c in convoys.duplicate(): Convoy.step(self, c)
	for s in ships:
		if not s.busy: continue
		if not waits: var stop := held_up(s); if stop != s.get("wait", false): s.wait = stop; rev += 1
		if s.get("wait", false): continue
		s.t += 1.0
		if s.t < whole(s): continue
		if waits and not s.back: s.t = whole(s); continue
		if s.back: s.busy = false; s.back = false; s.a = s.home; s.b = s.home; s.t = 0.0
		else: _hand_over(s.b, s.home, s.load); s.load = NOTHING.duplicate(); s.back = true; s.a = s.b; s.b = s.home; s.t = 0.0
func held_up(s: Dictionary) -> bool:
	var down := LOAD + takes(s); return s.t >= LOAD - RISE - 1.0 and s.t < LOAD - RISE + 1.0 and closed.has(s.a) or s.t >= down - 1.0 and s.t < down + 1.0 and closed.has(s.b)
func _hand_over(j: int, from: int, load: Dictionary) -> void:
	sent[j] = sent.get(j, 0) + 1; mail.get_or_add(j, []).append({n = sent[j], from = from, load = load.duplicate()}); rev += 1
## The city has everything up to delivery n.
func got(j: int, n: int) -> void:
	if not mail.has(j): return
	var keep: Array = mail[j].filter(func(m): return m.n > n); if keep.size() != mail[j].size(): mail[j] = keep; rev += 1
## How far along its way a ship is, in metres; `part` is the piece of a step not run yet.
func gone(s: Dictionary, part := 0.0) -> float:
	if not s.busy: return 0.0
	return along(clampf(s.t + part - LOAD, 0.0, takes(s)), leg(s), takes(s))
## Metres covered t steps after moving off, on a way of `all` metres that takes `long` steps: gathering speed, steady, slowing down.
static func along(t: float, all: float, long: float) -> float:
	var q := t if t < long * 0.5 else long - t; var g := SPEED * q * q / (2.0 * START) if q < START else SPEED * (q - START * 0.5); return g if t < long * 0.5 else all - g
func eta(s: Dictionary) -> float: return maxf(whole(s) - maxf(s.t, 0.0), 0.0) / Sim.RATE
func save() -> Dictionary: return {version = 2, tick = tick, ships = ships.duplicate(true), cities = cities.map(func(c): return {name = c.name, who = c.who}), players = players.duplicate(true), mail = mail.duplicate(true), sent = sent.duplicate(), treks = treks.duplicate(true), convoys = convoys.duplicate(true)}
func restore(s: Dictionary) -> bool:
	if s.get("version", 0) != 2: return false # version 1 had one ship that carried nothing: everyone starts with a ship at home
	tick = s.tick; ships = s.ships.duplicate(true); players = s.players.duplicate(true); mail = s.mail.duplicate(true); sent = s.sent.duplicate(); treks = s.get("treks", []).duplicate(true); convoys = s.get("convoys", []).duplicate(true)
	for j in mini(s.cities.size(), cities.size()): cities[j].name = s.cities[j].name; cities[j].who = s.cities[j].who
	return true
