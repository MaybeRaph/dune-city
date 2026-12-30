extends SceneTree
## Four players in one world, over the real network code, on this computer only:  Godot --headless --path game --script res://tests/coop.gd
var bad := 0; var land: Sim; var all: Array[Realm] = []; var port := 26000 + randi() % 2000
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
func run(secs: float, skip := []) -> void: # every copy lives in small frames of its own
	for i in int(secs * 30):
		for r in all:
			if r in skip: continue
			if r.link: r.link.poll(1.0 / 30)
			r.run(1.0 / 30)
		if i % 3 == 0: OS.delay_msec(1)
func join(name_: String, key: String) -> Array: # [link, why it ended, whether a city was found]
	var l := Link.joining("127.0.0.1", port, name_, key); var got := [l, "", null]; l.ended.connect(func(w: String) -> void: got[1] = w); l.welcomed.connect(func(f: bool) -> void: got[2] = f)
	for i in 200:
		l.poll(1.0 / 30); run(1.0 / 30); OS.delay_msec(1)
		if got[1] != "" or got[2] != null: break
	if l.realm: l.realm.blank = _land
	return got
func same(a: Realm, b: Realm, j: int) -> bool: # the visitor's copy, brought to the same step, is the same city
	var s: Sim = b.sims[j]; var f: Dictionary = b.follows[j]
	if not f.fresh: return false
	var c := Sim.like(land); c.restore(a.sims[j].save()); var d := Sim.like(land); d.restore(s.save()); var o: Array = f.orders.duplicate(true)
	while d.tick < f.upto: 
		while not o.is_empty() and o[0][0] <= d.tick: var q: Array = o.pop_front(); if not q[1] is int: d._order(q[1])
		d.step()
	if c.tick < d.tick: return false
	return absi(c.tick - d.tick) < 60 and absi(c.people - d.people) < 12
var deep: Refuge
func _land(j: int) -> Variant: return deep if Planet.deep(j) else land
func _init() -> void:
	land = Sim.new(FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array(), 2048, 3072.0); var t0 := Time.get_ticks_msec()
	ok("a join code gives the address back", Link.address(Link.code("83.112.7.201", 24545)) == ["83.112.7.201", 24545] and Link.address(Link.code("8.8.4.4", 24551).to_lower().replace("-", " ")) == ["8.8.4.4", 24551])
	var c0 := Link.code("83.112.7.201", 24545); var slips := 0; for i in 11: if c0[i] != "-": var w := c0; w[i] = "A" if c0[i] != "A" else "B"; slips += 1 if Link.address(w) == Link.address(c0) else 0
	ok("a slip in the code never gives the same address; %s; plain addresses work too" % c0, slips == 0 and Link.address("192.168.1.20") == ["192.168.1.20", Link.PORT] and Link.address("192.168.1.20:3000") == ["192.168.1.20", 3000] and Link.address("hello") == [] and Link.address("") == [])
	ok("private addresses are told from public ones", Link.public("83.1.2.3") and not Link.public("192.168.1.4") and not Link.public("100.72.0.1") and not Link.public("10.0.0.1") and not Link.public(""))
	# the host starts a world and settles
	var h := Realm.world("Ada", "Ada's world"); all.append(h); h.blank = _land; var hl := Link.hosting(h, ["key-of-ada"], true, port); port = hl.port; hl._asked(0, {do = "claim", j = 0, name = "Ada's city"}); h.settle(0, land)
	ok("the host has a camp", h.home() == 0 and h.sims[0].people == 16 and h.rules.ships.size() == 1)
	var g: Array[Realm] = []
	for q in [["Ben", 1], ["Cleo", 2], ["Dan", 3]]:
		var j := join(q[0], "key-of-" + q[0]); if j[2] == null: print("no welcome: ", j[1]); quit(1); return
		var r: Realm = j[0].realm; ok("%s is let in, without a city yet" % q[0], j[2] == false and r.me == q[1]); r.link.tell({do = "claim", j = q[1], name = q[0] + "'s city"}); all.append(r); g.append(r); run(0.4); r.settle(q[1], land); run(0.3)
	var ben := g[0]; var cleo := g[1]; var dan := g[2]
	ok("four players, four cities, everywhere the same", all.all(func(r): return r.rules.cities.map(func(c): return c.who) == [0, 1, 2, 3, -1, -1, -1, -1] and r.here.size() == 4 and r.rules.players.size() == 4)); ok("lands differ: Red Basin air %.1f spice %.1f" % [ben.sims[1].gift.air, ben.sims[1].gift.spice], ben.sims[1].gift.spice == 1.5 and dan.sims[3].gift.air == 1.6 and h.sims[0].gift.air == 1.0)
	var fifth := join("Eve", "key-of-eve"); ok("a fifth is refused: %s" % fifth[1], fifth[1].begins_with("This world is full")); var twice := join("Ben", "key-of-Ben"); ok("the same player can't come twice", twice[1].begins_with("You are already"))
	# the numbers everyone sees
	h.sims[0].money = 20000.0; ben.sims[1].money = 20000.0; cleo.sims[2].money = 9000.0; Town._fresh(h.sims[0]); run(1.4); ok("everyone sees everyone's numbers", dan.sum(0).get("money", 0) >= 20000 and h.sum(1).get("money", 0) >= 20000 and ben.sum(3).get("people", 0) == 16)
	# visiting: Cleo looks at Ben's city while he builds
	cleo.follow(1, true); run(0.5); ok("a visitor gets the city", cleo.shade(1) and cleo.sims.has(1)); var b: Sim = ben.sims[1]
	b.order({do = "road", kind = 1, who = 0, a = Vector2i(224, 262), b = Vector2i(270, 262)}); run(0.3); b.order({do = "zone", who = 0, kind = Sim.HOUSING, area = Rect2i(226, 264, 40, 14)}); b.order({do = "zone", who = 0, kind = Sim.INDUSTRY, area = Rect2i(226, 248, 40, 12)}); run(0.4); b.order({do = "place", who = 0, piece = "spiceworks", at = Vector2i(214, 256)}); run(6.0); h.set_pace(3); run(12.0)
	ok("they watch it grow (%d buildings there, %d here)" % [b.houses.size(), cleo.sims[1].houses.size()], b.houses.size() > 12 and absi(cleo.sims[1].houses.size() - b.houses.size()) < 5 and same(ben, cleo, 1)); ok("a few steps behind, never ahead (%d)" % (b.tick - cleo.sims[1].tick), b.tick >= cleo.sims[1].tick and b.tick - cleo.sims[1].tick < 60)
	ok("nobody else can build there", cleo.send(1, 0, {water = 5}) != "" and not cleo.mine(1)); var kept_: int = b.houses.size(); cleo.sims[1].chance.randi(); cleo.sims[1].money += 77.0; run(3.0); ok("a copy that has gone wrong is put right", cleo.follows[1].fresh and same(ben, cleo, 1) and b.houses.size() >= kept_)
	var t1: Array = ben.link.traffic.duplicate(); for i in 40: cleo.sims[1].money += 3.0; run(0.1)
	ok("a copy that drifts all the time costs little (%d KB in 4 s) and still shows the city" % ((ben.link.traffic[0] - t1[0]) / 1024), ben.link.traffic[0] - t1[0] < 200000 and absi(cleo.sims[1].houses.size() - b.houses.size()) < 5)
	h.follow(1, true); dan.follow(0, true); run(1.0); ok("the host can visit a guest, and a guest the host", h.shade(1) and dan.shade(0)); run(2.0); ok("both stay in step", same(ben, h, 1) and same(h, dan, 0))
	cleo.follow(1, false); run(0.3); h.follow(1, false); run(0.3); ok("when they leave, Ben stops reporting", b.journal == null and not cleo.sims.has(1)); dan.follow(0, false)
	# time belongs to everyone
	dan.set_pace(0); run(0.4); ok("a guest can pause for all: \"%s\"" % ben.word().get("text", ""), all.all(func(r): return r.pace == 0) and ben.word().get("text", "") == "Dan paused the game."); var t := h.rules.tick; run(0.6); ok("and time stands still", h.rules.tick == t and ben.sims[1].speed == 0); cleo.sims[2].speed = 1; run(0.4); ok("a city that asks for normal speed gets it for all", all.all(func(r): return r.pace == 1))
	# or stays as fast as it is, for whoever chose that in their settings
	cleo.keep_pace = true; h.set_pace(3); run(0.4); cleo.sims[2].speed = 1; run(0.4); ok("with \"Keep the speed\" danger in Cleo's city slows nobody down", all.all(func(r): return r.pace == 3) and cleo.sims[2].speed == 3); ben.sims[1].speed = 1; run(0.4); ok("in Ben's city it still does, since Ben did not choose it", all.all(func(r): return r.pace == 1)); cleo.set_pace(0); run(0.4); ok("Cleo can still pause", all.all(func(r): return r.pace == 0)); cleo.keep_pace = false; h.set_pace(1); run(0.4)
	# goods
	ben.sims[1].stock = 300.0; ben.sims[1].keep = 2; var w0: float = h.sims[0].water + h.sims[0].barrels; ok("more than there is can't be sent: %s" % ben.send(1, 0, {spice = 500}), ben.rules.ship_of(1).busy == false); ok("nor more than a freighter holds", ben.send(1, 0, {spice = 500, water = 400}).begins_with("A freighter holds"))
	h.sims[0].keep = 2; h.set_pace(3); var spice0: float = h.sims[0].stock; var why := ben.send(1, 0, {spice = 250, money = 1000}); run(0.4); ok("Ben's freighter leaves %s" % why, why == "" and all.all(func(r): return r.rules.ship_of(1).busy and r.rules.ship_of(1).load.spice == 250) and is_equal_approx(ben.sims[1].stock, 50.0)); ok("it can't be sent twice", ben.send(1, 0, {spice = 10}) != ""); ok("another player can't order it about", (func(): cleo.link.tell({do = "again", ship = 2, on = true}); cleo.link.tell({do = "fly", ship = 2, to = 3, load = {water = 1}}); run(0.4); return h.rules.ship_of(1).again.is_empty() and h.rules.ship_of(1).b == 0).call())
	var need: float = h.rules.trip(1, 0) / 80.0; print("  the flight takes %.1f days" % (h.rules.trip(1, 0) / Sim.DAY)); var hauled: float = h.sims[0].sands.hauled; run(need + 2.0)
	ok("it arrives, once: %d spice, \"%s\"" % [h.sims[0].stock - spice0, h.word().get("text", "")], is_equal_approx(h.sims[0].stock - spice0, 250.0) and h.sims[0].got == 1 and h.rules.mail[0].is_empty()); ok("and counts for the host's next milestone", is_equal_approx(h.sims[0].sands.hauled - hauled, 250.0)); ok("everyone sees it fly home", all.all(func(r): return r.rules.ship_of(1).back or not r.rules.ship_of(1).busy))
	ok("the same spice sent on doesn't count again", (func(): var r := h.send(0, 2, {spice = 200}); run(h.rules.trip(0, 2) / 80.0 + 2.5); return r == "" and is_equal_approx(cleo.sims[2].stock + 0.0, 200.0) or cleo.sims[2].got == 1 and cleo.sims[2].sands.hauled < 1.0).call())
	run(need); dan.sims[3].barrels = 900.0; dan.ask(1, 3, {water = 1}); ben.ask(3, 1, {water = 400}); run(0.4); var plea: Dictionary = dan.word(); ok("Ben asks Dan: \"%s\"" % plea.get("text", ""), plea.get("acts", []).size() == 2); plea.acts[0][1].call(); run(0.4); ok("one press sends it", h.rules.ship_of(3).busy and h.rules.ship_of(3).load.water == 400)
	# into the deep desert
	deep = load("res://tests/refuge.gd").land("d2"); ok("nobody can go before the Citadel", cleo.found(2, 5) != "")
	var c2: Sim = cleo.sims[2]; c2.stage = Stages.LAST; c2.money = 50000.0; c2.barrels = 600.0; c2.people = maxi(c2.people, 60); var hall := c2._add("citadel", 8, 8, 24, 20, 0, Sim.CIVIC, 9, 2, 0); c2.houses[hall].on = true; c2._list()
	why = cleo.found(2, 5); run(0.4); ok("Cleo sends people out %s" % why, why == "" and all.all(func(r): return r.rules.treks.size() == 1 and r.rules.treks[0].to == 5 and r.rules.treks[0].who == 2) and c2.money < 40000.0); ok("only one refuge each, and only one on each place", cleo.found(2, 6) != "" and h.rules.order({do = "found", who = 3, from = 3, to = 5}) == 0)
	h.rules.treks[0].t = h.rules.trek_long(2, 5) - 20.0; h.rules.rev += 1; run(1.5); ok("they arrive, for everyone", all.all(func(r): return r.rules.treks.is_empty() and r.rules.refuge(2) == 5)); var den: Refuge = cleo.settle(5, deep); var spot_: Vector2i = load("res://tests/refuge.gd").seek(den, "hearth", Vector2i(224, 234)); den.order({do = "place", who = 2, piece = "hearth", at = spot_}); run(1.5)
	den.visit_at = 1 << 40; ok("the hearth is lit", den.lit() and den.gift.air == Planet.SITES[5].air); ok("the others know of it: %s, %d people" % [h.sum(5).get("rank", ""), h.sum(5).get("people", 0)], h.sum(5).get("deep", false) and h.sum(5).people == Refuge.PARTY); dan.follow(5, true); run(2.2); ok("and can visit", dan.shade(5) and dan.sims[5] is Refuge and dan.sims[5].lit() and dan.sims[5].houses.size() == den.houses.size())
	den.order({do = "hush", who = 2, on = true}); run(1.5); ok("a visitor sees them lie still", dan.sims[5].hushed); den.order({do = "hush", who = 2, on = false}); dan.follow(5, false); ok("no freighter can go there", ben.send(1, 5, {money = 10}) != "" and h.rules.order({do = "fly", who = 1, ship = 2, to = 5, load = {spice = 0, water = 0, money = 5}}) == 0); run(0.4)
	# leaving and coming back
	var had: int = ben.sims[1].houses.size(); ben.link.close(); all.erase(ben); run(1.0); ok("Ben leaves: \"%s\"" % h.word().get("text", ""), h.here.size() == 3 and cleo.here.size() == 3 and h.kept[1].houses.size() == had); run(h.rules.trip(3, 1) / 80.0 + 3.0); ok("what arrives meanwhile waits for him", h.rules.mail[1].size() == 1)
	cleo.follow(1, true); run(2.2); ok("his resting city can still be visited", cleo.shade(1) and cleo.sims[1].houses.size() == had); var still: int = cleo.sims[1].tick; run(1.0); ok("and rests", cleo.sims[1].tick == still)
	# a convoy from the refuge to the city, with the host in between
	den.stage = 1; den.storm_at = 1 << 40; den.stock = 40.0; den.money = 300.0; den.stir = 0.0; var sold: int = c2.got; ok("Cleo's convoy sets out", den.order({do = "convoy", who = 2, n = 6, spice = 40, thumpers = 1, way = 1, want = {supplies = 30, water = 20, people = 0}}) > 0); for i in 30: if den.abroad.is_empty(): run(1.0)
	run(1.5); ok("everyone sees it on the planet", all.all(func(r): return r.rules.convoys.size() == 1 and r.rules.convoys[0].who == 2)); var cv: Dictionary = h.rules.convoys[0]; cv.more = 1; cv.next = cv.t + 5.0; run(1.5)
	var q_: Dictionary = cleo.asking(); ok("she is asked what to do, and nobody else", not q_.is_empty() and h.asking().is_empty() and dan.asking().is_empty()); dan.answer(cv.id, Convoy.BY_THEMSELVES[cv.ask]); run(0.4); ok("another player's answer counts for nothing", cv.state == "ask"); cleo.answer(cv.id, Convoy.BY_THEMSELVES[cv.ask]); run(0.6); ok("her answer reaches the host", cv.state != "ask")
	cv.state = "go"; cv.hold = 0; cv.more = 0; cv.next = 1e9; cv.t = Convoy.span(h.rules, cv) - 10.0; h.rules.rev += 1; run(5.0); ok("the city buys the spice and loads the convoy once", c2.got == sold + 1 and cv.back and cv.supplies == 30.0)
	cv.more = 0; cv.next = 1e9; cv.t = Convoy.span(h.rules, cv) - 10.0; h.rules.rev += 1; run(4.0); ok("it comes home", den.got == 1 and den.abroad.is_empty() and all.all(func(r): return r.rules.convoys.is_empty())); run(1.5); ok("and the host forgets the delivery", h.rules.mail.get(5, []).is_empty())
	# the world is saved and opened again by the host
	var saved := bytes_to_var(var_to_bytes({rules = h.rules.save(), cities = h.cities(), keys = hl.keys})) as Dictionary; ok("the whole world fits in a file of %d KB" % (var_to_bytes(saved).compress(FileAccess.COMPRESSION_ZSTD).size() / 1024), saved.cities.size() == 5); var ended := [""]; dan.link.ended.connect(func(w: String) -> void: ended[0] = w); hl.close(); all.erase(h); run(0.5); ok("guests hear that the host has left: \"%s\"" % ended[0], ended[0].begins_with("The host has closed")); all.clear()
	var h2 := Realm.world("Ada", "Ada's world"); h2.rules.restore(saved.rules); h2.kept = saved.cities; h2.blank = _land; port += 20; var hl2 := Link.hosting(h2, saved.keys, true, port); port = hl2.port; h2.settle(0, land); all.append(h2); run(0.2)
	var back := join("Ben", "key-of-Ben"); var ben2: Realm = back[0].realm; all.append(ben2); ok("Ben comes back to his own city", back[2] == true and ben2.me == 1); ben2.settle(1, land); run(0.5); ok("with everything he built, and the water that waited (%d in barrels, %d buildings of %d)" % [ben2.sims[1].barrels, ben2.sims[1].houses.size(), had], absi(ben2.sims[1].houses.size() - had) < 3 and ben2.sims[1].got >= 1 and ben2.sims[1].water + ben2.sims[1].barrels > 300.0); run(1.5); ok("which is unloaded only once", h2.rules.mail[1].is_empty())
	# rubbish on the line
	var n0: int = h2.sims[0].houses.size(); for m in [{do = "city", j = 0, size = 5, data = PackedByteArray([1, 2, 3])}, {do = "city", j = 1}, {do = "claim"}, {do = "claim", j = 2, name = "x"}, {do = "pace", to = "fast"}, {do = "fly", ship = "a"}, {do = "ask", to = 9}, {do = "sum", j = 0, sum = {money = 5}}, {do = "live", j = 1}, {do = "watch", j = 77, on = true}, {no = 1}]: ben2.link._say(1, m)
	ben2.link.peer.put_packet(PackedByteArray([9, 9, 9])); run(0.6); ok("rubbish and tricks change nothing", h2.sims[0].houses.size() == n0 and h2.rules.cities[2].who == 2 and h2.sum(0).money != 5 and h2.here.size() == 2)
	var a := Planet.alone(); ok("playing alone, you start with one city", a.held(0) == [0] and a.ships.size() == 1); a.claim(1, 0, "Second"); ok("an old world with two still has both", (func(): var o := Planet.new(); o.restore(a.save()); return o.held(0) == [0, 1] and o.ships.size() == 2).call())
	var tr: Array = ben2.link.traffic; print("  %.0f s; Ben's line: %d KB out, %d KB in" % [(Time.get_ticks_msec() - t0) / 1000.0, tr[0] / 1024, tr[1] / 1024]); hl2.close(); print("COOP OK" if bad == 0 else "COOP: %d FAILED" % bad); quit()
