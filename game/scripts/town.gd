class_name Town
## A town laid out like a patient player would, for tests and pictures.
const SMALL := [Vector2i(196, 342), Vector2i(210, 342), Vector2i(238, 342), Vector2i(252, 342), Vector2i(270, 342), Vector2i(180, 342)]
const GREAT := [Vector2i(162, 345), Vector2i(288, 345), Vector2i(149, 331), Vector2i(301, 331), Vector2i(136, 345), Vector2i(314, 345), Vector2i(90, 255), Vector2i(123, 331), Vector2i(327, 331), Vector2i(116, 269), Vector2i(110, 345), Vector2i(340, 345)]
const TANKS := [Vector2i(204, 333), Vector2i(244, 333), Vector2i(174, 333)]
const YARDS := [Vector2i(246, 254), Vector2i(224, 346), Vector2i(292, 300)]
static var left := {}; static var nerve := 4.0 # seconds before the player reacts to the worm; below 0 they never do
## For a city that starts as a camp and has to earn its land: short streets first.
const FIRST := [[1, 224, 262, 224, 292], [1, 224, 262, 188, 262], [1, 224, 262, 262, 262], [1, 188, 262, 188, 292], [1, 262, 262, 262, 292], [1, 188, 292, 262, 292]]
const FIRST_ZONES := [[1, 190, 264, 33, 27], [2, 264, 256, 16, 38], [1, 227, 264, 16, 27], [3, 244, 264, 17, 27], [2, 176, 264, 11, 30]]
const WELLS := [Vector2i(214, 257), Vector2i(204, 257), Vector2i(194, 257), Vector2i(234, 257)]
const ROADS := [[2, 224, 262, 224, 338], [1, 224, 262, 150, 262], [1, 224, 262, 300, 262], [1, 224, 296, 150, 296], [1, 150, 262, 150, 296], [1, 300, 262, 300, 296], [1, 186, 262, 186, 338], [1, 262, 262, 262, 338], [1, 186, 328, 262, 328], [1, 224, 338, 104, 338], [1, 224, 338, 346, 338], [1, 150, 262, 84, 262]]
const ZONES := [[1, 152, 248, 70, 14], [1, 151, 264, 34, 31], [1, 188, 264, 33, 31], [3, 227, 264, 34, 31], [2, 264, 264, 35, 31], [1, 188, 298, 33, 29], [1, 227, 298, 34, 29], [2, 264, 298, 36, 12], [1, 152, 298, 33, 12]]
## What a big city still paints on the way to capital, when its first plan is full (tests/climb.gd).
const MORE := [[1, 86, 248, 63, 13], [1, 86, 264, 63, 13], [1, 264, 312, 36, 25], [1, 152, 312, 33, 25], [1, 106, 324, 78, 13]]
## The first streets and districts. The rest follow as money allows, each district once a road runs beside it.
static func plan(sim: Sim) -> void:
	_fresh(sim); for i in 4 if sim.stage == Stages.LAST else 3: _road(sim)
static func _fresh(sim: Sim) -> void:
	if left.get("sim") != sim:
		left = {sim = sim, small = SMALL.duplicate(), great = GREAT.duplicate(), tanks = TANKS.duplicate(), yards = YARDS.duplicate(), roads = ROADS.duplicate(), zones = ZONES.duplicate(), stage = sim.stage, looked = {}}
		if sim.stage < Stages.LAST: left.roads = FIRST + left.roads; left.zones = FIRST_ZONES + left.zones; left.small = WELLS + left.small
	if left.stage != sim.stage: left.stage = sim.stage; left.zones = FIRST_ZONES + ZONES + (MORE if climbing and sim.stage >= 4 else []); left.looked = {}; _paint(sim) # more land: paint the districts out to the new edge
## The next road, if the city's land already reaches that far.
static func _reaches(sim: Sim) -> bool:
	for i in left.roads.size(): if _within(sim, left.roads[i]): left.roads.push_front(left.roads.pop_at(i)); return true
	return false
static func _within(sim: Sim, r: Array) -> bool:
	return Sim.road_parts(Vector2i(r[1], r[2]), Vector2i(r[3], r[4]), r[0]).all(func(q): return sim.inside_all(q)) and (r[0] == Sim.STREET or Stages.opened(sim.stage, "avenue"))
## A place for this anywhere beside a road, as close to the middle as can be, on as few buildings as possible. (-1, -1) if there is none.
static func find(sim: Sim, piece: String) -> Vector2i:
	if left.looked.get(piece, -1) > sim.tick: return Vector2i(-1, -1)
	var best := Vector2i(-1, -1); var low := 1e9; var p: Dictionary = Sim.WORKS[piece]; var need := (mini(p.w, p.d) + 1) / 2
	for j in range(150, 372, 3):
		for i in range(70, 380, 3):
			var n: int = sim.near[j * Sim.N + i]; if n > need + 3 or n < need - 1: continue
			var f := sim.plot(piece, Vector2i(i, j)); if f.why != "": continue
			var over := 0; var r: Rect2i = f.area
			for y in range(r.position.y, r.end.y, 2): for x in range(r.position.x, r.end.x, 2): var b: int = sim.built[y * Sim.N + x]; if b: over += sim.houses[b].stage
			var v: float = Vector2(i - 224, j - 262).length() + over * 6.0 - f.open * 60.0
			if v < low: low = v; best = Vector2i(i, j)
	if best.x < 0: left.looked[piece] = sim.tick + 900
	return best
static func _road(sim: Sim) -> void:
	var r: Array = left.roads.pop_front(); _do(sim, {do = "road", kind = r[0], a = Vector2i(r[1], r[2]), b = Vector2i(r[3], r[4])})
	_paint(sim)
static func _paint(sim: Sim) -> void:
	for z in left.zones.duplicate(): if (z[0] != Sim.TRADE or Stages.opened(sim.stage, "trade")) and ( sim.near[int(z[2] + z[4] / 2) * Sim.N + int(z[1] + z[3] / 2)] != Sim.FAR or sim.near[int(z[2] + 1) * Sim.N + int(z[1] + z[3] / 2)] != Sim.FAR): left.zones.erase(z); sim.order({do = "zone", kind = z[0], area = Rect2i(z[1], z[2], z[3], z[4])})
## Run it, adding water whenever it runs short.
static func grow(sim: Sim, ticks: int) -> void:
	for i in ticks:
		sim.step(); if sim.tick % 5 == 0: spice(sim)
		if sim.tick % 100 == 0: water(sim)
## Spice, played like someone watching. `most` is how many harvesters they put out at once.
static var most := 2
static var how := "smart"                 # what they do then: "back" the ship, "still" lie still, "thump" a thumper
static var eyes := true                  # whether they scout first
static func spice(sim: Sim) -> void:
	spice_only(sim)
	if sim.tick % 50 == 0: _buy(sim)
static func spice_only(sim: Sim) -> void:
	var d := sim.sands
	if d.worm.get("state", "") == "hunt" and nerve >= 0.0 and d.worm.t >= nerve * 10.0 and d.worm.t < nerve * 10.0 + 5.0: _alarm(sim)
	for r in d.rigs: if r.state == Sands.WORK and not r.called and not r.still and (sim.tick + r.id * 7) % 40 < 5: steer(sim, r)
	if d.worm.is_empty(): for r in d.rigs: if r.still: sim.order({do = "still", rig = r.id, on = false})
	if sim.tick % 50 == 0: sorties(sim, d.fields)
static func _alarm(sim: Sim) -> void:
	var d := sim.sands
	if how == "smart": # the hunted one gets the ship if there is time, a thumper if not, and lies still when that is too late as well. The others lie still
		var r := d.rig(d.worm.rig)
		if r.is_empty(): return
		var time := d.worm_in(r); var safe := d.lift_in(sim, r) < time - 1.0; var far := 1e9; var away := Vector2(d.worm.x - r.x, d.worm.z - r.z).normalized().rotated(0.7) * 330.0; var to := Vector2(clampf(r.x + away.x, -700, 660), clampf(r.z + away.y, 560, 1440))
		for w in d.flyers: far = minf(far, Vector2(w.x, w.z).distance_to(to) / Sands.WING / Sim.RATE)
		var beat := not safe and far < time * 0.6 and sim.order({do = "thump", x = to.x, z = to.y}) > 0
		sim.order({do = "back", rig = r.id})
		if not safe and not beat: sim.order({do = "still", rig = r.id, on = true})
		for q in d.rigs: if q.id != r.id and q.state == Sands.WORK and not beat: sim.order({do = "still", rig = q.id, on = true})
		return
	if how == "thump": var r := d.rig(d.worm.rig); if not r.is_empty(): var away := Vector2(d.worm.x - r.x, d.worm.z - r.z).normalized().rotated(0.7) * 330.0; sim.order({do = "thump", x = clampf(r.x + away.x, -700, 660), z = clampf(r.z + away.y, 560, 1440)})
	for r in d.rigs: if r.state == Sands.WORK: if how == "still": sim.order({do = "still", rig = r.id, on = true})
	if how != "still": sim.order({do = "back", rig = 0})
## Send out what waits: to the richest field that isn't too far, onto the best spot in it.
static func sorties(sim: Sim, fields: Array) -> void:
	var d := sim.sands
	if d.rigs.filter(func(r): return r.out or r.state == Sands.WORK).size() >= most or not d.worm.is_empty() or sim.tick < d.rest - 600 * 5: return
	var r := d.free_rig(sim, 0)
	if r.is_empty(): return
	var best := {}; var top := -1.0
	for f in fields:
		var busy := d.rigs.filter(func(q): return q.field == f.id).size(); var v: float = f.left / (1.0 + busy * 1.5) * (1.3 - Sands.deep(f.z) * 0.6)
		if v > top: top = v; best = f
	if best.is_empty(): return
	if eyes and not best.seen: if not d.flyers.any(func(w): return w.field == best.id and w.state in [Sands.GOING, Sands.LOOKING]): sim.order({do = "scout", field = best.id})
	if eyes and not best.seen: return
	if eyes and not d.watched(best.x, best.z) and not d.flyers.any(func(w): return w.field == best.id): sim.order({do = "scout", field = best.id})
	var at := Vector2(best.x, best.z); var rich := -1.0
	for i in 60: # what they can see from above: the veins only when a scout has been there
		var p: Vector2 = at + Vector2.from_angle(i * 2.4) * best.r * sqrt(i / 60.0) * 0.8; var v: float = d.under(p.x, p.y) if best.seen else float((i * 37 + sim.tick / 50) % 61)
		if v > rich and not d.rigs.any(func(q): return q.id != r.id and (q.out and Vector2(q.tx, q.tz).distance_to(p) < 56.0 or q.state == Sands.WORK and Vector2(q.x, q.z).distance_to(p) < 56.0)): rich = v; at = p
	sim.order({do = "send", x = at.x, z = at.y}); sim.order({do = "near", rig = r.id, on = true})
## Follow the vein: look a little way round the harvester and head for the richest stretch.
static func steer(sim: Sim, r: Dictionary) -> void:
	var d := sim.sands; var here := Vector2(r.x, r.z); var best := Vector2.ZERO; var top := 0.0; var f := d.field_at(r.x, r.z)
	if not f.is_empty() and not f.seen: return
	for ring in [18.0, 34.0, 60.0, 100.0]:
		for i in 14:
			var to: Vector2 = here + Vector2.from_angle(r.dir + i * TAU / 14) * ring; var turn := absf(wrapf(i * TAU / 14, -PI, PI)); var v: float = d.under(to.x, to.y) / (1.0 + turn * 0.25) / (1.0 + ring * 0.012)
			if v > top: top = v; best = to
	if top > 0.0: sim.order({do = "drive", rig = r.id, x = best.x, z = best.y})
static func _buy(sim: Sim) -> void:
	var d := sim.sands
	_fresh(sim)
	if not left.roads.is_empty() and sim.tick % 200 == 0 and _reaches(sim): var r: Array = left.roads[0]; if sim.money > sim.road_cost(Sim.road_parts(Vector2i(r[1], r[2]), Vector2i(r[3], r[4]), r[0]), r[0]) + (700 if sim.yards.size() else 2100): _road(sim)
	if sim.people > 22 and sim.yards.size() * 900 <= sim.people and sim.yards.size() < sim.rank().yards and sim.money > 2100.0 and _can(sim, "spiceworks", left.yards) >= 0: _do(sim, {do = "place", piece = "spiceworks", at = left.yards.pop_at(_can(sim, "spiceworks", left.yards))})
	elif sim.money > 2600.0 and d.rigs.size() * 250 < sim.people + 200: for y in sim.yards: if sim.berths(y) > 0: sim.order({do = "rig", yard = y}); break
	if sim.tick % 100 or left.stage == Stages.LAST and not climbing: return
	for piece in ["cistern", "watchtower", "shiphall", "citadel"]: # what the next stage asks for, and what this one opened
		if Stages.opened(sim.stage, piece) and not sim.built_any(piece) and sim.money > Sim.WORKS[piece].cost + 400.0: var at := find(sim, piece); if at.x >= 0: _do(sim, {do = "place", piece = piece, at = at}); return
	if Stages.opened(sim.stage, "spiceworks") and sim.yards.size() < mini(sim.rank().yards, 4) and sim.people > 700 * sim.yards.size() and sim.money > 4000.0: var at := find(sim, "spiceworks"); if at.x >= 0: _do(sim, {do = "place", piece = "spiceworks", at = at})
	if orders and sim.has("citadel"): for y in sim.yards: if sim.houses[y].get("orders", 0) != orders: sim.order({do = "orders", yard = y, to = orders})
static var climbing := false             # the city started as a camp and keeps earning its stages
static var orders := 0                   # what the citadel's standing order is, 0 for none
static func water(sim: Sim) -> void:
	_fresh(sim)
	var big: bool = Stages.opened(sim.stage, "greatwell") and sim.people >= 300
	if sim.usual * 0.9 - sim.used > 60.0 + sim.people * 0.1 and (sim.stage != 2 or sim.built_any("greatwell")): return
	if big and sim.money < Sim.WORKS.greatwell.cost + 300 or sim.money < 550.0: return
	if big and _can(sim, "greatwell", left.great) >= 0:
		_do(sim, {do = "place", piece = "greatwell", at = left.great.pop_at(_can(sim, "greatwell", left.great))})
		if left.great.size() % 4 == 3 and Stages.opened(sim.stage, "cistern") and _can(sim, "cistern", left.tanks) >= 0: _do(sim, {do = "place", piece = "cistern", at = left.tanks.pop_at(_can(sim, "cistern", left.tanks))})
	elif _can(sim, "airwell", left.small) >= 0: _do(sim, {do = "place", piece = "airwell", at = left.small.pop_at(_can(sim, "airwell", left.small))})
	else: var piece := "greatwell" if big else "airwell"; var at := find(sim, piece); if at.x >= 0: _do(sim, {do = "place", piece = piece, at = at})
## The first of these spots that can take it now, or -1.
static func _can(sim: Sim, piece: String, spots: Array) -> int:
	for i in spots.size(): if sim.plot(piece, spots[i]).why == "": return i
	return -1
static func _do(sim: Sim, c: Dictionary) -> void: if sim.order(c) == 0: print("REFUSED ", c, sim.plot(c.piece, c.at) if c.has("piece") else "")
