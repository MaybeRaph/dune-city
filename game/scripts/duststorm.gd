class_name DustStorm
## The body of a sandstorm: a coarse 3-D picture of the dust before the camera, worked out anew every frame while there is one (shaders/duststorm.glsl).
## Its cost does not grow with the screen, and nothing at all is done on a calm day.
const SIZE := Vector3i(320, 176, 64); const NOISE := 128
var rd := RenderingServer.get_rendering_device(); var shader: RID; var pipe: RID; var shape: RID; var noise: RID; var out: RID; var sets: RID; var view := Texture3DRD.new()
func _init() -> void: if rd: RenderingServer.call_on_render_thread(_setup)
func _tex(size: Vector3i, f: RenderingDevice.DataFormat) -> RID:
	var t := RDTextureFormat.new(); t.texture_type = RenderingDevice.TEXTURE_TYPE_3D; t.width = size.x; t.height = size.y; t.depth = size.z; t.format = f
	t.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT; return rd.texture_create(t, RDTextureView.new())
func _image(at: int, t: RID) -> RDUniform: var u := RDUniform.new(); u.binding = at; u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.add_id(t); return u
func _setup() -> void:
	noise = _tex(Vector3i.ONE * NOISE, RenderingDevice.DATA_FORMAT_R8G8_UNORM); out = _tex(SIZE, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT); rd.texture_clear(out, Color(0, 0, 0, 0), 0, 1, 0, 1)
	var made := rd.shader_create_from_spirv((load("res://shaders/stormnoise.glsl") as RDShaderFile).get_spirv()); var p := rd.compute_pipeline_create(made); var s := rd.uniform_set_create([_image(0, noise)], made, 0)
	for i in 8:
		var pc := PackedInt32Array([i * NOISE / 8, 0, 0, 0]).to_byte_array(); var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, p); rd.compute_list_bind_uniform_set(c, s, 0); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, NOISE / 4, NOISE / 4, NOISE / 32); rd.compute_list_end()
	shader = rd.shader_create_from_spirv((load("res://shaders/duststorm.glsl") as RDShaderFile).get_spirv()); pipe = rd.compute_pipeline_create(shader)
	var ss := RDSamplerState.new(); ss.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; ss.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; for q in ["repeat_u", "repeat_v", "repeat_w"]: ss.set(q, RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT)
	var u := RDUniform.new(); u.binding = 1; u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; u.add_id(rd.sampler_create(ss)); u.add_id(noise); sets = rd.uniform_set_create([_image(0, out), u], shader, 0); _bind.call_deferred()
func _bind() -> void: view.texture_rd_rid = out; RenderingServer.global_shader_parameter_set("storm_tex", view)
## storm: as the shaders have it. look: {sun, relief, col, air, k}. blown: metres of wind.
func frame(cam: Camera3D, aspect: float, storm: Vector4, blown: float, reach: float, look: Dictionary) -> void:
	if rd == null or storm.y <= 0.0: return
	var b := cam.global_basis; var tall := tan(deg_to_rad(cam.fov) * 0.5); var r := b.x * tall * aspect; var u := b.y * tall; var f := -b.z; var e := cam.global_position
	var rows := [b.x / (tall * aspect), b.y / tall, f]; var m := Projection(); for i in 3: m[i] = Vector4(rows[0][i], rows[1][i], rows[2][i], 0.0) # world to picture: x and y still to be divided by z, the distance
	m[3] = Vector4(-rows[0].dot(e), -rows[1].dot(e), -rows[2].dot(e), 1.0); RenderingServer.global_shader_parameter_set("storm_map", m)
	var pc := PackedFloat32Array([e.x, e.y, e.z, blown, r.x, r.y, r.z, reach, u.x, u.y, u.z, 0, f.x, f.y, f.z, look.k, storm.x, storm.y, storm.z, storm.w, look.sun.x, look.sun.y, look.sun.z, look.relief, look.col.x, look.col.y, look.col.z, 0, look.air.x, look.air.y, look.air.z, 0]).to_byte_array()
	RenderingServer.call_on_render_thread(_run.bind(pc))
func _run(pc: PackedByteArray) -> void:
	if not sets.is_valid(): return
	var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, pipe); rd.compute_list_bind_uniform_set(c, sets, 0); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, ceili(SIZE.x / 8.0), ceili(SIZE.y / 8.0), 1); rd.compute_list_end()
