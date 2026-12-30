extends SceneTree
## The desert people, dew suits, worm teeth and riding the worm:  Godot --headless --path game --script res://tests/folk.gd
const T := preload("res://tests/refuge.gd"); const G := preload("res://tests/gather.gd"); const C := preload("res://tests/convoy.gd")
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
## A refuge whose neighbours have been found.
static func den(b: Refuge, j: int, tents := 6) -> Refuge: var s := G.home(b, j, tents); G.until(s, 3.0, func(): return not s.hold.is_empty()); s.visit_at = 1 << 40; s.find_at = 1 << 40; s.sands.rest = 1 << 40; s.stir = 0.0; return s
## Some of them, here and waiting for an answer.
static func meet(s: Refuge, kind: String) -> bool: s.visit = {}; Folk._comes(s, kind); return G.until(s, 2.0, func(): return s.visit.get("state", -1) == Refuge.AT_IT)
static func gone(s: Refuge) -> bool: return G.until(s, 2.0, func(): return s.visit.is_empty())
static func again(s: Refuge) -> Refuge: var z: Refuge = s.bare(); z.restore(bytes_to_var(var_to_bytes(s.save()))); return z
func _init() -> void:
	var lands: Array[Refuge] = [null, null, null, null]; WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: lands[i] = T.land("d%d" % (i + 1)), 4))
	for i in 4:
		var s := G.home(lands[i], i + 4); var t0 := Time.get_ticks_usec(); var most := 0; var n := 0
		while s.hold.is_empty() and n < 2000: var u := Time.get_ticks_usec(); s.step(); most = maxi(most, Time.get_ticks_usec() - u); n += 1
		var h := s.middle(s.hearth()); var d := Vector2(s.hold.x, s.hold.z); print("FOLK d%d: their door is %d m from the hearth, found on day %.1f, at most %.1f ms a step" % [i + 1, d.distance_to(h), float(s.tick) / Sim.DAY, most / 1000.0])
		ok("their door is in a cliff and can be walked to", s.hold.area.has_area() and d.distance_to(h) >= Folk.NEAR and s.trail(d).size() > 0); ok("nobody builds on it", s.plot("veil", s.hold.area.get_center()).why != "")
		s._ways(); ok("a worm can be called somewhere", s.calling >= 0); s.visit_at = s.tick; s.find_at = 1 << 40; ok("they come by themselves", G.until(s, 4.0, func(): return s.visit.get("state", -1) == Refuge.AT_IT)); var v := Vector2(s.visit.x, s.visit.z); ok("and stop near the hearth (%d m)" % v.distance_to(h), v.distance_to(h) < 90.0 and v.distance_to(h) > 20.0)
	var s := den(lands[0], 4); var twin := again(s); ok("their door is saved", twin.hold.x == s.hold.x and twin.hold.area == s.hold.area); var old := s.save(); old.refuge.erase("folk"); var z: Refuge = s.bare(); ok("a refuge from before still opens, and finds them", z.restore(old) and z.hold.is_empty() and G.until(z, 3.0, func(): return not z.hold.is_empty()))
	# answers
	ok("strangers come for water", meet(s, "thirst")); s.water = 30.0; ok("nobody gives what they don't have", s.order({do = "reply", how = "water"}) == 0 and Folk.answers(s)[0].why != ""); s.water = 200.0; var had := s.water
	ok("water is taken from the store", s.order({do = "reply", how = "water"}) == 1 and s.water == had - 40.0 and s.bond == 10.0); ok("one answer each time", s.order({do = "reply", how = "water"}) == 0); ok("and they go home", gone(s))
	ok("a visit is saved", meet(s, "hurt") and again(s).visit.kind == "hurt"); s.stock = 20.0; s.order({do = "reply", how = "spice"}); ok("their thanks opens the weaving hall", Folk.level(s) == 1 and s.taught == 1 and s.opened("weavehall") and s.bond == 23.0 and s.stock == 10.0); gone(s)
	meet(s, "thirst"); var b := s.bond; G.until(s, 3.0, func(): return s.visit.is_empty()); ok("silence is an answer too", s.bond == b - 3.0); meet(s, "barter"); ok("nobody minds that no trade comes of it", G.until(s, 3.0, func(): return s.visit.is_empty()) and s.bond == b - 3.0)
	s.bond = 30.0; s.water = 200.0; meet(s, "barter"); s.order({do = "reply", how = "suits"}); ok("water for suits", s.suits >= 5.0 and s.water <= 160.0); gone(s); meet(s, "lead"); var lies := s.finds.size(); s.order({do = "reply", how = "lead"}); ok("she shows where something lies", s.finds.size() == lies + 1); gone(s)
	s.bond = 60.0; s.homes += 4; var pe := s.people; s.homes = pe + 4; meet(s, "stay"); s.order({do = "reply", how = "yes"}); ok("some of them stay", s.people == pe + 4); gone(s)
	# promises
	s = den(lands[0], 4); meet(s, "vow"); s.order({do = "reply", how = "vow"}); ok("a promise", not s.vow.is_empty() and s.bond == 0.0); gone(s); s.hushed = true; T.go(s, 3.2); ok("kept, it is worth %d" % Folk.KEPT, s.bond == Folk.KEPT and s.vow.is_empty())
	s.hushed = false; meet(s, "vow"); s.order({do = "reply", how = "vow"}); s._wakes(); ok("and broken by the next worm", s.vow.is_empty() and s.bond == Folk.KEPT + Folk.BROKEN)
	# wronged
	s = den(lands[0], 4); for q in 2: meet(s, "thirst"); s.order({do = "reply", how = "no"}); gone(s)
	ok("sent away, they feel wronged", Folk.level(s) == -1 and s.bond == -16.0); s.water = 240.0; var lost := false
	for q in 12: had = s.water; Folk._steal(s); lost = lost or s.water < had
	ok("and take water by night, but never the last of it", lost and s.water >= s.used - 1.0 and s.water > 0.0)
	# at their door
	s = den(lands[0], 4); ok("nobody goes to a door nobody knows", s.order({do = "bring", what = "water"}) == 0); s.bond = 25.0; s.taught = 1; s.water = 200.0; var id := s.order({do = "bring", what = "water"}); ok("six people carry water there", id > 0 and s.water == 140.0 and s.parties.size() == 1)
	ok("it is a gift", G.until(s, 4.0, func(): return s.bond > 25.0) and absf(s.bond - 25.0 - Folk.THANKS) < 0.01); ok("they come home", G.until(s, 4.0, func(): return s.parties.is_empty())); b = s.bond; s.water = 200.0; s.order({do = "bring", what = "water"}); G.until(s, 6.0, func(): return s.parties.is_empty()); ok("a second one so soon counts for less", s.bond > b and s.bond - b < Folk.THANKS * 0.7)
	s.water = 200.0; var su := s.suits; s.order({do = "bring", what = "trade"}); G.until(s, 6.0, func(): return s.parties.is_empty()); ok("water for %d suits" % Folk.TRADE, s.suits > su + 6.0); s.teeth = 3; b = s.bond; s.order({do = "bring", what = "teeth"}); ok("the teeth leave the store", s.teeth == 0); G.until(s, 6.0, func(): return s.parties.is_empty()); ok("and are welcome", s.bond >= b + 20.0)
	s.water = 200.0; s.order({do = "bring", what = "water"}); had = s.water; T.go(s, 0.2); s.order({do = "home", party = s.parties[0].id}); G.until(s, 4.0, func(): return s.parties.is_empty()); ok("a gift called back comes home", s.cry.size() > 0 and s.parties.is_empty())
	# things in the sand
	s = den(lands[0], 4); s.stage = 1; var f := G.lay(s, "lost"); ok("someone is lost in the sand", not f.is_empty() and s.on_sand(f)); s.order({do = "gather", find = f.id}); ok("brought home without being called", G.until(s, 5.0, func(): return s.parties.is_empty()) and s.bond == Folk.FOUND)
	f = G.lay(s, "teeth"); var lay_: float = f.left; id = s.order({do = "gather", find = f.id}); G.until(s, 6.0, func(): return s.parties.size() > 0 and s.full(s.parties[0])); s.order({do = "home", party = id}); G.until(s, 4.0, func(): return s.parties.is_empty()); ok("all %d teeth are dug out" % lay_, s.teeth == int(lay_))
	var shed := 0; for q in 40: s.finds.clear(); s._shed(Vector2(s._mid(s.calling))); shed += s.finds.size()
	ok("a worm often leaves teeth where it struck (%d of 40)" % shed, shed > 12 and shed < 36)
	# suits
	s = den(lands[0], 4); s.taught = 1; s.money = 2000.0; ok("a weaving hall can be built", T.put(s, "weavehall", 1)); T.put(s, "cellar"); s.stage = 1; T.put(s, "cellar"); s.stock = 30.0; s.money = 400.0; s.homes = s.people; var dry := s.used; T.go(s, 3.0); ok("it weaves about three suits a day (%.1f in three)" % s.suits, s.suits > 6.0 and s.suits < 11.0 and s.stock < 25.0)
	s.suits = 500.0; T.go(s, 0.1); ok("who wears one needs half the water", s.used < dry * 0.55); var pile := s.suits; T.go(s, 1.0); ok("suits wear out, and a big pile is enough", s.suits < pile and s.loom == "room"); s.suits = 0.0; s.stock = 0.0; T.go(s, 0.1); ok("no spice, no suits", s.suits == 0.0 and s.loom == "spice" and s.news().any(func(q): return q[1] == "loom"))
	var toll := []
	for w in [0.0, 500.0]: var q := den(lands[3], 7, 10); q.suits = w; q.storm_at = q.tick + 1; q.storm_long = Sim.DAY; q.money = 0.0; T.go(q, 0.95); toll.append(q.taken)
	ok("suits save lives in a storm (%d lost with none, %d with)" % toll, toll[1] < toll[0])
	# sand tents
	s = den(lands[0], 4, 12); s.money = 2000.0; s.taught = 1; ok("no tent hall before they show how", not s.opened("tenthall") and s.order({do = "place", piece = "tenthall", at = Vector2i(224, 234)}) == 0); s.taught = 2; ok("guests can build one", T.put(s, "tenthall", 1) or T.put(s, "tenthall"))
	for i in 8: s.money = 500.0; T.put(s, "burrow")
	s.money = 300.0; s.water = 240.0; f = G.lay(s, "spice"); id = s.order({do = "gather", find = f.id}); var camp := s.party(id); G.until(s, 6.0, func(): return camp.state == Refuge.AT_IT); s.water = 240.0; s.storm_at = s.tick + Refuge.DIGS + 5; s.storm_long = Sim.DAY; var load_ := 0.0; T.go(s, 0.2)
	ok("a party in its tents is under the sand", s.under(camp) and s.tread(camp) == 0.0 and s.cry.any(func(q): return q.text.contains("dig themselves in")) and s.news().any(func(q): return q[1] == "dug") and not s.news().any(func(q): return q[1] == "caught")); load_ = camp.load; T.go(s, 0.6); ok("and lies out the storm (%d of 6 left)" % camp.n, camp.n >= 5 and camp.load == load_)
	ok("then it goes on, and that is saved", again(s).party(id).tent and G.until(s, 1.0, func(): return not s.under(camp) and camp.load > load_)); ok("a convoy too: %d of 100" % roundi(Convoy.odds({way = Convoy.OPEN, n = 10, tent = true}, "dig") * 100), Convoy.odds({way = Convoy.OPEN, n = 10, tent = true}, "dig") > Convoy.odds({way = Convoy.OPEN, n = 10}, "dig"))
	s.money = 300.0; T.put(s, "dewsnare", 1); T.put(s, "dewsnare", 1); T.go(s, 0.1); s.order({do = "hush", on = true}); T.go(s, 0.1); ok("snares catch half while everyone lies still (%d of %d)" % [s.made, s.usual], s.made > s.usual * 0.4 and s.made < s.usual * 0.6)
	# hooks and riding
	s = den(lands[0], 4, 9); s.stage = 2; s.money = 900.0; s.stock = 40.0; T.put(s, "crafthall", 1); s.money = 400.0; s.teeth = 5; ok("no hooks before they show how", s.order({do = "forge"}) == 0); s.taught = 3; s.bond = 90.0; ok("a set of hooks", s.order({do = "forge"}) == 1 and s.hooks == 1 and s.teeth == 1); s.suits = 4.0
	var out := {do = "convoy", n = 8, spice = 30, teeth = 1, cloth = 2, thumpers = 0, way = Convoy.RIDE, want = {supplies = 60, water = 0, people = 0}}; b = s.bond; id = s.order(out); ok("riders set out", id > 0 and s.hooks == 0 and s.teeth == 0 and s.bond == b + Folk.SOLD and s.parties[0].dressed == 2); s.bond = 90.0
	ok("they wait beside a thumper", G.until(s, 2.0, func(): return s.parties[0].state == Refuge.CALL)); s.sands.rest = 1 << 40; ok("the worm comes", G.until(s, 1.0, func(): return s.sands.worm.get("state", "") == "called")); var y := again(s); ok("they climb up", G.until(s, 2.0, func(): return s.sands.worm.get("state", "") == "ride") and s.parties[0].state == Refuge.ALOFT)
	T.go(s, 0.1); ok("and are carried", Vector2(s.parties[0].x, s.parties[0].z).distance_to(Vector2(s.sands.worm.x, s.sands.worm.z)) < 0.1 and s.order({do = "home", party = id}) == 0); ok("out of this land", G.until(s, 2.0, func(): return s.abroad.size() == 1) and s.abroad[0].hooks and s.abroad[0].teeth == 1 and s.abroad[0].cloth == 2 and s.abroad[0].led); ok("the worm goes", G.until(s, 2.0, func(): return s.sands.worm.is_empty()) and s.stir < 0.3)
	G.until(y, 4.0, func(): return y.abroad.size() == 1 and y.sands.worm.is_empty()); G.until(s, 0.0, func(): return true); ok("the same from a save made halfway", y.abroad.size() == 1 and y.abroad[0].n == s.abroad[0].n and y.abroad[0].seed == s.abroad[0].seed)
	s.order({do = "arrive", n = 1, id = id, crew = 7, guests = 0, spice = 0.0, supplies = 40.0, water = 0.0, dressed = 2, hooks = true}); G.until(s, 3.0, func(): return s.parties.is_empty()); ok("the hooks come back", s.hooks == 1); ok("and the suits", s.suits >= 1.5)
	s.bond = 20.0; ok("only friends ride", s.order(out) == 0 and s.can_ride() != ""); s.bond = 90.0; s.teeth = 1; s.suits = 5.0; s.stock = 40.0; s.money = 400.0; s.people = 40; s.water = 240.0; id = s.order(out.merged({n = 6}, true)); G.until(s, 3.0, func(): return s.parties[0].state == Refuge.CALL); s.order({do = "home", party = id}); ok("they can change their minds", G.until(s, 3.0, func(): return s.parties.is_empty() and s.sands.worm.is_empty()) and s.hooks == 1 and s.teeth == 1)
	# the way there
	var p := C.globe(); var o: Dictionary = C.order(1, 8, Convoy.RIDE).merged({hooks = true, teeth = 2, cloth = 10, dressed = 8, led = true}, true); ok("nobody rides without hooks", C.globe().order(C.order(1, 8, Convoy.RIDE)) == 1 and Convoy.long(p, 5, 0, 2) < Convoy.long(p, 5, 0, 0) * 0.5); p.order(o); var c: Dictionary = p.convoys[0]; ok("riders are on their way", c.way == Convoy.RIDE and Convoy.load_of(c) == 72.0)
	c.more = 0; c.next = 1e9; for q in 20000: p.step(); if c.state == "there": break
	ok("teeth and suits are sold too: %s for %d" % [p.mail[0][0].load.sold, p.mail[0][0].load.money], p.mail[0][0].load.money == 60 * Convoy.PAYS + 2 * Convoy.TOOTH + 10 * Convoy.CLOTH); p.order({do = "turn", who = 0, id = 1, got = {supplies = 10, water = 0, people = 0}}); ok("and they ride home", c.way == Convoy.RIDE and c.back)
	Convoy._raise(p, c, "tire"); var x := Convoy.part_of(p, c); p.order({do = "answer", who = 0, id = 1, how = "down"}); ok("or walk the rest, from where they are", c.way == Convoy.OPEN and absf(Convoy.part_of(p, c) - x) < 1e-6)
	var share := {}
	for w in [["on foot, careful", Convoy.OPEN, {worm = "still", storm = "dig", find = "past"}], ["riding, climbing down", Convoy.RIDE, {worm = "still", storm = "dig", find = "past", tire = "down"}], ["riding, holding on", Convoy.RIDE, {worm = "still", storm = "on", find = "past", tire = "hold"}]]:
		var dead := 0; var days := 0.0; var home := true
		for q in 60:
			p = C.globe(); p.order(C.order(q + 1, 8, w[1]).merged({hooks = w[1] == Convoy.RIDE, led = w[1] == Convoy.RIDE, dressed = 8 if w[1] == Convoy.RIDE else 0}, true))
			for t in 40000:
				p.step(); if p.convoys.is_empty(): break
				c = p.convoys[0]; if c.state == "ask" and p.order({do = "answer", who = 0, id = q + 1, how = w[2][c.ask]}) == 0: ok("%s is an answer" % w[2][c.ask], false)
				if c.state == "there": p.order({do = "turn", who = 0, id = q + 1, got = {supplies = 60, water = 40, people = 4}})
			home = home and p.convoys.is_empty(); dead += 8 - p.mail[5][0].load.n; days += float(p.tick) / Sim.DAY
		share[w[0]] = [dead / 480.0, days / 60.0]; print("FOLK %s: %.0f%% of the people lost, %.1f days there and back" % [w[0], dead / 4.8, days / 60.0]); ok("every one of them ends", home)
	ok("riding is quicker, and holding on is dearer", share["riding, climbing down"][1] < share["on foot, careful"][1] * 0.75 and share["riding, holding on"][0] > share["riding, climbing down"][0])
	# learned from them
	s = den(lands[0], 4); f = G.lay(s, "spice"); var long := []
	for q in [0, 2]: s.people = 40; s.water = 240.0; s.money = 300.0; f.ends = 1 << 40; s.taught = q; id = s.order({do = "gather", find = f.id}); s.order({do = "soft", party = id, on = true}); var t := s.tick; G.until(s, 6.0, func(): return s.parties[0].state == Refuge.AT_IT); long.append(s.tick - t); s.order({do = "home", party = id}); G.until(s, 6.0, func(): return s.parties.is_empty())
	ok("who walks without rhythm is nearly as fast (%d steps, then %d)" % long, long[1] < long[0] * 0.65)
	print("FOLK OK" if bad == 0 else "FOLK: %d FAILED" % bad); quit()
