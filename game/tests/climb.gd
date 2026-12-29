extends SceneTree
## How long a patient player needs from camp to capital:  Godot --headless --path game --script res://tests/climb.gd -- days=200 nerve=4 seed=7 [every=20]
func _init() -> void:
	var a := {days = "200", nerve = "4", seed = "7", every = "0", orders = "0", most = "2", stop = "1", limit = "85"}; for x in OS.get_cmdline_user_args(): var q := x.split("="); a[q[0]] = q[1]
	var s := Sim.new(FileAccess.get_file_as_bytes("res://assets/near_h.bin").to_float32_array(), 2048, 3072.0); s.chance.seed = int(a.seed); s.start_camp(); Town.nerve = float(a.nerve); Town.climbing = true; Town.orders = int(a.orders); Town.most = int(a.most)
	Town.plan(s); var was := 0; var at := [0]; var t0 := Time.get_ticks_msec()
	for d in int(a.days):
		Town.grow(s, Sim.DAY)
		if s.stage != was: was = s.stage; at.append(s.day()); print("seed %s  %-10s day %3d  people %d  money %d  spice %d (%d a day, pays %d)  works %d rigs %d lost %d  water %d/%d" % [a.seed, s.rank().name, s.day(), s.people, s.money, s.sands.hauled, s.sands.hauled / s.day(), s.spice_pay(), s.yards.size(), s.sands.rigs.size(), s.sands.lost, s.used, s.made])
		elif int(a.every) and s.day() % int(a.every) == 0: print("    day %d people %d/%d idle %d money %d (%+d, spice %+d) hauled %d fields %d works %d rigs %d ships %d lost %d want %s %s %s" % [s.day(), s.people, s.homes, s.idle, s.money, s.steady, s.spice_pay(), s.sands.hauled, s.sands.fields.size(), s.yards.size(), s.sands.rigs.size(), s.sands.ships.size(), s.sands.lost, s.want.map(func(v): return snappedf(v, 0.1)), s.news().map(func(n): return n[1]), Town.left.roads.size()])
		if s.stage == Stages.LAST and a.stop == "1" and s.built_any("citadel") or Time.get_ticks_msec() - t0 > int(a.limit) * 1000: break
	print("END seed %s: %s on day %d, %d people, %d money, lost %d, %d s  %s" % [a.seed, s.rank().name, s.day(), s.people, s.money, s.sands.lost, (Time.get_ticks_msec() - t0) / 1000, s.sands.tally]); quit()
