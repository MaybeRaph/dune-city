class_name Gpu
## Short ways to say things to the graphics card, for the passes of the Ultra setting. Call them on the render thread only.
const LINEAR := {}
static var smooth_: RID; static var wrap_: RID
static func rd() -> RenderingDevice: return RenderingServer.get_rendering_device()
static func tex(w: int, h: int, f: RenderingDevice.DataFormat, deep := 0) -> RID:
	var t := RDTextureFormat.new(); t.width = w; t.height = h; t.format = f; if deep: t.texture_type = RenderingDevice.TEXTURE_TYPE_3D; t.depth = deep
	t.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT; var r := rd().texture_create(t, RDTextureView.new()); rd().texture_clear(r, Color(0, 0, 0, 0), 0, 1, 0, 1); return r
static func smooth() -> RID:
	if not smooth_.is_valid():
		for k in 2:
			var s := RDSamplerState.new(); s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
			if k: for q in ["repeat_u", "repeat_v", "repeat_w"]: s.set(q, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
			if k: wrap_ = rd().sampler_create(s)
			else: smooth_ = rd().sampler_create(s)
	return smooth_
## what: [binding, kind, thing]. Kinds: "read" a picture through a filter, "wrap" the same without edges, "write", "box" numbers that rarely change size (uniform), "list" long lists, "world" what rays run through.
static func bind(what: Array, shader: RID) -> RID:
	var all: Array[RDUniform] = []; smooth()
	for q in what:
		var u := RDUniform.new(); u.binding = q[0]
		match q[1]:
			"read", "wrap": u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; u.add_id(smooth_ if q[1] == "read" else wrap_)
			"write": u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
			"box": u.uniform_type = RenderingDevice.UNIFORM_TYPE_UNIFORM_BUFFER
			"list": u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER
			"world": u.uniform_type = RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE
		u.add_id(q[2]); all.append(u)
	return rd().uniform_set_create(all, shader, 0)
static func made(path: String) -> Array: var s := rd().shader_create_from_spirv((load(path) as RDShaderFile).get_spirv()); return [s, rd().compute_pipeline_create(s)]
static func run(pass_: Array, set_: RID, pc: PackedByteArray, x: int, y: int, z := 1) -> void:
	if not pass_[1].is_valid(): return
	var c := rd().compute_list_begin(); rd().compute_list_bind_compute_pipeline(c, pass_[1]); rd().compute_list_bind_uniform_set(c, set_, 0); if pc.size(): rd().compute_list_set_push_constant(c, pc, pc.size())
	rd().compute_list_dispatch(c, x, y, z); rd().compute_list_end()
static func ints(a: Array) -> PackedByteArray: return PackedInt32Array(a).to_byte_array()
static func land(t: Texture2D) -> RID: return RenderingServer.texture_get_rd_texture(t.get_rid())
static func v4(v: Vector3, w := 0.0) -> Array: return [v.x, v.y, v.z, w]
