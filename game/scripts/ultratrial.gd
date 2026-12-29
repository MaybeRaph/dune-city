class_name UltraTrial
## One round of tuning the Ultra setting:  art/godot.sh -- bench=ultra game=1 ticks=9000 res=2560x1440 out=DIR ultra=1 u.lamp=4
## Fixed views at fixed hours, always the same. For each: a picture, the same picture a moment later (what differs between them is flicker), and how long a frame takes.
## art/ultra_score.py turns the pictures into numbers.
const VIEWS := {A = [0.55, 0.24, 150.0, -10.0, 40.0], B = [0.35, 0.42, 460.0, 0.0, 20.0], C = [0.35, 0.60, 1150.0, 0.0, 20.0], D = [0.35, 0.75, 2400.0, 0.0, 0.0], S = [1.75, 0.16, 330.0, 40.0, 60.0], T = [1.75, 0.13, 170.0, -150.0, 60.0], U = [1.55, 0.20, 420.0, -260.0, 120.0]} # S, T and U look into the low sun: over the plain, down a street, over the roofs
static func run(m: Node) -> void:
	if m.args.has("check"): await check(m); return
	if m.args.has("save"): # a real city, always from a copy of a save (with game=empty)
		m.save_file = m.args.save; m.menu("user://settings_test6.cfg"); m.begin()
		while not m.globe.ready: await m.get_tree().process_frame
		m.title.on = false; m.title.visible = false; m.sim.speed = 0
	var out: String = m.args.get("out", "/tmp"); m.args["grain"] = "0"; m.film(1.0); Engine.max_fps = 0; var tree := m.get_tree(); var row := []
	for s in m.args.get("views", "A:low,B:low,D:low,S:low,A:night,B:night,C:night,D:night,B:day").split(","):
		var q: PackedStringArray = s.split(":"); var v: Array = VIEWS[q[0]]; m.apply_preset(q[1])
		for i in 36: m._pose(v[0], v[1], v[2], Vector3(v[3], 0, v[4])); await RenderingServer.frame_post_draw
		var shots := []; for k in 2:
			for i in 3: m._orbit(); await RenderingServer.frame_post_draw
			shots.append(m.vp.get_texture().get_image())
		var t := Time.get_ticks_usec(); for i in 36: m._orbit(); await RenderingServer.frame_post_draw
		var still := (Time.get_ticks_usec() - t) / 36000.0; t = Time.get_ticks_usec(); for i in 20: m.yaw += 0.004; m._orbit(); await RenderingServer.frame_post_draw
		var moving := (Time.get_ticks_usec() - t) / 20000.0; row.append("%s_%s %.2f %.2f" % [q[0], q[1], still, moving]); shots.append(m.vp.get_texture().get_image()) # just after turning: what the rays look like before they have settled
		for k in 3: shots[k].convert(Image.FORMAT_RGB8); shots[k].save_png("%s/%s_%s%s.png" % [out, q[0], q[1], ["", "_again", "_turned"][k]])
	for r in row: print("TRIAL ", r)
	print("TRIAL memory %d MB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576)); tree.quit()
## The checks:  -- bench=ultra check=1 game=1 ticks=9000 res=1280x720.  Everything here must hold on any graphics card; rt=0 plays one that cannot trace light.
static var bad := 0
static func say(good: bool, what: String) -> void:
	bad += 0 if good else 1; print("ULTRA %s  %s" % ["pass" if good else "FAIL", what])
static func rest(m: Node, n: int) -> void:
	for i in n: m._orbit(); await RenderingServer.frame_post_draw
static func look(m: Node, v: Array) -> void:
	for i in 24: m._pose(v[0], v[1], v[2], Vector3(v[3], 0, v[4])); await RenderingServer.frame_post_draw
static func pic(m: Node) -> Image:
	var im: Image = m.vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); return im
static func memory() -> float: return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0
static func apart(a: Image, b: Image) -> float: # mean difference, in steps of 255
	var p := a.get_data(); var q := b.get_data(); var s := 0.0; var n := 0
	for i in range(0, p.size(), 97): s += absi(p[i] - q[i]); n += 1
	return s / n
static func warm(im: Image) -> float: # lit windows, in points for each million of the picture
	var p := im.get_data(); var n := 0
	for i in range(0, p.size(), 3):
		if p[i] > 90 and p[i] > p[i + 2] * 1.6: n += 1
	return 3e6 * n / p.size()
static func check(m: Node) -> void:
	m.args["grain"] = "0"; m.film(1.0); Engine.max_fps = 0; m.fine.turn(false); m.apply_preset("night"); await look(m, VIEWS.C); await rest(m, 20); var plain := pic(m); var had := memory()
	m.fine.turn(true); await rest(m, 60); var d := apart(plain, pic(m)); say(d > 0.5, "switched on, the picture changes (by %.2f of 255)" % d); print("ULTRA       light is traced: %s, video memory %d MB, %d MB more than Standard" % [m.fine.traced(), memory(), memory() - had])
	m.fine.turn(false); await rest(m, 40); d = apart(plain, pic(m)); say(d < 0.35, "switched off, it is Standard again (differs by %.3f)" % d)
	var first := 0.0
	for i in 8:
		m.fine.turn(true); await rest(m, 14); m.fine.turn(false); await rest(m, 6)
		if i == 1: first = memory()
	say(memory() - first < 12.0, "eight times on and off leaves nothing behind (%.1f MB)" % (memory() - first)); m.fine.turn(true); await rest(m, 60)
	var row := []
	for far in [460.0, 800.0, 1150.0, 1700.0, 2400.0]: await look(m, [0.35, 0.6, far, 0.0, 20.0]); await rest(m, 16); row.append(roundi(warm(pic(m))))
	say(row.min() > 60, "the city's windows can be seen at night from every distance (warm points in a million: %s)" % [row])
	await look(m, VIEWS.C); await rest(m, 40); var was := pic(m); var most := 0.0
	for i in 6: await rest(m, 5); var im := pic(m); most = maxf(most, apart(was, im)); was = im
	say(most < 0.8, "a still view holds still (changes by at most %.2f)" % most)
	var n: int = m.city.items.size(); var lamps: int = m.fine.lamps.total; var kind := 0; var many := 0
	for k in m.fine.lamps.many.size():
		if m.fine.lamps.many[k] > many: many = m.fine.lamps.many[k]; kind = k
	for i in 30: m.city.add(900001 + i, kind, Transform3D(Basis(), Vector3(-300 + i * 18, 0, 420)), 0.5)
	m.city.flush(); await rest(m, 70); var more: int = m.fine.lamps.total
	for i in 30: m.city.remove(900001 + i, true)
	m.city.flush(); await rest(m, 70); say(more == lamps + 30 * many and m.fine.lamps.total == lamps and m.city.items.size() == n, "lamps come and go with their houses (%d, %d, %d)" % [lamps, more, m.fine.lamps.total])
	for p in m.PRESETS.keys():
		m.apply_preset(p); await rest(m, 10); var s := pic(m); s.resize(64, 36); var lo := 1.0; var hi := 0.0
		for y in 36:
			for x in 64: var v := s.get_pixel(x, y).get_luminance(); lo = minf(lo, v); hi = maxf(hi, v)
		say(hi > 0.06 and lo < 0.985 and hi - lo > 0.03, "%s: neither black nor burnt out (%.2f to %.2f)" % [p, lo, hi])
	print("ULTRA %s" % ("all good" if bad == 0 else "%d FAILED" % bad)); m.get_tree().quit()
