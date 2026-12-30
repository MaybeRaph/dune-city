extends SceneTree
## Convoys between a refuge and its city, and what happens to them on the way:  Godot --headless --path game --script res://tests/convoy.gd
const T := preload("res://tests/refuge.gd"); const G := preload("res://tests/gather.gd")
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
## A planet with a city and a refuge of the same player.
static func globe(j := 5) -> Planet: var p := Planet.alone(); p.claim(j, 0, "Den"); return p
static func order(id := 1, n := 8, way := 0, wise := 1, spice := 60) -> Dictionary: return {do = "convoy", who = 0, id = id, from = 5, to = 0, n = n, spice = spice, way = way, wise = wise, seed = id * 7919, thumpers = 1, want = {supplies = 60, water = 40, people = 4}}
## There and back, always giving the same answers. Returns the mail that comes home.
static func trip(id: int, n: int, way: int, says: Dictionary, wise := 1) -> Dictionary:
	var p := globe(); p.order(order(id, n, way, wise)); var asked := 0
	for i in 40000:
		p.step(); if p.convoys.is_empty(): break
		var c: Dictionary = p.convoys[0]
		if c.state == "ask" and says.has(c.ask): asked += 1; if p.order({do = "answer", who = 0, id = id, how = says[c.ask]}) == 0: p.order({do = "answer", who = 0, id = id, how = Convoy.BY_THEMSELVES[c.ask]})
		if c.state == "there": p.order({do = "turn", who = 0, id = id, got = {supplies = 60, water = 40, people = 4}})
	var m: Array = p.mail.get(5, []); return {home = p.convoys.is_empty() and m.size() == 1, n = m[0].load.n if m.size() else -1, load = m[0].load if m.size() else {}, asked = asked, days = float(p.tick) / Sim.DAY, paid = p.mail.get(0, [{load = {money = 0}}])[0].load.money if p.mail.get(0, []).size() else 0}
func _init() -> void:
	# the planet's part
	var p := globe(); ok("only from your own refuge to your own city", p.order(order().merged({from = 0}, true)) == 0 and p.order(order().merged({who = 1}, true)) == 0 and p.order(order().merged({from = 6}, true)) == 0 and p.order(order().merged({n = 99}, true)) == 0 and p.order(order().merged({want = 3}, true)) == 0)
	ok("a convoy sets out", p.order(order()) == 1 and p.convoys.size() == 1); ok("the same one only once", p.order(order()) == 0); var c: Dictionary = p.convoys[0]
	print("CONVOY one way: %.1f days over open sand, %.1f along the rock" % [Convoy.long(p, 5, 0, 0) / Sim.DAY, Convoy.long(p, 5, 0, 1) / Sim.DAY]); var a := Convoy.spot(p, 5, 0, 1, 0.0); ok("both ways join the two places", a.angle_to(p.cities[5].f.y) < 1e-3 and Convoy.spot(p, 5, 0, 1, 1.0).angle_to(p.cities[0].f.y) < 1e-3)
	c.next = c.t + 3.0; c.more = 1; for i in 5: p.step()
	ok("something happens on the way, and it waits for an answer", c.state == "ask" and Convoy.answers(c).size() >= 2 and c.said.n == 1); ok("an answer that isn't one is refused", p.order({do = "answer", who = 0, id = 1, how = "fly"}) == 0 and p.order({do = "answer", who = 1, id = 1, how = "still"}) == 0)
	var q := Planet.new(); q.restore(bytes_to_var(var_to_bytes(p.save()))); ok("it is saved with the planet", q.convoys.size() == 1 and q.convoys[0].ask == c.ask); var old := p.save(); old.erase("convoys"); var o := Planet.new(); ok("a world from before still opens", o.restore(old) and o.convoys.is_empty())
	q.waits = true; for i in 9000: q.step()
	ok("a guest waits for the host's word", q.convoys[0].state == "ask"); for i in Convoy.ANSWER + 2: p.step()
	ok("without an answer they decide themselves", c.state != "ask" and c.said.n >= 2); p = globe(); p.order(order()); p.resting[0] = true; var t: float = p.convoys[0].t; for i in 200: p.step()
	ok("it waits while its player is away", p.convoys[0].t == t)
	p = globe(); p.order(order()); c = p.convoys[0]; Convoy._raise(p, c, "worm"); var had: float = c.spice; p.order({do = "answer", who = 0, id = 1, how = "thump"}); ok("a thumper is used up, and the load is whole", c.thumpers == 0 and (c.spice == had or c.n < 8)); Convoy._raise(p, c, "worm"); ok("without one there is none to set", p.order({do = "answer", who = 0, id = 1, how = "thump"}) == 0)
	p = globe(); p.order(order(2, 8, 0, 3)); c = p.convoys[0]; Convoy._raise(p, c, "storm"); ok("a hidden city's convoy digs in by itself", c.state == "hold")
	p = globe(); p.order(order()); c = p.convoys[0]; c.more = 0; c.next = 1e9; for i in 20000: p.step(); if c.state == "there": break
	ok("it reaches the city and sells its spice for %d" % p.mail[0][0].load.money, c.state == "there" and p.mail[0][0].load.money == 60 * Convoy.PAYS); ok("it takes no more than it can carry", p.order({do = "turn", who = 0, id = 1, got = {supplies = 9999, water = 9999, people = 99}}) == 1 and Convoy.load_of(c) <= Convoy.hauls(c.n) and c.supplies == 60.0 and c.guests == 4)
	# what the answers are worth, over many trips
	var drums := {worm = "thump", storm = "dig", find = "past"}; var careful := {worm = "still", storm = "dig", find = "past"}; var bold := {worm = "run", storm = "on", find = "look"}; var share := {}
	for w in [["careful, open sand", careful, 0, 8], ["careful, along the rock", careful, 1, 8], ["thumper first, open sand", drums, 0, 8], ["bold, open sand", bold, 0, 8], ["nobody answers", {}, 0, 8], ["careful, 20 people", careful, 0, 20]]:
		var lost := 0; var gone := 0; var days := 0.0; var home := true; var asks := 0; var brought := 0.0
		for i in 60: var r := trip(i + 1, w[3], w[2], w[1]); home = home and r.home; lost += w[3] - r.n; gone += int(r.n == 0); days += r.days; asks += r.asked; brought += r.load.get("supplies", 0.0)
		share[w[0]] = lost / 60.0 / w[3]; print("CONVOY %s: %.0f%% of the people lost, %d of 60 never came back, %.1f days, %.1f questions, %.0f of 60 supplies" % [w[0], share[w[0]] * 100.0, gone, days / 60.0, asks / 60.0, brought / 60.0]); ok("every one of them ends", home)
	ok("the rock is safer, boldness is dearer", share["careful, along the rock"] < share["careful, open sand"] and share["careful, open sand"] < share["bold, open sand"] and share["careful, open sand"] < share["nobody answers"]); ok("a thumper is worth its price", share["thumper first, open sand"] < share["careful, open sand"]); ok("care pays, but not always", share["careful, open sand"] > 0.01 and share["careful, open sand"] < 0.2)
	# the refuge's part, on all four lands
	var lands: Array[Refuge] = [null, null, null, null]; WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: lands[i] = T.land("d%d" % (i + 1)), 4))
	for i in 4:
		var s := G.home(lands[i], i + 4); var hold := {n = 6, spice = 30, way = 0, want = {supplies = 50, water = 20, people = 2}, do = "convoy"}
		if i == 0: ok("a hiding place sends none", s.order(hold) == 0 and s.can_convoy(6).begins_with("Convoys come"))
		s.stage = 1; s.stock = 40.0; s.people = 24; var id := s.order(hold); var pe := s.people; ok("d%d: people set out with their load" % (i + 1), id > 0 and s.stock == 10.0 and s.parties.size() == 1 and s.gate >= 0 and s.can_convoy(6) != "")
		var t0 := s.tick; ok("they leave the land", G.until(s, 3.0, func(): return s.abroad.size() == 1) and s.parties.is_empty() and s.abroad[0].spice == 30 and s.abroad[0].id == id); print("CONVOY d%d: %.1f days to the edge of the land" % [i + 1, float(s.tick - t0) / Sim.DAY])
		ok("they still belong to the refuge", s.travelling() == 6 and s.away() == 6 and s.people >= pe); var z := Refuge.new(PackedFloat32Array(), 0, 0.0); z = s.bare(); ok("and are saved", z.restore(bytes_to_var(var_to_bytes(s.save()))) and z.abroad.size() == 1)
		var home_ := {do = "arrive", n = 1, id = id, crew = 5, guests = 2, spice = 0.0, supplies = 50.0, water = 20.0}; pe = s.people; s.money = 100.0; s.water = 100.0; ok("they come back, one short", s.order(home_) == 1 and s.people == pe - 1 and s.abroad.is_empty() and s.parties.size() == 1); ok("a delivery counts once", s.order(home_) == 0)
		s.cry.clear(); ok("and unpack at the hearth: \"%s\"" % (s.cry[-1].text if G.until(s, 3.0, func(): return s.parties.is_empty()) and s.cry.size() else ""), s.parties.is_empty() and s.cry.any(func(q): return "50 supplies" in q.text and "2 newcomers" in q.text))
	var s := G.home(lands[1], 5); s.stage = 2; s.stock = 40.0; s.people = 40; var one := s.order({do = "convoy", n = 6, spice = 20, way = 1, want = {supplies = 10, water = 0, people = 0}, again = true}); ok("a stronghold keeps one going", one > 0 and not s.standing.is_empty()); ok("it can be called home before it has left", s.order({do = "home", party = one}) == 1 and G.until(s, 2.0, func(): return s.stock >= 39.9))
	ok("and then it sets out again by itself", G.until(s, 2.0, func(): return s.convoys() == 1)); s.order({do = "standing"}); ok("until it is told to stop", s.standing.is_empty())
	# the whole way: refuge, planet, city and home again
	var r := Realm.new(); r.rules = globe(); var city := Sim.new(FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array(), 2048, 3072.0); city.start_camp(); r.sims[0] = city; city.money = 5000.0; city.barrels = 500.0; s = G.home(lands[1], 5); s.stage = 1; s.stock = 40.0; s.people = 30; r.sims[5] = s; r.pace = 3; r.keep_pace = true
	s.order({do = "convoy", n = 6, spice = 40, way = 0, want = {supplies = 60, water = 20, people = 0}}); var cash := city.money; var sold := 0.0; var back := false
	for i in 60000:
		r.run(1.0 / 30); s.storm_at = 1 << 40; var ask := r.asking(); if not ask.is_empty(): r.answer(ask.id, Convoy.BY_THEMSELVES[ask.ask])
		sold = maxf(sold, city.money - cash); if s.got > 0 and s.parties.is_empty(): back = true; break
	ok("spice goes to the city and supplies come home (day %d, %d money, %d supplies)" % [s.day(), sold, s.money], back and city.got == 1 and sold > 100.0 and s.abroad.is_empty() and r.rules.convoys.is_empty())
	print("CONVOY OK" if bad == 0 else "CONVOY: %d FAILED" % bad); quit()
