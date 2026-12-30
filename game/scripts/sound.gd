class_name Sound extends Node
## Everything the player hears (docs/sounds.md). It finds out by watching the city on screen, the desert, the refuge, the planet and the panels, and never changes any of them:
## a Sim and its `chance` have to come out the same on every computer. Three places tell it something directly: a command and what came of it (main.gd), the messages on screen
## (builder.gd), and the buttons (ui.gd).
## Loops are asked for again every frame (`want`): the loudest get a voice, never more than three of one kind, and everything fades. What plays once goes through play().
const BUSES := ["Surroundings", "Effects", "Menus", "Music"] # Music is still empty
const AIR := 0; const FX := 1; const UI := 2
## name: [bus, loudness in dB]
const LIST := {
	wind_open = [AIR, 2], wind_night = [AIR, 3], wind_rock = [AIR, 0], sand_hiss = [AIR, 0], dry_wind = [AIR, 0], planet = [AIR, 0], storm_far = [AIR, 0], storm_arrive = [AIR, -1], storm_in = [AIR, -2], storm_end = [AIR, 0],
	camp = [AIR, 0], crowd = [AIR, -2], market = [AIR, 0], city_night = [AIR, 0], industry = [AIR, 0], ship_hall = [AIR, 0], wells = [AIR, 0], citadel = [AIR, 0],
	tower_call = [FX, -6], road = [FX, -10], zone = [FX, -14], place = [FX, -8], rise = [FX, -10], clear = [FX, -8], refuse = [FX, -10],
	harvester = [FX, -3], harvester_step = [FX, -10], harvester_start = [FX, -6], harvester_stop = [FX, -6], carrier = [FX, -4], carrier_rise = [FX, -6], carrier_land = [FX, -6], hook = [FX, -6], pull_free = [FX, -6],
	scout = [FX, -3], scout_fold = [FX, 0], thumper_set = [FX, 0], thumper = [FX, -3], spice_found = [FX, 0], spice_in = [FX, 0], freighter = [FX, -4], lander = [FX, -10],
	worm_far = [FX, 0], sand_tremble = [FX, 0], worm_near = [FX, -2], worm_collapse = [FX, -3], worm_strike = [FX, 3], worm_sink = [FX, -3], worm_call = [FX, -14], mount = [FX, -5], worm_ride = [FX, -3],
	refuge_air = [AIR, 0], hearth = [AIR, 2], craft = [AIR, 0], weave = [AIR, -5], dew = [AIR, -6], tent_air = [AIR, 0], walk_party = [FX, 0], walk_soft = [FX, 0], hush = [FX, 0], wreck = [FX, 0], refuge_place = [FX, 0], convoy = [FX, 0], dig_in = [FX, 0],
	folk_come = [FX, 0], folk_door = [FX, 0], trust = [FX, 0], wronged = [FX, 0], teeth = [FX, 0], lost = [FX, -6],
	hover = [UI, 0], click = [UI, 0], click2 = [UI, 0], click3 = [UI, 0], open = [UI, 0], close = [UI, 0], tool = [UI, 0], pause = [UI, 0], note = [UI, -6], friend = [UI, -4], milestone = [UI, -4], warn = [UI, -8], danger = [UI, -6], cargo = [UI, -10]}
const SAME := ["danger", "milestone", "trust", "note", "friend"] # these never vary
## Seconds before the same one may play again. Everything else: 0.12
const GAP := {zone = 0.25, rise = 1.2, clear = 0.5, refuse = 0.3, harvester_step = 0.9, thumper = 0.45, lost = 4.0, hover = 0.05, note = 6.0, warn = 3.0, danger = 20.0, carrier_rise = 0.6, carrier_land = 0.6, spice_found = 3.0, spice_in = 2.0, worm_call = 60.0, dig_in = 2.0, wreck = 3.0, sand_tremble = 20.0}
const VOICES := 24     # with a place, at one time
const LOOPS := 16      # and how many of them loops may take
const ALIKE := 3       # and of one kind, but only two houses rise
const FADE := 1.2
const DUCK := 8.0      # dB the surroundings make room for the worm
const FAINT := 0.004   # below this nobody would hear it
const NOWHERE := Vector3.INF
## The button sounds, the most telling last: one press often does several things, and only one of them is heard.
const PRESSES := ["", "hover", "click", "close", "open", "pause", "tool"]
static var me: Sound
var main: Node; var streams := {}; var voices: Array[Dictionary] = []; var spare := []; var spare_flat := []; var place_: Node3D; var want := {}; var last := {}; var heard := {} # heard: how often each one has played, for tests
var clock := 0.0; var duck := 0.0; var duck_until := 0.0; var levels := [1.0, 1.0, 1.0, 1.0]; var pending := 0; var pointer := Vector2(-1e6, 0)
var city: Sim; var first := true; var was := {}; var quiet_until := 1.0; var told_at := {}; var telling := -9.0
var eye := Vector3.ZERO; var here := 1.0; var out := 0.0; var night := 0.0; var alive := 1.0; var title := true; var den: Refuge
var due := 0.0; var spots: Array[Dictionary] = []; var murmur := 0.0; var crag := 0.0; var crag_now := 0.0; var call_in := 200.0; var ordered_at := -9.0; var panel_at := -9.0
func _init(m: Node) -> void:
	main = m; me = self
	for i in BUSES.size():
		if AudioServer.get_bus_index(BUSES[i]) < 0: AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, BUSES[i]); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	if AudioServer.get_bus_effect_count(0) == 0: var l := AudioEffectHardLimiter.new(); l.ceiling_db = -0.6; AudioServer.add_bus_effect(0, l) # a storm, a worm and a horn together must not crackle
	for n in LIST: ResourceLoader.load_threaded_request(_file(n))
func _ready() -> void: place_ = Node3D.new(); main.world.add_child(place_)
func _exit_tree() -> void: if me == self: me = null
static func _file(n: String) -> String: return "res://assets/sounds/%s.ogg" % n
func _stream(n: String) -> AudioStream: # null while it is still being read
	if not streams.has(n):
		if ResourceLoader.load_threaded_get_status(_file(n)) != ResourceLoader.THREAD_LOAD_LOADED: return null
		streams[n] = ResourceLoader.load_threaded_get(_file(n))
	return streams[n]
## The player's own volumes, 0 to 1: everything, then one for each bus.
func volumes(all: float, air: float, works: float, menus: float) -> void:
	levels = [air, works, menus, 1.0]; _bus(0, all); for i in BUSES.size(): _bus(AudioServer.get_bus_index(BUSES[i]), levels[i])
func _bus(i: int, v: float, down := 0.0) -> void: AudioServer.set_bus_mute(i, v <= 0.0); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v * v, 0.0001)) - down) # squared: half way sounds half as loud
## How much of something is left at this distance: `unit` is how far it carries at full strength, `far` where it is gone.
func near(at: Vector3, unit: float, far: float) -> float: var d := eye.distance_to(at); return minf(unit / maxf(d, 1.0), 1.0) * (1.0 - smoothstep(far * 0.6, far, d))

# ---- voices ----
func loop(key: String, n: String, gain: float, at := NOWHERE, fade := FADE) -> void: if gain > FAINT: want[key + n] = [n, gain, at, fade] # with the name, so that one gives way to another: steps to softer steps
## Plays something once. at: where in the world, or nowhere. from: seconds into it.
func play(n: String, at := NOWHERE, gain := 1.0, unit := 120.0, far := 2500.0, from := 0.0) -> bool:
	if clock < quiet_until and LIST[n][0] != UI or clock - last.get(n, -99.0) < GAP.get(n, 0.12): return false
	if voices.filter(func(v): return v.key == "" and v.name == n).size() >= (2 if n == "rise" else ALIKE): return false
	var g := gain * (near(at, unit, far) if at != NOWHERE else 1.0); if g < FAINT: return false
	var v := _voice("", n, g, at); if v.is_empty(): return false
	if not n in SAME: v.gain *= db_to_linear(randf_range(-2.0, 0.0)); v.p.pitch_scale = randf_range(0.95, 1.05)
	v.unit = unit; v.far = far; v.base = v.gain / maxf(g, 0.0001) * gain; v.level = 1.0; _loud(v); v.p.play(from); last[n] = clock; heard[n] = heard.get(n, 0) + 1
	if LIST[n][0] == FX: telling = clock
	return true
func _voice(key: String, n: String, gain: float, at: Vector3) -> Dictionary:
	var s := _stream(n); if s == null: return {}
	var flat := at == NOWHERE; var p: Node
	if flat: p = spare_flat.pop_back() if spare_flat.size() else AudioStreamPlayer.new()
	else:
		var all := voices.filter(func(v): return not v.flat)
		if all.size() >= VOICES: # the faintest makes way
			var low: Dictionary = all.reduce(func(a, b): return b if b.gain * b.level < a.gain * a.level else a); if low.gain * low.level >= gain: return {}
			_end(low); voices.erase(low)
		if spare.size(): p = spare.pop_back()
		else: # how loud it is here is worked out in near(); the engine only decides which side it comes from
			p = AudioStreamPlayer3D.new(); p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED; p.attenuation_filter_cutoff_hz = 20500; p.panning_strength = 0.8; p.area_mask = 0; p.max_db = 6.0
	if p.get_parent() == null: (self if flat else place_).add_child(p)
	p.stream = s; p.bus = BUSES[LIST[n][0]]; p.pitch_scale = 1.0; if not flat: p.position = at
	var v := {key = key, name = n, p = p, flat = flat, at = at, gain = gain, level = 0.0, fade = FADE, on = true}; voices.append(v); return v
func _loud(v: Dictionary) -> void: v.p.volume_db = linear_to_db(maxf(v.gain * v.level, 0.00001)) + LIST[v.name][1]
func _end(v: Dictionary) -> void: v.p.stop(); v.p.stream = null; (spare_flat if v.flat else spare).append(v.p)
func _mix(dt: float) -> void:
	var on := {}; for v in voices: if v.key != "": on[v.key] = v
	var keys := want.keys(); keys.sort_custom(func(a, b): return want[a][1] * (1.3 if on.has(a) else 1.0) > want[b][1] * (1.3 if on.has(b) else 1.0)) # who plays already keeps playing, unless another is clearly louder
	var alike := {}; var n := 0; var chosen := {}; var began := false
	for key in keys:
		var q: Array = want[key]; var c: int = alike.get(q[0], 0); if c >= ALIKE or q[2] != NOWHERE and n >= LOOPS: continue
		alike[q[0]] = c + 1; n += int(q[2] != NOWHERE); chosen[key] = 1
		if not on.has(key) and not began: began = true; var v := _voice(key, q[0], q[1], q[2]); if not v.is_empty(): v.p.play(randf() * v.p.stream.get_length()); on[key] = v; heard[q[0]] = heard.get(q[0], 0) + 1 # each from a place of its own, so that two never run in step. One in a frame: finding that place takes a moment
	var soft := 1.0 - exp(-dt * 6.0); var keep: Array[Dictionary] = []
	for v in voices:
		if v.key == "":
			if not v.p.playing: _end(v); continue
			if not v.flat: v.gain = lerpf(v.gain, v.base * near(v.at, v.unit, v.far) * here, soft)
		else:
			if chosen.has(v.key): var q: Array = want[v.key]; v.gain = lerpf(v.gain, q[1], soft); v.fade = q[3]; if not v.flat: v.at = q[2]; v.p.position = v.at
			v.level = move_toward(v.level, 1.0 if chosen.has(v.key) else 0.0, dt / v.fade); if v.level <= 0.0 and not chosen.has(v.key): _end(v); continue
		_loud(v); keep.append(v)
	voices = keep

# ---- every frame ----
func _process(dt: float) -> void:
	if main.sim == null or main.cam == null or main.globe == null: return
	dt = minf(dt, 0.1); clock += dt; want.clear(); var s: Sim = main.sim; var waits: bool = main.title != null and main.title.on
	if s != city or waits != title: # another city, or in from the start menu: what is already so there is not news
		first = true; quiet_until = clock + 1.5; if s != city: spots.clear(); due = 0.0; told_at.clear()
		if title and not waits and s.tick < 30 and not s is Refuge: quiet_until = clock; play("lander", _pad(s), 1.0, 400.0, 2500.0, 2.0); quiet_until = clock + 1.5
	city = s; title = waits; den = s as Refuge; eye = main.cam.global_position; out = smoothstep(2400.0, 14000.0, main.dist); here = (1.0 - out) if main.land.visible else 0.0
	var h: float = main.hour(); night = float(main.held == "night") if main.held != "" else 1.0 - smoothstep(0.17, 0.25, h) * (1.0 - smoothstep(0.78, 0.86, h)); alive = 0.0 if s.speed == 0 else 1.0
	due -= dt; if due <= 0.0: due = 0.4; _survey(s)
	crag_now = move_toward(crag_now, crag, dt * 0.6); _air(s, dt); _panels()
	if here > 0.0:
		for q in spots: loop(q.key, q.name, near(q.at, q.unit, q.far) * here * q.gain * (1.0 if q.name in ["wells", "dew", "hearth", "citadel"] else alive * (0.0 if den and den.hushed else 1.0)) * (1.0 - 0.6 * main.storm_now), q.at, 0.35 if alive == 0.0 else 1.0)
		if not waits: _houses(); _worm(s); if den: _refuge()
		if not waits and den == null: _machines(s)
	if not waits: _planet(s)
	_mix(dt); first = false
	if pending: play(["click", "click2", "click3"].pick_random() if PRESSES[pending] == "click" else PRESSES[pending])
	pending = 0; var down := DUCK if clock < duck_until else 0.0; if down != duck: duck = move_toward(duck, down, dt * (30.0 if down > duck else DUCK / 6.0)); _bus(AudioServer.get_bus_index(BUSES[AIR]), levels[AIR], duck)
func _pad(s: Sim) -> Vector3: # where the landers come down
	for id in s.houses: if s.houses[id].piece == "pad": return _ground(s.middle(s.houses[id]))
	return Vector3.ZERO
func _ground(p: Vector2) -> Vector3: return Vector3(p.x, main.land_y(p.x, p.y), p.y)
## True when a value has changed since the frame before. The first look at a city only takes note.
func _new(key: String, v: Variant) -> bool: var old: Variant = was.get(key); was[key] = v; return not first and old != null and old != v

# ---- the air ----
func _air(s: Sim, dt: float) -> void:
	var storm: float = main.storm_now; var clear := 1.0 - out; var dry: float = main.wind_now; var high := lerpf(0.30, 0.55, smoothstep(120.0, 1500.0, main.dist)); var home := 0.0
	if den and den.lit() and here > 0.0: home = 1.0 - smoothstep(150.0, 420.0, eye.distance_to(_ground(den.middle(den.hearth())))); loop("refuge", "refuge_air", home * here * (1.0 - 0.7 * storm))
	var wind := clear * high * (1.0 + 0.6 * dry) * (1.0 - 0.8 * storm) * (1.0 - 0.7 * home)
	loop("day", "wind_open", wind * sqrt(1.0 - night), NOWHERE, 2.0); loop("night", "wind_night", wind * sqrt(night), NOWHERE, 2.0); loop("planet", "planet", out, NOWHERE, 2.0)
	loop("rock", "wind_rock", crag_now * here * 0.8 * (1.0 - storm)); loop("dry", "dry_wind", dry * clear * 0.9 * (1.0 - storm), NOWHERE, 2.0)
	var sand: bool = den != null and home < 0.4 or den == null and main.focus.z > Sands.LAND.position.y - 60.0; if sand: loop("sand", "sand_hiss", (1.0 - smoothstep(110.0, 320.0, main.dist)) * here * (1.0 - storm))
	loop("storm", "storm_in", storm * clear, NOWHERE, 2.0); if title: return
	var ahead := s.storm_at - s.tick; if ahead > 0 and ahead < Sim.DAY: loop("front", "storm_far", (0.12 + 0.88 * pow(1.0 - float(ahead) / Sim.DAY, 1.5)) * here * (1.0 - storm), NOWHERE, 2.0)
	if _new("storm", s.storm()) and here > 0.0: play("storm_arrive" if s.storm() else "storm_end")
	if den and here > 0.0 and alive > 0.0: call_in -= dt; if call_in <= 0.0: call_in = randf_range(180.0, 420.0); play("worm_call")
## What makes a sound of its own in this place, and how many people are about. Now and then is enough: buildings stay where they are.
func _survey(s: Sim) -> void:
	spots.clear(); murmur = 0.0; crag = 0.0; if not main.land.visible: return
	for i in 6: var a := i * TAU / 6.0; crag = maxf(crag, smoothstep(-30.0, 40.0, main.top_at(eye.x + cos(a) * 80.0, eye.z + sin(a) * 80.0) - eye.y))
	if den:
		for h in den.houses.values():
			var n: String = {hearth = "hearth", crafthall = "craft", weavehall = "weave", dewsnare = "dew", deepcistern = "dew", stillhouse = "dew"}.get(h.piece, ""); if n != "": _spot("%s %d" % [n, h.id], n, _ground(den.middle(h)), 60.0, 500.0)
		return
	for id in s.wells: if s.houses[id].piece != "cistern": _spot("well %d" % id, "wells", _ground(s.middle(s.houses[id])), 60.0 if s.houses[id].piece == "greatwell" else 35.0, 500.0)
	for id in s.yards: _spot("yard %d" % id, "ship_hall", _ground(s.middle(s.houses[id])), 70.0, 700.0)
	for id in s.civics: var t: String = s.houses[id].piece; if t in ["shiphall", "citadel"]: _spot("civic %d" % id, "ship_hall" if t == "shiphall" else "citadel", _ground(s.middle(s.houses[id])), 90.0 if t == "shiphall" else 170.0, 900.0)
	if kinds.is_empty(): _sort_kit()
	var busy := {} # the districts, by the groups they are drawn in
	for sq: Vector3i in main.city.groups:
		var q: Array = kinds.get(sq.z, []); if q.is_empty(): continue
		var g: Dictionary = main.city.groups[sq]; var n: float = g.ids.size() * q[1]; var at: Vector3 = g.mid
		if q[0] == Sim.HOUSING: murmur += n * near(at, 260.0, 1900.0)
		else: var b: Array = busy.get_or_add(Vector3i(sq.x, sq.y, q[0]), [0.0, at]); b[0] += n
	for k: Vector3i in busy: _spot("part %s" % k, "market" if k.z == Sim.TRADE else "industry", busy[k][1], 60.0, 700.0, clampf(sqrt(busy[k][0] / 160.0), 0.2, 1.0))
	var town := smoothstep(300.0, 2500.0, s.people); murmur = clampf(sqrt(murmur / 2200.0), 0.0, 1.0)
	town_now = [murmur * (1.0 - town), murmur * town]
var town_now := [0.0, 0.0]; var kinds := {}
func _spot(key: String, n: String, at: Vector3, unit: float, far: float, gain := 1.0) -> void: spots.append({key = key, name = n, at = at, unit = unit, far = far, gain = gain})
func _sort_kit() -> void: # model -> [what lives in it, how many]
	for kind in Sim.GROWS: for step in Sim.GROWS[kind]: for p in step: if not kinds.has(main.city.index[p[0]]): kinds[main.city.index[p[0]]] = [kind, p[3]]
	for p in Sim.HUTS: kinds[main.city.index[p[0]]] = [Sim.HOUSING, p[3]]

# ---- the city ----
func _houses() -> void:
	var lull: float = here * alive * (1.0 - 0.75 * main.storm_now); var fade := 0.35 if alive == 0.0 else 1.5
	if den == null:
		loop("camp", "camp", town_now[0] * lull * 0.7 * (1.0 - 0.6 * night), NOWHERE, fade); loop("crowd", "crowd", town_now[1] * lull * 0.45 * sqrt(1.0 - night), NOWHERE, fade); loop("sleep", "city_night", town_now[1] * lull * 0.6 * sqrt(night), NOWHERE, fade)
	if first or main.city.moving.is_empty(): return
	var ups := []; for q in main.city.moving: if q.up: ups.append(main.city.items[q.id].t.origin)
	for q in main.city.moving:
		if q.t > 0.12: continue
		var at: Vector3 = main.city.items[q.id].t.origin
		if clock - ordered_at < 0.5: continue # the command has been heard already
		if q.up: play("rise", at, 1.0, 130.0, 700.0)
		elif not ups.any(func(u): return u.distance_to(at) < 60.0): play("clear", at, 0.7, 110.0, 600.0) # empty for days: the sand takes it back
## A command the player gave, and what came of it.
func ordered(c: Dictionary, got: int) -> void:
	var what: String = c.get("do", ""); if not what in ["road", "zone", "place", "clear", "send", "thump", "scout", "gather"]: return
	if got == 0: if what != "clear": play("refuse")
	if got == 0 or not what in ["road", "zone", "place", "clear"]: return
	ordered_at = clock; play("refuge_place" if what == "place" and main.sim is Refuge else what)

# ---- spice and machines ----
func _where(id: int, x: float, z: float) -> Vector3: var u: Dictionary = main.desert.units.get(id, {}); return u.last if u.has("last") else _ground(Vector2(x, z))
const SHIPS := {Sands.RISE: "carrier_rise", Sands.LANDING: "carrier_land", Sands.HOOK: "hook"}
func _machines(s: Sim) -> void:
	var d := s.sands; var live := here * alive; var off := 0.35 if alive == 0.0 else 0.8
	for r in d.rigs:
		var at := _where(r.id, r.x, r.z); var on: bool = r.state == Sands.WORK; var k := "rig %d " % r.id; var g := near(at, 120.0, 2500.0) * live
		if on and not r.still and r.load < Sands.HOLD - 0.01 and not s.storm(): loop(k, "harvester", g, at, off)
		if _new(k + "still", on and r.still): if on: play("harvester_stop" if r.still else "harvester_start", at)
		var from: int = was.get(k + "state", r.state); var had: float = was.get(k + "load", 0.0); was[k + "load"] = r.load
		var turned := _new(k + "state", r.state)
		if turned and on: play("harvester_start", at)
		elif turned and r.state == Sands.HOME and from == Sands.RIDE and had > 5.0: play("spice_in", at)
		if on and r.path.size(): if _new(k + "step", int(main.desert.units.get(r.id, {}).get("walk", 0.0) / TAU)): play("harvester_step", at, 1.0, 120.0, 600.0)
	for p in d.ships:
		var at := _where(p.id, p.x, p.z); var k := "ship %d " % p.id; if p.state != Sands.DOCKED: loop(k, "carrier", near(at, 120.0, 2500.0) * live, at, off)
		if _new(k + "state", p.state) and p.state in SHIPS: play(SHIPS[p.state], at)
		if p.state == Sands.HOOK: # it comes free 3.1 s into the sound
			var r := d.rig(p.rig); var soon: bool = not r.is_empty() and r.load > Sands.HOLD * 0.5 and (Sands.lift(r) - p.t) / float(Sim.RATE * maxi(Sim.SPEEDS[s.speed], 1)) <= 3.1; if _new(k + "free", soon) and soon: play("pull_free", at)
		else: was[k + "free"] = false
	for w in d.flyers:
		var at := _where(w.id, w.x, w.z); var k := "flyer %d " % w.id; if w.state != Sands.IN: loop(k, "scout", near(at, 90.0, 1500.0) * live, at, off)
		if _new(k + "state", w.state) and w.state == Sands.IN: play("scout_fold", at, 1.0, 90.0, 900.0)
	var newest: int = d.thumpers.reduce(func(a, q): return maxi(a, q.id), 0); if newest > was.get("thumpers", 0) and not first: var q: Dictionary = d.thumpers[-1]; play("thumper_set", _ground(Vector2(q.x, q.z)))
	was.thumpers = maxi(newest, was.get("thumpers", 0)); _beats(); _events(s)
func _beats() -> void: # each blow of a thumper, as it is drawn
	for id in main.desert.units: var u: Dictionary = main.desert.units[id]; if u.kind == "thumper" and _new("beat %d" % id, u.beat): play("thumper", u.last, 1.0, 30.0 if id < 0 else 130.0, 600.0 if id < 0 else 2500.0)
func _events(s: Sim) -> void:
	var before: Dictionary = was.get("events", {}); var now := {}; was.events = now
	for e in s.sands.events:
		var k := "%d %s %s" % [e.tick, e.key, e.text]; now[k] = 1; if first or before.has(k): continue
		match e.key:
			"seen", "blow": play("spice_found", _ground(Vector2(e.x, e.z)), 1.0, 300.0, 3500.0)
			"spotters": play("tower_call")
			"eaten": play("lost")
			"turned": play("worm_call", NOWHERE, 1.6)

# ---- the worm ----
func _worm(s: Sim) -> void:
	var w := s.sands.worm; var state: String = w.get("state", ""); var from: String = was.get("worm", ""); var turned := _new("worm", state); if w.is_empty(): _back_in(turned, from); return
	var at := _ground(Vector2(w.x, w.z)); was.pit = at; var ridden: bool = w.get("kind", "") == "ride"
	if state in ["hunt", "called"]:
		var left := Vector2(w.tx - w.x, w.tz - w.z).length() if state == "hunt" else 500.0; loop("tremble", "worm_far", (0.3 + 0.7 * (1.0 - smoothstep(150.0, 1100.0, left))) * here * alive, NOWHERE, 2.0)
		loop("ridge", "worm_near", near(at, 200.0, 2600.0) * (1.0 - smoothstep(250.0, 420.0, left)) * here * alive, at, 1.5)
	elif state == "leave": loop("ridge", "worm_near", near(at, 120.0, 1800.0) * 0.5 * (1.0 - clampf(w.t / 90.0, 0.0, 1.0)) * here * alive, at, 1.5)
	elif state == "ride": loop("ride", "worm_ride", near(at, 160.0, 2200.0) * here * alive, at)
	if not turned: return
	if state == "hunt" and from == "": play("sand_tremble")
	elif state == "mount": play("mount", at, 1.0, 110.0, 1400.0)
	elif state == "strike":
		if w.kind == "rig" or den and den.prey: play("worm_strike", at, 1.0, 420.0, 6000.0, maxf(2.15 - 2.4 / maxi(Sim.SPEEDS[s.speed], 1), 0.0)); duck_until = clock + 4.0 # the blow falls as the body breaks through, at any speed
		else: play("worm_collapse", at, 1.0, 300.0, 4000.0); duck_until = clock + 2.0
	elif state == "leave" and not ridden: play("worm_sink", at, 0.7, 200.0, 3000.0)
func _back_in(turned: bool, from: String) -> void: if turned and from == "strike": play("worm_sink", was.get("pit", Vector3.ZERO), 1.0, 300.0, 4000.0)

# ---- the refuge ----
func _refuge() -> void:
	if _new("hushed", den.hushed) and den.hushed: play("hush")
	var bond := Folk.level(den); var before: int = was.get("bond", bond); if _new("bond", bond): play("trust" if bond > before else "wronged")
	var teeth: int = den.teeth; before = was.get("teeth", teeth); if _new("teeth", teeth) and teeth > before: play("teeth")
	if _new("asks", den.visit.get("state", -1) == Refuge.AT_IT) and was.asks: play("folk_come")
	if main.bar and _new("door", main.bar.chosen_door) and main.bar.chosen_door: play("folk_door")
	_beats(); _walkers()
func _walkers() -> void:
	for p: Dictionary in den.parties + ([den.visit] if den.visit else []):
		var u: Dictionary = main.desert.gather.seen.get(p.id, {}); if not u.has("pos"): continue
		var at: Vector3 = u.pos; var k := "party %d " % p.id; var theirs: bool = den.visit and p.id == den.visit.id; var g := near(at, 45.0, 420.0) * here * alive; var goes: float = u.get("walk", 0.0)
		loop(k, "walk_soft" if theirs or p.get("soft", false) else "walk_party", g * goes, at, 0.8); if p.kind == "convoy": loop(k + "sledge", "convoy", g * goes, at, 0.8)
		if u.get("dug", 0.0) > 0.6: loop(k + "tent", "tent_air", near(at, 60.0, 350.0) * here, at)
		if theirs: continue
		if _new(k + "under", den.under(p)) and den.under(p): play("dig_in", at, 1.0, 90.0, 900.0)
		if _new(k + "state", p.state) and p.state == Refuge.AT_IT and p.kind == "gift": play("folk_door", at, 1.0, 120.0, 900.0)
		if p.state == Refuge.AT_IT and alive > 0.0 and not den.hushed and den.find(p.find).get("kind", "") == "wreck": if clock > was.get(k + "pry", clock + 1.0): was[k + "pry"] = clock + randf_range(6.0, 11.0); play("wreck", at, 1.0, 70.0, 700.0)
		if not was.has(k + "pry"): was[k + "pry"] = clock + 1.0

# ---- the planet ----
func _planet(s: Sim) -> void:
	var g: PlanetView = main.globe; var r: Realm = main.realm; if r == null or not g.ready: return
	var mine := r.rules.convoys.filter(func(c): return c.who == r.me).size(); var gone: int = r.rules.ships.filter(func(q): return q.who == r.me and q.busy).size(); var sent: bool = mine > was.get("convoys", mine) or gone > was.get("gone", gone); was.convoys = mine; was.gone = gone
	if sent and not first and clock - panel_at < 2.0: play("cargo")
	if r.shared and _new("friends", r.here.size()) and r.here.size() > was.get("friends then", 9): play("friend")
	was["friends then"] = r.here.size()
	for q in r.rules.ships: if q.busy and g.hull.has(q.id) and g.hull[q.id].has("pos"): loop("freight %d" % q.id, "freighter", near(g.hull[q.id].pos, 260.0, 5000.0) * alive, g.hull[q.id].pos)
	if not g.on or g.bend < 1.0: return
	for c in r.rules.convoys: # hauling along, or as it stands there (convoyview.gd)
		var at := g.to_world(g.seat(c), g.trod.h if g.watch == PlanetView.tag(c) else 0.0); var k := "convoy %d %d " % [c.who, c.id]; var dug: bool = c.state == "hold" and c.said.text.contains("storm"); var clear := near(at, 90.0, 1600.0) * alive; if clear <= FAINT: was.erase(k); continue
		if c.state == "go" and c.way == Convoy.RIDE or c.ask == "tire": loop(k, "worm_ride", clear, at)
		elif c.state == "go": loop(k, "walk_party", clear, at); loop(k + "sledge", "convoy", clear, at)
		if dug: loop(k + "tent", "tent_air", clear, at)
		if _new(k, dug) and dug: play("dig_in", at, 1.0, 150.0, 1600.0)

# ---- panels, messages and buttons ----
func _panels() -> void:
	var b: Builder = main.bar; if b == null: return
	if _new("pace", city.speed) and not title: press("pause")
	if _new("tool", b.tool) and b.tool != "": press("tool")
	var how: String = b.miles.how if b.miles else ""; var turned := _new("miles", how)
	if turned and how == "reached": play("milestone")
	elif turned: press("open" if how != "" else "close")
	if main.cargo and main.cargo.visible or main.trail and main.trail.opened: panel_at = clock
	for q in [["settings", main.opt], ["cargo", main.cargo], ["expedition", main.expedition], ["friends' worlds", main.title.company if main.title else null]]: if q[1] and _new(q[0], q[1].visible): press("open" if q[1].visible else "close")
	if main.trail and _new("trail", main.trail.sheet != null): press("open" if main.trail.sheet else "close")
func press(n: String) -> void: pending = maxi(pending, PRESSES.find(n))
## A button, from anywhere in the interface. A button that is made anew under a resting pointer is not pointed at again.
static func ui(n: String) -> void:
	if me == null: return
	if n == "hover": var at := me.get_viewport().get_mouse_position(); if at.distance_to(me.pointer) < 2.0: return; me.pointer = at
	me.press(n)
const STANDING := ["waiting", "spare", "work", "full"] # tips that stay, and what the machines tell by themselves
const LOST := ["The storm took", "The worm took", "One of your riders fell"]
## The messages on screen, [level, key, words, ...], several times a second. Only what was not there a while ago is heard, and one danger blows the horn once, however its words change.
func told(now: Array) -> void:
	for n in now:
		var key: String = n[1]; var text: String = n[2]; if key in ["tremor", "worm", "strike", "eaten"] or n[0] == 2 and text.contains("orm is coming"): key = "the worm %d" % n[0] # a warning that turns into danger is news again
		var fresh: bool = clock - told_at.get(key, -999.0) > (45.0 if n[0] == 2 else 25.0); told_at[key] = clock; if not fresh or clock < quiet_until: continue
		if text.begins_with("You promised the desert people") or text.begins_with("In the night someone emptied"): play("wronged"); continue
		if LOST.any(func(t): return text.begins_with(t) and (text.contains("people") or text.contains("riders"))): play("lost"); continue
		if n[0] == 2: play("danger")
		elif n[0] == 1: play("warn")
		elif not key in STANDING and clock - telling > 1.5: play("note") # not on top of a sound that says it already
