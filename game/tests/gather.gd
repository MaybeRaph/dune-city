extends SceneTree
## Gathering and storage in a refuge, on all four lands:  Godot --headless --path game --script res://tests/gather.gd
const T := preload("res://tests/refuge.gd")
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
## A refuge with people in it, no storm and no worm in sight.
static func home(b: Refuge, j: int, tents := 6) -> Refuge:
	var s := T.start(b, j); if not T.put(s, "hearth", 1): T.put(s, "hearth")
	s.money = 3000.0; T.fill(s, tents); s.money = 100.0; s.water = 200.0; s.storm_at = 1 << 40; return s
static func lay(s: Refuge, kind: String) -> Dictionary: # one thing of a kind out there
	for i in 30: if not s.finds.any(func(f): return f.kind == kind): s._uncover(kind)
	for f in s.finds: if f.kind == kind: return f
	return {}
static func until(s: Refuge, days: float, what: Callable) -> bool:
	for i in int(days * Sim.DAY):
		if what.call(): return true
		s.step()
	return what.call()
## A player who also sends people out: for the nearest thing, when nothing threatens, and calls them back in time.
static func play(s: Refuge, days: float) -> Dictionary:
	var sum := {trips = 0, lost = 0}
	for t in int(days * 10):
		var worm: bool = s.sands.worm.get("state", "") == "hunt"
		for p in s.parties: if p.state != Refuge.BACK and (s.full(p) or s.prey == p.id or s.storm_at - s.tick < Sim.DAY * 3 / 2): s.order({do = "home", party = p.id})
		if not worm and s.stir < 0.4 and s.storm_at - s.tick > Sim.DAY * 4:
			var best := {}; for f in s.finds: if s.can_gather(f.id) == "" and (best.is_empty() or f.left > best.left): best = f
			if not best.is_empty() and s.order({do = "gather", find = best.id}): sum.trips += 1
		if s.opened("cellar") and not s.built_any("cellar") and s.money > 150.0: T.put(s, "cellar")
		var was := s.people; T.play(s, 0.1); sum.lost += maxi(was - s.people, 0)
	return sum
func _init() -> void:
	var lands: Array[Refuge] = [null, null, null, null]; WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: lands[i] = T.land("d%d" % (i + 1)), 4))
	for i in 4:
		var s := home(lands[i], i + 4); var h := s.middle(s.hearth()); s.stage = 3; for q in 40: s._uncover(["spice", "wreck", "hollow"][q % 3])
		var n := {spice = 0, wreck = 0, hollow = 0}; var right := true; var reach := true; var far := 0.0
		for f in s.finds:
			n[f.kind] += 1; var at := Vector2(f.x, f.z); right = right and at.distance_to(h) > 160.0 and (f.kind != "spice" or s.on_sand(f)) and (f.kind != "hollow" or not s.on_sand(f)); var way := s.trail(at); var from := at; var long := 0.0
			for w in way: right = right and s._open_way(from, w) if from != at else right; long += from.distance_to(w); from = w
			reach = reach and way.size() > 0 and from.distance_to(h) < 20.0; far = maxf(far, long)
		print("GATHER d%d: %s, the longest way %d m" % [i + 1, n, far]); ok("each thing lies where it should, and can be walked to", right and reach and n.spice > 1 and n.wreck > 1 and n.hollow > 0 and far <= Refuge.LONGEST + 1.0)
		s = T.start(lands[i], i + 4); if not T.put(s, "hearth", 1): T.put(s, "hearth")
		var sum := play(s, 30.0); print("GATHER d%d after 30 days: %d people, %s, water %d, supplies %d of %d (%+d), spice %d of %d, trips %d, people lost %d, pieces %d" % [i + 1, s.people, s.rank().name, s.water, s.money, s.room, s.steady, s.stock, s.jars, sum.trips, sum.lost, s.houses.size()]); ok("a player who gathers gets on", s.people >= 55 and s.stage >= 1 and sum.trips >= 4 and s.away() <= s.people)
	# a trip
	var s := home(lands[0], 4); s.finds.clear(); s.find_at = s.tick + 5; ok("things turn up by themselves", until(s, 1.0, func(): return s.finds.size() > 0)); s.finds.clear(); s.find_at = 1 << 40; var f := lay(s, "wreck"); ok("the news says so", s.news().any(func(n): return n[1] == "finds"))
	var had := s.people; var id: int = s.order({do = "gather", find = f.id}); ok("six people set out", id > 0 and s.away() == 6 and s.people == had); ok("nobody else can be sent there, and there is only one party yet", s.order({do = "gather", find = f.id}) == 0 and s.can_gather(lay(s, "spice").id).begins_with("All your parties"))
	var p := s.party(id); var a := Vector2(p.x, p.z); go(s, 0.2); ok("they walk (%.0f m)" % a.distance_to(Vector2(p.x, p.z)), a.distance_to(Vector2(p.x, p.z)) > 30.0); ok("they get there", until(s, 4.0, func(): return p.state == Refuge.AT_IT)); ok("and take what they can carry", until(s, 2.0, func(): return s.full(p)) and p.load > 85.0 and f.left < f.full)
	go(s, 1.0); ok("then they wait for a word", p.state == Refuge.AT_IT and s.news().any(func(n): return n[1] == "laden" and n[3].home == id)); s.room = 1000.0; var purse := s.money; var pay := s.steady; ok("called home, they come", s.order({do = "home", party = id}) == 1 and until(s, 5.0, func(): return s.parties.is_empty())); ok("with supplies (%d, then %d)" % [purse, s.money], s.money > purse + 60.0 + minf(pay, 0.0) * 5.0 and s.cry.any(func(q): return q.text.contains("back with 90 supplies")))
	# storage
	s = home(lands[0], 4); s.water = 200.0; ok("the hearth keeps 400 supplies and 40 spice", s.room == 400.0 and s.cellar() == 40.0); s.stage = 1; s.money = 390.0; for i in 6: T.put(s, "dewsnare", 1)
	s.money = 5000.0; T.put(s, "crafthall", 1); T.put(s, "cellar"); ok("a cellar adds room for 400 and 150", s.room == 800.0 and s.cellar() == 190.0); go(s, 0.5); ok("what is there already is never thrown away", s.money > 4500.0); s.money = 798.0; go(s, 1.0); ok("but no more is made than there is room for (%.0f, %+.0f a day)" % [s.money, s.steady], s.money <= 800.01 and s.steady > 0.0 and s.news().any(func(n): return n[1] == "room"))
	s.stock = 100.0; pay = s.steady; ok("spice can be shared out", s.order({do = "share", on = true}) == 1); go(s, 1.0); ok("people then get more done (%.1f, then %.1f), and it is used up (%.1f)" % [pay, s.steady, s.stock], s.steady > pay + 4.0 and s.stock < 99.0); s.stock = 0.5; go(s, 1.0); ok("until there is none", not s.sharing and s.order({do = "share", on = true}) == 0)
	# earned help
	s = home(lands[0], 4, 10); s.stage = 2; s.finds.clear(); f = lay(s, "wreck"); s.find_at = 1 << 40; id = s.order({do = "gather", find = f.id}); ok("a stronghold's party comes home by itself", id > 0 and until(s, 8.0, func(): return s.parties.is_empty()) and s.money > 100.0)
	# saving, half way
	s = home(lands[1], 5, 10); s.stage = 1; f = lay(s, "spice"); id = s.order({do = "gather", find = f.id}); s.order({do = "gather", find = lay(s, "wreck").id}); s.order({do = "soft", party = id, on = true}); s.stock = 30.0; s.order({do = "share", on = true}); go(s, 0.7)
	var c: Refuge = Sim.like(lands[1]); ok("a party on its way can be saved", c.restore(bytes_to_var(var_to_bytes(s.save()))) and c.parties.size() == 2 and c.party(id).soft and c.sharing); var same := true; for i in 12: go(s, 0.5); go(c, 0.5); same = same and s.mark() == c.mark() and s.stock == c.stock and s.finds == c.finds and s.parties == c.parties
	ok("and both copies go on alike", same); var old := s.save(); for q in ["finds", "parties", "find_at", "sharing", "prey", "owed_out", "taken_out"]: old.refuge.erase(q)
	c = Sim.like(lands[1]); ok("a refuge from before all this still opens", c.restore(old) and c.parties.is_empty() and c.room == 400.0); go(c, 2.0); ok("and things turn up there too", c.finds.size() > 0)
	# the worm
	for how in ["ignored", "hushed", "called"]:
		s = home(lands[3], 7, 10); s.finds.clear(); f = lay(s, "spice"); s.find_at = 1 << 40; id = s.order({do = "gather", find = f.id}); p = s.party(id); until(s, 6.0, func(): return p.state == Refuge.AT_IT); s.stir = 1.0; for h in s.houses.values(): h.jobs = 0
		had = s.people; ok("%s: at work in the open they wake the worm" % how, until(s, 0.3, func(): return s.sands.worm.get("state", "") == "hunt") and s.prey == id and s.news()[0][3].get("home", 0) == id); var due := s.worm_due()
		if how == "hushed": s.order({do = "hush", on = true}); until(s, 1.0, func(): return s.sands.worm.get("state", "") != "hunt"); ok("lying still saves them", s.people == had and s.prey == 0 and s.parties.size() == 1)
		elif how == "called": s.order({do = "home", party = id}); until(s, 6.0, func(): return s.sands.worm.is_empty()); print("GATHER called home %d s before the worm: %d of %d people left" % [due, s.people, had])
		else: until(s, 3.0, func(): return s.sands.worm.is_empty()); ok("left alone it takes them (%d of %d left, it came in %d s)" % [s.people, had, due], s.people < had and s.people >= had - 6 and due > 15.0 and s.cry.any(func(q): return q.text.contains("The worm took")))
	s = home(lands[2], 6, 10); f = lay(s, "spice"); id = s.order({do = "gather", find = f.id}); p = s.party(id); s.order({do = "soft", party = id, on = true}); var loud := 0.0; for i in 1200: s.step(); loud = maxf(loud, s.tread(p) if p.state == Refuge.OUT else 0.0)
	ok("soft steps make no noise", loud == 0.0)
	# a storm
	s = home(lands[0], 4, 12); for i in 8: s.money = 500.0; T.put(s, "burrow")
	f = lay(s, "spice"); id = s.order({do = "gather", find = f.id}); p = s.party(id); until(s, 6.0, func(): return p.state == Refuge.AT_IT); s.water = 240.0; s.storm_at = s.tick + 5; s.storm_long = Sim.DAY; had = s.people; ok("a storm near by is announced for those outside", s.news().any(func(n): return n[1] == "caught" and n[0] == 2)); go(s, 1.2); ok("and takes people in the open (%d of %d left out there)" % [p.n, 6], p.n < 6 and s.people < had and s.cry.any(func(q): return q.text.contains("out in the open")))
	print("GATHER ", "all good" if bad == 0 else "%d FAILED" % bad); quit(1 if bad else 0)
static func go(s: Refuge, days: float) -> void: T.go(s, days)
