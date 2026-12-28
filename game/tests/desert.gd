extends SceneTree
## Tests of money, spice, harvesters and the worm:  Godot --headless --path game --script res://tests/desert.gd
var bad := 0; var heights: PackedFloat32Array
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
func world() -> Sim: var s := Sim.new(heights, 2048, 3072.0); s.start_camp(); s.stage = Stages.LAST; return s
func run(s: Sim, days: float) -> void: for i in int(days * Sim.DAY): s.step()
func said(s: Sim, key: String) -> bool: return s.news().any(func(n): return n[1] == key)
func until(s: Sim, days: float, yes: Callable) -> bool:
	for i in int(days * Sim.DAY):
		s.step(); if yes.call(): return true
	return false
## A camp with a street, homes, a well and a spice works.
func town() -> Sim:
	var s := world(); s.dry_at = 1 << 40; s.storm_at = 1 << 40; for r in [[224, 262, 270, 262], [224, 262, 178, 262]]: s.order({do = "road", kind = 1, a = Vector2i(r[0], r[1]), b = Vector2i(r[2], r[3])})
	s.order({do = "zone", kind = 1, area = Rect2i(178, 264, 44, 12)}); s.order({do = "zone", kind = 2, area = Rect2i(228, 264, 14, 12)}); s.order({do = "place", piece = "airwell", at = Vector2i(200, 258)}); s.order({do = "place", piece = "spiceworks", at = Vector2i(256, 254)}); return s
func copy(kept: Dictionary) -> Sim: var s := world(); s.restore(kept); s.sands.worm.shy = false; s.sands.next_field = 1 << 40; return s
func quiet(s: Sim) -> void: s.sands.wake = 1e9
func near(s: Sim) -> Dictionary: return s.sands.fields.reduce(func(b, f): return f if f.z < b.z else b)
func deep(s: Sim) -> Dictionary: return s.sands.fields.reduce(func(b, f): return f if f.z > b.z else b)
func _init() -> void:
	heights = FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array()
	var s := world(); ok("a new city has a full purse and three spice fields", s.money >= Sim.PURSE and s.sands.fields.size() == 3)
	var flat := 0
	for i in 4000: var x := Sands.LAND.position.x + fmod(i * 73.7, Sands.LAND.size.x); var z := Sands.LAND.position.y + fmod(i * 41.3, Sands.LAND.size.y); if heights[int((z / 3072.0 + 0.5) * 2048) * 2048 + int((x / 3072.0 + 0.5) * 2048)] < 16.0: flat += 1
	ok("spice only comes up in open sand (%d of 4000 spots)" % flat, flat > 3920)
	var m := s.money; s.order({do = "road", kind = 1, a = Vector2i(224, 262), b = Vector2i(270, 262)}); var paid := m - s.money; ok("a road costs money (%d)" % paid, paid > 100 and paid < 300); m = s.money; s.order({do = "road", kind = 1, a = Vector2i(224, 262), b = Vector2i(270, 262)}); ok("drawing over it again is free", s.money == m)
	s.money = 100.0; ok("no money, no well", s.order({do = "place", piece = "airwell", at = Vector2i(250, 258)}) == 0 and s.plot("airwell", Vector2i(250, 258)).why == "money"); ok("and no long road", s.order({do = "road", kind = 2, a = Vector2i(224, 262), b = Vector2i(224, 320)}) == 0)
	run(s, 3); ok("the camp earns a little by itself (%d)" % s.money, s.money > 180)
	s = town(); quiet(s); ok("a spice works comes with a harvester", s.sands.rigs.size() == 1 and s.yards.size() == 1); run(s, 0.2); ok("which waits to be sent, and the game says so", said(s, "waiting"))
	# scout, set down, steer
	var d := s.sands; var f := near(s); var y: int = s.yards[0]; ok("and a ship and a scout flyer", d.ships.size() == 1 and d.flyers.size() == 1)
	var sum := 0.0
	for v in d.loose: sum += v
	for v in d.seam: sum += v
	ok("the sand holds what the fields say (%d)" % sum, absf(sum - d.fields.reduce(func(n, q): return n + q.left, 0.0)) < 2.0)
	ok("nobody knows the veins yet", not f.seen); ok("a scout goes when told", s.order({do = "scout", field = f.id}) == 1); ok("and finds them", until(s, 2, func(): return f.seen)); print("  known after %.0f s" % (s.tick / 10.0 - 20)); ok("then it keeps watch there", until(s, 1, func(): return d.watched(f.x, f.z)))
	var rich := Vector2.ZERO; var most := 0.0
	for i in 400:
		var p: Vector2 = Vector2(f.x, f.z) + Vector2.from_angle(i * 2.4) * f.r * sqrt(i / 400.0) * 0.9; var v := d.under(p.x, p.y)
		if v > most: most = v; rich = p
	ok("a vein is worth finding (%.0f under it, %.0f on average)" % [most, f.full / (PI * f.r * f.r) * PI * 144.0], most > 2.0 * f.full / (f.r * f.r) * 144.0)
	ok("a place without spice is refused", s.order({do = "send", x = f.x, z = f.z + 400.0}) == 0 or not d.field_at(f.x, f.z + 400.0).is_empty()); ok("it goes to the spot it was given", s.order({do = "send", x = rich.x, z = rich.y}) == 1); ok("there is no second one to send", s.order({do = "send", field = deep(s).id}) == 0); ok("a field that isn't there is refused", s.order({do = "send", field = 999}) == 0)
	var r: Dictionary = d.rigs[0]; var t := s.tick; ok("the ship takes it there", until(s, 2, func(): return r.state == Sands.WORK)); print("  on the sand after %.0f s" % ((s.tick - t) / 10.0)); ok("on that spot", Vector2(r.x, r.z).distance_to(rich) < 3.0); ok("the ship goes home", until(s, 1, func(): return d.ship_of(y).state == Sands.DOCKED))
	var from := Vector2(r.x, r.z); var to := from + (Vector2(f.x, f.z) - from).normalized() * 40.0; ok("it can be steered", s.order({do = "drive", rig = r.id, x = to.x, z = to.y}) == 1); ok("and gets there", until(s, 1, func(): return Vector2(r.x, r.z).distance_to(to) < 8.0)); ok("another player can't steer it", s.order({do = "drive", rig = r.id, x = to.x, z = to.y, who = 1}) == 0)
	# steering is worth the trouble
	var hand := world(); hand.restore(s.save()); var lazies: Array[Sim] = []; for q in 4: var w := world(); w.restore(s.save()); w.stage = 1; w.sands.rigs[0].dir += q * TAU / 4; lazies.append(w)
	var hr: Dictionary = hand.sands.rigs[0]
	hand.order({do = "drive", rig = hr.id, x = rich.x, z = rich.y}); var able := world(); able.restore(s.save()); var ar0: Dictionary = able.sands.rigs[0] # before and after crews learn to follow a vein
	var had0: float = r.load
	for q in [hr, ar0] + lazies.map(func(w): return w.sands.rigs[0]): q.load = 0.0; q.worth = 0.0
	had0 = 0.0
	for i in 250:
		if i % 40 == 0: Town.steer(hand, hr)
		hand.step(); able.step(); for w in lazies: w.step()
	var lr := {load = lazies.reduce(func(q, w): return q + w.sands.rigs[0].load, 0.0) / 4.0}
	ok("following the vein gathers more than leaving it alone (%d against %d in 25 s)" % [hr.load - had0, lr.load - had0], hr.load - had0 > (lr.load - had0) * 1.35); ok("a crew that knows how gathers something in between (%d)" % (ar0.load - had0), ar0.load - had0 > (lr.load - had0) * 1.1 and ar0.load <= hr.load + 0.5)
	t = s.tick; s.speed = 1
	for i in 3000:
		if r.state != Sands.WORK: break
		if i % 40 == 0 and not r.called: Town.steer(s, r)
		s.step()
	ok("full, it calls the ship by itself", r.load > Sands.HOLD - 1.0 and r.state == Sands.RIDE); print("  full and lifted after %.0f s" % ((s.tick - t) / 10.0)); m = s.money; ok("the ship brings it home", until(s, 1, func(): return r.state == Sands.HOME)); run(s, 1.5); ok("spice turns into money (%d)" % (s.money - m), s.money - m > 900 and s.spice_pay() > 0); ok("it stays home until it is sent again", r.state == Sands.HOME and said(s, "waiting"))
	for i in 15000:
		if d.field(f.id).is_empty(): break
		if r.state == Sands.HOME and not r.out: Town.sorties(s, [f])
		if i % 40 == 0 and r.state == Sands.WORK and not r.called: Town.steer(s, r)
		s.step()
	ok("a field runs dry in the end (%d of %d left)" % [f.left, f.full], d.field(f.id).is_empty())
	f = d.fields[0]; s.order({do = "send", field = f.id}); until(s, 2, func(): return r.state == Sands.WORK); s.order({do = "back", rig = r.id}); ok("called back with no worm about, it comes home", until(s, 2, func(): return r.state == Sands.HOME))
	s.order({do = "send", field = f.id}); until(s, 2, func(): return r.state == Sands.WORK); s.order({do = "back", rig = r.id}); ok("it can be told to stay after all", s.order({do = "stay", rig = r.id}) == 1 and not r.called); run(s, 0.3); ok("and it does", r.state == Sands.WORK)
	s.order({do = "near", rig = r.id, on = true}); ok("the ship can wait beside it", until(s, 1, func(): var p := d.ship_of(y); return p.state == Sands.AIR and Vector2(p.x - r.x, p.z - r.z).length() < 60.0)); ok("then it is quick (%.0f s)" % d.lift_in(s, r), d.lift_in(s, r) < 11.0)
	s.order({do = "still", rig = r.id, on = true}); var had: float = r.load; run(s, 0.1); ok("lying still it gathers nothing and makes no sound", r.load == had and Sands.loudness(r) == 0.0)
	# the worm
	s = town(); quiet(s); d = s.sands; s.money = 9000.0; s.order({do = "rig", yard = s.yards[0]}); f = deep(s); s.order({do = "scout", field = f.id}); until(s, 2, func(): return f.seen); s.order({do = "send", field = f.id}); s.order({do = "send", field = f.id}); ok("one ship takes them out one after the other", until(s, 1, func(): return d.rigs.filter(func(q): return q.state == Sands.WORK).size() == 1) and d.rigs.any(func(q): return q.state != Sands.WORK)); ok("and both get there", until(s, 2, func(): return d.rigs.all(func(q): return q.state == Sands.WORK)))
	ok("not on the same spot", Vector2(d.rigs[0].x - d.rigs[1].x, d.rigs[0].z - d.rigs[1].z).length() > 40.0); d.wake = 0.1; d.rest = 0; s.speed = 3; ok("noise wakes the worm", until(s, 4, func(): return not d.worm.is_empty())); ok("the game slows down and shouts", s.speed == 1 and (said(s, "worm") or said(s, "tremor")))
	var kept := s.save(); var a := copy(kept); var ar := a.sands.rig(a.sands.worm.rig); a.step(); ok("a scout on watch tells how many seconds are left", said(a, "worm")); print("   ", a.news()[0][2]); var eta := a.sands.worm_in(ar); var lift := a.sands.lift_in(a, ar); print("  worm %.0f s away, ship needs %.0f s" % [eta, lift])
	a.order({do = "near", rig = ar.id, on = true}); a.order({do = "back", rig = ar.id}); for q in a.sands.rigs: if q.id != ar.id: q.load = 0.0; q.called = false # the other one is not on its way home already
	ok("called at once, the harvester gets away", until(a, 2, func(): return ar.state == Sands.RIDE) and a.sands.lost == 0)
	var b := copy(kept); until(b, 3, func(): return b.sands.worm.get("state", "") == "strike"); var folk := [0, 0]; ok("left alone, it is taken", until(b, 1, func(): folk[0] = folk[1]; folk[1] = b.people; return b.sands.lost == 1)); print("  took it after %.0f s; %s" % [(b.tick - s.tick) / 10.0, b.sands.events[-1].text]); ok("with its crew (%d, then %d)" % [folk[0], b.people], b.people <= folk[0] - 4 and b.sands.rigs.size() == 1); ok("the game says so", said(b, "eaten"))
	var c := copy(kept); c.sands.flyers[0].state = Sands.BACK; c.step(); ok("without a scout there is only a trembling", said(c, "tremor") or Vector2(c.sands.worm.x - c.sands.worm.tx, c.sands.worm.z - c.sands.worm.tz).length() < 430.0)
	c = copy(kept); var w := c.sands.worm; var cr := c.sands.rig(w.rig); var side: Vector2 = Vector2(w.x - cr.x, w.z - cr.z).normalized().rotated(0.8) * 300.0; m = c.money; ok("a thumper costs money", c.order({do = "thump", x = clampf(cr.x + side.x, -690, 650), z = clampf(cr.z + side.y, 560, 1440)}) == 1 and c.money == m - Sands.THUMP); ok("and draws the worm away", until(c, 2, func(): return c.sands.tally.has("thumper") or c.sands.lost > 0) and c.sands.lost == 0 and c.sands.wary > 0.0)
	var hid := 0
	for i in 30:
		c.restore(kept); c.sands.worm.shy = false; c.sands.next_field = 1 << 40; c.chance.seed = i
		for q in c.sands.rigs: c.order({do = "still", rig = q.id, on = true})
		until(c, 2, func(): return c.sands.worm.is_empty() or c.sands.lost > 0); hid += int(c.sands.lost == 0)
	ok("lying still often works, not always (%d of 30)" % hid, hid > 12 and hid < 29); ok("the deep is louder, and its spice is worth more", Sands.loudness({still = false, z = 1380.0, load = 0.0}) > 3.0 * Sands.loudness({still = false, z = 620.0, load = 0.0}) and Sands.pure(1380.0) > 1.5); ok("a full harvester is slower to lift", Sands.lift({load = 150.0}) > 2 * Sands.lift({load = 0.0}))
	b.sands.worm = {}; for q in b.sands.rigs.duplicate(): b.sands.rigs.erase(q)
	b.money = 700.0; ok("the next harvester is half price when none is left", b.rig_price() == 600 and b.order({do = "rig", yard = b.yards[0]}) == 1 and b.money == 100.0); b.money = 9000.0; b.order({do = "rig", yard = b.yards[0]}); b.order({do = "rig", yard = b.yards[0]}); ok("three to a works, no more", b.sands.rigs.size() == 3 and b.order({do = "rig", yard = b.yards[0]}) == 0)
	# losing the works
	c = town(); m = c.money; c.order({do = "clear", area = Rect2i(249, 248, 14, 12)}); ok("clearing a spice works gives half back and takes its machines", c.money == m + 1000.0 and c.sands.rigs.is_empty() and c.sands.ships.is_empty() and c.sands.flyers.is_empty() and c.yards.is_empty())
	c = town(); c.order({do = "clear", area = Rect2i(230, 261, 6, 3)}); run(c, 0.1); ok("without its road it stands still, and the game says so", said(c, "lost") and c.order({do = "send", field = c.sands.fields[0].id}) == 0)
	# two copies, a long and rough game
	var p := world(); var q := world(); Town.plan(p); Town.grow(p, 9000); Town.plan(q); Town.grow(q, 9000); ok("two copies agree after 15 days of spice and worms (%d people, %d money)" % [p.people, p.money], var_to_bytes(p.save()) == var_to_bytes(q.save()))
	q = world(); q.restore(p.save()); for i in 2000: p.step(); q.step()
	ok("a loaded city carries on exactly the same", var_to_bytes(p.save()) == var_to_bytes(q.save())); var worst := 0
	for i in 3000: var u := Time.get_ticks_usec(); p.step(); worst = maxi(worst, Time.get_ticks_usec() - u)
	print("  slowest step %.2f ms, save %d KB" % [worst / 1000.0, var_to_bytes(p.save()).compress(FileAccess.COMPRESSION_ZSTD).size() / 1024]); ok("steps stay quick", worst < 2500)
	var old := world().save(); old.version = 2; for k in ["money", "sales", "crew", "sands"]: old.erase(k)
	var o := world(); ok("a city saved before spice loads, with money and spice", o.restore(old) and o.money >= Sim.PURSE and o.sands.fields.size() == 3); run(o, 1); ok("and runs", o.people == 16)
	print("DESERT OK" if bad == 0 else "DESERT: %d FAILED" % bad); quit(bad)
