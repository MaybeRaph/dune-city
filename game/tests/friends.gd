extends SceneTree
## How fast the desert people come to trust three kinds of player, and what that is worth:  Godot --headless --path game --script res://tests/friends.gd
const T := preload("res://tests/refuge.gd"); const G := preload("res://tests/gather.gd")
const DAYS := 45
## open: gives what is asked for and goes to their door. thrifty: gives the least that doesn't hurt anyone. hard: sends them away and sells every tooth.
static func live(s: Refuge, how: String) -> String:
	var at := {}; var visits := 0; var teeth := 0; var sold := 0.0; var woke := 0; var hooks := 0; var worm := false; var wove := 0.0; var gifts := 0; var lost := 0; var had := s.teeth; var last := -1
	for t in DAYS * 10:
		var h: bool = s.sands.worm.get("state", "") == "hunt"; if h and not worm: woke += 1
		for f in s.finds: if f.kind in ["teeth", "lost"] and how != "hard" and not h and s.can_gather(f.id) == "": s.order({do = "gather", find = f.id})
		worm = h; var pe := s.people; var su := s.suits; var saves: bool = s.opened("weavehall") and not s.built_any("weavehall") and how != "hard" and s.people > 70
		if saves and s.money < 135.0: T.go(s, 0.1) # nothing else is built until there is one
		else: G.play(s, 0.1)
		lost += maxi(pe - s.people, 0); wove += maxf(s.suits - su, 0.0)
		if s.teeth > had: teeth += s.teeth - had
		if s.visit.get("state", -1) == Refuge.AT_IT and s.visit.id != last:
			visits += 1; last = s.visit.id; var all := Folk.answers(s).filter(func(a): return a.why == ""); all.sort_custom(func(a, b): return a.bond > b.bond)
			match how:
				"open": s.order({do = "reply", how = all[0].how if s.visit.kind != "vow" else "gift" if s.water > 200.0 else "vow"})
				"thrifty": all = all.filter(func(a): return a.bond >= 0.0); all.reverse(); if all.size(): s.order({do = "reply", how = all[0].how})
				"hard": s.order({do = "reply", how = "no"})
		if saves and s.money >= 135.0: T.put(s, "weavehall", 1) or T.put(s, "weavehall")
		if how == "open" and t % 5 == 0:
			if s.water > s.holds * 0.75 and s.gifts < 0.4 and Folk.can_bring(s, "water") == "": gifts += int(s.order({do = "bring", what = "water"}) > 0)
			if s.taught >= 3 and s.hooks == 0 and Folk.can_forge(s) == "": hooks += s.order({do = "forge"})
			elif s.taught < 3 and s.teeth and Folk.can_bring(s, "teeth") == "": s.order({do = "bring", what = "teeth"})
		elif how != "open" and s.teeth: sold += s.teeth * Convoy.TOOTH; Folk.feel(s, Folk.SOLD * s.teeth); s.teeth = 0
		had = s.teeth
		if s.suits > s.people + 12.0: sold += 10.0 * Convoy.CLOTH; s.suits -= 10.0
		for n in range(1, 4): if s.taught >= n and not at.has(n): at[n] = "%.0f" % (t / 10.0)
	return "%s: Known %s, Guests %s, Friends %s, now %s (%.0f). %d visits, %d gifts, %d worms, %d teeth, %d suits woven, %d hooks, sold for %d. %d people, %d lost, water %d (+%d), supplies %d (+%d), spice %d" % [how, at.get(1, "never"), at.get(2, "never"), at.get(3, "never"), Folk.named(s), s.bond, visits, gifts, woke, teeth, wove, hooks, sold, s.people, lost, s.water, s.made - s.used, s.money, s.steady, s.stock]
func _init() -> void: # one after the other: the rules use the other cores themselves
	var lands: Array[Refuge] = [null, null]; WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: lands[i] = T.land(["d1", "d3"][i]), 2))
	for i in 2: for how in ["open", "thrifty", "hard"]:
		var s := T.start(lands[i], [4, 6][i]); if not T.put(s, "hearth", 1): T.put(s, "hearth")
		print("FRIENDS %s %s" % [["d1", "d3"][i], live(s, how)])
	quit()
