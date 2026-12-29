class_name Lamps
## Every lit window of the city as a lamp, for the Ultra setting: where it is, which way it looks and how large it is, read from the building models themselves.
## Which windows are lit, and how brightly, is worked out from their place by the same sum as in surface.gdshaderinc, so the two always agree.
const SIDE := 1024 # of the map of lamplight, over the city's own 1792 m
const STRIPS := 8
var city: CityView; var first := PackedInt32Array(); var many := PackedInt32Array(); var glints := {}; var models := PackedFloat32Array(); var total := 0
var pass_: Array; var map: RID; var b_models: RID; var b_houses: RID; var b_lamps: RID; var b_cells: RID; var view := Texture2DRD.new(); var room := 0; var room_l := 0; var strip := STRIPS
func _init(c: CityView) -> void:
	city = c
	for k in city.kit.size():
		var found := _read(city.meshes["%s_lod0" % city.kit[k].name]); first.append(models.size() / 8); many.append(found.size()); if found.size(): glints[k] = _glint(found)
		for q in found: models.append_array([q[0].x, q[0].y, q[0].z, q[3], q[1].x, q[1].y, q[1].z, q[2]])
	if Gpu.rd(): RenderingServer.call_on_render_thread(_setup)
## [middle, way it looks, size in square metres, how seldom it is lit] for each window of a model. Wide ones count as several, as they are lit in pieces.
static func _read(mesh: Mesh) -> Array:
	var a := mesh.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var c: PackedColorArray = a[Mesh.ARRAY_COLOR]; var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]; var s: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var out := []; var seen := {}
	for j in range(0, ix.size(), 3):
		var i := ix[j]; if c[i].b * 4.0 <= 0.04: continue
		var w := s[i].x; var h := 1.0 - s[i].y; if w < 0.2 or h < 0.2: continue
		var t := Vector3.RIGHT if n[i].y > 0.8 else Vector3(n[i].z, 0, -n[i].x).normalized(); var b := n[i].cross(t); var o := v[i] - t * u[i].x - b * (1.0 - u[i].y); var key := Vector3i((o * 8.0).round()) * 7 + Vector3i((n[i] * 3.0).round()); if seen.has(key): continue
		seen[key] = 1; var nx := clampi(roundi(w / 3.1), 1, 8); var ny := clampi(roundi(h / 6.0), 1, 4)
		for y in ny: for x in nx: out.append([o + t * w * (x + 0.5) / nx + b * h * (y + 0.5) / ny, n[i], w * h / (nx * ny) * 0.8, 0.22 if c[i].r < 0.98 else 0.80])
	return out
## One small square for each window, drawn as a point of light (glint.gdshader) so it can still be seen when the window itself is smaller than a pixel.
static func _glint(found: Array) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var s := PackedVector2Array(); var ix := PackedInt32Array()
	for q in found:
		var i := v.size(); ix.append_array([i, i + 1, i + 2, i, i + 2, i + 3])
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(q[0]); n.append(q[1]); u.append(c); s.append(Vector2(q[2], q[3]))
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = s; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
func _setup() -> void:
	var rd := Gpu.rd(); pass_ = Gpu.made("res://shaders/lamps.glsl"); map = Gpu.tex(SIDE, SIDE, RenderingDevice.DATA_FORMAT_R16G16_SFLOAT); var d := models.to_byte_array(); if d.is_empty(): d.resize(32)
	b_models = rd.storage_buffer_create(d.size(), d); b_cells = rd.storage_buffer_create(75 * 75 * 64 * 4); (func() -> void: view.texture_rd_rid = map; RenderingServer.global_shader_parameter_set("lamp_tex", view)).call_deferred()
## The city changed: hand over where its buildings stand.
func update(near_h: Texture2D) -> void:
	var f := PackedFloat32Array(); var at := PackedInt32Array(); var rising := {}; for q in city.moving: rising[q.id] = 1
	total = 0; var n := 0
	for id in city.items:
		if rising.has(id): continue
		var it: Dictionary = city.items[id]; var k: int = it.k; if many[k] == 0: continue
		var t: Transform3D = it.t; f.append_array([t.basis.x.x, t.basis.x.y, t.basis.x.z, 0.0, t.basis.y.x, t.basis.y.y, t.basis.y.z, 0.0, t.basis.z.x, t.basis.z.y, t.basis.z.z, 0.0, t.origin.x, t.origin.y, t.origin.z, 1.0, 0.0, 0.0, 0.0, 0.0]); at.append_array([first[k], many[k], total]); total += many[k]; n += 1
	var d := f.to_byte_array(); for i in n: for q in 3: d.encode_s32(i * 80 + 64 + q * 4, at[i * 3 + q])
	if Gpu.rd(): RenderingServer.call_on_render_thread(_place.bind(d, n, total, near_h)); strip = 0
func _place(d: PackedByteArray, n: int, all: int, near_h: Texture2D) -> void:
	var rd := Gpu.rd()
	if n > room or not b_houses.is_valid():
		if b_houses.is_valid(): rd.free_rid(b_houses)
		room = maxi(n * 3 / 2, 256); b_houses = rd.storage_buffer_create(room * 80)
	if all > room_l or not b_lamps.is_valid():
		if b_lamps.is_valid(): rd.free_rid(b_lamps)
		room_l = maxi(all * 3 / 2, 1024); b_lamps = rd.storage_buffer_create(room_l * 32)
	if n: rd.buffer_update(b_houses, 0, d.size(), d)
	var s := _bound(near_h); Gpu.run(pass_, s, Gpu.ints([0, n, 0, 0]), 10, 10); if n: Gpu.run(pass_, s, Gpu.ints([1, n, 0, 0]), 64, ceili(n / 4096.0))
	rd.free_rid(s)
func _bound(near_h: Texture2D) -> RID: return Gpu.bind([[0, "list", b_models], [1, "list", b_houses], [2, "list", b_lamps], [3, "list", b_cells], [4, "write", map], [5, "read", Gpu.land(near_h)]], pass_[0])
## The map of lamplight is painted a strip a frame. at_once: for pictures and when the setting is switched on.
func paint(near_h: Texture2D, at_once := false) -> void:
	while strip < STRIPS:
		if Gpu.rd(): RenderingServer.call_on_render_thread(_strip.bind(strip, near_h))
		strip += 1; if not at_once: return
func _strip(i: int, near_h: Texture2D) -> void: var s := _bound(near_h); Gpu.run(pass_, s, Gpu.ints([2, 0, i * SIDE / STRIPS, 0]), SIDE / 8, SIDE / 8 / STRIPS); Gpu.rd().free_rid(s)
