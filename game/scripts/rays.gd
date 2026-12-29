class_name Rays
## Traced light for the Ultra setting (shaders/rays.glsl): soft sun shadows, light thrown back by walls and sand, and lamplight from the windows, with real shadows.
## The picture is traced just before it is drawn, from the same camera. Every surface then looks up its own spot, and falls back on the light of the Standard setting
## where the rays saw something else: people and machines are not among the things the rays know.
const SIDE := 1024; const MOST := 8192
var main: Node; var city: CityView; var ok := false; var trace: Array; var soft: Array; var land: Array; var table: RID; var range_ := 0; var frame_box: RID; var sky: RID; var faces: RID
var blas := {}; var start := PackedInt32Array(); var kept: Array[RID] = []; var ground: RID; var points: RID; var ground_i: RID; var things := {}; var list: Array = []; var pics := {}; var size := Vector2i.ZERO; var n := 0; var last := {}; var land_for: Texture2D; var views := {soft = Texture2DRD.new(), sun = Texture2DRD.new(), geo = Texture2DRD.new()}
var lamp := 1.0; var back := 1.0; var wide := 0.012; var most := 40
static func can() -> bool: return Gpu.rd() != null and Gpu.rd().has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
func _init(m: Node) -> void: main = m; city = m.city; var shapes := _shapes(); RenderingServer.call_on_render_thread(_setup.bind(shapes))
## Each building model as bare triangles, and which way each of them looks.
func _shapes() -> Array:
	var out := []; var look := PackedFloat32Array([0, 1, 0, 0])
	for k in city.kit.size():
		var a: Array = city.meshes["%s_lod0" % city.kit[k].name].surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; start.append(look.size() / 4)
		for j in range(0, ix.size(), 3):
			var q := (v[ix[j + 2]] - v[ix[j]]).cross(v[ix[j + 1]] - v[ix[j]]).normalized(); if q.dot(nn[ix[j]]) < 0.0: q = -q
			look.append_array([q.x, q.y, q.z, 0.0])
		out.append([v.to_byte_array(), v.size(), ix.to_byte_array(), ix.size()])
	out.append(look.to_byte_array()); return out
const INPUT := RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT | RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT
func _solid(vb: RID, many: int, ib: RID, corners: int) -> RID:
	var g := RDAccelerationStructureGeometry.new(); g.flags = RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT; g.vertex_buffer = vb; g.vertex_stride = 12; g.vertex_count = many; g.vertex_format = RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT; g.index_buffer = ib; g.index_count = corners
	var b := Gpu.rd().blas_create([g], RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT); Gpu.rd().blas_build(b); return b
func _setup(shapes: Array) -> void:
	var rd := Gpu.rd(); var s := rd.shader_create_from_spirv((load("res://shaders/rays.glsl") as RDShaderFile).get_spirv()); var p := RDPipelineShader.new(); p.shader = s; var h := RDHitGroup.new(); h.closest_hit_shader = p; trace = [s, rd.raytracing_pipeline_create([p], [p], [h], 1)]
	table = rd.hit_sbt_create(trace[1], 8); range_ = rd.hit_sbt_range_alloc(table, 1); rd.hit_sbt_range_update(table, range_, 0, PackedInt32Array([0])); soft = Gpu.made("res://shaders/raysoft.glsl"); land = Gpu.made("res://shaders/rayland.glsl"); frame_box = rd.uniform_buffer_create(12 * 16)
	for k in shapes.size() - 1: var q: Array = shapes[k]; var vb := rd.vertex_buffer_create(q[0].size(), q[0], INPUT); var ib := rd.index_buffer_create(q[3], RenderingDevice.INDEX_BUFFER_FORMAT_UINT32, q[2], false, INPUT); blas[k] = _solid(vb, q[1], ib, q[3]); kept.append_array([vb, ib])
	var d: PackedByteArray = shapes[-1]; faces = rd.storage_buffer_create(d.size(), d); sky = rd.tlas_create(MOST, RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT); ok = trace[1].is_valid() and sky.is_valid() and soft[1].is_valid() and land[1].is_valid()
## The city or its land changed.
func update() -> void:
	if land_for != main.land_tex[0]:
		var faces_ := PackedByteArray()
		if land_for == null: var p := PlaneMesh.new(); p.subdivide_width = SIDE - 2; p.subdivide_depth = SIDE - 2; faces_ = (p.get_mesh_arrays()[Mesh.ARRAY_INDEX] as PackedInt32Array).to_byte_array() # Godot lists a million squares faster than a script can
		land_for = main.land_tex[0]; RenderingServer.call_on_render_thread(_land.bind(land_for, faces_)); last = {}
	var rising := {}; for q in city.moving: rising[q.id] = 1
	var now := {}; var out := []
	for id in city.items:
		if rising.has(id): continue
		var it: Dictionary = city.items[id]; var t: RDAccelerationStructureInstance = things.get(id)
		if t == null or t.get_meta("k", -1) != it.k or t.transform != it.t: t = RDAccelerationStructureInstance.new(); t.transform = it.t; t.id = start[it.k]; t.mask = 255; t.flags = RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT; t.set_meta("k", it.k)
		now[id] = t; out.append(t); if out.size() >= MOST - 1: break
	things = now; RenderingServer.call_on_render_thread(_world.bind(out))
func _world(out: Array) -> void:
	if not ok or not ground.is_valid(): return
	var g := RDAccelerationStructureInstance.new(); g.id = 0; g.mask = 255; g.hit_sbt_range = range_; g.flags = RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT; g.blas = ground; var all: Array[RDAccelerationStructureInstance] = [g]
	for t in out: t.blas = blas[t.get_meta("k")]; t.hit_sbt_range = range_; all.append(t)
	list = all; Gpu.rd().tlas_build(sky, all)
func _land(near_h: Texture2D, faces_: PackedByteArray) -> void:
	var rd := Gpu.rd(); var bits := INPUT | RenderingDevice.BUFFER_CREATION_AS_STORAGE_BIT; var many := (SIDE - 1) * (SIDE - 1) * 6; var first := not points.is_valid()
	if first: points = rd.vertex_buffer_create(SIDE * SIDE * 12, PackedByteArray(), bits); ground_i = rd.index_buffer_create(many, RenderingDevice.INDEX_BUFFER_FORMAT_UINT32, faces_, false, INPUT)
	var u := Gpu.bind([[0, "read", Gpu.land(near_h)], [1, "list", points]], land[0]); Gpu.run(land, u, Gpu.ints([SIDE, 0, 0, 0]), SIDE / 64, SIDE)
	rd.free_rid(u); if first: ground = _solid(points, SIDE * SIDE, ground_i, many)
	else: rd.blas_build(ground)
func _pictures(s: Vector2i) -> void:
	for q in pics: Gpu.rd().free_rid(pics[q])
	pics.clear(); for q in ["raw", "acc", "old", "p1", "p2", "geo", "geo_old"]: pics[q] = Gpu.tex(s.x, s.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT)
	for q in ["raw_u", "acc_u", "old_u", "p1_u", "p2_u"]: pics[q] = Gpu.tex(s.x, s.y, RenderingDevice.DATA_FORMAT_R16G16_SFLOAT)
	views.soft.texture_rd_rid = pics.p2; views.sun.texture_rd_rid = pics.p2_u; views.geo.texture_rd_rid = pics.geo; for q in views: RenderingServer.global_shader_parameter_set("rt_" + q, views[q])
func frame(l: Dictionary, look: Dictionary, sun_col: Vector3, pic: Vector2i) -> void:
	if not land_for: return
	n += 1; if pic != size: size = pic; last = {}; RenderingServer.call_on_render_thread(_pictures.bind(pic))
	var o: Dictionary = last if last.size() else l; var f := PackedFloat32Array(Gpu.v4(l.eye, float(n % 65536)) + Gpu.v4(l.right, lamp) + Gpu.v4(l.up, back) + Gpu.v4(l.fwd, 6000.0) + Gpu.v4(o.eye, 0.0 if last.size() else 1.0)); for r in o.rows: f.append_array([r.x, r.y, r.z, r.w])
	f.append_array(Gpu.v4(main.sun_dir, wide) + Gpu.v4(sun_col, main.sunmap.mixed) + Gpu.v4(look.fill, look.k.w) + Gpu.v4(look.bounce, 1.0 if main.fine.lamps.total else 0.0)); last = l
	RenderingServer.call_on_render_thread(_run.bind(f.to_byte_array(), pic, main.land_tex[0]))
func _run(f: PackedByteArray, s: Vector2i, near_h: Texture2D) -> void:
	var lamps: Lamps = main.fine.lamps; if not ok or list.is_empty() or pics.is_empty() or not lamps.b_lamps.is_valid(): return
	var rd := Gpu.rd(); rd.buffer_update(frame_box, 0, f.size(), f); var m: SunMap = main.sunmap; var h := Gpu.land(near_h)
	var u := Gpu.bind([[0, "box", frame_box], [1, "world", sky], [2, "write", pics.raw], [3, "write", pics.geo], [4, "write", pics.raw_u], [5, "read", h], [6, "read", m.maps[0][0]], [7, "read", m.maps[1][0]], [8, "read", m.maps[0][1]], [9, "read", m.maps[1][1]], [10, "list", lamps.b_lamps], [11, "list", lamps.b_cells], [12, "read", lamps.map], [13, "list", faces]], trace[0])
	var c := rd.raytracing_list_begin(); rd.raytracing_list_bind_raytracing_pipeline(c, trace[1]); rd.raytracing_list_bind_uniform_set(c, u, 0); rd.raytracing_list_trace_rays(c, 0, table, s.x, s.y, 1); rd.raytracing_list_end(); rd.free_rid(u)
	var steps := [[0, 1, "raw", "acc"], [1, 1, "acc", "p1"], [1, 2, "p1", "p2"], [1, 4, "p2", "p1"], [1, 8, "p1", "p2"]]
	for q in steps:
		u = Gpu.bind([[0, "box", frame_box], [1, "read", pics[q[2]]], [2, "read", pics.geo], [3, "read", pics[q[2] + "_u"]], [4, "read", pics.old], [5, "read", pics.geo_old], [6, "read", pics.old_u], [7, "write", pics[q[3]]], [8, "write", pics[q[3] + "_u"]]], soft[0]); Gpu.run(soft, u, Gpu.ints([q[0], q[1], 0, most]), ceili(s.x / 8.0), ceili(s.y / 8.0)); rd.free_rid(u)
		if q[0] == 0: for w in [["acc", "old"], ["acc_u", "old_u"], ["geo", "geo_old"]]: rd.texture_copy(pics[w[0]], pics[w[1]], Vector3.ZERO, Vector3.ZERO, Vector3(s.x, s.y, 1), 0, 0, 0, 0)
func close() -> void: RenderingServer.global_shader_parameter_set("rt_k", Vector4.ZERO); last = {}
