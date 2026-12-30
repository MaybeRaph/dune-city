extends SceneTree
## The rules of a refuge in the deep desert, on all four lands:  Godot --headless --path game --script res://tests/refuge.gd [-- maps=DIR]
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
static func land(pre: String) -> Refuge: return Refuge.new(FileAccess.get_file_as_bytes("res://assets/%snear_h.z" % pre).decompress(2048 * 2048 * 4, FileAccess.COMPRESSION_DEFLATE).to_float32_array(), 2048, 3072.0)
## The nearest spot to a point where a piece fits. safe: 1 only out of the worm's reach, -1 only within it.
static func seek(s: Refuge, piece: String, from: Vector2i, safe := 0, far := 70) -> Vector2i:
	for r in range(0, far):
		for t in maxi(r * 6, 1):
			var a := t * TAU / maxf(r * 6, 1.0); var c := from + Vector2i(roundi(cos(a) * r), roundi(sin(a) * r)); if not Rect2i(8, 8, Sim.N - 16, Sim.N - 16).has_point(c): continue
			if s.built[c.y * Sim.N + c.x]: continue
			var f := s.plot(piece, c); if f.why == "" and (safe == 0 or f.sand == (safe < 0)): return c
	return Vector2i(-1, -1)
static func put(s: Refuge, piece: String, safe := 0) -> bool:
	var h: Dictionary = {}; for q in s.houses.values(): if q.piece == "hearth": h = q
	var c := seek(s, piece, Vector2i(h.x + 3, h.z + 3) if not h.is_empty() else Vector2i(224, 234), safe); return c.x >= 0 and s.order({do = "place", piece = piece, at = c}) > 0
static func fill(s: Refuge, n: int) -> void: # homes with people in them
	for i in n: put(s, "veil")
	s.people = 0; for h in s.houses.values(): h.people = h.homes; s.people += h.homes
static func go(s: Refuge, days: float) -> void: for i in int(days * Sim.DAY): s.step()
static func start(b: Refuge, j: int) -> Refuge: var s: Refuge = Sim.like(b); s.start_camp(); var p: Dictionary = Planet.SITES[j]; s.gift = {air = p.air, spice = 1.0, work = p.work, quiet = p.quiet}; return s
## What a sensible player would do, once a tenth of a day.
static func play(s: Refuge, days: float, care := true) -> void:
	for t in int(days * 10):
		if s.opened("stillhouse") and not s.built_any("stillhouse") and s.people > 70 and s.money >= 90: put(s, "stillhouse", 1) or put(s, "stillhouse")
		elif s.opened("rockhall") and s.money > 190 and s.homes - s.people < 12: put(s, "rockhall")
		elif s.usual - s.used < 14.0 and s.money >= 30: put(s, "dewsnare", 1)
		elif not s.built_any("crafthall") and s.money >= 110: put(s, "crafthall", 1) or put(s, "crafthall")
		elif care and s.loud > s.bears() * 0.9 and s.money >= 25 and s.houses.values().any(func(h): return s._heard(h) > 1.0 and s._calm(Rect2i(h.x, h.z, h.w, h.d)) == 1.0):
			for h in s.houses.values(): if s._heard(h) > 1.0 and s._calm(Rect2i(h.x, h.z, h.w, h.d)) == 1.0: var c := seek(s, "shadenet", Vector2i(h.x + 2, h.z + 2), 0, 14); if c.x >= 0: s.order({do = "place", piece = "shadenet", at = c}); break
		elif s.opened("stillhouse") and s.houses.values().filter(func(h): return h.piece == "stillhouse").size() * 45 < s.people - 20 and s.money >= 90: put(s, "stillhouse", 1)
		elif s.water > s.holds * 0.9 and s.money > 200 and s.holds < s.people * 6: put(s, "deepcistern")
		elif (s.homes - s.people < 4 or s.exposed() > 0) and s.money >= 45: put(s, "burrow", 1) or put(s, "burrow")
		elif s.steady < 30.0 and s.people > 60 and s.money > 160: put(s, "crafthall", 1) or put(s, "crafthall")
		if care: s.order({do = "hush", on = s.sands.worm.get("state", "") == "hunt" and s.target > 0 or s.hushed and s.stir > 0.5})
		go(s, 0.1)
func _init() -> void:
	var maps := ""; for a in OS.get_cmdline_user_args(): if a.begins_with("maps="): maps = a.substr(5)
	var t0 := Time.get_ticks_msec(); var lands: Array[Refuge] = [null, null, null, null]; WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: lands[i] = land("d%d" % (i + 1)), 4)); print("REFUGE four lands read in %d ms" % (Time.get_ticks_msec() - t0))
	for i in 4:
		var b := lands[i]; var n := 0; var safe := 0
		for k in Sim.N * Sim.N: if b.ok[k] and Refuge._at(k).distance_to(Stages.CENTRE) < 560.0: n += 1; safe += 1 - b.open_sand[k]
		if maps != "":
			var im := Image.create_empty(Sim.N, Sim.N, false, Image.FORMAT_RGB8)
			for k in Sim.N * Sim.N:
				var h := clampf(0.4 + b.high[k] * 0.006, 0.0, 1.0); var c := Color(h, h, h)
				if b.ok[k]: c = c.lerp(Color(0.2, 0.7, 0.4), 0.4)
				if b.open_sand[k]: c = c.lerp(Color(0.9, 0.2, 0.1), 0.35)
				if b.cliff[k]: c = Color(0.1, 0.08, 0.08)
				im.set_pixel(k % Sim.N, k / Sim.N, c)
			im.save_png("%s/reach_d%d.png" % [maps, i + 1])
		print("REFUGE d%d: %d cells to build on, %d%% of them out of the worm's reach" % [i + 1, n, 100 * safe / maxi(n, 1)]); var s := start(b, i + 4)
		ok("nothing happens before the hearth is lit", s.people == 24 and s.water == 200.0 and s.news()[0][1] == "hearth" and s.order({do = "place", piece = "burrow", at = Vector2i(224, 234)}) == 0)
		go(s, 1.0); ok("the party waits for it", s.people == 24 and s.water == 200.0); ok("the hearth finds a place", put(s, "hearth", 1) or put(s, "hearth")); ok("and the party puts up its tents (%d people, %d homes)" % [s.people, s.homes], s.people == 24 and s.homes >= 24)
		play(s, 30.0); print("REFUGE d%d after 30 days: %d people, stage %s, water %d (%+d a day), supplies %d (%+d), shelter %d, noise %.1f of %.1f, pieces %d, lost to storms %d" % [i + 1, s.people, s.rank().name, s.water, s.made - s.used, s.money, s.steady, s.shelter, s.loud, s.bears(), s.houses.size(), s.taken])
		ok("a careful player gets somewhere in 30 days", s.people >= 55 and s.stage >= 1); var hall := seek(s, "rockhall", Vector2i(224, 234), 0, 110) if s.opened("rockhall") else Vector2i.ZERO; if s.opened("rockhall"): print("REFUGE rock hall fits at ", hall)
		var c: Refuge = Sim.like(b); ok("it can be saved and read", c.restore(bytes_to_var(var_to_bytes(s.save()))) and c.people == s.people and c.houses.size() == s.houses.size() and c.shelter == s.shelter and absf(c.holds - s.holds) < 0.01)
		go(s, 3.0); go(c, 3.0); ok("and goes on just the same", c.mark() == s.mark() and absf(c.water - s.water) < 0.01 and c.loud == s.loud)
	# noise and the worm, on the open land
	var s := start(lands[3], 7); s.gift.quiet = 1.0; put(s, "hearth"); s.money = 2000.0; fill(s, 8); for i in 5: put(s, "dewsnare", -1)
	put(s, "crafthall", -1); s.storm_at = 1 << 40; go(s, 0.3); ok("a craft hall in the open is too loud (%.1f of %.1f)" % [s.loud, s.bears()], s.loud > s.bears() * 0.8); for i in 2: put(s, "crafthall", -1)
	var d := 0; while s.sands.worm.is_empty() and d < 40: go(s, 0.1); d += 1
	ok("noise brings a worm after %.1f days, for the loudest piece" % (d * 0.1), s.sands.worm.get("state", "") == "hunt" and s.houses[s.target].piece == "crafthall" and s.cry.size() == 1); var due := s.worm_due(); ok("there is time to act (%d seconds)" % due, due > 25.0 and due < 160.0)
	var c: Refuge = Sim.like(lands[3]); c.restore(s.save()); ok("a hunt can be saved", c.sands.worm == s.sands.worm); s.order({do = "hush", on = true}); go(s, 0.3); ok("lying still shakes it off", s.sands.worm.get("state", "") == "leave" and s.staff == 0.0); go(s, 0.5); ok("and it goes", s.sands.worm.is_empty())
	var had := c.houses.size(); var seen := false; for i in 2400: c.step(); seen = seen or c.sands.worm.get("state", "") == "strike"
	ok("working on costs dearly (%d pieces, %d people left)" % [c.houses.size(), c.people], seen and c.houses.size() < had and c.sands.worm.is_empty()); print("REFUGE said: ", c.cry.map(func(q): return q.text))
	# rock keeps it out
	s = start(lands[2], 6); s.gift.quiet = 0.3; put(s, "hearth", 1); s.money = 3000.0; s.storm_at = 1 << 40; fill(s, 8); for i in 3: put(s, "crafthall", 1)
	for i in 4: put(s, "dewsnare", 1)
	s.stir = 0.99; had = s.houses.size(); d = 0; while s.circling == 0 and d < 60: go(s, 0.1); d += 1
	ok("where rock keeps it out it only circles, and work stops", s.circling > 0 and s.target == 0 and s.houses.size() == had); go(s, 1.0); ok("until it goes", s.circling == 0 and s.sands.worm.is_empty() and s.staff > 0.0)
	# a storm without shelter
	s = start(lands[0], 4); put(s, "hearth", 1); s.money = 5000.0; fill(s, 6)
	for i in 4: put(s, "dewsnare", 1)
	var before := s.people; s.storm_at = s.tick + 10; s.storm_long = 600; go(s, 1.2); print("REFUGE said: ", s.cry.map(func(q): return q.text), " tents ", s.houses.values().filter(func(h): return h.piece == "veil").size()); ok("a storm takes people without shelter (%d of %d), and tents" % [before - s.people, before], s.people < before and s.people >= 24 and s.houses.values().filter(func(h): return h.piece == "veil").size() < 10 and s.cry.size() == 1)
	# the way there
	var p := Planet.alone(); ok("a new game starts with one city", p.held(0) == [0] and p.ships.size() == 1 and p.refuge(0) == -1)
	ok("only bare land in the deep desert can be chosen", p.order({do = "found", who = 0, from = 0, to = 1}) == 0 and p.order({do = "found", who = 0, from = 1, to = 4}) == 0 and p.order({do = "found", who = 0, from = 0, to = 5}) == 1); ok("one refuge for each player", p.order({do = "found", who = 0, from = 0, to = 4}) == 0)
	for j in range(4, 8): print("REFUGE the way to %s: %.1f days" % [Planet.SITES[j].land, p.trek_long(0, j) / Sim.DAY])
	var q := Planet.new(); q.restore(bytes_to_var(var_to_bytes(p.save()))); for i in int(p.trek_long(0, 5)) + 2: p.step()
	ok("they arrive, without a freighter", p.cities[5].who == 0 and p.cities[5].name == "The Long Shadow" and p.ships.size() == 1 and p.treks.is_empty() and p.refuge(0) == 5 and p.held(0)[0] == 0); q.waits = true; for i in int(p.trek_long(0, 5)) + 2: q.step()
	ok("a guest waits for the host's word", q.cities[5].who == -1 and q.treks.size() == 1); q.restore(p.save()); ok("and takes it", q.refuge(0) == 5 and q.treks.is_empty()); ok("no freighter can follow", p.order({do = "fly", who = 0, ship = 1, to = 5, load = {spice = 10}}) == 0)
	print("REFUGE ", "all good" if bad == 0 else "%d FAILED" % bad); quit(1 if bad else 0)
