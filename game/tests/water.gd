extends SceneTree
## Tests of water and people:  Godot --headless --path game --script res://tests/water.gd
var bad := 0; var heights: PackedFloat32Array
func ok(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad += 0 if yes else 1
func world() -> Sim: var s := Sim.new(heights, 2048, 3072.0); s.start_camp(); s.stage = Stages.LAST; return s
func run(s: Sim, days: float) -> void: for i in int(days * Sim.DAY): s.step()
func road(s: Sim, ax: int, ay: int, bx: int, by: int, kind := 1) -> void: s.order({do = "road", kind = kind, a = Vector2i(ax, ay), b = Vector2i(bx, by)})
func zone(s: Sim, kind: int, x: int, y: int, w: int, d: int) -> void: s.order({do = "zone", kind = kind, area = Rect2i(x, y, w, d)})
func well(s: Sim, piece: String, x: int, y: int) -> bool: return s.order({do = "place", piece = piece, at = Vector2i(x, y)}) > 0
func said(s: Sim, key: String) -> bool: return s.news().any(func(n): return n[1] == key)
func small() -> Sim: var s := world(); s.dry_at = 1 << 40; s.storm_at = 1 << 40; road(s, 224, 262, 270, 262); road(s, 224, 262, 178, 262); zone(s, 1, 178, 264, 44, 12); zone(s, 2, 228, 264, 24, 12); zone(s, 3, 228, 250, 24, 10); return s
func line(s: Sim) -> String: return "day %d people %d/%d jobs %d idle %d made %.0f used %.0f store %.0f/%.0f" % [s.day(), s.people, s.homes, s.jobs, s.idle, s.made, s.used, s.water, s.holds]
func _init() -> void:
	heights = FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array()
	var s := world(); ok("the first thing the game says is to draw a road and paint housing", s.news().size() == 1 and said(s, "homes")); run(s, 1); ok("the camp asks for homes", said(s, "homes") and s.people == 16)
	s = small(); run(s, 8); print("  no wells: ", line(s)); ok("shipped water alone holds a hamlet", s.people > 25 and s.people <= 40); ok("and the game says water is what is missing", said(s, "spare"))
	ok("a well far from any road is refused", not well(s, "airwell", 120, 300) and s.plot("airwell", Vector2i(120, 330)).why == "road")
	ok("a well on a road is refused", s.plot("airwell", Vector2i(200, 262)).why == "taken"); s.stage = 1; ok("a great well needs a further stage", s.plot("greatwell", Vector2i(200, 254)).why == "stage" and s.order({do = "place", piece = "greatwell", at = Vector2i(200, 254)}) == 0); s.stage = Stages.LAST
	ok("an air well stands by the road", well(s, "airwell", 200, 258)); ok("and not on top of another", not well(s, "airwell", 203, 258)); ok("a road can't run over it", s.order({do = "road", kind = 1, a = Vector2i(200, 262), b = Vector2i(200, 250)}) == 0)
	run(s, 8); print("  one well: ", line(s)); var one := s.people; ok("one well lets the town grow", one > 80 and one < 170)
	well(s, "airwell", 186, 258); well(s, "airwell", 214, 258); run(s, 8); print("  three wells: ", line(s)); ok("more water, more people", s.people > one * 1.6); ok("nobody stays thirsty", s.short == 0.0)
	var full := s.people; var kept := s.save()
	var l := small(); l.restore(kept); l.order({do = "clear", area = Rect2i(178, 254, 45, 8)}); run(l, 0.5); ok("losing the wells empties the store later, not at once", l.people > full * 0.95); run(l, 5); print("  wells gone: ", line(l)); ok("then people leave", l.people < full * 0.55); ok("and the game says why", said(l, "thirst") or said(l, "spare"))
	run(l, 12); print("  much later: ", line(l)); ok("it settles where the shipped water lasts", l.people <= 45 and l.people >= 20 and l.short < 0.1); ok("empty houses go back to the sand", l.homes < s.homes * 0.6)
	l = small(); l.restore(kept); l.order({do = "clear", area = Rect2i(222, 255, 6, 4)}); ok("cutting the road stops every well", said(l, "lost") and said(l, "cut")); run(l, 6); ok("and the town dries out", l.people < full * 0.6)
	l = small(); l.restore(kept); l.order({do = "clear", area = Rect2i(228, 248, 30, 12)}); l.order({do = "clear", area = Rect2i(228, 264, 30, 14)}); run(l, 0.2); ok("no jobs: the game says so", said(l, "work")); run(l, 8); print("  no jobs: ", line(l)); ok("people without work drift away", l.people < full * 0.9)
	# a dry wind, with and without cisterns
	var a := small(); a.restore(kept); var b := small(); b.restore(kept); road(b, 270, 262, 300, 262); ok("a cistern can be placed %s" % b.plot("cistern", Vector2i(288, 266)), well(b, "cistern", 288, 266)); run(a, 10); run(b, 10); a.dry_at = a.tick + 60; b.dry_at = b.tick + 60; a.dry_long = 1500; b.dry_long = 1500; var pa := a.people; var pb := b.people
	run(a, 0.05); ok("a dry wind is announced", said(a, "wind")); run(b, 0.05); print("  store before it: %.0f and %.0f" % [a.water, b.water]); run(a, 2); run(b, 2); print("  dry wind without a cistern: ", line(a), "\n              with a cistern: ", line(b)); ok("a full cistern carries the town through", b.people >= pb * 0.99); ok("without one, some leave", a.people < pa); run(a, 2); ok("the wind passes", not a.dry() or a.dry_at > a.tick)
	# wells take each other's air
	var free: float = s.plot("airwell", Vector2i(224, 246)).open; ok("crowded air catches less", s.plot("airwell", Vector2i(207, 258)).open < 0.75)
	# saves from before this step
	var old := world().save(); old.version = 1; for h in old.houses: for key in ["people"]: h.erase(key); h.homes = 0; h.jobs = 0
	for key in ["water", "thirsty", "coming", "going", "want", "staff", "dry_at", "dry_long"]: old.erase(key)
	var o := world(); ok("a city saved before this step still loads, with its settlers", o.restore(old) and o.people == 16 and o.homes == 16 and o.jobs == 8); run(o, 2); ok("and runs", o.people == 16)
	print("WATER OK" if bad == 0 else "WATER: %d FAILED" % bad); quit(bad)
