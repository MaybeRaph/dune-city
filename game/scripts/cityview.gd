class_name CityView
## Draws the city, and lets buildings come and go while the game runs. Buildings of one kind in one 224 m square are drawn together; a change rebuilds only that
## group. New ones rise out of the ground in a cloud of dust, old ones sink back.
const SQ := 224.0           # one group of buildings
const CAST := 112.0         # one block of shadow casters
const ENDS := [260.0, 800.0, 1600.0, 0.0]
const RISE := 2.6           # seconds to come up
const SINK := 1.5
var main: Node; var kit: Array; var index := {}; var meshes := {}; var stamps: PackedByteArray; var cell: float; var stone: ShaderMaterial; var stones: Array[ShaderMaterial] = []; var bare: ShaderMaterial; var roofs := RoofMap.new(); var shots := {}
var items := {}             # id -> {k, t, rnd, sq, lift, patch}
var groups := {}            # Vector3i(square, kind) -> {ids, mid, nodes, mms, casts}
var stale := {}; var moving: Array[Dictionary] = []; var slots := {}; var puffs: MultiMesh; var puff_at := 0; var puff := []; var turns := 0 # goes up with every building that comes or goes, for whoever keeps its own list of them (ultra.gd)

func _init(m: Node) -> void:
	main = m; var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kit.json")); kit = info.kit; cell = info.cell; stamps = FileAccess.get_file_as_bytes("res://assets/kit_stamps.bin")
	for i in kit.size(): index[kit[i].name] = i
	meshes = m._models("kit"); for n in ["stone", "stone_mid", "stone_far", "stone_far"]: var s: ShaderMaterial = m.shader(n); s.set_shader_parameter("wall_tex", stones[0].get_shader_parameter("wall_tex") if stones else m.tex_array(["stone", "cast"])); s.set_shader_parameter("noise_tex", m.tex("noise")); stones.append(s)
	stone = stones[0]; bare = m.shader("fold")

# ---- changes ----
func add(id: int, k: int, t: Transform3D, rnd: float, now := true) -> void:
	if items.has(id): remove(id, true) # it grew while a visited city was still being laid out, and is already here
	turns += 1; var sq := Vector3i(floori(t.origin.x / SQ), floori(t.origin.z / SQ), k); var deep: float = kit[k].get("h", 30.0) * t.basis.y.length() + 1.0
	items[id] = {k = k, t = t, rnd = rnd, sq = sq, lift = 0.0 if now else -deep, patch = roofs.stamp(_seat(_heights(k, t), t.origin), t.origin.x, t.origin.z)}
	if not groups.has(sq): groups[sq] = {ids = [], mid = Vector3((sq.x + 0.5) * SQ, 0, (sq.y + 0.5) * SQ), nodes = [], mms = [], casts = {}}
	groups[sq].ids.append(id); stale[sq] = 1
	if not now: moving.append({id = id, t = 0.0, long = RISE, deep = deep, up = true}); _puff(t.origin, maxf(kit[k].w, kit[k].d), RISE + 1.6)
func remove(id: int, now := false) -> void:
	if not items.has(id): return
	turns += 1; var it: Dictionary = items[id]; roofs.erase(it.patch); moving = moving.filter(func(q): return q.id != id)
	if now: _drop(id); return
	var ghost := -id - 1000000; items.erase(id); items[ghost] = it; var g: Dictionary = groups[it.sq]; g.ids[g.ids.find(id)] = ghost # it keeps its place in the group while it sinks
	for c in g.casts.values(): var n: int = c.ids.find(id); if n >= 0: c.ids[n] = ghost
	moving.append({id = ghost, t = 0.0, long = SINK, deep = kit[it.k].get("h", 30.0) * it.t.basis.y.length() + 1.0, up = false, from = it.lift}); _puff(it.t.origin, maxf(kit[it.k].w, kit[it.k].d), SINK + 1.4)
func _drop(id: int) -> void: var sq: Vector3i = items[id].sq; groups[sq].ids.erase(id); items.erase(id); stale[sq] = 1
func _heights(k: int, t: Transform3D) -> Image:
	var q := posmod(roundi(atan2(-t.basis.x.z, t.basis.x.x) / (PI / 2)), 4); var s := t.basis.get_scale(); var name := "%d %d %.2f %.2f %.2f" % [k, q, s.x, s.y, s.z]
	if shots.has(name): return shots[name]
	var p: Array = kit[k].stamps[q]; var im := Image.create_from_data(int(p[1]), int(p[2]), false, Image.FORMAT_RF, stamps.slice(int(p[0]), int(p[0]) + int(p[1]) * int(p[2]) * 4)); var sx := s.x if q % 2 == 0 else s.z; var sz := s.z if q % 2 == 0 else s.x; var f := cell / (RoofMap.SIZE / RoofMap.N)
	if absf(s.y - 1.0) > 0.01: im.adjust_bcs(s.y, 1.0, 1.0)
	im.resize(maxi(1, int(p[1] * f * sx)), maxi(1, int(p[2] * f * sz)), Image.INTERPOLATE_BILINEAR); if shots.size() < 3000: shots[name] = im
	return im
## The roof map holds heights above the ground, but a building stands level on uneven land: take the unevenness out of its heights.
func _seat(im: Image, at: Vector3) -> Image:
	if not main.live: return im
	var w := im.get_width(); var h := im.get_height(); var px := RoofMap.SIZE / RoofMap.N; var g: Image = main.near_img.get_region(Rect2i(roundi((at.x - w * px / 2 + main.NEAR / 2) / 1.5), roundi((at.z - h * px / 2 + main.NEAR / 2) / 1.5), maxi(roundi(w * px / 1.5), 1), maxi(roundi(h * px / 1.5), 1))); g.resize(w, h, Image.INTERPOLATE_BILINEAR)
	var a := im.get_data().to_float32_array(); var b := g.get_data().to_float32_array()
	for i in a.size(): if a[i] > 0.0: a[i] = maxf(a[i] + at.y - b[i], 0.0)
	return Image.create_from_data(w, h, false, Image.FORMAT_RF, a.to_byte_array())

# ---- drawing ----
## Rebuild what changed, a few groups a frame. Returns whether the roof map changed.
func flush(most := 1000000) -> bool:
	var done := 0
	for sq in stale.keys(): _build(sq); stale.erase(sq); done += 1; if done >= most: break
	return roofs.flush()
func _far(k: int) -> float: return 2.0 if kit[k].w > 60 else 1.0
func _place(it: Dictionary, mid: Vector3) -> Transform3D: return Transform3D(it.t.basis, it.t.origin - mid + Vector3(0, it.lift, 0))
func _buffer(ids: Array, mid: Vector3, room: int, end: float) -> PackedFloat32Array:
	var b := PackedFloat32Array(); b.resize(room * 16); var o := 0
	for id in ids:
		var it: Dictionary = items[id]; var t := _place(it, mid); var x := t.basis.x; var y := t.basis.y; var z := t.basis.z; var p := t.origin
		b[o] = x.x; b[o + 1] = y.x; b[o + 2] = z.x; b[o + 3] = p.x; b[o + 4] = x.y; b[o + 5] = y.y; b[o + 6] = z.y; b[o + 7] = p.y; b[o + 8] = x.z; b[o + 9] = y.z; b[o + 10] = z.z; b[o + 11] = p.z
		b[o + 12] = it.rnd; b[o + 13] = mid.x; b[o + 14] = mid.z; b[o + 15] = end; o += 16
	return b
func _mm(mesh: Mesh) -> MultiMesh: var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_custom_data = true; m.mesh = mesh; return m
## Returns the numbers it sent. They are kept, because changing one building through Godot would first read everything back from the graphics chip, and stall.
func _fill(m: MultiMesh, ids: Array, mid: Vector3, end: float) -> PackedFloat32Array:
	var room := m.instance_count; if room < ids.size() or room == 0: room = maxi(ids.size(), 1) if main.off else nearest_po2(maxi(ids.size(), 4)); m.instance_count = room
	var b := _buffer(ids, mid, room, end); m.buffer = b; m.visible_instance_count = ids.size(); return b
func _build(sq: Vector3i) -> void:
	var g: Dictionary = groups[sq]; var k: Dictionary = kit[sq.z]; var far := _far(sq.z); var mid: Vector3 = g.mid
	if g.nodes.is_empty():
		for l in 4:
			var m := _mm(meshes["%s_lod%d" % [k.name, l]]); var mi := MultiMeshInstance3D.new(); mi.multimesh = m; mi.material_override = stones[l]; mi.position = mid
			var span := Vector2(0.0 if l == 0 else ENDS[l - 1] * far, ENDS[l] * far); mi.set_meta("lod", span); mi.visibility_range_begin = span.x * main.eye_k; mi.visibility_range_end = span.y * main.eye_k
			if l < 3: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			main.lod_nodes.append(mi); main.land.add_child(mi); g.nodes.append(mi); g.mms.append(m)
	var half := Vector2.ZERO; var whole: AABB = meshes[k.name + "_lod0"].get_aabb()
	for id in g.ids: var w: AABB = items[id].t * whole; half.x = maxf(half.x, maxf(absf(w.position.x - mid.x), absf(w.end.x - mid.x))); half.y = maxf(half.y, maxf(absf(w.position.z - mid.z), absf(w.end.z - mid.z)))
	g.bufs = []
	for l in 4: g.bufs.append(_fill(g.mms[l], g.ids, mid, ENDS[l] * far)); g.nodes[l].visible = not g.ids.is_empty(); g.nodes[l].custom_aabb = AABB(Vector3(-half.x, -60, -half.y), Vector3(half.x * 2, 160, half.y * 2)) # always centred on the same point, 20 m up, so every version switches at the same distance
	if main.fine: main.fine.lights(sq)
	# Shadows come from a lighter model, in small blocks, so a shadow layer draws little beyond what it needs.
	var parts := {}
	for id in g.ids: var at: Vector3 = items[id].t.origin; parts.get_or_add(Vector2i(floori(at.x / CAST), floori(at.z / CAST)), []).append(id)
	for c in g.casts: if not parts.has(c): g.casts[c].ids = []; main.cast_end[g.casts[c].slot] = -1.0
	for c in parts:
		if not g.casts.has(c):
			var m := _mm(meshes[k.name + "_lod4"]); var ms := MultiMeshInstance3D.new(); ms.multimesh = m; ms.material_override = bare; ms.position = mid; ms.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; main.land.add_child(ms)
			var r := CAST / 2 + maxf(k.w, k.d) * 0.8; var o := Vector3((c.x + 0.5) * CAST, 0, (c.y + 0.5) * CAST) - mid; ms.custom_aabb = AABB(o + Vector3(-r, -60, -r), Vector3(r * 2, 160, r * 2)); g.casts[c] = {mm = m, ids = [], slot = main.new_cast(ms, c)}
		var p: Dictionary = g.casts[c]; p.ids = parts[c].duplicate(); p.buf = _fill(p.mm, p.ids, mid, ENDS[1] * far); var bb := AABB(); var model: AABB = p.mm.mesh.get_aabb()
		for id in p.ids: var w: AABB = items[id].t * model; bb = w if bb.size == Vector3.ZERO else bb.merge(w)
		# It must vanish exactly when the far version starts casting, so it is measured from the same middle: casters() decides.
		main.set_cast(p.slot, bb.grow(0.5), Vector3(mid.x, 20, mid.z), ENDS[2] * far, c)

# ---- movement ----
func animate(dt: float) -> void:
	if not moving.is_empty():
		var keep: Array[Dictionary] = []; var send := {}
		for q in moving:
			q.t += dt; var f := clampf(q.t / q.long, 0.0, 1.0); var it: Dictionary = items[q.id]; it.lift = -q.deep * pow(1.0 - f, 2.2) if q.up else lerpf(q.from, -q.deep, f * f)
			if f >= 1.0 and not q.up: _drop(q.id); continue
			if f < 1.0: keep.append(q)
			else: it.lift = 0.0; turns += 1
			var g: Dictionary = groups[it.sq]; if stale.has(it.sq): continue # it is about to be rebuilt anyway
			var n: int = g.ids.find(q.id) * 16 + 7; var y: float = it.t.origin.y + it.lift; send[it.sq] = 1
			for l in 4: g.bufs[l][n] = y
			for c in g.casts.values(): var i: int = c.ids.find(q.id); if i >= 0: c.buf[i * 16 + 7] = y; c.moved = true
		for sq in send:
			var g: Dictionary = groups[sq]; if stale.has(sq): continue
			for l in 4: g.mms[l].buffer = g.bufs[l]
			if main.fine: main.fine.lights(sq)
			for c in g.casts.values(): if c.get("moved", false): c.mm.buffer = c.buf; c.moved = false
		moving = keep
	if puffs:
		for i in puff.size():
			var p: Dictionary = puff[i]; if p.t >= p.long: continue
			p.t += dt; var f: float = clampf(p.t / p.long, 0.0, 1.0); var s: float = p.size * (0.75 + 0.7 * f)
			puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(s, s * 0.42, 1)), p.at)); puffs.set_instance_custom_data(i, Color(p.look, fmod(p.look * 7.3, 1.0), fmod(p.look * 3.1, 1.0), sin(PI * pow(f, 0.6)) if f < 1.0 else 0.0))
func _puff(at: Vector3, size: float, long: float) -> void:
	if puffs == null:
		puffs = MultiMesh.new(); puffs.transform_format = MultiMesh.TRANSFORM_3D; puffs.use_custom_data = true; puffs.mesh = QuadMesh.new(); puffs.instance_count = 64; for i in 64: puffs.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -200, 0))); puffs.set_instance_custom_data(i, Color(0, 0, 0, 0)); puff.append({t = 1.0, long = 1.0})
		var mi := MultiMeshInstance3D.new(); mi.multimesh = puffs; mi.material_override = main.puff_mat; mi.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 200, 2000)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; main.land.add_child(mi)
	puff[puff_at] = {t = 0.0, long = long, size = size * 1.7 + 6.0, at = at + Vector3(0, -size * 0.12, 0), look = randf()}; puff_at = (puff_at + 1) % 64
