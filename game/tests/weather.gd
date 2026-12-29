extends SceneTree
## Sandstorms, dry winds, damp air and the shared sky:  godot --headless --path game --script res://tests/weather.gd
var bad := 0
func ok(what: String, yes: bool) -> void: print("  pass  " if yes else "  FAIL  ", what); bad += int(not yes)
func world() -> Sim:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/near_h.exr")) if FileAccess.file_exists("res://assets/near_h.exr") else null
	var hn := 256; var h := PackedFloat32Array(); h.resize(hn * hn); if im: pass
	var s := Sim.new(h, hn, 3072.0); s.start_camp(); s.money = 90000.0; s.stage = Stages.LAST; s.dry_at = 1 << 40; s.storm_at = 1 << 40; return s
func run(s: Sim, n: int) -> void: for i in n: s.step()
func said(s: Sim, key: String) -> bool: return s.news().any(func(n): return n[1] == key)
func _init() -> void:
	var s := world(); for r in [[224, 262, 270, 262], [224, 262, 178, 262]]: s.order({do = "road", kind = 1, a = Vector2i(r[0], r[1]), b = Vector2i(r[2], r[3])})
	for x in [232, 246, 206]: s.order({do = "place", piece = "airwell", at = Vector2i(x, 267)})
	s.order({do = "place", piece = "cistern", at = Vector2i(258, 268)}); s.order({do = "place", piece = "spiceworks", at = Vector2i(190, 270)}); run(s, 20)
	# the map says what a well would catch
	for piece in ["airwell", "greatwell"]:
		var t := Time.get_ticks_msec(); var m := Sim.water_map(s.water_job(piece)); t = Time.get_ticks_msec() - t; var far := 0.0; var n := 0; var low := 9.0; var top := 0.0
		for j in range(20, 430, 3):
			for i in range(20, 430, 7): var real: float = s.plot(piece, Vector2i(i, j)).open; var v := m[j * Sim.N + i] / Sim.SHARE; far = maxf(far, absf(real - v)); n += 1; low = minf(low, v); top = maxf(top, v)
		ok("the water map for %s is right on %d spots (off by %.4f at most, %d ms, from %.2f to %.2f)" % [piece, n, far, t, low, top], far < 0.004 and n > 5000)
	var wet := 0; for v in s.damp: wet += int(v > 20)
	ok("damp pockets cover part of the land (%.0f%%)" % (100.0 * wet / s.damp.size()), wet > s.damp.size() * 0.05 and wet < s.damp.size() * 0.4)
	# a storm: announced, wells catch half, nothing flies
	s.sands.wake = 1e9; var f: Dictionary = s.sands.fields[0]; var r: Dictionary = s.sands.rigs[0]
	r.state = Sands.WORK; r.field = f.id; r.x = f.x; r.z = f.z; r.load = 60.0; r.worth = 60.0
	ok("a harvester is out", r.state == Sands.WORK)
	run(s, 10 - s.tick % 10); var full := s.made; s.storm_at = s.tick + 300; s.storm_long = 400; ok("the storm is announced", said(s, "front") and not s.storm()); run(s, 310); ok("it blows", s.storm() and said(s, "storm")); ok("wells catch half (%.0f of %.0f)" % [s.made, full], absf((s.made - Sim.SHIPPED) - (full - Sim.SHIPPED) * 0.5) < 12.0)
	var had: float = r.load; s.order({do = "back", rig = r.id}); run(s, 300); var ship: Dictionary = s.sands.ships[0]; ok("its ship stays home (%d) and the load blows away (%.0f to %.0f)" % [ship.state, had, r.load], ship.state == Sands.DOCKED and r.state == Sands.WORK and r.load < had)
	ok("no scout and no thumper either", s.order({do = "scout", field = f.id}) == 0 and s.order({do = "thump", x = 0.0, z = 900.0}) == 0)
	run(s, 120); ok("it passes, with new spice", not s.storm() and s.storm_at > s.tick + Sim.DAY * 6 and said(s, "calm")); ok("the next one keeps clear of the dry wind", s.storm_at + s.storm_long < s.dry_at or s.storm_at > s.dry_at)
	# never both at once, over years
	var q := Sim.like(s); q.start_camp(); var both := 0; var storms := 0; var winds := 0; var was := false; var blew := false
	for i in Sim.DAY * 30 / Sim.PULSE * 10: q.tick += Sim.PULSE; q._pulse(); both += int(q.storm() and q.dry()); storms += int(q.storm() and not was); winds += int(q.dry() and not blew); was = q.storm(); blew = q.dry()
	ok("in 300 days: %d storms, %d dry winds, never both (%d)" % [storms, winds, both], storms in range(12, 26) and winds in range(18, 45) and both == 0)
	# harvesters left out: about three in ten are buried
	var gone := 0
	for i in 200:
		var d := Sands.new(); var c := Sim.like(s); c.start_camp(); c.chance.seed = i; d.rigs.append({id = 1, yard = 0, who = 0, state = Sands.WORK, field = 0, x = 0.0, z = 900.0, load = 50.0, worth = 50.0, called = false, dry = 0, out = false, path = PackedVector2Array(), still = false}); d.after_storm(c); gone += int(d.rigs.is_empty())
	ok("of 200 left outside, %d are buried" % gone, gone in range(40, 82))
	# saving and copies
	s.storm_at = s.tick + 50; var a := Sim.like(s); a.restore(s.save()); run(s, 700); run(a, 700); ok("a saved city meets the same storm the same way", a.mark() == s.mark() and a.water == s.water and a.storm_at == s.storm_at)
	var old: Dictionary = s.save(); old.erase("storm_at"); old.erase("storm_long"); var o := Sim.like(s); ok("a city from before storms still loads", o.restore(old) and o.storm_at >= o.tick + 3 * Sim.DAY)
	# freighters wait
	var p := Planet.alone(); p.claim(1, 0, "Second"); var guest := Planet.alone(); guest.waits = true; ok("one leaves", p.order({do = "fly", who = 0, ship = 1, to = 1, load = {spice = 0, water = 0, money = 50}}) == 1); guest.restore(p.save())
	var step := func(n: int) -> void: for i in n: var rev := p.rev; p.step(); if p.rev != rev: var t: float = guest.ship(1).t; guest.restore(p.save()); if absf(guest.ship(1).t - t) < 25.0: guest.ship(1).t = t
	var both_ := func(n: int) -> void: for i in n: step.call(1); guest.step()
	p.closed = {0: true}; both_.call(600); ok("a storm at home keeps it on the ground", p.ship(1).wait and p.ship(1).t < Planet.LOAD); p.closed = {}; both_.call(400); ok("then it goes", p.ship(1).t > Planet.LOAD); p.closed = {1: true}; both_.call(int(p.whole(p.ship(1))) + 900)
	ok("a storm at the other end keeps it above, for guests too (%.0f, %.0f)" % [p.ship(1).t, guest.ship(1).t], p.ship(1).wait and not p.ship(1).back and guest.ship(1).get("wait", false) and absf(p.ship(1).t - guest.ship(1).t) < 25.0); p.closed = {}; both_.call(int(Planet.RISE) + 30); ok("then it lands", p.ship(1).back and p.mail.has(1))
	# the sky
	var h := Realm.new(); var g := Realm.new(); h.sims = {}; g.sims = {}; h.sky = 0.5; g.sky = 0.503; h.long = 10.0; g.link = null; for i in 600: h.run(0.1); g.run(0.1); if i % 5 == 0: g.take_sky(h.sky, h.long)
	ok("a minute is a tenth of a ten-minute day (%.3f), and a friend's sky agrees (%.5f)" % [h.sky, absf(h.sky - g.sky)], absf(h.sky - 0.6) < 0.002 and absf(h.sky - g.sky) < 0.0006); h.pace = 0; var at := h.sky; h.run(1.0); ok("it stands still while the game is paused", h.sky == at)
	print("WEATHER OK" if bad == 0 else "WEATHER: %d FAILED" % bad); quit()
