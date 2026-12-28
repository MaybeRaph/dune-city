class_name SunMap
## Stored sunlight for the whole map: one number per spot, how high the shade reaches there, read once per pixel. This is what lets the live shadow layers rest
## when the camera is far away.
## The sun moves all day, so there are two of each map. While the picture fades from one to the other, the next is worked out aside, a strip a frame, for the
## place the sun will have reached by then. Shadows glide that way, and no frame has to wait.
## Widest first: the wide map hands its shade down to the city. Only the mountains right around the city count: at low sun they shade its edge and leave most
## of it lit, which is how the user wants it. The far ranges would cover half the city.
const MAPS := [["sun_land", 2048, 3072.0], ["sun_city", 4096, 1792.0]]
var rd := RenderingServer.get_rendering_device(); var shader: RID; var pipe: RID; var linear: RID; var maps := [[], []]; var views := [[], []] # [first pair, second pair], each [land, city]
var ground: Texture2D; var roofs: RoofMap
var shown := 0; var mixed := 0.0; var fading := false; var next := -1; var to := Vector3.UP; var done := Vector3.ZERO; var dirty := false
var plan: Array[Vector4i] = [] # what to do for one new pair: map, pass, strip, strips. Until READY it only fills working maps
const READY := 40
var span := 3.0; var due := 0.0 # seconds from one map to the next, and the strips owed by now
var mids := {} # two working maps for each size, kept: making 32 MB of texture anew each time stalls the chip
func _init(near_h: Texture2D, roof_h: RoofMap) -> void:
	ground = near_h; roofs = roof_h
	for q in [[0, 0, 4], [0, 1, 4], [1, 0, 16], [1, 1, 16], [0, 2, 4], [1, 2, 16]]: for i in q[2]: plan.append(Vector4i(q[0], q[1], i, q[2])) # every strip is about as much work
	for v in views: for m in MAPS: v.append(Texture2DRD.new())
	if rd: RenderingServer.call_on_render_thread(_setup) # no graphics device when run headless
func _setup() -> void:
	shader = rd.shader_create_from_spirv((load("res://shaders/sunmap.glsl") as RDShaderFile).get_spirv()); pipe = rd.compute_pipeline_create(shader)
	var s := RDSamplerState.new(); s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR; linear = rd.sampler_create(s)
	for v in maps: for m in MAPS: v.append(_tex(m[1]))
	_bind.call_deferred()
func _bind() -> void:
	for v in 2: for i in MAPS.size(): views[v][i].texture_rd_rid = maps[v][i]; RenderingServer.global_shader_parameter_set(MAPS[i][0] + ["", "_b"][v], views[v][i])
func _tex(n: int) -> RID:
	var f := RDTextureFormat.new(); f.width = n; f.height = n; f.format = RenderingDevice.DATA_FORMAT_R16_SFLOAT
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT; return rd.texture_create(f, RDTextureView.new())
## The sun jumped, or the land changed: work out everything at once.
func update(to_sun: Vector3) -> void:
	next = -1; dirty = false; done = to_sun; fading = false; mixed = float(shown); RenderingServer.global_shader_parameter_set("sun_mix", mixed)
	if rd: RenderingServer.call_on_render_thread(_run.bind(to_sun, shown))
## Every frame. ahead: where the sun stands so many seconds from now. Set `dirty` when the city has changed.
## Shadows creep, so one new map takes about three seconds, a strip every few frames, and the picture fades to it meanwhile. At low sun they race: then it is twice as quick.
## When the moon takes over from the sun it is dark, and the new map comes as fast as it can.
func advance(dt: float, ahead: Callable) -> void:
	if rd == null: return
	var far := done.angle_to(ahead.call(0.0)) > 0.1; span = 0.8 if far or dirty and not fading else lerpf(1.5, 3.0, smoothstep(0.15, 0.45, done.y))
	if fading: mixed = move_toward(mixed, float(shown), dt / (0.1 if far else span * 0.75)); fading = mixed != float(shown); RenderingServer.global_shader_parameter_set("sun_mix", mixed)
	if next >= 0 and to.angle_to(ahead.call(span)) > 0.1: next = 0; to = ahead.call(span) # the light changed hands under way
	if next < 0:
		var d: Vector3 = ahead.call(span * 1.9)
		if not dirty and d.angle_to(done) < 0.0004: return
		dirty = false; to = d; next = 0; due = 1.0
	due = minf(due + dt * plan.size() / span, 2.0) # never more than two in one frame
	while due >= 1.0 and next >= 0 and (next < READY or not fading): # the last pass writes the pair that is out of sight, so it waits until the fade is over
		due -= 1.0; RenderingServer.call_on_render_thread(_step.bind(to, plan[next], 1 - shown)); next += 1
		if next == plan.size(): next = -1; done = to; shown = 1 - shown; fading = true
func _run(d: Vector3, v: int) -> void:
	for i in MAPS.size(): for k in 3: _step(d, Vector4i(i, k, 0, 1), v)
func _step(d: Vector3, what: Vector4i, v: int) -> void:
	var i := what.x; var k := what.y; var strip := what.z; var strips := what.w; var flat := Vector2(d.x, d.z); var slope := d.y / maxf(flat.length(), 0.001); flat = flat.normalized(); var n: int = MAPS[i][1]; var size: float = MAPS[i][2]
	if not mids.has(n): mids[n] = [_tex(n), _tex(n)]
	var mid: Array = mids[n]
	var from: RID = RenderingServer.texture_get_rd_texture(ground.get_rid()) if k == 0 else mid[k - 1]; var out: RID = [mid[0], mid[1], maps[v][i]][k]; var step := size / n * pow(16.0, k) * (1.0 if k == 0 else 0.9375); var u: Array[RDUniform] = []
	for q in [[from, 0], [roofs.tex, 1], [maps[v][i - 1] if i > 0 else roofs.tex, 2], [out, 3]]:
		var x := RDUniform.new(); x.binding = q[1]
		if q[1] == 3: x.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; x.add_id(q[0])
		else: x.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; x.add_id(linear); x.add_id(q[0])
		u.append(x)
	var set_ := rd.uniform_set_create(u, shader, 0); var pc := PackedFloat32Array([flat.x * step, flat.y * step, slope * step, size, 3072.0, 1792.0 if i == 1 and k == 0 else 0.0, MAPS[i - 1][2] if i > 0 else 0.0, float(k), float(strip * n / strips), 0.0, 0.0, 0.0]).to_byte_array()
	var c := rd.compute_list_begin(); rd.compute_list_bind_compute_pipeline(c, pipe); rd.compute_list_bind_uniform_set(c, set_, 0); rd.compute_list_set_push_constant(c, pc, pc.size()); rd.compute_list_dispatch(c, n / 8, n / 8 / strips, 1); rd.compute_list_end(); rd.free_rid(set_)
