extends SceneTree
## Tests of the city's rules, no window needed:  Godot --headless --path game --script res://tests/rules.gd
var bad := 0
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
func world() -> Sim:
	var s := Sim.new(FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array(), 2048, 3072.0); s.start_camp(); s.stage = Stages.LAST; return s
func plan(s: Sim, who := 0) -> void:
	s.order({do = "road", who = who, kind = 1, a = Vector2i(224, 262), b = Vector2i(270, 262)}); s.order({do = "road", who = who, kind = 1, a = Vector2i(224, 262), b = Vector2i(178, 262)})
	s.order({do = "zone", who = who, kind = Sim.HOUSING, area = Rect2i(178, 264, 40, 14)}); s.order({do = "zone", who = who, kind = Sim.INDUSTRY, area = Rect2i(228, 264, 30, 14)}); s.order({do = "zone", who = who, kind = Sim.TRADE, area = Rect2i(228, 248, 30, 12)})
	for x in [184, 194, 204, 246, 256, 266]: if s.order({do = "place", who = who, piece = "airwell", at = Vector2i(x, 258)}) == 0: print("  refused well ", x, " ", s.plot("airwell", Vector2i(x, 258)))
## Every rule that must hold at any moment.
func sound(s: Sim) -> String:
	var homes := 0; var jobs := 0; var cells := 0; var people := 0; var hold := Sim.TANK
	for id in s.houses:
		var h: Dictionary = s.houses[id]; homes += h.homes; jobs += h.jobs; people += h.people; hold += Sim.WORKS[h.piece].store if h.kind == Sim.WATER else 0.0
		if h.people < 0 or h.people > h.homes: return "building %d holds %d of %d" % [id, h.people, h.homes]
		for j in range(h.z, h.z + h.d): for i in range(h.x, h.x + h.w):
			var k: int = j * Sim.N + i; cells += 1
			if s.built[k] != id: return "building %d lost a cell" % id
			if s.road[k]: return "building on a road"
			if h.kind < Sim.CAMP and s.zone[k] != h.kind: return "building outside its zone"
			if h.kind != Sim.CAMP and not s.ok[k]: return "building on a cliff"
	var full := 0; for k in s.built: full += 1 if k else 0
	return "" if full == cells and homes == s.homes and jobs == s.jobs and people == s.people and is_equal_approx(hold, s.holds) and s.water >= 0.0 and s.water <= s.holds else "counts are off"
func _init() -> void:
	var t := Time.get_ticks_msec(); var s := world(); print("setup %d ms, buildable %.0f%%" % [Time.get_ticks_msec() - t, 100.0 * s.ok.count(1) / s.ok.size()])
	ok("camp stands on good land", s.houses.values().all(func(h): return range(h.w * h.d).all(func(n): return s.ok[(h.z + n / h.w) * Sim.N + h.x + n % h.w] == 1)))
	ok("camp road is joined to the pad", s.linked[250 * Sim.N + 224] == 1)
	ok("nothing grows without zones", (func(): for i in 500: s.step(); return s.houses.size() == 6).call())
	ok("road through the pad is refused", s.order({do = "road", kind = 1, a = Vector2i(200, 234), b = Vector2i(240, 234)}) == 0)
	ok("road over a cliff is refused", s.order({do = "road", kind = 1, a = Vector2i(224, 262), b = Vector2i(224, 10)}) == 0)
	ok("a bent drag makes two legs", Sim.road_parts(Vector2i(10, 10), Vector2i(30, 20), 1).size() == 2 and Sim.road_parts(Vector2i(10, 10), Vector2i(30, 10), 1).size() == 1)
	ok("the camp starts with 16 settlers", s.people == 16 and s.homes == 16)
	plan(s); var worst := 0; var fault := ""; var seen := [0, 0, 0, 0, 0]
	for i in 9000:
		var a := Time.get_ticks_usec(); s.step(); worst = maxi(worst, Time.get_ticks_usec() - a)
		if i % 1000 == 0 and fault == "": fault = sound(s)
		if i in [600, 3000, 8999]:
			var c := {}; for h in s.houses.values(): c[[h.kind, h.stage]] = c.get([h.kind, h.stage], 0) + 1
			print("  day %d: %d buildings, people %d of %d homes, jobs %d, idle %d, water made %.0f used %.0f store %.0f  want %s  %s" % [s.day(), s.houses.size(), s.people, s.homes, s.jobs, s.idle, s.made, s.used, s.water, s.want.map(func(v): return snappedf(v, 0.01)), c])
	for h in s.houses.values(): if h.stage < 5: seen[h.stage] += 1
	ok("rules hold while growing %s" % fault, fault == ""); ok("tents give way to stone", seen[2] > 10); print("  slowest step %.2f ms" % (worst / 1000.0))
	var full := 0; var land := 0
	for k in s.wanted: land += 1; full += 1 if s.built[k] else 0
	print("  land used %.0f%%" % (100.0 * full / land))
	var kept := s.save(); var bytes := var_to_bytes(kept).compress(FileAccess.COMPRESSION_ZSTD); print("  save file %d KB" % (bytes.size() / 1024))
	var b := world(); ok("save loads", b.restore(bytes_to_var(bytes.decompress(var_to_bytes(kept).size(), FileAccess.COMPRESSION_ZSTD)))); ok("loaded city is sound", sound(b) == "" and b.houses.size() == s.houses.size() and b.near == s.near and b.homes == s.homes)
	for i in 1500: s.step(); b.step()
	ok("a loaded city carries on exactly the same", var_to_bytes(s.save()) == var_to_bytes(b.save()))
	ok("a broken save is refused", not b.restore({version = 1}) and not b.restore({}))
	var c := world(); var d := world(); plan(c); plan(d)
	for i in 4000: c.step(); d.step()
	ok("two copies given the same commands agree", var_to_bytes(c.save()) == var_to_bytes(d.save()))
	var n := s.houses.size(); s.order({do = "clear", area = Rect2i(170, 262, 50, 20)}); ok("clearing takes buildings, zone and road", s.houses.size() < n and sound(s) == "" and s.zone[270 * Sim.N + 190] == 0 and s.road[262 * Sim.N + 190] == 0)
	s.order({do = "clear", area = Rect2i(0, 0, 448, 448)}); ok("clearing everything leaves the camp", s.houses.size() == 6 and s.wanted.is_empty() and s.homes == 16)
	plan(s, 0); s.order({do = "road", kind = 1, who = 0, a = Vector2i(100, 300), b = Vector2i(140, 300)}); s.order({do = "zone", kind = 1, who = 0, area = Rect2i(100, 302, 40, 10)})
	for i in 1000: s.step()
	ok("nothing grows on a road that goes nowhere", range(100, 140).all(func(i): return s.built[304 * Sim.N + i] == 0))
	s.order({do = "clear", area = Rect2i(222, 255, 4, 4)}); ok("cutting the road stops growth beyond it", s.wanted.is_empty())
	s.order({do = "speed", to = 0}); var at := s.tick; for i in 60: s.run(0.016)
	ok("pause stops time", s.tick == at)
	s.order({do = "speed", to = 2}); for i in 60: s.run(1.0 / 60)
	ok("speed 3x runs 30 steps a second", absi(s.tick - at - 30) <= 1)
	print("RULES OK" if bad == 0 else "RULES: %d FAILED" % bad); quit(bad)
