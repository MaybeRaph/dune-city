class_name DesertView
## Draws what happens in the open desert: spice in the sand, harvesters, the ships that carry them, scout flyers, thumpers, dust, and the worm. It only reads the rules (Sands).
const HANG := 15.4      # from a ship's hooks down to the feet of what it carries
const CRUISE := 74.0
const DECK := 18.0      # height of a ship that is docked: its harvester then stands on the floor of the pit
const LANE := 13.0      # ships cross the desert at different heights, so that two never fly through each other
const RISE := 36.0      # straight up from there before it flies off, so that what it carries clears the flues
const PERCH := Vector3(24.4, 11.95, 0.0) # where the flyer of a works stands, above the gate
const HIGH := 78.0      # how high a flyer circles
const PUFFS := 190
const ENDS := [330.0, 900.0, 0.0]
const BIG := 1.4        # the worm model's size
var gather: GatherView; var main: Node; var kinds := {}; var skin: ShaderMaterial; var units := {}; var hide: ShaderMaterial; var worm: MeshInstance3D; var trail: Array[Vector4] = []; var step_from := Vector2.ZERO
var mm: MultiMesh; var cloud: MultiMeshInstance3D; var puff: Array[Dictionary] = []; var at := 0; var buf := PackedFloat32Array(); var tick := -1; var shake := 0.0; var pit := Vector4.ZERO; var quiet := 0.0; var seen_blow := {}; var last_worm := {}; var pit_hold := 0.0; var alive := 0
func _init(m: Node) -> void:
	main = m; skin = m.shader("machine"); skin.set_shader_parameter("wall_tex", m.tex_array(["stone", "cast"])); skin.set_shader_parameter("noise_tex", m.tex("noise")); var mesh: Dictionary = m._models("machines")
	for k in ["harvester", "carrier", "flyer", "wing", "thumper", "hammer"]: kinds[k] = [mesh[k + "_lod0"], mesh[k + "_lod1"], mesh[k + "_lod2"]]
	var sled: Dictionary = m._models("sledge"); kinds.sledge = [sled.sledge_lod0, sled.sledge_lod1, sled.sledge_lod2]
	var camp: Dictionary = m._models("tent"); kinds.tent = [camp.tent_lod0, camp.tent_lod1, camp.tent_lod2]
	var bite: Dictionary = m._models("teeth"); kinds.teeth = [bite.teeth_lod0, bite.teeth_lod1, bite.teeth_lod2]
	hide = m.shader("worm"); hide.set_shader_parameter("noise_tex", m.tex("noise")); hide.set_shader_parameter("wall_tex", m.tex_array(["rock", "stone"])); worm = MeshInstance3D.new(); worm.mesh = m._models("worm").worm; worm.material_override = hide; worm.scale = Vector3.ONE * BIG; worm.visible = false; worm.extra_cull_margin = 60.0; m.land.add_child(worm)
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = QuadMesh.new(); mm.instance_count = PUFFS; mm.visible_instance_count = 0; buf.resize(PUFFS * 16)
	cloud = MultiMeshInstance3D.new(); cloud.multimesh = mm; cloud.material_override = m.plume_mat; cloud.custom_aabb = AABB(Vector3(-1100, -80, -900), Vector3(2200, 420, 2600)); cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.land.add_child(cloud)
	for i in PUFFS: puff.append({t = 1.0, long = 0.0})
	gather = GatherView.new(self)
	for k in 2: var im := Image.create_empty(Sands.GW, Sands.GH, false, Image.FORMAT_RH); lies.append(ImageTexture.create_from_image(im))
	for s in m.soil: s.set_shader_parameter("loose_tex", lies[0]); s.set_shader_parameter("seam_tex", lies[1])
## What lies in the sand, as two pictures the ground reads. Sent again when it has changed, a few times a second at most.
var lies: Array[ImageTexture] = []; var rev := -1; var lie_due := 0.0; var known := {}; var glow := 0.0
func _spice(dt: float, s: Sim, d: Sands) -> void:
	lie_due -= dt
	if rev != d.rev and lie_due <= 0.0:
		rev = d.rev; lie_due = 0.25
		for k in 2: var im := Image.create_from_data(Sands.GW, Sands.GH, false, Image.FORMAT_RF, (d.loose if k == 0 else d.seam).to_byte_array()); im.convert(Image.FORMAT_RH); lies[k].update(im)
	var live := []
	for f in d.fields:
		var age: float = clampf((s.tick - f.born) / 60.0, 0.0, 1.0)
		if f.seen: known[f.id] = move_toward(known.get(f.id, 1.0 if s.tick < 5 else 0.0), 1.0, dt * 0.7)
		live.append(Vector4(f.x, f.z, f.r * 1.18, age + (known.get(f.id, 0.0) if age >= 1.0 else 0.0)))
		if age < 0.7 and not seen_blow.has(f.id):
			seen_blow[f.id] = 1
			for i in 16: var a := randf() * TAU; var q: float = randf() * f.r * 0.6; _puff(Vector3(f.x + cos(a) * q, main.land_y(f.x, f.z), f.z + sin(a) * q), 26.0, 95.0, randf_range(7.0, 13.0), Vector3(cos(a) * 3.0 + 2.0, randf_range(6.0, 16.0), sin(a) * 3.0), 1.0)
	if s is Refuge: live = gather.patches(s, dt)
	glow = move_toward(glow, 1.0 if main.bar and (main.bar.tool == "harvest" or main.bar.chosen_rig) else 0.0, dt * 3.0)
	for m in main.soil: m.set_shader_parameter("spice_n", mini(live.size(), 8)); m.set_shader_parameter("spice", _fill(live, 8)); m.set_shader_parameter("spice_show", glow)
func reset() -> void:
	for id in units.keys(): _free(id)
	gather.reset(); trail.clear(); rev = -1; tick = -1; worm.visible = false; pit = Vector4.ZERO; seen_blow.clear(); for p in puff: p.long = 0.0
	for s in main.soil: s.set_shader_parameter("worm_n", 0); s.set_shader_parameter("pit", Vector4.ZERO)
func _free(id: int) -> void:
	for part in units[id].parts: for n in part: n.queue_free()
	units.erase(id)
func _make(k: String, look: float) -> Array:
	var out := []
	for i in 3:
		var n := MeshInstance3D.new(); n.mesh = kinds[k][i]; n.material_override = skin; n.visibility_range_begin = 0.0 if i == 0 else ENDS[i - 1]; n.visibility_range_end = ENDS[i]; n.set_instance_shader_parameter("unit", Vector4(look, 0.0, 0.0, 0.0)); n.visible = false; n.extra_cull_margin = 4.0; main.land.add_child(n); out.append(n)
	return out
## One of each machine side by side on open sand, for pictures.
func zoo() -> Vector3:
	var at := Vector3(60, 0, 620); at.y = main.land_y(at.x, at.z); var up := Vector3(0, at.y, 0)
	_show(_make("harvester", 0.5), true, Transform3D(Basis.IDENTITY, Vector3(at.x, 0, at.z) + up)); _show(_make("carrier", 0.42), true, Transform3D(Basis.IDENTITY, Vector3(at.x + 52, 3, at.z) + up)); var f := Vector3(at.x + 8, 0, at.z + 36) + up; _show(_make("flyer", 0.42), true, Transform3D(Basis.IDENTITY, f))
	for i in 4: var side := 1.0 if i < 2 else -1.0; var fore := 1.0 if i % 2 == 0 else -1.0; var wb := Basis(Vector3.UP, -0.22 * fore * side); wb = wb if side > 0.0 else wb * Basis(Vector3.UP, PI); _show(_make("wing", 0.42), true, Transform3D(wb, f + Vector3(1.7 * fore, 4.45, -1.2 * side)))
	_show(_make("thumper", 0.3), true, Transform3D(Basis.IDENTITY, Vector3(at.x + 36, 0, at.z + 34) + up)); _show(_make("hammer", 0.3), true, Transform3D(Basis.IDENTITY, Vector3(at.x + 36, 6.5, at.z + 34) + up)); return Vector3(at.x, 0, at.z)
static func _ease(x: float) -> float: x = clampf(x, 0.0, 1.0); return x * x * (3.0 - 2.0 * x)
static func _aim(a: float, b: float, k: float) -> float: return a + wrapf(b - a, -PI, PI) * k
func _show(nodes: Array, on: bool, t := Transform3D.IDENTITY, walk := Vector2.ZERO) -> void:
	for n in nodes:
		if n.visible != on: n.visible = on
		if on: n.transform = t; if walk.y > 0.0 or n.get_meta("w", 0.0) > 0.0: n.set_instance_shader_parameter("unit", Vector4(n.get_meta("look", 0.5), 0.0, walk.x, walk.y)); n.set_meta("w", walk.y)

## The graphics driver prepares a model the first time it is drawn, which can cost a stutter. So draw each one, too small to see, while the game opens.
var warm: Array[MeshInstance3D] = []; var warm_from := -1
func _warm_up() -> void:
	var drawn := Engine.get_frames_drawn()
	if warm_from < 0:
		warm_from = drawn
		for q in kinds.harvester + kinds.carrier + kinds.flyer + kinds.wing + kinds.thumper + kinds.hammer + [worm.mesh]:
			var n := MeshInstance3D.new(); n.mesh = q; n.material_override = hide if q == worm.mesh else skin; n.extra_cull_margin = 4.0; main.land.add_child(n); warm.append(n)
	for n in warm: n.global_transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0002), main.cam.global_position - main.cam.global_basis.z * (main.cam.near + 30.0))
	if drawn - warm_from > 12: for n in warm: n.queue_free()
	if drawn - warm_from > 12: warm.clear(); warm_from = 1 << 40
	else: _puff(main.cam.global_position - main.cam.global_basis.z * (main.cam.near + 30.0), 0.001, 0.001, 0.2, Vector3.ZERO, 0.02)
## Where a thing is between two steps of the rules.
func _slide(u: Dictionary, x: float, z: float, fresh: bool, part: float) -> Vector2:
	var now := Vector2(x, z)
	if not u.has("b"): u.a = now; u.b = now
	if fresh: u.a = u.b; u.b = now
	if u.a.distance_to(u.b) > 90.0: u.a = u.b
	return u.a.lerp(u.b, part)
func frame(real: float) -> void: # in a pause everything holds still, but the vein colours still answer the toolbar
	if warm_from < 1 << 40: _warm_up()
	var s: Sim = main.sim; var dt := real if s.speed > 0 else 0.0; var d := s.sands; var fresh: bool = s.tick != tick; var part := clampf(s.left, 0.0, 1.0) if s.speed < 3 else 1.0; tick = s.tick; var casts := []; quiet += dt; var pace: float = [0.0, 1.0, 1.8, 3.0][s.speed]; var live := {}
	for p in d.ships: if s.houses.has(p.home): live[p.id] = 1; _ship(p, s, d, dt, fresh, part, pace, casts)
	for r in d.rigs: if s.houses.has(r.yard) and not d.ship_of(r.yard).is_empty(): live[r.id] = 1; _rig(r, s, d, dt, fresh, part, pace, casts)
	for w in d.flyers: if s.houses.has(w.yard): live[w.id] = 1; _flyer(w, s, d, dt, fresh, part, pace, casts)
	for q in d.thumpers: live[q.id] = 1; _thumper(q, s, dt, part, pace)
	if s is Refuge: for p in (s as Refuge).parties: if p.state == Refuge.CALL and d.worm.get("state", "") != "mount": # planted by hand, for a worm to ride
		var q := {id = -p.id, x = p.x, z = p.z, t = s.tick % 90000, size = 0.15}; if not units.has(q.id): _thumper(q, s, 0.0, 0.0, 0.0); units[q.id].drop = 0.0
		live[q.id] = 1; _thumper(q, s, dt, part, pace)
	for id in units.keys(): if not live.has(id) and not _swallow(id, dt, d): _free(id)
	_worm(dt, s, d, part, pace); gather.frame(dt, s as Refuge, fresh, part, pace); _clouds(dt * pace); _spice(real, s, d)
	for m in main.soil: m.set_shader_parameter("cast_n", mini(casts.size(), 12)); m.set_shader_parameter("cast", _fill(casts.map(func(q): return q[0]), 12)); m.set_shader_parameter("cast_way", _fill(casts.map(func(q): return q[1]), 12))
func _ship(p: Dictionary, s: Sim, d: Sands, dt: float, fresh: bool, part: float, pace: float, casts: Array) -> void:
	var base: Transform3D = main.spot(s.houses[p.home]); var deck := base.origin.y + DECK; var axis: float = base.basis.get_euler().y
	if not units.has(p.id): var n := _make("carrier", fmod(p.id * 0.61, 1.0)); units[p.id] = {kind = "ship", parts = [n], fly = n, y = deck, deck = deck, yaw = axis, near = 0.0}
	var u: Dictionary = units[p.id]; var c := _slide(u, p.x, p.z, fresh, part); var home := Vector2(base.origin.x, base.origin.z); var from_home := c.distance_to(home); var t: float = p.t + part; var on := d.rig(p.rig)
	var high: float = lerpf(deck + RISE, deck + CRUISE + LANE * (d.ships.find(p) % 5), _ease(from_home / 330.0)); var want := high; var sand: float = main.land_y(c.x, c.y) + HANG; var head: float = u.yaw; var goal := Vector2.INF; var along: float = u.yaw
	match p.state:
		Sands.DOCKED: want = deck
		Sands.RISE: want = deck + RISE * _ease(t / Sands.DOCK)
		Sands.LANDING: want = deck + RISE * (1.0 - _ease(t / Sands.DOCK))
		Sands.SET: want = lerpf(sand + 14.0, sand, _ease(t / Sands.LOAD))
		Sands.HOOK: var grab := Sands.LOAD * 0.65; along = -on.dir if not on.is_empty() else u.yaw; want = lerpf(sand + 14.0, sand, _ease(t / grab)) if t < grab else sand + 8.0 * _ease((t - grab) / maxf(Sands.lift(on) - grab, 1.0)) if not on.is_empty() else sand
		Sands.AIR:
			var call := d.rig(p.goal); var wait := d._beside(p)
			if not on.is_empty() and on.out: goal = Vector2(on.tx, on.tz)
			elif on.is_empty() and not call.is_empty(): goal = Vector2(call.x, call.z); along = -call.dir
			elif on.is_empty() and not wait.is_empty(): goal = Vector2(wait.x + 45.0, wait.z)
			if goal != Vector2.INF: want = lerpf(sand + (34.0 if call.is_empty() and on.is_empty() else 14.0), high, _ease((c.distance_to(goal) - 6.0) / 270.0))
			if from_home > 330.0 and want > u.y: want = lerpf(u.y, want, 1.0 - exp(-dt * 2.4 * maxf(pace, 0.4))) # it climbs away from the field gently, and is above every roof before it gets to one
	if p.state == Sands.AIR: for o in d.ships: # two on the same way: the later one passes over the other
		if o.id >= p.id or not units.has(o.id) or not units[o.id].has("pos"): continue
		var q: Vector3 = units[o.id].pos; var by := Vector2(q.x - c.x, q.z - c.y).length(); want = maxf(want, lerpf(q.y + 30.0, want, smoothstep(46.0, 95.0, by)))
	var fast: float = 46.0 * dt * [0.0, 1.0, 3.0, 8.0][s.speed]; u.y = deck if p.state == Sands.DOCKED and absf(u.y - deck) < 0.05 else u.y + clampf((want - u.y) * (1.0 - exp(-dt * 6.0 * maxf(pace, 0.4))), -fast, fast)
	var go: Vector2 = u.b - u.a
	if go.length() > 1.0: head = -go.angle()
	if from_home < 330.0 and (p.state in [Sands.DOCKED, Sands.LANDING] or p.state == Sands.AIR and goal == Vector2.INF): head = axis if absf(wrapf(axis - u.yaw, -PI, PI)) < PI / 2 else axis + PI
	elif p.state == Sands.RISE: head = u.yaw
	elif p.state == Sands.HOOK or goal != Vector2.INF and on.is_empty() and c.distance_to(goal) < 120.0: head = along if absf(wrapf(along - u.yaw, -PI, PI)) < PI / 2 else along + PI # either way round will do
	u.yaw = _aim(u.yaw, head, 1.0 - exp(-dt * 2.2 * maxf(pace, 0.2))); var bob := sin(main.film_clock * 1.3 + p.id) * 0.5 * clampf((u.y - deck - 2.0) / 12.0, 0.0, 1.0) * float(p.state == Sands.AIR); u.pos = Vector3(c.x, u.y + bob, c.y)
	_show(u.fly, true, Transform3D(Basis(Vector3.UP, u.yaw), u.pos)); u.last = u.pos
	if u.y > deck + 3.0: casts.append([Vector4(c.x, c.y, 27.0, u.y + 4.0), Vector4(cos(u.yaw), -sin(u.yaw), 1.0, 0.0)])
	u.due = u.get("due", 0.0) - dt * pace
	if u.due <= 0.0 and s.speed > 0 and u.y - HANG < main.land_y(c.x, c.y) + 26.0 and from_home > 90.0: u.due = 0.16; var a := randf() * TAU; _puff(Vector3(c.x + cos(a) * 16.0, main.land_y(c.x, c.y) + 2.0, c.y + sin(a) * 16.0), 13.0, 40.0, 4.5, Vector3(cos(a) * 9.0, 1.4, sin(a) * 9.0), 0.8)
func _rig(r: Dictionary, s: Sim, d: Sands, dt: float, fresh: bool, part: float, pace: float, casts: Array) -> void:
	var base: Transform3D = main.spot(s.houses[r.yard]); var p := d.carrier(r); var ship: Dictionary = units[p.id]; var axis: float = base.basis.get_euler().y
	if not units.has(r.id): var n := _make("harvester", fmod(r.id * 0.37, 1.0)); units[r.id] = {kind = "rig", parts = [n], rig = n, ryaw = axis, walk = 0.0, due = 0.0, down = 0.0, held = 0.0}
	var u: Dictionary = units[r.id]; var g := _slide(u, r.x, r.z, fresh, part)
	var at_works: bool = r.state == Sands.HOME
	if u.get("at_works", at_works) != at_works and (p.home != r.yard or u.get("by", r.yard) != r.yard): u.down = 1.0 # the ship of a ship hall lands at its own building: the harvester goes down there and comes up in the works, or the other way round
	u.at_works = at_works; u.by = p.home if p.rig == r.id else r.yard
	if r.state == Sands.HOME: # one stands in the pit; the others wait below it, and it opens for them when the ship brings nothing
		var first := d.rig(p.rig)
		var two: bool = d.ships.any(func(q): return q.yard == r.yard and q.home != r.yard) and p.state != Sands.DOCKED # with a second ship they wait below until their own ship is home, since either may be called for
		if first.is_empty() and p.state != Sands.LANDING and not two: for q in d.rigs: if q.yard == r.yard and q.state == Sands.HOME and (first.is_empty() or q.out and not first.out or q.out and first.out and q.turn < first.turn): first = q
		u.down = move_toward(u.down, 0.0 if not first.is_empty() and first.id == r.id else 1.0, dt * pace * 0.8); u.ryaw = axis; u.last = Vector3(base.origin.x, base.origin.y + DECK - HANG - 19.0 * u.down, base.origin.z); _show(u.rig, u.down < 1.0, Transform3D(Basis(Vector3.UP, axis), u.last)); return
	var ride: bool = r.state == Sands.RIDE; var grip: bool = p.state == Sands.HOOK and p.rig == r.id and p.t + part > Sands.LOAD * 0.65
	if ride or grip:
		u.down = move_toward(u.down, 0.0, dt * pace * 1.6); u.ryaw = _aim(u.ryaw, ship.yaw if absf(wrapf(ship.yaw - u.ryaw, -PI, PI)) < PI / 2 else ship.yaw + PI, 1.0 - exp(-dt * 5.0 * maxf(pace, 0.4))); var y: float = ship.pos.y - HANG
		if p.state in [Sands.SET, Sands.HOOK]: y = maxf(y, main.land_y(ship.pos.x, ship.pos.z))
		u.last = Vector3(ship.pos.x, y - 19.0 * u.down, ship.pos.z); _show(u.rig, true, Transform3D(Basis(Vector3.UP, u.ryaw), u.last), Vector2(u.walk, 0.0)); return
	u.down = 0.0; var work: bool = not r.still and r.load < Sands.HOLD - 0.01 and not d._hooking(r); var turn := 1.0 - exp(-dt * 4.0); u.ryaw = _aim(u.ryaw, -r.dir, turn)
	if work: u.walk += dt * pace * (3.4 if r.path.size() else 1.6)
	var ry: float = main.land_y(g.x, g.y); var rb := Basis(Vector3.UP, u.ryaw)
	if d.worm.get("state", "") == "strike" and d.worm.kind == "rig" and d.worm.rig == r.id: var q := clampf((d.worm.t + part - 12.0) / (Sands.BITE - 12.0), 0.0, 1.0); ry -= 24.0 * q * q; rb = rb * Basis(Vector3(0.4, 0, 1).normalized(), -0.42 * q * q)
	rb = _lie(g, rb); _show(u.rig, true, Transform3D(rb, Vector3(g.x, ry, g.y)), Vector2(u.walk, 1.0 if work and s.speed > 0 else 0.0)); u.last = Vector3(g.x, ry, g.y); casts.append([Vector4(g.x, g.y, 24.0, ry + 7.0), Vector4(cos(u.ryaw), -sin(u.ryaw), 0.0, 0.0)]); u.due -= dt * pace
	if work and u.due <= 0.0 and s.speed > 0: u.due = 0.55; var back := Vector3(-cos(u.ryaw), 0, sin(u.ryaw)); var rich := 0.45 + 0.5 * clampf(r.rich * 1.6, 0.0, 1.0); _puff(Vector3(g.x, ry + 15.0, g.y) + back * 16.0 + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)), 15.0, 34.0 + 30.0 * rich, 15.0, Vector3(5.5, 5.2, -2.0), rich) # the richer the sand, the thicker the plume
func _flyer(w: Dictionary, s: Sim, d: Sands, dt: float, fresh: bool, part: float, pace: float, casts: Array) -> void:
	var base: Transform3D = main.spot(s.houses[w.yard]); var perch := base * PERCH
	if not units.has(w.id):
		var body := _make("flyer", 0.42); var all := [body]
		for i in 4: all.append(_make("wing", 0.42))
		units[w.id] = {kind = "flyer", parts = all, body = body, orbit = 0.0, y = perch.y, yaw = base.basis.get_euler().y + PI / 2, fold = 1.0, bank = 0.0, beat = 0.0, spin = 0.0, pos = perch}
	var u: Dictionary = units[w.id]; var c := _slide(u, w.x, w.z, fresh, part); var home := Vector2(base.origin.x, base.origin.z); var away := 0.0 if w.state == Sands.IN else _ease(c.distance_to(home) / 130.0); var round_: bool = w.state in [Sands.LOOKING, Sands.WATCH]
	u.orbit = move_toward(u.orbit, 1.0 if round_ else 0.0, dt * pace * 0.35); u.spin += dt * pace * 0.36; var wide := 78.0 * _ease(u.orbit); var spot := Vector3(c.x + cos(u.spin) * wide, 0, c.y + sin(u.spin) * wide); spot = spot.lerp(Vector3(perch.x, 0, perch.z), 1.0 - away)
	var land: float = maxf(main.land_y(spot.x, spot.z), 0.0); var want := lerpf(perch.y, land + HIGH, away); u.y = perch.y if w.state == Sands.IN and absf(u.y - perch.y) < 0.05 else lerpf(u.y, want, 1.0 - exp(-dt * 2.2 * maxf(pace, 0.4))); var was: Vector3 = u.pos; u.pos = Vector3(spot.x, u.y, spot.z); var go := Vector2(u.pos.x - was.x, u.pos.z - was.z); var head: float = u.yaw
	if w.state == Sands.IN: head = base.basis.get_euler().y + PI / 2
	elif go.length() > 0.02 and s.speed > 0: head = -go.angle()
	var turn := wrapf(head - u.yaw, -PI, PI); u.yaw = _aim(u.yaw, head, 1.0 - exp(-dt * 3.0 * maxf(pace, 0.3))); u.bank = lerpf(u.bank, clampf(turn * 1.6, -0.6, 0.6) + (0.22 if round_ else 0.0), 1.0 - exp(-dt * 3.0)); u.fold = move_toward(u.fold, 1.0 if w.state == Sands.IN and u.y < perch.y + 0.3 else 0.0, dt * 1.6)
	u.beat += dt * (34.0 if s.speed > 0 else 0.0); var b := Basis(Vector3.UP, u.yaw) * Basis(Vector3.RIGHT, u.bank) * Basis(Vector3.BACK, -0.07 * away * (1.0 - u.orbit)); _show(u.body, true, Transform3D(b, u.pos)); u.last = u.pos; var open := 1.0 - _ease(u.fold)
	for i in 4:
		var side := 1.0 if i < 2 else -1.0; var fore := 1.0 if i % 2 == 0 else -1.0; var flap: float = (0.10 + 0.46 * sin(u.beat + i % 2 * 2.2)) * open - 0.05 * (1.0 - open); var back: float = lerpf(-0.22 * fore, 1.42 + 0.06 * fore, 1.0 - open)
		var root := Vector3(1.7 * fore, 4.45, -1.2 * side); var wb := Basis(Vector3.RIGHT, flap * side) * Basis(Vector3.UP, back * side); wb = wb if side > 0.0 else wb * Basis(Vector3.UP, PI); _show(u.parts[i + 1], true, Transform3D(b * wb, u.pos + b * root))
	if u.y > perch.y + 3.0: casts.append([Vector4(u.pos.x, u.pos.z, 18.0, u.y + 4.0), Vector4(cos(u.yaw), -sin(u.yaw), 2.0, 0.55 + 0.45 * absf(cos(u.beat * 0.5)))])
	if w.job == "thump": # it carries one
		if u.parts.size() < 7: u.parts.append(_make("thumper", 0.3)); u.parts.append(_make("hammer", 0.3))
		for k in [5, 6]: _show(u.parts[k], true, Transform3D(b, u.pos + b * Vector3(0, -13.4 + (4.2 if k == 6 else 0.0), 0)))
	elif u.parts.size() > 5: for k in [5, 6]: _show(u.parts[k], false)
func _thumper(q: Dictionary, s: Sim, dt: float, part: float, pace: float) -> void:
	var y: float = main.land_y(q.x, q.z)
	if not units.has(q.id): var a := _make("thumper", 0.3); var b := _make("hammer", 0.3); units[q.id] = {kind = "thumper", parts = [a, b], drop = 1.0, beat = 0, last = Vector3(q.x, y, q.z)}
	var big: float = q.get("size", 1.0); var form := Basis.from_scale(Vector3.ONE * big); var u: Dictionary = units[q.id]; u.drop = move_toward(u.drop, 0.0, dt * pace * 0.7); var up: float = 62.0 * u.drop * u.drop; var ph := fmod((q.t + part) / 9.0, 1.0); var lift := _ease(ph / 0.72) if ph < 0.72 else 1.0 - pow((ph - 0.72) / 0.28, 2.0)
	u.last = Vector3(q.x, y, q.z); _show(u.parts[0], true, Transform3D(form, Vector3(q.x, y + up, q.z))); _show(u.parts[1], true, Transform3D(form, Vector3(q.x, y + up + (4.1 + 4.6 * lift) * big, q.z)))
	if int(q.t / 9) != u.beat and u.drop == 0.0 and s.speed > 0: u.beat = int(q.t / 9); for i in 5: var a := i / 5.0 * TAU + randf(); _puff(Vector3(q.x + cos(a) * 5.0 * big, y + 0.5 * big, q.z + sin(a) * 5.0 * big), 5.0 * big, 21.0 * sqrt(big) * big, 2.6, Vector3(cos(a) * 11.0 * big, 0.9 * big, sin(a) * 11.0 * big), 0.7) # each blow throws up a ring of dust
## Level a harvester with the dune under it.
func _lie(p: Vector2, b: Basis, e := 13.0) -> Basis:
	var n := Vector3(main.land_y(p.x - e, p.y) - main.land_y(p.x + e, p.y), 2.0 * e, main.land_y(p.x, p.y - e) - main.land_y(p.x, p.y + e)).normalized(); return Basis(Quaternion(Vector3.UP, n)) * b
func _fill(a: Array, n: int) -> PackedVector4Array: var o := PackedVector4Array(a.slice(0, n)); o.resize(n); return o
## A harvester the worm has just taken goes down in the dust before it disappears.
func _swallow(id: int, dt: float, d: Sands) -> bool:
	var u: Dictionary = units[id]; if u.kind != "rig" or d.worm.get("state", "") != "strike" or d.worm.rig != id: return false
	u.gone = u.get("gone", 0.0) + dt; if u.gone > 1.0 or not u.has("last"): return false
	for n in u.rig: n.position.y -= dt * 34.0
	return true
func _worm(dt: float, s: Sim, d: Sands, part: float, pace: float) -> void:
	var w := d.worm; var strike: bool = w.get("state", "") == "strike"; shake = move_toward(shake, 0.0, dt * 0.5); var ridden: bool = w.get("kind", "") == "ride"
	if ridden: _ridden(w, dt, s, part, pace)
	elif rise > 0.0 or went.size(): rise = 0.0; went.clear(); hide.set_shader_parameter("lying", Vector4.ZERO)
	if not w.is_empty() and not strike and not ridden:
		var full := 13.0 * clampf(w.t / 45.0, 0.0, 1.0) if w.state == "hunt" else 13.0 * clampf(1.0 - w.t / 100.0, 0.0, 1.0); var p: Vector2 = Vector2(w.x, w.z) - Vector2(cos(w.dir), sin(w.dir)) * w.speed * (1.0 - part)
		if trail.is_empty() or Vector2(trail[0].x, trail[0].y).distance_to(p) > 400.0: trail = [Vector4(p.x, p.y, 0.0, 20.0), Vector4(p.x, p.y, 0.0, 20.0)]
		var nose: Vector2 = p + Vector2(cos(w.dir), sin(w.dir)) * 16.0; trail[0] = Vector4(nose.x, nose.y, full * 0.35, 15.0); if trail.size() > 1 and Vector2(trail[1].x, trail[1].y).distance_to(p) > 30.0: trail.insert(1, Vector4(p.x, p.y, full, 23.0)); if trail.size() > 16: trail.pop_back()
		quiet += 0.0; if s.speed > 0 and randf() < dt * pace * 5.0: var side := Vector2(-sin(w.dir), cos(w.dir)) * randf_range(-22, 22); _puff(Vector3(p.x + side.x, main.land_y(p.x, p.y) + full * 0.6, p.y + side.y), 12.0, 44.0, 6.0, Vector3(cos(w.dir) * 5.0, 3.0, sin(w.dir) * 5.0), 0.8 * full / 13.0)
	for i in range(1, trail.size()): trail[i].z = move_toward(trail[i].z, 0.0, dt * pace * (0.10 + 0.05 * i if not w.is_empty() and not strike else 1.6)); trail[i].w += dt * pace * 0.5 # the sand settles again
	if strike:
		var t: float = w.t + part; var up := _ease((t - 19.0) / 25.0) * (1.0 - _ease((t - 62.0) / 33.0)); worm.visible = t > 17.0; var y: float = main.land_y(w.x, w.z); worm.position = Vector3(w.x, y - 178.0 + 62.0 * up + 0.0, w.z); worm.position.y += 24.0 * up
		hide.set_shader_parameter("gape", 1.0 - 0.75 * _ease((t - 46.0) / 16.0)); hide.set_shader_parameter("sway", Vector2(0.25, 0.4) * _ease((t - 40.0) / 40.0)); pit = Vector4(w.x, w.z, 40.0 + 34.0 * _ease(t / 34.0), 27.0 * _ease(t / 30.0) * (1.0 - 0.55 * _ease((t - 62.0) / 33.0))); shake = clampf(t / 30.0, 0.0, 1.0) * (1.0 - _ease((t - 60.0) / 35.0))
		if s.speed > 0 and randf() < dt * pace * (26.0 if t > 14.0 and t < 52.0 else 9.0): var a := randf() * TAU; var q := randf_range(26.0, 50.0); _puff(Vector3(w.x + cos(a) * q, y - 6.0, w.z + sin(a) * q), 24.0, 88.0, randf_range(5.0, 11.0), Vector3(cos(a) * 9.0, randf_range(5.0, 17.0) * (1.4 if t > 20.0 and t < 46.0 else 0.6), sin(a) * 9.0), 1.0)
	else:
		worm.visible = ridden and rise > 0.0; pit.w = move_toward(pit.w, 0.0, dt * pace * 1.3) # sand runs back into the hole
	while trail.size() > 1 and trail[-1].z <= 0.01 and (w.is_empty() or strike or trail.size() > 6): trail.pop_back()
	var n := trail.size() if trail.size() > 1 else 0; var box := Vector4(1e9, 1e9, -1e9, -1e9)
	for i in n: var q := trail[i]; box = Vector4(minf(box.x, q.x - 70.0), minf(box.y, q.y - 70.0), maxf(box.z, q.x + 70.0), maxf(box.w, q.y + 70.0))
	if pit.w > 0.01: box = Vector4(minf(box.x, pit.x - pit.z * 1.6), minf(box.y, pit.y - pit.z * 1.6), maxf(box.z, pit.x + pit.z * 1.6), maxf(box.w, pit.y + pit.z * 1.6)); n = maxi(n, 1)
	else: pit.w = 0.0
	if n > 0 or alive: for m in main.soil: m.set_shader_parameter("worm_n", n); m.set_shader_parameter("worm", _fill(trail, 16)); m.set_shader_parameter("worm_box", box); m.set_shader_parameter("pit", pit)
	alive = n
## The worm that people ride: the same body laid along the sand, its back clear of it, its tail trailing round the bends.
const SEAT := 86.0 # how far up the model the riders stand
var rise := 0.0; var went: Array[Vector2] = []; var aim := 0.0; var bed := Transform3D.IDENTITY; var spine := PackedFloat32Array()
func _ridden(w: Dictionary, dt: float, s: Sim, part: float, pace: float) -> void:
	var p: Vector2 = Vector2(w.x, w.z) - Vector2.from_angle(w.dir) * w.speed * (1.0 - part); var fresh := went.is_empty() or went[0].distance_to(p) > 200.0; if fresh: went.assign([p]); aim = w.dir; rise = 0.0; trail = [Vector4(p.x, p.y, 0, 20), Vector4(p.x, p.y, 0, 20)]
	var out := 1.0 if w.state in ["mount", "ride"] else clampf(1.3 - p.distance_to(Vector2(w.tx, w.tz)) / 240.0, 0.0, 1.0) if w.state == "called" else 0.0; rise = move_toward(rise, out, dt * pace * (0.30 if w.state != "leave" else 0.16))
	aim = _aim(aim, w.dir, 1.0 - exp(-dt * pace * 2.4)); if went[0].distance_to(p) > 4.0: went.push_front(p); if went.size() > 44: went.pop_back()
	var f := Vector2.from_angle(aim); var side := Vector2(-f.y, f.x); var far := SEAT * BIG; var fore: float = main.land_y(p.x + f.x * 40.0, p.y + f.y * 40.0); var rear: float = main.land_y(p.x - f.x * 50.0, p.y - f.y * 50.0)
	var tail: Vector2 = GatherView._behind({trail = went, dir = aim}, p, far) - (p - f * far); var y: float = maxf(main.land_y(p.x, p.y), (fore + rear) * 0.5) - 14.0 - 36.0 * (1.0 - _ease(rise)); if not fresh: y = lerpf(bed.origin.y, y, 1.0 - exp(-dt * pace * 3.0))
	var on := Vector3(f.x, clampf((fore - rear) / 90.0, -0.12, 0.12), f.y).normalized(); var right := Vector3(side.x, 0.0, side.y); bed = Transform3D(Basis(right, on, right.cross(on)), Vector3(p.x, y, p.y))
	worm.transform = Transform3D(bed.basis.scaled(Vector3.ONE * BIG), bed.origin - on * far); worm.extra_cull_margin = 110.0
	hide.set_shader_parameter("gape", 0.12 + 0.06 * sin(main.film_clock * 0.7)); hide.set_shader_parameter("sway", Vector2.ZERO); hide.set_shader_parameter("lying", Vector4(clampf(tail.dot(side) / BIG, -52.0, 52.0), -17.0, SEAT, 1.0))
	var high := lerpf(13.0, 10.0, rise) * (1.0 if w.state != "leave" else clampf(1.4 - w.t / 140.0, 0.0, 1.0)); var nose: Vector2 = p + f * lerpf(16.0, 56.0, rise); trail[0] = Vector4(nose.x, nose.y, high * 0.5, lerpf(15.0, 30.0, rise))
	if Vector2(trail[1].x, trail[1].y).distance_to(p) > 30.0: trail.insert(1, Vector4(p.x, p.y, high, lerpf(23.0, 43.0, rise))); if trail.size() > 16: trail.pop_back()
	if s.speed > 0 and w.speed > 0.0 and randf() < dt * pace * 15.0: var a := 62.0 - 150.0 * randf() * randf(); var q: Vector2 = p + f * a + side * (minf(26.0, 66.0 - a) + 9.0 * randf()) * (1.0 if randf() < 0.5 else -1.0); _puff(Vector3(q.x, main.land_y(q.x, q.y) + 1.0, q.y), 10.0, 46.0, randf_range(4.0, 7.0), Vector3(f.x * 9.0, randf_range(1.5, 5.0), f.y * 9.0), 0.85) # it ploughs through the dunes
## A place on its back, so many metres forward of the middle rider and to the right, and how high that is over the middle of its body.
func ridge(ahead: float, across: float) -> Vector3: return bed.origin + bed.basis.y * ahead + bed.basis.x * across + bed.basis.z * back(ahead, across)
func back(ahead: float, across: float) -> float:
	if spine.is_empty():
		spine.resize(126); var all: PackedVector3Array = worm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]; for v in all: if absf(v.x) < 3.0 and v.z > spine[clampi(roundi(v.y), 0, 125)]: spine[clampi(roundi(v.y), 0, 125)] = v.z
	var i := clampi(roundi(SEAT + ahead / BIG), 3, 122); var r := 0.0; for j in range(i - 3, i + 4): r = maxf(r, spine[j])
	r *= BIG; var nose := clampf(ahead / BIG / 39.0, 0.0, 1.0); return sqrt(maxf(r * r - across * across, 1.0)) - 12.0 * BIG * nose * nose # its head is down in the sand
func _puff(from: Vector3, small: float, big: float, long: float, go: Vector3, thick: float) -> void: puff[at] = {t = 0.0, long = long, p = from, a = small, b = big, v = go, k = thick, look = randf()}; at = (at + 1) % PUFFS
func _clouds(dt: float) -> void:
	var o := 0; buf.fill(0.0); var eye: Vector3 = main.cam.position; var list := []
	for p in puff:
		if p.t >= p.long: continue
		p.t += dt; if p.t >= p.long: continue
		p.p += p.v * dt * (1.0 - 0.6 * p.t / p.long); list.append(p)
	list.sort_custom(func(a, b): return eye.distance_squared_to(a.p) > eye.distance_squared_to(b.p)) # far ones first
	for p in list:
		var f: float = p.t / p.long; var z: float = lerpf(p.a, p.b, sqrt(f)); buf[o] = z; buf[o + 3] = p.p.x; buf[o + 5] = z * 0.72; buf[o + 7] = p.p.y - z * 0.36; buf[o + 10] = 1.0; buf[o + 11] = p.p.z
		buf[o + 12] = p.look; buf[o + 13] = fmod(p.look * 7.3, 1.0); buf[o + 14] = fmod(p.look * 3.1, 1.0); buf[o + 15] = p.k * smoothstep(0.0, 0.08, f) * (1.0 - f) * (1.0 - f); o += 16
	mm.visible_instance_count = o / 16; if o: mm.buffer = buf
## Distance from the camera to the nearest machine or worm in front of it, so the lens never cuts into one.
func nearest(cam: Camera3D) -> float: # only what the lens can see: a ship off to the side must not coarsen the shadows of the whole picture
	var found := [1e9]; var o := cam.position; var b := cam.global_basis; var ty := tan(deg_to_rad(cam.fov * 0.5)); var sz := cam.get_viewport().get_visible_rect().size; var tx := ty * sz.x / sz.y
	var sides: Array[Vector3] = [(b.x + b.z * tx).normalized(), (-b.x + b.z * tx).normalized(), (b.y + b.z * ty).normalized(), (-b.y + b.z * ty).normalized()]
	var see := func(at: Vector3, r: float) -> void:
		var d := at - o; var deep := -d.dot(b.z); if deep < -r: return
		for n in sides: if n.dot(d) > r + 14.0: return
		found[0] = minf(found[0], maxf(deep - r, 2.0))
	for u in units.values(): if u.parts[0][0].visible: see.call(u.parts[0][0].position, 26.0)
	if worm.visible: see.call(worm.position + Vector3(0, 90, 0), 90.0)
	return found[0]
