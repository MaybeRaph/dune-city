class_name Sands extends RefCounted
## The open desert south of the city: spice, the machines that fetch it, and the worm that hears them. Plain data, like the rest of the rules (Sim).
## Places are in metres, with the city's middle at 0, 0. Every spice works has up to three harvesters ("rigs"), ONE ship that carries them, and one scout flyer.
## The player does the work by hand: scout a field to see its veins, choose where a harvester is set down, steer it along the vein, and decide who gets the ship when the worm comes.
const LAND := Rect2(-640, 620, 1240, 760)   # where spice can come up: open sand, clear of rock
const ROAM := Rect2(-820, 520, 1500, 960)   # where the worm can go, and how far a harvester can be driven
const MOST := 6                             # fields at one time
# the spice itself lies on a grid
const CELL := 6.0
const GRID := Rect2(-780, 500, 1500, 1020)
const GW := 250
const GH := 170
const VEINS := 0.68                         # share of a field's spice that lies in its veins
const WIDE := 12.0                          # how far to each side a harvester reaches
const BITES := 0.05                         # share of the spice under it that a harvester takes up in a step
const GREED := 0.7                          # how much faster it works when it is full than when it is empty
const GATHER := 0.36                        # most spice it can take up in a step
const DRIVE := 0.45                         # metres a step when steered
const CRAWL := 0.16                         # and when its crew is left to itself
const HOLD := 150.0                         # spice in a full harvester
const REFINE := 480.0                       # spice a works can refine and ship a day
const PRICE := 8.0                          # money for one spice
const PURE := 0.6                           # how much more the spice of the deepest sand is worth
const SUPPLY := 0.14                        # how much more often spice comes up with every stage of the city
const HANDS := 0.75                        # what such a crew gathers, against one a player steers
const NOSE := 0.30                          # metres a step for a crew that follows a vein by itself
const WARN := 35                            # steps before the spotters of a watch tower call the ships. With a Citadel they do so at once
const CREW := 6                             # people on board
# ship and flyer
const FLY := 7.0                            # metres a ship covers in one step (70 m a second)
const WING := 9.0                           # and a scout flyer
const LOAD := 25                            # steps to set down, or to hook on when empty
const HEAVY := 45                           # more steps to pull a full harvester free of the sand
const DOCK := 35                            # steps to rise out of the works, or to come down into it
const LOOK := 60                            # steps a scout circles before it knows the veins
const SIGHT := 520.0                        # how far a scout on watch sees wormsign
# the worm
const NOISE := 0.5                          # noise a day from one harvester of loudness 1. The worm wakes near 1
const HUSH := 0.35                          # noise that dies away in a day while none is working
const BITE := 34                            # steps from the first collapse of the sand until the harvester is gone
const STRIKE := 95                          # steps the worm shows itself
const STILL := 0.35                         # chance that it finds a harvester lying still
const AMBUSH := 0.35                        # chance in the deepest sand that it comes up close by
const THUMP := 200                          # price of a thumper
const SENT := 300                           # and of one the Citadel sends by itself
const FOLLOW := 0.4                         # chance that it turns to another harvester when its prey has gone
const BEAT := 500                           # steps a thumper runs
const BLOWN := 0.0007                       # share of a harvester's load the storm carries off in a step
const BURIED := 0.3                         # chance that a harvester left out is under the sand when the storm is over
enum {HOME, RIDE, WORK}                     # a harvester: in the works, under the ship, on the sand
enum {DOCKED, RISE, AIR, SET, HOOK, LANDING}  # a ship
enum {IN, GOING, LOOKING, WATCH, BACK}      # a scout flyer
var decoys := false                         # whether the Citadel sends thumpers by itself
var fields: Array[Dictionary] = []          # {id, x, z, r, full, left, born, seen}
var loose := PackedFloat32Array()           # spice in each cell, scattered
var seam := PackedFloat32Array()            # and in veins
var rev := 0                                # goes up when the spice changes, so the picture knows
var rigs: Array[Dictionary] = []            # {id, yard, who, state, field, x, z, dir, path, load, worth (the same, counted in plain spice), rich, dry, out, tx, tz, called, turn, still}
var ships: Array[Dictionary] = []           # {id, yard, who, state, t, x, z, rig (on the hook), goal (the harvester it flies to), near (the harvester it stays beside, -1: none, and it stays home), own (the player chose that one)}
var beside := 0                             # whether ships stay out beside what they set down: 1 the player wants it, -1 the player doesn't, 0 nobody said, so only once a Citadel stands
var flyers: Array[Dictionary] = []          # {id, yard, who, state, t, x, z, job, field, tx, tz}
var thumpers: Array[Dictionary] = []        # {id, who, x, z, t, heard}
var worm := {}                              # empty, or {x, z, dir, speed, top, state "hunt" "leave" "strike", t, kind "rig" "thumper", rig, tx, tz, shy, seen, deep}
var noise := 0.0
var wake := 1.0                             # how much noise it takes this time
var wary := 0.0                             # how well it knows the trick with the thumper
var rest := 0                               # no worm before this step
var next_field := 0
var next_id := 1
var order_no := 0
var events: Array[Dictionary] = []          # {tick, key, level, text, x, z, long}: things to tell the player
var lost := 0; var gale := false            # whether a sandstorm blows now
var hauled := 0.0                           # all spice ever brought in
var tally := {}                             # how each worm ended

func _init() -> void: loose.resize(GW * GH); seam.resize(GW * GH)
func begin(s: Sim) -> void:
	for far in [0.12, 0.45, 0.9]: _blow(s, far, s.tick - Sim.DAY)
	next_field = s.tick + Sim.DAY * 3; wake = s.chance.randf_range(0.85, 1.25)
## How far out a place is, 0 beside the rock to 1 in the deep sand.
static func deep(z: float) -> float: return clampf((z - LAND.position.y) / LAND.size.y, 0.0, 1.0)
static func pure(z: float) -> float: return 1.0 + PURE * deep(z)
static func _by_id(list: Array[Dictionary], id: int) -> Dictionary:
	for q in list: if q.id == id: return q
	return {}
func field(id: int) -> Dictionary: return _by_id(fields, id)
func rig(id: int) -> Dictionary: return _by_id(rigs, id)
func ship_of(yard: int) -> Dictionary:
	for q in ships: if q.yard == yard: return q
	return {}
## The ship that was told to wait beside this harvester, and the one that has it on the hook.
func minder(r: Dictionary) -> Dictionary:
	for q in ships: if q.near == r.id: return q
	return {}
func carrier(r: Dictionary) -> Dictionary:
	for q in ships: if q.rig == r.id: return q
	return ship_of(r.yard)
## The number the player knows a harvester by.
func number(r: Dictionary) -> int: return rigs.filter(func(q): return q.who == r.who and q.id <= r.id).size()
func field_at(x: float, z: float) -> Dictionary:
	for f in fields: if Vector2(f.x - x, f.z - z).length() < f.r * 1.1: return f
	return {}

# ---- the spice in the sand ----
static func cell(x: float, z: float) -> Vector2i: return Vector2i(clampi(int((x - GRID.position.x) / CELL), 0, GW - 1), clampi(int((z - GRID.position.y) / CELL), 0, GH - 1))
static func spot(c: Vector2i) -> Vector2: return GRID.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL
func _blow(s: Sim, far: float, born: int) -> bool:
	for t in 30:
		var x := s.chance.randf_range(LAND.position.x, LAND.end.x); var z := LAND.position.y + LAND.size.y * clampf(far + s.chance.randf_range(-0.12, 0.12), 0.0, 1.0)
		if fields.any(func(f): return Vector2(f.x - x, f.z - z).length() < 270.0): continue
		var full := roundf(lerpf(420.0, 1350.0, deep(z)) * s.chance.randf_range(0.85, 1.2)); var f := {id = next_id, x = x, z = z, r = 68.0 + full * 0.036, full = full, left = full, born = born, seen = false}; next_id += 1; fields.append(f); _spread(s, f); return true
	return false
## Lay a field's spice into the sand: half scattered, half in a few winding veins.
func _spread(s: Sim, f: Dictionary) -> void:
	var a := cell(f.x - f.r, f.z - f.r); var b := cell(f.x + f.r, f.z + f.r); var w := b.x - a.x + 1; var thin := PackedFloat32Array(); var rich := PackedFloat32Array(); thin.resize(w * (b.y - a.y + 1)); rich.resize(thin.size()); var ts := 0.0; var rs := 0.0; var heart := Vector2(f.x, f.z)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			var d: float = spot(Vector2i(i, j)).distance_to(heart) / f.r
			if d < 1.0: thin[(j - a.y) * w + i - a.x] = (1.0 - d * d) * s.chance.randf_range(0.5, 1.5)
	for n in 2 + int(f.full > 700.0):
		var at: Vector2 = heart + Vector2.from_angle(s.chance.randf() * TAU) * f.r * s.chance.randf_range(0.15, 0.45); var way := s.chance.randf() * TAU; var bend := s.chance.randf_range(-0.05, 0.05)
		for side in 2:
			var p := at; var dir: float = way + side * PI; var curl: float = bend if side == 0 else -bend
			for k in 60:
				p += Vector2.from_angle(dir) * 4.0; curl = clampf(curl + s.chance.randf_range(-0.022, 0.022), -0.09, 0.09); dir += curl
				if p.distance_to(heart) > f.r * 0.92: break
				var c := cell(p.x, p.y)
				for j in range(maxi(c.y - 3, a.y), mini(c.y + 3, b.y) + 1):
					for i in range(maxi(c.x - 3, a.x), mini(c.x + 3, b.x) + 1): var q := (j - a.y) * w + i - a.x; rich[q] = maxf(rich[q], exp(-spot(Vector2i(i, j)).distance_squared_to(p) / 52.0))
	for q in thin.size(): ts += thin[q]; rs += rich[q]
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1): var q := (j - a.y) * w + i - a.x; var g := j * GW + i; loose[g] += thin[q] / ts * f.full * (1.0 - VEINS); seam[g] += rich[q] / rs * f.full * VEINS
	rev += 1
## What lies within reach of a place, in spice.
func under(x: float, z: float) -> float: return _take(x, z, 0.0, 1.0)
func _take(x: float, z: float, share: float, most: float) -> float:
	var a := cell(x - WIDE, z - WIDE); var b := cell(x + WIDE, z + WIDE); var sum := 0.0; var got: Array[int] = []; var here := Vector2(x, z)
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1):
			if spot(Vector2i(i, j)).distance_to(here) <= WIDE: var g := j * GW + i; sum += loose[g] + seam[g]; got.append(g)
	if share <= 0.0: return sum
	var n := minf(sum * share, most)
	if n < 0.0001: return 0.0
	var keep := 1.0 - n / sum
	for g in got: loose[g] *= keep; seam[g] *= keep
	return n
func _clear(f: Dictionary) -> void:
	var a := cell(f.x - f.r, f.z - f.r); var b := cell(f.x + f.r, f.z + f.r); rev += 1
	for j in range(a.y, b.y + 1):
		for i in range(a.x, b.x + 1): loose[j * GW + i] = 0.0; seam[j * GW + i] = 0.0
## The wind covers the poorest field that has been half emptied and that nobody works, so that leftovers never keep new spice from coming up.
func _bury() -> void:
	var poor := {}; var low := 0.5
	for f in fields: if f.left / f.full < low and not rigs.any(func(r): return r.field == f.id and (r.out or r.state != HOME)): low = f.left / f.full; poor = f
	if not poor.is_empty(): _clear(poor); fields.erase(poor)
func say(s: Sim, key: String, level: int, text: String, x := 0.0, z := 0.0, long := 300) -> void:
	events = events.filter(func(e): return e.key != key or e.text != text); events.append({tick = s.tick, key = key, level = level, text = text, x = x, z = z, long = long})

# ---- commands ----
func new_yard(s: Sim, yard: int, who: int) -> void:
	var at := s.middle(s.houses[yard]); ships.append({id = next_id, yard = yard, home = yard, who = who, state = DOCKED, t = 0, x = at.x, z = at.y, rig = 0, near = 0, goal = 0, own = false}); flyers.append({id = next_id + 1, yard = yard, who = who, state = IN, t = 0, x = at.x, z = at.y, job = "", field = 0, tx = at.x, tz = at.y}); next_id += 2
func new_rig(s: Sim, yard: int, who: int) -> void:
	var at := s.middle(s.houses[yard]); rigs.append({id = next_id, yard = yard, who = who, state = HOME, field = 0, x = at.x, z = at.y, dir = 0.0, path = PackedVector2Array(), load = 0.0, worth = 0.0, rich = 0.0, dry = 0, out = false, tx = 0.0, tz = 0.0, called = false, turn = 0, still = false}); next_id += 1
## Every ship hall gives a second ship to the nearest spice works that has only one.
func match_halls(s: Sim) -> void:
	for id in s.civics:
		var h: Dictionary = s.houses[id]; if h.piece != "shiphall" or ships.any(func(q): return q.home == id): continue
		var at := s.middle(h); var best := 0; var near := 1e9
		for y in s.yards:
			var d := s.middle(s.houses[y]).distance_to(at)
			if d < near and ships.filter(func(q): return q.yard == y).size() == 1: near = d; best = y
		if best: ships.append({id = next_id, yard = best, home = id, who = h.who, state = DOCKED, t = 0, x = at.x, z = at.y, rig = 0, near = 0, goal = 0, own = false}); next_id += 1
func drop_hall(id: int) -> void:
	for p in ships: if p.home == id: var r := rig(p.rig); if not r.is_empty() and r.state == RIDE: r.state = HOME; r.out = false; r.load = 0.0; r.worth = 0.0; r.field = 0
	ships = ships.filter(func(q): return q.home != id)
func drop_yard(yard: int) -> void:
	rigs = rigs.filter(func(q): return q.yard != yard); ships = ships.filter(func(q): return q.yard != yard); flyers = flyers.filter(func(q): return q.yard != yard)
## The harvester a "send" would use: one that waits at home, best where a ship is free.
func free_rig(s: Sim, who: int) -> Dictionary:
	var best := {}; var least := 99
	for r in rigs:
		if r.who != who or r.state != HOME or r.out or not s.houses[r.yard].on: continue
		var busy := rigs.filter(func(q): return q.yard == r.yard and (q.out or q.state != HOME)).size() - ships.filter(func(q): return q.yard == r.yard).size()
		if busy < least: least = busy; best = r
	return best
## Every command returns 1 when it was carried out.
func act(s: Sim, c: Dictionary) -> int:
	var who: int = c.get("who", 0); var r := rig(int(c.get("rig", 0))); var mine: bool = not r.is_empty() and r.who == who; var on_sand: bool = mine and r.state == WORK
	match c.do:
		"send": return _send(s, c, who)
		"back": return _back(int(c.get("rig", 0)), who)
		"drive": # {rig, x, z, add}: add lengthens the path instead of starting a new one
			if not on_sand: return 0
			var p := Vector2(clampf(c.x, ROAM.position.x, ROAM.end.x), clampf(c.z, LAND.position.y, ROAM.end.y))
			if not c.get("add", false): r.path = PackedVector2Array()
			if r.path.size() >= 40: return 0
			var path: PackedVector2Array = r.path; path.append(p); r.path = path; r.still = false; return 1
		"stay": # never mind the ship
			if not on_sand or not r.called or r.load >= HOLD - 0.5 or _hooking(r): return 0
			r.called = false; r.dry = 0; return 1
		"still": # engines off: it gathers nothing and makes no sound
			if not on_sand: return 0
			r.still = bool(c.on); return 1
		"near": # the ship stays beside this harvester while it has nothing else to do
			if not mine: return 0
			var p := minder(r)
			if not c.on: if not p.is_empty(): p.near = -1 if stays(s) else 0; p.own = false
			if not c.on: return 1
			if p.is_empty(): # the one that is easiest to spare, any works' or ship hall's
				for q in ships: if q.who == who and (p.is_empty() or _tied(q, r) < _tied(p, r)): p = q
			if p.is_empty(): return 0
			p.near = r.id; p.own = true; return 1
		"beside": # {on}: from now on ships stay out beside what they set down
			beside = 1 if c.on else -1 if s.has("citadel") else 0
			for p in ships: if p.who == who and p.near < 0: p.near = 0
			return 1
		"decoys": # {on}: the Citadel sends thumpers by itself
			if not s.has("citadel"): return 0
			decoys = bool(c.on); return 1
		"scout": # {field}
			if s.storm(): return 0
			var f := field(int(c.field)); var w := {} if f.is_empty() else _flyer(who, Vector2(f.x, f.z))
			if w.is_empty(): return 0
			w.job = "scout"; w.field = f.id; w.tx = f.x; w.tz = f.z; w.state = GOING; w.t = 0; return 1
		"thump": # {x, z}
			var p := Vector2(c.x, c.z)
			if not LAND.grow(80).has_point(p) or s.money < THUMP or s.storm(): return 0
			var w := _flyer(who, p)
			if w.is_empty(): return 0
			s.money -= THUMP; w.paid = THUMP; w.job = "thump"; w.tx = p.x; w.tz = p.y; w.state = GOING; w.t = 0; return 1
	return 0
func _send(s: Sim, c: Dictionary, who: int) -> int: # {field} or {x, z}
	var at := Vector2(c.get("x", 0.0), c.get("z", 0.0)); var f := field(int(c.field)) if c.has("field") else field_at(at.x, at.y); var r := free_rig(s, who)
	if f.is_empty() or r.is_empty(): return 0
	if not c.has("x"): at = Vector2(f.x, f.z)
	for turn in 8: # never two on one spot
		if not _crowded(r, at): break
		at = Vector2(f.x, f.z) + Vector2.from_angle(turn * TAU / 8) * f.r * 0.62
	r.field = f.id; r.tx = at.x; r.tz = at.y; r.out = true; order_no += 1; r.turn = order_no; return 1
## Call a harvester home, or all of them (0), the hunted one first. Asked for twice, it goes to the front of the queue.
func _back(id: int, who: int) -> int:
	var n := 0; var list := rigs.filter(func(r): return r.who == who and (id == 0 or r.id == id))
	if worm.get("kind", "") == "rig": list.sort_custom(func(a, b): return a.id == worm.rig and b.id != worm.rig)
	for r in list:
		if r.state != WORK: n += int(r.out); r.out = false; continue
		if r.called and id: r.turn = rigs.reduce(func(m, q): return mini(m, q.turn), 0) - 1
		elif not r.called: order_no += 1; r.turn = order_no; r.called = true
		n += 1
	return mini(n, 1)
## The flyer to use: one that isn't carrying a thumper already, best one with nothing to do, then the nearest.
func _flyer(who: int, to: Vector2) -> Dictionary:
	var best := {}; var low := 1e9
	for w in flyers:
		if w.who != who or w.job == "thump": continue
		var v := Vector2(w.x, w.z).distance_to(to) + (0.0 if w.state == IN or w.state == BACK else 900.0)
		if v < low: low = v; best = w
	return best
## Steps to pull a harvester free: the fuller, the longer.
static func lift(r: Dictionary) -> int: return LOAD + int(HEAVY * r.load / HOLD)
func _hooking(r: Dictionary) -> bool: return ships.any(func(p): return p.state == HOOK and p.rig == r.id)

# ---- time ----
func step(s: Sim) -> void:
	gale = s.storm()
	if s.tick == s.storm_at - 3 * Sim.DAY / 4: _shelter(s)
	if gale and worm.get("state", "") == "hunt": worm.state = "leave"; worm.t = 0; _tally("storm"); say(s, "turned", 0, "The storm drowns every sound. The worm has turned away.", worm.x, worm.z, 200)
	if s.tick >= next_field:
		next_field = s.tick + int(s.chance.randi_range(2 * Sim.DAY, 7 * Sim.DAY / 2) / (1.0 + SUPPLY * s.stage))
		if fields.size() >= MOST: _bury()
		if fields.size() < MOST and _blow(s, s.chance.randf(), s.tick): var f: Dictionary = fields[-1]; say(s, "blow", 0, "Spice has come up in the desert: about %d." % f.full, f.x, f.z)
	var loud := 0.0
	for p in ships: loud += _ship(s, p)
	for r in rigs: if r.state == WORK: loud += _work(s, r)
	for w in flyers: _scout(s, w)
	for q in thumpers: q.t += 1; loud += 5.0
	if gale: loud = 0.0 # it hears nothing through the storm
	thumpers = thumpers.filter(func(q): return q.t < BEAT)
	noise = minf(noise + loud * NOISE / Sim.DAY, maxf(noise, wake)) if loud > 0.0 else maxf(noise - HUSH / Sim.DAY, 0.0); wary = maxf(wary - 0.25 / Sim.DAY, 0.0)
	for f in fields: if f.left < f.full * 0.28 and not rigs.any(func(r): return r.field == f.id and (r.out or r.state != HOME)): f.left = 0.0; _clear(f)
	fields = fields.filter(func(f): return f.left > 0.0); events = events.filter(func(e): return s.tick - e.tick < e.long)
	if s.tick % 50 == 0: _orders(s)
	_worm(s)
static func _go(q: Dictionary, x: float, z: float, fast: float) -> bool: # true when there
	var d := Vector2(x - q.x, z - q.z); var l := d.length()
	if l <= fast: q.x = x; q.z = z; return true
	d *= fast / l; q.x += d.x; q.z += d.y; return false
## The harvester a ship should fetch next: the first that called, unless another ship has it already or can be there sooner. It fetches for its own works, and whatever it waits beside.
func _calls(s: Sim, p: Dictionary) -> Dictionary:
	var best := {}
	for r in rigs: if r.state == WORK and r.called and _serves(p, r) and (best.is_empty() or r.turn < best.turn) and not ships.any(func(q): return q.id != p.id and (q.goal == r.id or q.goal == 0 and q.rig == 0 and _serves(q, r) and _sooner(s, r, q, p))): best = r
	return best
static func _serves(p: Dictionary, r: Dictionary) -> bool: return p.yard == r.yard or p.near == r.id
func _sooner(s: Sim, r: Dictionary, q: Dictionary, p: Dictionary) -> bool: # the one that waits beside it goes first, unless the other is there well before
	var a := _lift_by(s, r, q) - 3.0 * int(q.near == r.id); var b := _lift_by(s, r, p) - 3.0 * int(p.near == r.id); return a < b or a == b and q.id < p.id
## How hard it is to spare a ship for this harvester: 0 its works' own with nobody to wait beside, then another works', then those that would leave one alone, last those the player has placed.
func _tied(p: Dictionary, r: Dictionary) -> int:
	var on := rig(p.near); var tied := 0 if on.is_empty() or on.state == HOME and not on.out else 2 if p.own else 1; return tied * 2 + int(p.yard != r.yard)
## Where the Citadel may send thumpers by itself: one for each worm, and only when the ships can't have everyone off the sand in time, since the worm learns the trick. It is planted off to the side, before the worm.
func _decoy(s: Sim) -> void:
	if worm.t < 3 or worm.get("decoy", false) or _all_safe(s) or flyers.any(func(w): return w.job == "thump") or thumpers.any(func(q): return q.heard >= 0): return
	var r := rig(worm.rig); worm.decoy = true; if r.is_empty() or r.state != WORK: return
	var at := Vector2(r.x, r.z); var p := at + (Vector2(worm.x, worm.z) - at).normalized().rotated(0.7) * 330.0; var in_ := LAND.grow(80); p = p.clamp(in_.position, in_.end - Vector2.ONE); var w := _flyer(r.who, p)
	if w.is_empty(): return
	if s.money < SENT: say(s, "decoy", 1, "The Citadel has no money for a thumper. One costs %d." % SENT, r.x, r.z, 150); return
	s.money -= SENT; w.paid = SENT; w.job = "thump"; w.tx = p.x; w.tz = p.y; _now(w, GOING); say(s, "decoy", 0, "The Citadel sends a thumper against the worm.", p.x, p.y, 120)
## Whether the worm can't get anyone any more: it has given up, or every harvester near by has a ship of its own on the way that is off with it before the worm comes.
func _all_safe(s: Sim) -> bool: return worm.get("state", "") != "hunt" or rigs.all(func(r): return r.state != WORK or r.still or Vector2(r.x - worm.tx, r.z - worm.tz).length() > 750.0 or ships.any(func(p): return p.goal == r.id) and lift_in(s, r) + 2.0 < worm_in(r))
## Back to the field it watched, or home.
func _resume(w: Dictionary, f: Dictionary) -> void:
	w.job = ""
	if f.is_empty(): _now(w, BACK)
	else: w.tx = f.x; w.tz = f.z; w.job = "scout"; _now(w, GOING)
## Whether ships stay out by themselves.
func stays(s: Sim) -> bool: return beside > 0 or beside == 0 and s.has("citadel")
## If they do, a ship that has nobody to wait beside looks for a harvester that stands alone: first one of its own works, then the deepest.
func _settle(s: Sim, p: Dictionary) -> void:
	if not stays(s): if p.near > 0 and not p.own: p.near = 0
	if not stays(s) or p.near < 0 or not _beside(p).is_empty(): return
	var best := {}
	for r in rigs: if r.who == p.who and r.state == WORK and minder(r).is_empty() and (best.is_empty() or int(r.yard == p.yard) * 1e6 + r.z > int(best.yard == p.yard) * 1e6 + best.z): best = r
	if not best.is_empty(): p.near = best.id; p.own = false
## Whether a ship that waits beside a harvester has to go in for one that waits in the works: not while the works' other ship is free and nearer.
func _fetches(s: Sim, p: Dictionary) -> bool:
	var n := rigs.filter(func(q): return q.yard == p.yard and q.state == HOME and q.out).size(); if n == 0 or not s.houses[p.yard].on or s.crew <= 0.05: return false
	var far := func(q: Dictionary) -> float: return s.middle(s.houses[q.home]).distance_to(Vector2(q.x, q.z)) + q.id * 0.001
	return ships.filter(func(q): return q.id != p.id and q.yard == p.yard and q.goal == 0 and (q.rig == 0 or q.state == LANDING) and far.call(q) < far.call(p)).size() < n
func _beside(p: Dictionary) -> Dictionary:
	var r := rig(p.near); return r if not r.is_empty() and r.state == WORK else {}
func _now(p: Dictionary, state: int) -> void: p.state = state; p.t = 0
## One step of a ship. It makes a little noise of its own when it waits over the sand.
func _ship(s: Sim, p: Dictionary) -> float:
	var yard: Dictionary = s.houses[p.yard]; var base := s.middle(s.houses[p.home]); var r := rig(p.rig); p.t += 1; p.goal = p.rig if p.state == HOOK else _calls(s, p).get("id", 0) if r.is_empty() else 0; if r.is_empty(): _settle(s, p)
	match p.state:
		DOCKED:
			if gale: return 0.0
			var next := rig(p.goal); var go := not next.is_empty() or not _beside(p).is_empty()
			if next.is_empty() and yard.on and s.crew > 0.05: # nobody waits out there: take the next one out
				for q in rigs: if q.yard == p.yard and q.state == HOME and q.out and (next.is_empty() or q.turn < next.turn): next = q
				if not next.is_empty(): next.state = RIDE; p.rig = next.id; go = true
			if go: _now(p, RISE)
		RISE:
			if p.t > DOCK: _now(p, AIR)
		AIR:
			if gale and r.is_empty(): # caught out: straight home, slowly
				if _go(p, base.x, base.y, FLY * 0.6): _now(p, LANDING)
				return 0.0
			if not r.is_empty(): # something on the hook
				if gale: r.out = false
				if r.out and _go(p, r.tx, r.tz, FLY): _now(p, SET)
				elif not r.out and _go(p, base.x, base.y, FLY * (0.6 if gale else 1.0)): _now(p, LANDING)
				r.x = p.x; r.z = p.z; return 0.0
			var call := rig(p.goal); var wait := _beside(p)
			if not call.is_empty():
				if _go(p, call.x, call.z, FLY): p.rig = call.id; _now(p, HOOK)
			elif not wait.is_empty() and not _fetches(s, p):
				if _go(p, wait.x + 45.0, wait.z, FLY): return 0.25
			elif _go(p, base.x, base.y, FLY): _now(p, LANDING)
		SET:
			if p.t > LOAD: r.state = WORK; r.out = false; r.called = false; r.still = false; r.path = PackedVector2Array(); r.dry = 0; r.rich = 0.0; r.dir = atan2(r.tz - base.y, r.tx - base.x); p.rig = 0; _now(p, AIR); _attend(s, p, r)
		HOOK:
			if p.t > lift(r): r.state = RIDE; r.out = false; r.called = false; r.still = false; r.path = PackedVector2Array(); _now(p, AIR)
		LANDING:
			if p.t > DOCK:
				if not r.is_empty(): s.houses[r.yard].spice += r.worth; hauled += r.load * s.gift.spice; r.load = 0.0; r.worth = 0.0; r.state = HOME; r.field = 0; r.out = false
				p.rig = 0; _now(p, DOCKED)
	return 0.0
## If ships stay out, one stays with what it has just set down, unless the player gave it another to look after.
func _attend(s: Sim, p: Dictionary, r: Dictionary) -> void:
	if not stays(s) or p.own and not _beside(p).is_empty(): return
	for q in ships: if q.near == r.id: q.near = 0; q.own = false
	p.near = r.id; p.own = false
## One step of a harvester on the sand. Returns how loud it is.
func _work(s: Sim, r: Dictionary) -> float:
	if gale: r.rich = 0.0; r.load *= 1.0 - BLOWN; r.worth *= 1.0 - BLOWN; return 0.0 # shut tight, while the wind takes what lies loose on board
	if r.still: r.rich = 0.0; return 0.0
	if _hooking(r): return loudness(r)
	var f := field_at(r.x, r.z)
	if not f.is_empty(): r.field = f.id
	if r.load < HOLD - 0.01:
		var fast := CRAWL; var skill := 1.0; var want: float = r.dir + 0.004; var path: PackedVector2Array = r.path
		if path.size() and path[0].distance_to(Vector2(r.x, r.z)) < 7.0: path = path.slice(1); r.path = path
		if path.size(): want = (path[0] - Vector2(r.x, r.z)).angle(); fast = DRIVE * (0.35 + 0.65 * maxf(cos(want - r.dir), 0.0))
		elif s.stage >= Stages.FOLLOW and f.get("seen", false): # the crew follows the vein, though not as well as a player who looks ahead
			if (s.tick + r.id * 7) % 25 == 0 or not r.has("nose"): r.nose = _nose(r)
			want = r.nose; fast = NOSE; skill = HANDS
		else: # left to itself it wanders over the field, and doesn't know where the veins are
			var home := field(r.field)
			if not home.is_empty() and Vector2(home.x - r.x, home.z - r.z).length() > home.r * 0.75: want = atan2(home.z - r.z, home.x - r.x)
		r.dir = _turn(r.dir, want, 0.07); r.x += cos(r.dir) * fast; r.z = maxf(r.z + sin(r.dir) * fast, LAND.position.y)
		var hot: float = 0.8 + GREED * r.load / HOLD; var most: float = GATHER * (0.3 + 0.7 * s.crew) * hot * skill; var n := minf(_take(r.x, r.z, BITES * hot * skill, most), HOLD - r.load); r.load += n; r.worth += n * pure(r.z) * s.gift.spice; r.rich = lerpf(r.rich, n / most, 0.06); r.dry = r.dry + 1 if r.rich < 0.1 else 0
		if not f.is_empty(): f.left -= n
		if s.tick % 10 == 0: rev += 1
	if not r.called and (r.load >= HOLD - 0.01 or r.dry > (250 if r.path.is_empty() else 450)):
		var full: bool = r.load >= HOLD - 0.01; order_no += 1; r.turn = order_no; r.called = true; say(s, "full", 0, "Harvester %d %s and calls the ship." % [number(r), "is full" if full else "finds no more spice"], r.x, r.z, 120)
	return loudness(r)
static func loudness(r: Dictionary) -> float: return 0.0 if r.still else (0.55 + 1.5 * pow(deep(r.z), 1.3)) * (0.35 if r.load >= HOLD - 0.01 else 1.0)
func _scout(s: Sim, w: Dictionary) -> void:
	var base := s.middle(s.houses[w.yard]); w.t += 1; var f := field(w.field)
	if gale and w.state != IN and w.state != BACK:
		if w.job == "thump": s.money += w.get("paid", THUMP)
		w.job = ""; w.field = 0; _now(w, BACK)
	match w.state:
		GOING:
			if w.job == "thump" and w.get("paid", 0) == SENT and _all_safe(s): s.money += SENT; _resume(w, f); say(s, "decoy", 0, "The ships have everyone in time, so the Citadel keeps its thumper.", w.x, w.z, 100); return # and the money comes back
			if not _go(w, w.tx, w.tz, WING): return
			_now(w, LOOKING)
			if w.job == "thump":
				thumpers.append({id = next_id, who = w.who, x = w.x, z = w.z, t = 0, heard = 0}); next_id += 1; _resume(w, f)
		LOOKING:
			if w.t <= LOOK: return
			_now(w, WATCH); w.job = ""
			if not f.is_empty() and not f.seen: f.seen = true; rev += 1; say(s, "seen", 0, "The scout has found the veins. Set a harvester down on one.", f.x, f.z, 150)
		WATCH:
			if f.is_empty() and not rigs.any(func(r): return r.state == WORK and Vector2(r.x - w.x, r.z - w.z).length() < SIGHT): w.field = 0; _now(w, BACK)
		BACK:
			if _go(w, base.x, base.y, WING): _now(w, IN)
## Whether a scout on watch can see this place.
func watched(x: float, z: float) -> bool: return flyers.any(func(w): return w.state in [LOOKING, WATCH] and Vector2(w.x - x, w.z - z).length() < SIGHT)
## The way a crew would go from here: toward the richest sand it can see around it.
func _nose(r: Dictionary) -> float:
	var best: float = r.dir; var top := 0.5
	for ring in [16.0, 34.0]:
		for i in 9: var a: float = r.dir + (i - 4) * 0.62; var v: float = under(r.x + cos(a) * ring, r.z + sin(a) * ring) / (1.0 + absf(i - 4) * 0.12) / (1.0 + ring * 0.012); if v > top: top = v; best = a
	if top <= 0.5: var f := field(r.field); if not f.is_empty(): best = atan2(f.z - r.z, f.x - r.x)
	return best
## Standing orders from the citadel: works that have one scout, send and fetch by themselves, two harvesters at a time, but where ships stay outside never more than there are ships. They wait while the worm is about.
func _orders(s: Sim) -> void:
	if not worm.is_empty() or not s.has("citadel") or gale or s.storm_at - s.tick < Sim.DAY * 3 / 2: return
	for y in s.yards:
		var how: int = s.houses[y].get("orders", 0); if how == 0 or not s.houses[y].on: continue
		var r := {}; var busy := 0
		for q in rigs: if q.yard == y: busy += int(q.out or q.state != HOME); if r.is_empty() and q.state == HOME and not q.out: r = q
		if r.is_empty() or busy >= (mini(2, ships.filter(func(q): return q.yard == y).size()) if stays(s) else 2): continue
		var best := {}; var top := 0.0
		for f in fields:
			if how == 1 and deep(f.z) > 0.45: continue
			var v: float = f.left / (1.0 + 1.5 * rigs.filter(func(q): return q.field == f.id).size()); if v > top: top = v; best = f
		if best.is_empty(): continue
		if not best.seen:
			if not flyers.any(func(w): return w.field == best.id and w.state in [GOING, LOOKING]): act(s, {do = "scout", who = r.who, field = best.id})
			continue
		var at := Vector2(best.x, best.z); var rich := -1.0
		for i in 24:
			var p: Vector2 = Vector2(best.x, best.z) + Vector2.from_angle(i * 2.4) * best.r * sqrt(i / 24.0) * 0.8; var v := under(p.x, p.y)
			if v > rich and not _crowded(r, p): rich = v; at = p
		r.field = best.id; r.tx = at.x; r.tz = at.y; r.out = true; order_no += 1; r.turn = order_no
func _crowded(r: Dictionary, at: Vector2) -> bool: return rigs.any(func(q): return q.id != r.id and (q.state == WORK and Vector2(q.x, q.z).distance_to(at) < 55.0 or q.out and Vector2(q.tx, q.tz).distance_to(at) < 55.0))
## Seconds at normal speed until the worm is there, and until the ship has this harvester off the sand.
func worm_in(r: Dictionary) -> float: return maxf(Vector2(worm.x - r.x, worm.z - r.z).length() / maxf((worm.speed + worm.top) * 0.5, 0.1) / Sim.RATE, 0.0)
func lift_in(s: Sim, r: Dictionary) -> float:
	var low := 1e9
	for p in ships:
		if not _serves(p, r): continue
		if p.goal == r.id or p.rig == r.id: return _lift_by(s, r, p)
		low = minf(low, _lift_by(s, r, p))
	return low
func _lift_by(s: Sim, r: Dictionary, p: Dictionary) -> float:
	var b := s.middle(s.houses[p.home]); var at := Vector2(p.x, p.z); var t := float(lift(r)); var on := rig(p.rig)
	match p.state:
		DOCKED: t += DOCK
		RISE: t += DOCK - p.t
		HOOK:
			if p.rig == r.id: return (lift(r) - p.t) / Sim.RATE
		LANDING: t += DOCK * 2 - p.t
	if not on.is_empty() and p.state in [RISE, AIR, SET, HOOK]: # first it has to set that one down, or bring it home
		var d := Vector2(on.tx, on.tz) if on.out else b; t += at.distance_to(d) / FLY + (LOAD if on.out else DOCK * 2); at = d
	return (t + at.distance_to(Vector2(r.x, r.z)) / FLY) / Sim.RATE

# ---- sandstorms ----
## A watch tower or a standing order sees it coming and calls in what is outside. "Stay out here" still overrules it.
func _shelter(s: Sim) -> void:
	var n := 0; var high := s.has("watchtower")
	for r in rigs: if r.state == WORK and not r.called and (high or s.houses[r.yard].get("orders", 0) > 0): n += _back(r.id, r.who)
	if n: say(s, "shelter", 0, "A storm is coming, so %s called in." % ("your harvester is" if n == 1 else "%d harvesters are" % n), 0.0, 0.0, 200)
func after_storm(s: Sim) -> void:
	for r in rigs.duplicate():
		if r.state != WORK: continue
		r.called = false; r.dry = 0
		if s.chance.randf() < BURIED: var who := number(r); rigs.erase(r); lost += 1; for p in ships: if p.near == r.id: p.near = 0
		if not rigs.has(r): s.lose(CREW); say(s, "buried", 2, "The storm has buried a harvester with its crew of %d." % CREW, r.x, r.z, 450)
	next_field = s.tick + 1; say(s, "calm", 0, "The storm has passed. It has uncovered fresh spice.", 0.0, 0.0, 250)

# ---- the worm ----
## Everything it can hear: {kind, id, x, z, loud}.
func _sources() -> Array:
	var out := []
	for r in rigs: if r.state == WORK and not r.still: out.append({kind = "rig", id = r.id, x = r.x, z = r.z, loud = loudness(r)})
	for q in thumpers: if q.heard >= 0: out.append({kind = "thumper", id = q.id, x = q.x, z = q.z, loud = 4.0})
	return out
func _aim(q: Dictionary) -> void: worm.kind = q.kind; worm.rig = q.id; worm.tx = q.x; worm.tz = q.z
func _worm(s: Sim) -> void:
	if worm.is_empty(): _rouse(s); return
	worm.t += 1; var prey := rig(worm.rig) if worm.kind == "rig" else _by_id(thumpers, worm.rig); var on_sand: bool = not prey.is_empty() and (worm.kind == "thumper" or prey.state == WORK)
	if worm.state == "strike": _strike(s, prey, on_sand); return
	if worm.state == "hunt":
		if on_sand and not prey.get("still", false): worm.tx = prey.x; worm.tz = prey.z # it goes to where it last heard it
		if worm.t % 10 == 0: _weigh(s)
		if worm.kind == "rig" and worm.t >= (0 if s.has("citadel") else WARN) and worm.get("told", 0) != worm.rig and s.has("watchtower"): _spotters(s) # once for each harvester it goes for
		if decoys and worm.kind == "rig" and s.has("citadel"): _decoy(s)
		var to := Vector2(worm.tx - worm.x, worm.tz - worm.z); var d := to.length()
		if not worm.seen and (watched(worm.tx, worm.tz) or d < 430.0): worm.seen = true
		if worm.shy and d < 330.0: worm.state = "leave"; worm.t = 0; _tally("turned"); say(s, "turned", 0, "The worm turned away.", worm.x, worm.z, 200); return
		if d < 12.0:
			prey = rig(worm.rig) if worm.kind == "rig" else _by_id(thumpers, worm.rig); var there: bool = not prey.is_empty() and (worm.kind == "thumper" or prey.state == WORK) and Vector2(prey.x - worm.x, prey.z - worm.z).length() < 40.0
			if there and prey.get("still", false) and s.chance.randf() > STILL: there = false; say(s, "missed", 0, "It passed under Harvester %d and did not find it." % number(prey), prey.x, prey.z, 250)
			worm.t = 0
			if there: worm.state = "strike"; worm.x = prey.x; worm.z = prey.z
			else: worm.state = "leave"; _tally("lost the trail")
			return
		worm.speed = minf(worm.speed + 0.003, worm.top); var sway := 0.42 * sin(worm.t * 0.035) * clampf((d - 150.0) / 400.0, 0.0, 1.0)
		worm.dir = _turn(worm.dir, atan2(to.y, to.x) + sway, 0.02 if d > 120.0 else 0.2)
	else: # sink away to the south
		worm.dir = _turn(worm.dir, 1.2 if worm.x < 0.0 else 1.9, 0.02)
		if worm.t > 110: _gone(s); return
	worm.x += cos(worm.dir) * worm.speed; worm.z += sin(worm.dir) * worm.speed
func _rouse(s: Sim) -> void:
	if noise < wake or s.tick < rest: return
	var all := _sources()
	if all.is_empty(): return
	var sum := 0.0
	for q in all: sum += q.loud
	var pick := s.chance.randf() * sum; var q: Dictionary = all[-1]
	for o in all:
		pick -= o.loud
		if pick <= 0.0: q = o; break
	var far_out := deep(q.z); var near := s.chance.randf() < AMBUSH * far_out; var room := 190.0 if near else lerpf(980.0, 880.0, far_out) + (300.0 if watched(q.x, q.z) else 0.0); var at := Vector2.ZERO; var miss := 1e9
	for t in 24: # it comes from the deep. A scout on watch sees it from farther off
		var p := Vector2(s.chance.randf_range(ROAM.position.x - 200.0, ROAM.end.x + 200.0), s.chance.randf_range(ROAM.position.y + 300.0, ROAM.end.y + 300.0)); var e := absf(p.distance_to(Vector2(q.x, q.z)) - room)
		if e < miss: miss = e; at = p
	worm = {x = at.x, z = at.y, dir = atan2(q.z - at.y, q.x - at.x), speed = lerpf(1.7, 2.3, far_out), top = lerpf(2.6, 3.2, far_out), state = "hunt", t = 0, kind = q.kind, rig = q.id, tx = q.x, tz = q.z, shy = s.chance.randf() < 0.12, seen = false, deep = far_out}; _weigh(s)
	if s.speed > 1: s.speed = 1 # time to think
func _strike(s: Sim, prey: Dictionary, on_sand: bool) -> void:
	if worm.t == BITE and on_sand:
		if worm.kind == "thumper": thumpers.erase(prey); wary += 1.0; _tally("thumper")
		else:
			for p in ships: if p.rig == prey.id: p.rig = 0; _now(p, AIR)
			var who := number(prey); rigs.erase(prey); lost += 1; _tally("ate"); s.lose(CREW); say(s, "eaten", 2, "The worm took Harvester %d, its crew of %d and %d spice." % [who, CREW, prey.load], prey.x, prey.z, 450)
	if worm.t <= STRIKE: return
	var more := _sources().filter(func(q): return q.kind == "rig" and Vector2(q.x - worm.x, q.z - worm.z).length() < 750.0)
	if worm.kind == "rig" and more.size() and s.chance.randf() < 0.35 + 0.45 * worm.deep: worm.state = "hunt"; worm.t = 0; worm.speed = 1.5; worm.shy = false; worm.decoy = false; _aim(more[0]); _tally("came back"); return
	_gone(s)
## The spotters of a watch tower call the ships for the harvester it goes for, and for every other in the same field, since it may turn to one of those. The hunted one goes first. "Stay out here" still overrules them: they ask for a neighbour only once.
func _spotters(s: Sim) -> void:
	var r := rig(worm.rig); worm.told = worm.rig; if r.is_empty() or r.state != WORK: return # _weigh may just have changed its mind, so look again
	var fresh: bool = not r.called and not r.still; var asked: Array = worm.get("asked", []); var near: Array[Dictionary] = rigs.filter(func(q): return q.id != r.id and q.who == r.who and q.field == r.field and q.state == WORK and not q.called and not q.still and not q.id in asked)
	if not r.still: _back(r.id, r.who)
	for q in near: _back(q.id, q.who)
	worm.asked = asked + [r.id] + near.map(func(q): return q.id); var n := near.size(); if not fresh and n == 0: return
	say(s, "spotters", 1, "The spotters called in %s." % ("Harvester %d" % number(r) + ("" if n == 0 else " and the other one in its field" if n == 1 else " and the other %d in its field" % n) if fresh else "the rest of the field around Harvester %d" % number(r)), r.x, r.z, 120)
## Choose again what to go for: near and loud things pull hardest. Close to its prey it has made up its mind.
func _weigh(s: Sim) -> void:
	var here := Vector2(worm.x, worm.z)
	var now := rig(worm.rig) if worm.kind == "rig" else _by_id(thumpers, worm.rig); var hears: bool = not now.is_empty() and (worm.kind == "thumper" or now.state == WORK and not now.still)
	if hears: worm.lost = false
	elif not worm.get("lost", false): worm.lost = true; worm.deaf = s.chance.randf() > FOLLOW * (0.5 + 0.5 * worm.deep) # its prey fell silent: it may turn to another, or only search the spot
	if hears and here.distance_to(Vector2(worm.tx, worm.tz)) < 140.0: return
	for q in thumpers:
		if q.heard: continue
		q.heard = 1 if s.chance.randf() < 0.92 - 0.24 * wary else -1
		if q.heard < 0: say(s, "wary", 1, "The worm ignores the thumper. It has heard that trick before.", q.x, q.z, 200)
	var best := {}; var low := 1e9
	for q in _sources():
		if q.kind == "rig" and not hears and (worm.deaf or here.distance_to(Vector2(q.x, q.z)) > 700.0): continue
		var v: float = here.distance_to(Vector2(q.x, q.z)) / q.loud * (0.75 if q.id == worm.rig else 1.0)
		if v < low: low = v; best = q
	if not best.is_empty(): _aim(best)
static func _turn(a: float, b: float, most: float) -> float: return a + clampf(wrapf(b - a, -PI, PI), -most, most)
func _tally(k: String) -> void: tally[k] = tally.get(k, 0) + 1
func _gone(s: Sim) -> void:
	var ate: bool = worm.state == "strike"; noise = 0.0 if ate else 0.25; rest = s.tick + int(Sim.DAY * ((0.6 if worm.kind == "thumper" else 1.6) if ate else 0.8)); worm = {}; wake = s.chance.randf_range(0.8, 1.25)

# ---- words ----
## Messages for the player: [urgency, key, words, what a click can do about it].
func news(s: Sim, who := 0) -> Array:
	var out := []; var mine := rigs.filter(func(r): return r.who == who); var state: String = worm.get("state", "")
	if state == "hunt":
		var r := rig(worm.rig) if worm.kind == "rig" else {}; var live: bool = not r.is_empty() and r.state == WORK
		if not worm.seen: out.append([2, "tremor", "The sand is trembling. Something out there has heard you.", {x = worm.tx, z = worm.tz, all = mine.any(func(q): return q.state == WORK and not q.called)}])
		elif live:
			var how := "Wormsign, close to Harvester %d!" % number(r)
			if r.still: how = "Wormsign, close to Harvester %d. It lies still." % number(r)
			elif watched(r.x, r.z): how = "Wormsign! About %d seconds from Harvester %d. The ship needs %d to lift it." % [maxi(ceili(worm_in(r)), 1), number(r), ceili(lift_in(s, r))]
			out.append([2, "worm", how, {rig = r.id, x = r.x, z = r.z, back = not r.called and not r.still, still = not r.still and not _hooking(r)}])
		elif worm.kind == "thumper": out.append([1, "lured", "The worm is following the thumper.", {x = worm.x, z = worm.z}])
	elif state == "strike" and worm.kind == "rig" and worm.t < BITE: out.append([2, "strike", "The sand is falling away under the harvester.", {x = worm.x, z = worm.z}])
	for e in events: out.append([e.level, e.key, e.text, {x = e.x, z = e.z}])
	var free := mine.filter(func(r): return r.state == HOME and not r.out).size()
	var known := fields.any(func(f): return f.seen)
	if free and fields.size(): out.append([0, "waiting", "%s in the works. " % ("A harvester waits" if free == 1 else "%d harvesters wait" % free) + ("Choose Harvest, then click the exact spot to set it down." if known else "First choose Scout and click a spice field, to find its rich veins."), {tool = "harvest" if known else "scout"}])
	return out

func save() -> Dictionary:
	return {fields = fields.duplicate(true), loose = loose.duplicate(), seam = seam.duplicate(), rigs = rigs.duplicate(true), ships = ships.duplicate(true), flyers = flyers.duplicate(true), thumpers = thumpers.duplicate(true), worm = worm.duplicate(), noise = noise, wake = wake, wary = wary, rest = rest, next_field = next_field, next_id = next_id, order_no = order_no, events = events.duplicate(true), lost = lost, hauled = hauled, beside = beside, decoys = decoys}
func restore(s: Sim, d: Dictionary) -> void:
	fields.assign(d.fields.duplicate(true)); noise = d.noise; wake = d.wake; rest = d.rest; next_field = d.next_field; next_id = d.next_id; events.assign(d.events.duplicate(true)); lost = d.lost; beside = int(d.get("beside", 0)); decoys = d.get("decoys", false); rev += 1
	if d.has("ships"):
		loose = d.loose.duplicate(); seam = d.seam.duplicate(); rigs.assign(d.rigs.duplicate(true)); ships.assign(d.ships.duplicate(true)); for p in ships: p.home = p.get("home", p.yard); p.goal = p.get("goal", 0); p.own = p.get("own", p.near > 0)
		flyers.assign(d.flyers.duplicate(true)); thumpers.assign(d.thumpers.duplicate(true)); worm = d.worm.duplicate(); wary = d.wary; order_no = d.order_no; hauled = d.hauled; return
	# from before harvesters were steered by hand: everybody is home, with what they had on board
	events.clear()
	for f in fields: f.full = f.left; f.r = 68.0 + maxf(f.full, 200.0) * 0.036; f.seen = false; _spread(s, f)
	for y in s.yards: new_yard(s, y, s.houses[y].who)
	for r in d.rigs: if s.houses.has(r.yard): new_rig(s, r.yard, r.who); s.houses[r.yard].spice += r.load
