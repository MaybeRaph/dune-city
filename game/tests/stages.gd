extends SceneTree
## Milestones: what is locked, how a stage is reached, and each step of help with the spice. Godot --headless --path game --script res://tests/stages.gd [-- save=a_copy.save]
var bad := 0
func ok(what: String, good: bool) -> void: print("  %s  %s" % ["pass" if good else "FAIL", what]); bad += int(not good)
var heights := FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array()
func world(stage := 0) -> Sim: var s := Sim.new(heights, 2048, 3072.0); s.start_camp(); s.stage = stage; return s
func copy(s: Sim) -> Sim: var q := Sim.new(heights, 2048, 3072.0); q.restore(s.save()); return q
func until(s: Sim, days: float, what: Callable) -> bool:
	for i in int(days * Sim.DAY):
		if what.call(): return true
		s.step()
	return what.call()
func put(s: Sim, piece: String) -> int:
	Town.left = {}; Town._fresh(s); Town.left.looked = {}; var at := Town.find(s, piece); var n: int = s.order({do = "place", piece = piece, at = at}); if n == 0: print("    no room for ", piece, " ", at, " ", s.plot(piece, at).why)
	return s.houses.keys().max() if n else 0
func big(stage := 5) -> Sim: # a city with roads and a spice works
	var s := world(5); Town.nerve = 0.0; Town.climbing = false; Town.plan(s)
	for d in 7: Town.grow(s, Sim.DAY)
	s.money = 300000.0; if s.yards.is_empty(): put(s, "spiceworks")
	s.sands.wake = -999.0; s.sands.rest = 99999999; s.stage = stage; return s
func _init() -> void:
	var a := {}; for x in OS.get_cmdline_user_args(): var q := x.split("="); a[q[0]] = q[1]
	print("LOCKS"); var s := world(); s.money = 200000.0
	ok("a camp has no trade", s.order({do = "zone", kind = Sim.TRADE, area = Rect2i(228, 230, 10, 10)}) == 0)
	ok("no avenue", s.order({do = "road", kind = Sim.AVENUE, a = Vector2i(224, 262), b = Vector2i(262, 262)}) == 0)
	ok("but streets", s.order({do = "road", kind = Sim.STREET, a = Vector2i(224, 262), b = Vector2i(262, 262)}) > 0)
	for p in ["cistern", "greatwell", "watchtower", "shiphall", "citadel"]: ok("no %s" % p, s.plot(p, Vector2i(236, 252)).why == "stage" and s.order({do = "place", piece = p, at = Vector2i(236, 252)}) == 0)
	ok("no thumper", s.order({do = "thump", x = 0.0, z = 800.0}) == 0)
	ok("no road beyond the city's land", s.order({do = "road", kind = Sim.STREET, a = Vector2i(224, 262), b = Vector2i(224, 340)}) == 0)
	ok("no well there either", s.plot("airwell", Vector2i(224, 345)).why == "land")
	for i in Stages.LIST.size() - 1: ok("%s has more land than %s" % [Stages.LIST[i + 1].name, Stages.LIST[i].name], Stages.LIST[i + 1].land > Stages.LIST[i].land and Stages.LIST[i + 1].people > Stages.LIST[i].people and Stages.LIST[i + 1].spice > Stages.LIST[i].spice)
	print("RISING"); s = big(0); var y: int = s.yards[0]; ok("one harvester in a camp's works", s.berths(y) <= 0 and s.order({do = "rig", yard = y}) == 0)
	s.people = Stages.LIST[1].people - 1; s.sands.hauled = 500.0; s._rise(); ok("too few people: still a camp", s.stage == 0)
	s.people = Stages.LIST[1].people; s.speed = 3; var m := s.money; s._rise(); ok("enough people, spice and a works: an outpost", s.stage == 1 and s.money == m + Stages.LIST[1].gift); ok("the game slows down for it", s.speed == 1)
	ok("a second berth opens", s.berths(y) == 1); s.people = Stages.LIST[Stages.LAST].people + 1000; s.sands.hauled = 99999.0; s._rise(); ok("without a cistern it stays one", s.stage == 1); ok("and says what is missing", s.news().any(func(n): return n[1] == "stage" and n[3].tool == "cistern"))
	put(s, "cistern"); s._rise(); ok("with one it goes on, one stage at a time", s.stage == 2)
	put(s, "greatwell"); s._rise(); ok("town", s.stage == 3); put(s, "watchtower"); s._rise(); ok("city", s.stage == 4); put(s, "shiphall"); s._rise(); ok("capital", s.stage == 5); s._rise(); ok("and no further", s.stage == 5)
	var c := copy(s); s = copy(c); y = s.yards[0]; ok("a saved city keeps its stage", c.stage == 5 and not c.ranked); for i in 900: s.step(); c.step()
	if var_to_str(s.save()) != var_to_str(c.save()): _where(s.save(), c.save(), "")
	ok("and both copies go on alike", var_to_str(s.save()) == var_to_str(c.save()))
	print("TWO SHIPS"); var d := s.sands; ok("the hall brought a second ship", d.ships.size() == 2 and d.ships[1].yard == y and d.ships[1].home != y); s.order({do = "rig", yard = y}); s.order({do = "rig", yard = y})
	ok("no second hall for the same works", s.plot("shiphall", Vector2i(200, 230)).why == "noyard"); var f: Dictionary = d.fields[0]; s.order({do = "scout", field = f.id}); until(s, 2, func(): return f.seen)
	for r in d.rigs: s.order({do = "send", field = f.id})
	ok("both carry at once", until(s, 2, func(): return d.ships.all(func(p): return p.rig > 0)))
	ok("never the same harvester", d.ships[0].rig != d.ships[1].rig); ok("two stand on the sand", until(s, 2, func(): return d.rigs.filter(func(r): return r.state == Sands.WORK).size() >= 2))
	until(s, 2, func(): return d.ships.all(func(p): return p.state == Sands.DOCKED)); var out := d.rigs.filter(func(r): return r.state == Sands.WORK)
	for r in out: s.order({do = "back", rig = r.id})
	s.step(); s.step(); ok("called together, each ship goes for its own", d.ships[0].goal != d.ships[1].goal); ok("all come home", until(s, 3, func(): return d.rigs.all(func(r): return r.state != Sands.WORK)))
	var hall: Dictionary = s.houses[d.ships[1].home]; s.order({do = "clear", area = Rect2i(hall.x, hall.z, hall.w, hall.d)}); ok("no hall, no second ship", d.ships.size() == 1); ok("nothing hangs in the air", until(s, 2, func(): return d.rigs.all(func(r): return r.state == Sands.HOME)))
	print("SPOTTERS"); for told in [true, false]:
		s = big(5); d = s.sands; if told: put(s, "watchtower")
		f = d.fields[0]; for q in d.fields: if Sands.deep(q.z) > Sands.deep(f.z): f = q
		ok("scouted and sent", until(s, 3, func(): s.order({do = "scout", field = f.id}); return f.seen) and until(s, 3, func(): return s.order({do = "send", field = f.id}) > 0)); var r: Dictionary = d.rigs.filter(func(q): return q.out or q.state == Sands.RIDE)[-1];  until(s, 2, func(): return r.state == Sands.WORK); for p in d.ships: p.near = 0
		until(s, 1, func(): return d.ship_of(r.yard).state == Sands.DOCKED); ok("it works out there", r.state == Sands.WORK); d.wake = 0.1; d.rest = 0
		until(s, 3, func(): return not d.worm.is_empty()); var t := s.tick; until(s, 0.09, func(): return r.called or r.load >= Sands.HOLD - 1.0)
		if told: ok("the tower's spotters call the ship (%.1f s after the worm stirs)" % ((s.tick - t) / 10.0), r.called and s.sands.events.any(func(e): return e.key == "spotters")); s.order({do = "stay", rig = r.id}); run(s, 40); ok("the player can overrule them", not r.called)
		else: ok("without a tower nobody does", not r.called)
	print("STANDING ORDERS"); s = big(5); d = s.sands; y = s.yards[0]; ok("not without a citadel", s.order({do = "orders", yard = y, to = 2}) == 0); put(s, "citadel"); ok("only one citadel", s.plot("citadel", Vector2i(200, 230)).why == "one"); s.order({do = "rig", yard = y})
	ok("the citadel gives them", s.order({do = "orders", yard = y, to = 1}) == 1); var before := d.hauled; ok("a scout goes out by itself", until(s, 1, func(): return not d.flyers.is_empty()))
	var far := false; for i in 6 * Sim.DAY: s.step(); far = far or d.rigs.any(func(r): return r.out and Sands.deep(r.tz) > 0.6)
	ok("spice comes in by itself (%d in six days)" % (d.hauled - before), d.hauled - before > 60.0); ok("only from the near fields", not far); s.order({do = "orders", yard = y, to = 0}); run(s, 1800); ok("and stops when told to", d.rigs.all(func(r): return r.state == Sands.HOME))
	c = copy(s); ok("orders are saved", c.houses[y].orders == 0)
	if a.has("save"):
		print("OLDER SAVE"); s = world(); ok("loads", s.restore(FileAccess.open_compressed(a.save, FileAccess.READ, FileAccess.COMPRESSION_ZSTD).get_var().city)); print("    day %d, %d people: %s, spice %d, money %d, %d works %d rigs" % [s.day(), s.people, s.rank().name, s.sands.hauled, s.money, s.yards.size(), s.sands.rigs.size()]); ok("is given its stage", s.ranked and s.stage >= 0)
		var n := s.houses.size(); var g := s.people; for i in 3 * Sim.DAY: s.step()
		ok("nothing is lost by it (%d people, then %d)" % [g, s.people], s.houses.size() >= n - 2 and s.people > g * 0.9); c = copy(s); ok("saves in the new form", c.stage == s.stage and not c.ranked)
	print("STAGES OK" if bad == 0 else "STAGES: %d FAILED" % bad); quit()
func _where(a, b, at: String) -> void:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		for k in a: _where(a[k], b.get(k), at + "/" + str(k))
	elif typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY and a.size() == b.size():
		for i in a.size(): _where(a[i], b[i], at + "/" + str(i))
	elif var_to_str(a) != var_to_str(b): print("    differs ", at, " ", str(a).left(60), " | ", str(b).left(60))
func run(s: Sim, n: int) -> void: for i in n: s.step()
