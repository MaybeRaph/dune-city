extends SceneTree
## How fast a patient player's town grows and earns, a line every other day:  Godot --headless --path game --script res://tests/pace.gd -- days=30 nerve=4 seed=7
func _init() -> void:
	var a := {days = "30", nerve = "4", seed = "7", quiet = "0"}; for x in OS.get_cmdline_user_args(): var q := x.split("="); a[q[0]] = q[1]
	var s := Sim.new(FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array(), 2048, 3072.0); s.chance.seed = int(a.seed); s.start_camp(); s.stage = Stages.LAST; Town.nerve = float(a.nerve)
	Town.plan(s); var worms := 0; var was := false
	for d in int(a.days):
		for i in Sim.DAY / 5: Town.grow(s, 5); var now := not s.sands.worm.is_empty(); worms += 1 if now and not was else 0; was = now
		if s.day() % 2 == 1 and a.quiet == "0": print("day %2d  people %5d/%5d  idle %3d  water %5.0f/%5.0f  | money %6d  taxes-upkeep %+5d  spice %+5d a day | works %d rigs %d fields %d (%d left)  noise %.2f worms %d lost %d  %s" % [s.day(), s.people, s.homes, s.idle, s.used, s.made, s.money, s.steady, s.spice_pay(), s.yards.size(), s.sands.rigs.size(), s.sands.fields.size(), s.sands.fields.reduce(func(n, f): return n + f.left, 0.0), s.sands.noise, worms, s.sands.lost, s.news().map(func(n): return n[1])])
	print("END seed %s nerve %s: people %d money %d rigs %d worms %d in %s, lost %d  %s" % [a.seed, a.nerve, s.people, s.money, s.sands.rigs.size(), worms, "%d days" % s.day(), s.sands.lost, s.sands.tally]); quit()
