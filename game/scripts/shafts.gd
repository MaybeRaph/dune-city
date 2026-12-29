class_name Shafts
## Light that can be seen in the air, for the Ultra setting: beams between the mountains and the houses, and a glow over the lamps at night (shaders/shafts.glsl).
const SIZE := Vector3i(256, 144, 88); const NEAR := 9.0; const FAR := 9000.0
var main: Node; var pass_: Array; var box: Array[RID] = []; var sum: RID; var frame_box: RID; var view := Texture3DRD.new(); var n := 0; var rows := []; var fresh := true; var noise: DustStorm
var power := 0.11; var thick := 1.6; var dark := 0.75; var lamp := 0.0011; var high := 16.0
func _init(m: Node) -> void:
	main = m; if main.dust_air == null: main.dust_air = DustStorm.new()
	noise = main.dust_air; if Gpu.rd(): RenderingServer.call_on_render_thread(_setup)
func _setup() -> void:
	pass_ = Gpu.made("res://shaders/shafts.glsl"); for i in 2: box.append(Gpu.tex(SIZE.x, SIZE.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, SIZE.z))
	sum = Gpu.tex(SIZE.x, SIZE.y, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, SIZE.z); frame_box = Gpu.rd().uniform_buffer_create(12 * 16); (func() -> void: view.texture_rd_rid = sum; RenderingServer.global_shader_parameter_set("ray_tex", view)).call_deferred()
## The picture as rays (right, up, forward) and as rows that turn a place in the world into a place in the picture.
static func lens(cam: Camera3D, aspect: float) -> Dictionary:
	var b := cam.global_basis; var tall := tan(deg_to_rad(cam.fov) * 0.5); var e := cam.global_position; var r := [b.x / (tall * aspect), b.y / tall, -b.z]; return {eye = e, right = b.x * tall * aspect, up = b.y * tall, fwd = -b.z, rows = r.map(func(q: Vector3) -> Vector4: return Vector4(q.x, q.y, q.z, -q.dot(e)))}
func frame(l: Dictionary, look: Dictionary, sun_col: Vector3, still: float) -> void:
	if Gpu.rd() == null: return
	var m := Projection(); for i in 4: m[i] = Vector4(l.rows[0][i], l.rows[1][i], l.rows[2][i], 1.0 if i == 3 else 0.0)
	RenderingServer.global_shader_parameter_set("ray_map", m); RenderingServer.global_shader_parameter_set("ray_k", Vector4(1.0, NEAR, FAR, SIZE.z)); n += 1; if rows.is_empty(): rows = l.rows; fresh = true
	var k: Vector4 = look.k; var night: float = k.w; var a: Vector3 = look.haze; var lampcol := Vector3(1.0, 0.50, 0.17) * lamp * night
	var f := PackedFloat32Array(Gpu.v4(l.eye, float(n % 4096)) + Gpu.v4(l.right, main.blown) + Gpu.v4(l.up, 1.0 if fresh else 0.0) + Gpu.v4(l.fwd, thick)); for r in rows: f.append_array([r.x, r.y, r.z, r.w])
	f.append_array(Gpu.v4(main.sun_dir, power * still * (1.0 - 0.45 * night)) + Gpu.v4(sun_col, main.sunmap.mixed) + [k.x, k.y, k.z, k.w] + Gpu.v4(a, dark * still) + Gpu.v4(lampcol, high)); rows = l.rows; fresh = false
	RenderingServer.call_on_render_thread(_run.bind(f.to_byte_array(), n & 1, main.land_tex[0], main.fine.lamps.map))
func _run(f: PackedByteArray, side: int, near_h: Texture2D, lamp_map: RID) -> void:
	if box.size() < 2 or not noise.noise.is_valid() or not lamp_map.is_valid(): return
	var rd := Gpu.rd(); rd.buffer_update(frame_box, 0, f.size(), f); var s: SunMap = main.sunmap; var pc := func(mode: int) -> PackedByteArray: var b := PackedFloat32Array([0.0, NEAR, FAR, 0.0]).to_byte_array(); b.encode_s32(0, mode); return b
	var all := [[0, "box", frame_box], [1, "read", s.maps[0][0]], [2, "read", s.maps[1][0]], [3, "read", s.maps[0][1]], [4, "read", s.maps[1][1]], [5, "read", lamp_map], [6, "read", Gpu.land(near_h)], [7, "wrap", noise.noise]]
	for q in [[0, box[1 - side], box[side]], [1, box[side], sum]]: var u := Gpu.bind(all + [[8, "read", q[1]], [9, "write", q[2]]], pass_[0]); Gpu.run(pass_, u, pc.call(q[0]), ceili(SIZE.x / 8.0), ceili(SIZE.y / 8.0)); rd.free_rid(u)
func close() -> void: RenderingServer.global_shader_parameter_set("ray_k", Vector4.ZERO); rows = []
