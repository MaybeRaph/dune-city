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
## Ships that wait outside beside the harvesters: told to one by one, or by the wish that they always do.
func _outside() -> void:
	print("SHIPS THAT WAIT OUTSIDE"); var s := big(5); var d := s.sands; var y: int = s.yards[0]; put(s, "shiphall"); for i in 2: s.order({do = "rig", yard = y})
	d.next_field = 1 << 40; var f: Dictionary = d.fields[0]; s.order({do = "scout", field = f.id}); until(s, 2, func(): return f.seen); ok("one works, two ships, three harvesters", d.ships.size() == 2 and d.rigs.size() == 3)
	var own: Dictionary = d.ships[0]; var hall: Dictionary = d.ships[1]
	var working := func() -> Array: return d.rigs.filter(func(r): return r.state == Sands.WORK)
	var beside := func(r: Dictionary) -> bool:
		var p := d.minder(r); return not p.is_empty() and p.state == Sands.AIR and p.rig == 0 and Vector2(p.x - r.x, p.z - r.z).length() < 60.0
	var wait := func(days: float, yes: Callable) -> bool: # they never fill up meanwhile, so nobody calls by itself
		return until(s, days, func() -> bool:
			for r in d.rigs: r.load = 0.0; r.worth = 0.0; r.dry = 0
			f.left = f.full; return yes.call())
	var send := func(n: int) -> bool:
		for i in n: s.order({do = "send", field = f.id})
		return wait.call(3, func(): return d.rigs.all(func(r): return not r.out and r.state != Sands.RIDE))
	var docked := func() -> bool: return d.ships.all(func(p): return p.state == Sands.DOCKED)
	var home := func() -> bool: s.order({do = "back"}); return wait.call(4, func(): return working.call().is_empty() and docked.call())
	home.call(); send.call(2); var two: Array = working.call(); for r in two: s.order({do = "near", rig = r.id, on = true})
	ok("each of two can have a ship beside it", own.near != hall.near and wait.call(1, func(): return two.all(beside)))
	var with_hall := d.rig(hall.near); s.order({do = "back", rig = with_hall.id}); s.step(); s.step(); ok("when it calls, the ship beside it takes it and the other stays", hall.goal == with_hall.id and own.goal == 0); ok("it gets home", wait.call(2, func(): return with_hall.state == Sands.HOME)); ok("and all others too", home.call())
	var third: Dictionary = d.rigs.filter(func(r): return not r in two)[0]; for r in d.rigs: r.out = false
	for r in [third, two[0]]: r.field = f.id; r.tx = f.x + (40.0 if r == third else -40.0); r.tz = f.z; r.out = true; d.order_no += 1; r.turn = d.order_no
	for p in d.ships: p.near = 0
	own.near = two[1].id; own.own = true; hall.near = 999999; hall.own = true; wait.call(3, func(): return working.call().size() == 2); for r in working.call(): s.order({do = "near", rig = r.id, on = true})
	ok("a ship is free again once its harvester is home or lost", own.near != hall.near and working.call().all(func(r): return not d.minder(r).is_empty())); home.call()
	print("  the wish that they always do"); s.order({do = "beside", on = false}); for p in d.ships: p.near = 0; p.own = false
	send.call(1); ok("without it they go home", not d.stays(s) and wait.call(2, docked)); ok("it can be set", s.order({do = "beside", on = true}) == 1 and d.stays(s))
	ok("a ship goes out to the one that is there already, the other stays home", wait.call(1, func(): return working.call().all(beside)) and d.ships.filter(func(p): return p.state == Sands.DOCKED).size() == 1); home.call()
	send.call(2); ok("two set down, a ship beside each, without another order", wait.call(1, func(): return working.call().all(beside)) and own.near != hall.near); var again := copy(s); ok("a saved city keeps it", again.sands.stays(again))
	s.order({do = "send", field = f.id}); var alone := [0]; ok("one ship fetches the third, the other stays out", wait.call(3, func(): alone[0] = maxi(alone[0], d.ships.filter(func(p): return p.state != Sands.AIR or p.rig > 0 or not beside.call(d.rig(p.near)) if p.near > 0 else true).size()); return working.call().size() == 3) and alone[0] == 1)
	ok("then both are beside one again", wait.call(1, func(): return working.call().filter(beside).size() == 2)); var one := d.rig(own.near); s.order({do = "near", rig = one.id, on = false}); ok("one ship can still be sent home", wait.call(2, func(): return own.state == Sands.DOCKED) and hall.state == Sands.AIR)
	s.order({do = "beside", on = false}); ok("switched off, they all go home", wait.call(2, docked)); home.call()
	print("  another works' ship"); var y2 := put(s, "spiceworks"); ok("a second works", y2 > 0 and d.ships.size() == 3); var other: Dictionary = d.ship_of(y2); var guest: Dictionary = d.rigs.filter(func(r): return r.yard == y2)[0]
	for r in d.rigs: if r != guest: r.field = f.id; r.tx = f.x + (r.id % 3 - 1) * 60.0; r.tz = f.z + (r.id % 2) * 60.0; r.out = true; d.order_no += 1; r.turn = d.order_no
	s.order({do = "beside", on = true}); wait.call(3, func(): return working.call().size() == 3); ok("three out, all three ships beside one", wait.call(1, func(): return working.call().all(beside)))
	var far := d.rig(other.near); s.order({do = "back", rig = far.id}); s.step(); s.step(); ok("the other works' ship lifts it too", other.goal == far.id); var had: float = s.houses[y].spice; until(s, 0.05, func(): return other.state == Sands.HOOK); far.load = 100.0; far.worth = 100.0
	ok("and its spice goes to its own works", until(s, 2, func(): return far.state == Sands.HOME) and s.houses[y].spice > had + 50.0 and s.houses[y2].spice < 1.0)
	s.order({do = "send", field = f.id}); guest.field = f.id; guest.tx = f.x; guest.tz = f.z - 50.0; guest.out = true; ok("its own harvester still gets out", wait.call(3, func(): return guest.state == Sands.WORK)); s.order({do = "clear", area = Rect2i(s.houses[y2].x, s.houses[y2].z, s.houses[y2].w, s.houses[y2].d)}); ok("a works torn down leaves nothing behind", home.call() and d.ships.size() == 2)
## The spotters clear the whole field the worm goes for, and leave the other fields alone.
func _field() -> void:
	print("A WHOLE FIELD"); var s := big(5); var d := s.sands; put(s, "watchtower"); for i in 2: s.order({do = "rig", yard = s.yards[0]})
	d.next_field = 1 << 40; s.order({do = "back"}); until(s, 4, func(): return d.rigs.all(func(r): return r.state == Sands.HOME and not r.out)); var f: Dictionary = d.fields.reduce(func(a, b): return b if b.z > a.z else a); var g: Dictionary = d.fields.reduce(func(a, b): return b if b.z < a.z else a)
	var set_down := func(r: Dictionary, on: Dictionary, x: float) -> void: r.state = Sands.WORK; r.field = on.id; r.x = on.x + x; r.z = on.z; r.load = 0.0; r.dry = 0; r.called = false; r.still = false; r.out = false
	var a: Dictionary = d.rigs[0]; var b: Dictionary = d.rigs[1]; var c: Dictionary = d.rigs[2]; for q in [[a, f, -35.0], [b, f, 35.0], [c, g, 0.0]]: set_down.call(q[0], q[1], q[2])
	for p in d.ships: p.near = 0
	d.worm = {}; d.wake = 0.1; d.rest = 0; d.noise = 5.0; ok("the worm goes for the deep field", until(s, 1, func(): return not d.worm.is_empty()) and d.worm.rig in [a.id, b.id]); d.worm.shy = false; d.worm.speed = 0.0; d.worm.top = 0.0; d.worm.x = f.x; d.worm.z = f.z + 900.0
	ok("nobody is called before the spotters see it", not a.called and not b.called); until(s, 0.09, func(): return a.called); var prey := d.rig(d.worm.rig); var next: Dictionary = b if prey == a else a
	ok("both in that field are called", a.called and b.called); ok("the hunted one first", prey.turn < next.turn); ok("the one in the other field works on", not c.called and c.state == Sands.WORK); ok("and the game says so", d.events.any(func(e): return e.key == "spotters" and e.text.ends_with("and the other one in its field."))); print("    ", d.events.filter(func(e): return e.key == "spotters")[-1].text)
	s.order({do = "stay", rig = next.id}); ok("the neighbour can be told to stay", not next.called); d.worm.told = 0; s.step(); ok("and is not asked a second time", not next.called); d.worm.rig = next.id; d.worm.told = prey.id; d._spotters(s); ok("unless the worm goes for that one", next.called)
	d._spotters(s); ok("then it goes to the front", next.turn < prey.turn); for q in [a, b]: q.called = false
	a.still = true; d.worm.rig = b.id; d.worm.erase("asked"); d._spotters(s); ok("one that lies still is left alone", b.called and not a.called); ok("a copy goes on alike", var_to_str(copy(s).sands.worm) == var_to_str(d.worm))
## Thumpers the Citadel sends by itself. The city has a Citadel and one works.
func _thumpers(from: Sim) -> void:
	print("  thumpers"); var kept := from.save(); var hunt := func(on: bool, money: float) -> Sim: # one harvester in the deepest field, no ship near it, and a worm on its way
		var s := world(); s.restore(kept); var d := s.sands; s.storm_at = 1 << 40; s.dry_at = 1 << 40; d.next_field = 1 << 40; s.houses[s.yards[0]].orders = 0; s.order({do = "beside", on = false}); s.order({do = "decoys", on = on}); s.money = money; d.thumpers.clear(); d.wary = 0.0
		for w in d.flyers: var b := s.middle(s.houses[w.yard]); w.state = Sands.IN; w.job = ""; w.field = 0; w.x = b.x; w.z = b.y
		for p in d.ships: var b := s.middle(s.houses[p.home]); p.state = Sands.DOCKED; p.rig = 0; p.goal = 0; p.near = 0; p.own = false; p.x = b.x; p.z = b.y
		for r in d.rigs: r.state = Sands.HOME; r.out = false; r.called = false; r.still = false; r.load = 0.0
		var f: Dictionary = d.fields.reduce(func(a, b): return b if b.z > a.z else a); var r: Dictionary = d.rigs[0]; r.state = Sands.WORK; r.field = f.id; r.x = f.x; r.z = f.z; r.load = 140.0; r.dry = 0
		d.worm = {x = f.x, z = f.z + 450.0, dir = -PI / 2, speed = 2.3, top = 3.2, state = "hunt", t = 0, kind = "rig", rig = r.id, tx = r.x, tz = r.z, shy = false, seen = true, deep = 1.0}; return s
	var sent := func(s: Sim) -> bool: return s.sands.flyers.any(func(w): return w.job == "thump")
	var s: Sim = hunt.call(true, 5000.0); var d := s.sands; ok("the citadel sends one when no ship can be there in time", until(s, 0.05, func(): return sent.call(s)) and s.money < 4710.0 and s.money > 4690.0); ok("it lands and beats", until(s, 0.6, func(): return d.thumpers.size() == 1)); ok("and only one for each worm", not until(s, 0.2, func(): return sent.call(s)))
	s = hunt.call(true, 5000.0); d = s.sands; until(s, 0.05, func(): return sent.call(s)); var m := s.money; for r in d.rigs: r.state = Sands.HOME; r.called = false
	s.step(); ok("with everyone safe it turns back, and the money too (%d)" % (s.money - m), s.money - m > 290.0 and not sent.call(s) and d.thumpers.is_empty())
	s = hunt.call(true, 5000.0); d = s.sands; var r: Dictionary = d.rigs[0]; var p: Dictionary = d.ships[0]; p.state = Sands.AIR; p.x = r.x + 45.0; p.z = r.z; p.near = r.id; p.own = true; ok("not when a ship has it in time", not until(s, 0.3, func(): return sent.call(s)) and r.state == Sands.RIDE)
	s = hunt.call(false, 5000.0); ok("nor when it is switched off", not until(s, 0.3, func(): return sent.call(s))); s = hunt.call(true, 100.0); s.step(); until(s, 0.02, func(): return false); ok("without money it says so", not sent.call(s) and s.sands.events.any(func(e): return e.key == "decoy") and s.money > 90.0); var again := copy(s); ok("a saved city keeps it", again.sands.decoys)
## With a Citadel and a watch tower the fleets look after themselves.
func _fleets() -> void:
	print("FLEETS BY THEMSELVES"); var s := big(5); var d := s.sands; put(s, "watchtower"); put(s, "shiphall"); var y: int = s.yards[0]; for i in 2: s.order({do = "rig", yard = y})
	ok("before the citadel ships go home", not d.stays(s)); ok("and nobody sends thumpers", s.order({do = "decoys", on = true}) == 0 and not d.decoys); var c := put(s, "citadel"); ok("with it they stay out by themselves", s.has("citadel") and d.stays(s)); s.order({do = "beside", on = false}); ok("unless the player says no", not d.stays(s) and not copy(s).sands.stays(s)); s.order({do = "beside", on = true}); s.order({do = "beside", on = false}); d.beside = 0
	var kept := s.save(); kept.sands.erase("beside"); var old := world(); old.restore(kept); ok("an older save with a citadel has it too", old.sands.stays(old))
	d.wake = 1e9; s.order({do = "orders", yard = y, to = 2}); var most := 0; var alone := 0; var n := 0
	for i in 6 * Sim.DAY:
		s.step(); s.water = s.holds; var out := d.rigs.filter(func(r): return r.state == Sands.WORK); most = maxi(most, out.size()); n += out.size(); alone += out.filter(func(r): return d.minder(r).is_empty()).size()
	ok("never more out than there are ships (%d)" % most, most == 2); ok("and each has one beside it (%d of %d steps without)" % [alone, n], n > 2000 and alone < n * 0.02)
	d.wake = 0.1; d.rest = 0; var t := 0; until(s, 6, func(): return not d.worm.is_empty()); until(s, 0.1, func(): t += 1; return d.rigs.any(func(r): return r.called)); ok("the tower calls at once (%.1f s)" % (t / 10.0), t <= 3)
	d.wake = 1.0; var lost := d.lost; var had := d.hauled; var worms := 0; var was := false
	for i in 40 * Sim.DAY: s.step(); s.water = s.holds; worms += int(d.worm.size() > 0 and not was); was = d.worm.size() > 0
	ok("forty days, %d worms, %d spice, %d lost" % [worms, d.hauled - had, d.lost - lost], worms > 8 and d.lost - lost <= 1 and d.hauled - had > 1500.0)
	_thumpers(s); d.wake = 1e9; d.worm = {}; d.thumpers.clear(); for p in d.ships: if p.own: s.order({do = "near", rig = p.near, on = false})
	d.wake = 1e9; var h: Dictionary = s.houses[c]; s.order({do = "clear", area = Rect2i(h.x, h.z, h.w, h.d)}); s.order({do = "back"}); until(s, 3, func(): return d.rigs.all(func(r): return r.state == Sands.HOME)); s.order({do = "send", field = d.fields[0].id}); ok("without the citadel they go home again", not d.stays(s) and until(s, 3, func(): return d.rigs.any(func(r): return r.state == Sands.WORK)) and until(s, 0.9, func(): return d.ships.all(func(p): return p.state == Sands.DOCKED)))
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
	_outside()
	print("SPOTTERS"); for told in [true, false]:
		s = big(5); d = s.sands; if told: put(s, "watchtower")
		f = d.fields[0]; for q in d.fields: if Sands.deep(q.z) > Sands.deep(f.z): f = q
		ok("scouted and sent", until(s, 3, func(): s.order({do = "scout", field = f.id}); return f.seen) and until(s, 3, func(): return s.order({do = "send", field = f.id}) > 0)); var r: Dictionary = d.rigs.filter(func(q): return q.out or q.state == Sands.RIDE)[-1];  until(s, 2, func(): return r.state == Sands.WORK); for p in d.ships: p.near = 0
		until(s, 1, func(): return d.ship_of(r.yard).state == Sands.DOCKED); ok("it works out there", r.state == Sands.WORK); d.wake = 0.1; d.rest = 0
		until(s, 3, func(): return not d.worm.is_empty()); var t := s.tick; until(s, 0.09, func(): return r.called or r.load >= Sands.HOLD - 1.0)
		if told: ok("the tower's spotters call the ship (%.1f s after the worm stirs)" % ((s.tick - t) / 10.0), r.called and s.sands.events.any(func(e): return e.key == "spotters")); s.order({do = "stay", rig = r.id}); run(s, 40); ok("the player can overrule them", not r.called)
		else: ok("without a tower nobody does", not r.called)
	_field()
	print("STANDING ORDERS"); s = big(5); d = s.sands; y = s.yards[0]; ok("not without a citadel", s.order({do = "orders", yard = y, to = 2}) == 0); put(s, "citadel"); ok("only one citadel", s.plot("citadel", Vector2i(200, 230)).why == "one"); s.order({do = "rig", yard = y})
	ok("the citadel gives them", s.order({do = "orders", yard = y, to = 1}) == 1); var before := d.hauled; ok("a scout goes out by itself", until(s, 1, func(): return not d.flyers.is_empty()))
	var far := false; for i in 6 * Sim.DAY: s.step(); far = far or d.rigs.any(func(r): return r.out and Sands.deep(r.tz) > 0.6)
	ok("spice comes in by itself (%d in six days)" % (d.hauled - before), d.hauled - before > 60.0); ok("only from the near fields", not far); s.order({do = "orders", yard = y, to = 0}); run(s, 1800); ok("and stops when told to", d.rigs.all(func(r): return r.state == Sands.HOME))
	c = copy(s); ok("orders are saved", c.houses[y].orders == 0); _fleets()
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
