class_name Refuge extends Sim
## A refuge in the deep desert: a few people hidden among dark rock. The same clock, commands and saving as a city (Sim), but its own rules: no roads and no
## districts, every piece is put down by hand near the others. What it lives on is supplies (kept in `money`), water, shelter from the storms, and quiet.
## Noise builds up in the sand (`stir`) until a worm comes for the loudest thing it can reach. Rock keeps it out, so where you build matters (`open_sand`).
## cells wide and deep, homes, people it shelters in a storm, workers, noise a day at full work, price in supplies. water: caught a day. store: water it holds.
## saves: people whose water it halves. makes: supplies a day. calm: how far it hides others, in cells.
const PIECES := {
	hearth = {w = 7, d = 7, homes = 0, shelter = 30, jobs = 0, noise = 0.0, cost = 0, store = 240.0},
	veil = {w = 3, d = 3, homes = 6, shelter = 0, jobs = 0, noise = 0.0, cost = 15},
	burrow = {w = 4, d = 4, homes = 8, shelter = 12, jobs = 0, noise = 0.0, cost = 45},
	rockhall = {w = 8, d = 5, homes = 30, shelter = 60, jobs = 0, noise = 0.0, cost = 190},
	dewsnare = {w = 2, d = 2, homes = 0, shelter = 0, jobs = 1, noise = 0.6, cost = 30, water = 16.0},
	stillhouse = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 4, noise = 2.0, cost = 90, saves = 45},
	deepcistern = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 0, noise = 0.0, cost = 60, store = 300.0},
	crafthall = {w = 6, d = 5, homes = 0, shelter = 0, jobs = 10, noise = 7.0, cost = 110, makes = 45.0},
	shadenet = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 0, noise = 0.0, cost = 25, calm = 7}}
## The name of a piece at the start of a line.
static func called(p: String) -> String: var t: String = CALLED[p]; return t[0].to_upper() + t.substr(1)
const CALLED := {hearth = "hearth", veil = "veil tent", burrow = "burrow", rockhall = "rock hall", dewsnare = "dew snare", stillhouse = "still house", deepcistern = "deep cistern", crafthall = "craft hall", shadenet = "shade net"}
## How a hiding place grows. Read in the same way as Stages.LIST.
const STEPS := [
	{name = "Hiding place", people = 0, piece = "", land = 560.0, opens = ["hearth", "veil", "burrow", "dewsnare", "deepcistern", "crafthall", "shadenet"], news = []},
	{name = "Refuge", people = 50, piece = "crafthall", land = 560.0, opens = ["stillhouse"], news = ["Still houses: water used twice", "Word spreads: people come faster"]},
	{name = "Stronghold", people = 120, piece = "stillhouse", land = 560.0, opens = ["rockhall"], news = ["Rock halls, cut deep into the cliffs", "Room and shelter for many"]},
	{name = "Hidden city", people = 280, piece = "rockhall", land = 560.0, opens = [], news = ["The deep desert knows your name"]}]
const PARTY := 24                # people who set out
const PRICE := {money = 12000, water = 200} # and what they take from the city
const LOADED := 320.0            # the supplies that buys
const APART := 9                 # cells a piece may stand from the next one
const FIRST := DAY * 4           # the first storm comes this long after the hearth is lit
const TORN := 0.012              # chance a pulse that the storm takes a tent without a shade net
const BARE := 0.55               # share of the people without shelter that a day of storm takes
const STAY := 6                  # so many never leave, whatever is missing: a refuge can always be saved
const EATS := 0.12               # supplies one person uses a day
const HUM := 0.02                # noise a day from one person
const DULL := 0.5                # noise left under a shade net
const BEARS := 11.0              # noise the sand here bears for ever
const PACE := 3.4                # metres a step for a worm
const LOSES := 130               # quiet steps until it loses the trail
const MAW := 30.0                # metres round the strike where nothing is left
const RING := 380                # steps a worm that can't get in circles the rock, while everyone lies still

var open_sand := PackedByteArray() # 1 where a worm can come
var back := PackedInt32Array()     # the way it comes: the cell before this one on its way in from the desert, -1 for none
var cliff := PackedByteArray()     # 1 on steep rock
var hushed := false              # everyone lies still
var stir := 0.0                  # how awake the sand is, 0 to 1
var loud := 0.0                  # noise a day, as things are now
var shelter := 0                 # people the refuge can shelter
var quiet := 0                   # steps of silence while a worm is on its way
var path := PackedVector2Array() # the rest of its way
var target := 0                  # the piece it goes for, 0 when it can reach none
var circling := 0                # steps it has yet to circle the rock
var taken := 0                   # people the last storm took
var cry: Array[Dictionary] = []  # {level, text}: what the player should hear wherever they are

func bare() -> Sim: var s := Refuge.new(PackedFloat32Array(), 0, 0.0); s.open_sand = open_sand; s.back = back; s.cliff = cliff; return s
func steps() -> Array: return STEPS
func pieces() -> Dictionary: return PIECES
func opened(tool: String) -> bool: return tool == "clear" or range(stage + 1).any(func(i): return tool in STEPS[i].opens)
func _init(heights: PackedFloat32Array, hn: int, hsize: float) -> void:
	super(heights, hn, hsize); sands.wake = 1.0; dry_at = 1 << 40; storm_at = 1 << 40; money = LOADED; water = PRICE.water
	if hn: _survey(heights, hn, hsize)
## Where the worm can go: everywhere with room for it that joins the desert outside. Rock stops it, and so does a gap that is too narrow.
func _survey(heights: PackedFloat32Array, hn: int, hsize: float) -> void:
	for a in [open_sand, cliff]: a.resize(N * N)
	back.resize(N * N); back.fill(-2); var gap := PackedInt32Array(); gap.resize(N * N); gap.fill(9999); var go := PackedInt32Array()
	for j in N:
		for i in N:
			var lo := 1e9; var hi := -1e9
			for q in 4: var x := (i + (q & 1)) * CELL - HALF; var z := (j + (q >> 1)) * CELL - HALF; var h := heights[clampi(int((z / hsize + 0.5) * hn), 0, hn - 1) * hn + clampi(int((x / hsize + 0.5) * hn), 0, hn - 1)]; lo = minf(lo, h); hi = maxf(hi, h)
			if hi - lo > 4.2: cliff[j * N + i] = 1
	for j in range(1, N - 1): # one lone steep cell is a dune's edge, not rock
		for i in range(1, N - 1):
			var k := j * N + i; if not cliff[k]: continue
			var n := 0; for s in [1, -1, N, -N, N + 1, N - 1, -N + 1, -N - 1]: n += cliff[k + s]
			if n >= 3: gap[k] = 0; go.append(k)
	var at := 0
	while at < go.size(): # how far every cell is from rock
		var k := go[at]; at += 1; var d := gap[k] + 1; if d > 40: continue
		var i := k % N; for s in [1 if i < N - 1 else 0, -1 if i > 0 else 0, N, -N]: var m: int = k + s; if m >= 0 and m < N * N and gap[m] > d: gap[m] = d; go.append(m)
	const ROOM := 11 # cells it needs on both sides
	go = PackedInt32Array(); at = 0
	for i in N: for k in [i, (N - 1) * N + i, i * N, i * N + N - 1]: if gap[k] > ROOM and back[k] == -2: back[k] = -1; go.append(k)
	while at < go.size():
		var k := go[at]; at += 1; var i := k % N
		for s in [1 if i < N - 1 else 0, -1 if i > 0 else 0, N, -N]: var m: int = k + s; if s and m >= 0 and m < N * N and back[m] == -2 and gap[m] > ROOM: back[m] = k; go.append(m)
	var far := PackedInt32Array(); far.resize(N * N); far.fill(9999); for k in go: far[k] = 0; open_sand[k] = 1 # and it reaches a little further than its middle can go
	at = 0
	while at < go.size():
		var k := go[at]; at += 1; var d := far[k] + 1; if d > ROOM - 1: continue
		var i := k % N; for s in [1 if i < N - 1 else 0, -1 if i > 0 else 0, N, -N]: var m: int = k + s; if s and m >= 0 and m < N * N and far[m] > d and gap[m] > 0: far[m] = d; back[m] = k if back[m] == -2 else back[m]; open_sand[m] = 1; go.append(m)
	for k in N * N: if not open_sand[k]: back[k] = -1

# ---- commands ----
func _order(c: Dictionary) -> int:
	match c.get("do", ""):
		"place": return _place(c)
		"clear": return _clear(c)
		"hush": hushed = bool(c.on); map_changed = true; _count_noise(); return 1
		"speed": speed = clampi(int(c.to), 0, SPEEDS.size() - 1); return 1
	return 0
func lit() -> bool: return not houses.is_empty()
func has(piece: String) -> bool: return built_any(piece)
func built_any(piece: String) -> bool: return houses.values().any(func(h): return h.piece == piece)
## Where a piece would stand with its middle at this cell, and why it can't ("" if it can).
func plot(piece: String, at: Vector2i) -> Dictionary:
	var p: Dictionary = PIECES[piece]; var q := _facing(at); if piece == "rockhall": q = _wall(at, p)
	var r := _area(at, p, maxi(q, 0)); var out := {area = r, q = maxi(q, 0), why = "", open = 0.0, sand = false, calm = 1.0, fits = false}
	if r.position.x < 4 or r.position.y < 4 or r.end.x > N - 4 or r.end.y > N - 4: out.why = "slope"; return out
	var lo := 1e9; var hi := -1e9; var rough := 0; var deep := [r.end.y - 3, r.end.x - 3, r.position.y + 3, r.position.x + 3][out.q] as int # a rock hall runs into the cliff behind its first three rows
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var k := j * N + i; if open_sand[k]: out.sand = true
			if built[k]: out.why = "taken"
			if piece == "rockhall" and (j < deep if out.q == 0 else i < deep if out.q == 1 else j >= deep if out.q == 2 else i >= deep): continue
			lo = minf(lo, high[k]); hi = maxf(hi, high[k]); if not ok[k]: rough += 1
	if rough > (0 if piece != "rockhall" else p.w * 3 / 2) and out.why == "": out.why = "slope"
	if hi - lo > (2.6 if piece != "rockhall" else 5.0) and out.why == "": out.why = "slope"
	if q < 0 and out.why == "" or piece == "rockhall" and q < 0: out.why = "cliff"
	out.fits = out.why == ""
	if not opened(piece): out.why = "stage"
	elif piece == "hearth" and lit(): out.why = "one"
	elif piece != "hearth" and not lit(): out.why = "hearth"
	elif not inside_all(r): out.why = "land"
	elif out.why == "" and piece != "hearth" and _nearest(r) > APART: out.why = "far"
	elif out.why == "" and money < p.cost: out.why = "money"
	out.open = wet(at.x, at.y); out.calm = _calm(r); return out
## Cliffs a rock hall could go into, found a few at a time so that no frame waits for it. Asked while a hearth or a rock hall is in hand.
var cliffs: Array[Vector2i] = []; var looked := 0
func seek_cliffs() -> void:
	const SIDE := 57; const FROM := 112; const STEP := 4
	for n in 30:
		if looked >= SIDE * SIDE: return
		var at := Vector2i(FROM + looked % SIDE * STEP, FROM + looked / SIDE * STEP); looked += 1
		if plot("rockhall", at).fits and not cliffs.any(func(c): return maxi(absi(c.x - at.x), absi(c.y - at.y)) < 11): cliffs.append(at)
func _area(at: Vector2i, p: Dictionary, q: int) -> Rect2i: var w: int = p.w if q % 2 == 0 else p.d; var d: int = p.d if q % 2 == 0 else p.w; return Rect2i(at.x - w / 2, at.y - d / 2, w, d)
## Doors look at the hearth.
func _facing(at: Vector2i) -> int:
	for h in houses.values():
		if h.piece == "hearth": var d := Vector2(h.x + h.w * 0.5 - at.x, h.z + h.d * 0.5 - at.y); return (1 if d.x > 0 else 3) if absf(d.x) > absf(d.y) else (0 if d.y > 0 else 2)
	return 0
## The side a rock hall's front looks to: away from the cliff its back goes into, -1 without one.
func _wall(at: Vector2i, p: Dictionary) -> int:
	var best := -1; var most := 0.55
	for q in 4:
		var r := _area(at, p, q); var n := 0; var all := 0
		for t in p.w:
			for s in 2: # the two rows behind its back
				var c: Vector2i = [Vector2i(r.position.x + t, r.position.y - 1 + s), Vector2i(r.position.x - 1 + s, r.position.y + t), Vector2i(r.position.x + t, r.end.y - s), Vector2i(r.end.x - s, r.position.y + t)][q]
				var f: Vector2i = c + [Vector2i(0, p.d), Vector2i(p.d, 0), Vector2i(0, -p.d), Vector2i(-p.d, 0)][q]; if not Rect2i(0, 0, N, N).has_point(c) or not Rect2i(0, 0, N, N).has_point(f): continue
				all += 1; n += 1 if high[c.y * N + c.x] - high[f.y * N + f.x] > 7.0 else 0
		if all and float(n) / all > most: most = float(n) / all; best = q
	return best
func _nearest(r: Rect2i) -> int:
	var best := 999
	for h in houses.values(): best = mini(best, maxi(maxi(h.x - r.end.x, r.position.x - h.x - h.w), maxi(h.z - r.end.y, r.position.y - h.z - h.d)))
	return best
## How much of its noise gets out: half under a shade net.
func _calm(r: Rect2i, me := 0) -> float:
	for h in houses.values(): if h.piece == "shadenet" and h.id != me and maxi(maxi(h.x - r.end.x, r.position.x - h.x - h.w), maxi(h.z - r.end.y, r.position.y - h.z - h.d)) <= PIECES.shadenet.calm: return DULL
	return 1.0
func _place(c: Dictionary) -> int:
	if not PIECES.has(c.get("piece", "")): return 0
	var f := plot(c.piece, c.at); if f.why != "": return 0
	money -= PIECES[c.piece].cost; _stand(c.piece, f.area, f.q, c.get("who", 0))
	if c.piece == "hearth": _settle_in(c.at, c.get("who", 0))
	_count_noise(); map_changed = true; return f.area.get_area()
func _stand(piece: String, r: Rect2i, q: int, who: int) -> int:
	var p: Dictionary = PIECES[piece]; var id := next_id; next_id += 1; var h := {id = id, piece = piece, x = r.position.x, z = r.position.y, w = r.size.x, d = r.size.y, q = q, kind = WATER if p.has("store") or p.has("water") or p.has("saves") else CAMP, stage = 0, homes = p.homes, jobs = p.jobs, people = 0, who = who, born = tick, look = chance.randf(), on = true, open = wet(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)}
	houses[id] = h; _count(h, 1); added.append(id); for j in range(r.position.y, r.end.y): for i in range(r.position.x, r.end.x): built[j * N + i] = id
	return id
## The hearth is lit: the party puts up the tents it carried, and the desert's clock starts.
func _settle_in(at: Vector2i, who: int) -> void:
	storm_at = tick + FIRST; storm_long = DAY * 3 / 5; var left_ := 4
	for ring in range(6, 13):
		for t in 16:
			if left_ == 0: break
			var a := t * TAU / 16.0 + 0.4; var c := at + Vector2i(roundi(cos(a) * ring), roundi(sin(a) * ring)); var purse := money; money = 1e6; var f := plot("veil", c); money = purse
			if f.why == "" and _nearest(f.area) >= 1: houses[_stand("veil", f.area, f.q, who)].people = 0; left_ -= 1
	people = 0; _move(PARTY); coming = 0.0
func _clear(c: Dictionary) -> int: # half of what it cost comes back
	var r: Rect2i = (c.area as Rect2i).intersection(Rect2i(0, 0, N, N)); var n := 0
	for j in range(r.position.y, r.end.y): for i in range(r.position.x, r.end.x): var b := built[j * N + i]; if b and houses[b].piece != "hearth": money += PIECES[houses[b].piece].cost * 0.5; _drop(b); n += 1
	if n: map_changed = true; _count_noise()
	return n
## A piece goes; its people look for room elsewhere, and whoever finds none sleeps by the hearth until there is.
func _drop(id: int) -> void: var n: int = houses[id].people; _remove(id); coming += n
func _count(h: Dictionary, by: int) -> void:
	var p: Dictionary = PIECES[h.piece]; homes += h.homes * by; jobs += h.jobs * by; people += h.people * by; shelter += p.shelter * by; works[h.kind] += h.jobs * by
	for l in ([lived] if h.homes else []) + ([wells] if h.kind == WATER else []) + ([civics] if h.kind != WATER else []):
		if by > 0: l.append(h.id)
		else: l.erase(h.id)
	holds = 0.0; for q in houses.values(): holds += PIECES[q.piece].get("store", 0.0)
	holds = maxf(holds, PRICE.water)
func _roads_changed() -> void: map_changed = true; _count_noise()
func _list() -> void: wanted.clear()

## The plan shows in red where the worm can come, and while a dew snare is held, how much dew falls where: it doesn't matter what stands around.
func painted() -> PackedByteArray:
	var out := PackedByteArray(); out.resize(N * N); for k in N * N: out[k] = INDUSTRY if open_sand[k] else 0
	return out
func water_job(_piece: String) -> Dictionary: return {plain = true, damp = damp}
## Whether people are out and about.
func outside() -> bool: return not (hushed or circling > 0 or storm() or sands.worm.get("state", "") in ["hunt", "strike"] and target > 0)

# ---- the days ----
## Noise a day, as things are now, and which piece makes most of it among those the worm can reach.
func _count_noise() -> void:
	loud = 0.0; if hushed or not lit() or circling: return
	for h in houses.values(): loud += _heard(h)
	loud += people * HUM
func _heard(h: Dictionary) -> float: var n: float = PIECES[h.piece].noise; return n * staff * _calm(Rect2i(h.x, h.z, h.w, h.d)) if n else 0.0
func bears() -> float: return BEARS * gift.get("quiet", 1.0)
func exposed() -> int: return maxi(people - shelter, 0)
func _pulse() -> void:
	if not lit(): return
	var part := float(PULSE) / DAY; var still := hushed or circling > 0
	if tick >= storm_at + storm_long: _storm_over()
	var hands := people * 6 / 10; staff = 0.0 if still or storm() else clampf(float(hands) / maxf(jobs, 1.0), 0.0, 1.0); idle = maxi(hands - jobs, 0); var caught := 0.0; var saved := 0.0; var craft := 0.0
	for h in houses.values():
		var p: Dictionary = PIECES[h.piece]
		if p.has("water"): caught += p.water * h.open * clampf(float(hands) / maxf(jobs, 1.0), 0.0, 1.0)
		if p.has("saves"): saved += p.saves
		if p.has("makes"): craft += p.makes
	usual = caught * gift.air; made = 0.0 if hushed else usual * (0.4 if storm() else 1.0); used = maxf(people - minf(saved, people) * 0.5 * (0.0 if hushed else 1.0), 0.0); steady = craft * staff * gift.work - people * EATS
	money = maxf(money + steady * part, 0.0); water = minf(water + (made - used) * part, holds); short = 0.0
	if water <= 0.0: water = 0.0; short = clampf(1.0 - made / maxf(used, 1.0), 0.0, 1.0)
	thirsty = thirsty + PULSE if short > 0.02 else maxi(thirsty - PULSE * 3, 0)
	if storm(): _storm_bites(part)
	# word of a safe place spreads: people come while there are homes, water and shelter for them
	var spare := usual + saved * 0.0 - used; var welcome := short <= 0.02 and not still and not storm() and spare > 0.5 and exposed() <= people / 4
	if welcome and homes > people: coming = minf(coming + minf(3.0 + stage * 2.0 + people * 0.10, spare * 2.0) * part, homes - people)
	if thirsty > DAY / 4: going += people * short * 0.8 * part
	elif money <= 0.0 and steady < 0.0: going += people * 0.10 * part
	else: going = 0.0
	_move(int(coming)); coming -= int(coming); _move(-mini(int(going), maxi(people - STAY, 0))); going -= int(going); _count_noise(); _rise()
	stir = clampf(stir + ((loud - bears()) / bears() * 0.55 if loud > bears() else -0.45) * part, 0.0, 1.0) if sands.worm.is_empty() else stir; sands.noise = stir
	if stir >= 1.0 and sands.worm.is_empty() and tick >= sands.rest: _wakes()
	past.append(people); if past.size() > DAY / PULSE: past.pop_front()
func _rise() -> void:
	if stage >= STEPS.size() - 1 or people < STEPS[stage + 1].people or not built_any(STEPS[stage + 1].piece): return
	stage += 1; map_changed = true
	if speed > 1: speed = 1
func _storm_bites(part: float) -> void:
	if people and exposed(): var n := exposed() * BARE * part; taken += _lose(n)
	for id in lived.duplicate():
		if houses[id].piece == "veil" and _calm(Rect2i(houses[id].x, houses[id].z, houses[id].w, houses[id].d)) == 1.0 and chance.randf() < TORN: _drop(id); map_changed = true
var owed := 0.0 # part of a person
func _lose(n: float) -> int:
	owed += n; var k := int(owed); owed -= k; var was := people; if k: lose(k)
	return was - people
func _storm_over() -> void:
	if taken: _say(1, "The storm is over. It took %d %s who had no shelter." % [taken, "person" if taken == 1 else "people"])
	taken = 0; storm_at = tick + chance.randi_range(4, 7) * DAY; storm_long = chance.randi_range(DAY * 3 / 5, DAY * 11 / 10); map_changed = true
func _say(level: int, text: String) -> void: cry.append({level = level, text = text})

# ---- the worm ----
func _wakes() -> void:
	var best := 0.05; target = 0; quiet = 0; var last := -1
	for h in houses.values():
		var n := _heard(h); if n <= best: continue
		var k := _reached(h); if k >= 0: best = n; target = h.id; last = k
	if target == 0: # nothing in reach: it comes as near as it can
		var hearth := middle(houses.values().filter(func(h): return h.piece == "hearth")[0]); var near_ := 1e12
		for k in range(0, N * N, 7): if open_sand[k] and back[k] >= 0: var d := _at(k).distance_squared_to(hearth); if d < near_: near_ = d; last = k
	if last < 0: stir = 0.4; return
	var way_ := PackedVector2Array(); var k := last; while k >= 0: way_.append(_at(k)); k = back[k]
	var out := way_[-1]; var off := (Vector2(signf(out.x), 0) if absf(out.x) > absf(out.y) else Vector2(0, signf(out.y))) * 700.0; way_.append(out + off); way_.reverse(); path = PackedVector2Array([way_[0]])
	for i in range(1, way_.size()): if way_[i].distance_to(path[-1]) > 34.0 or i == way_.size() - 1: path.append(way_[i])
	for turn in 3: for i in range(1, path.size() - 1): path[i] = (path[i - 1] + path[i] * 2.0 + path[i + 1]) / 4.0
	var a := path[0]; path.remove_at(0); sands.worm = {x = a.x, z = a.y, dir = (path[0] - a).angle(), speed = PACE, top = PACE, state = "hunt", t = 0, kind = "noise", rig = 0, tx = way_[-1].x, tz = way_[-1].y, shy = 0.0, seen = true, deep = 0.5}
	_say(2, "A worm is coming to your refuge. Hush it, or it takes your %s." % CALLED[houses[target].piece] if target else "A worm is coming to your refuge. The rock will keep it out."); if speed > 1: speed = 1
static func _at(k: int) -> Vector2: return Vector2((k % N + 0.5) * CELL - HALF, (k / N + 0.5) * CELL - HALF)
func _reached(h: Dictionary) -> int: # the cell of open sand under a piece, or -1
	for j in range(h.z, h.z + h.d): for i in range(h.x, h.x + h.w): if open_sand[j * N + i] and back[j * N + i] >= 0: return j * N + i
	return -1
## Seconds until it is here, at normal speed.
func worm_due() -> float:
	var w := sands.worm; if w.get("state", "") != "hunt": return 0.0
	var at := Vector2(w.x, w.z); var far := 0.0; for p in path: far += at.distance_to(p); at = p
	return far / PACE / RATE
func _worm_step() -> void:
	var w := sands.worm; if w.is_empty(): return
	w.t += 1; var at := Vector2(w.x, w.z)
	if w.state == "strike":
		if w.t == Sands.BITE: _bite(at)
		if w.t >= Sands.STRIKE: _gone(4)
		return
	if w.state == "leave" and w.t > 200: _gone(2); return
	if w.state == "hunt":
		quiet = quiet + 1 if hushed else maxi(quiet - 2, 0)
		if target and quiet >= LOSES: w.state = "leave"; w.t = 0; _say(0, "Your people lay still, and the worm has lost them. You can get back to work."); path = PackedVector2Array(); return
		if path.is_empty() or at.distance_to(path[-1]) < 16.0:
			if target and houses.has(target): w.state = "strike"; w.t = 0; var m := middle(houses[target]); w.x = m.x; w.z = m.y; path = PackedVector2Array(); return
			if circling == 0: circling = RING; w.state = "leave"; w.t = 0; path = PackedVector2Array(); _count_noise(); return
	var want: float = w.dir
	if path.size(): want = (path[0] - at).angle(); if at.distance_to(path[0]) < 18.0 and path.size() > 1: path.remove_at(0)
	w.dir = rotate_toward(w.dir, want, 0.09); w.speed = PACE; w.x += cos(w.dir) * PACE; w.z += sin(w.dir) * PACE
func _bite(at: Vector2) -> void:
	var n := 0; var what := []; var was := people
	for h in houses.values():
		if h.piece == "hearth" or middle(h).distance_to(at) > MAW + h.w: continue
		n += 1; if not CALLED[h.piece] in what: what.append(CALLED[h.piece])
		var gone: int = h.people * 6 / 10; h.people -= gone; people -= gone; _drop(h.id)
	map_changed = true; _count_noise(); _say(2, "The worm took %s%s." % ["a " + what[0] if n == 1 else "%d of your buildings" % n, " and %d people" % (was - people) if was > people else ""] if n else "The worm broke through the sand and found nothing.")
func _gone(days: int) -> void: sands.worm = {}; stir = 0.0; target = 0; quiet = 0; sands.rest = tick + DAY * days; sands.noise = 0.0; _count_noise()
var were_out := true
func step() -> void:
	tick += 1; if tick % PULSE == 0: _pulse()
	if outside() != were_out: were_out = not were_out; map_changed = true
	_worm_step(); if circling: circling -= 1; if circling == 0: _say(0, "The worm has gone. Your people are back at work."); _count_noise()

# ---- words ----
func wind_left() -> int: return storm_at + storm_long - tick
func news() -> Array:
	var out := []; if not lit(): return [[1, "hearth", "Your people have arrived. Choose where to light the hearth: everything else will stand round it.", {tool = "hearth"}]]
	var w := sands.worm; var days := water / (used - made) if used - made > 0.5 else 99.0
	if w.get("state", "") == "hunt" and target: out.append([2, "worm", "A worm is coming for your %s, in about %d seconds. %s" % [CALLED[houses[target].piece] if houses.has(target) else "refuge", ceili(worm_due()), "Lie still. It is losing the trail." if hushed else "Hush the refuge and it may lose the trail."], {x = w.x, z = w.z, hush = not hushed}])
	elif w.get("state", "") == "hunt": out.append([1, "worm", "A worm is coming, but it can't reach anything that makes noise.", {x = w.x, z = w.z}])
	elif w.get("state", "") == "strike": out.append([2, "strike", "The worm is here.", {x = w.x, z = w.z}])
	if circling: out.append([1, "ring", "The worm circles the rock. Nobody dares to work until it has gone, in %s." % spell(circling)])
	if short > 0.02: out.append([2, "thirst", "The water has run out and people are leaving. Set up dew snares." if thirsty > DAY / 4 else "The water has run out. Set up dew snares."])
	elif days < 3.0: out.append([2 if days < 1.5 else 1, "dry", "Water for only %s more. Dew snares catch it from the night air." % ("a few hours" if days < 0.5 else "a day" if days < 1.3 else "two days"), {tool = "dewsnare"}])
	if storm(): out.append([2 if exposed() else 1, "storm", "The storm is over the refuge, for %s more. %s" % [spell(wind_left()), "%d people have no shelter." % exposed() if exposed() else "Everyone is under cover."]])
	elif storm_at - tick < DAY * 2: out.append([2 if exposed() and storm_at - tick < DAY else 1, "front", "A great storm comes in %s. %s" % [spell(storm_at - tick), "%d people have nowhere to shelter. Dig burrows." % exposed() if exposed() else "There is shelter for everyone."]] + ([{tool = "burrow"}] if exposed() else []))
	if hushed and w.is_empty(): out.append([1, "hush", "Everyone lies still. No water is caught and nothing is made.", {hush = false}])
	elif stir > 0.55 and w.is_empty(): out.append([1, "tremor", "The sand is stirring. The refuge is too loud: put up shade nets, or hush it for a while.", {tool = "shadenet"}])
	if not hushed and jobs > people * 6 / 10 + 2: out.append([1, "hands", "There aren't enough people for all the work, so everything runs slower."])
	if money < 40.0 and not built_any("crafthall"): out.append([1, "craft", "Supplies are nearly gone. A craft hall makes more.", {tool = "crafthall"}])
	elif money <= 0.0 and steady < 0.0: out.append([1, "bare", "There are no supplies left, and people are leaving. A craft hall makes more.", {tool = "crafthall"}])
	if usual - used <= 0.5 and short <= 0.02 and days >= 3.0: out.append([0, "spare", "No water to spare, so nobody new comes. Set up another dew snare.", {tool = "dewsnare"}])
	elif homes - people < 1 and short <= 0.02: out.append([0, "homes", "People hear of this place and want to come. Dig burrows, or put up tents.", {tool = "burrow"}])
	out.sort_custom(func(a, b): return a[0] > b[0]); return out

# ---- saving ----
func start_camp() -> void: money = LOADED; water = PRICE.water; people = PARTY; map_changed = true
func save() -> Dictionary:
	var d := super(); d.refuge = {hushed = hushed, stir = stir, quiet = quiet, path = path, target = target, circling = circling, taken = taken, owed = owed, worm = sands.worm.duplicate(), rest = sands.rest}; return d
func restore(s: Dictionary) -> bool:
	people = 0; shelter = 0; if not s.has("refuge") or not super(s): return false
	var r: Dictionary = s.refuge; hushed = r.hushed; stir = r.stir; quiet = r.quiet; path = r.path.duplicate(); target = r.target; circling = r.circling; taken = r.taken; owed = r.owed; sands.worm = r.worm.duplicate(); sands.rest = r.rest; sands.wake = 1.0; sands.noise = stir
	if not lit(): people = PARTY
	water = s.water; _count_noise(); return true
