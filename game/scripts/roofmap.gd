class_name RoofMap
## Heights of the buildings above the ground, as one map of the whole city, kept both here (for the camera) and on the graphics chip (for shade).
## A building that appears or goes only rewrites its own patch; the blurred copies used for soft shade are then made again on the chip.
const N := 2048
const SIZE := 1792.0
const OUT := ["occ_a", "occ_b", "occ_c"]
const F := Image.FORMAT_RF
var img := Image.create_empty(N, N, false, F)
var rd := RenderingServer.get_rendering_device(); var tex: RID; var shader: RID; var pipe: RID; var linear: RID; var mids := {}; var full: Array[RID] = []; var views: Array[Texture2DRD] = []; var patches: Array = []; var whole := true
func _init() -> void:
	for i in 3: views.append(Texture2DRD.new())
	if rd: RenderingServer.call_on_render_thread(_setup)
func _tex(n: int, w := 0, data := PackedByteArray()) -> RID:
	var f := RDTextureFormat.new(); f.width = w if w else n; f.height = n; f.format = RenderingDevice.DATA_FORMAT_R16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT
	if data.is_empty(): f.usage_bits |= RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	return rd.texture_create(f, RDTextureView.new(), [data] if data.size() else [])
func _setup() -> void:
	shader = rd.shader_create_from_spirv((load("res://shaders/occ.glsl") as RDShaderFile).get_spirv()); pipe = rd.compute_pipeline_create(shader)
	var s := RDSamplerState.new(); s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; linear = rd.sampler_create(s)
	tex = _tex(N); for n in [512, 128, 64, 44]: mids[n] = _tex(n)
	for i in 3: full.append(_tex(1024))
	_bind.call_deferred()
func _bind() -> void: for i in 3: views[i].texture_rd_rid = full[i]; RenderingServer.global_shader_parameter_set(OUT[i], views[i])

func at(x: float, z: float) -> float: return img.get_pixel(clampi(int((x / SIZE + 0.5) * N), 0, N - 1), clampi(int((z / SIZE + 0.5) * N), 0, N - 1)).r
## Draw one building's heights in, centred on x, z.
func stamp(im: Image, x: float, z: float) -> Rect2i:
	var px := Vector2i(int((x / SIZE + 0.5) * N) - im.get_width() / 2, int((z / SIZE + 0.5) * N) - im.get_height() / 2); var pad := int(2.6 / (SIZE / N))
	var r := Rect2i(pad, pad, im.get_width() - 2 * pad, im.get_height() - 2 * pad); if r.size.x < 1 or r.size.y < 1: return Rect2i()
	img.blit_rect(im, r, px + r.position); var got := Rect2i(px + r.position, r.size).intersection(Rect2i(0, 0, N, N)); _note(got); return got
func erase(r: Rect2i) -> void: if r.has_area(): img.fill_rect(r, Color.BLACK); _note(r)
func _note(r: Rect2i) -> void: if not whole and r.has_area(): patches.append(r)
## Send what changed to the chip. Returns whether anything did.
func flush() -> bool:
	if not whole and patches.is_empty(): return false
	var list := []
	for r: Rect2i in [Rect2i(0, 0, N, N)] if whole else patches: var q := img.get_region(r); q.convert(Image.FORMAT_RH); list.append([r, q.get_data()])
	whole = false; patches = []
	if rd: RenderingServer.call_on_render_thread(_send.bind(list))
	return true
func _send(list: Array) -> void:
	for p in list:
		var r: Rect2i = p[0]
		if r.size.x == N: rd.texture_update(tex, 0, p[1]); continue
		var t := _tex(r.size.y, r.size.x, p[1]); rd.texture_copy(t, tex, Vector3.ZERO, Vector3(r.position.x, r.position.y, 0), Vector3(r.size.x, r.size.y, 1), 0, 0, 0, 0); rd.free_rid(t)
	_pass(tex, mids[512], 512, 0); _pass(mids[512], mids[128], 128, 0); _pass(mids[128], mids[64], 64, 1); _pass(mids[64], mids[44], 44, 1)
	for i in 3: _pass(mids[[512, 128, 44][i]], full[i], 1024, 2)
func _pass(from: RID, to: RID, n: int, mode: int) -> void:
	var a := RDUniform.new(); a.binding = 0; a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; a.add_id(linear); a.add_id(from); var b := RDUniform.new(); b.binding = 1; b.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; b.add_id(to)
	var u := rd.uniform_set_create([a, b], shader, 0); var pc := PackedFloat32Array([mode, 0, 0, 0]).to_byte_array(); var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, pipe); rd.compute_list_bind_uniform_set(c, u, 0); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, ceili(n / 8.0), ceili(n / 8.0), 1); rd.compute_list_end(); rd.free_rid(u)
## The lightly blurred heights as an image, for placing people and palms in the showcase city.
func soft() -> Image:
	var d := img.duplicate() as Image; d.resize(1024, 1024, Image.INTERPOLATE_BILINEAR); d.resize(512, 512, Image.INTERPOLATE_BILINEAR); d.resize(1024, 1024, Image.INTERPOLATE_CUBIC); return d
