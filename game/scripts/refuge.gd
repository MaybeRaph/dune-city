class_name Refuge extends Sim
## A refuge in the deep desert: a few people hidden among dark rock. The same clock, commands and saving as a city (Sim), but its own rules: no roads and no
## districts, every piece is put down by hand near the others. What it lives on is supplies (kept in `money`), water, shelter from the storms, and quiet.
## Noise builds up in the sand (`stir`) until a worm comes for the loudest thing it can reach. Rock keeps it out, so where you build matters (`open_sand`).
## cells wide and deep, homes, people it shelters in a storm, workers, noise a day at full work, price in supplies. water: caught a day. store: water it holds.
## saves: people whose water it halves. makes: supplies a day. calm: how far it hides others, in cells. room: supplies it keeps. jars: spice it keeps. weaves: dew suits a day.
const PIECES := {
	hearth = {w = 7, d = 7, homes = 0, shelter = 30, jobs = 0, noise = 0.0, cost = 0, store = 240.0, room = 400.0, jars = 40.0},
	veil = {w = 3, d = 3, homes = 6, shelter = 0, jobs = 0, noise = 0.0, cost = 15},
	burrow = {w = 4, d = 4, homes = 8, shelter = 12, jobs = 0, noise = 0.0, cost = 45},
	rockhall = {w = 8, d = 5, homes = 30, shelter = 60, jobs = 0, noise = 0.0, cost = 190},
	dewsnare = {w = 2, d = 2, homes = 0, shelter = 0, jobs = 1, noise = 0.6, cost = 30, water = 16.0},
	stillhouse = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 4, noise = 2.0, cost = 90, saves = 45},
	deepcistern = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 0, noise = 0.0, cost = 60, store = 300.0},
	crafthall = {w = 6, d = 5, homes = 0, shelter = 0, jobs = 10, noise = 7.0, cost = 110, makes = 45.0},
	shadenet = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 0, noise = 0.0, cost = 25, calm = 7},
	cellar = {w = 5, d = 4, homes = 0, shelter = 0, jobs = 0, noise = 0.0, cost = 70, room = 400.0, jars = 150.0},
	weavehall = {w = 5, d = 4, homes = 0, shelter = 0, jobs = 8, noise = 1.5, cost = 130, weaves = 3.0},
	tenthall = {w = 4, d = 4, homes = 0, shelter = 0, jobs = 6, noise = 1.0, cost = 160}}
## The name of a piece at the start of a line.
static func called(p: String) -> String: var t: String = CALLED[p]; return t[0].to_upper() + t.substr(1)
const CALLED := {hearth = "hearth", veil = "veil tent", burrow = "burrow", rockhall = "rock hall", dewsnare = "dew snare", stillhouse = "still house", deepcistern = "deep cistern", crafthall = "craft hall", shadenet = "shade net", cellar = "cellar", weavehall = "weaving hall", tenthall = "tent hall"}
## How a hiding place grows. Read in the same way as Stages.LIST.
const STEPS := [
	{name = "Hiding place", people = 0, piece = "", land = 560.0, opens = ["hearth", "veil", "burrow", "dewsnare", "deepcistern", "crafthall", "shadenet"], news = []},
	{name = "Refuge", people = 50, piece = "crafthall", land = 560.0, opens = ["stillhouse", "cellar", "convoy"], news = ["Still houses: water used twice", "Cellars, and a second party in the sand", "Convoys to your city, on foot"]},
	{name = "Stronghold", people = 120, piece = "stillhouse", land = 560.0, opens = ["rockhall"], news = ["Rock halls, cut deep into the cliffs", "A third party. They come home by themselves", "A second convoy, and convoys that go again and again"]},
	{name = "Hidden city", people = 280, piece = "rockhall", land = 560.0, opens = [], news = ["The deep desert knows your name", "A fourth party and a third convoy", "Convoys dig in for storms by themselves"]}]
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
const DULL := 0.2                # noise left under a shade net
const WALLED := 0.3              # and noise that gets out where rock keeps the worm away
const LYING := 0.6               # water people need who lie still
const SETTLES := 0.5             # dew the snares catch by themselves meanwhile, with nobody to empty them
const BEARS := 11.0              # noise the sand here bears for ever
const PACE := 3.4                # metres a step for a worm
const LOSES := 130               # quiet steps until it loses the trail
const MAW := 30.0                # metres round the strike where nothing is left
const RING := 380                # steps a worm that can't get in circles the rock, while everyone lies still
# Gathering: things turn up in the land round the refuge, and the player sends people out on foot for them.
## amount: how much lies there, least and most. each: what one person carries. fast: what one person gathers a day. noise: a day, for a party at work on open sand.
const FINDS := {
	spice = {called = "spice in the sand", amount = [45, 110], each = 6.0, fast = 10.0, noise = 4.0},
	wreck = {called = "a wreck", amount = [90, 220], each = 15.0, fast = 25.0, noise = 5.0},
	hollow = {called = "a dew hollow", amount = [90, 200], each = 15.0, fast = 25.0, noise = 0.6},
	teeth = {called = "old teeth of a worm", amount = [2, 4], each = 1.0, fast = 0.8, noise = 3.0},
	lost = {called = "someone lost in the sand", amount = [1, 1], each = 1.0, fast = 2.0, noise = 1.0}}
const WHAT := {spice = "spice", wreck = "supplies", hollow = "water", teeth = "teeth", lost = "to bring home"} # what each of them is counted in
const CREW := 6                  # people in a party
const NEAR_BY := 170.0           # finds lie between so many metres from the hearth
const FAR_OFF := 480.0           # and so many
const LONGEST := 640.0           # on foot, round the rock, it is never further than this
const WALK := 0.45               # metres a step
const SOFTLY := 0.5              # how much slower people are who step softly
const LIGHTLY := 0.85            # and once the desert people have taught them (Folk)
const LADEN := 0.3               # and those who carry all they can
const FLEE := 1.6                # how much faster they run home with a worm behind them
const TREAD := 2.0               # noise a day of a party walking over open sand
const STIRS := 0.25              # how much of a day's noise out there wakes the sand
const SWEPT := 1.6               # share of a party that a day of storm takes in the open
const SHARED := 0.05             # spice one person gets a day when it is shared out
const ZEST := 1.25               # and how much more they then get done
const GATE := 300.0              # metres from the hearth where a convoy leaves this land, or comes into it
# What the desert people teach (Folk): suits that keep a body's water, and riding the worm.
const FEEDS := 4.0               # supplies one dew suit takes, and one spice
const SPARES := 25.0             # supplies the looms never touch
const MOTHS := 0.015             # share of the suits people wear that wears out each day
const PILE := 100                # suits a weaving hall makes beyond one for everybody
const BURIED := 0.03             # share of what a storm takes in the open that it still takes from people in sand tents
const DIGS := 40                 # steps before the storm when they start to dig themselves in
const WRAPPED := 0.5             # how much less a storm takes of people in suits
const SHED := 0.6                # chance that a worm leaves teeth where it struck
const MOUNT := 70                # steps riders need to get up on a worm
const SLIP := 0.08               # chance that somebody falls doing it
const LISTENS := 150.0           # metres from the hearth, at least, where a worm is called
const SN := N / 4                # squares of 16 m, on which the ways through the land are found
enum {OUT, AT_IT, BACK, CALL, ALOFT} # CALL: riders wait beside their thumper. ALOFT: on the back of a worm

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
var finds: Array[Dictionary] = []   # {id, kind, x, z, left, full, born, ends}: what lies out there. The spice in store is `stock`, as in a city
var parties: Array[Dictionary] = [] # {id, who, n, find, kind, load, x, z, dir, path, state, soft}: people out on foot. They keep their beds, so they count in `people`
var abroad: Array[Dictionary] = []  # {id, n, spice, thumpers, way, want, wise, seed}: convoys beyond this land (Convoy). Their people keep their beds too
var standing := {}               # the convoy that sets out again by itself, as it was ordered, empty for none
var find_at := 0                 # when the next thing turns up
var sharing := false             # spice goes into the food
var prey := 0                    # the party the worm goes for, 0 when it wants a piece or nothing
var room := 0.0                  # supplies there is room for
var jars := 0.0                  # and spice
# The desert people (Folk), and what comes from them.
var bond := 0.0                  # what they think of this refuge, -30 to 100
var taught := 0                  # the most they ever did: what they showed is never forgotten
var hold := {}                   # {x, z, area, q}: the door to where they live. Empty until it has been worked out
var maybe := {}; var sought := 0 # the best cliff for it so far, and how many have been looked at
var visit := {}                  # {id, kind, n, x, z, dir, path, home, state, due}: some of them, on their way here, waiting for an answer, or going
var visit_at := 0                # when the next ones set out
var last := ""                   # why the last ones came
var vow := {}                    # {until}: quiet the player has promised them
var gifts := 0.0                 # how much water they were brought lately
var woke := -99999               # when this refuge last woke a worm
var teeth := 0                   # worm teeth in store
var suits := 0.0                 # dew suits, worn or not
var hooks := 0                   # sets of hooks

func bare() -> Sim: var s := Refuge.new(PackedFloat32Array(), 0, 0.0); s.open_sand = open_sand; s.back = back; s.cliff = cliff; return s
func steps() -> Array: return STEPS
func pieces() -> Dictionary: return PIECES
func opened(tool: String) -> bool: return tool in ["clear", "gather"] or tool == "weavehall" and taught >= 1 or tool == "tenthall" and taught >= 2 or lit() and tool == "convoy" and not abroad.is_empty() or range(stage + 1).any(func(i): return tool in STEPS[i].opens)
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
		"gather": return _gather(c)
		"convoy": return _convoy(c)
		"arrive": return _arrive(c)
		"standing": standing = {}; return 1
		"reply": return Folk.reply(self, str(c.get("how", "")))
		"bring": return Folk.bring(self, c)
		"forge": return Folk.forge(self)
		"home": return _call_home(int(c.get("party", 0)))
		"soft":
			var p := party(int(c.get("party", 0))); if p.is_empty(): return 0
			p.soft = bool(c.on); return 1
		"share":
			if bool(c.on) and stock < 1.0: return 0
			sharing = bool(c.on); return 1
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
	if hold and hold.area.has_area() and hold.area.grow(2).intersects(r) and out.why == "": out.why = "theirs"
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
## How much of its noise a shade net lets out.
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
	people = 0; _move(PARTY); coming = 0.0; find_at = tick + DAY / 3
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
	holds = 0.0; room = 0.0; jars = 0.0; for q in houses.values(): var o: Dictionary = PIECES[q.piece]; holds += o.get("store", 0.0); room += o.get("room", 0.0); jars += o.get("jars", 0.0)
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

# ---- gathering ----
func away() -> int:
	var n := travelling(); for p in parties: n += p.n
	return n
func travelling() -> int:
	var n := 0; for a in abroad: n += a.n
	return n
func party(id: int) -> Dictionary:
	for p in parties: if p.id == id: return p
	return {}
func find(id: int) -> Dictionary:
	for f in finds: if f.id == id: return f
	return {}
func hearth() -> Dictionary:
	for h in houses.values(): if h.piece == "hearth": return h
	return {}
func cellar() -> float: return jars
func most_parties() -> int: return stage + 1
func bears_away(p: Dictionary) -> float: return Convoy.CARRY * p.n if p.kind in ["convoy", "gift"] else FINDS[p.kind].each * p.n # what a party can carry
## Why nobody can be sent there now, "" if they can.
func can_gather(id: int) -> String:
	if not lit(): return "Light the hearth first."
	if find(id).is_empty(): return "The sand has covered it."
	if parties.any(func(p): return p.find == id and p.state != BACK): return "A party is there already."
	if parties.filter(func(p): return p.kind != "convoy").size() >= most_parties(): return "All your parties are out. " + ("The next milestone allows another." if stage < STEPS.size() - 1 else "Wait until one is back.")
	if people - away() < CREW + STAY: return "It takes %d people, and too few would be left here." % CREW
	if storm(): return "Nobody can go out in this storm."
	if hushed: return "Everyone lies still."
	return ""
func _gather(c: Dictionary) -> int:
	var f := find(int(c.get("find", 0))); if f.is_empty() or can_gather(f.id) != "": return 0
	var way := trail(Vector2(f.x, f.z)); if way.is_empty(): return 0
	way.reverse(); way.append(Vector2(f.x, f.z)); var a := way[0]; way.remove_at(0); var id := next_id; next_id += 1
	parties.append({id = id, who = c.get("who", 0), n = CREW, find = f.id, kind = f.kind, load = 0.0, x = a.x, z = a.y, dir = (way[0] - a).angle(), path = way, state = OUT, soft = false, tent = tented()}); return id
## Whether whoever sets out now takes sand tents along.
func tented() -> bool: return built_any("tenthall")
## They lie under the sand in their tents, with a tube up to the air, until the storm is over: no steps, no work, and nothing for a worm to hear.
func under(p: Dictionary) -> bool: return p.get("tent", false) and p.state in [OUT, BACK, AT_IT] and tick >= storm_at - DIGS and tick < storm_at + storm_long and p.id != visit.get("id", 0)
func most_convoys() -> int: return stage
func convoys() -> int: return abroad.size() + parties.filter(func(p): return p.kind == "convoy" and p.state == OUT).size()
## Why no convoy of n people with this load can leave now, "" if it can. teeth_, cloth: worm teeth and dew suits for the city's buyers.
func can_convoy(n: int, spice := 0, thumpers := 0, teeth_ := 0, cloth := 0, way := Convoy.OPEN) -> String:
	if not lit(): return "Light the hearth first."
	if stage < 1: return "Convoys come with the next milestone."
	if convoys() >= most_convoys(): return "Your convoy is still on its way." if stage == 1 else "All your convoys are on their way."
	if people - away() < n + STAY: return "It takes %d people, and too few would be left here." % n
	if spice > stock: return "There is not that much spice in store."
	if teeth_ > teeth: return "You don't have that many worm teeth."
	if cloth > suits: return "You don't have that many dew suits."
	if spice + teeth_ + cloth > Convoy.hauls(n): return "They can't haul that much."
	if way == Convoy.RIDE and can_ride() != "": return can_ride()
	var drums := thumpers + (Convoy.CALLS if way == Convoy.RIDE else 0); if drums * Convoy.DRUM > money: return "%s %d supplies. You have %d." % ["Calling the worm takes" if way == Convoy.RIDE and thumpers == 0 else "A thumper takes" if drums == 1 else "The thumpers take", drums * Convoy.DRUM, int(money)]
	if storm(): return "Nobody can go out in this storm."
	if hushed: return "Everyone lies still."
	return ""
## Why nobody can ride the worm, "" if they can.
func can_ride() -> String:
	if taught < 3: return "Only friends of the desert people learn to ride the worm."
	if Folk.level(self) < 3: return "The desert people won't ride with you until you are friends again."
	if stage < 2: return "Riders come with the next milestone."
	if hooks < 1: return "Riders need a set of hooks. A craft hall makes one from %d worm teeth." % Folk.HOOKS if not (abroad + parties).any(func(a): return a.get("hooks", false)) else "Your hooks are out with another convoy."
	_ways(); return "No worm can come near enough to this place." if calling < 0 else ""
## {n, spice, teeth, cloth, thumpers, way, want: {supplies, water, people}, again}: people set out for the city, in dew suits as far as there are any.
func _convoy(c: Dictionary) -> int:
	if not c.get("want") is Dictionary: return 0
	var n := clampi(int(c.get("n", 0)), Convoy.LEAST, Convoy.MOST); var spice := clampi(int(c.get("spice", 0)), 0, Convoy.hauls(n)); var drums := clampi(int(c.get("thumpers", 0)), 0, Convoy.DRUMS); var bones := maxi(int(c.get("teeth", 0)), 0); var cloth := maxi(int(c.get("cloth", 0)), 0); var by := clampi(int(c.get("way", 0)), 0, Convoy.RIDE); if can_convoy(n, spice, drums, bones, cloth, by) != "": return 0
	_ways(); var ride := by == Convoy.RIDE; var to_ := calling if ride else gate; if to_ < 0: return 0
	var way := trail(_mid(to_)); way.reverse(); way.append(_mid(to_)); var a := way[0]; way.remove_at(0); var id := next_id; next_id += 1; stock -= spice; money -= (drums + (Convoy.CALLS if ride else 0)) * Convoy.DRUM; teeth -= bones; suits -= cloth; var dressed := mini(int(suits), n); suits -= dressed; if ride: hooks -= 1
	standing = {n = n, spice = spice, cloth = cloth, thumpers = drums, way = by, want = c.want.duplicate(), who = c.get("who", 0)} if c.get("again", false) and stage >= 2 else {} if c.has("again") else standing
	parties.append({id = id, who = c.get("who", 0), n = n, find = 0, kind = "convoy", load = float(spice + bones + cloth), goods = {spice = spice, teeth = bones, cloth = cloth}, dressed = dressed, hooks = ride, thumpers = drums, guests = 0, way = by, want = c.want.duplicate(), x = a.x, z = a.y, dir = (way[0] - a).angle(), path = way, state = OUT, soft = false, tent = tented()})
	if bones: Folk.feel(self, bones * Folk.SOLD) # they see them leave
	return id
## It has left this land. Whoever looks after the planet takes it from here.
func _off(p: Dictionary) -> void:
	parties.erase(p); if prey == p.id: _lost_prey("Your convoy is out of its reach, and the worm turns away.")
	var all := 0.0; for q in p.goods: all += p.goods[q]
	var part: float = p.load / all if all > 0.0 else 0.0; var has_ := func(q: String) -> int: return roundi(p.goods.get(q, 0) * part)
	abroad.append({id = p.id, n = p.n, spice = has_.call("spice"), teeth = has_.call("teeth"), cloth = has_.call("cloth"), dressed = mini(p.get("dressed", 0), p.n), hooks = p.get("hooks", false), led = Folk.level(self) >= 2, tent = p.get("tent", false), thumpers = p.get("thumpers", 0), way = p.way, want = p.want, wise = stage, seed = chance.randi() & 0x7fffffff})
## A convoy is back at the edge of this land, or word that nobody is left: {n, id, crew, guests, spice, supplies, water, dressed, hooks}. n: which delivery this is.
func _arrive(c: Dictionary) -> int:
	if c.n <= got: return 0
	got = c.n; for a: Dictionary in abroad.duplicate():
		if a.id != c.id: continue
		abroad.erase(a); lose(mini(maxi(a.n - int(c.crew), 0), maxi(people - STAY, 0)))
	if c.crew <= 0: return 1
	_ways(); var goods := {spice = c.spice, supplies = c.supplies, water = c.water}; var p := {id = c.id, who = c.get("who", 0), n = int(c.crew), find = 0, kind = "convoy", load = float(c.spice + c.supplies + c.water), goods = goods, dressed = int(c.get("dressed", 0)), hooks = c.get("hooks", false), guests = int(c.guests), way = 0, want = {}, x = 0.0, z = 0.0, dir = 0.0, path = PackedVector2Array(), state = BACK, soft = false, tent = tented()}
	if gate >= 0: var g := _mid(gate); p.x = g.x; p.z = g.y; p.path = trail(g); if p.path.size(): p.dir = (p.path[0] - g).angle()
	parties.append(p); return 1
## What a convoy brings goes into store, as far as there is room, and whoever came along looks for a bed.
func _unpack(p: Dictionary) -> void:
	suits += mini(p.get("dressed", 0), p.n); if p.get("hooks", false): hooks += 1
	var all := 0.0; for q in p.goods: all += p.goods[q]
	var part: float = p.load / all if all > 0.0 else 0.0; var in_ := {}; var lost := 0.0
	for q in [["spice", jars - stock], ["supplies", room - money], ["water", holds - water]]: var had: float = p.goods.get(q[0], 0.0) * part; in_[q[0]] = clampf(q[1], 0.0, had); lost += had - in_[q[0]]
	stock += in_.spice; money += in_.supplies; water += in_.water; teeth += roundi(p.goods.get("teeth", 0) * part); suits += roundi(p.goods.get("cloth", 0) * part); if p.guests > 0: _move(p.guests)
	var words := []; for q in [["spice", "%d spice"], ["supplies", "%d supplies"], ["water", "%d water"]]: if in_[q[0]] >= 0.5: words.append(q[1] % roundi(in_[q[0]]))
	if p.guests > 0: words.append("%d newcomers" % p.guests if p.guests > 1 else "one newcomer")
	_say(1 if lost >= 0.5 else 0, "Your convoy is home%s.%s" % [" with " + (words[0] if words.size() == 1 else ", ".join(words.slice(0, -1)) + " and " + words[-1]) if words.size() else ", with empty hands", " There was no room for %d of what it hauled." % roundi(lost) if lost >= 0.5 else ""])
func _call_home(id: int) -> int:
	var p := party(id); if p.is_empty() or p.state in [BACK, ALOFT]: return 0
	p.path = trail(Vector2(p.x, p.z)); p.state = BACK; return 1
## Where a party can walk: squares without much steep rock, each with the next one on the way to the hearth. The same for every copy, as it depends only on the land and the hearth.
var ways := PackedInt32Array(); var gate := -1; var calling := -1; var ways_to := -1; var shut := PackedByteArray()
func _ways() -> void:
	var h := hearth(); if h.is_empty() or ways_to == h.id and ways.size(): return
	ways_to = h.id
	if shut.is_empty():
		shut.resize(SN * SN)
		for j in SN:
			for i in SN:
				var n := 0; for q in 16: n += cliff[(j * 4 + (q >> 2)) * N + i * 4 + (q & 3)]
				shut[j * SN + i] = 1 if n >= 3 or i < 2 or j < 2 or i >= SN - 2 or j >= SN - 2 else 0
	ways = PackedInt32Array(); ways.resize(SN * SN); ways.fill(-2); var from: int = (h.z + h.d / 2) / 4 * SN + (h.x + h.w / 2) / 4; ways[from] = -1; var go := PackedInt32Array([from]); var at := 0; gate = -1; calling = -1
	while at < go.size():
		var k := go[at]; at += 1
		if gate < 0 and _mid(k).distance_to(_mid(from)) >= GATE: gate = k
		if calling < 0 and _mid(k).distance_to(_mid(from)) >= LISTENS: var c := _cell(_mid(k).x, _mid(k).y); if open_sand[c] and back[c] >= 0: calling = k
		for s in [1, -1, SN, -SN]: var m: int = k + s; if ways[m] == -2 and not shut[m]: ways[m] = k; go.append(m)
		for s in [[1, SN], [1, -SN], [-1, SN], [-1, -SN]]: var m: int = k + s[0] + s[1]; if m >= 0 and m < SN * SN and ways[m] == -2 and not shut[m] and not shut[k + s[0]] and not shut[k + s[1]]: ways[m] = k; go.append(m)
static func _square(p: Vector2) -> int: return clampi(int((p.y + HALF) / CELL / 4), 0, SN - 1) * SN + clampi(int((p.x + HALF) / CELL / 4), 0, SN - 1)
static func _mid(k: int) -> Vector2: return Vector2((k % SN + 0.5) * CELL * 4 - HALF, (k / SN + 0.5) * CELL * 4 - HALF)
## The way from here to the hearth, as few straight legs as the rock allows. Empty if there is none.
func trail(from: Vector2) -> PackedVector2Array:
	_ways(); var out := PackedVector2Array(); if ways.is_empty(): return out
	var k := _square(from)
	if ways[k] == -2: # a spot just beside the rock: start from the nearest square that can be walked
		var best := 1e9; for j in range(-2, 3): for i in range(-2, 3): var m := k + j * SN + i; if m >= 0 and m < SN * SN and ways[m] != -2 and _mid(m).distance_to(from) < best: best = _mid(m).distance_to(from); k = m
		if ways[k] == -2: return out
	var all := PackedVector2Array([from]); while k >= 0: all.append(_mid(k)); k = ways[k]
	var i := 0
	while i < all.size() - 1:
		var j := mini(i + 14, all.size() - 1); while j > i + 1 and not _open_way(all[i], all[j]): j -= 1
		out.append(all[j]); i = j
	return out
func _open_way(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 7.0); for i in range(1, n): if ways[_square(a.lerp(b, float(i) / n))] == -2: return false
	return true
static func _cell(x: float, z: float) -> int: return clampi(int((z + HALF) / CELL), 0, N - 1) * N + clampi(int((x + HALF) / CELL), 0, N - 1)
func on_sand(p: Dictionary) -> bool: return open_sand[_cell(p.x, p.z)] == 1
func full(p: Dictionary) -> bool: return p.load >= bears_away(p) - 0.01 or p.state == AT_IT and find(p.find).is_empty()
## The noise of a party a day. Only open sand carries it to a worm.
func tread(p: Dictionary) -> float:
	if hushed or p.state in [CALL, ALOFT] or not on_sand(p) or under(p): return 0.0
	if p.state == AT_IT: return 0.0 if full(p) else FINDS[p.kind].noise
	return 0.0 if p.soft else TREAD * maxf(p.n / 12.0, 1.0)
func _turns_up() -> void:
	find_at = tick + chance.randi_range(DAY * 8 / 10, DAY * 22 / 10); if finds.size() >= 3 + stage: return
	var all := ["spice", "spice", "wreck", "hollow", "hollow"]; if not hold.is_empty(): all.append("lost"); if stage >= 1: all.append("teeth")
	_uncover(all[chance.randi_range(0, all.size() - 1)])
func _uncover(kind: String, much := 1.0) -> void:
	_ways(); var h := middle(hearth())
	for t in 60:
		var a := chance.randf() * TAU; var r := chance.randf_range(NEAR_BY, FAR_OFF); var p := h + Vector2(cos(a), sin(a)) * r; if maxf(absf(p.x), absf(p.y)) > HALF - 90.0: continue
		var k := _cell(p.x, p.y); if not ok[k] or built[k] or ways[_square(p)] == -2: continue
		if kind == "hollow" and (open_sand[k] or wet(k % N, k / N) < 0.5) or kind in ["spice", "teeth", "lost"] and not open_sand[k]: continue
		if finds.any(func(f): return Vector2(f.x, f.z).distance_to(p) < 70.0) or houses.values().any(func(q): return middle(q).distance_to(p) < 60.0): continue
		var long := 0.0; var from := p; for w in trail(p): long += from.distance_to(w); from = w
		if long > LONGEST: continue
		var n := float(chance.randi_range(FINDS[kind].amount[0], FINDS[kind].amount[1])); if kind == "hollow": n *= gift.get("air", 1.0)
		if much != 1.0: n = roundf(n * much)
		finds.append({id = next_id, kind = kind, x = p.x, z = p.y, left = n, full = n, born = tick, ends = tick + (chance.randi_range(DAY * 3 / 2, DAY * 5 / 2) if kind == "lost" else chance.randi_range(6, 10) * DAY)}); next_id += 1; return
func _parties_step() -> void:
	if tick == storm_at - DIGS and parties.any(under): _say(0, "Your people out there dig themselves in. Only the air tubes of their tents still show.")
	for p: Dictionary in parties.duplicate():
		if hushed: continue
		if under(p): continue
		if p.state in [AT_IT, ALOFT]: continue # what they gather is counted in _pulse, and a worm carries riders (_ride)
		if p.state == CALL: _call_worm(p); continue
		var hunted: bool = prey == p.id and sands.worm.get("state", "") == "hunt"; var pace: float = WALK * (1.0 - LADEN * p.load / maxf(bears_away(p), 1.0)) * (0.35 if storm() else 1.0) * (FLEE if hunted and p.state == BACK else (LIGHTLY if taught >= 2 else SOFTLY) if p.soft else 1.0); var at := Vector2(p.x, p.z)
		while p.path.size() and pace > 0.0:
			var d: float = at.distance_to(p.path[0]); if d > 0.01: p.dir = (p.path[0] - at).angle()
			if d > pace: at = at.move_toward(p.path[0], pace); pace = 0.0
			else: at = p.path[0]; pace -= d; p.path.remove_at(0)
		p.x = at.x; p.z = at.y
		if p.path.is_empty() and p.state == OUT and p.kind == "convoy" and p.get("hooks", false): p.state = CALL
		elif p.path.is_empty() and p.state == OUT and p.kind == "convoy": _off(p)
		elif p.path.is_empty() and p.state == OUT and p.kind == "gift": Folk.handed(self, p)
		elif p.path.is_empty() and p.state == OUT: p.state = AT_IT
		elif p.path.is_empty(): _unload(p)
func _unload(p: Dictionary) -> void:
	parties.erase(p); if prey == p.id: _lost_prey("Your people have reached the refuge, and the worm turns away.")
	if p.kind == "convoy": _unpack(p); return
	if p.load < 0.5: return
	match p.kind:
		"gift": # what they were given in return, or what they never handed over
			if p.what == "suits": suits += p.load; _say(0, "Your people are back with %d dew suits." % roundi(p.load))
			elif p.what == "teeth": teeth += floori(p.load + 0.01)
			else: water = minf(water + p.load, holds)
			return
		"teeth": var n := roundi(p.load); teeth += n; if n: _say(0, "Your people are back with %s." % ("%d worm teeth" % n if n > 1 else "the tooth of a worm"))
		"lost": _say(0, "Your people have brought someone home from the sand. In the night her own came for her."); Folk.feel(self, Folk.FOUND)
	if p.kind in ["teeth", "lost"]: return
	var had: float = p.load; var kept := had
	match p.kind:
		"spice": kept = clampf(jars - stock, 0.0, had); stock += kept
		"wreck": kept = clampf(room - money, 0.0, had); money += kept
		"hollow": kept = clampf(holds - water, 0.0, had); water += kept
	var what: String = {spice = "spice", wreck = "supplies", hollow = "water"}[p.kind]
	if kept < had - 0.5: _say(1, "Your people brought %d %s, but there was room for only %d. %s" % [roundi(had), what, roundi(kept), "A deep cistern keeps more." if p.kind == "hollow" else "A cellar keeps more." if opened("cellar") else "Cellars come with the next milestone."])
	else: _say(0, "Your people are back with %d %s." % [roundi(had), what])
func _parties_pulse(part: float) -> void:
	for f: Dictionary in finds.duplicate(): if tick >= f.ends and not parties.any(func(p): return p.find == f.id): finds.erase(f)
	for p: Dictionary in parties.duplicate():
		if p.state == AT_IT and not hushed and not storm():
			var f := find(p.find)
			if not f.is_empty():
				var n := minf(minf(FINDS[p.kind].fast * p.n * part * (ZEST if sharing else 1.0), bears_away(p) - p.load), f.left); p.load += n; f.left -= n
				if f.left < 0.5: finds.erase(f)
			if full(p) and (stage >= 2 or p.kind == "lost"): _call_home(p.id) # earned with the Stronghold: until then somebody has to call them
		if storm() and p.state != ALOFT: _shrink(p, p.n * SWEPT * part * (1.0 - WRAPPED * _dressed(p)) * (BURIED if p.get("tent", false) else 1.0), true)
	var over := away() - people
	for p: Dictionary in parties.duplicate():
		if over <= 0: break
		var k := mini(over, p.n); p.n -= k; over -= k
		if p.n <= 0: parties.erase(p) # whoever left the refuge for good or was lost at home may have been one of them
	if finds.is_empty() or tick >= find_at: _turns_up()
	if not standing.is_empty() and stage >= 2 and convoys() == 0 and stir < 0.5 and sands.worm.is_empty() and storm_at - tick > DAY and can_convoy(standing.n, standing.spice, standing.thumpers, 0, standing.get("cloth", 0), standing.way) == "": var o := standing.duplicate(true); o.do = "convoy"; _convoy(o)
	if sharing: stock = maxf(stock - (people - travelling()) * SHARED * part, 0.0)
	if sharing and stock <= 0.0: sharing = false; _say(0, "There is no spice left to share out.")
## How many of these people wear a dew suit, 0 to 1.
func _dressed(p := {}) -> float: return float(p.dressed) / maxf(p.n, 1.0) if p.has("dressed") else clampf(suits / maxf(people - travelling(), 1.0), 0.0, 1.0)
## People of a party who don't come back.
func _shrink(p: Dictionary, n: float, storm_ := false) -> void:
	owed_out += n; var k := mini(int(owed_out), p.n); owed_out -= int(owed_out); if k == 0: return
	k = mini(k, maxi(people - STAY, 0)); if p.get("guests", 0): p.guests = p.guests * (p.n - k) / p.n
	p.n -= k; lose(k)
	if storm_: taken_out += k
	p.load = minf(p.load, bears_away(p)); if p.n <= 0: parties.erase(p)
var owed_out := 0.0; var taken_out := 0
func _lost_prey(why: String) -> void:
	prey = 0; sands.worm.state = "leave"; sands.worm.t = 0; path = PackedVector2Array(); if why != "": _say(0, why)

# ---- the days ----
## Noise a day, as things are now, and which piece makes most of it among those the worm can reach.
func _count_noise() -> void:
	loud = 0.0; if hushed or not lit() or circling: return
	var abed := 0
	for h in houses.values():
		loud += _heard(h); if h.people: abed += h.people; loud += h.people * HUM * _muffled(h)
	loud += maxi(people - abed, 0) * HUM * _muffled(hearth())
## How much of what is heard there gets out: rock all round holds most of it, and a shade net takes most of the rest.
func _muffled(h: Dictionary) -> float: return _calm(Rect2i(h.x, h.z, h.w, h.d)) * (1.0 if _reached(h) >= 0 else WALLED)
## Something loud that no net covers yet.
func bare_noise() -> bool: return houses.values().any(func(h): return PIECES[h.piece].noise > 0.0 and _calm(Rect2i(h.x, h.z, h.w, h.d)) == 1.0)
func _heard(h: Dictionary) -> float: var n: float = PIECES[h.piece].noise; return n * staff * _muffled(h) if n else 0.0
func bears() -> float: return BEARS * gift.get("quiet", 1.0)
func exposed() -> int: return maxi(people - away() - shelter, 0)
func _pulse() -> void:
	if not lit(): return
	var part := float(PULSE) / DAY; var still := hushed or circling > 0
	if tick >= storm_at + storm_long: _storm_over()
	var hands := maxi(people - away(), 0) * 6 / 10; staff = 0.0 if still or storm() else clampf(float(hands) / maxf(jobs, 1.0), 0.0, 1.0); idle = maxi(hands - jobs, 0); var caught := 0.0; var saved := 0.0; var craft := 0.0; var weave := 0.0
	for h in houses.values():
		var p: Dictionary = PIECES[h.piece]
		if p.has("water"): caught += p.water * h.open * clampf(float(hands) / maxf(jobs, 1.0), 0.0, 1.0)
		if p.has("saves"): saved += p.saves
		if p.has("makes"): craft += p.makes
		if p.has("weaves"): weave += p.weaves
	usual = caught * gift.air; made = usual * (0.4 if storm() else 1.0) * (SETTLES if hushed else 1.0); var there := people - travelling(); var worn := minf(suits, there); used = maxf(there - minf((0.0 if hushed else saved) + worn, there) * 0.5, 0.0) * (LYING if hushed else 1.0); suits = maxf(suits - worn * MOTHS * part, 0.0); _weave(weave * staff * gift.work * (ZEST if sharing else 1.0) * part); steady = craft * staff * gift.work * (ZEST if sharing else 1.0) - there * EATS
	money = maxf(money + steady * part, 0.0) if steady < 0.0 else maxf(money, minf(money + steady * part, room)); water = minf(water + (made - used) * part, holds); short = 0.0
	if water <= 0.0: water = 0.0; short = clampf(1.0 - made / maxf(used, 1.0), 0.0, 1.0)
	thirsty = thirsty + PULSE if short > 0.02 else maxi(thirsty - PULSE * 3, 0)
	if storm(): _storm_bites(part)
	_parties_pulse(part); Folk.pulse(self, part)
	# word of a safe place spreads: people come while there are homes, water and shelter for them
	var spare := usual + saved * 0.0 - used; var welcome := short <= 0.02 and not still and not storm() and spare > 0.5 and exposed() <= people / 4
	if welcome and homes > people: coming = minf(coming + minf((3.0 + stage * 2.0 + people * 0.10) * (1.5 if sharing else 1.0), spare * 2.0) * part, homes - people)
	if thirsty > DAY / 4: going += people * short * 0.8 * part
	elif money <= 0.0 and steady < 0.0: going += people * 0.10 * part
	else: going = 0.0
	_move(int(coming)); coming -= int(coming); _move(-mini(int(going), maxi(people - travelling() - STAY, 0))); going -= int(going); _count_noise(); _rise()
	stir = clampf(stir + (((loud - bears()) / bears() * 0.55 if loud > bears() else -0.45) + afoot() * STIRS / gift.get("quiet", 1.0)) * part, 0.0, 1.0) if sands.worm.is_empty() else stir; sands.noise = stir
	if stir >= 1.0 and sands.worm.is_empty() and tick >= sands.rest: _wakes()
	past.append(people); if past.size() > DAY / PULSE: past.pop_front()
## Dew suits take supplies and spice. The looms rest when either runs short, and when there is a good pile.
var loom := "" # why they rest
func _weave(n: float) -> void:
	loom = "" if n > 0.0 else loom; if n <= 0.0: return
	if stock < n: loom = "spice"
	elif money < SPARES + n * FEEDS: loom = "supplies"
	elif suits >= people + PILE * houses.values().filter(func(h): return h.piece == "weavehall").size(): loom = "room"
	else: suits += n; stock -= n; money -= n * FEEDS
func afoot() -> float:
	var n := 0.0; for p in parties: n += tread(p)
	return n
func _rise() -> void:
	if stage >= STEPS.size() - 1 or people < STEPS[stage + 1].people or not built_any(STEPS[stage + 1].piece): return
	stage += 1; map_changed = true
	if speed > 1: speed = 1
func _storm_bites(part: float) -> void:
	if people and exposed(): var n := exposed() * BARE * part * (1.0 - WRAPPED * _dressed()); taken += _lose(n)
	for id in lived.duplicate():
		if houses[id].piece == "veil" and _calm(Rect2i(houses[id].x, houses[id].z, houses[id].w, houses[id].d)) == 1.0 and chance.randf() < TORN: _drop(id); map_changed = true
var owed := 0.0 # part of a person
func _lose(n: float) -> int:
	owed += n; var k := int(owed); owed -= k; var was := people; if k: lose(k)
	return was - people
func _storm_over() -> void:
	if taken: _say(1, "The storm is over. It took %d %s who had no shelter." % [taken, "person" if taken == 1 else "people"])
	if taken_out: _say(2, "The storm took %d of your people out in the open." % taken_out)
	taken_out = 0
	for f: Dictionary in finds.duplicate(): if open_sand[_cell(f.x, f.z)] and not parties.any(func(p): return p.find == f.id) and (f.kind == "lost" or chance.randf() < 0.45): finds.erase(f) # it covers some things
	for i in 2: if finds.size() < 5 + stage: _uncover("wreck" if i == 0 else "spice") # and lays others bare
	taken = 0; storm_at = tick + chance.randi_range(4, 7) * DAY; storm_long = chance.randi_range(DAY * 3 / 5, DAY * 11 / 10); map_changed = true
func _say(level: int, text: String) -> void: cry.append({level = level, text = text})

# ---- the worm ----
func _wakes() -> void:
	var best := 0.05; target = 0; prey = 0; quiet = 0; var last := -1
	for h in houses.values():
		var n := _heard(h); if n <= best: continue
		var k := _reached(h); if k >= 0: best = n; target = h.id; last = k
	for p in parties: var n := tread(p); var k := _cell(p.x, p.z); if n > 0.0 and n >= best and back[k] >= 0: best = n; prey = p.id; target = 0; last = k
	if target == 0 and prey == 0: # nothing in reach: it comes as near as it can
		var fire := middle(hearth()); var near_ := 1e12
		for k in range(0, N * N, 7): if open_sand[k] and back[k] >= 0: var d := _at(k).distance_squared_to(fire); if d < near_: near_ = d; last = k
	if last < 0: stir = 0.4; return
	path = _approach(last); var a := path[0]; path.remove_at(0); woke = tick
	sands.worm = {x = a.x, z = a.y, dir = (path[0] - a).angle(), speed = PACE, top = PACE, state = "hunt", t = 0, kind = "noise", rig = 0, tx = path[-1].x, tz = path[-1].y, shy = 0.0, seen = true, deep = 0.5}
	if prey: _say(2, "A worm is coming for your people out in the sand. Call them back to the rock, or let everyone lie still.")
	else: _say(2, "A worm is coming to your refuge. Hush it, or it takes your %s." % CALLED[houses[target].piece] if target else "A worm is coming to your refuge. The rock will keep it out."); if speed > 1: speed = 1
	Folk.woken(self)
## The way a worm comes to this cell from far out in the desert.
func _approach(last: int) -> PackedVector2Array:
	var way_ := PackedVector2Array(); var k := last; while k >= 0: way_.append(_at(k)); k = back[k]
	var out := way_[-1]; var off := (Vector2(signf(out.x), 0) if absf(out.x) > absf(out.y) else Vector2(0, signf(out.y))) * 700.0; way_.append(out + off); way_.reverse(); var all := PackedVector2Array([way_[0]])
	for i in range(1, way_.size()): if way_[i].distance_to(all[-1]) > 34.0 or i == way_.size() - 1: all.append(way_[i])
	for turn in 3: for i in range(1, all.size() - 1): all[i] = (all[i - 1] + all[i] * 2.0 + all[i + 1]) / 4.0
	return all
# Riding: friends of the desert people set a thumper, wait beside it, and climb up when the worm has come.
func _call_worm(p: Dictionary) -> void:
	if not sands.worm.is_empty() or storm() or circling: return
	path = _approach(_cell(p.x, p.z)); if path.size() < 3: _call_home(p.id); return
	var a := path[0]; path.remove_at(0); sands.worm = {x = a.x, z = a.y, dir = (path[0] - a).angle(), speed = PACE, top = PACE, state = "called", t = 0, kind = "ride", rig = 0, party = p.id, tx = p.x, tz = p.z, shy = 0.0, seen = true, deep = 0.5}
	_say(0, "The thumper beats. Your riders wait beside it for the worm.")
func _ride(w: Dictionary) -> void:
	var p := party(w.party); var at := Vector2(w.x, w.z)
	match w.state:
		"called":
			if p.is_empty() or p.state != CALL: w.state = "leave"; w.t = 0; path = PackedVector2Array(); return
			if at.distance_to(Vector2(p.x, p.z)) < 20.0: w.state = "mount"; w.t = 0; w.x = p.x; w.z = p.z; w.speed = 0.0; return
			if path.is_empty(): path.append(Vector2(p.x, p.z))
		"mount":
			if p.is_empty(): w.state = "leave"; w.t = 0; return
			if w.t < MOUNT: return
			if chance.randf() < SLIP and p.n > 1 and people > STAY: p.n -= 1; lose(1); _say(1, "One of your riders fell under the worm.")
			w.state = "ride"; w.t = 0; p.state = ALOFT; path = _approach(_cell(p.x, p.z)); path.reverse(); path.remove_at(0); w.dir = (path[0] - at).angle(); _say(0, "Your people are up. The worm carries them out over the sand."); return
		"ride":
			if p.is_empty(): w.state = "leave"; w.t = 0; return
			if path.is_empty() or path.size() == 1 and at.distance_to(path[0]) < 40.0: _off(p); w.state = "leave"; w.t = 0; path = PackedVector2Array(); return
	_crawl(w); if w.state == "ride": p.x = w.x; p.z = w.z; p.dir = w.dir
func _crawl(w: Dictionary) -> void:
	var at := Vector2(w.x, w.z); var want: float = w.dir
	if path.size(): want = (path[0] - at).angle(); if at.distance_to(path[0]) < 18.0 and path.size() > 1: path.remove_at(0)
	w.dir = rotate_toward(w.dir, want, 0.09); w.speed = PACE; w.x += cos(w.dir) * PACE; w.z += sin(w.dir) * PACE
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
	if w.get("kind", "") == "ride" and w.state != "leave": _ride(w); return
	if w.state == "strike":
		if w.t == Sands.BITE and prey: _bite_party(at)
		elif w.t == Sands.BITE: _bite(at)
		if w.t >= Sands.STRIKE: _gone(4)
		return
	if w.state == "leave" and w.t > 200: _gone(2); return
	if w.state == "hunt":
		quiet = quiet + 1 if hushed else maxi(quiet - 2, 0)
		if prey:
			var p := party(prey); if p.is_empty(): _lost_prey(""); return
			if not on_sand(p): _lost_prey("Your people have reached the rock. The worm turns away."); return
			if under(p): _lost_prey("Your people lie under the sand, and the worm has lost them."); return
			if path.size(): path[-1] = Vector2(p.x, p.z) # it follows their steps
			else: path.append(Vector2(p.x, p.z))
			w.tx = p.x; w.tz = p.z
			if quiet >= LOSES: _lost_prey("Your people lay still in the sand, and the worm has lost them."); return
			if at.distance_to(path[-1]) < 16.0: w.state = "strike"; w.t = 0; w.x = p.x; w.z = p.z; path = PackedVector2Array(); return
		if target and quiet >= LOSES: w.state = "leave"; w.t = 0; _say(0, "Your people lay still, and the worm has lost them. You can get back to work."); path = PackedVector2Array(); return
		if prey == 0 and (path.is_empty() or at.distance_to(path[-1]) < 16.0):
			if target and houses.has(target): w.state = "strike"; w.t = 0; var m := middle(houses[target]); w.x = m.x; w.z = m.y; path = PackedVector2Array(); return
			if circling == 0: circling = RING; w.state = "leave"; w.t = 0; path = PackedVector2Array(); _count_noise(); return
	_crawl(w)
## Where a worm has struck, it may leave some of its teeth.
func _shed(at: Vector2) -> void:
	if chance.randf() >= SHED or not open_sand[_cell(at.x, at.y)] or trail(at).is_empty(): return
	var n := float(chance.randi_range(1, 3)); finds.append({id = next_id, kind = "teeth", x = at.x, z = at.y, left = n, full = n, born = tick, ends = tick + DAY * 5}); next_id += 1; _say(0, "The worm has left something pale in the sand.")
func _bite(at: Vector2) -> void:
	var n := 0; var what := []; var was := people
	for h in houses.values():
		if h.piece == "hearth" or middle(h).distance_to(at) > MAW + h.w: continue
		n += 1; if not CALLED[h.piece] in what: what.append(CALLED[h.piece])
		var gone: int = h.people * 6 / 10; h.people -= gone; people -= gone; _drop(h.id)
	map_changed = true; _count_noise(); _say(2, "The worm took %s%s." % ["a " + what[0] if n == 1 else "%d of your buildings" % n, " and %d people" % (was - people) if was > people else ""] if n else "The worm broke through the sand and found nothing."); _shed(at)
## Of a party that is caught, one or two may get away, with nothing in their hands.
func _bite_party(at: Vector2) -> void:
	var p := party(prey); prey = 0; if p.is_empty() or Vector2(p.x, p.z).distance_to(at) > MAW: _say(0, "The worm broke through the sand and found nothing."); return
	var got_away := chance.randi_range(0, 2); var n := mini(maxi(p.n - got_away, 1), maxi(people - STAY, 0)); if p.get("guests", 0): p.guests = p.guests * (p.n - n) / p.n
	p.n -= n; p.load = 0.0; lose(n); finds = finds.filter(func(f): return Vector2(f.x, f.z).distance_to(at) > MAW)
	if p.n <= 0: parties.erase(p)
	else: _call_home(p.id)
	_say(2, "The worm took %d of your people out in the sand, and all they carried." % n); _shed(at)
func _gone(days: int) -> void: sands.worm = {}; stir = 0.0; target = 0; prey = 0; quiet = 0; sands.rest = tick + DAY * days; sands.noise = 0.0; _count_noise()
var were_out := true
func step() -> void:
	tick += 1; if tick % PULSE == 0: _pulse()
	if outside() != were_out: were_out = not were_out; map_changed = true
	if not parties.is_empty(): _parties_step()
	if not visit.is_empty(): Folk.step(self)
	_worm_step(); if circling: circling -= 1; if circling == 0: _say(0, "The worm has gone. Your people are back at work."); _count_noise()

# ---- words ----
func wind_left() -> int: return storm_at + storm_long - tick
func news() -> Array:
	var out := []; if not lit(): return [[1, "hearth", "Your people have arrived. Choose where to light the hearth: everything else will stand round it.", {tool = "hearth"}]]
	var w := sands.worm; var days := water / (used - made) if used - made > 0.5 else 99.0
	if w.get("state", "") == "hunt" and target: out.append([2, "worm", "A worm is coming for your %s, in about %d seconds. %s" % [CALLED[houses[target].piece] if houses.has(target) else "refuge", ceili(worm_due()), "Lie still. It is losing the trail." if hushed else "Hush the refuge and it may lose the trail."], {x = w.x, z = w.z, hush = not hushed}])
	elif w.get("state", "") == "hunt" and prey: var p := party(prey); out.append([2, "worm", "A worm is coming for %d people in the open sand, in about %d seconds. %s" % [p.get("n", 0), ceili(worm_due()), "They lie still. It is losing the trail." if hushed else "They are running for the rock." if p.get("state", BACK) == BACK else "Call them home, or let everyone lie still."], {x = w.x, z = w.z, hush = not hushed}.merged({home = prey} if p.get("state", BACK) != BACK else {})])
	elif w.get("state", "") == "hunt": out.append([1, "worm", "A worm is coming, but it can't reach anything that makes noise.", {x = w.x, z = w.z}])
	elif w.get("state", "") == "strike": out.append([2, "strike", "The worm is here.", {x = w.x, z = w.z}])
	elif w.get("state", "") in ["called", "mount", "ride"]: out.append([0, "ride", {called = "A worm is coming to your thumper. Your riders wait beside it.", mount = "Your riders are climbing up.", ride = "Your riders are on their way."}[w.state], {x = w.x, z = w.z}])
	if circling: out.append([1, "ring", "The worm circles the rock. Nobody dares to work until it has gone, in %s." % spell(circling)])
	if short > 0.02: out.append([2, "thirst", "The water has run out and people are leaving. Set up dew snares." if thirsty > DAY / 4 else "The water has run out. Set up dew snares."])
	elif days < 3.0: out.append([2 if days < 1.5 else 1, "dry", "Water for only %s more. Dew snares catch it from the night air." % ("a few hours" if days < 0.5 else "a day" if days < 1.3 else "two days"), {tool = "dewsnare"}])
	if storm(): out.append([2 if exposed() else 1, "storm", "The storm is over the refuge, for %s more. %s" % [spell(wind_left()), "%d people have no shelter." % exposed() if exposed() else "Everyone is under cover."]])
	elif storm_at - tick < DAY * 2: out.append([2 if exposed() and storm_at - tick < DAY else 1, "front", "A great storm comes in %s. %s" % [spell(storm_at - tick), "%d people have nowhere to shelter. Dig burrows." % exposed() if exposed() else "There is shelter for everyone."]] + ([{tool = "burrow"}] if exposed() else []))
	var caught_out := parties.filter(func(p): return p.state != BACK and not p.get("tent", false)); var dug := parties.filter(under)
	if dug.size(): out.append([0, "dug", "%d people wait under the sand in their tents until the storm is over." % dug.reduce(func(n, p): return n + p.n, 0), {x = dug[0].x, z = dug[0].z}])
	if caught_out.size() and storm_at - tick < DAY * 3 / 2: out.append([2, "caught", "%d people are still out in the open%s." % [caught_out.reduce(func(n, p): return n + p.n, 0), ", in the storm" if storm() else " and the storm is near"], {home = caught_out[0].id, x = caught_out[0].x, z = caught_out[0].z}])
	for p in parties: if p.state == AT_IT and full(p): out.append([1, "laden", "Your people have gathered all they can%s. They wait for your word." % ("" if p.load >= bears_away(p) - 0.01 else " there"), {home = p.id, x = p.x, z = p.z}]); break
	if visit and visit.state == OUT: out.append([0, "visit", "Someone is walking over the sand towards your refuge.", {x = visit.x, z = visit.z}])
	if Folk.level(self) < 0: out.append([1, "wronged", "The desert people think badly of you, and take your water by night. When they come again, give them what they need.", {}])
	if vow: out.append([1 if stir > 0.5 else 0, "vow", "You promised the desert people quiet for another %s.%s" % [spell(vow.until - tick), " The sand is stirring." if stir > 0.5 else ""], {hush = true} if stir > 0.5 and not hushed else {}])
	var lost_ := finds.filter(func(f): return f.kind == "lost" and not parties.any(func(p): return p.find == f.id)); if lost_.size(): out.append([1, "lost", "Someone lies lost in the sand, for another %s at most." % spell(lost_[0].ends - tick), {x = lost_[0].x, z = lost_[0].z}])
	if built_any("weavehall") and loom in ["spice", "supplies"] and staff > 0.0: out.append([0, "loom", "The looms rest: there %s too little %s in store." % ["is" if loom == "spice" else "are", loom] if loom == "spice" else "The looms rest until there are more supplies.", {}])
	if money >= room - 1.0 and steady > 0.0: out.append([0, "room", "There is no more room for supplies. %s" % ("Dig a cellar." if opened("cellar") else "Build something with them."), {tool = "cellar"} if opened("cellar") else {}])
	if parties.is_empty() and finds.size() and can_gather(finds[0].id) == "": out.append([0, "finds", "%s near the refuge. Send a party for it." % ("Your people have seen %s" % FINDS[finds[-1].kind].called if finds.size() == 1 else "There are %d things to gather" % finds.size()), {tool = "gather"}])
	if stage >= 1 and stock >= jars * 0.7 and can_convoy(Convoy.LEAST) == "": out.append([0, "haul", "The spice jars are filling up. A convoy could take spice to your city.", {tool = "convoy"}])
	if hushed and w.is_empty(): out.append([1, "hush", "Everyone lies still. Nothing is made, and the dew snares catch only half.", {hush = false}])
	elif stir > 0.55 and w.is_empty() and afoot() > 0.0 and loud <= bears(): out.append([1, "tremor", "The sand is stirring under your people out there. Let them step softly, or call them home.", {home = parties.filter(func(p): return tread(p) > 0.0)[0].id}])
	elif stir > 0.55 and w.is_empty(): out.append([1, "tremor", "The sand is stirring. The refuge is too loud: " + ("put a shade net over what works in the open." if bare_noise() else "build behind rock, or lie still for a while."), {tool = "shadenet"} if bare_noise() else {hush = true}])
	if not hushed and jobs > people * 6 / 10 + 2: out.append([1, "hands", "There aren't enough people for all the work, so everything runs slower."])
	if money < 40.0 and not built_any("crafthall"): out.append([1, "craft", "Supplies are nearly gone. A craft hall makes more.", {tool = "crafthall"}])
	elif money <= 0.0 and steady < 0.0: out.append([1, "bare", "There are no supplies left, and people are leaving. A craft hall makes more.", {tool = "crafthall"}])
	if usual - used <= 0.5 and short <= 0.02 and days >= 3.0: out.append([0, "spare", "No water to spare, so nobody new comes. Set up another dew snare.", {tool = "dewsnare"}])
	elif homes - people < 1 and short <= 0.02: out.append([0, "homes", "People hear of this place and want to come. Dig burrows, or put up tents.", {tool = "burrow"}])
	out.sort_custom(func(a, b): return a[0] > b[0]); return out

# ---- saving ----
func start_camp() -> void: money = LOADED; water = PRICE.water; people = PARTY; map_changed = true
func save() -> Dictionary:
	var d := super(); d.refuge = {hushed = hushed, stir = stir, quiet = quiet, path = path, target = target, circling = circling, taken = taken, owed = owed, worm = sands.worm.duplicate(), rest = sands.rest,
		finds = finds.duplicate(true), parties = parties.duplicate(true), find_at = find_at, sharing = sharing, prey = prey, owed_out = owed_out, taken_out = taken_out, abroad = abroad.duplicate(true), standing = standing.duplicate(true), folk = Folk.save(self)}; return d
## The copy a friend looks at has gone wrong as soon as one of these differs.
func mark() -> int: return hash([super(), roundi(stock), finds.size(), parties.map(func(p): return [p.id, p.n, p.state, roundi(p.load)]), sharing, prey, abroad.map(func(a): return [a.id, a.n]), roundi(bond), teeth, roundi(suits), hooks, visit.get("kind", ""), visit.get("state", -1)])
func restore(s: Dictionary) -> bool:
	people = 0; shelter = 0; if not s.has("refuge") or not super(s): return false
	var r: Dictionary = s.refuge; hushed = r.hushed; stir = r.stir; quiet = r.quiet; path = r.path.duplicate(); target = r.target; circling = r.circling; taken = r.taken; owed = r.owed; sands.worm = r.worm.duplicate(); sands.rest = r.rest; sands.wake = 1.0; sands.noise = stir
	finds.assign(r.get("finds", []).duplicate(true)); parties.assign(r.get("parties", []).duplicate(true)); find_at = r.get("find_at", tick + DAY / 3); sharing = r.get("sharing", false); prey = r.get("prey", 0); owed_out = r.get("owed_out", 0.0); taken_out = r.get("taken_out", 0); abroad.assign(r.get("abroad", []).duplicate(true)); standing = r.get("standing", {}).duplicate(true); Folk.restore(self, r.get("folk", {})); ways_to = -1; ways = PackedInt32Array()
	if not lit(): people = PARTY
	water = s.water; _count_noise(); return true
