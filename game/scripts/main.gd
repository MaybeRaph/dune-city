extends Node
## Look and performance test: one rock shelf, a dense block of city, Arrakis light, frame counter.
## After "--": shot=<view> out=<png>  |  bench=<seconds> views=a,b  |  time=<preset> res=3840x2160 scale=0.667 mode=spatial|temporal|native people=6000
const PRESETS := Daylight.LOOKS
## position, look-at, vertical field of view
const VIEWS := {
	"play": [Vector3(60, 420, 520), Vector3(-10, 0, 10), 28.0],
	"bowl": [Vector3(520, 92, 1290), Vector3(-90, 30, 0), 30.0],
	"residence": [Vector3(-210, 165, -170), Vector3(50, 25, -430), 34.0],
	"desert": [Vector3(60, 120, -560), Vector3(-30, 0, 100), 34.0],
	"wide": [Vector3(300, 900, 1250), Vector3(-20, 0, -60), 30.0],
	"people": [Vector3(30, 9, -232), Vector3(12, 1, -275), 30.0],
	"plaza": [Vector3(70, 26, -190), Vector3(0, 4, -285), 34.0],
	"roofs": [Vector3(95, 62, 215), Vector3(20, 6, 90), 30.0],
	"street": [Vector3(-10, 38, -215), Vector3(30, 14, -380), 40.0],
}
const CITY := 1792.0
var land: Node3D; var globe: PlanetView; var land_tex := []; var tops_land := PackedFloat32Array(); var far_tiles: Array[MeshInstance3D] = []; var tiles := []; var sun_dir := Vector3.UP # land: everything that belongs to the city on screen, its ground too
var off := false; var live := false # live: the player's own city; otherwise the finished showcase city that tests and pictures use
const NEAR := 3072.0
var args := {}; var vp: Viewport; var world: Node3D; var cam: Camera3D; var sun: DirectionalLight3D; var sky: ShaderMaterial; var dust_mat: ShaderMaterial; var hud: Label
var lod_nodes: Array[MultiMeshInstance3D] = []; var land_nodes: Array[MeshInstance3D] = []; var eye_k := 1.0; var near_img: Image; var far_img: Image; var tops := PackedFloat32Array(); var stats := {}; var yaw := 0.13; var pitch := 0.75; var dist := 660.0; var focus := Vector3(-10, 0, 10); var preset := "day"; var t_hist: Array[float] = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1); args[p[0]] = p[1] if p.size() > 1 else "1"
	if args.has("profile"): profile = "user://profile_%s.cfg" % args.profile; save_file = "user://city_%s.save" % args.profile; worlds_dir = "user://worlds_%s" % args.profile # a second player on the same computer, for trying things out
	off = args.has("shot") or args.has("bench"); live = args.has("game") or not (off or args.has("showcase"))
	world = Node3D.new(); land = Node3D.new(); world.add_child(land)
	if off:
		var w := get_window(); w.set_flag(Window.FLAG_NO_FOCUS, true); w.always_on_top = true; w.size = Vector2i(480, 270); w.position = DisplayServer.screen_get_position() + Vector2i(40, 80 + 300 * int(args.get("slot", OS.get_environment("SLOT")))) # tests side by side: one place each, for a covered window draws nothing
		var sv := SubViewport.new(); var r: PackedStringArray = args.get("res", "3840x2160").split("x"); sv.size = Vector2i(int(r[0]), int(r[1])); sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv); vp = sv; var tr := TextureRect.new(); tr.texture = sv.get_texture(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(tr); sv.add_child(world)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	else:
		vp = get_viewport(); add_child(world); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 60
	var mode: String = args.get("mode", "plain") # MetalFX ("spatial") is a little crisper but uses about 30% of all graphics power, more than drawing the city
	vp.scaling_3d_scale = 1.0 if mode == "native" else float(args.get("scale", str(LEVELS[0])))
	vp.scaling_3d_mode = {"spatial": Viewport.SCALING_3D_MODE_METALFX_SPATIAL, "temporal": Viewport.SCALING_3D_MODE_METALFX_TEMPORAL, "native": Viewport.SCALING_3D_MODE_BILINEAR, "plain": Viewport.SCALING_3D_MODE_BILINEAR}[mode]
	vp.msaa_3d = {"0": Viewport.MSAA_DISABLED, "2": Viewport.MSAA_2X, "4": Viewport.MSAA_4X}[args.get("msaa", "2" if mode != "temporal" else "0")]
	vp.positional_shadow_atlas_size = 0
	var t0 := Time.get_ticks_msec()
	puff_mat = shader("puff"); puff_mat.set_shader_parameter("noise_tex", tex("noise"))
	plume_mat = shader("puff"); plume_mat.set_shader_parameter("noise_tex", tex("noise"))
	_ground(); _city(); _tops(); _people(int(args.get("people", "6000"))); _light(); _dust(); _finish(); if not live: _palms()
	print("BUILD ms ", Time.get_ticks_msec() - t0, " ", stats)
	cam = Camera3D.new(); cam.near = 5.0; cam.far = 14000.0; world.add_child(cam); cam.current = true
	fine = Ultra.new(self); apply_preset(args.get("time", "day")); if args.get("ultra", "0") == "1": fine.turn(true)
	if args.has("globe"): _planet_pics()
	elif args.has("shot"): _shots()
	elif args.has("bench"): _bench()
	else: sound = Sound.new(self); add_child(sound); menu(); begin(); snap = true; _orbit(); title.open(true)

var tex_seen := {}
func tex(n: String, mip := true) -> Texture2D:
	if tex_seen.has(n): return tex_seen[n]
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s.png" % n))
	if mip: im.generate_mipmaps()
	tex_seen[n] = ImageTexture.create_from_image(im); return tex_seen[n]
func tex_array(names: Array) -> Texture2DArray:
	var l: Array[Image] = []
	for n in names: var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s.png" % n)); im.convert(Image.FORMAT_RGBA8); im.generate_mipmaps(); l.append(im)
	var t := Texture2DArray.new(); t.create_from_images(l); return t
func raw(n: String, size: int) -> Image: return Image.create_from_data(size, size, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://assets/%s.bin" % n))
func ground_y(x: float, z: float) -> float:
	var s := near_img.get_width() / NEAR; return near_img.get_pixel(clampi(int((x + NEAR / 2) * s), 0, 2047), clampi(int((z + NEAR / 2) * s), 0, 2047)).r
## Terrain height anywhere, including the mountains outside the city map.
func land_y(x: float, z: float) -> float:
	if absf(x) < NEAR / 2 - 4 and absf(z) < NEAR / 2 - 4: return ground_y(x, z)
	return far_img.get_pixel(clampi(int((x / 24576.0 + 0.5) * 2048), 0, 2047), clampi(int((z / 24576.0 + 0.5) * 2048), 0, 2047)).r
## Coarse map (48 m cells) of the highest thing in each cell, land or roof, so the camera knows what it might cut into.
const TN := 192
const TC := 48.0
func _tops() -> void: # the bare land is worked out once; the city's own part again whenever it is replaced
	if tops_land.is_empty(): tops_land = land_tops(near_img, far_img)
	tops = tops_land.duplicate(); var a := int(TN / 2 - CITY / 2 / TC) - 1; for j in range(a, TN - a): for i in range(a, TN - a): _top(i, j)
static func land_tops(near: Image, far: Image) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize(TN * TN)
	for j in TN: for i in TN:
		var top := -50.0
		for q in 16:
			var x := (i - TN / 2 + (q % 4 + 0.5) / 4.0) * TC; var z := (j - TN / 2 + (q / 4 + 0.5) / 4.0) * TC
			top = maxf(top, near.get_pixel(clampi(int((x / NEAR + 0.5) * 2048), 0, 2047), clampi(int((z / NEAR + 0.5) * 2048), 0, 2047)).r if absf(x) < NEAR / 2 - 4 and absf(z) < NEAR / 2 - 4 else far.get_pixel(clampi(int((x / 24576.0 + 0.5) * 2048), 0, 2047), clampi(int((z / 24576.0 + 0.5) * 2048), 0, 2047)).r)
		out[j * TN + i] = top + 12.0
	return out
func _top(i: int, j: int) -> void:
	var top := -50.0
	for q in 16:
		var x := (i - TN / 2 + (q % 4 + 0.5) / 4.0) * TC; var z := (j - TN / 2 + (q / 4 + 0.5) / 4.0) * TC; var h := land_y(x, z)
		if absf(x) < CITY / 2 and absf(z) < CITY / 2: h += city.roofs.at(x, z)
		top = maxf(top, h)
	tops[j * TN + i] = top + 12.0
func top_at(x: float, z: float) -> float:
	var i := int(x / TC + TN / 2); var j := int(z / TC + TN / 2); return tops[j * TN + i] if i >= 0 and j >= 0 and i < TN and j < TN else land_y(x, z) + 60.0
var painted_with := []; var fine: Ultra; var look_now := {} # every material and the file its shader comes from; the Ultra setting; the light as it is painted now
func shader(n: String) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = fine._more(n) if fine and fine.on else load("res://shaders/%s.gdshader" % n); painted_with.append([weakref(m), n]); return m

func grid(size: float, n: int, skirt: float) -> ArrayMesh:
	var v := PackedVector3Array(); var ix := PackedInt32Array(); var m := n + 2
	for j in m + 1: for i in m + 1:
		var e := i == 0 or j == 0 or i == m or j == m
		v.append(Vector3(clampf((i - 1.0) / n, 0, 1) * size - size / 2, -skirt if e else 0.0, clampf((j - 1.0) / n, 0, 1) * size - size / 2))
	for j in m: for i in m:
		var a := j * (m + 1) + i; ix.append_array([a, a + 1, a + m + 1, a + 1, a + m + 2, a + m + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); return am

func _ground() -> void:
	near_img = raw("near_h", 2048); var hn := ImageTexture.create_from_image(near_img); far_img = raw("far_h", 2048); var hf := ImageTexture.create_from_image(far_img)
	RenderingServer.global_shader_parameter_set("near_h", hn)
	var mats := []
	for far in 4: # near mesh in three versions, then the far land
		var m := shader("ground"); m.set_shader_parameter("next_cell", [4.0, 8.0, 0.0, 0.0][far]); m.set_shader_parameter("fold_end", [900.0, 1900.0, 0.0, 0.0][far]); m.set_shader_parameter("h_near", hn); m.set_shader_parameter("h_far", hf); m.set_shader_parameter("n_near", tex("near_n")); m.set_shader_parameter("n_far", tex("far_n")); land_tex = [hn, hf, tex("near_n"), tex("far_n")]
		m.set_shader_parameter("rock_tex", tex("rock")); m.set_shader_parameter("sand_tex", tex("sand")); m.set_shader_parameter("noise_tex", tex("noise")); m.set_shader_parameter("is_far", far == 3); mats.append(m); soil.append(m)
	var lods := [[grid(256, 128, 8), 0.0, 900.0], [grid(256, 64, 10), 900.0, 1900.0], [grid(256, 32, 14), 1900.0, 0.0]]
	rough = lods[0][0]; even = lods[1][0]
	for j in 12: for i in 12: for l in lods:
		var mi := MeshInstance3D.new(); mi.mesh = l[0]; mi.material_override = mats[lods.find(l)]; mi.position = Vector3((i - 5.5) * 256, 0, (j - 5.5) * 256); mi.custom_aabb = AABB(Vector3(-128, -70, -128), Vector3(256, 590, 256)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_begin = l[1]; mi.visibility_range_end = l[2]; mi.set_meta("lod", Vector2(l[1], l[2])); land_nodes.append(mi); land.add_child(mi); if l[1] == 0.0: tiles.append(mi)
	lay(reliefs(near_img))
	for j in 8: for i in 8:
		var mi := MeshInstance3D.new(); mi.mesh = grid(3072, 96, 80); mi.material_override = mats[3]; mi.position = Vector3((i - 3.5) * 3072, 0, (j - 3.5) * 3072); mi.custom_aabb = AABB(Vector3(-1536, -1700, -1536), Vector3(3072, 2940, 3072)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; land.add_child(mi); far_tiles.append(mi)
var rough: ArrayMesh; var even: ArrayMesh
## Lowest and highest ground in each of the 144 squares round a city.
static func reliefs(im: Image) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in 12: for i in 12:
		var part := im.get_region(Rect2i(clampi(int((i * 256.0) / 1.5), 0, 1877), clampi(int((j * 256.0) / 1.5), 0, 1877), 171, 171)); part.resize(24, 24, Image.INTERPOLATE_BILINEAR); var lo := 1e9; var hi := -1e9
		for n in 576: var h := part.get_pixel(n % 24, n / 24).r; lo = minf(lo, h); hi = maxf(hi, h)
		out.append(Vector2(lo, hi))
	return out
## Fit the ground meshes to the land: nearly flat sand needs no fine mesh. (Hills throw no live shadows; the stored sunlight has their shade.)
func lay(r: PackedVector2Array) -> void: for n in r.size(): tiles[n].mesh = even if r[n].y - r[n].x < 22.0 else rough
## Put another city on screen: its land, its buildings, its desert. The one that leaves keeps running in the background.
var visiting := false
func visit(c: int, at_once := false) -> void: # a piece a frame, while it is still too far off to be drawn, so the flight there never stumbles
	var s: Dictionary = globe.sites[c]; if land.visible: globe._portrait(); land.visible = false
	var here: Sim = realm.sims[c]
	visiting = true; var t0 := Time.get_ticks_usec(); var cost := []; near_img = s.near_img; far_img = s.far_img; tops_land = s.tops; land_tex = s.tex
	for m in soil: for q in [["h_near", 0], ["h_far", 1], ["n_near", 2], ["n_far", 3]]: m.set_shader_parameter(q[0], s.tex[q[1]])
	storm_last = -200000.0; RenderingServer.global_shader_parameter_set("near_h", s.tex[0]); sunmap.ground = s.tex[0]; globe.cur = c; globe._use_land(c); sim = here; sim.removed.clear(); sim.added.clear(); sim.map_changed = true; folk_last = sim.people
	_wild(); if wild and realm: realm.hush("Your people have reached %s." % Planet.SITES[globe.cur].land); realm.hush("%d people have set out for %s." % [Refuge.PARTY, Planet.SITES[globe.cur].land])
	desert.reset(); if not s.has("relief"): s.relief = reliefs(near_img)
	var parts := [func() -> void: lay(s.relief); for id in city.items.keys(): city.remove(id, true)]; var all: Array = sim.houses.keys()
	for n in range(0, all.size(), 90): parts.append(func() -> void: sim.added.append_array(all.slice(n, n + 90).filter(func(id): return sim.houses.has(id))); sync(true))
	parts.append(city.flush); parts.append(func() -> void: tops = tops_land.duplicate()); var a := int(TN / 2 - CITY / 2 / TC) - 1; var step := ceili((TN - 2 * a) / 4.0)
	for n in 4: parts.append(func() -> void: for y in range(a + n * step, mini(a + n * step + step, TN - a)): for x in range(a, TN - a): _top(x, y))
	parts.append(func() -> void: well_for = ""; sunmap.update(sun_dir))
	for f in parts:
		if not at_once: await get_tree().process_frame
		if sim != here: return # sent somewhere else meanwhile
		t0 = Time.get_ticks_usec(); f.call(); cost.append(snappedf((Time.get_ticks_usec() - t0) / 1000.0, 0.1))
	visiting = false; if off: print("VISIT %d: %s ms" % [c, cost])

## The deep desert looks different: darker rock and stone, no palms, thicker and redder air (paint_sky).
var palms: Array[Node3D] = []; var wild := false; var wild_now := 0.0
func _wild() -> void:
	wild = sim is Refuge; for p in palms: p.visible = not wild
	for m in soil: m.set_shader_parameter("deep_land", 1.0 if wild else 0.0)
	for m in city.stones: m.set_shader_parameter("stone_a", Vector3(0.27, 0.205, 0.158) if wild else Vector3(0.40, 0.322, 0.256)); m.set_shader_parameter("stone_b", Vector3(0.47, 0.375, 0.296) if wild else Vector3(0.63, 0.535, 0.448))
var soil: Array[ShaderMaterial] = []; var puff_mat: ShaderMaterial; var plume_mat: ShaderMaterial; var city: CityView; var sim: Sim; var desert: DesertView; var film_clock := 0.0
func _city() -> void:
	city = CityView.new(self); var ground := ImageTexture.create_from_image(near_img)
	if live: sim = Sim.new(near_img.get_data().to_float32_array(), 2048, NEAR); start(); desert = DesertView.new(self)
	else:
		var n := 0
		for it in JSON.parse_string(FileAccess.get_file_as_string(args.get("layout", "res://assets/city.json"))): n += 1; city.add(n, int(it[0]), Transform3D(Basis(Vector3.UP, int(it[4]) * PI / 2) * Basis.from_scale(Vector3(it[5], it[6], it[7])), Vector3(it[1], it[2], it[3])), it[8])
	city.flush(); sunmap = SunMap.new(ground, city.roofs); set_lod(float(args.get("lod", "1.0"))); stats = {buildings = city.items.size(), groups = city.groups.size()}
	if not live: set_meta("occ_a", city.roofs.soft())
func new_cast(node: GeometryInstance3D, c: Vector2i) -> int:
	casts.append(node); cast_box.append(AABB()); cast_from.append(Vector3.ZERO); cast_end.append(-1.0); cast_on.append(true)
	var g: int = cast_cells.get_or_add(c, cast_cells.size()); if g == cell_box.size(): cell_box.append(AABB()); cell_list.append(PackedInt32Array())
	cell_list[g].append(casts.size() - 1); return casts.size() - 1
func set_cast(n: int, box: AABB, from: Vector3, end: float, c: Vector2i) -> void:
	cast_box[n] = box; cast_from[n] = from; cast_end[n] = end; var g: int = cast_cells[c]; var all := AABB()
	for m in cell_list[g]: if cast_end[m] > 0.0: all = cast_box[m] if all.size == Vector3.ZERO else all.merge(cast_box[m])
	cell_box[g] = all

func set_lod(k: float) -> void:
	eye_k = k; RenderingServer.global_shader_parameter_set("eye", Vector4(cam.position.x, cam.position.y, cam.position.z, k) if cam else Vector4(0, 0, 0, k))
	for n in lod_nodes + land_nodes: var r: Vector2 = n.get_meta("lod"); n.visibility_range_begin = r.x * k; n.visibility_range_end = r.y * k
func _box(st: SurfaceTool, a: Vector3, b: Vector3, top := 1.0) -> void:
	var c := (a + b) / 2; var h := (b - a) / 2; var p := []
	for y in 2: for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: p.append(Vector3(c.x + s.x * h.x * (top if y else 1.0), a.y if y == 0 else b.y, c.z + s.y * h.z * (top if y else 1.0)))
	for f in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		var n: Vector3 = (p[f[3]] - p[f[0]]).cross(p[f[1]] - p[f[0]]).normalized()
		for i in [0, 1, 2, 0, 2, 3]: st.set_normal(-n if n.dot(p[f[0]] - c) < 0 else n); st.add_vertex(p[f[i]])
const KINDS := ["robe", "cloak", "worker"]
const CROWD_NEAR := 85.0
const CROWD_FAR := 230.0
var folk_cell := {}; var folk_mm := []; var folk_at := Vector3(1e9, 0, 0); var folk_dir := Vector3.ZERO
func _roof(occ: Image, x: float, z: float) -> float: return occ.get_pixel(clampi(int((x / CITY + 0.5) * 1024), 0, 1023), clampi(int((z / CITY + 0.5) * 1024), 0, 1023)).r
func _models(file: String) -> Dictionary:
	var out := {}; var sc: Node = (load("res://assets/%s.glb" % file) as PackedScene).instantiate()
	for c in sc.find_children("*", "MeshInstance3D", true, false): out[String(c.name)] = c.mesh
	sc.free(); return out
func _people(count: int) -> void:
	if count == 0: return
	var mesh := _models("people"); folk_mesh = mesh["robe_lod2"]; folk_far = shader("people"); folk_far.set_shader_parameter("far_crowd", true); var mat := shader("people")
	for k in 6:
		var mm := _crowd_mm(mesh["%s_lod%d" % [KINDS[k % 3], k / 3]], 420); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.custom_aabb = AABB(Vector3(-900, -30, -900), Vector3(1800, 120, 1800)); land.add_child(mi); folk_mm.append(mm)
	if live: # they come with the city
		if folk_all: for c in folk_due.keys(): _folk(c)
		return
	var rng := RandomNumberGenerator.new(); rng.seed = 5; var occ: Image = get_meta("occ_a"); var cells := {}; var tries := 0; var made := 0
	while made < count and tries < count * 60:
		tries += 1; var x: float; var z: float
		if made < count / 10: x = 20 + rng.randfn(0, 48); z = -265 + rng.randfn(0, 22)
		elif made < count / 4: x = -60 + rng.randf_range(-6, 6); z = rng.randf_range(170, 430)
		else: x = rng.randf_range(-700, 700); z = rng.randf_range(-700, 470)
		if _roof(occ, x, z) > 0.5 or ground_y(x, z) > 12 or absf(ground_y(x + 2.0, z) - ground_y(x - 2.0, z)) + absf(ground_y(x, z + 2.0) - ground_y(x, z - 2.0)) > 1.4: continue
		var cd := Color(rng.randf(), rng.randf(), rng.randf() * rng.randf(), rng.randf()); var turn := 0.0; var fits := false
		for t in 4: # a beat that stays clear of walls
			turn = t * PI / 2 + rng.randfn(0, 0.12); var reach := (6.0 + cd.b * 16.0) * 0.5 + 0.6; fits = true
			for q in [-1.0, -0.66, -0.33, 0.33, 0.66, 1.0]: if _roof(occ, x + sin(turn) * reach * q, z + cos(turn) * reach * q) > 0.5 or absf(ground_y(x + sin(turn) * reach * q, z + cos(turn) * reach * q) - ground_y(x, z)) > 1.6: fits = false
			if fits: break
		if not fits: cd.g = 0.1 # no room to walk: stand
		var b := Basis(Vector3.UP, turn); var f := PackedFloat32Array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, 0, b.x.z, b.y.z, b.z.z, z, cd.r, cd.g, cd.b, cd.a])
		var c := Vector2i(floori(x / 224), floori(z / 224)); if not cells.has(c): cells[c] = PackedFloat32Array()
		cells[c].append_array(f); made += 1
	for c in cells: folk_put(c, cells[c])
	stats.people = made
var folk_all := false; var folk_mesh: Mesh; var folk_far: ShaderMaterial; var folk_node := {}
## Everyone in one 224 m square, 16 numbers each. Replaces whoever was there.
func folk_put(c: Vector2i, all: PackedFloat32Array) -> void:
	for j in 4: for i in 4: folk_cell.erase(c * 4 + Vector2i(i, j))
	for n in all.size() / 16: var f := all.slice(n * 16, n * 16 + 16); folk_cell.get_or_add(Vector2i(floori(f[3] / 56), floori(f[11] / 56)), []).append(f)
	if not folk_node.has(c):
		if all.is_empty(): return
		var mi := MultiMeshInstance3D.new(); mi.material_override = folk_far; mi.custom_aabb = AABB(Vector3(c.x * 224 - 20, -20, c.y * 224 - 20), Vector3(264, 60, 264)); mi.visibility_range_end = 1500; land.add_child(mi); folk_node[c] = mi
	var mm := _crowd_mm(folk_mesh, all.size() / 16); if all.size(): mm.buffer = all; mm.visible_instance_count = -1
	folk_node[c].multimesh = mm; folk_at = Vector3(1e9, 0, 0)
func _crowd_mm(mesh: Mesh, n: int) -> MultiMesh:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = n; mm.visible_instance_count = 0; return mm
## Hand the detailed models to the people near the camera; the simple crowd hides itself inside that circle.
func crowd() -> void:
	if folk_cell.is_empty() or folk_mm.is_empty(): return
	var o := cam.position; var d := -cam.global_basis.z
	if o.distance_squared_to(folk_at) < 4.0 and d.dot(folk_dir) > 0.9995: return
	folk_at = o; folk_dir = d; RenderingServer.global_shader_parameter_set("crowd", Vector4(o.x, o.y, o.z, CROWD_FAR)); var buf: Array[PackedFloat32Array] = []; for k in 6: buf.append(PackedFloat32Array())
	if o.y < CROWD_FAR + 20:
		var c := Vector2i(floori(o.x / 56), floori(o.z / 56)); var cone := cos(minf(atan(tan(deg_to_rad(cam.fov * 0.5)) * 2.05) + 0.06, 1.4))
		for j in range(-5, 6):
			for i in range(-5, 6):
				for f: PackedFloat32Array in folk_cell.get(c + Vector2i(i, j), []):
					var to_it := Vector3(f[3] - o.x, ground_y(f[3], f[11]) - o.y, f[11] - o.z); var far := to_it.length()
					if far > CROWD_FAR or (far > 30.0 and to_it.dot(d) < far * cone): continue
					buf[int(f[12] * 997.0) % 3 + (0 if far < CROWD_NEAR else 3)].append_array(f)
	for k in 6:
		var mm: MultiMesh = folk_mm[k]; var n := mini(buf[k].size() / 16, mm.instance_count); buf[k].resize(mm.instance_count * 16); mm.buffer = buf[k]; mm.visible_instance_count = n
func _palms() -> void:
	var mesh := _models("palm"); var mats := [shader("prop"), shader("prop")]; mats[0].set_shader_parameter("fade_out", 330.0); mats[1].set_shader_parameter("fade_in", 270.0); var at: Array[Vector2] = []
	for i in 11: for z in [-306.0, -226.0]: at.append(Vector2(-92.0 + i * 21.0, z))
	for i in 9: for x in [-72.0, -48.0]: at.append(Vector2(x, 176.0 + i * 31.0))
	for i in at.size():
		var p := at[i]; if ground_y(p.x, p.y) > 5.0: continue
		if _roof(get_meta("occ_a"), p.x, p.y) > 0.5: continue
		for l in 2:
			var mi := MeshInstance3D.new(); mi.mesh = mesh["palm_lod%d" % l]; mi.material_override = mats[l]; mi.position = Vector3(p.x, ground_y(p.x, p.y) - 0.3, p.y); mi.rotation.y = i * 1.7; mi.scale = Vector3.ONE * (0.82 + 0.05 * (i * 7 % 6)); mi.visibility_range_begin = [0, 255][l]; mi.visibility_range_end = [345, 2600][l]; land.add_child(mi); palms.append(mi)

func _light() -> void:
	sun = DirectionalLight3D.new(); sun.shadow_enabled = args.get("shadow", "1") == "1"; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if args.get("splits", "4") == "4" else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 2600.0; sun.directional_shadow_split_1 = 0.36; sun.directional_shadow_fade_start = 0.9; sun.shadow_bias = 0.05; sun.shadow_normal_bias = 0.8; sun.shadow_blur = float(args.get("blur", "0.8")); RenderingServer.directional_soft_shadow_filter_set_quality(int(args.get("sq", "2"))); RenderingServer.directional_shadow_atlas_set_size(int(args.get("atlas", "4096")), true); sun.directional_shadow_pancake_size = float(args.get("pancake", "1200")); sun.directional_shadow_blend_splits = args.get("blend", "1") == "1"; world.add_child(sun)
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; sky = shader("sky"); e.sky = Sky.new(); e.sky.sky_material = sky; e.sky.radiance_size = Sky.RADIANCE_SIZE_32; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.5, 0.45, 0.38); e.ambient_light_energy = 0.35; e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true; e.fog_density = 0.0; e.fog_sky_affect = 0.0; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	if args.get("glow", "1") == "1": _halation(e)
	env = e; e.adjustment_enabled = args.get("grade", "1") == "1"
	RenderingServer.global_shader_parameter_set("cloud_tex", tex("noise")); RenderingServer.global_shader_parameter_set("grain_tex", tex("grain", false)); RenderingServer.global_shader_parameter_set("film", Vector4(float(args.get("grain", "1.0")), 1.0, 1.0, 0))
	var we := WorldEnvironment.new(); we.environment = e; world.add_child(we)
## Light spreading inside the film: a soft, warm red-orange bleed from bright areas into the dark shapes beside them. The tint rides on Godot's own glow, so it costs nothing extra.
func _halation(e: Environment) -> void:
	e.glow_enabled = true; e.glow_blend_mode = {"screen": Environment.GLOW_BLEND_MODE_SCREEN, "soft": Environment.GLOW_BLEND_MODE_SOFTLIGHT, "add": Environment.GLOW_BLEND_MODE_ADDITIVE}[args.get("gmode", "screen")]
	e.glow_intensity = float(args.get("gi", "0.30")); e.glow_strength = float(args.get("gs", "1.0")); e.glow_bloom = float(args.get("gb", "0.0")); e.glow_hdr_threshold = float(args.get("gt", "0.40")); e.glow_hdr_scale = float(args.get("gsc", "0.5"))
	var im := Image.create(4, 4, false, Image.FORMAT_RGB8); im.fill(Color(1.0, float(args.get("gg", "0.62")), float(args.get("gbl", "0.36")))); e.glow_map = ImageTexture.create_from_image(im); e.glow_map_strength = 1.0; e.glow_normalized = false
	for i in 7: e.set_glow_level(i, [0.0, 0.7, 1.0, 0.7, 0.4, 0.0, 0.0][i]) # tight halo first, then a wider veil
## ---- the player's city ----
var save_file := "user://city.save"
var plan_tex: ImageTexture; var plan_show := 0.0; var bar: Builder; var folk_due := {}; var shade_t := 0.0; var shade_due := false; var save_t := 0.0; var light_t := 0.0
## Where a building stands in the world. It is stretched a little to fill its plot, and sits on the lowest ground under it.
func spot(h: Dictionary) -> Transform3D:
	var k: Dictionary = city.kit[city.index[h.piece]]; var gap := 0.0 if h.kind >= Sim.CAMP else 0.7; var w: float = (h.w if h.q % 2 == 0 else h.d) * Sim.CELL - gap; var d: float = (h.d if h.q % 2 == 0 else h.w) * Sim.CELL - gap
	var x: float = (h.x + h.w * 0.5) * Sim.CELL - Sim.HALF; var z: float = (h.z + h.d * 0.5) * Sim.CELL - Sim.HALF; var y := ground_y(x, z); var rx: float = h.w * 1.8; var rz: float = h.d * 1.8
	for c in [Vector2(-rx, -rz), Vector2(rx, -rz), Vector2(-rx, rz), Vector2(rx, rz)]: y = minf(y, ground_y(x + c.x, z + c.y))
	var tall := 1.0 if h.kind >= Sim.CAMP or h.stage == 1 else 0.88 + 0.3 * fmod(h.look * 9.7, 1.0); var s := Vector3(clampf(w / k.w, 0.8, 1.35), tall, clampf(d / k.d, 0.8, 1.35)) if h.kind < Sim.CAMP else Vector3.ONE
	return Transform3D(Basis(Vector3.UP, h.q * PI / 2) * Basis.from_scale(s), Vector3(x, y, z))
## Start from the bare rock and a camp, or carry on with a saved city.
func start(saved := {}) -> void:
	if saved.is_empty() or not sim.restore(saved): sim.start_camp()
	if off and saved.is_empty(): sim.stage = int(args.get("rank", str(Stages.LAST))) # pictures and tests have everything open unless they ask for less
	if args.get("game", "empty") != "empty": _demo()
	sync(true)
	if off: folk_all = true
	if plan_tex == null: plan_tex = ImageTexture.create_from_image(_plan())
	for m in soil: m.set_shader_parameter("live", 1.0); m.set_shader_parameter("plan", plan_tex)
func _plan() -> Image: return Image.create_from_data(Sim.N, Sim.N * 6, false, Image.FORMAT_R8, sim.road + sim.painted() + sim.ok + sim.near + sim.linked + (well_map if well_map.size() else sim.linked))
## Bring the picture up to date with the rules.
func sync(now := false) -> void:
	for h in sim.removed: city.remove(h.id, now); if h.piece == "pad": city.remove(-1, now)
	for h in sim.removed: _touched(h)
	sim.removed.clear()
	for id in sim.added:
		if not sim.houses.has(id): continue
		var h: Dictionary = sim.houses[id]; var t := spot(h); city.add(id, city.index[h.piece], t, h.look, now); _touched(h)
		if h.piece == "pad": city.add(-1, city.index["lander"], Transform3D(Basis(Vector3.UP, 0.0), t.origin + Vector3(0, 1.35, 0)), 0.4, now)
	sim.added.clear(); var deep := sim as Refuge
	if deep and deep.hold and deep.hold.area.has_area() and not city.items.has(-3): var g := {piece = "hold", kind = Sim.CAMP, stage = 1, look = 0.5, q = deep.hold.q, x = deep.hold.area.position.x, z = deep.hold.area.position.y, w = deep.hold.area.size.x, d = deep.hold.area.size.y}; city.add(-3, city.index["hold"], spot(g), 0.5, true) # the door of the desert people
	if sim.map_changed:
		sim.map_changed = false; well_for = ""; if plan_tex: plan_tex.update(_plan())
		for j in range(-4, 4): for i in range(-4, 4): folk_due[Vector2i(i, j)] = 1
func _touched(h: Dictionary) -> void:
	var x0: float = h.x * Sim.CELL - Sim.HALF; var z0: float = h.z * Sim.CELL - Sim.HALF; folk_due[Vector2i(floori((x0 + h.w * 2) / 224), floori((z0 + h.d * 2) / 224))] = 1
	if tops.size(): for j in range(floori(z0 / TC) + TN / 2, floori((z0 + h.d * 4) / TC) + TN / 2 + 1): for i in range(floori(x0 / TC) + TN / 2, floori((x0 + h.w * 4) / TC) + TN / 2 + 1): _top(i, j)
## People walk the streets near lived-in buildings. Who stands in a cell depends only on that cell, so a change elsewhere never moves them.
func _folk(c: Vector2i, strip := -1) -> void: # strip: only a seventh of the square, so no single frame does it all
	var den: Refuge = sim as Refuge; var out: bool = den == null or den.outside()
	var all := folk_part if strip > 0 else PackedFloat32Array(); var n := Sim.N; var x0 := (c.x + 4) * 56; var z0 := (c.y + 4) * 56 + maxi(strip, 0) * 8
	for j in range(maxi(z0, 6), mini(z0 + (56 if strip < 0 else 8), n - 6)):
		for i in range(maxi(x0, 6), mini(x0 + 56, n - 6)):
			var k := j * n + i; var busy := 0.0; var walk := sim.road[k] > 0
			if walk:
				if not sim.linked[k]: continue
				for s in [3, -3, 3 * n, -3 * n, 5 * n, -5]: var b := sim.built[k + s]; if b: var h: Dictionary = sim.houses[b]; busy += 0.10 if h.kind >= Sim.CAMP else (0.03 + 0.10 * h.stage) * (float(h.people) / h.homes if h.homes else sim.staff)
			elif den: busy = _nearby(den, k, i, j) if out else 0.0
			elif absi(i - 222) < 20 and absi(j - 237) < 13 and not sim.built[k] and sim.ok[k]: busy = 0.07 # the camp
			var r := fposmod(sin(i * 12.99 + j * 78.23) * 43758.5, 1.0); var r2 := fposmod(r * 917.3, 1.0); var r3 := fposmod(r * 5113.7, 1.0)
			if r2 >= minf(busy, 0.75): continue
			var x := (i + r) * Sim.CELL - Sim.HALF; var z := (j + r3) * Sim.CELL - Sim.HALF; var turn := r * TAU; var cd := Color(r3, 0.25 + 0.75 * r2 / 0.75, fposmod(r * 331.7, 1.0) * 0.8, fposmod(r * 77.7, 1.0)); var found := false
			if walk:
				for s in ([[n, 0.0], [1, PI / 2]] if r > 0.5 else [[1, PI / 2], [n, 0.0]]):
					var free := true; for q in [-3, -2, -1, 1, 2, 3]: free = free and sim.road[k + q * s[0]] > 0
					if free: turn = s[1]; found = true; break
			if not found: # around the camp, on corners and short ends: any direction with room, and a shorter beat if need be
				for long: float in [cd.b, 0.15, 0.0]:
					for a in 8:
						if _clear(x, z, r * TAU + a * PI / 8, 3.6 + long * 8.0, walk): turn = r * TAU + a * PI / 8; cd.b = long; found = true; break
					if found: break
				if not found: continue # nowhere to walk
			var b := Basis(Vector3.UP, turn); all.append_array([b.x.x, b.y.x, b.z.x, x, b.x.y, b.y.y, b.z.y, 0, b.x.z, b.y.z, b.z.z, z, cd.r, cd.g, cd.b, cd.a])
	if strip >= 0 and strip < 6: folk_part = all
	else: folk_put(c, all)
## How likely somebody walks here in a refuge: close to what people live and work in. Before the hearth is lit they stand together in the middle.
func _nearby(den: Refuge, k: int, i: int, j: int) -> float:
	if sim.built[k] or not sim.ok[k]: return 0.0
	if not den.lit(): return 0.16 if Vector2(i - 225, j - 240).length() < 7.0 else 0.0
	var most := 0.0
	for r in [1, 2, 3]:
		for s in [r, -r, r * Sim.N, -r * Sim.N]:
			var b := sim.built[k + s]; if b: var h: Dictionary = sim.houses[b]; most = maxf(most, (0.24 if h.piece == "hearth" else 0.07 + 0.20 * h.people / h.homes if h.homes else 0.05 + 0.14 * sim.staff if h.jobs else 0.02) / (0.7 + 0.3 * r))
	return most
## Room to walk this far to both sides: no walls or rock, and people on a road stay on it.
func _clear(x: float, z: float, turn: float, reach: float, on_road: bool) -> bool:
	var q := -reach
	while q <= reach:
		var i := floori((x + sin(turn) * q + Sim.HALF) / Sim.CELL); var j := floori((z + cos(turn) * q + Sim.HALF) / Sim.CELL); var k := j * Sim.N + i; q += 1.2
		if i < 0 or j < 0 or i >= Sim.N or j >= Sim.N or sim.built[k] or not sim.ok[k] or (on_road and sim.road[k] == 0): return false
	return true
var folk_last := 0; var folk_part := PackedFloat32Array(); var folk_now := Vector2i.ZERO; var folk_strip := 7
## People, machines and dust move by this clock, which stops while the game is paused. Wind in the palms and haze goes on.
func town_clock(dt: float) -> void:
	blown = fmod(blown + dt * lerpf(10.0, 62.0, blow), 1000000.0); RenderingServer.global_shader_parameter_set("gust", Vector4(maxf(wind_now * 0.85, storm_now), blown, blow, 0.0))
	if live and sim and sim.speed == 0 and not (title and title.on): return
	film_clock = fmod(film_clock + dt, 36000.0); RenderingServer.global_shader_parameter_set("town_time", film_clock)
## While a well is being placed the ground shows what it would catch. The map is worked out aside, whenever the city or the kind of well changes.
var well_map := PackedByteArray(); var well_for := ""; var well_task := -1; var well_show := 0.0; var well_out := []
func _wells(dt: float) -> void:
	var t: String = bar.tool if bar and bar.tool in ["airwell", "greatwell", "dewsnare"] else ""; well_show = move_toward(well_show, 1.0 if t != "" and well_map.size() else 0.0, dt * 4.0)
	if well_task >= 0 and WorkerThreadPool.is_task_completed(well_task): WorkerThreadPool.wait_for_task_completion(well_task); well_task = -1; if well_out[1] == sim: well_map = well_out[0]; plan_tex.update(_plan())
	if t == "" or t == well_for or well_task >= 0: return
	well_for = t; var job := sim.water_job(t); var out := [null, sim]; well_out = out; well_task = WorkerThreadPool.add_task(func() -> void: out[0] = Sim.water_map(job))
## Everything the living city needs each frame.
var cost := {} # what the slowest call of each part took, for bench=grow
func _clock(part: String, from: int) -> int:
	var now := Time.get_ticks_usec(); if off: var c: Array = cost.get_or_add(part, [0, 0, 0]); c[0] += now - from; c[1] = maxi(c[1], now - from); c[2] += 1
	return now
func live_frame(dt: float) -> void:
	var wait_ := title != null and title.on; var t := Time.get_ticks_usec(); 
	if not wait_ and realm: realm.cur = globe.cur; realm.keep_pace = opt != null and opt.value("pace"); realm.run(dt)
	elif not wait_: sim.run(dt)
	t = _clock("rules", t); sync(); t = _clock("sync", t); city.animate(dt); t = _clock("rise", t)
	if city.flush(5): shade_due = true
	t = _clock("rebuild", t); shade_t += dt; if shade_due and shade_t > 0.7: shade_t = 0.0; shade_due = false; sunmap.dirty = true
	if not wait_: heaven(dt)
	sunmap.advance(dt, sun_in); t = _clock("shade", t)
	if folk_strip > 6 and not folk_due.is_empty() and folk_mesh: folk_now = folk_due.keys()[0]; folk_due.erase(folk_now); folk_strip = 0
	if folk_strip < 7: _folk(folk_now, folk_strip); folk_strip += 1; t = _clock("people", t)
	if absi(sim.people - folk_last) > 8 + folk_last / 8: folk_last = sim.people; for j in range(-4, 4): for i in range(-4, 4): folk_due[Vector2i(i, j)] = 1 # streets fill and empty with the city
	desert.frame(0.0 if wait_ else dt); t = _clock("desert", t); if globe: globe.frame(dt); t = _clock("planet", t)
	plan_show = move_toward(plan_show, 1.0 if bar and bar.tool != "" and not bar.tool in bar.DESERT else 0.0, dt * 5.0); for m in soil: m.set_shader_parameter("show_plan", plan_show); m.set_shader_parameter("show_water", well_show); m.set_shader_parameter("land_end", sim.rank().land)
	_wells(dt)
## The game being played: alone or shared (Realm). Every order to the city goes through here, so a friend's city can be looked at but not touched.
var sound: Sound; var cargo: Cargo; var expedition: Expedition; var trail: Trail; var realm: Realm; var world_file := ""; var profile := "user://profile.cfg"
func order(c: Dictionary) -> int:
	if realm and c.get("do", "") == "speed": realm.set_pace(int(c.to)); return 1
	var got := 0 if visiting_friend() else sim.order(c); if sound: sound.ordered(c, got)
	return got
func visiting_friend() -> bool: return realm != null and not realm.mine(globe.cur)
func add_planet(s := {}) -> void:
	alone(s); globe = PlanetView.new(self); globe.marks = PlanetMarks.new(self, globe); (world if off else self).add_child(globe.marks)
func alone(s := {}) -> void:
	realm = Realm.new(); realm.rules.restore(s.get("rules", {})); realm.kept = s.get("cities", {}).duplicate(); realm.sims[0] = sim; realm.pace = sim.speed
	for j in realm.kept: if realm.rules.cities[j].who < 0: realm.rules.claim(j, 0, "%s city" % ["First", "Second", "Third", "Fourth"][mini(j, 3)]) # saves from before players could share a world had two cities and didn't say whose
func begin() -> void:
	if not live: return
	bar = Builder.new(self); add_child(bar); opt.new_city.connect(fresh_city); var s := load_city(); saved = s.has("city"); add_planet(s.get("planet", {}))
	if saved: start_over(s.city)
	realm.long = opt.value("day"); realm.sky = s.get("sky", {day = 0.5, low = 0.72, dust = 0.5, night = 0.9}.get(s.get("light", ""), MORNING)); let_sky()
	if s.has("cam"): to = s.cam
	else: _home()
	arrive(); title = Title.new(self); title.company = Together.new(self); add_child(title); add_child(title.company); cargo = Cargo.new(self); add_child(cargo); expedition = Expedition.new(self); add_child(expedition); trail = Trail.new(self); add_child(trail); opt.title_asked.connect(func() -> void: save_city(); title.open() if not realm.shared else leave_world())
	opt.hold_back = func() -> bool: return title.on
	opt.in_world = func() -> bool: return realm != null and realm.shared
var title: Title; var saved := false # there is a city to carry on with
const MORNING := 0.30 # when a new city starts its first day
const VIEW_YAW := 0.35 # where the start menu looks from
## Put the camera straight where the player left it.
func arrive() -> void: yaw = to.yaw; pitch = to.pitch; dist = to.dist; focus = to.focus; snap = true
## True while a menu is in front, so the city takes no orders.
func busy() -> bool: return (opt != null and opt.visible) or (title != null and (title.on or title.company.visible))
func hud_show() -> void: if hud: hud.visible = opt.value("counter") and not (title and title.on)
## The middle of the city, where most of it stands.
func heart() -> Vector3:
	var c := Vector2.ZERO; var n := 0; for id in sim.houses: c += sim.middle(sim.houses[id]); n += 1
	return Vector3(c.x / maxi(n, 1), 0, c.y / maxi(n, 1))
func _home() -> void: to = {yaw = 0.35, pitch = 0.58, dist = 330.0, focus = Vector3(6, 0, 82)}
func start_over(saved := {}) -> void:
	for id in city.items.keys(): city.remove(id, true)
	sim = Sim.like(sim); storm_last = -200000.0; if realm: realm.sims[globe.cur] = sim
	start(saved); desert.reset(); plan_tex.update(_plan()); city.flush(); _tops(); shade_due = true
func fresh_city() -> void:
	if globe.cur != 0 or globe.on: globe.home()
	realm.sky = MORNING; let_sky(); start_over(); globe.anew(); _home(); saved = true; save_city()
func save_city() -> void:
	if not live or sim == null or bar == null or (title and title.on): return # nothing changes behind the start menu
	if realm and realm.shared: save_world(); return
	var away: bool = globe != null and (globe.on or globe.cur != 0); var c := realm.cities() if realm else {0: sim.save()}; var first: Dictionary = c[0]; c.erase(0)
	if write(save_file, {city = first, cam = globe.before if away and globe.before.has("focus") else to, light = preset, sky = realm.sky if realm else 0.5, planet = {rules = realm.rules.save(), cities = c} if realm else {}}): saved = true
func write(path: String, what: Dictionary) -> bool: # beside the old one first, so a crash can't lose both
	var f := FileAccess.open_compressed(path + ".new", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); if f == null: return false
	f.store_var(what); f.close(); return DirAccess.rename_absolute(path + ".new", path) == OK
func read(path: String) -> Dictionary:
	var f := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if f == null: return {}
	var v: Variant = f.get_var(); return v if v is Dictionary else {}

# ---- shared worlds ----
var worlds_dir := "user://worlds"
## The host's computer keeps the world, every player's city included. Each world has a file of its own, so starting a new one never costs an old one.
func save_world() -> void:
	if not realm.shared or not realm.decides() or world_file == "" or realm.link == null: return
	DirAccess.make_dir_recursive_absolute(worlds_dir); write(world_file, {name = realm.name, rules = realm.rules.save(), cities = realm.cities(), keys = realm.link.keys, pace = realm.pace, light = preset, sky = realm.sky, long = realm.long, day = realm.rules.tick / Sim.DAY + 1, players = realm.rules.players.map(func(p): return p.name)})
## The worlds this computer has hosted, the latest first: [{file, name, day, players}].
func worlds() -> Array:
	if not DirAccess.dir_exists_absolute(worlds_dir): return []
	var out := []; for n in DirAccess.get_files_at(worlds_dir): if n.ends_with(".world"): out.append([FileAccess.get_modified_time(worlds_dir + "/" + n), n])
	out.sort(); out.reverse(); var list := []
	for q in out.slice(0, 3): var d := read(worlds_dir + "/" + q[1]); if d.has("rules"): list.append({file = worlds_dir + "/" + q[1], name = d.name, day = d.day, long = clampf(d.get("long", 15.0), 8.0, 20.0), players = d.players})
	return list
## Leave the start menu for a shared world, once this player holds a city in it.
func enter(r: Realm) -> void:
	title.leave_dark(); await get_tree().create_timer(0.5).timeout
	if r.link == null: return
	realm = r; var j := r.home(); globe.take_realm(); for c in r.rules.cities.size(): if not r.mine(c): globe.stale[c] = true
	await globe.prepare(j); if realm != r or r.link == null: return
	r.settle(j, globe.sites[j].blank); r.cur = j; globe.on = false; globe.F = r.rules.cities[j].f; globe.bound = true; visit(j, true); r.link.soon[j] = true; _home(); title.light = ""; title.into(); save_city()
	if r.decides() and r.rules.cities.filter(func(c): return c.who >= 0).size() < 2: r.tell("Your world is open. Friends on your network find it under Play together. If it isn't in their list, they can type %s as the code." % Link.local(), 0, [], 40.0)
	else: r.tell("Press Tab to see the planet and the other cities.", 0, [], 20.0)
## Back to playing alone. why: shown on the start menu when it wasn't the player's own choice.
func leave_world(why := "") -> void:
	if realm == null or not realm.shared: return
	if realm.link: realm.link.gather()
	save_city(); var l := realm.link; if l: l.close()
	if realm.link: realm.link = null
	var s := load_city(); globe.on = false; globe.flight = {}; globe.watch = 0; saved = s.has("city"); var c := Sim.like(globe.sites[0].blank); if not saved or not c.restore(s.city): c.start_camp()
	sim = c; alone(s.get("planet", {})); globe.take_realm(); for j in globe.sites.size(): globe.stale[j] = true
	for j in realm.rules.held(0): if j > 0: globe.need(j); if globe.sites[j].state > 0: globe._found(j)
	for j in range(1, globe.sites.size()): if not realm.mine(j) and globe.sites[j].state in [1, 2, 3]: globe.sites[j] = {state = 0}
	globe.F = realm.rules.cities[0].f; globe.bound = true; globe.bend = 0.0; visit(0, true); world_file = ""
	if s.has("cam"): to = s.cam
	else: _home()
	realm.long = opt.value("day"); realm.sky = s.get("sky", 0.5); arrive(); held = ""; title.on = false; title.open(true); title.light = ""; if why != "": title.company.notice(why)
func load_city() -> Dictionary:
	return read(save_file)
func _notification(what: int) -> void: if what == NOTIFICATION_WM_CLOSE_REQUEST: farewell()
## Nothing that runs aside may outlive the game, or it crashes on the way out.
func _exit_tree() -> void:
	if globe: globe.rest()
	for t in [heat_task, well_task, lut_task, Link.shut_task, Link.ask_task]: if t >= 0: WorkerThreadPool.wait_for_task_completion(t)
	heat_task = -1; well_task = -1; lut_task = -1; Link.shut_task = -1; Link.ask_task = -1
func farewell() -> void: # before the game closes
	if realm and realm.link: realm.link.gather()
	save_city(); if realm and realm.link: realm.link.close()
## A planned town for tests and pictures:  game=1 ticks=9000. Built the way a player would: small air wells first, great ones once enough people live there.
func _demo() -> void:
	if not args.has("weather"): sim.storm_at = 1 << 40
	Town.plan(sim); Town.grow(sim, int(args.get("ticks", "9000")))
	if args.has("stand"): # one of everything a later stage opens; the pictures look at the one that is named
		sim.money += 200000.0
		for p in ["watchtower", "shiphall", "citadel"]: var at := Town.find(sim, p); if at.x >= 0: sim.order({do = "place", piece = p, at = at})
		Town.grow(sim, 60)
		for h in sim.houses.values(): if h.piece == args.stand: var b := sim.middle(h); staged = Vector3(b.x, 0, b.y)
func _dust() -> void:
	dust_mat = shader("dust"); dust_mat.set_shader_parameter("noise_tex", tex("noise")); var rng := RandomNumberGenerator.new(); rng.seed = 3; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := QuadMesh.new(); mm.mesh = q; mm.instance_count = 26
	for i in 26:
		var p := Vector3(rng.randf_range(-700, 700), 0, rng.randf_range(-480, 900)); p.y = ground_y(p.x, p.z) - 12; mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(rng.randf_range(120, 300), rng.randf_range(35, 80), 1)), p)); mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = dust_mat; mi.custom_aabb = AABB(Vector3(-1000, -50, -800), Vector3(2000, 200, 2000)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; land.add_child(mi); dusts = [mi]
var dusts := []
func _finish() -> void:
	var cl := CanvasLayer.new(); world.add_child(cl); var g := ColorRect.new(); g.visible = args.get("overlay", "0") == "1"; g.set_anchors_preset(Control.PRESET_FULL_RECT); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := shader("grain"); m.set_shader_parameter("grain_tex", tex("grain", false)); m.set_shader_parameter("res", Vector2(vp.get_visible_rect().size)); g.material = m; cl.add_child(g)
	if not args.has("shot"):
		hud = Label.new(); cl.layer = 6; hud.add_theme_color_override("font_color", Color(Ui.SAND, 0.85)); hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55)); cl.add_child(hud)

var sunmap: SunMap; var store := 0.0
## 0 = live shadow layers (close up), 1 = stored sunlight (far away). In between, the stored map fades in under the live shadows, then the live ones fade out and rest.
func sun_store(k: float) -> void:
	store = k; RenderingServer.global_shader_parameter_set("sun_store", smoothstep(0.0, 0.5, k)); sun.shadow_opacity = 1.0 - smoothstep(0.5, 0.95, k); sun.shadow_enabled = k < 0.97 and args.get("shadow", "1") == "1"
var env: Environment; var luts := {}
func lut(n: String) -> Texture3D:
	if not luts.has(n):
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/lut_%s.png" % n)); im.convert(Image.FORMAT_RGB8); var L := im.get_height(); var sl: Array[Image] = []
		for i in L: sl.append(im.get_region(Rect2i(i * L, 0, L, L)))
		var t := ImageTexture3D.new(); t.create(Image.FORMAT_RGB8, L, L, L, false, sl); luts[n] = t
	return luts[n]
## ---- the sky ----
## The day runs by itself (Daylight, Realm.sky). `held` keeps one of the four looks in place: for pictures and tests, behind the start menu, or because the player asked for it.
var held := ""; var blown := 0.0; var blow := 0.0; var wind_now := 0.0; var storm_now := 0.0; var painted := []
func apply_preset(n: String) -> void: held = n; preset = n; paint_sky(true)
func let_sky() -> void:
	held = ""; painted = []; if live and realm: heaven(20.0)
	paint_sky(true)
## Behind the start menu the air is still.
func still_air() -> void: storm_is = Vector4.ZERO; storm_now = 0.0; wind_now = 0.0; blow = 0.0; RenderingServer.global_shader_parameter_set("storm", Vector4(-100000, 0, 430, -200000))
## The player keeps one light for as long as they like, on their own screen only.
func hold_light(n: String) -> void:
	if n == "": let_sky(); realm.tell("The day runs on.", 0, [], 4.0)
	else: apply_preset(n); realm.tell("The light stays at %s. Press Shift + 5 to let the day run on." % {day = "midday", low = "low sun", dust = "dust", night = "night"}[n], 0, [["Let it run", hold_light.bind("")]], 12.0)
func hour() -> float: return realm.sky if realm else 0.5
func sun_in(sec: float) -> Vector3:
	if held != "": return Daylight.toward(PRESETS[held].el, PRESETS[held].az)
	var h := hour(); var then := h + (sec / (realm.long * 60.0) if realm and realm.pace else 0.0); if Daylight.sunlit(fposmod(then, 1.0)) != Daylight.sunlit(h) and sun.light_energy > 0.002: then = h # the other light only once this one is out
	return Daylight.light(then)
## Every frame: where the storm stands, how hard it blows, and the light that goes with it.
func heaven(dt: float) -> void:
	var t := sim.tick + clampf(sim.left, 0.0, 1.0); var front := -100000.0; var back := -200000.0; var wind := 0.0
	if sim.storm_at - t < Sim.DAY * 1.2 and t < sim.storm_at + sim.storm_long + Sim.DAY: front = -700.0 + 4.5 * (t - sim.storm_at); back = front - 4.5 * sim.storm_long
	elif storm_last > -90000.0 and sim.storm_at - t > Sim.DAY * 2: # it has passed by the rules: let its tail blow out over the mountains
		front = 90000.0; back = storm_last + dt * 45.0 * Sim.SPEEDS[sim.speed]; if back > 5200.0: front = -100000.0; back = -200000.0
	storm_last = back; var trail_: Dictionary = globe.walkers.gale if globe else {}; if trail_: front = trail_.front; back = trail_.back # the one over a convoy the player looks at
	var over := smoothstep(-900.0, 500.0, front) * (1.0 - smoothstep(-300.0, 900.0, back)); if sim.dry(): wind = clampf(minf(t - sim.dry_at, sim.dry_at + sim.dry_long - t) / 70.0, 0.0, 1.0)
	storm_now = move_toward(storm_now, over, dt * 0.35); wind_now = move_toward(wind_now, wind, dt * 0.35); blow = maxf(storm_now, wind_now * 0.5)
	var air: float = 1.0 - globe.bend if globe else 1.0; storm_is = Vector4(front, 0.0019 * air if front > -90000.0 and air > 0.01 else 0.0, 430.0, back)
	if trail_: storm_is = Vector4(front + trail_.at, 0.0019 * trail_.k, 430.0, back + trail_.at)
	RenderingServer.global_shader_parameter_set("storm", storm_is); paint_sky(false)
var storm_is := Vector4.ZERO; var storm_look := {}; var dust_air: DustStorm
var storm_last := -200000.0
## The live shadows' grid turns with the sun, so straight edges crept and snapped back like saw-teeth. Turned 27 degrees aside and softened by about one grid step
## (shadow_blur 0.8) the steps even out and a shadow glides (bench=glide). A finer filter (3) is a touch smoother but costs 2 ms at 4K.
func lamp(d: Vector3) -> Basis: return Basis.looking_at(-d, Vector3.UP).rotated(d, deg_to_rad(float(args.get("roll", "27"))))
func paint_sky(jump: bool) -> void:
	var far_out := 1.0 if wild and globe and not globe.on else 0.0; wild_now = far_out if jump else move_toward(wild_now, far_out, 0.01); var h := hour(); var now := [held, h if held == "" else 0.0, wind_now, storm_now, wild_now]
	if not jump and now == painted: return
	painted = now; var p := Daylight.held(held) if held != "" else Daylight.at(h); if held == "": preset = Daylight.name(h)
	p = Daylight.weather(p, wind_now, storm_now)
	if wild_now > 0.0: p = p.duplicate(); p.haze *= Vector3(1.0, 1.0, 1.0).lerp(Vector3(1.02, 0.94, 0.85), wild_now); p.far *= Vector3(1.0, 1.0, 1.0).lerp(Vector3(1.02, 0.94, 0.85), wild_now); p.k.x *= 1.0 + 0.45 * wild_now
	look_now = p; var d := sun_in(0.0); sun_dir = d; _grade(p.luts, jump)
	if globe and (globe.on or globe.sun_off): globe.sun_off = true
	else:
		sun.global_basis = lamp(d); RenderingServer.global_shader_parameter_set("sun_dir", d); if globe: globe.sun_now = globe.F * d
	sun.light_color = p.sun; sun.light_energy = p.e; env.glow_intensity = float(args.gi) if args.has("gi") else p.gi; env.glow_hdr_threshold = float(args.gt) if args.has("gt") else p.gt
	var body: Dictionary = PRESETS.dust; var lit := clampf(p.fill.y / 0.060, 0.12, 1.15)
	for g in [["sky_fill", p.fill], ["bounce", p.bounce], ["haze_col", p.haze], ["haze_far", p.far], ["haze_k", p.k], ["storm_col", body.far * pow(lit, 1.6) * lerpf(1.45, 1.0, storm_now)]]: RenderingServer.global_shader_parameter_set(g[0], g[1])
	sky.set_shader_parameter("top", p.top); sky.set_shader_parameter("horizon", p.hor); sky.set_shader_parameter("sun_col", Vector3(p.sun.r, p.sun.g, p.sun.b) * minf(p.e, 1.0)); sky.set_shader_parameter("disc", p.disc); sky.set_shader_parameter("sdir", d); dust_mat.set_shader_parameter("amount", p.dust); dust_mat.set_shader_parameter("tint", p.tint); puff_mat.set_shader_parameter("tint", p.tint * 0.80); plume_mat.set_shader_parameter("tint", p.tint * Vector3(0.98, 0.90, 0.80) * p.plume)
	storm_look = {sun = d, relief = 1.0, col = body.far * pow(lit, lerpf(1.6, 1.0, storm_now)) * lerpf(1.45 * smoothstep(0.0, 0.75, lit), 1.35, storm_now), air = p.far, k = p.k.x}
	if jump and sunmap: sunmap.update(d)
## The colour grade between two looks. Mixing takes a few milliseconds, so it runs aside, and a new one is made only when the difference could be seen.
var lut_raw := {}; var lut_task := -1; var lut_now := []; var lut_out := []; var lut_mix: Array[ImageTexture3D] = [null, null]; var lut_side := 0
func _grade(want: Array, jump: bool) -> void:
	var q := [want[0], want[1], snappedf(want[2], 1.0 / 64.0), snappedf(want[3], 1.0 / 64.0)]; if q[2] <= 0.0: q[1] = q[0]
	elif q[2] >= 1.0: q[0] = q[1]; q[2] = 0.0
	if lut_task >= 0:
		if not jump and not WorkerThreadPool.is_task_completed(lut_task): return
		WorkerThreadPool.wait_for_task_completion(lut_task); lut_task = -1; if not jump: _grade_in(lut_out)
	if q == lut_now: return
	lut_now = q
	if q[0] == q[1] and q[3] <= 0.0: env.adjustment_color_correction = lut(q[0]); return
	for n in [q[0], q[1], "dust"]: if not lut_raw.has(n): lut_raw[n] = _raw(n)
	var out := [null]; lut_out = out; var job := func() -> void: out[0] = _blend(lut_raw[q[0]], lut_raw[q[1]], lut_raw["dust"], q[2], q[3])
	if jump: job.call(); _grade_in(out)
	else: lut_task = WorkerThreadPool.add_task(job)
func _grade_in(out: Array) -> void:
	if out.is_empty() or out[0] == null or lut_now[0] == lut_now[1] and lut_now[3] <= 0.0: return
	var b: PackedByteArray = out[0]; var L := roundi(pow(b.size() / 3.0, 1.0 / 3.0)); var one := L * L * 3; var sl: Array[Image] = []; for i in L: sl.append(Image.create_from_data(L, L, false, Image.FORMAT_RGB8, b.slice(i * one, i * one + one)))
	lut_side = 1 - lut_side # two take turns, so the one on screen is never written to
	if lut_mix[lut_side] == null: lut_mix[lut_side] = ImageTexture3D.new(); lut_mix[lut_side].create(Image.FORMAT_RGB8, L, L, L, false, sl)
	else: lut_mix[lut_side].update(sl)
	env.adjustment_color_correction = lut_mix[lut_side]
func _raw(n: String) -> PackedByteArray:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/lut_%s.png" % n)); im.convert(Image.FORMAT_RGB8); var L := im.get_height(); var out := PackedByteArray(); for i in L: out.append_array(im.get_region(Rect2i(i * L, 0, L, L)).get_data())
	return out
static func _blend(a: PackedByteArray, b: PackedByteArray, c: PackedByteArray, f: float, g: float) -> PackedByteArray:
	var out := PackedByteArray(); out.resize(a.size()); var fi := int(f * 256.0); var gi := int(g * 256.0); var fa := 256 - fi; var ga := 256 - gi
	for i in a.size(): out[i] = (((a[i] * fa + b[i] * fi) >> 8) * ga + c[i] * gi + 128) >> 8
	return out
func view(n: String) -> void: var v: Array = VIEWS[n]; cam.fov = v[2]; cam.look_at_from_position(v[0], v[1]); fit()
## Spend shadow detail only on what the lens sees: start at the nearest thing in view, stop just past the farthest ground.
## Never change directional_shadow_mode while running: Godot draws one frame fully in shadow when it switches (a black flash).
func fit() -> void:
	_fit(); if fine: fine.frame(off)
func _fit() -> void:
	if globe and globe.on and globe.fit(): return
	var down := cam.global_basis.z.y; var half := deg_to_rad(cam.fov * 0.5); var tilt := asin(clampf(down, -1, 1)); var low := tilt - half; var o := cam.position; var view_h := vp.get_visible_rect().size; var wide := atan(tan(half) * view_h.x / view_h.y)
	var heading := atan2(-cam.global_basis.z.x, -cam.global_basis.z.z); var steep := tan(minf(tilt + half, 1.5)); var best := 1500.0
	for k in 9:
		var az := wide * (k - 4) / 4.0; var dx := sin(heading + az); var dz := cos(heading + az); var ca := cos(az); var r := 0.0
		while r < 1700.0:
			var top := top_at(o.x + dx * r, o.z + dz * r)
			if top > o.y - r * steep: best = minf(best, maxf(r - TC, 0.0) * ca * cos(tilt) + (o.y - top) * sin(tilt)); break
			r += 40.0
	if desert: best = minf(best, desert.nearest(cam))
	if float(args.get("rings", "3")) > 0.0:
		rings(best * 0.85, (o.y + 15.0) / sin(low) if low > 0.05 else 3200.0); crowd(); sun_store(float(args.store) if args.has("store") else clampf((best - 260.0) / 160.0, 0.0, 1.0))
		if store < 0.97: casters()
		if fine and fine.traced(): RenderingServer.global_shader_parameter_set("sun_store", 1.0); sun.shadow_opacity = 1.0 # rays bring the shade of houses and hills; the live layers only that of people and machines
		RenderingServer.global_shader_parameter_set("eye", Vector4(o.x, o.y, o.z, eye_k)); return
	var st := float(args.get("sstep", "1.25")); var want := clampf(best * 0.85, 4.0, 1300.0); cam.near = pow(st, floorf(log(want) / log(st))) if st > 1.0 else want
	var reach := (o.y + 15.0) / sin(low) if low > 0.05 else 3200.0
	crowd(); RenderingServer.global_shader_parameter_set("eye", Vector4(o.x, o.y, o.z, eye_k))
	var ext := maxf(reach * (1.05 if st > 1.0 else 1.15), cam.near + 200.0); layers(cam.near, minf(pow(st, ceilf(log(ext) / log(st))) if st > 1.0 else ext, 3200.0), float(args.get("k", "4.0")))

var casts: Array[GeometryInstance3D] = []; var cast_box: Array[AABB] = []; var cast_from: Array[Vector3] = []; var cast_end: Array[float] = []; var cast_on: Array[bool] = []
var cast_cells := {}; var cell_box: Array[AABB] = []; var cell_list: Array[PackedInt32Array] = []; var cell_on := PackedByteArray()
## Which blocks throw a shadow that can land in view: their box, dragged along the sunlight down to the ground, touches the view. Godot's own version of
## this (tighter_shadow_caster_culling) loses shadows when the near limit moves, so it is off in project.godot.
func casters() -> void:
	if cast_cells.is_empty(): return
	var bare: bool = fine != null and fine.traced(); if bare != bare_now: bare_now = bare; cell_on.fill(2)
	if cell_on.size() != cell_box.size(): cell_on.resize(cell_box.size()); cell_on.fill(2)
	var o := cam.position; var b := cam.global_basis; var ty := tan(deg_to_rad(cam.fov * 0.5)); var sz := vp.get_visible_rect().size; var tx := ty * sz.x / sz.y
	var N: Array[Vector3] = [(b.x + b.z * tx).normalized(), (-b.x + b.z * tx).normalized(), (b.y + b.z * ty).normalized(), (-b.y + b.z * ty).normalized()] # outward: right, left, up, down
	var A: Array[Vector3] = []; var D: Array[float] = []; var S: Array[float] = []; var sun_down := -sun.global_basis.z
	for n in N: A.append(n.abs()); D.append(n.dot(o)); S.append(minf(n.dot(sun_down), 0.0) / maxf(-sun_down.y, 0.05))
	for g in cell_box.size():
		var bx := cell_box[g]; var e := bx.size * 0.5; var c := bx.position + e; var drop := maxf(c.y + e.y + 40.0, 0.0); var on := 1
		for k in 4:
			if N[k].dot(c) - D[k] - A[k].dot(e) + S[k] * drop > 0.0: on = 0; break
		if on == 0 and cell_on[g] == 0: continue
		cell_on[g] = on
		for m in cell_list[g]:
			var v := on == 1 and not bare and o.distance_to(cast_from[m]) < cast_end[m] * eye_k
			if v != cast_on[m]: cast_on[m] = v; casts[m].visible = v

var bare_now := false # the rays do the houses' shade
var shadow_want := 100.0; var shadow_reach := 3200.0
## Four shadow layers that end at fixed distances: powers of `q`. Zooming out carries each spot from one layer into the next. When the nearest thing passes the end
## of a layer, every layer moves down one place and draws exactly the map the next one drew before, so nothing jumps and nothing crawls.
## Keep shadow_blur constant: any change with the zoom shows at the handover (bench=szoom).
func rings(want: float, reach: float, q := 0.0) -> void:
	shadow_want = want; shadow_reach = reach; if q == 0.0: q = float(args.get("rings", "3"))
	var least := ceilf(log(26.9) / log(q)); var i := maxf(floorf(log(clampf(want, 4.0, 1300.0)) / log(q)), least)
	var first := pow(q, i) if i > least else 2.5 # the lowest set starts right at the lens, so far shadows survive when something stands close
	var used := clampi(ceili(log(minf(reach * 1.15, 2900.0)) / log(q) - i), 1, 4) if args.get("park", "1") == "1" else 4
	# With blending on, Godot starts every later layer 10% early; start the first one early too, so the maps match exactly.
	# Layers nobody needs are parked in the empty air before the first one, where they draw almost nothing. (Behind the last one they would draw the whole city.)
	var z := first * 0.9; var d := []
	for k in 4 - used: d.append(lerpf(z, first, (k + 1.0) / (4 - used)))
	for k in used: d.append(pow(q, i + k + 1.0))
	cam.near = z; sun.directional_shadow_max_distance = d[3]; sun.directional_shadow_split_1 = (d[0] - z) / (d[3] - z); sun.directional_shadow_split_2 = (d[1] - z) / (d[3] - z); sun.directional_shadow_split_3 = (d[2] - z) / (d[3] - z)

## Two shadow layers. Each must end at least k times as far away as it starts, or parts of the picture lose their shadows (measured with bench=shadows).
func layers(near: float, far: float, k: float) -> void:
	var mid := maxf(sqrt(near * far), near * k); far = maxf(far, mid * k); sun.directional_shadow_max_distance = far; sun.directional_shadow_split_1 = (mid - near) / (far - near)

## Bring the desert to a certain moment for a picture:  stage=home, out, work, hunt, strike or gone
var staged := Vector3(-10, 0, 10)
func _stage(n: String) -> void:
	var d := sim.sands; sim.money += 9000.0; if sim.yards.is_empty(): sim.order({do = "place", piece = "spiceworks", at = Town.YARDS[0]})
	for i in 2: sim.order({do = "rig", yard = sim.yards[0]})
	var go := func(secs: float, stop: Callable): var t := 0.0; while t < secs and not stop.call(): live_frame(1.0 / 30.0); t += 1.0 / 30.0
	sim.speed = 1; d.wake = 1e9; d.worm = {}; var far: Array = d.fields.duplicate(); far.sort_custom(func(a, b): return a.z < b.z)
	var b := sim.middle(sim.houses[sim.yards[0]]); staged = Vector3(b.x, 0, b.y)
	for r in d.rigs: r.field = 0; r.state = Sands.HOME; r.x = b.x; r.z = b.y; r.called = false; r.out = false
	for q in d.ships: q.state = Sands.DOCKED; q.t = 0; q.rig = 0; q.near = 0; q.x = b.x; q.z = b.y
	for q in d.flyers: q.state = Sands.IN; q.t = 0; q.job = ""; q.x = b.x; q.z = b.y
	desert.reset()
	if n == "home": go.call(float(args.get("wait", "4")), func(): return false); return
	var goal: Dictionary = far[clampi(int(args.get("field", "0")), 0, far.size() - 1)]; Town.most = 3; var r: Dictionary = d.rigs[0]
	if n in ["scout", "thump"]: # a flyer over a field whose veins it has found
		sim.order({do = "scout", field = goal.id}); go.call(80.0, func(): return goal.seen); go.call(5.0, func(): return false); staged = Vector3(goal.x, 0, goal.z)
		if n == "thump": sim.order({do = "thump", x = goal.x + 60.0, z = goal.z + 20.0}); go.call(40.0, func(): return d.thumpers.size() > 0); go.call(4.0, func(): return false); staged = Vector3(d.thumpers[0].x, 0, d.thumpers[0].z)
		return
	goal.seen = true; sim.order({do = "scout", field = goal.id}); for i in 2 if args.has("two") else 1: Town.sorties(sim, [goal])
	go.call(7.0 if n == "out" else 90.0, func(): return n != "out" and r.state == Sands.WORK)
	if n == "out": staged = desert.units[d.ships[0].id].last; staged.y = 0.0; return
	var turn := [0]; var guide := func() -> bool:
		turn[0] += 1
		if turn[0] % 40 == 1: Town.steer(sim, r)
		return false
	go.call(float(args.get("dig", "26")), guide)
	staged = Vector3(r.x, 0, r.z); if n == "work": return
	d.noise = 5.0; d.wake = 0.1; d.rest = 0; go.call(1.0, func(): return not d.worm.is_empty()); d.worm.rig = r.id; d.worm.shy = false; d.worm.seen = true
	var prey := d.field(r.field); go.call(80.0, func(): r.load = 0.0; r.called = false; prey.left = prey.full * 0.8; return Vector2(d.worm.x - r.x, d.worm.z - r.z).length() < (150.0 if n == "hunt" else 13.0)); staged = Vector3(r.x, 0, r.z); if n == "hunt": return
	go.call(float(args.get("at", "3.6")), func(): return false)
## The planet the way a player meets it, on a copy of a real city:  bench=planet save=COPY
## Founding a refuge, from the Citadel to the first storm and worm, with pictures:  bench=refuge game=empty save=COPY out=DIR [land=d1]
func _refuge_check() -> void:
	save_file = args.save; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test_refuge%s.cfg" % args.get("land", "")); begin(); snap = true; _orbit(); var w: Viewport = vp; for u in [bar, title, title.company, cargo, opt, expedition]:
		u.reparent(world); if not u in [title.company, cargo, expedition]: u._build()
	title.on = false; title.visible = false; bar.visible = true
	var frames := func(secs: float) -> void: for i in int(secs * 60): play(1.0 / 60); Engine.max_fps = 0; if i % 4 == 0: await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var click := func(p: Vector2) -> void: for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var pic := func(n: String) -> void: bar._read(); await get_tree().process_frame; await RenderingServer.frame_post_draw; w.get_texture().get_image().save_png("%s/%s.png" % [args.out, n])
	var words := func(n: Node) -> String:
		var out := []; for l in n.find_children("*", "", true, false): if (l is Label or l is Button) and l.is_visible_in_tree() and l.text != "": out.append(l.text)
		return " | ".join(out)
	var land_ := {d1 = 4, d2 = 5, d3 = 6, d4 = 7}[args.get("land", "d1")] as int; while not globe.ready: await get_tree().process_frame
	sim.speed = 1; ok.call("no expedition before the Citadel", not Expedition.ready_for(realm) and sim.can_found().begins_with("It takes a Capital")); sim.stage = Stages.LAST; sim.money = 160000.0; sim.ranked = false; Town.left = {}; Town._fresh(sim); Town.left.looked = {}
	if not sim.has("citadel"):
		var at_ := Town.find(sim, "citadel"); if at_.x < 0: for y in range(20, 420, 3): for x in range(20, 420, 3): if at_.x < 0 and sim.plot("citadel", Vector2i(x, y)).why == "": at_ = Vector2i(x, y)
		if at_.x < 0: # a full town: make room beside a road
			var h: Dictionary = sim.houses.values().filter(func(q): return q.kind == Sim.HOUSING)[0]; var r := Rect2i(h.x - 14, h.z - 14, 34, 34); for q in sim.houses.values(): if q.kind < Sim.CAMP and r.intersects(Rect2i(q.x, q.z, q.w, q.d)): sim.order({do = "clear", area = Rect2i(q.x, q.z, q.w, q.d)})
			for y in range(20, 420): for x in range(20, 420): if at_.x < 0 and sim.plot("citadel", Vector2i(x, y)).why == "": at_ = Vector2i(x, y)
		print("REFUGE citadel at ", at_, " ", sim.order({do = "place", piece = "citadel", at = at_}))
	sim.water = maxf(sim.water, 400.0); await frames.call(1.0); if bar.miles.how != "": bar.miles.shut()
	ok.call("then the city says so: %s" % realm.word().get("text", ""), Expedition.ready_for(realm) and realm.word().get("text", "").contains("deep desert")); var hall := 0; for q in sim.houses.values(): if q.piece == "citadel": hall = q.id
	realm.news.clear(); bar.chosen = hall; bar._paint(); ok.call("the Citadel has a button for it: %s" % words.call(bar.acts), words.call(bar.acts).contains("The deep desert")); bar._act("deep"); await frames.call(4.0)
	ok.call("it opens the plan over the planet: %s" % words.call(expedition).left(300), expedition.visible and globe.on); await pic.call("r1_plan"); for q in 4: if args.has("only"): expedition.open(4 + q); await frames.call(4.5); await pic.call("p%d" % (q + 1))
	expedition.open(land_); if args.has("only"): expedition.shut(); globe.home(); save_city(); get_tree().quit(); return
	var had := [sim.money, sim.people, sim.water + sim.barrels, sim.speed]
	var home_: Sim = sim; expedition._send(); ok.call("people, water and money leave the city", home_.money < had[0] - 11000.0 and home_.people <= had[1] - 20 and home_.water + home_.barrels < had[2] - 190.0 and not expedition.visible and realm.rules.treks.size() == 1); ok.call("not twice", realm.found(0, 7 if land_ != 7 else 6) != "" and not Expedition.ready_for(realm))
	globe.out(); realm.rules.treks[0].t = 1200.0; await frames.call(5.5); await pic.call("r3_way"); save_city(); var s := load_city(); ok.call("the journey is saved", s.planet.rules.treks.size() == 1); realm.rules.treks[0].t = realm.rules.trek_long(0, land_) - 5.0; await frames.call(1.5); var t0 := Time.get_ticks_msec()
	while not realm.sims.has(land_) and Time.get_ticks_msec() - t0 < 20000: play(1.0 / 60); await get_tree().process_frame
	ok.call("they arrive: %s" % realm.word().get("text", ""), realm.rules.refuge(0) == land_ and realm.sims.has(land_) and realm.sims[land_] is Refuge and realm.word().get("text", "").contains("reached")); globe.go(land_); await frames.call(8.0)
	ok.call("the camera goes there (%.0f m, %s)" % [dist, words.call(bar.foot).left(200)], globe.cur == land_ and not globe.on and sim is Refuge); var den: Refuge = sim; if den == null: get_tree().quit(1); return
	to.dist = 420.0; to.pitch = 0.62; await frames.call(2.0); await pic.call("r4_arrived"); ok.call("the news asks for the hearth", words.call(bar.notes).contains("hearth")); key.call(KEY_H); ok.call("its tool is in hand", bar.tool == "hearth"); await frames.call(1.0); var T: GDScript = load("res://tests/refuge.gd"); var c: Vector2i = T.seek(den, "hearth", Vector2i(224, 234), 1); if c.x < 0: c = T.seek(den, "hearth", Vector2i(224, 234))
	to.focus = Vector3((c.x + 0.5) * Sim.CELL - Sim.HALF, 0, (c.y + 0.5) * Sim.CELL - Sim.HALF); to.dist = 330.0; await frames.call(2.0); var on_: Vector2 = cam.unproject_position(Vector3(to.focus.x, land_y(to.focus.x, to.focus.z), to.focus.z)); var e := InputEventMouseMotion.new(); e.position = on_; e.global_position = on_; w.push_input(e); await pic.call("r5_choose"); click.call(on_); await frames.call(3.0)
	ok.call("a click lights it, and the tents go up", den.lit() and den.houses.size() == 5 and den.people == 24); ok.call("the toolbar opens: %s" % words.call(bar.foot).left(260), bar.cells.has("burrow") and bar.cells.has("crafthall") and not bar.cells.has("hearth") and not bar.cells.has("rockhall")); await pic.call("r6_hearth")
	den.money = 3000.0; for p in ["dewsnare", "dewsnare", "dewsnare", "crafthall", "burrow", "burrow", "burrow", "dewsnare", "shadenet", "deepcistern"]: if not T.put(den, p, 1) and not T.put(den, p): print("REFUGE no room for ", p)
	T.fill(den, 2); await frames.call(4.0); bar.hold("crafthall"); await frames.call(1.0); await pic.call("r7_plan"); bar.hold("crafthall"); den.stage = 2; await frames.call(1.0); ok.call("a milestone is announced: %s" % words.call(bar.miles).left(260), bar.miles.how == "reached"); await pic.call("r8_stage"); bar.miles.shut()
	for p in ["rockhall", "rockhall", "stillhouse", "veil", "veil", "burrow", "burrow", "dewsnare"]: if not T.put(den, p, 1) and not T.put(den, p): print("REFUGE no room for ", p)
	T.fill(den, 1); await frames.call(4.0)
	if args.has("halls"): # rock halls against their cliffs, seen from the front
		while den.looked < 57 * 57: den.seek_cliffs()
		bar.hold("rockhall"); to.dist = 700.0; to.pitch = 0.7; await frames.call(2.0); await pic.call("h0"); bar.hold(""); den.money = 9000.0
		for n in mini(den.cliffs.size(), 4): # as if the refuge had grown that far
			var at_: Vector2i = den.cliffs[n * den.cliffs.size() / 4]; var f := den.plot("rockhall", at_); var id := den._stand("rockhall", f.area, f.q, 0); den.map_changed = true; var h: Dictionary = den.houses[id]; var m := den.middle(h)
			to.focus = Vector3(m.x, 0, m.y); to.yaw = [0.0, PI / 2, PI, -PI / 2][f.q] + 0.5; to.dist = 150.0; to.pitch = 0.36; await frames.call(3.0); await pic.call("h%d" % (n + 1))
		print("REFUGE cliffs ", den.cliffs.size()); get_tree().quit(); return
	if args.has("speed"): # how long a frame takes here, at home and over the planet, everything else the same
		var time := func(what: String) -> void:
			for i in 40: live_frame(1.0 / 60); await get_tree().process_frame
			vp.scaling_3d_scale = 0.75; var a := Time.get_ticks_usec(); for i in 150: live_frame(1.0 / 60); await get_tree().process_frame
			print("REFUGE speed %s: %.1f ms a frame" % [what, (Time.get_ticks_usec() - a) / 150000.0])
		for d in [130.0, 430.0, 1200.0]: to.focus = heart(); to.dist = d; to.pitch = 0.5; await frames.call(1.5); await time.call("refuge from %d m" % d)
		globe.go(0); await frames.call(7.0); for d in [130.0, 430.0, 1200.0]: to.focus = heart(); to.dist = d; to.pitch = 0.5; await frames.call(1.5); await time.call("city from %d m" % d)
		globe.overlook(land_); await frames.call(5.0); await time.call("over the refuge"); globe.out(); await frames.call(5.0); await time.call("whole planet"); get_tree().quit(); return
	# gathering and storage, the way a player meets it
	den.finds.clear(); den.parties.clear(); den.storm_at = 1 << 40; den.sands.rest = 1 << 40; den.stir = 0.0; for q in ["wreck", "spice", "hollow", "wreck", "spice"]: den._uncover(q)
	den.find_at = 1 << 40; ok.call("a cellar can be dug", bar.cells.has("cellar") and T.put(den, "cellar")); to.focus = heart(); await frames.call(6.0); ok.call("the news speaks of what lies out there: %s" % words.call(bar.notes).left(200), words.call(bar.notes).contains("gather")); key.call(KEY_O); await frames.call(3.0); ok.call("its tool is in hand, with everything in view: %s" % bar.tip.text, bar.tool == "gather" and den.finds.any(func(q): return w.get_visible_rect().has_point(bar.marks.on_screen(q.x, q.z)))); await pic.call("g1_choose")
	var went := []
	for kind in ["wreck", "spice", "hollow"]:
		var g: Dictionary = {}; for q in den.finds: if q.kind == kind and g.is_empty(): g = q
		if g.is_empty(): continue
		if bar.tool != "gather": bar.hold("gather")
		var p2: Vector2 = bar.marks.on_screen(g.x, g.z, 2.0); var n2 := den.parties.size(); var e2 := InputEventMouseMotion.new(); e2.position = p2; e2.global_position = p2; w.push_input(e2); await frames.call(0.3); click.call(p2); await frames.call(0.3); if den.parties.size() > n2: went.append(kind)
	ok.call("a click sends a party (%s): %s" % [went, bar.tip.text], went.size() == 3); if bar.tool != "": bar.hold(bar.tool)
	await frames.call(12.0); bar.choose_rig(0); await frames.call(1.5); to.dist = 60.0; to.pitch = 0.42; await frames.call(2.0); ok.call("people walk there (%d of them on screen)" % (desert.gather.mms[0].visible_instance_count + desert.gather.mms[1].visible_instance_count), desert.gather.mms[0].visible_instance_count + desert.gather.mms[1].visible_instance_count == den.away() and den.away() == 18); await pic.call("g2_walk"); to.dist = 260.0; await frames.call(2.0); await pic.call("g3_party"); ok.call("the bar says what they do: %s | %s" % [bar.tip.text, words.call(bar.acts)], bar.tip.text.contains("6 people") and words.call(bar.acts).contains("Step softly")); bar._act("soft"); ok.call("they step softly", den.parties[0].soft); bar._act("soft")
	var many := 0; while den.parties.any(func(q): return q.state == Refuge.OUT) and many < 200: many += 1; await frames.call(1.0)
	for q in den.parties: var name3: String = q.kind; bar.chosen_party = q.id; to.focus = Vector3(q.x, 0, q.z); to.dist = 85.0; to.pitch = 0.40; await frames.call(3.0); await pic.call("g4_%s" % name3); to.dist = 330.0; await frames.call(2.0); await pic.call("g5_%s" % name3)
	many = 0; while den.parties.size() < 1 or den.parties.any(func(q): return q.state == Refuge.AT_IT and not den.full(q)) and many < 80: many += 1; await frames.call(1.0)
	key.call(KEY_Z); await frames.call(0.5); ok.call("Z calls everyone home", den.parties.all(func(q): return q.state == Refuge.BACK)); var had3 := [den.money, den.stock]; many = 0; while den.parties.size() and many < 260: many += 1; await frames.call(1.0)
	ok.call("they bring it home (supplies %d, then %d, spice %d, then %d): %s" % [had3[0], den.money, had3[1], den.stock, words.call(bar.notes).left(160)], den.parties.is_empty() and den.stock > had3[1] + 5.0); var hearth_ := den.hearth(); bar.chosen = hearth_.id; bar._paint(); ok.call("the hearth can share out spice: %s | %s" % [bar.tip.text, words.call(bar.acts)], words.call(bar.acts).contains("Share out")); bar._act("share"); await frames.call(1.0); ok.call("and does", den.sharing); await pic.call("g6_home"); bar.chosen = 0
	for q in den.houses.values(): if q.piece == "cellar": var m3 := den.middle(q); to.focus = Vector3(m3.x, 0, m3.y); to.dist = 62.0; to.pitch = 0.5
	await frames.call(2.5); await pic.call("g7_cellar"); if args.has("gather"): print("REFUGE ", "all good" if bad[0] == 0 else "%d FAILED" % bad[0]); get_tree().quit(1 if bad[0] else 0); return
	den.storm_at = den.tick + Sim.DAY * 5; den.sands.rest = 0
	var mid := heart(); to.focus = mid; to.dist = 430.0; to.yaw = 0.5; to.pitch = 0.5; await frames.call(2.0); await pic.call("r9_grown"); to.dist = 130.0; to.pitch = 0.34; await frames.call(2.0); await pic.call("r10_near"); realm.sky = 0.90; to.dist = 330.0; to.pitch = 0.55; await frames.call(4.0); await pic.call("r11_night"); realm.sky = 0.74; await frames.call(3.0); await pic.call("r12_low"); realm.sky = 0.42
	key.call(KEY_L); await frames.call(0.4); ok.call("L makes everyone lie still: %s" % words.call(bar.notes).left(120), den.hushed); key.call(KEY_L); ok.call("and get up", not den.hushed); den.stir = 1.0; den.loud = 30.0; den.sands.rest = 0; den._wakes(); await frames.call(1.0); ok.call("a worm is announced: %s" % words.call(bar.notes).left(200), den.sands.worm.get("state", "") == "hunt" and words.call(bar.notes).contains("orm")); await pic.call("r13_worm")
	den.sands.worm = {}; den.path = PackedVector2Array(); den.target = 0; den.stir = 0.0; den.storm_at = den.tick - 200; den.storm_long = 900; await frames.call(5.0); ok.call("a storm: %s" % words.call(bar.notes).left(160), den.storm() and words.call(bar.notes).contains("storm")); await pic.call("r14_storm"); var n := den.houses.size(); save_city(); s = load_city()
	ok.call("everything is saved", s.planet.cities.has(land_) and s.planet.cities[land_].houses.size() == n and s.planet.cities[land_].has("refuge") and s.city.houses.size() == home_.houses.size()); key.call(KEY_TAB); await frames.call(6.0); await pic.call("r15_planet"); globe.overlook(land_); await frames.call(4.0); await pic.call("r16_above"); globe.go(0); await frames.call(7.0); ok.call("home again, and nothing looks wild there", globe.cur == 0 and not wild and sim == home_ and not globe.on); await pic.call("r17_home")
	print("REFUGE ", "all good" if bad[0] == 0 else "%d FAILED" % bad[0]); get_tree().quit(1 if bad[0] else 0)
## A convoy from a refuge to its city and back, the way a player meets it, with pictures:  bench=convoy game=empty save=COPY out=DIR [land=d1]
func _convoy_check() -> void:
	save_file = args.save; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test_convoy%s.cfg" % args.get("land", "")); begin(); snap = true; _orbit(); var w: Viewport = vp; for u in [bar, title, title.company, cargo, opt, expedition, trail]:
		u.reparent(world); if not u in [title.company, cargo, expedition, trail]: u._build()
	title.on = false; title.visible = false; bar.visible = true; realm.keep_pace = false
	var frames := func(secs: float) -> void: for i in int(secs * 60): play(1.0 / 60); Engine.max_fps = 0; if i % 4 == 0: await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var pic := func(n: String) -> void: bar._read(); await get_tree().process_frame; await RenderingServer.frame_post_draw; w.get_texture().get_image().save_png("%s/%s.png" % [args.out, n])
	var words := func(n: Node) -> String:
		var out := []; for l in n.find_children("*", "", true, false): if (l is Label or l is Button) and l.is_visible_in_tree() and l.text != "": out.append(l.text)
		return " | ".join(out)
	var press := func(n: Node, t: String) -> bool:
		for b in n.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and (b.text.begins_with(t) or b.find_children("*", "Label", true, false).any(func(l): return l.text == t)): b.pressed.emit(); return true
		return false
	var land_ := {d1 = 4, d2 = 5, d3 = 6, d4 = 7}[args.get("land", "d1")] as int; while not globe.ready: await get_tree().process_frame
	realm.sky = 0.40; realm.pace_is(1, 0); var home_: Sim = sim; home_.stage = Stages.LAST; home_.ranked = false; home_.money = 9000.0; home_.barrels = 600.0; home_.storm_at = 1 << 40; if bar.miles.how != "": bar.miles.shut()
	realm.rules.claim(land_, 0, Planet.SITES[land_].land); var t0 := Time.get_ticks_msec(); while not realm.sims.has(land_) and Time.get_ticks_msec() - t0 < 20000: play(1.0 / 60); await get_tree().process_frame
	globe.go(land_); await frames.call(8.0); var den: Refuge = sim as Refuge; ok.call("the refuge is on screen", den != null); if den == null: get_tree().quit(1); return
	var T: GDScript = load("res://tests/refuge.gd"); if not T.put(den, "hearth", 1): T.put(den, "hearth")
	den.money = 3000.0; for p in ["dewsnare", "dewsnare", "burrow", "burrow", "burrow", "burrow", "crafthall", "deepcistern"]: if not T.put(den, p, 1): T.put(den, p)
	T.fill(den, 3); den.stage = 1; T.put(den, "cellar"); den.stage = 0; await frames.call(0.5); ok.call("a hiding place has no convoys", not bar.cells.has("convoy")); den.stage = 1; den.money = 200.0; den.stock = 150.0; den.water = 400.0; den.storm_at = 1 << 40; den.sands.rest = 1 << 40; den.finds.clear(); den.find_at = 1 << 40; realm.news.clear()
	await frames.call(1.0); ok.call("the milestone speaks of them: %s" % words.call(bar.miles).left(200), words.call(bar.miles).contains("Convoys")); bar.miles.shut(); to.focus = heart(); to.dist = 330.0; to.pitch = 0.5; await frames.call(2.0); ok.call("the toolbar has them", bar.cells.has("convoy")); ok.call("the news asks for one: %s" % words.call(bar.notes).left(160), words.call(bar.notes).contains("convoy")); await pic.call("c1_refuge")
	set_speed(1); key.call(KEY_U); await frames.call(0.4); ok.call("U opens the plan", trail.opened and bar.tool == ""); for q in Trail.TAKES + Trail.BRINGS: for i in 5: trail._change(q, 1)
	trail.plan.n = 12; trail._read(); ok.call("it never plans more than they can haul: %s" % words.call(trail).left(700), trail.plan.supplies + trail.plan.water <= Convoy.hauls(12) and trail.plan.spice <= 150 and trail.plan.thumpers == 2); trail.plan.supplies = 90; trail.plan.water = 60; trail._read(); await pic.call("c2_plan"); var had := [den.stock, den.money]
	ok.call("they set out", press.call(trail, "Send them") and den.parties.size() == 1 and den.stock < had[0] and den.money == had[1] - 60.0 and not trail.opened); var p: Dictionary = den.parties[0]; bar.chosen_party = p.id
	await frames.call(24.0); to.focus = Vector3(p.x, 0, p.z); to.dist = 62.0; to.pitch = 0.32; to.yaw = p.dir + 0.9; await frames.call(2.0); to.focus = Vector3(p.x, 0, p.z); await frames.call(0.6); var on_: int = desert.gather.mms[0].visible_instance_count + desert.gather.mms[1].visible_instance_count; ok.call("12 people and 3 sledges are on their way (%d): %s" % [on_, bar.tip.text], on_ == 12 and desert.gather.sleds[p.id].size() == 3); await pic.call("c3_walk"); to.dist = 330.0; to.focus = Vector3(p.x, 0, p.z); await frames.call(1.5); await pic.call("c4_leaving")
	set_speed(3); var many := 0; while den.abroad.is_empty() and many < 60: many += 1; await frames.call(1.0)
	ok.call("they leave the refuge's land", den.abroad.size() == 1 and den.parties.is_empty()); await frames.call(0.3); ok.call("the planet has them", realm.rules.convoys.size() == 1); if realm.rules.convoys.is_empty(): get_tree().quit(1); return
	var c: Dictionary = realm.rules.convoys[0]; c.more = 0; c.next = 1e9; set_speed(1); c.t = Convoy.span(realm.rules, c) * 0.42; globe.out(); await frames.call(6.0); await pic.call("c5_planet"); ok.call("and they have a marker", globe.marks.hits.any(func(h): return h[1] == "convoy")); globe.follow(PlanetView.tag(c)); await frames.call(6.0); await pic.call("c6_follow"); ok.call("the camera goes along (%.0f m, watching %d)" % [dist, globe.watch], globe.watch == PlanetView.tag(c))
	set_speed(3); Convoy._raise(realm.rules, c, "worm"); await frames.call(0.5); ok.call("a worm slows the game and asks: %s" % words.call(trail).left(500), realm.pace == 1 and trail.card != null and words.call(trail).contains("Set a thumper")); press.call(trail, "Show me"); await frames.call(4.0); ok.call("they stand there (%d people)" % [globe.walkers.folk[0].visible_instance_count + globe.walkers.folk[1].visible_instance_count] if globe.walkers.folk.size() else "nobody is drawn", globe.walkers.folk.size() and globe.walkers.folk[0].visible_instance_count + globe.walkers.folk[1].visible_instance_count == c.n); await pic.call("c7_worm"); var there: Vector3 = globe.seat(c); var since := Time.get_ticks_usec(); var worst := 0.0; for j in 9: worst = maxf(worst, globe.stony(globe._sand(Convoy.spot(realm.rules, c.from, c.to, j % 2, 0.1 * j + 0.1))))
	ok.call("wherever they stop there is sand (rock %.2f at most, found in %d ms)" % [worst, (Time.get_ticks_usec() - since) / 9000], worst < 0.15)
	print("CONVOY camera %.1f m aside, base %.1f, ground %.1f, lift %.1f, pitch %.2f, dist %.0f, eye over ground %.1f" % [Planet.apart(globe.G.y, there), globe.base, globe.ground(there), globe.lift, globe._tilt(), dist, globe.clear])
	c.dice = 3; ok.call("a click answers", press.call(trail, "Set a thumper")); await frames.call(0.3); ok.call("%d thumper left, %d people: %s" % [c.thumpers, c.n, realm.word().get("text", "")], c.thumpers == 1 and trail.card == null and c.state == "hold"); c.hold = 2000; await frames.call(1.0); await pic.call("c8_thumper")
	c.state = "go"; Convoy._raise(realm.rules, c, "storm"); await frames.call(0.4); press.call(trail, "Show me"); await frames.call(6.0); ok.call("the storm stands before them", storm_is.y > 0.001 and not globe.walkers.gale.is_empty()); await pic.call("c9_storm"); press.call(trail, "Dig in"); c.hold = 420; await frames.call(16.0); ok.call("they dig in: %s" % realm.word().get("text", ""), c.state == "hold"); await pic.call("c10_dug"); c.hold = 2000; globe.go(land_); await frames.call(8.0); ok.call("their storm stays with them (%s, %.1f)" % [globe.walkers.gale, storm_now], not globe.on and globe.walkers.gale.is_empty() and storm_now < 0.05); c.state = "go"; Convoy._raise(realm.rules, c, "find"); await frames.call(0.4); press.call(trail, "Show me"); await frames.call(5.0); await pic.call("c11_find"); press.call(trail, "Walk on"); await frames.call(0.3)
	c.state = "go"; c.more = 0; c.next = 1e9; c.t = Convoy.span(realm.rules, c) - 5.0; var purse := home_.money; await frames.call(1.5); ok.call("the city buys the spice: %s" % realm.word().get("text", ""), home_.got > 0 and c.back and c.supplies > 0.0 and home_.money != purse); c.more = 0; c.next = 1e9; c.t = Convoy.span(realm.rules, c) - 5.0; await frames.call(1.5)
	ok.call("they are back in the land: %s" % realm.word().get("text", ""), den.parties.size() == 1 and realm.rules.convoys.is_empty()); globe.go(land_); await frames.call(8.0); to.focus = heart(); to.dist = 330.0; await frames.call(1.0); p = den.parties[0]; var s0 := den.money; ok.call("the camera is home too", not globe.on); set_speed(3); many = 0; while den.parties.size() and many < 60: many += 1; await frames.call(1.0); if many == 9: set_speed(1); await frames.call(2.0); await pic.call("c12_home"); set_speed(3)
	ok.call("they unpack (%d supplies, then %d): %s" % [s0, den.money, words.call(bar.notes).left(200)], den.parties.is_empty() and den.money > s0 + 20.0); save_city(); var s := load_city(); ok.call("everything is saved", s.planet.cities.has(land_) and s.planet.rules.convoys.is_empty())
	print("CONVOY ", "all good" if bad[0] == 0 else "%d FAILED" % bad[0]); get_tree().quit(1 if bad[0] else 0)
func set_speed(i: int) -> void: realm.set_pace(i)
## The desert people, their door, dew suits, worm teeth, and riding a worm, with pictures:  bench=folk game=empty save=COPY out=DIR [land=d1] [part=visits|ride]
func _folk_check() -> void:
	save_file = args.save; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test_folk%s%s.cfg" % [args.get("land", ""), args.get("part", "")]); begin(); snap = true; _orbit(); var w: Viewport = vp; for u in [title, title.company, cargo, opt, expedition, trail, bar]:
		u.reparent(world); if not u in [title.company, cargo, expedition, trail]: u._build()
	title.on = false; title.visible = false; bar.visible = true; realm.keep_pace = false
	var frames := func(secs: float) -> void: for i in int(secs * 60): play(1.0 / 60); Engine.max_fps = 0; if i % 4 == 0: await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var click := func(p: Vector2) -> void: for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var pic := func(n: String) -> void: bar._read(); await get_tree().process_frame; await RenderingServer.frame_post_draw; w.get_texture().get_image().save_png("%s/%s.png" % [args.out, n])
	var words := func(n: Node) -> String:
		if n == null: return "(nothing)"
		var out := []; for l in n.find_children("*", "", true, false): if (l is Label or l is Button) and l.is_visible_in_tree() and l.text != "": out.append(l.text)
		return " | ".join(out)
	var press := func(n: Node, t: String) -> bool:
		if n == null: return false
		for b in n.find_children("*", "Button", true, false): if b.is_visible_in_tree() and not b.disabled and (b.text.begins_with(t) or b.find_children("*", "Label", true, false).any(func(l): return l.text == t)): b.pressed.emit(); return true
		return false
	var see := func(x: float, z: float, far: float, tilt: float, turn: float) -> void: to.focus = Vector3(x, 0, z); to.dist = far; to.pitch = tilt; to.yaw = turn
	var until := func(f: Callable, most: int) -> bool:
		for i in most:
			if f.call(): return true
			await frames.call(0.5)
		return f.call()
	var land_ := {d1 = 4, d2 = 5, d3 = 6, d4 = 7}[args.get("land", "d1")] as int; while not globe.ready: await get_tree().process_frame
	realm.sky = 0.40; realm.pace_is(1, 0); var home_: Sim = sim; home_.stage = Stages.LAST; home_.ranked = false; home_.money = 9000.0; home_.barrels = 600.0; home_.storm_at = 1 << 40; if bar.miles.how != "": bar.miles.shut()
	realm.rules.claim(land_, 0, Planet.SITES[land_].land); var t0 := Time.get_ticks_msec(); while not realm.sims.has(land_) and Time.get_ticks_msec() - t0 < 20000: play(1.0 / 60); await get_tree().process_frame
	globe.go(land_); await frames.call(8.0); var den: Refuge = sim as Refuge; ok.call("the refuge is on screen", den != null); if den == null: get_tree().quit(1); return
	var T: GDScript = load("res://tests/refuge.gd"); if not T.put(den, "hearth", 1): T.put(den, "hearth")
	den.money = 3000.0; for p in ["dewsnare", "dewsnare", "burrow", "burrow", "burrow", "burrow", "crafthall", "deepcistern"]: if not T.put(den, p, 1): T.put(den, p)
	T.fill(den, 3); den.stage = 1; T.put(den, "cellar"); den.storm_at = 1 << 40; den.sands.rest = 1 << 40; den.finds.clear(); den.find_at = 1 << 40; den.money = 200.0; den.stock = 60.0; den.water = 300.0; den.visit_at = 1 << 40; bar.miles.shut()
	var n := 0; while den.hold.is_empty() and n < 4000: den.step(); n += 1
	await frames.call(1.0); bar.miles.shut(); realm.news.clear(); var h := den.hold; ok.call("their door stands in the rock", not h.is_empty() and city.items.has(-3)); var from := h.q * PI / 2 as float; var fire := heart()
	if args.get("part", "visits") == "visits":
		see.call(h.x, h.z, 120.0, 0.32, from + 0.5); await frames.call(2.5); await pic.call("v1_door"); click.call(bar.marks.on_screen(h.x, h.z, 5.0)); await frames.call(0.3); ok.call("a click on it: %s | %s" % [bar.tip.text, words.call(bar.acts)], bar.chosen_door and bar.tip.text.contains("Nobody answers")); key.call(KEY_ESCAPE)
		see.call(h.x, h.z, 420.0, 0.5, from + 0.5); await frames.call(1.5); await pic.call("v2_far"); set_speed(1)
		den.bond = 10.0; Folk._comes(den, "hurt"); await frames.call(6.0); var v := den.visit; ok.call("the news speaks of them: %s" % words.call(bar.notes).left(160), words.call(bar.notes).contains("walking over the sand")); see.call(v.x, v.z, 60.0, 0.34, v.dir + 1.0); await frames.call(1.5); await pic.call("v3_walk"); set_speed(3); ok.call("they reach the hearth", await until.call(func(): return den.visit.get("state", 0) == Refuge.AT_IT, 200)); await frames.call(0.5)
		ok.call("the game slows and asks: %s" % words.call(trail.card), realm.pace == 1 and trail.card != null and words.call(trail.card).contains("hurt")); press.call(trail.card, "Show me"); await frames.call(3.0); await pic.call("v4_ask"); to.dist = 34.0; to.pitch = 0.22; await frames.call(2.0); await pic.call("v5_close"); var a: Dictionary = Folk.answers(den)[0]; ok.call("a click answers (%s)" % a.words, press.call(trail.card, a.words)); await frames.call(0.5)
		ok.call("and shows them the door: %s" % words.call(bar.notes).left(200), den.taught == 1 and trail.card == null and den.bond > 0.0); await frames.call(1.0); ok.call("what they taught is on the toolbar", bar.cells.has("weavehall") and bar.facts.has("folk")); den.money = 400.0; ok.call("a weaving hall", T.put(den, "weavehall", 1) or T.put(den, "weavehall")); den.suits = 12.0; await frames.call(1.0); for q in den.houses.values(): if q.piece == "weavehall": var m := den.middle(q); bar.chosen = q.id; see.call(m.x, m.y, 95.0, 0.42, q.q * PI / 2 + 0.6)
		await frames.call(8.0); ok.call("it says how it does: %s" % bar.tip.text, bar.tip.text.contains("dew suits")); await pic.call("v6_weavehall"); bar.chosen = 0; key.call(KEY_M); await frames.call(1.0); ok.call("M shows their trust: %s" % words.call(bar.miles).right(260), words.call(bar.miles).contains("desert people")); await pic.call("v7_trust"); bar.miles.shut()
		for q in ["teeth", "lost"]: den._uncover(q)
		var i_ := 0; for q in den.finds: q.born = den.tick - 999; i_ += 1; see.call(q.x, q.z, 40.0, 0.42, 0.6); await frames.call(2.5); bar.chosen_find = q.id; bar._paint(); ok.call("%s: %s" % [q.kind, bar.tip.text], bar.tip.text != ""); await pic.call("v8_%s" % q.kind); bar.chosen_find = 0
		den.water = 300.0; den.teeth = 2; await frames.call(0.4); see.call(fire.x, fire.z, 420.0, 0.6, 0.4); await frames.call(1.5); see.call(h.x, h.z, 200.0, 0.4, from + 0.5); await frames.call(1.5); click.call(bar.marks.on_screen(h.x, h.z, 5.0)); await frames.call(0.3); ok.call("their door now: %s | %s" % [bar.tip.text, words.call(bar.acts)], words.call(bar.acts).contains("Bring them water") and words.call(bar.acts).contains("teeth")); await pic.call("v9_known"); ok.call("water for them", press.call(bar.acts, "Bring them water")); await frames.call(5.0); ok.call("on the way: %s" % bar.tip.text, bar.tip.text.contains("on the way") or bar.tip.text.contains("On the way")); await pic.call("v10_gift")
		realm.sky = 0.92; see.call(h.x, h.z, 150.0, 0.34, from + 0.5); await frames.call(4.0); await pic.call("v11_night"); see.call(fire.x, fire.z, 330.0, 0.5, 0.4); await frames.call(3.0); await pic.call("v12_night"); realm.sky = 0.40; den.bond = -20.0; await frames.call(1.0); ok.call("the wronged are heard of: %s" % words.call(bar.notes).left(160), words.call(bar.notes).contains("take your water by night")); await pic.call("v13_wronged")
	elif args.part == "tents":
		den.bond = 60.0; den.taught = 2; den.money = 600.0; await frames.call(1.0); ok.call("guests can build a tent hall", bar.cells.has("tenthall")); key.call(KEY_K); ok.call("K takes it in hand: %s" % bar.tip.text, bar.tool == "tenthall"); key.call(KEY_ESCAPE); ok.call("a tent hall", T.put(den, "tenthall", 1) or T.put(den, "tenthall"))
		await frames.call(8.0); for q in den.houses.values(): if q.piece == "tenthall": var m := den.middle(q); bar.chosen = q.id; for j in 3: see.call(m.x, m.y, [46.0, 60.0, 130.0][j], [0.36, 0.5, 0.5][j], q.q * PI / 2 + [0.5, -0.7, 0.3][j]); await frames.call(2.5); await pic.call("t1_hall%d" % j)
		ok.call("it says what it does: %s" % bar.tip.text, bar.tip.text.contains("sand tents")); bar.chosen = 0; den._uncover("spice"); var f: Dictionary = den.finds[-1]; bar.chosen_find = f.id; bar._paint(); ok.call("about the way there: %s" % bar.tip.text, bar.tip.text != ""); bar.chosen_find = 0
		ok.call("a party sets out", den.order({do = "gather", who = realm.me, find = f.id}) > 0); var p: Dictionary = den.parties[0]; set_speed(3); ok.call("and gets there", await until.call(func(): return p.state == Refuge.AT_IT, 150)); set_speed(1); see.call(p.x, p.z, 34.0, 0.34, 0.8); den.storm_at = den.tick + 60; den.storm_long = 200; await frames.call(3.5); await pic.call("t2_digs"); await frames.call(3.0); bar.chosen_party = p.id; bar._paint(); ok.call("they are under the sand: %s" % bar.tip.text, bar.tip.text.contains("under the sand") and den.under(p)); await pic.call("t3_under")
		see.call(p.x, p.z, 17.0, 0.32, 2.2); await frames.call(1.5); await pic.call("t4_close"); see.call(p.x, p.z, 120.0, 0.5, 0.8); await frames.call(6.0); await pic.call("t5_storm"); ok.call("the storm passes", await until.call(func(): return not den.storm(), 60)); await frames.call(4.0); see.call(p.x, p.z, 34.0, 0.34, 0.8); await frames.call(2.0); await pic.call("t6_up"); ok.call("and all of them live (%d)" % p.n, p.n == 6)
		Convoy.start(realm.rules, {id = 991, who = 0, from = land_, to = realm.home(), n = 10, way = 0, wise = 1, seed = 5, spice = 30, want = {}, tent = true}); var c: Dictionary = realm.rules.convoys[-1]; c.more = 0; c.next = 1e9; c.t = Convoy.span(realm.rules, c) * 0.42; globe.out(); await frames.call(5.0); Convoy._raise(realm.rules, c, "storm"); await frames.call(0.6); press.call(trail.card, "Show me"); await frames.call(6.0); await pic.call("t7_comes"); ok.call("the convoy digs in", press.call(trail.card, "Dig in")); await frames.call(4.0); await pic.call("t8_convoy")
	else:
		den.bond = 90.0; den.taught = 3; den.stage = 2; den.teeth = 6; den.hooks = 0; den.suits = 20.0; den.money = 260.0; T.fill(den, 1); await frames.call(1.0); bar.miles.shut(); for q in den.houses.values(): if q.piece == "crafthall": bar.chosen = q.id
		await frames.call(0.5); bar._paint(); ok.call("the craft hall makes hooks: %s" % words.call(bar.acts), press.call(bar.acts, "Make hooks")); await frames.call(0.3); ok.call("a set of them", den.hooks == 1); bar.chosen = 0; set_speed(1); await frames.call(0.5); key.call(KEY_U); await frames.call(0.5); ok.call("U has a third way: %s" % words.call(trail).left(900), words.call(trail).contains("On the back of a worm"))
		trail.plan.merge({n = 10, spice = 30, teeth = 1, cloth = 5, thumpers = 0, supplies = 80, water = 40, people = 0, way = Convoy.RIDE}, true); trail._read(); await frames.call(0.3); await pic.call("r1_plan"); ok.call("they set out: %s" % words.call(trail).right(160), press.call(trail, "Send them") and den.parties.size() == 1 and den.hooks == 0); var p: Dictionary = den.parties[0]; bar.chosen_party = p.id; set_speed(3)
		ok.call("they reach the sand", await until.call(func(): return p.state == Refuge.CALL, 120)); set_speed(1); see.call(p.x, p.z, 95.0, 0.36, 0.8); await frames.call(2.5); ok.call("they wait: %s" % bar.tip.text, bar.tip.text.contains("wait beside")); await pic.call("r2_call"); await until.call(func(): return den.sands.worm.get("state", "") == "called", 60); var k: Dictionary = den.sands.worm; ok.call("a worm comes", not k.is_empty())
		see.call(p.x, p.z, 260.0, 0.36, k.dir + 1.1); await until.call(func(): return den.sands.worm.get("state", "") != "called" or Vector2(k.x, k.z).distance_to(Vector2(p.x, p.z)) < 170.0, 80); see.call((p.x + k.x) / 2, (p.z + k.z) / 2, 300.0, 0.42, k.dir + 1.1); await frames.call(0.8); await pic.call("r3_comes"); await until.call(func(): return den.sands.worm.get("state", "") == "mount", 80); await frames.call(2.2); see.call(p.x, p.z, 120.0, 0.30, k.dir + 1.2); await frames.call(1.2); await pic.call("r4_climb"); ok.call("they are up", await until.call(func(): return p.state == Refuge.ALOFT, 60)); var up: int = p.n
		for q in 4: # ahead of them, so that they ride into the picture
			var way := [0.9, 2.4, -0.9, 1.6][q] as float; var far := [150.0, 85.0, 230.0, 420.0][q] as float; for i in 40: see.call(k.x, k.z, far, [0.26, 0.20, 0.30, 0.5][q], -k.dir + way); await frames.call(0.05)
			if p.state != Refuge.ALOFT or den.parties.is_empty(): break
			await pic.call("r%d_ride" % (5 + q))
		ok.call("%d stand on its back, %.0f m over the sand" % [up, desert.ridge(0, 0).y - land_y(desert.bed.origin.x, desert.bed.origin.z)], desert.ridge(0, 0).y - land_y(desert.bed.origin.x, desert.bed.origin.z) > 8.0); set_speed(3); ok.call("they leave this land", await until.call(func(): return realm.rules.convoys.size() == 1, 120)); if realm.rules.convoys.is_empty(): get_tree().quit(1); return
		var c: Dictionary = realm.rules.convoys[0]; c.more = 0; c.next = 1e9; c.t = Convoy.span(realm.rules, c) * 0.42; await frames.call(3.0); set_speed(1); globe.out(); await frames.call(5.0); Convoy._raise(realm.rules, c, "tire"); await frames.call(0.6); ok.call("their worm tires: %s" % words.call(trail.card), trail.card != null and words.call(trail.card).contains("tired")); await pic.call("r9_tire"); press.call(trail.card, "Show me"); await frames.call(5.0); await pic.call("r10_there"); to.dist = 80.0; await frames.call(2.0); await pic.call("r11_near"); for q in globe.walkers.stood.values(): print("FOLK stands ", q.h, " people ", q.folk.map(func(e): return snappedf(e.h - q.h, 0.1)), " sledges ", q.sleds.map(func(e): return snappedf(e.h - q.h, 0.1)), " drawn ", globe.walkers.folk.map(func(m): return m.visible_instance_count)); var last: String = Convoy.answers(c)[-1][1]; press.call(trail.card, last); await frames.call(0.3); ok.call("answered (%s): %s" % [last, realm.word().get("text", "")], trail.card == null)
		if realm.rules.convoys.size(): c = realm.rules.convoys[0]; c.state = "go"; c.more = 0; c.next = 1e9; c.t = Convoy.span(realm.rules, c) - 5.0; await frames.call(1.5); ok.call("the city buys it all: %s" % realm.word().get("text", ""), c.back)
	save_city(); var s := load_city(); ok.call("everything is saved", s.planet.cities.has(land_)); print("FOLK ", "all good" if bad[0] == 0 else "%d FAILED" % bad[0]); get_tree().quit(1 if bad[0] else 0)
func _planet_check() -> void:
	save_file = args.save; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	var old := load_city(); menu("user://settings_test6.cfg"); begin(); snap = true; _orbit(); var w: Viewport = bar.get_viewport(); vp = w; world.reparent(self) if off else null; cam.current = true
	var frames := func(secs: float) -> void: for i in int(secs * 60): play(1.0 / 60); Engine.max_fps = 0; if i % 4 == 0: await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var click := func(p: Vector2) -> void: for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var wheel := func(n: int) -> void: for i in absi(n): var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_WHEEL_DOWN if n > 0 else MOUSE_BUTTON_WHEEL_UP; e.pressed = true; e.position = w.get_visible_rect().size / 2; w.push_input(e); play(1.0 / 60); play(1.0 / 60)
	var mark := func(kind: String, id: int) -> Vector2:
		await get_tree().process_frame; await get_tree().process_frame; var found := Vector2(-1, -1)
		for h in globe.marks.hits: if h[1] == kind and h[2] == id: found = h[0].get_center()
		return found
	var n0: int = sim.houses.size(); var p0: int = sim.people; ok.call("an older save opens (%d buildings, %d people)" % [n0, p0], n0 == old.city.houses.size() and sim.tick == old.city.tick); if title: title.on = false; title.visible = false; bar.visible = true
	while not globe.ready or globe.sites[1].state == 0: await get_tree().process_frame
	sim.speed = 1; var cam0 := to.duplicate(); await frames.call(0.4); ok.call("the city's own view is untouched", not globe.on and bend_zero()); key.call(KEY_TAB); await frames.call(6.0); ok.call("Tab flies out to the planet (%.0f km)" % (dist / 1000.0), globe.on and dist > 300000.0 and not bar.foot.visible)
	key.call(KEY_R); ok.call("building keys rest out here", bar.tool == ""); var tick1: int = realm.sims[1].tick; await frames.call(1.0); ok.call("the other city lives on meanwhile", realm.sims[1].tick > tick1)
	save_city(); var s := load_city(); ok.call("saving out here keeps a city view", s.cam.dist <= 2600.0 and s.city.houses.size() >= n0 and s.planet.has("rules"))
	var at: Vector2 = await mark.call("city", 1); ok.call("the second city has a marker", at.x > 0); click.call(at); await frames.call(6.5); ok.call("a click flies there (%.0f m, %d people)" % [dist, sim.people], globe.cur == 1 and not globe.on and sim == realm.sims[1] and sim.people > 400 and bar.foot.visible)
	var had: int = sim.houses.size(); sim.money += 5000.0; Town.left = {}; Town._fresh(sim); Town.left.looked = {}; var spot_ := Town.find(sim, "watchtower"); var made: int = sim.order({do = "place", piece = "watchtower", at = spot_}); if made == 0: print("PLANET no place: ", spot_, " ", sim.plot("watchtower", spot_).why)
	await frames.call(0.5); ok.call("you can build there", made > 0 and sim.houses.size() > had); save_city(); s = load_city(); ok.call("saving there keeps both cities", s.city.houses.size() >= n0 and s.city.tick == realm.sims[0].tick and s.planet.cities[1].houses.size() == sim.houses.size() and s.cam == globe.before)
	wheel.call(60); await frames.call(1.0); ok.call("the wheel alone reaches the planet (%.0f km)" % (dist / 1000.0), dist > 200000.0 and globe.on); var a: Vector3 = globe.G.y
	for i in 20: var e := InputEventMouseMotion.new(); e.button_mask = MOUSE_BUTTON_MASK_LEFT; e.relative = Vector2(12, 0); e.position = Vector2(500 + i * 12, 400); w.push_input(e); play(1.0 / 60)
	await frames.call(0.4); ok.call("a drag turns it (%.0f km)" % (Planet.apart(a, globe.G.y) / 1000.0), Planet.apart(a, globe.G.y) > 30000.0); realm.sims[0].money += 500.0; ok.call("a freighter is sent off", realm.send(0, 1, {money = 300}) == ""); globe.rules.ships[0].t = 600.0; key.call(KEY_TAB); await frames.call(1.0); globe.out(); await frames.call(5.5)
	at = await mark.call("ship", 1); ok.call("the freighter has a marker", at.x > 0); click.call(at); await frames.call(6.0); var gap: float = globe.eye().distance_to(globe.hull[1].dir * (Planet.R + globe.hull[1].high)); ok.call("a click follows it (%.0f m away)" % gap, globe.watch == 1 and gap < 700.0); await frames.call(1.5); ok.call("and keeps up", globe.eye().distance_to(globe.hull[1].dir * (Planet.R + globe.hull[1].high)) < 700.0)
	key.call(KEY_TAB); await frames.call(0.2); globe.go(0); await frames.call(7.0); ok.call("and home again (%d buildings)" % sim.houses.size(), globe.cur == 0 and not globe.on and sim.houses.size() >= n0 and dist < 2600.0); globe.go(1); await frames.call(6.5); title.open(); await frames.call(1.0); ok.call("the start menu shows your own city, wherever you were", globe.cur == 0 and title.on and not globe.on and land.visible)
	print("PLANET OK" if bad[0] == 0 else "PLANET: %d FAILED" % bad[0]); get_tree().quit()
func bend_zero() -> bool: return globe.bend == smoothstep(1300.0, PlanetView.BACK, dist)
## Two whole games play together over this computer's own network, one started with role=host and one with role=guest:  bench=coop role=host port=N save=COPY out=DIR
func _coop_check() -> void:
	save_file = args.save; worlds_dir = args.out + "/worlds"; profile = args.out + "/profile.cfg"; args.loop = "1"; var host: bool = args.role == "host"; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s: %s" % ["pass" if yes else "FAIL", args.role, what]); bad[0] += 0 if yes else 1
	menu("user://settings_test_%s.cfg" % args.role); begin(); snap = true; _orbit(); var w: Viewport = vp; for u in [bar, title, title.company, cargo, opt]: u.reparent(world); if u != title.company and u != cargo: u._build()
	title.open(true); for u in [bar, title]: u._build()
	var turn := func() -> void: var a := Time.get_ticks_usec(); await get_tree().process_frame; Engine.max_fps = 60; play(clampf((Time.get_ticks_usec() - a) / 1e6, 0.004, 0.1)); Engine.max_fps = 60
	var secs := func(t: float) -> void: var e := Time.get_ticks_msec() + int(t * 1000); while Time.get_ticks_msec() < e: await turn.call()
	var until := func(what: String, yes: Callable, t: float) -> void:
		var e := Time.get_ticks_msec() + int(t * 1000); while not yes.call() and Time.get_ticks_msec() < e: await turn.call()
		ok.call(what, yes.call())
	var shot := func(n: String) -> void:
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/%s.png" % [args.out, n])
	var press := func(at: Node, t: String) -> bool:
		for b in at.find_children("*", "Button", true, false):
			if not b.text.to_lower().begins_with(t.to_lower()) or b.disabled or not b.is_visible_in_tree(): continue
			var p: Vector2 = b.get_global_rect().get_center(); for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
			await secs.call(0.15); return true
		print("PLANET no button ", t); return false
	var land_ := func(j: int) -> void: var b: Button = title.company.find_children("*", "GridContainer", true, false)[0].get_child(j); var p: Vector2 = b.get_global_rect().get_center(); for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var note := func() -> String: return realm.word().get("text", "")
	var solo := FileAccess.get_md5(save_file); var n0: int = sim.houses.size(); var c: Together = title.company; while not globe.ready or globe.sites[1].state == 0: await get_tree().process_frame
	await secs.call(1.0); await press.call(title, "Play together"); ok.call("the start menu has Play together", c.visible); c._keep_name("Ada" if host else "Ben"); await shot.call("a_door")
	if args.has("again"): # the host closes the world, carries it on, and the guest finds their city again
		if host:
			await press.call(c, "Open a new world"); await secs.call(0.2); land_.call(2); await secs.call(0.2); await press.call(c, "Open the world"); await until.call("Ben settles", func() -> bool: return realm.shared and not title.on and realm.rules.cities[3].who == 1, 40.0)
			sim.order({do = "road", kind = 1, who = 0, a = Vector2i(224, 262), b = Vector2i(260, 262)}); sim.order({do = "zone", who = 0, kind = Sim.HOUSING, area = Rect2i(226, 264, 30, 14)}); realm.set_pace(3); await secs.call(8.0); var built: int = sim.houses.size(); await shot.call("n_crossing"); key.call(KEY_ESCAPE); await secs.call(0.2); await press.call(opt, "Leave this world"); await secs.call(1.0); ok.call("the host is back at the start menu", title.on and not realm.shared)
			await press.call(title, "Play together"); await shot.call("o_carry"); await press.call(c, "Ada's world"); await secs.call(0.2); await press.call(c, "Open the world"); await until.call("the same world opens again", func() -> bool: return realm.shared and not title.on, 15.0); await secs.call(1.0); ok.call("with what was built (%d, was %d)" % [sim.houses.size(), built], sim.houses.size() >= built and globe.cur == 2); await until.call("Ben is back", func() -> bool: return realm.here.size() == 2, 30.0); await secs.call(4.0)
		else:
			await press.call(c, "Join a friend"); await secs.call(4.0); c._reach("127.0.0.1", int(args.port)); await until.call("let in", func() -> bool: return c.page == "land", 20.0); land_.call(3); await secs.call(0.2); await press.call(c, "Land here"); await until.call("landed", func() -> bool: return realm.shared and not title.on, 20.0); await secs.call(1.0); sim.money += 9000.0; sim.order({do = "road", kind = 1, who = 0, a = Vector2i(224, 262), b = Vector2i(270, 262)}); sim.order({do = "zone", who = 0, kind = Sim.HOUSING, area = Rect2i(226, 264, 40, 14)}); await secs.call(3.0); await shot.call("n_rim"); var n1: int = sim.houses.size()
			await until.call("the host closes, and the menu says so", func() -> bool: return title.on and c.visible and c.said.begins_with("The host has closed"), 30.0); await shot.call("o_closed"); ok.call("the city played alone stands behind it", not realm.shared and sim.houses.size() == n0); await secs.call(6.0); await press.call(c, "Join a friend"); c._reach("127.0.0.1", int(args.port)); await until.call("back in the world at once", func() -> bool: return realm.shared and not title.on, 20.0); await secs.call(1.0); ok.call("in the city of before (%d buildings, was %d)" % [sim.houses.size(), n1], globe.cur == 3 and sim.houses.size() >= n1 and sim.gift.air == 1.6); leave_world(); await secs.call(0.5)
	elif host:
		await press.call(c, "Open a new world"); await secs.call(0.3); land_.call(0); await secs.call(0.3); await shot.call("b_open"); await press.call(c, "Open the world"); await until.call("the world opens", func() -> bool: return realm.shared and not title.on, 15.0); await secs.call(1.5)
		ok.call("a camp of its own, %d people" % sim.people, sim.people == 16 and globe.cur == 0 and bar.visible); await shot.call("c_camp"); await until.call("Ben comes and settles", func() -> bool: return realm.rules.cities[1].who == 1, 40.0); await secs.call(1.0); print("PLANET ", note.call()); await shot.call("d_joined")
		realm.set_pace(3); sim.order({do = "road", kind = 1, who = 0, a = Vector2i(224, 262), b = Vector2i(260, 262)}); sim.order({do = "zone", who = 0, kind = Sim.HOUSING, area = Rect2i(226, 264, 30, 14)}); globe.toggle(); await secs.call(6.0); await shot.call("e_planet"); await until.call("the planet shows Ben's city growing", func() -> bool: return realm.sum(1).get("people", 0) > 16, 20.0)
		globe.go(1); await until.call("a visit to it", func() -> bool: return globe.cur == 1 and bar.guest and not globe.on, 20.0); await secs.call(3.0); await shot.call("f_visit"); ok.call("nothing can be built there", order({do = "road", kind = 1, who = 0, a = Vector2i(200, 200), b = Vector2i(220, 200)}) == 0); key.call(KEY_R); ok.call("and its tools stay away", bar.tool == ""); var seen: int = sim.houses.size(); await secs.call(4.0); ok.call("it keeps in step (%d then %d buildings)" % [seen, sim.houses.size()], realm.follows[1].fresh)
		await press.call(bar, "Send something"); ok.call("the button opens Cargo, set to Ben", cargo.visible and cargo.to == 1); cargo._change("money", 3); await secs.call(0.4); await shot.call("g_cargo"); var purse: float = realm.sims[0].money; await press.call(cargo, "Send it"); ok.call("300 money leave", realm.rules.ship_of(0).busy and realm.rules.ship_of(0).load.money == 300 and realm.sims[0].money < purse - 200.0); cargo.shut(); globe.go(0); await until.call("home again", func() -> bool: return globe.cur == 0 and not bar.guest and not globe.on, 20.0); await secs.call(1.0); await shot.call("h_home")
		await until.call("Ben asks for water", func() -> bool: return note.call().begins_with("Ben asks"), 45.0); await secs.call(0.5); await shot.call("i_asked"); globe.follow(1); await secs.call(5.0); await shot.call("j_ship"); await until.call("Ben leaves", func() -> bool: return note.call().begins_with("Ben has left"), 60.0); globe.out(); await secs.call(5.0); await shot.call("k_away"); save_city(); ok.call("the world is on disk", worlds().size() == 1 and worlds()[0].players == ["Ada", "Ben"])
	else:
		await press.call(c, "Join a friend"); await shot.call("b_join"); await secs.call(6.0); c._reach("127.0.0.1", int(args.port)); await until.call("the host lets Ben in", func() -> bool: return c.page == "land", 20.0); await secs.call(0.3); land_.call(1); await secs.call(0.3); await shot.call("c_land"); await press.call(c, "Land here"); await until.call("the camp lands", func() -> bool: return realm.shared and not title.on, 20.0); await secs.call(1.5)
		ok.call("on the Red Basin, %d people" % sim.people, globe.cur == 1 and sim.people >= 16 and sim.people < 30 and sim.gift.spice == 1.5 and bar.visible and not bar.guest); await shot.call("d_camp"); sim.money += 20000.0; sim.order({do = "road", kind = 1, who = 0, a = Vector2i(224, 262), b = Vector2i(270, 262)}); sim.order({do = "zone", who = 0, kind = Sim.HOUSING, area = Rect2i(226, 264, 40, 14)}); sim.order({do = "zone", who = 0, kind = Sim.INDUSTRY, area = Rect2i(226, 248, 40, 12)}); await until.call("it grows (%d)" % sim.houses.size(), func() -> bool: return sim.houses.size() > 8, 30.0)
		await until.call("Ada's freighter brings money", func() -> bool: return note.call().contains("brought 300 money"), 60.0); await shot.call("e_got"); realm.ask(0, 1, {water = 50}); await secs.call(8.0); var n: int = realm.sims[1].houses.size(); key.call(KEY_ESCAPE); await secs.call(0.3); await shot.call("f_menu"); await press.call(opt, "Leave this world"); await secs.call(1.0); ok.call("leaving leads to the start menu, with the old city behind (%d buildings, %d built there)" % [sim.houses.size(), n], title.on and not realm.shared and sim.houses.size() == n0 and globe.cur == 0); await shot.call("g_left")
	if host: leave_world(); await secs.call(1.0); ok.call("back to the start menu and the city of before", title.on and not realm.shared and sim.houses.size() == n0)
	ok.call("the city played alone was never written to", FileAccess.get_md5(save_file) == solo); print("COOP %s OK" % args.role if bad[0] == 0 else "COOP %s: %d FAILED" % [args.role, bad[0]]); farewell(); get_tree().quit()
## Every freighter way, both directions, a sixtieth of a second at a time: never a jump, never through the land:  bench=flight save=COPY
## Pictures of the sky over a copy of a save:  bench=sky save=... out=... see=NAME:hour:weather[:yaw_pitch_dist_x_z],...   weather: calm, dry, storm+N (N steps from its start), well, cistern
func _sky_pics() -> void:
	menu("user://settings_test6.cfg"); begin(); while not globe.ready: await get_tree().process_frame
	title.on = false; title.visible = false; bar.visible = true; var w: Viewport = bar.get_viewport(); if args.has("hud"): get_window().size = Vector2i(1600, 900)
	if hud: hud.visible = false
	for q in args.see.split(","):
		var b: PackedStringArray = q.split(":"); realm.sky = float(b[1]); sim.dry_at = 1 << 40; sim.storm_at = 1 << 40; sim.speed = 0; storm_last = -200000.0
		if b[2] == "dry": sim.dry_at = sim.tick - 200; sim.dry_long = 900
		if b[2].begins_with("storm"): sim.storm_at = sim.tick - int(b[2].substr(5)); sim.storm_long = 480
		if bar.tool != "": bar.hold(bar.tool)
		if b[2] == "well": bar.hold("airwell")
		elif b[2] == "cistern": bar.hold("cistern")
		if b.size() > 3: var v := b[3].split_floats("_"); to = {yaw = v[0], pitch = v[1], dist = v[2], focus = Vector3(v[3], 0, v[4])}
		sim._pulse(); storm_now = 0.0; wind_now = 0.0; arrive(); heaven(20.0); let_sky(); for i in 50: snap = i < 3; live_frame(0.016); _orbit(); await get_tree().process_frame
		await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("%s/%s.png" % [args.out, b[0]]); if args.has("hud"): w.get_texture().get_image().save_png("%s/%s_hud.png" % [args.out, b[0]])
		print("PIC %s sun %.2f %s" % [b[0], sun.light_energy, preset])
	get_tree().quit()
## The sky while it runs, at full speed of a day in `mins` minutes, over a copy of a save:  bench=skyrun save=... [mins=1] [from=0.1] [secs=40] [wx=storm|dry]
## Watches frame times, that the light never jumps, that the stored shade keeps up with the sun, and that the sky is saved.
func _sky_run() -> void:
	menu("user://settings_test6.cfg"); begin(); while not globe.ready: await get_tree().process_frame
	title.on = false; title.visible = false; bar.visible = true; arrive(); realm.long = float(args.get("mins", "1")); realm.sky = float(args.get("from", "0.1")); order({do = "speed", who = realm.me, to = 1}); sim.speed = 1; sim.dry_at = 1 << 40; sim.storm_at = 1 << 40
	if args.get("wx", "") == "storm": sim.storm_at = sim.tick + 60; sim.storm_long = 480
	elif args.get("wx", "") == "dry": sim.dry_at = sim.tick + 10; sim.dry_long = 900
	let_sky(); if args.has("cam"): var v: PackedFloat64Array = args.cam.split_floats("_"); to = {yaw = v[0], pitch = v[1], dist = v[2], focus = Vector3(v[3], 0, v[4])}; arrive()
	for i in 90: live_frame(0.016); snap = true; _orbit(); await get_tree().process_frame
	var ms := []; var step := 0.0; var worst := 0.0; var flips := 0; var last := sun_dir; var side := sunmap.shown; var t0 := Time.get_ticks_usec(); var t := t0; var at := realm.sky; var e0 := sun.light_energy; var jump := 0.0; var dt_ := 0.016; var halves := [[], []]
	var unseen := 0
	while t - t0 < float(args.get("secs", "40")) * 1e6:
		var on := int((t - t0) / 1e6) % 2 == 0; var ab: String = args.get("ab", "") # turn one thing on and off every second: heat then weighs on both alike
		if ab == "shade" and not on: sunmap.next = -1; sunmap.dirty = false; sunmap.done = sun_in(0.0)
		if ab == "dust": for q in dusts: q.visible = on
		if ab == "soft": sun.shadow_blur = 0.8 if on else 0.35
		live_frame(dt_); if ab == "sky" and not on: storm_is.y = 0.0; RenderingServer.global_shader_parameter_set("storm", Vector4(-100000, 0, 430, -200000)); RenderingServer.global_shader_parameter_set("gust", Vector4.ZERO)
		if not DisplayServer.window_can_draw(): unseen += 1
		_orbit(); await get_tree().process_frame; var n := Time.get_ticks_usec(); ms.append((n - t) / 1000.0); if fmod((t - t0) / 1e6, 1.0) > 0.15: halves[int(on)].append((n - t) / 1000.0)
		dt_ = minf((n - t) / 1e6, 0.1); t = n
		var turn := rad_to_deg(last.angle_to(sun_dir)); if sun.light_energy > 0.002 and e0 > 0.002: step = maxf(step, turn); worst = maxf(worst, rad_to_deg(sunmap.done.angle_to(sun_dir)))
		jump = maxf(jump, absf(sun.light_energy - e0)); e0 = sun.light_energy; last = sun_dir; if sunmap.shown != side: side = sunmap.shown; flips += 1
	if unseen: print("SKYRUN INVALID: the window was covered for %d of %d frames, so nothing was drawn" % [unseen, ms.size()])
	ms.sort(); var sum := 0.0; for x in ms: sum += x
	if args.has("ab"): for q in 2: halves[q].sort(); print("SKYRUN %s %s: middle frame %.2f ms, average %.2f" % [args.ab, ["off", "on "][q], halves[q][halves[q].size() / 2], halves[q].reduce(func(x, y): return x + y) / halves[q].size()])
	print("SKYRUN %s from %.2f to %.2f: avg %.1f ms, p95 %.1f, p99 %.1f, max %.1f; sun step max %.2f deg, stored shade off by max %.2f deg, light step max %.3f, %d new shade maps, storm %.2f wind %.2f, res scale %.2f" % [args.get("wx", "calm"), at, realm.sky, sum / ms.size(), ms[int(ms.size() * 0.95)], ms[int(ms.size() * 0.99)], ms[-1], step, worst, jump, flips, storm_now, wind_now, vp.scaling_3d_scale])
	var h := realm.sky; save_city(); var s := load_city(); print("SKYRUN saved sky %s" % ["OK" if absf(s.get("sky", -1.0) - h) < 0.002 else "FAIL %s" % s.get("sky")]); get_tree().quit()
## Do shadows glide as the sun moves?  bench=glide save=copy.save out=DIR at=0.35,0.70 dist=250,900
## Holds the camera for eight seconds of play. Each picture is one line of the screen, a row per frame: a smooth shadow draws a clean slant, a jerky one a staircase.
## "to and fro": how much more the picture changes than it had to (1.0 = every spot goes straight from light to shade). "beat": largest change in one frame against the average.
func _glide_run() -> void:
	menu("user://settings_test6.cfg"); begin(); while not globe.ready: await get_tree().process_frame
	title.on = false; title.visible = false; bar.visible = false; if hud: hud.visible = false
	sim.dry_at = 1 << 40; sim.storm_at = 1 << 40; order({do = "speed", who = realm.me, to = 0}); let_sky(); for q in dusts: q.visible = false
	RenderingServer.global_shader_parameter_set("film", Vector4(0, 1, 1, 0)); for q in folk_node.values(): if q is Node3D: q.visible = false
	for h in args.get("at", "0.35,0.70").split_floats(","):
		for far in args.get("dist", "250,900").split_floats(","):
			realm.sky = h; let_sky(); to = {yaw = 0.35, pitch = float(args.get("tilt", "0.8")), dist = far, focus = Vector3(float(args.get("fx", "0")), 0, float(args.get("fz", "40")))}; arrive()
			for i in 30: snap = true; live_frame(0.0001); _orbit(); await get_tree().process_frame # the colour grade settles first
			snap = false; var n := 240; var rows: Image; var first := PackedByteArray(); var last := PackedByteArray(); var sum := PackedInt32Array(); var steps := []; var w := 0
			for i in n:
				realm.sky += 1.0 / 30.0 / (realm.long * 60.0); live_frame(1.0 / 30.0); _orbit(); await RenderingServer.frame_post_draw
				var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_L8); w = im.get_width(); var y := im.get_height() / 2
				if rows == null: rows = Image.create_empty(w, n, false, Image.FORMAT_L8)
				rows.blit_rect(im, Rect2i(0, y, w, 1), Vector2i(0, i)); if i == 120 or i == 0: im.save_png("%s/view_%.2f_%d_%d.png" % [args.out, h, far, i])
				var now := PackedByteArray(); for k in 6: now.append_array(im.get_region(Rect2i(0, y - 150 + k * 60, w, 1)).get_data())
				if i == 0: first = now; sum.resize(now.size())
				else:
					var s := 0; for q in now.size(): var a := absi(now[q] - last[q]); sum[q] += a; s += a
					steps.append(s / float(now.size()))
				last = now; await get_tree().process_frame
			var went := 0.0; var had := 0.0; for q in sum.size(): went += sum[q]; had += absi(last[q] - first[q])
			var avg := 0.0; for s in steps: avg += s / steps.size()
			rows.save_png("%s/rows_%.2f_%d.png" % [args.out, h, far]); print("GLIDE at %.2f from %d m: to and fro %.2f, a frame changes %.3f on average, beat %.1f, store %.2f" % [h, far, went / maxf(had, 1.0), avg, steps.max() / maxf(avg, 0.0001), store]); print("GLIDE near %.0f, layers end %.0f %.0f, desert %.0f" % [cam.near, sun.directional_shadow_split_1 * sun.directional_shadow_max_distance, sun.directional_shadow_max_distance, desert.nearest(cam)])
	get_tree().quit()
## Zooming out as fast as a hand can, and back: is every frame filled with land?  bench=rush save=copy.save out=DIR
## Compares how much of each frame is near white with how much there is once everything has settled at that distance.
func _rush() -> void:
	menu("user://settings_test6.cfg"); begin(); while not globe.ready: await get_tree().process_frame
	title.on = false; title.visible = false; bar.visible = false; if hud: hud.visible = false
	var worst := 0.0; var bad := 0; var n := 0; var log_ := []
	for h in [0.5, 0.9]:
		for tilt in [0.30, 0.75, 1.3]:
			for goal in ([6000.0, 30000.0, 900000.0] if args.get("every", "0") == "0" else [30000.0]):
				realm.sky = h; let_sky(); globe.on = false; to = {yaw = 0.35, pitch = tilt, dist = 700.0, focus = Vector3(0, 0, 40)}; arrive(); globe.bend = 0.0
				for i in 6: snap = true; live_frame(0.016); _orbit(); await get_tree().process_frame
				snap = false; var steps := ceili(log(goal / 700.0) / log(1.11)); var i := 0
				while i < (110 if args.get("every", "0") == "0" else 60): # four clicks of the wheel a frame, as a quick spin or a trackpad sends them
					for q in 4: if steps > 0: steps -= 1; zoom(1.11)
					play(0.0167); await RenderingServer.frame_post_draw; await get_tree().process_frame; i += 1; if i % 2 and args.get("every", "0") == "0": continue
					var im := vp.get_texture().get_image(); im.resize(96, 54, Image.INTERPOLATE_BILINEAR); var w := 0; for y in 54: for x in 96: if x > 0 and im.get_pixel(x, y).get_luminance() > (0.80 if h < 0.8 else 0.35) and absf(im.get_pixel(x, y).get_luminance() - im.get_pixel(x - 1, y).get_luminance()) < 0.004: w += 1
					var part := w / 5184.0; n += 1; log_.append([part, "%.1f_%.2f_%d_f%03d dist %.0f bend %.2f on %s" % [h, tilt, goal, i, dist, globe.bend, globe.on]])
					if part > 0.12: bad += 1; if bad < 12 or bad % 3 == 1 and bad < 60: vp.get_texture().get_image().save_png("%s/w%02d_%.1f_%.2f_%d_f%03d.png" % [args.out, bad, h, tilt, goal, i])
					worst = maxf(worst, part)
	log_.sort_custom(func(a, b): return a[0] > b[0]); for q in log_.slice(0, 14): print("RUSH %.0f%% white  %s" % [q[0] * 100.0, q[1]])
	print("RUSH %d frames, %d with more than 12%% white, worst %.0f%%" % [n, bad, worst * 100.0]); get_tree().quit()
func _flight_check() -> void:
	menu("user://settings_test6.cfg"); begin(); while not globe.ready: await get_tree().process_frame
	var bad := 0; for j in [1, 2, 3]: if globe.rules.cities[j].who < 0: globe.rules.claim(j, 0, "City %d" % j)
	var t0 := Time.get_ticks_msec(); for i in 4: for j in 4: if i != j: globe._way(globe.rules.ship_of(i).merged({b = j, busy = true, a = i, home = i}, true))
	while globe.ways.size() < 12 or globe.ways.values().any(func(w): return w.is_empty()): await get_tree().process_frame
	print("PLANET 12 ways worked out in %d ms" % (Time.get_ticks_msec() - t0))
	for i in 4: for j in 4:
		if i == j: continue
		for back in 2:
			var s: Dictionary = globe.rules.ship_of(i).duplicate(); s.busy = true; s.back = back == 1; s.a = j if back else i; s.b = i if back else j; var end: float = globe.rules.whole(s); var h0 := 0.0; var v0 := 0.0; var worst := 0.0; var fast := 0.0; var low := 1e9; var hop := 0.0; var d0 := Vector3.ZERO; var g0 := 0.0; var when := 0.0; var most := 0.0; var spin := 0.0; var way := Vector3.ZERO
			var n := 0; var t := 0.0
			while t < end:
				s.t = t; realm.left = 0.0; var p: Array = globe.ship_at(s); var v: float = (p[1] - h0) * 6.0 if n > 0 else 0.0; var g := Planet.apart(d0, p[0]) if n > 0 else 0.0
				if n > 1: worst = maxf(worst, absf(v - v0)); hop = maxf(hop, absf(g - g0)); fast = maxf(fast, absf(v)); most = maxf(most, absf(p[4]))
				if t > Planet.LOAD and t < end - Planet.RISE and n % 3 == 0: var c: float = p[1] - globe.ground(p[0]); if c < low: low = c; when = t
				if n > 0: spin = maxf(spin, way.angle_to(p[2]))
				way = p[2]; h0 = p[1]; v0 = v; d0 = p[0]; g0 = g; n += 1; t += 10.0 / 60.0
			# v is metres a step's sixth, times six: metres a step. A change of 1 m a step between two frames would already show.
			var fine := worst < 0.12 and hop < 0.12 and low > 60.0 and spin < 0.03; bad += 0 if fine else 1
			print("  %s  %d to %d%s: climbs at most %.0f m/s, its climb changes by at most %.3f m/s a frame, nearest to the ground %.0f m (step %.0f), steepest %.2f, turns at most %.3f a frame" % ["pass" if fine else "FAIL", i, j, " (home)" if back else "", fast * 10.0, worst * 10.0, low, when, most, spin])
	print("PLANET FLIGHT OK" if bad == 0 else "PLANET FLIGHT: %d FAILED" % bad); get_tree().quit()
## A journey: out to the globe with the wheel, down to the second city, along with the ship, and home. Every frame the camera must move smoothly:  shot=1 globe=trip
func _trip() -> void:
	var eye0 := Vector3.ZERO; var way0 := Quaternion.IDENTITY; var step0 := Vector3.ZERO; var worst := {}; var slow := {}; var log_ := []; var n := 0; var legs := ["out", "globe", "second", "stay", "back", "ship", "letgo", "home", "settle"]; arrive(); snap = false; var bad := 0
	var held := []
	for leg in legs:
		var frames: int = {out = 420, globe = 150, second = 420, stay = 90, back = 330, ship = 420, letgo = 60, home = 400, settle = 60}[leg]; worst[leg] = [0.0, 0.0, 0.0, 0]; slow[leg] = 0.0
		if leg == "second": globe.go(1)
		elif leg == "back": globe.toggle(); globe.toggle(); globe.out()
		elif leg == "ship": globe.follow(1)
		elif leg == "home": globe.go(0)
		for i in frames:
			if leg == "out" and i % 6 == 0 and i < 360: zoom(1.12)
			if leg == "globe": globe.grab(Vector2(9, 2))
			if leg == "stay" and i == 20: zoom(0.6)
			if leg == "letgo": globe.pan(Vector2(0.4, 0.3), 1.0 / 60.0)
			var a := Time.get_ticks_usec(); var step_ := randf_range(0.008, 0.034) if leg == "ship" and i > 200 else 1.0 / 60.0; live_frame(step_); snap = false; if not globe.on: glide(step_)
			if leg == "ship" and i == 200: print("PLANET approach: worst jerk %.4f at frame %d (%.0f m)" % [worst[leg][0], worst[leg][3], worst[leg][2]])
			if leg == "ship" and globe.watch and i > 200: # where the ship is on the screen, with uneven frames; and how it goes up and down
				var u: Dictionary = globe.hull[1]; var q: Vector3 = cam.global_transform.affine_inverse() * globe.to_world(u.dir, u.high); if held.size(): held[1] = maxf(held[1], (q - held[0]).length()); held[2] = minf(held[2], u.high - globe.ground(u.dir)); held[0] = q
				else: held = [q, 0.0, 1e9]
			var cost := (Time.get_ticks_usec() - a) / 1000.0; n += 1; if cost > slow[leg]: slow[leg] = cost
			var e: Vector3 = globe.eye() if globe.on else globe.rules.cities[globe.cur].f * Vector3(cam.position.x, cam.position.y + Planet.R, cam.position.z); var w := Quaternion(((globe.F if globe.on else globe.rules.cities[globe.cur].f) * cam.global_basis).orthonormalized()); var st := e - eye0
			if n > 3: # jerk in the camera's place, as a share of its distance; and how far it turned; both would be seen as a jump
				var j := (st - step0).length() / dist; var t := w.angle_to(way0); if j > worst[leg][0]: worst[leg][0] = j; worst[leg][3] = i; worst[leg][2] = dist
				worst[leg][1] = maxf(worst[leg][1], t)
			eye0 = e; way0 = w; step0 = st
			if i % 3 == 0: await RenderingServer.frame_post_draw
			if args.has("film") and i % int(args.film) == 0: var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(960, 540, Image.INTERPOLATE_BILINEAR); im.save_jpg("%s/%s_%03d.jpg" % [args.get("out", "/tmp"), leg.replace(" ", ""), i])
		print("PLANET %s: worst jerk %.4f at frame %d (%.0f m), most turn %.4f, slowest frame %.0f ms, ends %.0f m, planet %s, city %d" % [leg, worst[leg][0], worst[leg][3], worst[leg][2], worst[leg][1], slow[leg], dist, globe.on, globe.cur])
	print("PLANET the followed ship moves at most %.2f m a frame against the camera, nearest to the ground %.0f m" % [held[1], held[2]]); get_tree().quit()
## Pictures of the planet:  shot=1 globe=city_x_z_yaw_pitch_dist[:light],...   city -1 follows the ship
func _planet_pics() -> void:
	add_planet(); if globe.rules.cities[1].who < 0: globe.rules.claim(1, 0, "Second"); globe.need(1)
	var t0 := Time.get_ticks_msec(); while not globe.ready or globe.sites[1].state == 0: await get_tree().process_frame
	print("PLANET read in %d ms, video memory %d MB" % [Time.get_ticks_msec() - t0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]); sim.speed = 1; sim.money += 100.0; realm.send(0, int(args.get("dest", "1")), {money = 100}); globe.rules.ships[0].t = float(args.get("at", "900"))
	if args.has("bake"): # grow the second city and keep it, with a picture of its roofs:  shot=1 globe=1_0_60_0.35_0.6_900 bake=9000
		var s2 := Sim.like(globe.sites[1].blank); s2.start_camp(); s2.stage = int(args.get("rank", "4")); Town.climbing = false; Town.plan(s2); Town.grow(s2, int(args.bake)); s2.added.clear(); s2.removed.clear(); s2.speed = 1; realm.sims[1] = s2
		var f := FileAccess.open_compressed("res://assets/s2.city", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_var(s2.save()); f.close(); print("PLANET second city: %d people, %d buildings, money %d, stage %s" % [s2.people, s2.houses.size(), s2.money, s2.rank().name])
	if args.has("bar"): opt = Settings.new("user://settings_test.cfg"); world.add_child(opt); bar = Builder.new(self); world.add_child(bar)
	if args.globe == "trip": _trip(); return
	for s in args.globe.split(","):
		var b: PackedStringArray = s.split(":"); var q := b[0].split_floats("_"); apply_preset(b[1] if b.size() > 1 else "day"); var j := int(q[0]); to = {yaw = q[3], pitch = q[4], dist = q[5], focus = Vector3(q[1], 0, q[2])}; globe.watch = 0
		if q[5] <= 2400.0 and j == globe.cur and absf(q[1]) <= 900.0 and absf(q[2]) <= 1420.0: globe.on = false; globe.F = globe.rules.cities[j].f; globe.bound = true; arrive()
		else: globe.on = true; if bar: bar.wide(true)
		if globe.on: if j < 0: globe.watch = 1
		if globe.on: globe.GT = Planet.at(globe.rules.cities[maxi(j, 0)].f, q[1], q[2]); globe.G = globe.GT; if j < 0: globe.GT = globe._carry(globe.GT, globe.ship_at(globe.rules.ships[0])[0]); globe.G = globe.GT
		for i in 40: snap = i < 30; to.dist = q[5]; live_frame(1.0 / 60.0); if not globe.on: _orbit()
		for i in 40: live_frame(1.0 / 60.0); if not globe.on: _orbit()
		for i in 14: await RenderingServer.frame_post_draw
		if args.has("clock"): # what a frame costs here at 4K, the view turning all the while
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0; var gpu := []; var work := []; var was := Time.get_ticks_usec()
			for i in 130:
				var a := Time.get_ticks_usec(); if globe.on: globe.grab(Vector2(1.5, 0.5)); to.yaw += 0.002
				live_frame(1.0 / 60.0); if not globe.on: glide(1.0 / 60.0)
				work.append((Time.get_ticks_usec() - a) / 1000.0); await RenderingServer.frame_post_draw; var now := Time.get_ticks_usec(); if i > 9: gpu.append((now - was) / 1000.0)
				was = now
			gpu.sort(); work.sort(); print("PLANET TIME %s: whole frame median %.2f ms, worst %.2f | script median %.2f, worst %.2f" % [s, gpu[60], gpu[-1], work[65], work[-1]])
		print("PIC %s dist %.0f tiles %d alt %.0f near %.0f far %.0f bound %s land %s cur %d" % [s, dist, globe.used, globe.eye().length() - Planet.R, cam.near, cam.far, globe.bound, land.visible, globe.cur])
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/%s.png" % [args.get("out", "/tmp"), s.replace(":", "_")])
	if args.has("bake"): globe._portrait(); var f := FileAccess.open_compressed("res://assets/s2town.z", FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD); f.store_buffer(globe.town_pics[1].get_data().slice(0, 512 * 512 * 2)); f.close(); print("PLANET roofs kept, highest %.0f m" % globe.town_pics[1].get_pixel(256, 256).r)
	get_tree().quit()
func _shots() -> void:
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	if args.has("stage"): _stage(args.stage)
	if args.has("zoo"): staged = desert.zoo()
	for s in args.shot.split(","):
		var b: PackedStringArray = s.split(":")
		if b[0].begins_with("@"): var q := b[0].substr(1).split_floats("_"); _pose(q[0], q[1], q[2], Vector3(q[3], 0, q[4]) if q.size() > 4 else staged); _orbit()
		else: view(b[0])
		if args.has("near"): cam.near = float(args.near)
		if args.has("smax"): sun.directional_shadow_max_distance = float(args.smax)
		if args.has("split"): sun.directional_shadow_split_1 = float(args.split)
		print("SHOT %s near %.0f max %.0f split %.2f" % [s, cam.near, sun.directional_shadow_max_distance, sun.directional_shadow_split_1])
		apply_preset(b[1] if b.size() > 1 else args.get("time", "day"))
		if args.has("size"): Ui.grow = float(args.size)
		if args.has("bar") and bar == null: opt = Settings.new("user://settings_test.cfg"); world.add_child(opt); bar = Builder.new(self); world.add_child(bar); bar.hold("" if args.bar == "works" else args.bar); bar.set_process(false); bar.chosen = sim.yards[0] if args.bar == "works" and sim.yards.size() else 0; bar._process(0.0) if args.bar in ["", "works"] else null
		if args.has("miles") and bar: bar.miles.open(args.miles)
		if args.has("title"): # the start menu, over whatever city the picture shows
			if args.has("size"): Ui.grow = float(args.size)
			if opt == null: opt = Settings.new("user://settings_test.cfg"); world.add_child(opt); bar = Builder.new(self); world.add_child(bar)
			saved = args.title != "new"; hud = Label.new(); title = Title.new(self); world.add_child(title); title.open(true)
			if args.has("vy"): yaw = float(args.vy); pitch = float(args.get("vp", "0.17")); _orbit()
		if args.has("menu") and opt == null: opt = Settings.new("user://settings_test.cfg"); world.add_child(opt); opt.open(true)
		if args.has("rise"): sim.speed = 3; for i in int(args.rise): live_frame(1.0 / 60); await get_tree().process_frame
		if args.has("plan"): # the planning view, with a street being drawn
			for m in soil: m.set_shader_parameter("show_plan", 1.0); m.set_shader_parameter("land_end", sim.rank().land); m.set_shader_parameter("pv_a", Vector4(196, 220, 219, 222)); m.set_shader_parameter("pv_col", Vector4(0.9, 0.8, 0.6, 1.0))
		for i in 60 if fine and fine.on else 14:
			await RenderingServer.frame_post_draw; if fine: fine.frame(true)
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.save_png("%s/%s.png" % [args.get("out", "/tmp"), args.get("name", s.replace(":", "_"))])
	get_tree().quit()
## Turn one thing off at a time and time the same view.
func _ablate() -> void:
	var only: PackedStringArray = args.get("only", "").split(",", false)
	view(args.get("views", "play"))
	if args.has("pose"): var q: PackedStringArray = args.pose.split("_"); _pose(float(q[0]), float(q[1]), float(q[2]), Vector3(-16, 0, 33))
	vp.scaling_3d_scale = float(args.get("scale", "0.667"))
	var groups := {"ground": [], "city": [], "dust": [], "people": [], "palms": [], "near": [], "casts": []}
	for n in world.get_children():
		if n is MultiMeshInstance3D:
			var g := "dust" if n.material_override == dust_mat else "city" if n in lod_nodes else "casts" if n in casts else "people"; groups[g].append(n)
			if g == "city" and n.visibility_range_begin == 0.0 and n.cast_shadow != 3: groups.near.append(n)
		elif n is MeshInstance3D: groups["ground" if n.mesh.get_aabb().size.x > 200 else "palms"].append(n)
	var flat := ShaderMaterial.new(); flat.shader = Shader.new(); flat.shader.code = "shader_type spatial; render_mode ambient_light_disabled, specular_disabled; void fragment(){ ALBEDO = vec3(0.5); EMISSION = vec3(0.05); }"
	var hide := func(g: String): return func(on): for n in groups[g]: n.visible = on
	var stone: Material = lod_nodes[0].material_override; var soil := {}; for n in groups.ground: soil[n] = n.material_override
	var alt := func(x: String, y: String): # the stone shader with one part taken out
		var m := stone.duplicate() as ShaderMaterial; m.shader = Shader.new(); m.shader.code = FileAccess.get_file_as_string("res://shaders/stone.gdshader").replace('#include "arrakis.gdshaderinc"', FileAccess.get_file_as_string("res://shaders/arrakis.gdshaderinc")).replace(x, y); return func(on): for n in groups.city: n.material_override = stone if on else m
	var far0 := sun.directional_shadow_max_distance
	var tests := {"all on": [], "no shadows": [func(on): sun.shadow_enabled = on], "no glow": [func(on): env.glow_enabled = on], "no grade": [func(on): env.adjustment_enabled = on], "no city": [hide.call("city")], "no close models": [hide.call("near")], "no ground": [hide.call("ground")], "no people": [hide.call("people")], "no palms": [hide.call("palms")], "no dust": [hide.call("dust")],
		"flat stone": [func(on): for n in groups.city: n.material_override = stone if on else flat], "flat ground": [func(on): for n in groups.ground: n.material_override = soil[n] if on else flat],
		"s:no aniso": [alt.call("_anisotropic", "")], "s:no stains": [alt.call("texture(noise_tex, vec2(uv.x * 0.9, uv.y * 0.07)).a", "0.5")], "s:no m2": [alt.call("texture(noise_tex, wp.xz / 53.0 + wp.y / 47.0)", "vec4(0.5)")], "s:no shade": [alt.call("city_shade3(wp, n)", "vec3(1.0, 0.0, 9.0)")], "s:no finish": [alt.call("finish(SCREEN_UV, TIME, VIEWPORT_SIZE.x / VIEWPORT_SIZE.y)", "1.0")], "s:no haze": [alt.call("haze(wp, CAMERA_POSITION_WORLD)", "vec4(0.0)")], "s:no holes": [alt.call("COLOR.b > 0.01", "false")], "s:no wall tex": [alt.call("texture(wall_tex, vec3(uv, kind < 0.42 ? 0.0 : 1.0))", "vec4(0.5)")],
		"ground casts none": [func(on): for n in groups.ground: if n.cast_shadow == 3: n.visible = on], "harder shadows": [func(on): RenderingServer.directional_soft_shadow_filter_set_quality(2 if on else 1)],
		"shadow map 2048": [func(on): RenderingServer.directional_shadow_atlas_set_size(4096 if on else 2048, true)], "simple city": [func(on): set_lod(1.0 if on else 0.3)], "simpler city": [func(on): set_lod(1.0 if on else 0.6)], "shadow far 3200": [func(on): sun.directional_shadow_max_distance = far0 if on else 3200.0], "scale 0.4": [func(on): vp.scaling_3d_scale = float(args.get("scale", "0.667")) if on else 0.4], "no far ground": [func(on): for n in groups.ground: if n.custom_aabb.size.x > 1000: n.visible = on], "no near ground": [func(on): for n in groups.ground: if n.custom_aabb.size.x < 1000: n.visible = on],
		"no msaa": [func(on): vp.msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED], "city casts none": [func(on): for n in groups.city: if n.cast_shadow == 3 or n.has_meta("cast"): n.set_meta("cast", 1); n.visible = on]}
	var fs: String = FileAccess.get_file_as_string("res://shaders/stone.gdshader"); var frag := fs.substr(fs.find("void fragment(){"))
	tests["s:flat pixels"] = [alt.call(frag, "void fragment(){ ALBEDO = vec3(0.5) * wn.y; EMISSION = vec3(0.05) + air.rgb * 0.001 + vec3(rnd, big, wp.x) * 0.00001 + UV.xyx * UV2.xyy * 0.000001 + COLOR.rgb * 0.0001; }")]
	tests["s:no fold"] = [alt.call("VERTEX += CUSTOM0.xyz * folding(vec3(INSTANCE_CUSTOM.y, 20.0, INSTANCE_CUSTOM.z), INSTANCE_CUSTOM.w);", "")]
	tests["s:no vertex haze"] = [alt.call("air = haze(wp, CAMERA_POSITION_WORLD);", "air = vec4(0.0);")]
	tests["empty world"] = [func(on): world.visible = on]; tests["bilinear upscale"] = [func(on): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if on else Viewport.SCALING_3D_MODE_BILINEAR]; tests["scale 0.5"] = [func(on): vp.scaling_3d_scale = 0.667 if on else 0.5]
	for m in ["tour", "pan", "zoom"]: tests[m] = [func(on): set_meta("move", "" if on else m)]
	var hills: Array = groups.ground.filter(func(n): return n.cast_shadow == 3)
	tests["shadows not redrawn"] = [func(on): for n in casts + hills: n.layers = 1 if on else 0]
	tests["hard shadows"] = [func(on): RenderingServer.directional_soft_shadow_filter_set_quality(2 if on else 0)]
	tests["no layer blend"] = [func(on): sun.directional_shadow_blend_splits = on]
	tests["s:no box"] = [alt.call("if (COLOR.b > 0.01){", "if (false){")]; tests["s:plain wall"] = [alt.call("texture(wall_tex, vec3(uv, kind < 0.42 ? 0.0 : 1.0))", "vec4(0.5)")]
	tests["no post"] = [func(on): env.glow_enabled = on; env.adjustment_enabled = on]; tests["no 3D"] = [func(on): vp.disable_3d = not on]
	for c in [["bilinear 0.667", Viewport.SCALING_3D_MODE_BILINEAR, 0.667], ["bilinear 0.75", Viewport.SCALING_3D_MODE_BILINEAR, 0.75], ["bilinear 0.85", Viewport.SCALING_3D_MODE_BILINEAR, 0.85], ["true 4K", Viewport.SCALING_3D_MODE_BILINEAR, 1.0], ["fsr 0.667", Viewport.SCALING_3D_MODE_FSR, 0.667], ["bilinear 0.5", Viewport.SCALING_3D_MODE_BILINEAR, 0.5]]:
		tests[c[0]] = [func(on): vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if on else c[1]; vp.scaling_3d_scale = 0.667 if on else c[2]]
	tests["live shadows"] = [func(on): sun_store(1.0 if on else 0.0); casters()]
	tests["lod 0.8"] = [func(on): set_lod(1.0 if on else 0.8)]; tests["lod 0.6"] = [func(on): set_lod(1.0 if on else 0.6)]
	var tone0 := env.tonemap_mode
	if args.has("empty"): world.visible = false
	tests["no sky"] = [func(on): env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR]
	tests["bare"] = [func(on): env.background_mode = Environment.BG_SKY if on else Environment.BG_COLOR; env.glow_enabled = on; env.adjustment_enabled = on; vp.msaa_3d = Viewport.MSAA_2X if on else Viewport.MSAA_DISABLED]
	tests["no tonemap"] = [func(on): env.tonemap_mode = tone0 if on else Environment.TONE_MAPPER_LINEAR]
	var got := {}; var order := []
	for t in tests: if only.is_empty() or t in only: order.append(t); got[t] = []
	for i in 30: await get_tree().process_frame
	for g in [""] + groups.keys(): # what each group adds to the frame
		if g != "": for n in groups[g]: n.layers = 0
		for i in 4: await get_tree().process_frame
		print("COUNT %-8s all %d k tri, %d draws | picture only %d k tri, %d draws" % ["scene" if g == "" else "no " + g, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 0, 1) / 1000 + RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 1, 1) / 1000, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 0, 2) + RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 1, 2), RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 0, 1) / 1000, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), 0, 2)])
		if g != "": for n in groups[g]: n.layers = 1
	if args.has("hold"): # power test (art/power.py): each case held at 60 fps with a turning camera, the full scene in between
		tests["30 fps"] = [func(on): Engine.max_fps = 60 if on else 30]; tests["camera still"] = [func(on): set_meta("still", not on)]; tests["lightest level"] = [func(on): vp.scaling_3d_scale = 0.667 if on else 0.5; set_lod(1.0 if on else 0.55)]
		for t in only: if t not in order: order.append(t)
		Engine.max_fps = int(args.get("fps", "60")); var y0 := yaw; var held := 0.0
		if not args.has("pose"): _pose(0.13, 0.75, 660, Vector3(-10, 0, 10)); y0 = yaw
		var d0 := dist; var f0 := focus
		order.erase("all on"); var line: Array = ["all on"]; for t in order: line.append(t); line.append("all on")
		for t in line:
			for f in tests[t]: f.call(false)
			print("HOLD %s|%.2f" % [t, Time.get_unix_time_from_system()]); var end := Time.get_ticks_msec() + float(args.hold) * 1000.0
			while Time.get_ticks_msec() < end:
				held += get_process_delta_time(); yaw = y0 + 0.15 * sin(held * 0.7)
				var mv: String = get_meta("move", "")
				if mv == "tour": _tour(held + 20.0)
				elif mv == "pan": focus = Vector3(420 * sin(held * 0.05), 0, 260 * cos(held * 0.037)); _orbit()
				elif mv == "zoom": dist = 760 + 420 * sin(held * 0.07); _orbit()
				elif not get_meta("still", false): _orbit()
				await get_tree().process_frame
			for f in tests[t]: f.call(true)
			if get_meta("move", "") == "": dist = d0; focus = f0
		print("HOLD end|%.2f" % Time.get_unix_time_from_system()); get_tree().quit(); return
	for pass_ in 4: # interleaved with the full scene, so heat hits every case alike
		for t in order:
			for f in tests[t]: f.call(false)
			for i in 12: await get_tree().process_frame
			var a := Time.get_ticks_usec(); var c := 0
			while Time.get_ticks_usec() - a < 0.45e6: await get_tree().process_frame; c += 1
			got[t].append((Time.get_ticks_usec() - a) / 1000.0 / c)
			for f in tests[t]: f.call(true)
	for t in order: got[t].sort(); print("ABLATE %-18s %5.2f ms  (%.2f)" % [t, (got[t][1] + got[t][2]) / 2, (got[t][1] + got[t][2] - got["all on"][1] - got["all on"][2]) / 2])
	get_tree().quit()
## Play-like heat test: capped at 60, camera always moving, one line per half minute, then uncapped while hot.
## When frames run late (a hot, fanless Mac), step internal resolution down; step back up after a calm spell.
const LEVELS := [0.75, 0.667, 0.58, 0.5]
const REACH := [1.0, 0.85, 0.7, 0.55] # detail distances at each level: resolution saves little when zoomed out, this still does
func levels() -> Array: return Ultra.LEVELS if fine and fine.on else LEVELS
func reach_at(i: int) -> float: return fine.reach(i) if fine and fine.on else REACH[i]
var reach_t := 0.0
var level := 0; var late_run := 0.0; var calm := 0.0; var wait := 20.0; var changes := 0
## macOS heat level (0 normal, 1, 2...). At 2 it can cut the graphics chip to a third of its speed within seconds, so ease off before that.
const HEAT_LEVEL := [0, 2, 3]
var heat := 0; var heat_t := 0.0; var heat_task := -1
func read_heat() -> void:
	var out := []; OS.execute("/usr/bin/notifyutil", ["-g", "com.apple.system.thermalpressurelevel"], out)
	var w: PackedStringArray = str(out[0]).strip_edges().split(" ") if out.size() else PackedStringArray(["0"]); set_deferred("heat", int(w[-1]))
var late_ms := 18.5 # a frame slower than this counts as late
func govern(ms: float) -> void:
	heat_t += ms
	if heat_t > 4000.0 and OS.get_name() == "macOS" and args.get("heat", "1") == "1" and (heat_task < 0 or WorkerThreadPool.is_task_completed(heat_task)):
		heat_t = 0.0; if heat_task >= 0: WorkerThreadPool.wait_for_task_completion(heat_task)
		heat_task = WorkerThreadPool.add_task(read_heat)
	reach_t += ms
	if reach_t > 100.0: # slide a little at a time; the folding hides it
		reach_t = 0.0; if absf(eye_k - reach_at(level)) > 0.001: set_lod(move_toward(eye_k, reach_at(level), 0.01 if not fine.on else 0.03))
	late_run = maxf(0.0, late_run + (1.0 if ms > late_ms else -0.12)); calm = calm + ms / 1000.0 if ms < late_ms else maxf(0.0, calm - 1.0); var want := level
	if late_run > 12.0 and level < LEVELS.size() - 1: want += 1; wait = minf(wait * 1.5, 120.0)
	elif calm > wait and level > HEAT_LEVEL[clampi(heat, 0, 2)]: want -= 1
	if want < HEAT_LEVEL[clampi(heat, 0, 2)] and calm > 1.0: want += 1 # one step a second at most
	if want != level: level = want; late_run = 0.0; calm = 0.0; changes += 1; vp.scaling_3d_scale = levels()[level]
func _tour(q: float) -> void: yaw = 0.13 + q * 0.05; pitch = 0.62 + 0.25 * sin(q * 0.11); dist = 760 + 420 * sin(q * 0.07); focus = Vector3(420 * sin(q * 0.05), 0, 260 * cos(q * 0.037)); _orbit()
func _soak(minutes: float) -> void:
	if args.has("level"): level = int(args.level); vp.scaling_3d_scale = LEVELS[level]; set_lod(REACH[level]); wait = 1e9 # hold one level from the start
	for phase in 2:
		Engine.max_fps = 60 if phase == 0 else 0; var t := 0.0; var half := 0
		while t < (minutes * 60 if phase == 0 else 20.0):
			var ts: Array[float] = []; var a := Time.get_ticks_usec(); var last := a; var span := 30.0 if phase == 0 else 20.0
			while last - a < span * 1e6:
				var q := t + (last - a) / 1e6; _tour(q)
				await get_tree().process_frame; var now := Time.get_ticks_usec(); ts.append((now - last) / 1000.0); last = now
				if phase == 0: govern(ts[-1])
			var late := 0; for x in ts: late += 1 if x > 18.5 else 0
			ts.sort(); t += span; print("BENCH %s %5.1f min  %.1f fps  median %.2f ms  p99 %.2f  worst %.1f  late %.2f%%  scale %.2f  heat %d  changes %d" % ["60-cap" if phase == 0 else "uncapped", t / 60, ts.size() / span, ts[ts.size() / 2], ts[int(ts.size() * 0.99)], ts[-1], 100.0 * late / ts.size(), vp.scaling_3d_scale, heat, changes])
	get_tree().quit()
func _native(on: bool) -> void: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if on else Viewport.SCALING_3D_MODE_METALFX_SPATIAL; vp.scaling_3d_scale = 1.0 if on else 0.667
## Each setting against the normal scene, alternating quickly so background load and heat cancel out.
func _sweep() -> void:
	var L := {"3D at 60%": func(on): vp.scaling_3d_scale = 0.6 if on else 0.667, "3D at 50%": func(on): vp.scaling_3d_scale = 0.5 if on else 0.667, "true 4K": _native, "true 4K, no msaa": func(on): _native(on); vp.msaa_3d = 0 if on else 1,
		"no msaa": func(on): vp.msaa_3d = 0 if on else 1, "distance x0.6": func(on): set_lod(0.6 if on else 1.0), "distance x0.4": func(on): set_lod(0.4 if on else 1.0), "no shadows": func(on): sun.shadow_enabled = not on, "no glow": func(on): env.glow_enabled = not on}
	var base := 0.0; var nb := 0; var out := {}
	for name in L:
		var d := 0.0
		for q in [6.0, 42.0, 96.0]:
			var r := [0.0, 0.0]
			for on in 2:
				if on: L[name].call(true)
				_tour(q); for i in 10: await get_tree().process_frame
				var a := Time.get_ticks_usec(); var c := 0
				while Time.get_ticks_usec() - a < 0.45e6: await get_tree().process_frame; c += 1
				r[on] = (Time.get_ticks_usec() - a) / 1000.0 / c
			L[name].call(false); base += r[0]; nb += 1; d += (r[1] - r[0]) / 3.0
		out[name] = d
	print("BENCH sweep, normal scene %.2f ms" % (base / nb)); for k in out: print("BENCH   %-20s %+.2f ms" % [k, out[k]])
	get_tree().quit()
func _pose(y: float, p: float, d: float, f: Vector3) -> void: yaw = y; pitch = p; dist = d; focus = f; _orbit()
## Move the camera in tiny steps. The picture must change just as gradually: a jump is a flicker. Black pixels mean we see inside a mountain.
func _flick() -> void:
	var F := Vector3(-10, 0, 10); var out: String = args.get("out", "/tmp"); var N := 70
	var runs := {"turn far low": func(t): _pose(t * TAU, 0.22, 2100, F), "turn far": func(t): _pose(t * TAU, 0.45, 1900, F), "turn near": func(t): _pose(t * TAU, 0.5, 700, F), "tilt far": func(t): _pose(0.6, 0.12 + 1.33 * t, 2000, F), "tilt near": func(t): _pose(0.13, 0.12 + 1.33 * t, 660, F), "tilt close": func(t): _pose(2.0, 0.12 + 1.33 * t, 200, F), "zoom low": func(t): _pose(0.4, 0.2, 70.0 * pow(37.0, t), F), "zoom": func(t): _pose(0.13, 0.7, 70.0 * pow(37.0, t), F), "move": func(t): _pose(0.13, 0.4, 900, Vector3(-900 + 1800 * t, 0, 100))}
	for n in runs:
		var small: Array[Image] = []; var full: Array[Image] = []; var info: PackedStringArray = []
		for i in N:
			var t := float(i) / N; runs[n].call(t); runs[n].call(t); await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_L8); var sm := im.duplicate(); sm.resize(120, 68, Image.INTERPOLATE_BILINEAR); small.append(sm); full.append(im); info.append("near %d far %d mode %d y %d" % [cam.near, sun.directional_shadow_max_distance, sun.directional_shadow_mode, cam.position.y])
		var mean: Array[float] = []; var black := 0; var bi := 0
		for i in N:
			var d: PackedByteArray = small[i].get_data(); var m := 0.0; var b := 0
			for v in d: m += v; b += 1 if v < 42 else 0
			mean.append(m / d.size()); if b > black: black = b; bi = i
		var j := []; for i in range(1, N - 2): j.append([absf(mean[i + 1] - mean[i] - 0.5 * (mean[i] - mean[i - 1] + mean[i + 2] - mean[i + 1])), i])
		j.sort_custom(func(a, b): return a[0] > b[0]); var typ: float = j[j.size() / 2][0]; var k: int = j[0][1]
		print("BENCH %-13s jumps %.2f %.2f %.2f (typical %.2f)  black %.1f%% at %d | %d: %s -> %s" % [n, j[0][0], j[1][0], j[2][0], typ, 100.0 * black / (120 * 68), bi, k, info[k], info[k + 1]])
		var tag: String = n.replace(" ", "_"); full[k].save_png("%s/%s_a.png" % [out, tag]); full[k + 1].save_png("%s/%s_b.png" % [out, tag]); full[bi].save_png("%s/%s_c.png" % [out, tag])
	get_tree().quit()
## Are shadows missing anywhere? Each view is compared, area by area, with the same view under very cautious shadow settings.
func _shadow_check() -> void:
	var rules := {"as the game runs": func(): fit()}
	for k in [1.6, 2.0, 2.5, 3.2, 4.0]: rules["ratio %.1f" % k] = func(): var o := cam.position; var tilt := asin(clampf(cam.global_basis.z.y, -1, 1)) - deg_to_rad(14.0); layers(cam.near, minf(maxf((o.y + 15.0) / sin(tilt) * 1.05 if tilt > 0.05 else 3200.0, cam.near + 200.0), 3200.0), k)
	if args.get("rules", "all") == "game": rules = {"as the game runs": rules["as the game runs"]}
	var bad := {}; var where := {}; var n := 0; var rng := RandomNumberGenerator.new(); rng.seed = int(args.get("seed", "3"))
	for r in rules: bad[r] = 0; where[r] = []
	for i in int(args.get("n", "70")):
		n += 1; var d := 150.0 * pow(14.0, rng.randf()); var y := rng.randf() * TAU; var pi := rng.randf_range(0.2, 1.45); var f := Vector3(rng.randf_range(-600, 600), 0, rng.randf_range(-600, 400)); _pose(y, pi, d, f); _orbit(); _orbit()
		var near0 := cam.near; var far0 := sun.directional_shadow_max_distance; var sp0 := sun.directional_shadow_split_1; rings(shadow_want * 0.5, 9999.0, 3.6); var ref := await _tiny(); var ref_im := last_im
		for r in rules:
			cam.near = near0; sun.directional_shadow_max_distance = far0; sun.directional_shadow_split_1 = sp0; rules[r].call(); var got := await _tiny(); var off := 0
			for k in ref.size(): off += 1 if absi(ref[k] - got[k]) > 14 else 0
			if off > ref.size() * 0.015:
				bad[r] += 1
				if args.has("out"): last_im.save_png("%s/%s_%d_got.png" % [args.out, args.get("seed", "3"), i]); ref_im.save_png("%s/%s_%d_ref.png" % [args.out, args.get("seed", "3"), i])
				where[r].append("%d%% near %d far %d split %.2f dist %d pitch %.2f" % [100 * off / ref.size(), near0, far0, sp0, d, pi])
	for r in rules: print("BENCH shadows %-22s wrong in %d of %d views  %s" % [r, bad[r], n, where[r].slice(0, 4)])
	get_tree().quit()
var last_im: Image
func _tiny() -> PackedByteArray:
	for k in 3: await RenderingServer.frame_post_draw
	var im := vp.get_texture().get_image(); last_im = im.duplicate(); im.convert(Image.FORMAT_L8); im.resize(240, 135, Image.INTERPOLATE_BILINEAR); im.resize(24, 14, Image.INTERPOLATE_LANCZOS); return im.get_data()
## Play like a restless player at 4K: drag, zoom, move, change light. Lists every stall, and how even the mouse turning is.
func _stress(secs: float) -> void:
	Engine.max_fps = 60; snap = false; var rng := RandomNumberGenerator.new(); rng.seed = int(args.get("seed", "1")); _orbit(); for i in 30: await get_tree().process_frame
	var t0 := Time.get_ticks_usec(); var last := t0; var ts: Array[float] = []; var hand := 0.0; var speed := Vector2.ZERO; var change := 0.0; var bad := []; var event := ""; var raw: Array[float] = []; var got: Array[float] = []
	while last - t0 < secs * 1e6:
		await get_tree().process_frame; var now := Time.get_ticks_usec(); var dt := (now - last) / 1e6; last = now; var t := (now - t0) / 1e6; ts.append(dt * 1000)
		if dt > 0.03: bad.append("%.1f s %d ms after '%s' dist %d pitch %.2f scale %.2f" % [t, dt * 1000, event, dist, pitch, vp.scaling_3d_scale])
		var lump := 0.0
		while hand < t: hand += 0.008 * rng.randf_range(0.6, 1.4); var r := speed * 0.008; drag(r); lump += r.x * 0.004 # a 125 Hz mouse
		if t > change:
			change = t + rng.randf_range(0.7, 1.6); speed = Vector2(rng.randf_range(-900, 900), rng.randf_range(-350, 350)); var c := rng.randi() % 6; event = "drag"
			if c == 0: apply_preset(PRESETS.keys()[rng.randi() % 4]); event = "light " + preset
			elif c < 3: zoom(rng.randf_range(0.25, 4.0)); event = "zoom"
			elif c == 3: to.focus = Vector3(rng.randf_range(-900, 900), 0, rng.randf_range(-700, 1000)); event = "move"
		var y0 := yaw; glide(dt); govern(dt * 1000); note_slow(dt)
		if absf(speed.x) > 200 and t > change - 0.8 + 0.3: raw.append(lump / dt / (speed.x * 0.004)); got.append((y0 - yaw) / dt / (speed.x * 0.004))
	var wob := func(a: Array[float]) -> float:
		var d := 0.0; for i in range(1, a.size()): d += absf(a[i] - a[i - 1])
		return 100.0 * d / maxi(a.size() - 1, 1)
	ts.sort(); print("BENCH stress %d frames  %.1f fps  median %.1f  p99 %.1f  worst %.1f ms  resolution changes %d  | turning unevenness: mouse %.0f%%, camera %.0f%%" % [ts.size(), ts.size() / secs, ts[ts.size() / 2], ts[int(ts.size() * 0.99)], ts[-1], changes, wob.call(raw), wob.call(got)])
	for b in bad.slice(0, 15): print("BENCH   stall ", b)
	get_tree().quit()
## Record every frame at full speed on the GPU (no waiting, so one-frame glitches survive), then compare each with a settled picture of the same view.
func _live() -> void:
	var rd := RenderingServer.get_rendering_device(); var out: String = args.get("out", "/tmp"); var N := 24; # more would run an 8 GB Mac out of graphics memory
	var F := Vector3(-10, 0, 10); var src := RenderingServer.texture_get_rd_texture(vp.get_texture().get_rid()); var fm := rd.texture_get_format(src); fm.usage_bits = RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT; var ring: Array[RID] = []
	for i in N: ring.append(rd.texture_create(fm, RDTextureView.new()))
	var W := int(fm.width); var H := int(fm.height); var f8 := Image.FORMAT_RGBA8 if fm.format in [RenderingDevice.DATA_FORMAT_R8G8B8A8_UNORM, RenderingDevice.DATA_FORMAT_R8G8B8A8_SRGB] else Image.FORMAT_RGBAH
	if fm.format == RenderingDevice.DATA_FORMAT_A2B10G10R10_UNORM_PACK32: print("BENCH 10-bit target")
	var scales := [0.667, 0.6, 0.54, 0.5]
	var runs := {"tilt slow": func(i): _pose(0.13, 0.2 + 0.7 * i / (N * 3), 660, F), "tilt fast": func(i): _pose(0.13, 0.5 + 0.38 * sin(i * 0.35), 660, F), "tilt far": func(i): _pose(0.6, 0.5 + 0.38 * sin(i * 0.2), 1900, F), "tilt close": func(i): _pose(2.0, 0.5 + 0.38 * sin(i * 0.2), 200, F), "across the switch": func(i): _pose(0.13, 0.40 if i % 2 else 0.30, 660, F), "scale changes": func(i): vp.scaling_3d_scale = scales[(i / 6) % 4]; _pose(0.13, 0.55, 660, F)}
	for n in runs:
		var only: String = args.get("only", ""); if only != "" and not n in only.split(","): continue
		var cnt := 0; var top := [-1.0, 0, null, null]; var ts: Array[float] = []; var modes := 0
		for lap in 3:
			var at := func(i: int): runs[n].call(i + lap * N)
			vp.scaling_3d_scale = 0.667; at.call(0); for i in 8: await get_tree().process_frame
			var pm := sun.directional_shadow_mode; var last := Time.get_ticks_usec()
			for i in N:
				at.call(i); if sun.directional_shadow_mode != pm: modes += 1; pm = sun.directional_shadow_mode
				await RenderingServer.frame_post_draw; src = RenderingServer.texture_get_rd_texture(vp.get_texture().get_rid()); rd.texture_copy(src, ring[i], Vector3.ZERO, Vector3.ZERO, Vector3(W, H, 1), 0, 0, 0, 0); var now := Time.get_ticks_usec(); ts.append((now - last) / 1000.0); last = now
				await get_tree().process_frame
			for i in N:
				at.call(i); for k in 3: await RenderingServer.frame_post_draw
				var ref := vp.get_texture().get_image(); ref.convert(Image.FORMAT_L8); var im := Image.create_from_data(W, H, false, f8, rd.texture_get_data(ring[i], 0)); im.convert(Image.FORMAT_L8)
				var a := ref.duplicate(); a.resize(96, 54, Image.INTERPOLATE_BILINEAR); var b := im.duplicate(); b.resize(96, 54, Image.INTERPOLATE_BILINEAR); var da: PackedByteArray = a.get_data(); var db: PackedByteArray = b.get_data(); var bad := 0; for q in da.size(): bad += 1 if absi(da[q] - db[q]) > 22 else 0
				var pc := 100.0 * bad / da.size(); cnt += 1 if pc > 2.0 else 0
				if pc > top[0]: top = [pc, i + lap * N, im, ref]
		ts.sort(); print("BENCH %-18s wrong frames %d of %d, worst %.1f%% of the picture (frame %d) | shadow switches %d | frame median %.1f worst %.1f ms" % [n, cnt, N * 3, top[0], top[1], modes, ts[ts.size() / 2], ts[-1]])
		var tag: String = n.replace(" ", "_"); top[2].save_png("%s/%s_live.png" % [out, tag]); top[3].save_png("%s/%s_settled.png" % [out, tag])
	for r in ring: rd.free_rid(r)
	get_tree().quit()
## Hold the camera still and slide every detail distance outward in half-percent steps, as a slow zoom would.
## A pop is a spike: one step that changes far more than the usual step. Run with people=0 grain=0.
## Hold the camera and slide from live shadows to stored ones and back: the change per step, and any frame darker or lighter than both ends (a flash).
func _store_check() -> void:
	Engine.time_scale = 0.0; var out: String = args.get("out", "/tmp")
	for c in [["day", 0.5, 420.0], ["low", 1.9, 420.0], ["night", 4.0, 420.0]]:
		apply_preset(c[0]); _pose(c[1], 0.6, c[2], Vector3(-10, 0, 10)); snap = true; args["store"] = "0"; _orbit(); for i in 12: await RenderingServer.frame_post_draw
		var prev := PackedByteArray(); var first := PackedByteArray(); var worst := 0.0; var lo := 999.0; var hi := 0.0; var end0 := 0.0; var end1 := 0.0; var total := 0.0; var warm := 0
		for n in 82:
			var k := n / 40.0 if n <= 40 else (81 - n) / 40.0; args["store"] = str(k); _orbit(); await RenderingServer.frame_post_draw # every frame, with no time to settle
			var g := vp.get_texture().get_image(); g.convert(Image.FORMAT_L8); g.resize(960, 540, Image.INTERPOLATE_BILINEAR); var a := g.get_data(); var sum := 0.0; var bad := 0
			for q in range(0, a.size(), 3): sum += a[q]
			sum /= a.size() / 3.0
			if n == 0: first = a; end0 = sum; g.save_png("%s/store_%s_live.png" % [out, c[0]])
			if n == 41: end1 = sum; g.save_png("%s/store_%s_kept.png" % [out, c[0]])
			if n > 0:
				for q in range(0, a.size(), 3): bad += 1 if absi(a[q] - prev[q]) > 14 else 0
				worst = maxf(worst, 300.0 * bad / a.size())
			if n == 41:
				for q in range(0, a.size(), 3): warm += 1 if absi(a[q] - first[q]) > 14 else 0
			prev = a; lo = minf(lo, sum); hi = maxf(hi, sum)
		print("STORE %-6s ends %.1f and %.1f, range on the way %.1f to %.1f | largest step %.2f%% of the picture | live against stored %.1f%%" % [c[0], end0, end1, lo, hi, worst, 300.0 * warm / first.size()])
	get_tree().quit()
func _pops() -> void:
	Engine.time_scale = 0.0; var out: String = args.get("out", "/tmp")
	for d in [250.0, 660.0, 1300.0]:
		_pose(0.5, 0.5, d, Vector3(-10, 0, 10)); snap = true; _orbit(); var prev: PackedByteArray; var pi: Image; var steps: Array[float] = []; var top := [-1.0, null, null]
		for n in 46:
			set_lod(pow(1.005, n)); for j in 3: await RenderingServer.frame_post_draw
			var g := vp.get_texture().get_image(); g.convert(Image.FORMAT_L8); var a := g.get_data(); var bad := 0
			if n > 0:
				for q in a.size(): if absi(a[q] - prev[q]) > 14: bad += 1
				var pc := 100.0 * bad / a.size(); steps.append(pc); if pc > top[0]: top = [pc, pi, g]
			prev = a; pi = g
		var o := steps.duplicate(); o.sort(); print("BENCH pops from %d m: largest step %.2f%% of the picture, usual step %.3f%%, total %.1f%%" % [d, o[-1], o[o.size() / 2], o.reduce(func(x, y): return x + y)]); top[1].save_png("%s/pop%d_a.png" % [out, d]); top[2].save_png("%s/pop%d_b.png" % [out, d])
	get_tree().quit()
## Hold the camera still and give the shadows the ranges a slow zoom would. Only shadows change, so every change is one the eye should not see.
func _shadow_zoom() -> void:
	Engine.time_scale = 0.0; var out: String = args.get("out", "/tmp"); var tag: String = args.get("tag", "x")
	for c in ([[float(args.one), 0.5]] if args.has("one") else [[100.0, 0.45], [180.0, 0.45], [420.0, 0.5], [900.0, 0.55], [1700.0, 0.5]]):
		var R := []; snap = true
		for n in 41: _pose(0.5, c[1], c[0] * pow(float(args.get("zs", "1.005")), n - 20), Vector3(-10, 0, 10)); _orbit(); R.append([cam.near, sun.directional_shadow_max_distance, sun.directional_shadow_split_1, sun.directional_shadow_split_2, sun.directional_shadow_split_3, sun.shadow_blur])
		_pose(0.5, c[1], c[0], Vector3(-10, 0, 10)); _orbit(); var prev: PackedByteArray; var pi: Image; var steps: Array[float] = []; var top := [-1.0, null, null]; var amount := 0.0
		for q in R:
			cam.near = q[0]; sun.directional_shadow_max_distance = q[1]; sun.directional_shadow_split_1 = q[2]; sun.directional_shadow_split_2 = q[3]; sun.directional_shadow_split_3 = q[4]; sun.shadow_blur = q[5]; for j in 2: await RenderingServer.frame_post_draw
			var g := vp.get_texture().get_image(); g.convert(Image.FORMAT_L8); var a := g.get_data(); var bad := 0; var tot := 0
			if prev.size():
				for i in a.size():
					var e := absi(a[i] - prev[i]); tot += e; if e > 14: bad += 1
				var pc := 100.0 * bad / a.size(); steps.append(pc); amount = maxf(amount, float(tot) / a.size()); if pc > top[0]: top = [pc, pi, g]
			prev = a; pi = g
		var o := steps.duplicate(); o.sort(); var kinds := {}; for q in R: kinds[str(q.slice(0, 5))] = 1
		print("BENCH shadow zoom: %d sets of layers met" % kinds.size()); print("BENCH shadow zoom %4d m  largest step %.2f%%  usual %.3f%%  total %.1f%%  biggest brightness change %.2f  | near %d far %d split at %d" % [c[0], o[-1], o[o.size() / 2], o.reduce(func(x, y): return x + y), amount, R[20][0], R[20][1], R[20][0] + (R[20][1] - R[20][0]) * R[20][2]])
		top[1].save_png("%s/%s_%d_a.png" % [out, tag, c[0]]); top[2].save_png("%s/%s_%d_b.png" % [out, tag, c[0]])
	get_tree().quit()
## Time camera positions from slow_moments.log. bench=replay log=FILE [full=1 for the real screen]
func _replay() -> void:
	var rx := RegEx.create_from_string("^([\\d.]+) s +(\\d+) ms +(\\w+) +yaw ([-\\d.]+) pitch ([-\\d.]+) dist (\\d+) focus ([-\\d]+),([-\\d]+)"); var L := []; var last := -9.0
	for line in FileAccess.get_file_as_string(args.log).split("\n"):
		var m := rx.search(line)
		if m and float(m.get_string(1)) - last > 0.35: last = float(m.get_string(1)); L.append(m)
	if args.get("full", "0") == "1": get_window().mode = Window.MODE_FULLSCREEN; get_window().grab_focus(); for i in 90: await get_tree().process_frame
	for st in [[0.667, 1.0], [0.5, 1.0], [0.5, 0.55], [0.5, 1.0], [0.5, 0.55]]:
		var sc: float = st[0]; set_lod(st[1]); vp.scaling_3d_scale = sc; var out := []; var sum := 0.0
		for m in L:
			if m.get_string(3) != preset: apply_preset(m.get_string(3))
			_pose(float(m.get_string(4)), float(m.get_string(5)), float(m.get_string(6)), Vector3(float(m.get_string(7)), 0, float(m.get_string(8)))); for i in 10: await get_tree().process_frame
			var a := Time.get_ticks_usec(); var c := 0
			while Time.get_ticks_usec() - a < 0.6e6: await get_tree().process_frame; c += 1
			sum += (Time.get_ticks_usec() - a) / 1000.0 / c; out.append("%s:%.1f" % [m.get_string(2), (Time.get_ticks_usec() - a) / 1000.0 / c])
		print("BENCH replay 3D %d%%  detail reach %.2f  avg %.2f ms  then:now ms  %s" % [roundi(sc * 100), st[1], sum / L.size(), " ".join(out)])
	get_tree().quit()
## Time hundreds of camera positions, at 4K, to find any slow one.
func _poses() -> void:
	var all := []
	for d in [70, 150, 350, 900, 1700, 2600]:
		for p in [0.12, 0.3, 0.7, 1.4]:
			for y in 5:
				for f in [Vector3(-10, 0, 10), Vector3(700, 0, -600), Vector3(-800, 0, 900)]:
					_pose(y * TAU / 5 + 0.2, p, d, f); _orbit(); var first := Time.get_ticks_usec(); await get_tree().process_frame; await get_tree().process_frame; var a := Time.get_ticks_usec(); for i in 5: await get_tree().process_frame
					all.append([(Time.get_ticks_usec() - a) / 5000.0, (a - first) / 2000.0, "d %d p %.2f y %d f %d  near %d far %d mode %d" % [d, p, y, f.x, cam.near, sun.directional_shadow_max_distance, sun.directional_shadow_mode]])
	all.sort_custom(func(a, b): return a[0] > b[0]); var sum := 0.0; for x in all: sum += x[0]
	print("BENCH %d poses  avg %.1f ms" % [all.size(), sum / all.size()]); for i in 14: print("BENCH   %.1f ms (just after the jump %.1f)  %s" % all[i])
	all.sort_custom(func(a, b): return a[1] > b[1]); for i in 5: print("BENCH   first frames %.1f ms, then %.1f  %s" % [all[i][1], all[i][0], all[i][2]])
	get_tree().quit()
## Works the settings menu with real clicks and keys, and checks that each choice takes effect and is remembered.
func _menu_check() -> void:
	var f := "user://settings_test.cfg"; DirAccess.remove_absolute(f); menu(f); var w := get_window(); var bad := []; var ok := func(what: String, good: bool) -> void: print("MENU %s  %s" % ["ok  " if good else "FAIL", what]); if not good: bad.append(what)
	var key := func(c: Key) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	ok.call("starts closed, on Auto and Unlimited", not opt.visible and opt.value("res") == 0 and opt.value("fps") == 0 and auto_res and cap == 0)
	key.call(KEY_ESCAPE); await get_tree().process_frame; await get_tree().process_frame; ok.call("Esc opens it", opt.visible)
	var r2 := opt.panel.get_global_rect(); ok.call("fits a small window", get_viewport().get_visible_rect().encloses(r2))
	for row in Settings.ROWS:
		if row[0] == "window": continue
		if row[0] in Settings.SLIDES: # drag it to both ends and back
			var m := 9.0 * opt.k; var end: int = row[2].size() - 1
			for j in [0, end, row[4]]:
				var box: Rect2 = opt.sliders[row[0]][0].get_global_rect()
				var x := Vector2(box.position.x + m + (box.size.x - 2 * m) * j / end, box.get_center().y)
				for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = x; e.global_position = x; w.push_input(e)
				await get_tree().process_frame; var says: String = opt.sliders[row[0]][1].text; ok.call("%s: %s" % [row[1], says], opt.pick[row[0]] == j and says == row[2][j])
			continue
		for j in row[2].size():
			var b: Button = opt.cells[row[0]][j]; var at := b.get_global_rect().get_center()
			for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = at; e.global_position = at; w.push_input(e)
			await get_tree().process_frame; var good: bool = opt.pick[row[0]] == j; var note := ""
			if row[0] == "res": good = good and is_equal_approx(vp.scaling_3d_scale, levels()[level] if j == 0 else row[3][j] / 2160.0) and auto_res == (j == 0); note = "3D %d%%" % roundi(vp.scaling_3d_scale * 100)
			if row[0] == "size": await get_tree().process_frame; await get_tree().process_frame; good = good and Ui.grow == row[3][j] and get_viewport().get_visible_rect().encloses(opt.panel.get_global_rect()); note = "panel %d wide, %.0f units high" % [opt.panel.size.x, opt.panel.size.y / opt.k]
			if row[0] == "counter": good = good and hud.visible == row[3][j]
			if row[0] == "look": good = good and fine.on == row[3][j]; note = "light traced: %s, 3D %d%%" % [fine.rays != null and fine.on, roundi(vp.scaling_3d_scale * 100)]
			if row[0] == "fps":
				Engine.max_fps = cap; for i in 5: await get_tree().process_frame
				var t := Time.get_ticks_usec(); var n := 0
				while Time.get_ticks_usec() - t < 1000000: await get_tree().process_frame; n += 1
				var got := n * 1000000.0 / (Time.get_ticks_usec() - t); note = "%.0f fps measured" % got; good = good and cap == row[3][j] and (cap == 0 or got < cap * 1.04)
			ok.call("%s: %s  %s" % [row[1], row[2][j], note], good)
	opt.row = 2; opt.choose(2, 1); key.call(KEY_RIGHT); ok.call("right arrow: 60 to 120", cap == 120); key.call(KEY_LEFT); key.call(KEY_LEFT); key.call(KEY_LEFT); ok.call("left arrow stops at 30", cap == 30)
	key.call(KEY_UP); ok.call("up arrow moves to Resolution", opt.row == 1); key.call(KEY_LEFT); key.call(KEY_LEFT); ok.call("Resolution 1620p by keyboard", is_equal_approx(vp.scaling_3d_scale, 0.75) and not auto_res)
	var again := Settings.new(f); ok.call("remembered after a restart", again.value("fps") == 30 and again.value("res") == 1620); again.free()
	key.call(KEY_ESCAPE); ok.call("Esc closes it", not opt.visible)
	# A stand-in for macOS: a slide takes 0.8 s, resizes the window on the way, and any request during it is lost and breaks the picture.
	var mac := {full = false, slide = 0.0, to = false, asked = 0, broken = false}; win_full = func() -> bool: return mac.full
	var slide := func(full: bool) -> void:
		if mac.slide > 0.0: mac.broken = true
		else: mac.slide = 0.8; mac.to = full
	win_set = func(full: bool) -> void: mac.asked += 1; slide.call(full)
	var pass_time := func(secs: float) -> void:
		for i in int(secs * 60):
			if mac.slide > 0.0: 
				mac.slide -= 1.0 / 60; if mac.slide <= 0.0: mac.full = mac.to
				if i % 16 == 0 or mac.slide <= 0.0: get_window().size_changed.emit(); await get_tree().process_frame
			mind_window(1.0 / 60)
	win_want = -1; win_wait = 0.0; await pass_time.call(2.0); mac.asked = 0; slide.call(true); await pass_time.call(4.0); ok.call("the green button: the menu shows Fullscreen, nothing is asked of macOS", opt.value("window") == true and mac.asked == 0 and mac.full)
	for j in 5: opt.choose(1, j); await pass_time.call(0.3)
	opt.choose(1, 0); await pass_time.call(4.0); ok.call("choosing Auto and every other resolution leaves fullscreen alone", mac.asked == 0 and mac.full and auto_res and not mac.broken)
	opt.choose(0, 1); await pass_time.call(4.0); ok.call("Window leaves fullscreen, once", mac.asked == 1 and not mac.full and opt.value("window") == false)
	opt.choose(0, 0); await pass_time.call(0.2); opt.choose(1, 0); opt.choose(0, 1); await pass_time.call(0.1); opt.choose(0, 0); opt.choose(0, 1); await pass_time.call(8.0); ok.call("changing your mind during the slide ends in a window, never broken", not mac.broken and not mac.full and opt.value("window") == false)
	DirAccess.remove_absolute(f)
	print("MENU %s" % ("all passed" if bad.is_empty() else "%d FAILED" % bad.size())); get_tree().quit()
## Does everyone have somewhere to walk, and does everything stand still in a pause? Compares pictures of the camp half a second apart.
func _walk_check() -> void:
	var bad := 0; save_file = args.get("save", "user://no_such.save"); menu("user://settings_test3.cfg"); opt.choose(3, 0); begin(); sim.speed = 1
	for i in 1500: if i < 20 or folk_due.size() or folk_strip < 7: live_frame(1.0 / 60)
	for i in 90: live_frame(1.0 / 60); _pose(0.5, 0.75, 150, Vector3((222 - Sim.N / 2) * Sim.CELL, 0, (237 - Sim.N / 2) * Sim.CELL)); _orbit(); await get_tree().process_frame
	var n := 0; var still := 0; var stuck := 0; var camp := 0
	for f in folk_cell.values().reduce(func(a, b): return a + b, []):
		n += 1; still += int(f[13] < 0.24); var turn := atan2(f[2], f[0]); var hit := not _clear(f[3], f[11], turn, 3.0 + f[14] * 8.0, false); stuck += int(hit); camp += int(absf(f[3] - (222 - Sim.N / 2) * Sim.CELL) < 80 and absf(f[11] - (237 - Sim.N / 2) * Sim.CELL) < 52)
	print("WALK %d people, %d around the camp, %d standing, %d walking into a wall" % [n, camp, still, stuck]); bad += int(n == 0 or still > 0 or stuck > 0)
	var differ := func() -> float:
		await RenderingServer.frame_post_draw; var a := vp.get_texture().get_image(); for i in 30: live_frame(1.0 / 60); await get_tree().create_timer(0.017).timeout
		await RenderingServer.frame_post_draw; var b := vp.get_texture().get_image(); var d := 0; var all := 0
		for y in range(0, a.get_height(), 2): for x in range(0, a.get_width(), 2): all += 1; d += int(absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()) > 0.03)
		return 100.0 * d / all
	if args.has("out"): vp.get_texture().get_image().save_png(args.out)
	sim.speed = 1; var going: float = await differ.call(); sim.speed = 0; for i in 5: live_frame(1.0 / 60); await get_tree().process_frame
	var halted: float = await differ.call(); sim.speed = 1; var again: float = await differ.call()
	print("WALK picture changed by %.3f%% running, %.3f%% paused, %.3f%% after going on" % [going, halted, again]); bad += int(halted > going * 0.05 or going < 0.02 or again < going * 0.4)
	print("WALK %s" % ("OK" if bad == 0 else "FAILED")); get_tree().quit()
## Uses the toolbar the way a player does, with real key and mouse events, on a throwaway save.
func _play_check() -> void:
	save_file = "user://city_test.save"; if FileAccess.file_exists(save_file): DirAccess.remove_absolute(save_file)
	var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test.cfg"); begin(); snap = true; _orbit(); var w: Viewport = bar.get_viewport(); vp = w
	world.reparent(self) if off else null; cam.current = true
	var frames := func(n: int) -> void:
		for i in n:
			live_frame(1.0 / 60); glide(1.0 / 60)
			if i % 6 == n % 6 or i == n - 1: await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var see := func(c: Vector2i) -> Vector2: var x := (c.x + 0.5) * Sim.CELL - Sim.HALF; var z := (c.y + 0.5) * Sim.CELL - Sim.HALF; return cam.unproject_position(Vector3(x, ground_y(x, z), z))
	var mouse := func(p: Vector2, down: bool) -> void: w.warp_mouse(p); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = p; e.global_position = p; w.push_input(e)
	# aim through the ray picker itself, since a window without focus has no real mouse
	var miss := 0; for t in 60: var c := Vector2i(200 + t, 225 + t % 30); var p: Vector2 = see.call(c); if bar.pick_ray(cam.project_ray_origin(p), cam.project_ray_normal(p)) != c: miss += 1
	ok.call("the mouse finds the right cell (%d of 60 missed)" % miss, miss <= 3)
	await frames.call(4); key.call(KEY_R); ok.call("R picks up the street tool", bar.tool == "street"); await frames.call(20); ok.call("the planning view fades in", plan_show > 0.9)
	key.call(KEY_ESCAPE); ok.call("Esc puts the tool down and leaves the menu closed", bar.tool == "" and not opt.visible); key.call(KEY_ESCAPE); ok.call("Esc again opens the menu", opt.visible); key.call(KEY_H); ok.call("tools don't answer behind the menu", bar.tool == ""); key.call(KEY_ESCAPE)
	for b in [[KEY_R, Vector2i(224, 262), Vector2i(270, 262)], [KEY_H, Vector2i(228, 264), Vector2i(260, 270)], [KEY_T, Vector2i(228, 250), Vector2i(260, 259)]]:
		key.call(b[0]); mouse.call(see.call(b[1]), true); mouse.call(see.call(b[2]), false); key.call(b[0])
	ok.call("a street joins the avenue", sim.linked[262 * Sim.N + 260] == 1); ok.call("districts are painted", sim.zone[268 * Sim.N + 240] == Sim.HOUSING and sim.zone[255 * Sim.N + 240] == Sim.TRADE)
	key.call(KEY_G); mouse.call(see.call(Vector2i(218, 256)), true); mouse.call(see.call(Vector2i(218, 256)), false); ok.call("a click places an air well", sim.wells.size() == 1); w.warp_mouse(see.call(Vector2i(218, 256))); bar.spot = sim.plot("airwell", Vector2i(218, 256)); ok.call("and a second one there is refused, with the reason", bar.verdict() == "Something is in the way."); key.call(KEY_ESCAPE)
	key.call(KEY_R); mouse.call(see.call(Vector2i(236, 246)), true); mouse.call(see.call(Vector2i(250, 246)), false); key.call(KEY_ESCAPE); bar._read(); ok.call("a road that leads nowhere is reported", bar.said.contains("\"cut\"") and sim.cut_off > 0); sim.order({do = "clear", area = Rect2i(234, 244, 20, 4)})
	key.call(KEY_SPACE); var at := sim.tick; await frames.call(30); ok.call("Space pauses", sim.tick == at and sim.speed == 0); key.call(KEY_SPACE); bar.pace(3); await frames.call(700); ok.call("buildings appear and people move in", sim.houses.size() > 15 and sim.people > 30 and city.items.size() >= sim.houses.size())
	for id in sim.lived:
		if sim.houses[id].kind != Sim.HOUSING: continue
		var h: Dictionary = sim.houses[id]; var mid := sim.middle(h); var was_at := [to.focus, focus]; to.focus = Vector3(mid.x, 0, mid.y); snap = true; await frames.call(12); var p := cam.unproject_position(Vector3(mid.x, ground_y(mid.x, mid.y) + 1.0, mid.y)); mouse.call(p, true); mouse.call(p, false); to.focus = was_at[0]; snap = true; break
	ok.call("a click on a home says who lives there: %s" % bar.tip.text, bar.tip.text.contains("people") and bar.tip.get_parent().visible)
	var bar_ok := true; for b in bar.cells.values() + bar.clocks + [bar.facts.people, bar.facts.store]: var r: Rect2 = b.get_global_rect(); bar_ok = bar_ok and w.get_visible_rect().encloses(r)
	ok.call("the whole toolbar fits the window", bar_ok); ok.call("the store and the wants show as lines", bar.store.size.x > 5.0 and bar.bars.homes.size.x + bar.bars.trade.size.x + bar.bars.industry.size.x > 2.0)
	bar.pace(0); await frames.call(240); var lined := true
	for id in sim.houses: lined = lined and city.items.has(id) and city.items[id].lift == 0.0
	ok.call("what is drawn matches the rules, and everything has finished rising", lined and city.items.size() == sim.houses.size() + 1 and city.moving.is_empty())
	var n := sim.houses.size(); var was := var_to_bytes(sim.save()); save_city(); bar.hold("clear"); sim.order(bar.command(Vector2i(212, 248), Vector2i(262, 276))); await frames.call(130); ok.call("clearing empties the ground", sim.houses.size() == 6 and city.items.size() == 7)
	var roofs_left := 0; for i in range(228, 260): if city.roofs.at((i + 0.5) * Sim.CELL - Sim.HALF, (268.5) * Sim.CELL - Sim.HALF) > 0.01: roofs_left += 1
	ok.call("no shade is left behind", roofs_left == 0)
	start_over(load_city().city); await frames.call(4); ok.call("loading brings the city back exactly", sim.houses.size() == n and var_to_bytes(sim.save()) == was and city.items.size() == n + 1)
	opt.open(true); opt._fresh(); ok.call("one press on New city only asks", sim.houses.size() == n); opt._fresh(); await frames.call(4); ok.call("the second starts from bare rock", sim.houses.size() == 6 and not opt.visible)
	DirAccess.remove_absolute(save_file); DirAccess.remove_absolute("user://settings_test.cfg"); print("PLAY OK" if bad[0] == 0 else "PLAY: %d FAILED" % bad[0]); get_tree().quit()
## Spice and the worm the way a player meets them, with real clicks and keys:  bench=desert
func _desert_check() -> void:
	save_file = "user://city_test2.save"; if FileAccess.file_exists(save_file): DirAccess.remove_absolute(save_file)
	var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test2.cfg"); begin(); var w: Viewport = bar.get_viewport(); vp = w; world.reparent(self) if off else null; cam.current = true; var d := sim.sands
	var frames := func(n: int) -> void:
		for i in n:
			live_frame(1.0 / 60); glide(1.0 / 60)
			if i % 6 == n % 6 or i == n - 1: await get_tree().process_frame
	var key := func(c: int) -> void: for down in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = down; w.push_input(e)
	var click := func(p: Vector2) -> void: for down in [true, false]: w.warp_mouse(p); var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = down; e.position = p; e.global_position = p; w.push_input(e)
	var see := func(x: float, z: float, up := 0.0) -> Vector2: return cam.unproject_position(Vector3(x, land_y(x, z) + up, z))
	var until := func(n: int, yes: Callable) -> bool:
		for i in n:
			live_frame(1.0 / 60); glide(1.0 / 60)
			if i % 6 == 0: await get_tree().process_frame
			if yes.call(): return true
		return false
	var button := func(words: String) -> Button:
		for b in bar.find_children("*", "Button", true, false):
			if b.text.begins_with(words) and b.is_visible_in_tree(): return b
		return null
	var press := func(b: Button) -> bool:
		if b == null: return false
		click.call(b.get_global_rect().get_center()); await frames.call(1); return true
	var clear_ := func(p: Vector2) -> bool: return p.x > 20 and p.x < w.get_visible_rect().size.x - 20 and p.y > w.get_visible_rect().size.y * 0.22 and p.y < w.get_visible_rect().size.y * 0.80 # not under the interface
	d.wake = 1e9; sim.dry_at = 1 << 40; sim.storm_at = 1 << 40; ok.call("the purse and the worm show at the top", bar.facts.money.text.begins_with("5,0") and bar.facts.worm.text == "Far away"); sim.order({do = "road", kind = 1, a = Vector2i(224, 262), b = Vector2i(272, 262)}); await frames.call(10)
	var m := sim.money; key.call(KEY_P); click.call(see.call((246.5) * 4 - 896, 254.5 * 4 - 896)); ok.call("P and a click build a spice works, and it is paid for", sim.yards.size() == 1 and m - sim.money > 1900.0); key.call(KEY_ESCAPE); await frames.call(30)
	var r: Dictionary = d.rigs[0]; var u: Dictionary = desert.units[r.id]; var p: Dictionary = d.ships[0]; var sh: Dictionary = desert.units[p.id]; var fl: Dictionary = desert.units[d.flyers[0].id]
	ok.call("its ship rests on it, with the harvester in the pit", sh.fly[0].visible and absf(sh.y - sh.deck) < 0.1 and absf(u.rig[0].position.y - sh.fly[0].position.y + DesertView.HANG) < 0.1); ok.call("the flyer stands on its perch with folded wings", fl.fold > 0.95 and absf(fl.pos.y - sh.deck + DesertView.DECK - DesertView.PERCH.y) < 0.2)
	bar._read(); ok.call("the game says a harvester is waiting, with a button", bar.said.contains("waiting") and await press.call(button.call("Choose it")) and bar.tool == "scout"); await frames.call(90); var room := w.get_visible_rect(); ok.call("the camera swings out until the fields are in view", d.fields.any(func(f): return room.has_point(see.call(f.x, f.z))))
	var best: Dictionary = {}
	for f in d.fields: if clear_.call(see.call(f.x, f.z)) and (best.is_empty() or f.z > best.z): best = f
	key.call(KEY_ESCAPE); key.call(KEY_O); ok.call("O picks up the scout", bar.tool == "scout"); ok.call("the mouse finds a field", bar.field_at(see.call(best.x, best.z)) == best.id); click.call(see.call(best.x, best.z)); ok.call("a click sends the flyer and puts the tool down", d.flyers[0].field == best.id and bar.tool == "")
	sim.speed = 2; var step := [0.0]; var was := [Vector3.ZERO]; var low := [1e9]
	var watch := func(q: Dictionary, stop: Callable) -> bool:
		if q.has("last"):
			if was[0] != Vector3.ZERO: step[0] = maxf(step[0], was[0].distance_to(q.last))
			was[0] = q.last; low[0] = minf(low[0], q.last.y - land_y(q.last.x, q.last.z))
		return stop.call()
	ok.call("it finds the veins", await until.call(2400, func(): return watch.call(fl, func(): return best.seen))); ok.call("flying smoothly, well above the sand (%.0f m; largest step in a frame %.1f m)" % [low[0], step[0]], low[0] > 8.0 and step[0] < 9.5); await frames.call(100); ok.call("the veins show in the sand", desert.known.get(best.id, 0.0) == 1.0)
	key.call(KEY_N); to.focus = Vector3(best.x, 0, best.z); to.dist = 620.0; await frames.call(80); var wish: Button = button.call("Ships stay beside them"); ok.call("the harvest tool has a tick for ships that stay", wish != null and not d.beside); var there: Vector2 = wish.global_position; var move := InputEventMouseMotion.new(); move.position = wish.get_global_rect().get_center(); move.global_position = move.position; w.push_input(move); await frames.call(3)
	ok.call("it says what it does, and stays put while the words change", bar.tip.text.begins_with("Ticked") and wish.global_position.distance_to(there) < 1.0); await press.call(wish); await frames.call(3); ok.call("a click sets it, and sends nobody", d.beside and not r.out and bar.tool == "harvest")
	var at := Vector2(best.x - 18.0, best.z + 12.0); click.call(see.call(at.x, at.y)); ok.call("a click sets the harvester's spot, within a few metres", r.out and Vector2(r.tx, r.tz).distance_to(at) < 6.0); ok.call("and it is chosen, so its orders are at hand", bar.tool == "" and bar.chosen_rig == r.id)
	step[0] = 0.0; was[0] = Vector3.ZERO; low[0] = 1e9; ok.call("the ship takes it there, without a jump", await until.call(2400, func(): return watch.call(u, func(): return r.state == Sands.WORK)) and step[0] < 7.0 and low[0] > -18.0); print("  largest step %.1f m, lowest %.1f m" % [step[0], low[0]]); await frames.call(60)
	ok.call("it stands on the sand", absf(u.last.y - land_y(r.x, r.z)) < 0.6 and Vector2(u.last.x - r.x, u.last.z - r.z).length() < 3.0); sim.speed = 1; to.focus = Vector3(r.x, 0, r.z); to.dist = 420.0; await frames.call(60)
	ok.call("and the ship that brought it stays beside it", p.near == r.id and await until.call(600, func(): return p.state == Sands.AIR and Vector2(p.x - r.x, p.z - r.z).length() < 50.0)); sim.order({do = "beside", on = false}); ok.call("until that is switched off", await until.call(60, func(): return p.near == 0))
	click.call(see.call(r.x + 45.0, r.z)); ok.call("a click on the sand steers it", r.path.size() == 1 and absf(r.path[0].x - r.x - 45.0) < 8.0 and bar.chosen_rig == r.id); await frames.call(3); ok.call("the line says what it does: %s" % bar.tip.text, bar.tip.text.begins_with("Harvester 1. ") and bar.tip.text.contains("spice, worth"))
	key.call(KEY_ESCAPE); ok.call("Esc lets go of it, without the menu", bar.chosen_rig == 0 and not opt.visible); var start: Vector2 = see.call(r.x, r.z, 7.0); var before: Vector3 = to.focus
	for i in 7:
		var q: Vector2 = start if i == 0 else see.call(r.x + 14.0 * i, r.z - 8.0 * i); w.warp_mouse(q)
		if i == 0: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; e.position = q; e.global_position = q; w.push_input(e)
		else: var e := InputEventMouseMotion.new(); e.position = q; e.global_position = q; e.relative = Vector2(9, 3); e.button_mask = MOUSE_BUTTON_MASK_LEFT; w.push_input(e)
	var up := InputEventMouseButton.new(); up.button_index = MOUSE_BUTTON_LEFT; up.pressed = false; up.position = see.call(r.x + 84.0, r.z - 48.0); up.global_position = up.position; w.push_input(up)
	ok.call("dragging from it draws a route (%d points), and the camera stays" % r.path.size(), r.path.size() >= 4 and bar.chosen_rig == r.id and to.focus.distance_to(before) < 1.0); var x0: float = r.x; ok.call("it follows the route, and gathers", await until.call(900, func(): return r.x > x0 + 14.0) and r.load > 1.0); var wb: Button = button.call("Ship waits beside it: off"); print("    ", wb and wb.get_global_rect(), " ", w.get_visible_rect(), " ", p.near)
	ok.call("the ship can be told to wait", await press.call(button.call("Ship waits beside it: off")) and p.near == r.id); ok.call("and does", await until.call(3000, func(): return p.state == Sands.AIR and Vector2(p.x - r.x, p.z - r.z).length() < 50.0)); ok.call("lying still", await press.call(button.call("Lie still")) and r.still); await frames.call(4); ok.call("and starting again", await press.call(button.call("Start again")) and not r.still)
	key.call(KEY_K); ok.call("K picks up the thumper", bar.tool == "thumper"); m = sim.money; click.call(see.call(r.x + 40.0, r.z + 45.0)); ok.call("a click sends one out, and it is paid for", m - sim.money == Sands.THUMP and d.flyers[0].job == "thump" and bar.tool == ""); ok.call("it stands and beats", await until.call(1500, func(): return d.thumpers.size() == 1 and desert.units.has(d.thumpers[0].id) and desert.units[d.thumpers[0].id].beat > 2)); d.thumpers.clear(); d.worm = {}
	sim.order({do = "near", rig = r.id, on = false}); d.field(r.field).seen = true; sim.order({do = "scout", field = r.field}); await until.call(1500, func(): return d.flyers[0].state == Sands.WATCH); r.load = 20.0; r.called = false; r.still = false; sim.order({do = "drive", rig = r.id, x = best.x, z = best.z}); await until.call(1500, func(): return p.state == Sands.DOCKED)
	sim.speed = 3; d.noise = 5.0; d.wake = 0.1; d.rest = 0; await frames.call(3); ok.call("the worm comes, and time slows", d.worm.size() > 0 and sim.speed == 1); d.worm.shy = false; d.worm.seen = true; bar.hold("") if false else null; bar._read(); await frames.call(2); ok.call("the warning offers ways out: %s" % sim.news()[0][2], bar.said.contains("worm") and button.call("Call it back  (Z)") != null and button.call("Lie still") != null)
	d.worm.x = r.x; d.worm.z = r.z + 900.0; var asked: Button = button.call("Call it back  (Z)"); await frames.call(330); bar._read(); ok.call("the button stays put while the seconds count down", is_instance_valid(asked) and asked.is_inside_tree()); ok.call("the sand rises behind it", desert.trail.size() > 3 and desert.alive > 3); ok.call("pressing it calls the ship", await press.call(asked) and r.called); ok.call("it gets away", await until.call(4000, func(): return r.state == Sands.RIDE) and d.lost == 0); ok.call("and comes home", await until.call(4000, func(): return r.state == Sands.HOME))
	d.worm = {}; d.rest = 0; d.noise = 0.0; d.wake = 1e9; sim.speed = 3; sim.order({do = "send", field = best.id}); ok.call("it can be sent again", await until.call(3000, func(): return r.state == Sands.WORK)); await until.call(3000, func(): return p.state == Sands.DOCKED); d.noise = 1e10; await frames.call(2); d.worm.shy = false; r.load = 0.0; sim.speed = 3; var top := [-1e9]
	var rise := func(yes: Callable) -> bool: top[0] = maxf(top[0], desert.worm.position.y + 165.0 if desert.worm.visible else -1e9); return yes.call()
	ok.call("left alone, the worm takes it", await until.call(3000, func(): r.called = false; return rise.call(func(): return d.lost == 1))); await until.call(200, func(): return rise.call(func(): return false)); ok.call("it rose above the sand (%.0f m)" % top[0], top[0] > 25.0); bar._read(); ok.call("the game says what was lost", bar.said.contains("eaten"))
	sim.speed = 3; await until.call(3000, func(): return d.worm.is_empty()); await frames.call(1200); ok.call("the sand closes again, and nothing is left over", desert.pit.w == 0.0 and desert.alive == 0 and not desert.worm.visible and desert.units.size() == 2)
	bar.chosen_rig = 0; bar.chosen_field = 0; bar.chosen = sim.yards[0]; sim.money = 5000.0; bar._paint(); await frames.call(12); ok.call("the works sells another, at half price after the last is lost", await press.call(button.call("Buy a harvester (600)")) and d.rigs.size() == 1); await frames.call(12); ok.call("the works stays chosen after a purchase", bar.chosen == sim.yards[0] and bar.chosen_field == 0); sim.money = 200000.0; Town.left = {}; Town._fresh(sim); Town.left.looked = {}; ok.call("a citadel is built", sim.order({do = "place", piece = "citadel", at = Town.find(sim, "citadel")}) > 0); bar.chosen = sim.civics[-1]; bar._paint(); await frames.call(6); ok.call("its panel has a tick for thumpers, on the screen", button.call("Send thumpers") != null and w.get_visible_rect().encloses(button.call("Send thumpers").get_global_rect())); await press.call(button.call("Send thumpers")); await frames.call(3); ok.call("a click sets it", d.decoys and bar.chosen == sim.civics[-1]); start_over(sim.save()); await frames.call(5); ok.call("a loaded city shows its machines", desert.units.size() == 3)
	var bar_ok := true
	for b in bar.cells.values() + bar.clocks: bar_ok = bar_ok and w.get_visible_rect().encloses(b.get_global_rect())
	ok.call("the longer toolbar fits the window", bar_ok)
	DirAccess.remove_absolute(save_file); DirAccess.remove_absolute("user://settings_test2.cfg"); print("DESERT PLAY OK" if bad[0] == 0 else "DESERT PLAY: %d FAILED" % bad[0]); get_tree().quit()
## Frame times while a town grows at the fastest speed, at 4K, with the view from a playing height.
func _grow_check() -> void: # pace=0 holds the city still, to compare
	var turn := 0; var slow := []
	sim.speed = int(args.get("pace", "3")); var ts: Array[float] = []; var work: Array[float] = []; var rid := vp.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var secs := float(args.get("secs", "24")); var gpu := 0.0
	_pose(0.35, 0.6, float(args.get("dist", "520")), Vector3(0, 0, 110)); for i in 40: await get_tree().process_frame
	var t0 := Time.get_ticks_usec(); var last := t0
	while Time.get_ticks_usec() - t0 < secs * 1e6:
		var a := Time.get_ticks_usec(); live_frame((a - last) / 1e6); var b := Time.get_ticks_usec(); if sim.tick / 100 != turn: turn = sim.tick / 100; sim.money = 1e6; Town.water(sim); Town.spice(sim)
		a += Time.get_ticks_usec() - b; work.append((Time.get_ticks_usec() - a) / 1000.0); yaw += 0.0003; _orbit(); await get_tree().process_frame; ts.append((a - last) / 1000.0); slow.append([ts[-1], (a - t0) / 1e6, sim.sands.rigs.map(func(q): return q.state), desert.alive]); last = a; gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	slow.sort_custom(func(a, b): return a[0] > b[0]); for x in slow.slice(0, 10): print("SLOW %.1f ms at %.2f s  harvesters %s  trail %d" % x)
	ts.sort(); work.sort(); var sum := 0.0; for t in ts: sum += t
	print("GROW %d buildings  frame avg %.2f  p99 %.2f  worst %.1f ms | rules and rebuilding: median %.2f  p99 %.2f  worst %.1f ms | gpu %.2f" % [sim.houses.size(), sum / ts.size(), ts[int(ts.size() * 0.99)], ts[-1], work[work.size() / 2], work[int(work.size() * 0.99)], work[-1], gpu / ts.size()])
	for c in cost: print("COST %-8s mean %.2f  worst %.1f ms" % [c, cost[c][0] / 1000.0 / cost[c][2], cost[c][1] / 1000.0])
	get_tree().quit()
## Frame times at 4K while the worm comes up under a harvester, close to the camera, dust and all:  bench=attack
func _attack_check() -> void:
	if args.has("parts"): await _attack_parts(); return
	for k in int(args.get("settle", "60")): live_frame(1.0 / 60); _orbit(); await get_tree().process_frame # let the game settle first, as it does for a player
	_stage("hunt")
	if args.has("again"): var kept := sim.save(); await _attack_once(); start_over(kept); snap = true; for k in 60: await get_tree().process_frame # the first attack of a session has things to load; time the second
	for k in 50: live_frame(1.0 / 60); _pose(0.6, 0.30, float(args.get("dist", "330")), staged); _orbit(); await get_tree().process_frame # setting the scene blocks the window for seconds, and macOS then holds back a frame or two
	cost.clear(); var held := 0.0; var ts := []; var last := 0; var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < 18e6:
		var a := Time.get_ticks_usec(); live_frame((a - last) / 1e6 if last else 1.0 / 60); var mid := Time.get_ticks_usec(); _pose(0.6, 0.30, float(args.get("dist", "330")), staged); _orbit(); await get_tree().process_frame
		var own: float = held; held = (mid - a) / 1000.0
		if last: ts.append([(a - last) / 1000.0, (a - t0) / 1e6, sim.sands.worm.get("state", "gone"), desert.alive, own, sim.sands.worm.get("t", -1)])
		last = a
	for want in ["hunt", "strike", "gone"]:
		var part := ts.filter(func(x): return x[2] == want and x[1] > 0.5).map(func(x): return x[0]); part.sort(); if part.is_empty(): continue
		var sum := 0.0; for x in part: sum += x
		print("ATTACK %-6s %4d frames  avg %.2f  p99 %.2f  worst %.1f ms" % [want, part.size(), sum / part.size(), part[int(part.size() * 0.99)], part[-1]])
	ts.sort_custom(func(x, y): return x[0] > y[0]); for x in ts.slice(0, 4): print("SLOW %.1f ms at %.2f s  %s  trail %d  own work %.1f ms  worm t %.0f" % x)
	for c in cost: if cost[c][1] > 3000.0: print("SLOW part: %s, worst %.1f ms" % [c, cost[c][1] / 1000.0])
	get_tree().quit()
func _attack_once() -> void:
	var u0 := Time.get_ticks_usec(); while Time.get_ticks_usec() - u0 < 18e6: live_frame(1.0 / 60); _pose(0.6, 0.30, float(args.get("dist", "330")), staged); _orbit(); await get_tree().process_frame
## Harvesters from three works for days on end: does a ship ever leave a works through its walls, or anything jump or sink into the ground?  bench=berths
## Milestones the way a player meets them, with real clicks and keys:  bench=miles rank=0 [save=a_copy.save] [out=folder for pictures]
func _miles_check() -> void:
	save_file = args.get("save", "user://no_such.save"); var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test4.cfg"); begin(); save_file = "user://no_such.save"; snap = true; _orbit(); var w: Viewport = bar.get_viewport(); vp = w; world.reparent(self) if off else null; cam.current = true
	var frames := func(n: int) -> void: for i in n: live_frame(1.0 / 60); glide(1.0 / 60); if i % 6 == n % 6 or i == n - 1: await get_tree().process_frame; await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var press := func(b: Control) -> void: var p: Vector2 = b.get_global_rect().get_center(); for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var words := func(at: Node) -> String: return " / ".join(at.find_children("*", "Label", true, false).map(func(l): return l.text))
	var shot := func(n: String) -> void: if args.has("out"): await get_tree().process_frame; await get_tree().process_frame; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, n])
	var fits := func() -> bool: return bar.cells.values().all(func(b): return w.get_visible_rect().encloses(b.get_global_rect())) and (bar.miles.how == "" or w.get_visible_rect().encloses(bar.miles.get_child(0).get_child(0).get_global_rect()))
	await frames.call(10)
	if args.has("save"):
		ok.call("an older city is told about its stage: %s" % words.call(bar.miles).left(240), bar.miles.how == "older" and sim.stage > 0); ok.call("it all fits", fits.call()); await shot.call("older"); key.call(KEY_ESCAPE); ok.call("Esc closes it, and only it", bar.miles.how == "" and not opt.visible); await frames.call(30); ok.call("and it stays closed", bar.miles.how == "")
		print("MILES OK" if bad[0] == 0 else "MILES: %d FAILED" % bad[0]); get_tree().quit(); return
	ok.call("a camp's toolbar is short: %s" % ", ".join(bar.cells.keys()), bar.cells.size() == 8 and not bar.cells.has("trade")); ok.call("no panel at the start", bar.miles.how == "")
	key.call(KEY_T); ok.call("a locked key says when it opens: %s" % bar.tip.text, bar.tool == "" and bar.tip.text.contains("Outpost") and bar.tip.is_visible_in_tree())
	key.call(KEY_M); await frames.call(3); ok.call("M shows what is next: %s" % words.call(bar.miles).left(200), bar.miles.how == "look"); await shot.call("look"); ok.call("it fits", fits.call()); key.call(KEY_M); ok.call("and M closes it", bar.miles.how == "")
	press.call(bar.facts.rank.get_parent()); await frames.call(3); ok.call("so does a click on the stage", bar.miles.how == "look"); key.call(KEY_ESCAPE); ok.call("Esc closes it", bar.miles.how == "" and not opt.visible)
	Town.plan(sim); Town.nerve = 0.0; Town.grow(sim, 1500)
	sim.money = 9000.0; if sim.yards.is_empty(): sim.order({do = "place", piece = "spiceworks", at = Town.YARDS[0]})
	sim.sands.hauled = 200.0; sim.people = Stages.LIST[1].people + 5; sim.speed = 3; await frames.call(80); ok.call("the milestone is announced (stage %d, %d people): %s" % [sim.stage, sim.people, words.call(bar.miles).left(200)], sim.stage == 1 and bar.miles.how == "reached" and sim.speed == 1); ok.call("trade, cisterns and thumpers appear", bar.cells.has("trade") and bar.cells.has("cistern") and bar.cells.has("thumper") and not bar.cells.has("avenue")); await shot.call("reached")
	press.call(bar.miles.find_children("*", "Button", true, false)[0]); await frames.call(3); ok.call("Carry on closes it", bar.miles.how == ""); key.call(KEY_T); ok.call("and Trade can be picked up", bar.tool == "trade"); key.call(KEY_T)
	key.call(KEY_R); await frames.call(30); bar.from = Vector2i(224, 262); bar.spot_at.x = -1; ok.call("the land beyond the line is refused with a reason", not sim.inside(224, 350) and sim.plot("airwell", Vector2i(224, 350)).why == "land"); key.call(KEY_ESCAPE)
	sim.stage = 5; sim.money = 300000.0; sim.people = 900; await frames.call(3); ok.call("at the end all sixteen tools fit the screen", bar.cells.size() == 16 and fits.call()); await shot.call("all")
	for j in 5: opt.choose(6, j); await frames.call(3); var top_: Rect2 = bar.lintel.get_global_rect(); ok.call("Interface size %s: toolbar, top bar and panel all fit (labels %d high)" % [Settings.ROWS[6][2][j], bar.tip.size.y], fits.call() and not bar.miles.get_child(0).get_child(0).get_global_rect().intersects(bar.cells.street.get_global_rect()) and top_.position.x >= 0.0 and top_.end.x <= w.get_visible_rect().end.x and bar.miles.how != "")
	opt.choose(6, 2); await frames.call(3); bar.miles.shut()
	for p in ["shiphall", "citadel"]: Town.left.looked = {}; var at := Town.find(sim, p); ok.call("room for a %s" % p, at.x >= 0 and sim.order({do = "place", piece = p, at = at}) > 0)
	await frames.call(30); var hall: int = sim.civics.filter(func(q): return sim.houses[q].piece == "shiphall")[0]; var ship: Dictionary = sim.sands.ships.filter(func(q): return q.home == hall)[0]; var mid := sim.middle(sim.houses[hall]); var u: Dictionary = desert.units[ship.id]; ok.call("the second ship stands in its own hall", Vector2(u.last.x - mid.x, u.last.z - mid.y).length() < 1.0)
	bar.chosen = sim.civics[-1]; bar._paint(); ok.call("the Citadel gives orders to all fleets: %s" % ", ".join(bar.acts.get_children().map(func(b): return b.text)), bar.acts.get_child_count() == 5); await frames.call(2); press.call(bar.acts.get_child(1)); await frames.call(3); ok.call("a click passes them on", sim.yards.all(func(y): return sim.houses[y].get("orders", 0) == 1))
	bar.chosen = sim.yards[0]; bar._paint(); await frames.call(2); var o: Array = bar.acts.get_children().filter(func(b): return b.text.begins_with("Orders")); ok.call("a spice works shows its own: %s" % o[0].text, o[0].text.contains("near the rock")); press.call(o[0]); await frames.call(3); ok.call("and changes them", sim.houses[sim.yards[0]].orders == 2); sim.speed = 3; await frames.call(500); ok.call("then the fleet works by itself", sim.sands.flyers.any(func(f): return f.state != Sands.IN) or sim.sands.rigs.any(func(r): return r.out or r.state != Sands.HOME))
	print("MILES OK" if bad[0] == 0 else "MILES: %d FAILED" % bad[0]); get_tree().quit()
## The start menu, worked with real clicks and keys on a copy of a city:  bench=title save=a_copy.save [out=folder]
func _title_check() -> void:
	save_file = args.save; var bad := [0]; var ok := func(what: String, yes: bool) -> void: print("  %s  %s" % ["pass" if yes else "FAIL", what]); bad[0] += 0 if yes else 1
	menu("user://settings_test5.cfg"); begin(); snap = true; _orbit(); var w: Viewport = bar.get_viewport(); vp = w; world.reparent(self) if off else null; cam.current = true; var sky0 := realm.sky; var to0 := to.duplicate(); title.open(true)
	var frames := func(secs: float) -> void: var t := Time.get_ticks_msec(); while Time.get_ticks_msec() - t < secs * 1000.0: play(1.0 / 60); Engine.max_fps = 0; await get_tree().process_frame
	var key := func(c: int) -> void: for d in [true, false]: var e := InputEventKey.new(); e.keycode = c; e.pressed = d; w.push_input(e)
	var press := func(b: Control) -> void: var p: Vector2 = b.get_global_rect().get_center(); for d in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = d; e.position = p; e.global_position = p; w.push_input(e)
	var shot := func(n: String) -> void: if args.has("out"): await get_tree().process_frame; await get_tree().process_frame; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [args.out, n])
	var all := func() -> Array: return title.items.map(func(b): return b.text)
	var was := FileAccess.get_md5(save_file); var tick := sim.tick; var n := sim.houses.size(); var clock_ := film_clock; await frames.call(1.5)
	ok.call("it opens on Continue: %s" % ", ".join(all.call()), title.on and title.visible and title.row == 0 and title.items.size() == 5 and not bar.visible and preset == "low"); ok.call("everything fits", title.items.all(func(b): return w.get_visible_rect().encloses(b.get_global_rect()))); await shot.call("title")
	ok.call("the city waits, its people walk on", sim.tick == tick and film_clock > clock_); save_city(); ok.call("nothing is written meanwhile", FileAccess.get_md5(save_file) == was)
	key.call(KEY_R); key.call(KEY_M); key.call(KEY_ESCAPE); ok.call("the city's keys and Esc do nothing here", bar.tool == "" and bar.miles.how == "" and not opt.visible)
	key.call(KEY_DOWN); key.call(KEY_DOWN); key.call(KEY_DOWN); ok.call("the arrows move the choice", title.row == 3); key.call(KEY_ENTER); await frames.call(0.2); var words: Array = opt.find_children("*", "Button", true, false).map(func(b): return b.text); ok.call("Enter opens Settings, with only a way back", opt.visible and "Back" in words and not "New city" in words and not "Main menu" in words); await shot.call("title_settings")
	key.call(KEY_ESCAPE); ok.call("Esc goes back to the start menu", title.on and not opt.visible)
	press.call(title.items[1]); await frames.call(0.3); ok.call("one press on New city only asks: %s" % title.items[1].text, title.on and sim.houses.size() == n and title.sure)
	press.call(title.items[0]); await frames.call(2.2); ok.call("Continue brings back the light, the camera and the bars", not title.on and not title.visible and bar.visible and held == "" and absf(realm.sky - sky0) < 0.05 and to == to0 and absf(dist - to.dist) < 1.0 and sim.houses.size() == n); await frames.call(0.5); ok.call("and time runs", sim.tick > tick or sim.speed == 0); await shot.call("city")
	bar.miles.shut(); key.call(KEY_ESCAPE); await frames.call(0.2); var b: Array = opt.find_children("*", "Button", true, false).filter(func(q): return q.text == "Main menu"); ok.call("Esc shows Settings with a Main menu button", opt.visible and b.size() == 1); await shot.call("settings")
	press.call(b[0]); await frames.call(1.8); ok.call("which saves and goes back to the start", title.on and not opt.visible and FileAccess.get_md5(save_file) != was and not bar.visible)
	press.call(title.items[1]); await frames.call(0.2); press.call(title.items[1]); await frames.call(2.4); ok.call("two presses on New city start from bare rock (%d buildings, day %d)" % [sim.houses.size(), sim.day()], not title.on and bar.visible and sim.houses.size() == 6 and sim.day() == 1 and preset == "day"); await shot.call("fresh")
	saved = false; title.open(); await frames.call(1.8); ok.call("with no city yet there is no Continue: %s" % ", ".join(all.call()), title.items.size() == 4); press.call(title.items[0]); await frames.call(2.0); ok.call("and New city goes straight in", not title.on and sim.houses.size() == 6)
	print("TITLE OK" if bad[0] == 0 else "TITLE: %d FAILED" % bad[0]); get_tree().quit()
## What the interface costs at 4K, in the same view with and without it:  bench=ui game=1 ticks=5200
func _ui_check() -> void:
	opt = Settings.new("user://settings_test.cfg"); world.add_child(opt); bar = Builder.new(self); world.add_child(bar); sim.speed = 1; _pose(0.6, 0.3, 420.0, Vector3(0, 0, 40)); _orbit(); var rid := vp.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var got := {}
	for turn in 3: for what in ["none", "bars", "milestones"]:
		bar.visible = what != "none"; if what == "milestones": bar.miles.open("reached")
		else: bar.miles.shut()
		for i in 30: live_frame(1.0 / 60); await get_tree().process_frame
		var a: Array = got.get_or_add(what, []); for i in 150: var t := Time.get_ticks_usec(); live_frame(1.0 / 60); await get_tree().process_frame; a.append([(Time.get_ticks_usec() - t) / 1000.0, RenderingServer.viewport_get_measured_render_time_gpu(rid)])
	for what in got: var all: Array = got[what].map(func(q): return q[0]); all.sort(); var g: Array = got[what].map(func(q): return q[1]); g.sort(); print("UI %-11s frame %.2f ms (worst %.1f)  graphics %.2f ms" % [what, all[all.size() / 2], all[-1], g[g.size() / 2]])
	get_tree().quit()
func _berth_check() -> void:
	_stage("home"); sim.money = 1e5; for q in 2: sim.order({do = "place", piece = "spiceworks", at = Town.YARDS[q + 1]})
	if args.has("halls"): for q in 3: var at := Town.find(sim, "shiphall"); if at.x >= 0: sim.order({do = "place", piece = "shiphall", at = at}); Town.left.looked = {}
	for y in sim.yards: for k in 3: sim.order({do = "rig", yard = y})
	print("BERTH ships ", sim.sands.ships.size()); var d := sim.sands; d.wake = 1e9; d.noise = 0.0; var hit := 0; var walls := 0; var landed := 0; var n := 0; var rows := {}; var was := {}; var jump := 0.0; Town.most = 9; var under := 0; var touch := {}
	for speed in [1, 2, 3]:
		for i in [4200, 3000, 2400][speed - 1]:
			sim.speed = speed; live_frame(1.0 / 30); n += 1
			if i % 10 == 0:
				for f in d.fields: f.seen = true; f.left = maxf(f.left, 400.0)
				Town.sorties(sim, d.fields)
				for r in d.rigs: if r.state == Sands.WORK and r.load > 40.0 and not r.called: sim.order({do = "back", rig = r.id})
			if i % 300 == 0: await get_tree().process_frame
			for id in desert.units:
				var u: Dictionary = desert.units[id]; if not u.has("last") or not u.parts[0][0].visible: continue
				var far: float = was[id].distance_to(u.last) if was.has(id) else 0.0; was[id] = u.last; if u.kind != "rig" or d.rig(id).get("state", 0) != Sands.HOME: if far > 9.0 * [1.0, 3.0, 8.0][speed - 1]: jump = maxf(jump, far); rows["jump %s %d m, state %d, speed %d" % [u.kind, far, _state(d, id), speed]] = 1
				if u.kind == "flyer" and u.last.y < land_y(u.last.x, u.last.z) + 3.0: under += 1
				if u.kind != "ship": continue
				var y := sim.middle(sim.houses[_by(d.ships, id).home]); var off := Vector2(u.last.x - y.x, u.last.z - y.y).length(); var up: float = u.last.y - u.deck
				if off > 1.5 and off < 58.0 and up < DesertView.RISE - 5.0: walls += 1; rows["low %d m up, %d m out, state %d, speed %d" % [snappedf(up, 5), snappedf(off, 10), _state(d, id), speed]] = 1
				if d.rig(_by(d.ships, id).rig).is_empty() == false and _state(d, id) == Sands.DOCKED: landed += 1
				for other in desert.units: if other > id and desert.units[other].kind == "ship" and desert.units[other].has("last") and Vector2(u.last.x - desert.units[other].last.x, u.last.z - desert.units[other].last.z).length() < 40.0 and absf(u.last.y - desert.units[other].last.y) < 12.0: hit += 1; var pair := "touch states %d %d" % [_state(d, id), _state(d, other)]; touch[pair] = touch.get(pair, 0) + 1
			if d.fields.size() < 3: d._blow(sim, sim.chance.randf(), sim.tick)
	for k in rows.keys().slice(0, 24): print("BERTH ", k)
	print("BERTH ", touch); print("BERTHS %d frames, %.0f spice hauled, through the walls %d, two ships touching in %d frames, flyer too low %d, biggest jump %.0f m" % [n, d.hauled, walls, hit, under, jump]); get_tree().quit()
func _by(list: Array, id: int) -> Dictionary:
	for q in list: if q.id == id: return q
	return {}
func _state(d: Sands, id: int) -> int: return _by(d.rigs + d.ships + d.flyers, id).get("state", -1)
## What each part of the attack costs, on a frozen scene:  bench=attack parts=1
func _attack_parts() -> void:
	_stage("strike"); _pose(0.6, 0.30, float(args.get("dist", "330")), staged); _orbit(); for i in 60: await get_tree().process_frame
	var ground := func(names: Array, on: bool) -> void:
		for m in soil:
			for n in names:
				if not on: m.set_meta(n, m.get_shader_parameter(n))
				m.set_shader_parameter(n, m.get_meta(n) if on else Vector4.ZERO if n == "pit" else 0)
	var parts := {all = func(_on): pass, dust = func(on): desert.cloud.visible = on, worm = func(on): desert.worm.visible = on, moved_sand = func(on): ground.call(["worm_n", "pit"], on), spice = func(on): ground.call(["spice_n"], on), cast = func(on): ground.call(["cast_n"], on), sun_shadow = func(on): sun.shadow_enabled = on}
	var sum := {}
	for turn in 3:
		for k in parts:
			parts[k].call(false); for i in 6: await get_tree().process_frame
			var a := Time.get_ticks_usec(); for i in 40: await get_tree().process_frame
			sum[k] = sum.get(k, 0.0) + (Time.get_ticks_usec() - a) / 40000.0 / 3.0; parts[k].call(true)
	for k in sum: print("PART without %-11s %.2f ms  (%+.2f)" % [k, sum[k], sum[k] - sum.all])
	get_tree().quit()
func _bench() -> void:
	if args.bench == "ultra": UltraTrial.run(self); return
	if args.bench == "sound": SoundTrial.run(self); return
	if args.bench == "miles": _miles_check(); return
	if args.bench == "title": _title_check(); return
	if args.bench == "planet": _planet_check(); return
	if args.bench == "refuge": _refuge_check(); return
	if args.bench == "convoy": _convoy_check(); return
	if args.bench == "folk": _folk_check(); return
	if args.bench == "quit": # close in the middle of everything that runs aside; must not crash
		save_file = args.save; menu("user://settings_test6.cfg"); begin(); for j in [2, 3]: globe.need(j)
		heat_task = WorkerThreadPool.add_task(read_heat); print("COOP quitting"); farewell(); get_tree().quit(); return
	if args.bench == "coop": _coop_check(); return
	if args.bench == "glide": save_file = args.save; _glide_run(); return
	if args.bench == "rush": save_file = args.save; _rush(); return
	if args.bench == "skyrun": save_file = args.save; _sky_run(); return
	if args.bench == "sky": save_file = args.save; _sky_pics(); return
	if args.bench == "flight": save_file = args.save; _flight_check(); return
	if args.bench == "ui": _ui_check(); return
	if args.bench == "walk": await _walk_check(); return
	if args.bench == "play": _play_check(); return
	if args.bench == "desert": _desert_check(); return
	if args.bench == "attack": _attack_check(); return
	if args.bench == "berths": _berth_check(); return
	if args.bench == "grow": _grow_check(); return
	if args.bench == "menu": await _menu_check(); return
	if args.bench == "ablate": _ablate(); return
	if args.bench == "path":
		var all: Array[float] = []
		for k in 12:
			_tour(k * 12.0); for i in 12: await get_tree().process_frame
			var a := Time.get_ticks_usec(); var c := 0
			while Time.get_ticks_usec() - a < 0.4e6: await get_tree().process_frame; c += 1
			all.append(snappedf((Time.get_ticks_usec() - a) / 1000.0 / c, 0.1))
		var sum := 0.0; for x in all: sum += x
		print("BENCH path avg %.2f ms  worst %.1f  each %s" % [sum / all.size(), all.max(), all]); get_tree().quit(); return
	if args.bench == "sweep": _sweep(); return
	if args.bench == "flick": _flick(); return
	if args.bench == "poses": _poses(); return
	if args.bench == "replay": _replay(); return
	if args.bench == "pops": _pops(); return
	if args.bench == "store": _store_check(); return
	if args.bench == "szoom": _shadow_zoom(); return
	if args.bench == "live": _live(); return
	if args.bench == "shadows": _shadow_check(); return
	if args.bench == "stress": _stress(float(args.get("secs", "40"))); return
	if args.bench == "soak": _soak(float(args.get("minutes", "10"))); return
	var rid := vp.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); var secs := float(args.bench)
	for s in args.get("views", "play,bowl,residence,desert,wide").split(","):
		view(s); for i in 40: await get_tree().process_frame
		var ts: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var t0 := Time.get_ticks_usec(); var last := t0
		while Time.get_ticks_usec() - t0 < secs * 1e6:
			await get_tree().process_frame; var now := Time.get_ticks_usec(); ts.append((now - last) / 1000.0); last = now; gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid); cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		ts.sort(); var sum := 0.0; for t in ts: sum += t
		print("BENCH %-10s avg %5.2f ms  p99 %5.2f  gpu %5.2f  cpu %4.2f  draws %d  tris %.2fM  vram %d MB" % [s, sum / ts.size(), ts[int(ts.size() * 0.99)], gpu / ts.size(), cpu / ts.size(), RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME) + RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), (RenderingServer.viewport_get_render_info(rid, 0, 1) + RenderingServer.viewport_get_render_info(rid, 1, 1)) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576])
	get_tree().quit()

func _orbit() -> void:
	if globe and globe.on: globe.orbit(); return
	cam.fov = 28.0; focus.y = lerpf(focus.y, maxf(ground_y(focus.x, focus.z), 0.0), 0.2); var clear := ridge(); over = clear if snap else lerpf(over, clear, 0.12); var tilt := maxf(pitch, over)
	var at := focus + Vector3(sin(yaw) * cos(tilt), sin(tilt), cos(yaw) * cos(tilt)) * dist
	var floor_y := land_y(at.x, at.z)
	for k in 8: floor_y = maxf(floor_y, land_y(at.x + 25.0 * sin(k * TAU / 8), at.z + 25.0 * cos(k * TAU / 8)))
	var need := maxf(floor_y + 8.0 - at.y, 0.0); lift = need if snap else maxf(lerpf(lift, need, 0.15), need - 5.0); at.y += lift
	cam.position = at; cam.look_at(focus)
	if desert and desert.shake > 0.0: var j := desert.shake * 1.1 * clampf(1.0 - at.distance_to(desert.worm.position) / 1600.0, 0.0, 1.0); cam.position += Vector3(sin(film_clock * 31.0), sin(film_clock * 37.0 + 1.0), sin(film_clock * 29.0 + 2.0)) * j
	fit(); dusty()
## The body of the storm as this camera sees it.
func dusty() -> void:
	if storm_is.y > 0.0 and not storm_look.is_empty():
		if dust_air == null: dust_air = DustStorm.new()
		var pic := vp.get_visible_rect().size; dust_air.frame(cam, pic.x / maxf(pic.y, 1.0), storm_is, blown, dist, storm_look)
## The lowest tilt that still looks over the mountains between the camera and the city, checked a little to each side so it starts rising early.
func ridge() -> float:
	if dist < 450.0: return 0.0
	var best := 0.0; var horiz := dist * cos(pitch)
	for k in 7:
		var a := yaw + (k - 3) * 0.07; var ease_side := 1.0 - 0.08 * absi(k - 3); var r := maxf(400.0, dist * 0.3)
		while r <= horiz + 120.0:
			var h := land_y(focus.x + sin(a) * r, focus.z + cos(a) * r)
			if h > 90.0: best = maxf(best, atan((h + 110.0 - focus.y) / minf(r, horiz)) * ease_side)
			r += 45.0
	return minf(best, 1.2)
var over := 0.0; var lift := 0.0; var snap := true; var to := {yaw = 0.13, pitch = 0.75, dist = 660.0, focus = Vector3(-10, 0, 10)}
func drag(rel: Vector2) -> void: to.yaw -= rel.x * 0.004; to.pitch = clampf(to.pitch + rel.y * 0.004, 0.12, 1.45)
func zoom(k: float) -> void: # past the city the wheel takes bigger steps: from there to the whole planet is a long way
	var far := globe != null and globe.ready; to.dist = clampf(to.dist * pow(k, 1.0 + 0.9 * smoothstep(3000.0, 20000.0, to.dist)), 70, PlanetView.TOP if far else 2600.0); if far: globe.flight = {}
## Mouse movement arrives in uneven lumps, so the camera glides to where the player is steering instead of jumping there.
func glide(dt: float) -> void:
	var k := 1.0 - exp(-minf(dt, 0.1) * 18.0); yaw = lerpf(yaw, to.yaw, k); pitch = lerpf(pitch, to.pitch, k); dist = exp(lerpf(log(dist), log(to.dist), k)); focus.x = lerpf(focus.x, to.focus.x, k); focus.z = lerpf(focus.z, to.focus.z, k); _orbit(); if globe: globe.settle(dt)
## Keep a note of every stall, with what was on screen, so a rare one can be traced later.
var slow_file: FileAccess; var slow_n := 0
var slow_run := 0; var spy_at := -99.0
## A long slow spell is usually the whole graphics chip, not this scene, so note which apps were using it (art/gpu_users.py, stays on this Mac).
func spy(dt: float) -> void:
	slow_run = slow_run + 1 if dt > 0.030 else maxi(slow_run - 1, 0); var now := Time.get_ticks_msec() / 1000.0
	if slow_run < 25 or now - spy_at < 20.0 or now < 10.0: return
	var tools_ := ProjectSettings.globalize_path("res://").path_join("../art").simplify_path(); if OS.get_name() != "macOS" or not FileAccess.file_exists(tools_ + "/gpu_clock.py"): spy_at = 1e9; return # only in the project itself, never in a copy given to friends
	spy_at = now; slow_run = 0; var to_file := ProjectSettings.globalize_path("user://gpu_users.log")
	OS.create_process("/bin/sh", ["-c", "(echo \"game at %.0f s\"; python3 \"$1/gpu_clock.py\" 1 2; python3 \"$1/gpu_users.py\" 1 1) >> \"$2\" 2>&1" % now, "sh", tools_, to_file])
func note_slow(dt: float) -> void:
	if dt < 0.05 or slow_n > 400: return
	slow_n += 1; if slow_file == null: slow_file = FileAccess.open(args.get("slowlog", "user://slow_moments.log"), FileAccess.WRITE)
	slow_file.store_line("%.1f s  %d ms  %s  yaw %.2f pitch %.2f dist %d focus %d,%d  near %d far %d  3D %d%%  fullscreen %s  focused %s  mem %d MB" % [Time.get_ticks_msec() / 1000.0, dt * 1000, preset, yaw, pitch, dist, focus.x, focus.z, cam.near, sun.directional_shadow_max_distance, roundi(vp.scaling_3d_scale * 100), get_window().mode == Window.MODE_FULLSCREEN, get_window().has_focus(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576]); slow_file.flush()
var opt: Settings; var cap := 60; var auto_res := true; var film_t := 0.0
func menu(file := Settings.FILE) -> void:
	opt = Settings.new(file); add_child(opt); opt.changed.connect(use_settings); opt.quit_asked.connect(func() -> void: farewell(); get_tree().quit()); get_window().size_changed.connect(func() -> void: win_wait = maxf(win_wait, 1.2); use_settings())
	opt.window_asked.connect(func(full: bool) -> void: win_want = int(full)); use_settings(); if opt.value("window"): win_want = 1
## Fullscreen. macOS takes about a second to slide in or out and ignores requests meanwhile, after which it and the game disagree about the window
## (a small picture in a corner, clicks landing elsewhere). So ask only when the player did, never during a slide, and let the menu show what is true.
var win_want := -1; var win_wait := 0.0
var win_full := func() -> bool: var m := get_window().mode; return m == Window.MODE_FULLSCREEN or m == Window.MODE_EXCLUSIVE_FULLSCREEN
var win_set := func(full: bool) -> void: get_window().mode = Window.MODE_FULLSCREEN if full else Window.MODE_WINDOWED
func mind_window(dt: float) -> void:
	win_wait = maxf(0.0, win_wait - dt); if win_wait > 0.0: return
	var full: bool = win_full.call()
	if win_want >= 0:
		if (win_want == 1) != full: win_wait = 2.0; win_set.call(win_want == 1)
		win_want = -1
	elif opt.value("window") != full: opt.set_silently("window", full) # the green button, or macOS itself
func use_settings() -> void:
	if realm and not realm.shared: realm.long = opt.value("day")
	if sound: sound.volumes(opt.value("loud"), opt.value("air"), opt.value("works"), opt.value("menus"))
	cap = opt.value("fps"); late_ms = 18.5 if cap == 0 else 1110.0 / cap # Auto aims for the cap; with no cap it only guards 60 fps
	var lines: int = opt.value("res"); var was := auto_res; auto_res = lines == 0
	var best: bool = opt.value("look") or args.get("ultra", "0") == "1"; if best != fine.on: fine.turn(best); level = 0; late_run = 0.0; calm = 0.0; wait = 20.0; set_lod(reach_at(0)) # each setting starts from its own best
	if auto_res: vp.scaling_3d_scale = levels()[level]
	else: vp.scaling_3d_scale = clampf(lines / vp.get_visible_rect().size.y, 0.25, 1.0); level = 0; set_lod(reach_at(0))
	if auto_res != was: late_run = 0.0; calm = 0.0; wait = 20.0
	if Ui.grow != opt.value("size"): Ui.grow = opt.value("size"); _resize_menus.call_deferred() # after the click, since it replaces the button itself
	hud_show(); var kk := maxf(0.4, vp.get_visible_rect().size.y / 1080.0 * Ui.grow); hud.position = Vector2(18, 92) * kk; hud.add_theme_font_size_override("font_size", roundi(14 * kk)); film(1.0) # below the top bar
func _resize_menus() -> void:
	for u in [opt, bar, title, globe.marks if globe else null]: if u and u.is_inside_tree(): u._build()
	if cargo and cargo.visible: cargo._build()
	if expedition and expedition.visible: expedition._build()
	if trail: trail.rebuild()
func film(flicker: float) -> void: RenderingServer.global_shader_parameter_set("film", Vector4(opt.value("grain") if opt else float(args.get("grain", "1.0")), 1.0, flicker, 0))
func _process(dt: float) -> void:
	town_clock(dt); if realm and realm.link: realm.link.poll(dt)
	if not (args.has("shot") or args.has("bench")): play(dt)
func play(dt: float) -> void:
	mind_window(dt)
	var front := get_window().has_focus(); Engine.max_fps = cap if front else 15 # another window is in front: rest the graphics chip
	film_t += dt; if film_t > 1.0 / 24.0: film_t = fmod(film_t, 1.0 / 24.0); film(1.0 + randf_range(-0.004, 0.004) * float(opt.value("grain"))) # the faint flicker of projected film
	if live: live_frame(dt); save_t += dt; if save_t > 60.0: save_t = 0.0; save_city()
	snap = false
	if title and title.on: title.pose(dt); _count(dt, front); return
	var m := Vector2.ZERO if opt.visible else Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if not opt.visible and Input.is_key_pressed(KEY_A): m.x -= 1
	if not opt.visible and Input.is_key_pressed(KEY_D): m.x += 1
	if not opt.visible and Input.is_key_pressed(KEY_W): m.y -= 1
	if not opt.visible and Input.is_key_pressed(KEY_S): m.y += 1
	if not opt.visible and Input.is_key_pressed(KEY_Q): to.yaw -= dt
	if not opt.visible and Input.is_key_pressed(KEY_E): to.yaw += dt
	if globe and globe.on: globe.pan(m, dt); _count(dt, front); return
	var v := Vector3(m.x, 0, m.y).rotated(Vector3.UP, yaw) * dist * dt * 0.7; to.focus.x = clampf(to.focus.x + v.x, -900, 900); to.focus.z = clampf(to.focus.z + v.z, -700, 1420); glide(dt); _count(dt, front)
func _count(dt: float, front: bool) -> void:
	if front: note_slow(dt); spy(dt)
	if front and auto_res: govern(dt * 1000.0)
	t_hist.append(dt); if t_hist.size() > 120: t_hist.pop_front()
	var s := 0.0; for t in t_hist: s += t
	hud.text = "%d fps\nworst %.1f ms\n3D at %d%%" % [roundi(t_hist.size() / s), t_hist.max() * 1000, roundi(vp.scaling_3d_scale * 100)]
func _unhandled_input(e: InputEvent) -> void:
	if busy(): return
	if e is InputEventMouseButton and e.pressed: zoom(0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.11 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else 1.0)
	elif e is InputEventPanGesture: zoom(1 + e.delta.y * 0.03)
	elif e is InputEventMouseMotion and e.button_mask: drag(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_1, KEY_2, KEY_3, KEY_4: hold_light(["day", "low", "dust", "night"][e.keycode - KEY_1])
			KEY_5: if held != "": hold_light("")
			KEY_F: win_want = int(not win_full.call())
