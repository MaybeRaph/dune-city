class_name Sim extends RefCounted
## The city's rules, as plain data. Nothing in here knows about models, cameras or the screen.
##
## Built for co-op from the start: every change is a command (a small Dictionary with "who" in it) passed to `order()`. Alone, your clicks take the same path
## a friend's will. Time moves in fixed steps, and all chance comes from one stored random state, so the same commands at the same steps always give the same city.
##
## The land is a square of 448 x 448 cells, 4 m each. North is -z.
const N := 448
const CELL := 4.0
const HALF := N * CELL / 2
const RATE := 10             # steps a second at normal speed
const SPEEDS := [0, 1, 3, 8]
const DAY := 600             # steps in a day: one minute at normal speed
const REACH := 12            # buildings grow within this many cells of a road
enum {NONE, HOUSING, INDUSTRY, TRADE, CAMP, WATER, SPICE, CIVIC}
const STREET := 1
const AVENUE := 2
const WIDE := [0, 2, 4]      # road widths in cells: 8 m and 16 m
const FAR := 255
## What can stand at each stage: [piece, cells along its front, cells deep, homes or jobs]. Early stages are light, later ones pack tight and rise.
const GROWS := {
	HOUSING: [
		[["tent0", 3, 2, 3], ["tent1", 3, 2, 5], ["tent2", 2, 2, 3]],
		[["house0", 3, 3, 8], ["house1", 4, 3, 10], ["house2", 4, 3, 12], ["house3", 5, 4, 14], ["house4", 5, 4, 16], ["house5", 6, 4, 18], ["house7", 4, 3, 10], ["house8", 3, 3, 9]],
		[["house6", 6, 5, 30], ["house9", 5, 5, 28], ["compound0", 7, 6, 45], ["compound1", 8, 7, 55], ["compound2", 9, 8, 70], ["compound3", 7, 5, 40], ["slab4", 9, 4, 45]],
		[["mid0", 9, 7, 130], ["mid1", 11, 8, 170], ["mid3", 10, 10, 190], ["slab0", 12, 5, 110], ["slab2", 10, 9, 160], ["mid2", 13, 10, 240]]],
	INDUSTRY: [
		[["shed0", 3, 2, 4], ["shed1", 3, 3, 5]],
		[["works0", 6, 4, 22], ["works3", 6, 6, 28]],
		[["works1", 7, 5, 45], ["works2", 10, 7, 80]]],
	TRADE: [
		[["stall0", 2, 1, 2], ["stall1", 2, 1, 2], ["stall2", 2, 2, 2], ["tent2", 2, 2, 3]],
		[["souk0", 5, 4, 18], ["souk1", 6, 5, 24]],
		[["souk2", 8, 6, 45], ["souk3", 10, 7, 70]]],
}
const AGE := [250, 800, 1500]   # steps a building must stand before it can be replaced by the next stage
const FULL := [0.25, 0.50, 0.62] # and how built-up its surroundings must be
const MOST := [1.0, 0.30, 0.10]  # and how much of them may already be of that next stage or higher: a quarter stays mostly small houses

## What players place by hand: cells along its front, cells deep, workers, water caught a day in open air, water it can hold, its price and its upkeep a day.
const WORKS := {
	airwell = {w = 6, d = 6, jobs = 4, water = 120.0, store = 30.0, cost = 500, keep = 10},
	greatwell = {w = 14, d = 11, jobs = 40, water = 1000.0, store = 250.0, cost = 3200, keep = 90},
	cistern = {w = 9, d = 7, jobs = 2, water = 0.0, store = 800.0, cost = 700, keep = 8},
	spiceworks = {w = 14, d = 12, jobs = 12, water = 0.0, store = 0.0, cost = 2000, keep = 40}, # comes with one harvester
	watchtower = {w = 6, d = 6, jobs = 10, water = 0.0, store = 0.0, cost = 6000, keep = 60},   # its spotters call in the whole field when the worm comes
	shiphall = {w = 14, d = 12, jobs = 16, water = 0.0, store = 0.0, cost = 20000, keep = 100},  # a second ship for the nearest spice works
	citadel = {w = 24, d = 20, jobs = 120, water = 0.0, store = 0.0, cost = 80000, keep = 400}, # standing orders for every fleet
}
const NAMES := {airwell = "air well", greatwell = "great well", cistern = "cistern", spiceworks = "spice works", watchtower = "watch tower", shiphall = "ship hall", citadel = "citadel"}
const PURSE := 5000.0            # money a new city starts with
const PAVE := [0, 2, 3]          # price of one cell of road, by kind
const RIG := 1200                # price of another harvester
const TAX := 1.0                 # money from every filled job a day
const GRANT := 40.0              # and what the landers pay the camp, whatever happens
const SHIPPED := 40.0            # water the landers bring each day, whatever happens
const TANK := 60.0               # what the camp itself can hold
const THIRST := [0.0, 0.0, 0.5, 0.25, 0.0, 0.0, 1.0, 0.0] # water a filled job uses a day, by kind. A person uses 1
const PULSE := 10                # people and water are worked out every so many steps
const ASIDE := 0.10             # share of the water always put aside for the store; newcomers never count on it
const LEND := 8.0                # newcomers count on barrels to last this many days
const CELLAR := 400.0            # spice a city can keep, and what every spice works adds
const DRY := 0.4                 # what the air wells still catch in a dry wind
const STORM := 0.5               # and in a sandstorm
const MIST := 50                 # how much more a well catches in the dampest air, in hundredths

var ok := PackedByteArray()      # 1 where the land can carry a building
var high := PackedFloat32Array() # ground height in the middle of each cell
var damp := PackedByteArray()    # pockets of damp air: what a well there catches on top, in hundredths
var road := PackedByteArray()    # 0, STREET or AVENUE
var linked := PackedByteArray()  # 1 where a road is joined to the landing pad
var zone := PackedByteArray()    # what the player wants here
var owner := PackedByteArray()   # who laid the road or painted the zone
var built := PackedInt32Array()  # which building stands here, 0 for none
var near := PackedByteArray()    # cells to the nearest joined road, FAR if none in reach
var way := PackedByteArray()     # which side that road is on: 0 south (+z), 1 east, 2 north, 3 west
var houses := {}                 # id -> {id, piece, x, z, w, d, q, kind, stage, homes, jobs, people, who, born, look}; water works also have open and on, spice works spice and on
var next_id := 1
var tick := 0
var speed := 1                   # index into SPEEDS
var homes := 0
var jobs := 0
var people := 0
var works := PackedInt32Array([0, 0, 0, 0, 0, 0, 0, 0]) # jobs by kind
var lived: Array[int] = []       # every building people can live in, oldest first
var wells: Array[int] = []       # every water work
var yards: Array[int] = []       # every spice works
var civics: Array[int] = []      # watch towers, ship halls, the citadel
var stage := 0                   # how far the city has come, an index into Stages.LIST
var ranked := false              # an older save has just been given its stage
var sands := Sands.new()         # the desert: spice, harvesters, the worm
var money := PURSE
var steady := 0.0                # money a day from taxes, less upkeep
var sales: Array[float] = []     # what spice brought in each pulse, over the last three days
var crew := 0.0                  # share of the spice works' jobs with someone in them
var water := TANK                # in store now
var barrels := 0.0               # water brought by freighters that doesn't fit yet. It tops up the store as that empties
var stock := 0.0                 # refined spice kept back to trade
var keep := 0                    # what happens to refined spice: 0 all sold, 1 half kept, 2 all kept
var foreign := 0.0               # how much of the stock came from other cities, which has counted for a milestone already
var got := 0                     # the last delivery that was unloaded
var gift := {air = 1.0, spice = 1.0, work = 1.0} # what this land is good and bad at, see Planet.SITES
var journal: Variant = null      # an Array while someone else follows this city: every command, with the step it came after
var holds := TANK                # how much fits
var made := SHIPPED              # caught and shipped, a day
var usual := SHIPPED             # the same without a dry wind
var used := 0.0                  # drunk and worked with, a day
var short := 0.0                 # share of what is needed that isn't there, once the store is empty
var thirsty := 0                 # steps the city has been short
var idle := 0                    # people looking for work
var staff := 1.0                 # share of ordinary jobs with someone in them
var want := [0.0, 0.0, 0.0, 0.0] # how much the city wants more of each kind, 0 to 1
var coming := 0.0                # part of a person not arrived yet
var going := 0.0
var dry_at := 9 * DAY            # the next dry wind, and how long it blows
var dry_long := DAY * 3 / 2
var storm_at := 14 * DAY         # the next sandstorm, and how long it blows
var storm_long := DAY * 4 / 5
var past: Array[int] = []        # people over the last day, for the trend shown on screen
var cut_off := 0                 # road cells that don't lead to the landing pad
var chance := RandomNumberGenerator.new()
var wanted := PackedInt32Array() # every zoned cell a building could use
var left := 0.0                  # part of a step not run yet
## What changed since the picture last looked. The picture empties these.
var added: Array[int] = []
var removed: Array[Dictionary] = []
var map_changed := true

func _init(heights: PackedFloat32Array, hn: int, hsize: float) -> void:
	for a in [ok, damp, road, linked, zone, owner, near, way]: a.resize(N * N)
	built.resize(N * N); high.resize(N * N); near.fill(FAR); chance.seed = 7; if hn == 0: return
	for j in N:
		for i in N:
			var lo := 1e9; var hi := -1e9
			for q in 9:
				var x := (i + (q % 3) * 0.5) * CELL - HALF; var z := (j + (q / 3) * 0.5) * CELL - HALF
				var h := heights[clampi(int((z / hsize + 0.5) * hn), 0, hn - 1) * hn + clampi(int((x / hsize + 0.5) * hn), 0, hn - 1)]; lo = minf(lo, h); hi = maxf(hi, h)
				if q == 4: high[j * N + i] = h
			ok[j * N + i] = 1 if hi - lo < 1.1 and lo > -4.0 and hi < 24.0 and z0(j) < 575.0 and i > 5 and j > 5 and i < N - 6 and j < N - 6 else 0
	_mist()
## Damp air gathers in pockets, in other places on every land. In whole hundredths, so every computer gets the same.
func _mist() -> void:
	var n := FastNoiseLite.new(); n.seed = 11 + int(absf(high[N * 200 + 200]) * 8.0); n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; n.fractal_type = FastNoiseLite.FRACTAL_NONE; n.frequency = 0.0042
	for j in N: for i in N: damp[j * N + i] = roundi(smoothstep(0.10, 0.62, n.get_noise_2d(i * CELL, j * CELL)) * MIST)

func z0(j: int) -> float: return j * CELL - HALF # beyond this the land is open sand, whatever its slope

# ---- commands ----
## Everything a player can do goes through here. Returns how many cells it changed; 0 means it was refused.
func order(c: Dictionary) -> int:
	if journal != null and c.get("do", "") != "speed": journal.append([tick, c.duplicate()])
	return _order(c)
func _order(c: Dictionary) -> int:
	var what: String = c.get("do", ""); var tool: String = c.get("piece", "") if what == "place" else "avenue" if what == "road" and int(c.kind) == AVENUE else "trade" if what == "zone" and int(c.kind) == TRADE else "thumper" if what == "thump" else ""
	if tool != "" and not Stages.opened(stage, tool): return 0
	match what:
		"road": return _road(c)
		"zone": return _zone(c)
		"place": return _place(c)
		"clear": return _clear(c)
		"rig": return _buy_rig(c)
		"orders": # {yard, to}: 0 none, 1 the near fields, 2 every field
			if not has("citadel") or not houses.has(int(c.yard)) or houses[int(c.yard)].kind != SPICE: return 0
			houses[int(c.yard)].orders = clampi(int(c.to), 0, 2); return 1
		"keep": keep = clampi(int(c.to), 0, 2); return 1
		"load": # {spice, water, money}: onto a freighter. All of it or nothing
			if minf(minf(c.spice, c.water), c.money) < 0.0 or c.spice > stock or c.water > water + barrels or c.money > money: return 0
			stock -= c.spice; foreign = maxf(foreign - c.spice, 0.0); money -= c.money; var more := minf(c.water, barrels); barrels -= more; water -= c.water - more; return 1
		"unload": # {n, spice, water, money, fresh}: fresh spice has not counted for anyone's milestones but its finder's
			if c.n > 0 and c.n <= got: return 0
			if c.n > 0: got = c.n
			stock += c.spice; foreign += c.spice; sands.hauled += c.fresh; money += c.money; barrels += c.water; return 1
		"outfit": # {back}: people, water and money for a refuge in the deep desert, or all of it home again
			if c.get("back", false): money += Refuge.PRICE.money; barrels += Refuge.PRICE.water; coming += Refuge.PARTY; return 1
			if can_found() != "": return 0
			money -= Refuge.PRICE.money; var pour: float = minf(Refuge.PRICE.water, barrels); barrels -= pour; water -= Refuge.PRICE.water - pour; lose(Refuge.PARTY); return 1
		"supply": # {supplies, water, people}: for a convoy from the deep desert, as can_supply says. All of it or nothing
			var g := can_supply(c); if g.supplies < c.supplies or g.water < c.water or g.people < c.people: return 0
			money -= c.supplies * Convoy.COSTS; var pour_ := minf(c.water, barrels); barrels -= pour_; water -= c.water - pour_; lose(c.people); return 1
		"send", "back", "stay", "drive", "still", "near", "beside", "decoys", "scout", "thump": return sands.act(self, c)
		"speed": speed = clampi(int(c.to), 0, SPEEDS.size() - 1); return 1
	return 0
## What this kind of place grows through, what can be placed in it, and what its stage allows.
func steps() -> Array: return Stages.LIST
func pieces() -> Dictionary: return WORKS
func opened(tool: String) -> bool: return Stages.opened(stage, tool)
func rank() -> Dictionary: return steps()[stage]
func inside(i: int, j: int) -> bool: return Vector2((i + 0.5) * CELL - HALF, (j + 0.5) * CELL - HALF).distance_to(Stages.CENTRE) <= rank().land
func inside_all(r: Rect2i) -> bool: return stage == Stages.LAST or inside(r.position.x, r.position.y) and inside(r.end.x - 1, r.position.y) and inside(r.position.x, r.end.y - 1) and inside(r.end.x - 1, r.end.y - 1)
## What still keeps this city from sending people into the deep desert, "" if nothing does.
func can_found() -> String:
	if stage < Stages.LAST or not has("citadel"): return "It takes a Capital with a working Citadel."
	if money < Refuge.PRICE.money: return "It takes %s money. You have %s." % [Builder._big(Refuge.PRICE.money), Builder._big(money)]
	return "It takes %d water. Your city has %d." % [Refuge.PRICE.water, int(water + barrels)] if water + barrels < Refuge.PRICE.water else ""
## What the city can give a convoy of what it asks for. A day's water stays behind, and no more than one in ten people goes along.
func can_supply(want: Dictionary) -> Dictionary: return {supplies = mini(want.get("supplies", 0), int(money / Convoy.COSTS)), water = clampi(want.get("water", 0), 0, maxi(int(water + barrels - used), 0)), people = mini(want.get("people", 0), people / 10)}
## Whether one of these stands and works.
func has(piece: String) -> bool: return civics.any(func(id): return houses[id].piece == piece and houses[id].on)
func built_any(piece: String) -> bool: return (wells + yards + civics).any(func(id): return houses[id].piece == piece)
## On to the next stage as soon as everything it asks for is there.
func _rise() -> void:
	if stage >= Stages.LAST: return
	var n: Dictionary = Stages.LIST[stage + 1]
	if people < n.people or sands.hauled < n.spice or not built_any(n.piece): return
	stage += 1; money += n.gift; map_changed = true
	if speed > 1: speed = 1
## The one or two straight pieces a road drag makes: the longer leg first, then the turn. Each is a Rect2i in cells.
static func road_parts(a: Vector2i, b: Vector2i, kind: int) -> Array[Rect2i]:
	var w: int = WIDE[kind]; var d := b - a; var o := -w / 2; var out: Array[Rect2i] = []
	var bend := Vector2i(b.x, a.y) if absi(d.x) >= absi(d.y) else Vector2i(a.x, b.y)
	for leg in [[a, bend], [bend, b]]:
		if leg[0] == leg[1] and not out.is_empty(): continue
		var lo := Vector2i(mini(leg[0].x, leg[1].x), mini(leg[0].y, leg[1].y)); var hi := Vector2i(maxi(leg[0].x, leg[1].x), maxi(leg[0].y, leg[1].y))
		if leg[0] == leg[1] and a != b: continue
		out.append(Rect2i(lo + Vector2i(o, o), hi - lo + Vector2i(w, w)))
	return out
## Where a road can go: flat enough land, and not through the camp or a water work. Ordinary buildings in the way are cleared.
func road_fits(r: Rect2i) -> bool:
	if r.position.x < 2 or r.position.y < 2 or r.end.x > N - 2 or r.end.y > N - 2 or not inside_all(r): return false
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var c := j * N + i
			if not ok[c] or (built[c] and houses[built[c]].kind >= CAMP): return false
	return true
## Only new or wider road costs anything.
func road_cost(parts: Array[Rect2i], kind: int) -> int:
	var n := 0; var seen := {}
	for r in parts:
		for j in range(maxi(r.position.y, 0), mini(r.end.y, N)): for i in range(maxi(r.position.x, 0), mini(r.end.x, N)): var k := j * N + i; if road[k] < kind and not seen.has(k): seen[k] = 1; n += PAVE[kind] - PAVE[road[k]]
	return n
func _road(c: Dictionary) -> int:
	var kind := clampi(int(c.kind), STREET, AVENUE); var parts := road_parts(c.a, c.b, kind); var n := 0
	for r in parts: if not road_fits(r): return 0
	var cost := road_cost(parts, kind); if cost > money: return 0
	money -= cost
	for r in parts:
		for j in range(r.position.y, r.end.y):
			for i in range(r.position.x, r.end.x):
				var k := j * N + i
				if built[k]: _remove(built[k])
				if road[k] < kind: n += 1; road[k] = kind; zone[k] = NONE; owner[k] = c.get("who", 0)
	if n: _roads_changed()
	return maxi(n, 1)
func _zone(c: Dictionary) -> int:
	var r: Rect2i = (c.area as Rect2i).intersection(Rect2i(0, 0, N, N)); var kind := clampi(int(c.kind), HOUSING, TRADE); var n := 0
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var k := j * N + i
			if not ok[k] or road[k] or zone[k] == kind or (built[k] and houses[built[k]].kind >= CAMP) or not inside(i, j): continue
			zone[k] = kind; owner[k] = c.get("who", 0); n += 1
			if built[k] and houses[built[k]].kind != kind: _remove(built[k])
	if n: _list(); map_changed = true
	return n
## Where a water work would stand if its middle were at this cell, and why it can't ("" if it can): people, slope, taken, road or money.
func plot(piece: String, at: Vector2i) -> Dictionary:
	var p: Dictionary = WORKS[piece]; var mid := clampi(at.y, 0, N - 1) * N + clampi(at.x, 0, N - 1); var q := int(way[mid]) if near[mid] != FAR else 0
	var w: int = p.w if q % 2 == 0 else p.d; var d: int = p.d if q % 2 == 0 else p.w; var r := Rect2i(at.x - w / 2, at.y - d / 2, w, d); var out := {area = r, q = q, why = "", open = 0.0}
	if r.position.x < 2 or r.position.y < 2 or r.end.x > N - 2 or r.end.y > N - 2: out.why = "slope"; return out
	var lo := 1e9; var hi := -1e9; var close := FAR
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var k := j * N + i; lo = minf(lo, high[k]); hi = maxf(hi, high[k]); close = mini(close, near[k])
			if road[k] or (built[k] and houses[built[k]].kind >= CAMP): out.why = "taken"
			elif not ok[k] and out.why == "": out.why = "slope"
	if hi - lo > 4.5 and out.why == "": out.why = "slope"
	if out.why == "" and close > 2: out.why = "road"
	if not Stages.opened(stage, piece): out.why = "stage"
	elif piece == "spiceworks" and yards.size() >= rank().yards: out.why = "enough"
	elif piece == "citadel" and built_any(piece): out.why = "one"
	elif piece == "shiphall" and not yards.any(func(y): return sands.ships.filter(func(q): return q.yard == y).size() == 1): out.why = "noyard"
	elif not inside_all(r): out.why = "land"
	elif out.why == "" and money < p.cost: out.why = "money"
	out.open = _open(r, 0) if p.water > 0.0 else 1.0; return out
## How much of its full catch a well makes here: how freely the wind reaches it (buildings near it take some, other water works twice as much), times how damp the air is.
func _open(r: Rect2i, me: int) -> float:
	var m := 10; var n := 0; var full := 0
	for j in range(maxi(r.position.y - m, 0), mini(r.end.y + m, N)):
		for i in range(maxi(r.position.x - m, 0), mini(r.end.x + m, N)):
			var b := built[j * N + i]; n += 1
			if b and b != me and not r.has_point(Vector2i(i, j)): full += 2 if houses[b].kind >= WATER else 1
	return clampf(1.0 - 1.5 * full / maxf(n - r.get_area(), 1.0), 0.15, 1.0) * wet(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2)
func wet(i: int, j: int) -> float: return 1.0 + damp[clampi(j, 0, N - 1) * N + clampi(i, 0, N - 1)] * 0.01
## The same answer for every spot at once, for the map shown while a well is being placed. It takes a moment, so it can run aside: it only reads what it is given.
## boxes: x, z, w, d and weight of every building. Each byte is the share of a full catch, 170 for all of it.
const SHARE := 170.0
## What the plan paints on the ground while a tool is held: the districts.
func painted() -> PackedByteArray: return zone
func water_job(piece: String) -> Dictionary:
	var b := PackedInt32Array(); for h: Dictionary in houses.values(): b.append_array([h.x, h.z, h.w, h.d, 2 if h.kind >= WATER else 1])
	return {w = pieces()[piece].w, d = pieces()[piece].d, boxes = b, near = near.duplicate(), way = way.duplicate(), damp = damp}
static func water_map(q: Dictionary) -> PackedByteArray:
	var out := PackedByteArray(); out.resize(N * N)
	if q.has("plain"):
		for k in N * N: out[k] = mini(int(SHARE * (1.0 + q.damp[k] * 0.01)), 255)
		return out
	var sum := PackedInt32Array(); var W := N + 1; sum.resize(W * W); var b: PackedInt32Array = q.boxes; var near_: PackedByteArray = q.near; var way_: PackedByteArray = q.way; var damp_: PackedByteArray = q.damp
	for k in range(0, b.size(), 5): # corners first, then added up twice
		var x := b[k]; var z := b[k + 1]; var x1 := x + b[k + 2]; var z1 := z + b[k + 3]; var v := b[k + 4]
		for j in range(z, z1): sum[(j + 1) * W + x + 1] += v; if x1 < N: sum[(j + 1) * W + x1 + 1] -= v
	for j in range(1, W):
		var run_ := 0; var line := 0
		for i in range(1, W): run_ += sum[j * W + i]; line += run_; sum[j * W + i] = sum[(j - 1) * W + i] + line
	var m := 10
	for turned in 2:
		var w: int = q.w if turned == 0 else q.d; var d: int = q.d if turned == 0 else q.w
		for j in range(6, N - 6):
			var z := j - d / 2; var a0 := maxi(z - m, 0) * W; var a1 := mini(z + d + m, N) * W; var b0 := maxi(z, 0) * W; var b1 := mini(z + d, N) * W; var tall := (a1 - a0) / W
			for i in range(6, N - 6):
				var c := j * N + i
				if (int(way_[c]) & 1 if near_[c] != FAR else 0) != turned: continue
				var x := i - w / 2; var x0 := maxi(x - m, 0); var x1 := mini(x + w + m, N); var y0 := maxi(x, 0); var y1 := mini(x + w, N)
				var full := sum[a1 + x1] - sum[a0 + x1] - sum[a1 + x0] + sum[a0 + x0] - (sum[b1 + y1] - sum[b0 + y1] - sum[b1 + y0] + sum[b0 + y0])
				out[c] = int(clampf(1.0 - 1.5 * full / maxf(tall * (x1 - x0) - w * d, 1.0), 0.15, 1.0) * (1.0 + damp_[c] * 0.01) * SHARE + 0.5)
	return out
func _place(c: Dictionary) -> int:
	if not WORKS.has(c.get("piece", "")): return 0
	var f := plot(c.piece, c.at); var r: Rect2i = f.area; var p: Dictionary = WORKS[c.piece]
	if f.why != "": return 0
	for j in range(r.position.y, r.end.y): for i in range(r.position.x, r.end.x): var k := j * N + i; zone[k] = NONE; owner[k] = c.get("who", 0); if built[k]: _remove(built[k])
	var id := _add(c.piece, r.position.x, r.position.y, r.size.x, r.size.y, f.q, SPICE if c.piece == "spiceworks" else CIVIC if c.piece in ["watchtower", "shiphall", "citadel"] else WATER, 9, c.get("who", 0), p.jobs); houses[id].open = f.open; houses[id].on = true; money -= p.cost
	if c.piece == "spiceworks": houses[id].spice = 0.0; sands.new_yard(self, id, c.get("who", 0)); sands.new_rig(self, id, c.get("who", 0))
	sands.match_halls(self); _list(); map_changed = true; return r.get_area()
## Another harvester for a spice works that has room.
func _buy_rig(c: Dictionary) -> int:
	var id := int(c.get("yard", 0)); if not houses.has(id) or houses[id].kind != SPICE or money < rig_price() or berths(id) <= 0: return 0
	money -= rig_price(); sands.new_rig(self, id, c.get("who", 0)); return 1
## Half price when there is none left, so losing the last one is never the end.
func rig_price() -> int: return RIG if sands.rigs.size() else RIG / 2
func berths(yard: int) -> int: return rank().berths - sands.rigs.filter(func(r): return r.yard == yard).size()
## The middle of a building, in metres.
func middle(h: Dictionary) -> Vector2: return Vector2((h.x + h.w * 0.5) * CELL - HALF, (h.z + h.d * 0.5) * CELL - HALF)
## People who don't come back.
func lose(n: int) -> void:
	var tries := 200
	while n > 0 and tries > 0 and not lived.is_empty(): tries -= 1; var h: Dictionary = houses[lived[chance.randi_range(0, lived.size() - 1)]]; if h.people > 0: h.people -= 1; people -= 1; n -= 1
## Takes away whatever is there: buildings, zones and roads. The camp stays. Half the price of water and spice works comes back.
func _clear(c: Dictionary) -> int:
	var r: Rect2i = (c.area as Rect2i).intersection(Rect2i(0, 0, N, N)); var n := 0; var roads := false
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var k := j * N + i
			if built[k]:
				if houses[built[k]].kind == CAMP: continue
				if WORKS.has(houses[built[k]].piece): money += WORKS[houses[built[k]].piece].cost * 0.5
				_remove(built[k]); n += 1
			if zone[k]: zone[k] = NONE; n += 1
			if road[k]: road[k] = 0; roads = true; n += 1
	sands.match_halls(self)
	if roads: _roads_changed()
	elif n: _list(); map_changed = true
	return n

# ---- roads ----
## Follow the roads out from the landing pad, then measure how far every cell nearby is from one of them.
func _roads_changed() -> void:
	linked.fill(0); near.fill(FAR); map_changed = true
	var go := PackedInt32Array(); var pad: Dictionary = {}
	for id in houses: if houses[id].piece == "pad": pad = houses[id]
	if not pad.is_empty():
		for j in range(pad.z - 1, pad.z + pad.d + 1):
			for i in range(pad.x - 1, pad.x + pad.w + 1):
				var k := j * N + i; if road[k] and not linked[k]: linked[k] = 1; go.append(k)
	var at := 0
	while at < go.size():
		var k := go[at]; at += 1; near[k] = 0
		for s in [1, -1, N, -N]: if road[k + s] and not linked[k + s]: linked[k + s] = 1; go.append(k + s)
	# spread outward one ring at a time; remember which side the road is on
	at = 0
	while at < go.size():
		var k := go[at]; at += 1; var d := near[k] + 1
		if d > REACH: continue
		for s in 4:
			var m: int = k + [-N, -1, N, 1][s]
			if near[m] <= d or not ok[m]: continue
			near[m] = d; way[m] = s if d == 1 else way[k]; go.append(m)
	cut_off = 0
	for k in N * N: if road[k] and not linked[k]: cut_off += 1
	for id in wells + yards + civics: houses[id].on = _joined(houses[id])
	_list()
func _joined(h: Dictionary) -> bool:
	for j in range(h.z, h.z + h.d): for i in range(h.x, h.x + h.w): if near[j * N + i] <= 2: return true
	return false
func _list() -> void:
	wanted.clear()
	for k in N * N: if zone[k] and near[k] != FAR and not road[k]: wanted.append(k)

# ---- buildings ----
func _add(piece: String, x: int, z: int, w: int, d: int, q: int, kind: int, stage: int, who: int, room := 0) -> int:
	var id := next_id; next_id += 1
	var h := {id = id, piece = piece, x = x, z = z, w = w, d = d, q = q, kind = kind, stage = stage, homes = room if kind == HOUSING or piece.begins_with("tent") and kind == CAMP else 0, jobs = 0, people = 0, who = who, born = tick, look = chance.randf()}
	if h.homes == 0: h.jobs = room
	houses[id] = h; _count(h, 1); added.append(id)
	for j in range(z, z + d): for i in range(x, x + w): built[j * N + i] = id
	return id
func _remove(id: int) -> void:
	var h: Dictionary = houses[id]; houses.erase(id); _count(h, -1); removed.append(h)
	for j in range(h.z, h.z + h.d): for i in range(h.x, h.x + h.w): built[j * N + i] = 0
## Add a building to the city's totals, or take it out.
func _count(h: Dictionary, by: int) -> void:
	homes += h.homes * by; jobs += h.jobs * by; works[h.kind] += h.jobs * by; people += h.people * by
	for l in ([lived] if h.homes else []) + ([wells] if h.kind == WATER else []) + ([yards] if h.kind == SPICE else []) + ([civics] if h.kind == CIVIC else []):
		if by > 0: l.append(h.id)
		else: l.erase(h.id)
	if h.kind == SPICE and by < 0: sands.drop_yard(h.id)
	if h.kind == CIVIC and by < 0: sands.drop_hall(h.id)
	if h.kind == WATER: holds += WORKS[h.piece].store * by; water = minf(water, holds)
## The first landing: a pad, a hall, a few tents and one stub of road.
func start_camp() -> void:
	_add("pad", 219, 230, 10, 10, 0, CAMP, 0, 0); _add("hall", 233, 233, 7, 5, 0, CAMP, 0, 0, 8)
	for t in [["tent0", 210, 231, 3, 2], ["tent1", 210, 234, 3, 2], ["tent2", 211, 237, 2, 2], ["tent0", 206, 233, 3, 2]]: var id := _add(t[0], t[1], t[2], t[3], t[4], 0, CAMP, 0, 0, 4); houses[id].people = 4; people += 4
	_road({do = "road", who = 0, kind = AVENUE, a = Vector2i(224, 242), b = Vector2i(224, 262)}); money = PURSE; sands.begin(self); _pulse()

## Can a w x d building of this stage stand with its corner here? Lower stages of the same kind are swept away; returns -1 if not, else how many neighbours it touches.
func _fits(x: int, z: int, w: int, d: int, kind: int, stage: int, who: int, steep: float) -> int:
	if x < 2 or z < 2 or x + w > N - 2 or z + d > N - 2: return -1
	var lo := 1e9; var hi := -1e9
	for j in range(z, z + d):
		for i in range(x, x + w):
			var k := j * N + i
			if zone[k] != kind or owner[k] != who: return -1
			if built[k] and houses[built[k]].stage >= stage: return -1
			lo = minf(lo, high[k]); hi = maxf(hi, high[k])
	if hi - lo > steep: return -1
	var touch := 0
	for i in range(x, x + w):
		for k in [(z - 1) * N + i, (z + d) * N + i]: touch += 2 if road[k] else 1 if built[k] else 0
	for j in range(z, z + d):
		for k in [j * N + x - 1, j * N + x + w]: touch += 2 if road[k] else 1 if built[k] else 0
	return touch
## Small stone rooms that fill leftover plots, whatever the district.
const HUTS := [["hut0", 2, 2, 4], ["hut1", 2, 2, 4], ["hut2", 3, 2, 6], ["hut3", 3, 2, 6], ["hut4", 2, 1, 2]]
## Try to build something of this stage over cell k: a few sizes, and for each the spot that packs tightest.
func _grow(k: int, stage: int) -> bool:
	var kind := zone[k]; var list: Array = GROWS[kind][stage - 1]; var n := list.size(); var a := chance.randi_range(0, n - 1)
	for t in mini(n, 3 if stage != 2 else 8): if _put(k, stage, list[(a + t) % n]): return true
	if stage != 2: return false
	a = chance.randi_range(0, 3)
	for t in 5: if _put(k, stage, HUTS[(a + t) % 5 if t < 4 else 4]): return true
	return false
func _put(k: int, stage: int, p: Array) -> bool:
	var kind := zone[k]; var q := way[k]; var cx := k % N; var cz := k / N; var best := -1; var at := Vector2i.ZERO; var turned := q; var w := 0; var d := 0
	for turn in 2: # facing the road, or sideways if only that fits
		var qq := (q + turn) % 4; var ww: int = p[1] if qq % 2 == 0 else p[2]; var dd: int = p[2] if qq % 2 == 0 else p[1]
		var spots := ww * dd; var tries := mini(spots, 12); var from := chance.randi_range(0, spots - 1)
		for t in tries:
			var s := (from + t * maxi(1, spots / tries)) % spots; var x := cx - s % ww; var z := cz - s / ww
			var f := _fits(x, z, ww, dd, kind, stage, owner[k], 1.4 if stage == 1 else 3.2)
			if f > best: best = f; at = Vector2i(x, z); turned = qq; w = ww; d = dd
		if best >= 0: break
	if best < 0: return false
	var gone := {}
	for j in range(at.y, at.y + d): for i in range(at.x, at.x + w): if built[j * N + i]: gone[built[j * N + i]] = 1
	var moved := 0
	for id in gone: moved += houses[id].people; _remove(id)
	var h: Dictionary = houses[_add(p[0], at.x, at.y, w, d, turned, kind, stage, owner[k], p[3])]; h.people = mini(moved, h.homes); people += h.people; coming += moved - h.people; return true
## Share of the land around a building that is built on or road, and the share taken by buildings of a higher stage.
func _around(h: Dictionary) -> Vector2:
	var n := 0; var full := 0; var top := 0; var m := 6
	for j in range(maxi(h.z - m, 0), mini(h.z + h.d + m, N)):
		for i in range(maxi(h.x - m, 0), mini(h.x + h.w + m, N)):
			var k := j * N + i; n += 1
			if road[k]: full += 1
			elif built[k]: full += 1; if houses[built[k]].stage > h.stage: top += 1
	return Vector2(float(full) / n, float(top) / n)
# ---- water and people ----
## One pulse: count the water, share out the work, then let people come or go.
func _pulse() -> void:
	var part := float(PULSE) / DAY; var hands := people / 2 # one in two works
	if tick >= dry_at + dry_long:
		dry_at = tick + chance.randi_range(6, 10) * DAY; dry_long = chance.randi_range(DAY, DAY * 2)
		if dry_at < storm_at + storm_long + DAY and dry_at + dry_long > storm_at - DAY: dry_at = storm_at + storm_long + DAY # never both at once
	if tick >= storm_at + storm_long:
		sands.after_storm(self); storm_at = tick + chance.randi_range(12, 20) * DAY; storm_long = chance.randi_range(DAY * 3 / 5, DAY * 6 / 5)
		if storm_at < dry_at + dry_long + DAY and storm_at + storm_long > dry_at - DAY: storm_at = dry_at + dry_long + DAY
	if not wells.is_empty(): # look at one well's surroundings each time
		var h: Dictionary = houses[wells[(tick / PULSE) % wells.size()]]; if WORKS[h.piece].water > 0.0: h.open = _open(Rect2i(h.x, h.z, h.w, h.d), h.id)
	var first := minf(1.0, float(hands) / maxf(works[WATER], 1.0)); var held := works[WATER] + works[SPICE] + works[CIVIC]; crew = clampf(float(hands - works[WATER]) / maxf(works[SPICE] + works[CIVIC], 1.0), 0.0, 1.0); staff = clampf(float(hands - held) / maxf(jobs - held, 1.0), 0.0, 1.0); idle = maxi(hands - jobs, 0) # water comes first, then spice, then everything else
	var caught := 0.0
	for id in wells: var h: Dictionary = houses[id]; if h.on: caught += WORKS[h.piece].water * h.open * first
	caught *= gift.air; usual = SHIPPED + caught + barrels / LEND; made = SHIPPED + caught * weather(); used = people + staff * (works[INDUSTRY] * THIRST[INDUSTRY] + works[TRADE] * THIRST[TRADE]) + crew * works[SPICE] * THIRST[SPICE]
	_trade(part, mini(hands, jobs))
	var pour := clampf(holds - water - (made - used) * part, 0.0, barrels); barrels -= pour; water = minf(water + (made - used) * part + pour, holds); short = 0.0
	if water <= 0.0: water = 0.0; short = clampf(1.0 - made / maxf(used, 1.0), 0.0, 1.0)
	thirsty = thirsty + PULSE if short > 0.02 else maxi(thirsty - PULSE * 3, 0)
	# who would come, and what is missing
	var open := homes - people; var spare := usual * (1.0 - ASIDE) - used; var out := float(idle) / maxf(hands, 1.0); var welcome := spare > 1.0 and thirsty == 0 and (out < 0.12 or idle < 6)
	var sway := clampf(spare / (10.0 + people * 0.05), 0.0, 1.0) # growth slows as the water runs short, instead of stopping dead
	var aim := 14.0 + people * 0.10; want[HOUSING] = clampf((aim - open) / aim, 0.0, 1.0) * sway if welcome else 0.0
	var gap := hands * 1.06 + 6.0 - jobs; var shops := minf(gap, people * 0.17 + 4.0 - works[TRADE]); var size := 6.0 + hands * 0.06
	want[INDUSTRY] = clampf(gap / size, 0.0, 1.0) * sway; want[TRADE] = clampf(shops / size, 0.0, 1.0) * sway
	if welcome: coming = minf(coming + minf(8.0 + people * 0.35, spare * 3.0) * part, open)
	elif short > 0.02: coming = 0.0
	var leave := 0.0
	if thirsty > DAY / 4: leave += people * short * 0.8
	if out > 0.22 and idle > 8: leave += people * (out - 0.22) * 0.4
	going = going + leave * part if leave > 0.0 else 0.0
	_move(int(coming)); coming -= int(coming); _move(-int(going)); going -= int(going); _rise()
	past.append(people); if past.size() > DAY / PULSE: past.pop_front()
## Taxes in, upkeep out, and spice refined and shipped with the landers. The purse never goes below nothing.
func _trade(part: float, working: int) -> void:
	steady = GRANT + working * TAX * gift.work; for id in wells + yards + civics: steady -= WORKS[houses[id].piece].keep
	var sold := 0.0
	for id in yards: # sell it, or put it by while there is room
		var h: Dictionary = houses[id]; var n := minf(h.spice, Sands.REFINE * part * crew) if h.on else 0.0; h.spice -= n; var by := minf(n * keep * 0.5, maxf(cellar() - stock, 0.0)); stock += by; sold += (n - by) * Sands.PRICE
	if keep == 0 and stock > 0.0: var n := minf(stock, Sands.REFINE * part); stock -= n; foreign = minf(foreign, stock); sold += n * Sands.PRICE
	sales.append(sold); if sales.size() > 3 * DAY / PULSE: sales.pop_front()
	money = maxf(money + steady * part + sold, 0.0)
func cellar() -> float: return CELLAR * (1 + yards.size())
## Money from spice a day, averaged over the last three days.
func spice_pay() -> float:
	var n := 0.0; for v in sales: n += v
	return n * DAY / PULSE / maxf(sales.size(), DAY / PULSE)
## Let this many people in, or out if below 0: a family or two at a time, here and there.
func _move(n: int) -> void:
	var tries := 40 + absi(n) * 6
	while n != 0 and tries > 0 and not lived.is_empty():
		tries -= 1; var h: Dictionary = houses[lived[chance.randi_range(0, lived.size() - 1)]]; var k := mini(mini(n, h.homes - h.people), 6) if n > 0 else -mini(mini(-n, h.people), 6)
		h.people += k; people += k; n -= k
	if n > 0: coming += n
func dry() -> bool: return tick >= dry_at and tick < dry_at + dry_long
func storm() -> bool: return tick >= storm_at and tick < storm_at + storm_long
## What the wind leaves of the wells' catch.
func weather() -> float: return STORM if storm() else DRY if dry() else 1.0
## The water left when this wind has blown over, if nothing else changes.
func after_wind() -> float:
	var over := storm_at + storm_long if storm() else dry_at + dry_long; return maxf(water + barrels - maxf(used - made, 0.0) * (over - tick) / DAY, 0.0) if storm() or dry() else water
static func spell(steps: int) -> String: var h := maxi(ceili(24.0 * steps / DAY), 1); return "%d hour%s" % [h, "" if h == 1 else "s"] if h < 36 else "%d days" % roundi(h / 24.0)
## People gained or lost over the last day.
func trend() -> int: return people - past[0] if not past.is_empty() else 0
## What the player should know, most urgent first: [how bad it is (2 bad, 1 soon, 0 a hint), what it is, in plain words].
func news() -> Array:
	var out := []; var lose := used - made; var days := (water + barrels) / lose if lose > 0.5 else 99.0; var desert := sands.news(self); for n in desert: if n[0] == 2: out.append(n)
	if short > 0.02: out.append([2, "thirst", "The water has run out and people are leaving. Build an air well." if thirsty > DAY / 4 else "The water has run out. People will leave soon."])
	elif days < 2.0: out.append([2, "dry", "Water for only %s more." % ("a few hours" if days < 0.5 else "a day" if days < 1.3 else "two days")])
	if storm(): out.append([1, "storm", "A sandstorm is over the city, for %s more. No ship can fly, and the wells catch half." % spell(storm_at + storm_long - tick)])
	elif storm_at - tick < DAY and storm_at > tick: var some := sands.rigs.any(func(r): return r.state == Sands.WORK and not r.called); out.append([1, "front", "A sandstorm comes in from the desert in %s. No ship can fly in it%s" % [spell(storm_at - tick), ", and a harvester left outside may be buried." if some else "."], {all = some}])
	if dry(): out.append([1, "wind", "A dry wind is blowing, for %s more. Air wells catch less than half. %s" % [spell(dry_at + dry_long - tick), "Your store will last." if after_wind() > 0.0 else "Your store will run dry before it ends."]])
	elif dry_at - tick < DAY and dry_at > tick and wells.size(): out.append([1, "wind", "A dry wind comes in %s. Full cisterns will carry you through it." % spell(dry_at - tick)])
	if cut_off > 0: out.append([1, "cut", "A road isn't joined to the landing pad, so nothing grows along it. It shows red while you hold a tool."])
	if wells.any(func(id): return not houses[id].on): out.append([1, "lost", "A water work has lost its road and stands still."])
	if wells.any(func(id): return not houses[id].on) == false and yards.any(func(id): return not houses[id].on): out.append([1, "lost", "A spice works has lost its road and stands still."])
	if civics.any(func(id): return not houses[id].on): out.append([1, "lost", "A watch tower, ship hall or citadel has lost its road and stands still."])
	if works[WATER] > people / 2: out.append([1, "hands", "There aren't enough workers for the water works."])
	elif works[SPICE] and crew < 0.6: out.append([1, "hands", "The spice works is short of workers, so harvesters gather slowly. More people will help."])
	if money < 150.0 and steady + spice_pay() < 200.0: out.append([1, "broke", "The money is nearly gone. " + ("Send a harvester out for spice." if yards.size() else "Taxes bring in %d a day." % maxf(steady, 0.0))])
	if yards.is_empty() and people >= 20 and money >= WORKS.spiceworks.cost: out.append([1, "spice", "Spice pays for a growing city. Build a spice works beside a road.", {tool = "spiceworks"}])
	if used > usual * (1.0 - ASIDE) - 1.0 and short <= 0.02: out.append([1, "spare", "There is no water to spare, so nobody new is coming. Build an air well."])
	if idle >= 6 and idle > people * 0.06: out.append([1, "work", "%d people have no work, so newcomers stay away. Paint industry or trade beside a road." % idle])
	if stage < Stages.LAST: # one thing left before the next stage
		var n: Dictionary = Stages.LIST[stage + 1]
		if people >= n.people and sands.hauled >= n.spice: out.append([1, "stage", "Your city could be a%s %s: it only needs a %s." % ["n" if n.name[0] in "AO" else "", n.name, NAMES[n.piece]], {tool = n.piece}])
	if homes - people < 2 + people / 50 and want[HOUSING] > 0.3: out.append([0, "homes", "People want to move in. Paint housing beside a road." if wanted.size() else "Draw a road from the landing pad, then paint housing beside it."])
	for n in desert: if n[0] < 2: out.append(n)
	out.sort_custom(func(a, b): return a[0] > b[0] or a[0] == b[0] and _rank(a[1]) < _rank(b[1])); return out
## Among equally pressing messages, news from the desert that will soon pass goes first.
static func _rank(key: String) -> int: return ["strike", "worm", "tremor", "eaten", "thirst", "dry", "cut", "wind", "wary", "lured", "spare", "work", "waiting"].find(key) if key in ["strike", "worm", "tremor", "eaten", "thirst", "dry", "cut", "wind", "wary", "lured", "spare", "work", "waiting"] else 20
## One step of time.
func step() -> void:
	tick += 1
	if tick % PULSE == 0: _pulse()
	sands.step(self)
	if tick % 4 or wanted.is_empty(): return
	for t in 2 + wanted.size() / 900: # the bigger the district, the more goes on in it
		var k := wanted[chance.randi_range(0, wanted.size() - 1)]
		if not built[k]:
			if chance.randf() >= want[zone[k]]: continue
			if chance.randf() < 0.06 * near[k]: continue # the roadside fills first
			var stage := 1
			for s in [-6, 6, -6 * N, 6 * N]: # gaps inside an established quarter fill with what already stands there
				var m: int = k + s; if m > 0 and m < N * N and built[m] and houses[built[m]].kind == zone[k]: stage = maxi(stage, mini(houses[built[m]].stage, 2))
			stage = mini(stage, rank().grow)
			if not _grow(k, stage) and stage > 1: _grow(k, 1)
		else:
			var h: Dictionary = houses[built[k]]
			if h.kind < CAMP and want[h.kind] <= 0.0 and tick - h.born > DAY * 3 and (h.people == 0 if h.kind == HOUSING else staff < 0.6) and chance.randf() < 0.25: _remove(h.id); continue # empty for days: the sand takes it back
			if h.kind >= CAMP or chance.randf() >= want[h.kind] or (h.kind == HOUSING and h.people < h.homes * 0.7) or h.stage >= mini(GROWS[h.kind].size(), rank().grow) or tick - h.born < AGE[h.stage - 1] or chance.randf() < 0.5: continue
			var a := _around(h); if a.x > FULL[h.stage - 1] and a.y <= MOST[h.stage - 1]: _grow(k, h.stage + 1)
## Run as many steps as this much real time calls for, but never so many that the picture stutters.
func run(dt: float) -> void:
	left = minf(left + dt * RATE * SPEEDS[speed], 6.0)
	while left >= 1.0: left -= 1.0; step()
func day() -> int: return tick / DAY + 1

# ---- saving ----
const VERSION := 5
func save() -> Dictionary:
	return {version = VERSION, tick = tick, speed = speed, next_id = next_id, seed = chance.seed, state = chance.state, road = road, zone = zone, owner = owner, houses = houses.values(), water = water, thirsty = thirsty, coming = coming, going = going, want = want.duplicate(), staff = staff, dry_at = dry_at, dry_long = dry_long, storm_at = storm_at, storm_long = storm_long, money = money, sales = sales.duplicate(), crew = crew, sands = sands.save(), stage = stage, trade = {barrels = barrels, stock = stock, keep = keep, foreign = foreign, got = got, gift = gift.duplicate()}}
func restore(s: Dictionary) -> bool:
	if not s.get("version", 0) in [1, 2, 3, 4, VERSION] or s.get("road", PackedByteArray()).size() != N * N or s.get("zone", PackedByteArray()).size() != N * N or s.get("owner", PackedByteArray()).size() != N * N: return false
	for id in houses.keys(): _remove(id)
	sands = Sands.new(); sales.clear(); built.fill(0); tick = s.tick; speed = s.speed; road = s.road.duplicate(); zone = s.zone.duplicate(); owner = s.owner.duplicate()
	for h: Dictionary in s.houses:
		h = h.duplicate()
		if s.version == 1: # from before water and people: the camp gets its settlers, and homes fill as far as the shipped water goes
			if h.kind == CAMP: h.homes = 4 if h.piece.begins_with("tent") else 0; h.jobs = 8 if h.piece == "hall" else 0
			h.people = clampi(int(SHIPPED) - people, 0, mini(h.homes, 4)); h.born = tick
		houses[h.id] = h; _count(h, 1); added.append(h.id)
		for j in range(h.z, h.z + h.d): for i in range(h.x, h.x + h.w): built[j * N + i] = h.id
	next_id = s.next_id; chance.seed = s.seed; chance.state = s.state
	if s.version >= 2: water = s.water; thirsty = s.thirsty; coming = s.coming; going = s.going; want = s.want.duplicate(); staff = s.staff; dry_at = s.dry_at; dry_long = s.dry_long
	else: water = holds; dry_at = tick + 9 * DAY
	if s.version >= 3: money = s.money; sales.assign(s.sales); crew = s.crew; sands.restore(self, s.sands)
	else: money = PURSE + people * 10.0; sands.begin(self) # from before spice: a full purse, and the desert wakes
	stage = 0; ranked = s.version < 5
	if s.version >= 5: stage = s.stage
	else: # from before milestones: it starts at the stage its people and buildings have earned, with the spice that asks for
		while stage < Stages.LAST - 1 and people >= Stages.LIST[stage + 1].people and built_any(Stages.LIST[stage + 1].piece): stage += 1
		sands.hauled = maxf(sands.hauled, Stages.LIST[stage].spice)
	storm_at = s.get("storm_at", maxi(tick, dry_at + dry_long) + 3 * DAY); storm_long = s.get("storm_long", DAY * 4 / 5) # older cities get their first storm a few days on
	var t: Dictionary = s.get("trade", {}); barrels = t.get("barrels", 0.0); stock = t.get("stock", 0.0); keep = t.get("keep", 0); foreign = t.get("foreign", 0.0); got = t.get("got", 0); gift = t.get("gift", {air = 1.0, spice = 1.0, work = 1.0}).duplicate()
	past.clear(); _roads_changed(); return true
## An empty one of the same sort: a city, or a refuge (Refuge).
func bare() -> Sim: return Sim.new(PackedFloat32Array(), 0, 0.0)
## A city on the same land, without measuring the land again.
static func like(o: Sim) -> Sim: var s := o.bare(); s.ok = o.ok.duplicate(); s.high = o.high.duplicate(); s.damp = o.damp.duplicate(); return s
## A few numbers that tell two copies of a city apart as soon as they differ.
func mark() -> int: return hash([tick, chance.state, next_id, people, roundi(money), sands.next_id])
## Run as the copy of a city that someone else plays: their commands at their steps, and never ahead of them.
func follow(dt: float, upto: int, orders: Array) -> bool: # false: this copy has gone wrong
	left = minf(left + dt * RATE * maxi(SPEEDS[speed], 1) * (1.0 + clampf((upto - tick - (4 if speed else 0)) * 0.1, -0.5, 4.0)), 8.0); var sound := true
	while true:
		while not orders.is_empty() and orders[0][0] <= tick:
			var o: Array = orders.pop_front(); if o[1] is int: sound = sound and (o[0] < tick or o[1] == mark())
			else: _order(o[1])
		if left < 1.0 or tick >= upto: break
		left -= 1.0; step()
	if tick >= upto: left = minf(left, 1.0)
	return sound
