class_name SunMap
## Stored sunlight for the whole map: one number per spot, how high the shade reaches there. Worked out in one go whenever the sun or the city changes,
## then read once per pixel. This is what lets the live shadow layers rest when the camera is far away.
## Widest first: the wide map hands its shade down to the city. Only the mountains right around the city count: at low sun they shade its edge and leave most
## of it lit, which is how the user wants it. The far ranges would cover half the city.
const MAPS := [["sun_land", 2048, 3072.0], ["sun_city", 4096, 1792.0]]
var rd := RenderingServer.get_rendering_device(); var shader: RID; var pipe: RID; var linear: RID; var maps: Array[RID] = []; var views: Array[Texture2DRD] = []; var pending := Vector3.ZERO
var ground: Texture2D; var roofs: RoofMap; var part := [] # a city update in progress: [direction, pass]; one strip of a pass each frame, so no frame has to wait for it
const STRIPS := 8
var mids := {} # two working maps for each size, kept: making 32 MB of texture anew each time stalls the chip
func _init(near_h: Texture2D, roof_h: RoofMap) -> void:
	ground = near_h; roofs = roof_h
	for m in MAPS: views.append(Texture2DRD.new())
	if rd: RenderingServer.call_on_render_thread(_setup) # no graphics device when run headless
func _setup() -> void:
	shader = rd.shader_create_from_spirv((load("res://shaders/sunmap.glsl") as RDShaderFile).get_spirv()); pipe = rd.compute_pipeline_create(shader)
	var s := RDSamplerState.new(); s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; linear = rd.sampler_create(s)
	for m in MAPS: maps.append(_tex(m[1]))
	_bind.call_deferred()
func _bind() -> void:
	for i in MAPS.size(): views[i].texture_rd_rid = maps[i]; RenderingServer.global_shader_parameter_set(MAPS[i][0], views[i])
func _tex(n: int) -> RID:
	var f := RDTextureFormat.new(); f.width = n; f.height = n; f.format = RenderingDevice.DATA_FORMAT_R16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT; return rd.texture_create(f, RDTextureView.new())
## The sun moved: work out everything at once.
func update(to_sun: Vector3) -> void:
	part = []; if rd: RenderingServer.call_on_render_thread(_run.bind(to_sun))
## Only the city changed: redo its own map, a step at a time. Call `advance()` every frame.
func refresh(to_sun: Vector3) -> void: part = [to_sun, 0]
func advance() -> void:
	if part.is_empty() or rd == null: return
	RenderingServer.call_on_render_thread(_step.bind(part[0], 1, part[1] / STRIPS, part[1] % STRIPS, STRIPS)); part[1] += 1; if part[1] >= 3 * STRIPS: part = []
func _run(d: Vector3) -> void:
	for i in MAPS.size(): for k in 3: _step(d, i, k, 0, 1)
func _step(d: Vector3, i: int, k: int, strip: int, strips: int) -> void:
	var flat := Vector2(d.x, d.z); var slope := d.y / maxf(flat.length(), 0.001); flat = flat.normalized(); var n: int = MAPS[i][1]; var size: float = MAPS[i][2]
	if not mids.has(n): mids[n] = [_tex(n), _tex(n)]
	var mid: Array = mids[n]
	var from: RID = RenderingServer.texture_get_rd_texture(ground.get_rid()) if k == 0 else mid[k - 1]; var to: RID = [mid[0], mid[1], maps[i]][k]; var step := size / n * pow(16.0, k) * (1.0 if k == 0 else 0.9375); var u: Array[RDUniform] = []
	for q in [[from, 0], [roofs.tex, 1], [maps[i - 1] if i > 0 else roofs.tex, 2], [to, 3]]:
		var x := RDUniform.new(); x.binding = q[1]
		if q[1] == 3: x.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; x.add_id(q[0])
		else: x.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; x.add_id(linear); x.add_id(q[0])
		u.append(x)
	var set_ := rd.uniform_set_create(u, shader, 0); var pc := PackedFloat32Array([flat.x * step, flat.y * step, slope * step, size, 3072.0, 1792.0 if i == 1 and k == 0 else 0.0, MAPS[i - 1][2] if i > 0 else 0.0, float(k), float(strip * n / strips), 0.0, 0.0, 0.0]).to_byte_array()
	var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, pipe); rd.compute_list_bind_uniform_set(c, set_, 0); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, n / 8, n / 8 / strips, 1); rd.compute_list_end(); rd.free_rid(set_)
