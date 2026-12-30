class_name PlanetView
## The planet on screen, from a ship over the dunes up to the whole globe, and the camera that travels there. One zoom does it all: up to 2.6 km the city's own
## camera steers (main.gd); beyond that this takes over (`on`). Everything is drawn in the frame F, whose origin touches the ground: a city's own frame when near
## one, else one that follows the camera, so numbers stay small and "up" is up. Only one city is drawn in full; the others run their rules and show as a relief.
const R := Planet.R; const HALF := R * PI / 4; const OUT := 2600.0; const BACK := 2450.0; const TOP := 430000.0
const SHOWN := 42000.0      # the city is drawn in full up to this distance
const REACH := 32000.0      # and while the camera looks at a place this close to it
const SPLIT := 2.45         # a tile of ground is cut in four when the camera is nearer than this many times its size. The same number is in planet.gdshader
const MOST := 1100
const BIG := 1.5            # freighters are the carrier's model, this much larger
const AXES := [[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)], [Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)], [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)]]
class Tile:
	var f: int; var a: float; var b: float; var size: float
	var mid: Vector3; var dir: Vector3; var rad: float; var kids: Array[Tile] = []
var main: Node; var rules: Planet:
	get: return main.realm.rules
var on := false; var G := Basis.IDENTITY; var GT := Basis.IDENTITY; var base := 0.0 # the frame of the spot looked at, now and wanted, and its height
var F := Basis.IDENTITY; var bound := true; var cur := 0; var sites := []
var mat: ShaderMaterial; var mm: MultiMesh; var node: MultiMeshInstance3D; var roots: Array[Tile] = []; var buf := PackedFloat32Array(); var used := 0; var tiles_at := Vector3.INF; var tiles_way := Vector3.ZERO
var hs: Array[Image] = []; var masks: Array[Image] = []; var ready := false; var bend := 0.0; var town_pics: Array[Image] = []; var town_tex: Texture2DArray; var fresh := 0.0; var held := 0.0
var sun_now := Vector3.UP; var sun_home := Vector3.UP; var sun_off := false; var slip_p := Vector3.ZERO; var slip_q := Quaternion.IDENTITY; var slipping := false; var over := 0.0; var lift := 0.0; var clear := 14.0
var flight := {}; var watch := 0; var before := {}; var hull := {}; var marks: PlanetMarks; var walkers: ConvoyView

func _init(m: Node) -> void:
	main = m; walkers = ConvoyView.new(self); F = rules.cities[0].f; G = F; GT = F
	for c in rules.cities: sites.append({state = 0})
	sites[0] = {state = 3, near_img = m.near_img, far_img = m.far_img, tex = m.land_tex, blank = Sim.like(m.sim), tops = m.tops_land}; take_realm()
	mat = m.shader("planet"); for n in ["rock", "sand", "noise"]: mat.set_shader_parameter(n + "_tex", m.tex(n))
	mat.set_shader_parameter("deeps", rules.cities.filter(func(c): return c.get("deep", false)).map(func(c): return c.f.y))
	mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m.grid(1.0, 32, 1.0); mm.instance_count = MOST; mm.visible_instance_count = 0; buf.resize(MOST * 16)
	for i in MOST: buf[i * 16] = 1.0; buf[i * 16 + 5] = 1.0; buf[i * 16 + 10] = 1.0
	node = MultiMeshInstance3D.new(); node.multimesh = mm; node.material_override = mat; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.custom_aabb = AABB(Vector3.ONE * -3.0 * R, Vector3.ONE * 6.0 * R); node.visible = false; m.world.add_child(node)
	tasks.append(WorkerThreadPool.add_task(_read_planet)); for j in rules.held(main.realm.me): need(j)
## A game begins or is swapped for another: whose cities these are comes from main.realm.
func take_realm() -> void:
	var r: Realm = main.realm; r.blank = _blank; r.fresh = _changed; r.show = go; r.plan = func() -> void: if main.expedition: main.expedition.open()
	flight = {}; watch = 0; before = {}; ways = {}; stale = {}; camps = {}
	for u in hull.values(): for n in u.parts: n.queue_free()
	hull = {}; walkers.clear()
func _blank(j: int) -> Variant: return sites[j].get("blank")
func _changed(j: int) -> void: stale[j] = true
var stale := {} # cities whose roofs must be drawn again for the view from afar
var tasks := [] # reading that goes on aside
## The game must not close in the middle of it.
func rest() -> void:
	for t in tasks: WorkerThreadPool.wait_for_task_completion(t)
	tasks.clear()
## Read a city's land from disk, unless it is here or on its way.
func need(j: int) -> void: if sites[j].state == 0 and not sites[j].has("asked"): sites[j].asked = true; tasks.append(WorkerThreadPool.add_task(_read_site.bind(j)))
## Whether a city can be shown, sending its land to the graphics chip all at once if need be. For the start of a game, behind the dark.
func prepare(j: int) -> void:
	need(j); while sites[j].state == 0 or not ready: await main.get_tree().process_frame
	while sites[j].state < 3: _send(sites[j]); await main.get_tree().process_frame
# ---- reading, in the background ----
static func _open(n: String) -> FileAccess: return FileAccess.open_compressed("res://assets/%s.z" % n, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
static func _unpack(n: String) -> Array[Image]:
	var f := _open(n); var out: Array[Image] = []; var many := f.get_32(); var w := f.get_32(); var kind := f.get_32(); var size := f.get_32()
	for i in many: out.append(Image.create_from_data(w, w, true, kind, f.get_buffer(size)))
	return out
func _read_planet() -> void:
	var a := _unpack("planet_a"); var b := _unpack("planet_b"); var t := _unpack("planet_t"); var h: Array[Image] = []; var f := _open("planet_h"); var mk: Array[Image] = []
	for i in 8: h.append(Image.create_from_data(1024, 1024, false, Image.FORMAT_RH, f.get_buffer(1024 * 1024 * 2)))
	for i in 6: mk.append(Image.create_from_data(512, 512, false, Image.FORMAT_RG8, f.get_buffer(512 * 512 * 2)))
	sites[0].relief = main.reliefs(sites[0].near_img); _planet_read.call_deferred(_stones(sites[0].near_img, sites[0].far_img), a, b, t, h, mk)
func _array(l: Array[Image]) -> Texture2DArray: var t := Texture2DArray.new(); t.create_from_images(l); return t
## Rocks on the plain that the coarse map of the land leaves out.
static func _stones(near: Image, far: Image) -> Image:
	var n := near.get_region(Rect2i(427, 427, 1194, 1194)); n.resize(512, 512, Image.INTERPOLATE_BILINEAR); var f := far.get_region(Rect2i(949, 949, 150, 150)); f.resize(512, 512, Image.INTERPOLATE_BILINEAR); var a := n.get_data().to_float32_array(); var b := f.get_data().to_float32_array()
	for i in a.size(): a[i] = maxf(a[i] - b[i] - 2.0, 0.0)
	var im := Image.create_from_data(512, 512, false, Image.FORMAT_RF, a.to_byte_array()); im.convert(Image.FORMAT_RH); im.generate_mipmaps(); return im
func _planet_read(stones: Image, a: Array[Image], b: Array[Image], t: Array[Image], h: Array[Image], mk: Array[Image]) -> void:
	hs = h; masks = mk; mat.set_shader_parameter("faces_a", _array(a)); mat.set_shader_parameter("faces_b", _array(b)); mat.set_shader_parameter("tile_n", _array(t)); mat.set_shader_parameter("faces_h", _array(h.slice(0, 6))); mat.set_shader_parameter("tile_h", _array(h.slice(6, 8)))
	for i in 16: town_pics.append(_picture(null)) # 0 to 7: roofs of each city; 8 to 15: the rocks on its plain
	town_pics[8] = stones
	town_tex = _array(town_pics); mat.set_shader_parameter("town_h", town_tex); _use_land(0)
	for f in 6: roots.append(_tile(f, 0.0, 0.0, HALF * 2.0))
	ready = true
static func _picture(im: Image) -> Image: # the roofs of a city, small, with softer copies for greater distances
	if im == null: im = Image.create_empty(512, 512, false, Image.FORMAT_RH)
	im.generate_mipmaps(); return im
static func heights(n: String) -> Image: return Image.create_from_data(2048, 2048, false, Image.FORMAT_RF, FileAccess.get_file_as_bytes("res://assets/%s_h.z" % n).decompress(2048 * 2048 * 4, FileAccess.COMPRESSION_DEFLATE))
static func slopes(n: String) -> Image: var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s_n.png" % n)); im.generate_mipmaps(); return im
func _read_site(j: int) -> void:
	var pre: String = rules.cities[j].pre; var s := {state = 1, near_img = heights(pre + "near"), far_img = heights(pre + "far"), pics = [slopes(pre + "near"), slopes(pre + "far")], tex = []}
	var h: PackedFloat32Array = s.near_img.get_data().to_float32_array(); s.blank = Refuge.new(h, 2048, main.NEAR) if Planet.deep(j) else Sim.new(h, 2048, main.NEAR); s.tops = main.land_tops(s.near_img, s.far_img); s.stones = _stones(s.near_img, s.far_img); s.relief = main.reliefs(s.near_img); _site_read.call_deferred(j, s)
func _site_read(j: int, s: Dictionary) -> void:
	sites[j] = s; if not main.realm.shared: _found(j)
	while not ready: await main.get_tree().process_frame
	town_pics[j + 8] = s.stones; town_tex.update_layer(s.stones, j + 8)
## Alone, the second city comes grown, unless the last session left something of it.
func _found(j: int) -> void:
	var r: Realm = main.realm; if not r.mine(j) or r.sims.has(j): return
	if not r.kept.has(j): var f := FileAccess.open_compressed("res://assets/%s.city" % rules.cities[j].pre, FileAccess.READ, FileAccess.COMPRESSION_ZSTD); if f: r.kept[j] = f.get_var()
	var c := r.settle(j, sites[j].blank); c.added.clear(); c.removed.clear(); stale[j] = true
## This player's refuge begins, or goes on, as soon as its land has been read.
func _refuge() -> void:
	var r: Realm = main.realm; var j: int = r.rules.refuge(r.me); if j < 0 or r.sims.has(j) or main.title and main.title.on: return
	need(j); if sites[j].has("blank"): var c := r.settle(j, sites[j].blank); c.added.clear(); c.removed.clear(); stale[j] = true
## The roofs of a city nobody has visited yet, drawn from the list of its buildings.
func _sketch(houses: Array) -> Image:
	var im := Image.create_empty(512, 512, false, Image.FORMAT_RF); var f := Sim.CELL / 1792.0 * 512.0; var v: CityView = main.city
	for h in houses: var tall: float = v.kit[v.index[h.piece]].get("h", 8.0) if v.index.has(h.piece) else 8.0; im.fill_rect(Rect2i(roundi((h.x - Sim.N / 2) * f) + 256, roundi((h.z - Sim.N / 2) * f) + 256, maxi(roundi(h.w * f) - 1, 1), maxi(roundi(h.d * f) - 1, 1)), Color(tall * 0.8, 0, 0))
	im.convert(Image.FORMAT_RH); return _picture(im)
func _roofs() -> void: # one a frame at most
	for j in stale:
		stale.erase(j); if j == cur and main.land.visible: return
		var r: Realm = main.realm; var h: Array = r.sims[j].houses.values() if r.sims.has(j) else r.kept[j].houses if r.kept.has(j) else []; town_pics[j] = _sketch(h); town_tex.update_layer(town_pics[j], j); return
## Friends' cities near the camera: read their land, follow what happens there, and let go of both when we leave.
func _company() -> void:
	var r: Realm = main.realm; var want := []; if not r.mine(cur): want.append(cur)
	if flight.has("city"): want.append(flight.city)
	if on and main.dist < 130000.0: for j in rules.cities.size(): if rules.cities[j].who >= 0 and Planet.apart(G.y, rules.cities[j].f.y) < 50000.0: want.append(j)
	for j in want: need(j); r.follow(j, true)
	for j in sites.size():
		if j in want or r.mine(j): continue
		if r.follows.has(j): r.follow(j, false)
		if j > 0 and sites[j].state in [1, 2, 3]: sites[j] = {state = 0}
## The pictures of a city's land go to the graphics chip one a frame, on the way there.
func _send(s: Dictionary) -> void:
	if main.args.has("late") and not flight.is_empty(): return # a test: the land arrives after the camera
	var k: int = s.tex.size(); s.tex.append(ImageTexture.create_from_image([s.near_img, s.far_img, s.pics[0] if k > 1 else null, s.pics[1] if k > 1 else null][k])); if k == 3: s.state = 3; s.pics = []
func _use_land(j: int) -> void: var t: Array = sites[j].tex; mat.set_shader_parameter("h_far", t[1]); mat.set_shader_parameter("n_far", t[3]); mat.set_shader_parameter("to_site", rules.cities[j].f.transposed()); fresh = 1.0 if j == 0 and not ready else 0.0

# ---- the shape of the land ----
static func _pix(im: Image, u: float, v: float) -> Color:
	var n := im.get_width(); u = clampf(u * n - 0.5, 0.0, n - 1.001); v = clampf(v * n - 0.5, 0.0, n - 1.001); var i := int(u); var j := int(v); return im.get_pixel(i, j).lerp(im.get_pixel(i + 1, j), u - i).lerp(im.get_pixel(i, j + 1).lerp(im.get_pixel(i + 1, j + 1), u - i), v - j)
static func _wrap(im: Image, x: float, y: float) -> float: return _pix(im, fposmod(x, 1.0), fposmod(y, 1.0)).r
## Height of the ground in a direction, the same sum as in planet.gdshader.
func bare(d: Vector3) -> float:
	var m := d.abs(); var f := (0 if d.x > 0 else 1) if m.x >= m.y and m.x >= m.z else (2 if d.y > 0 else 3) if m.y >= m.z else (4 if d.z > 0 else 5); var ax: Array = AXES[f]; var n := d.dot(ax[0]); var a := atan(d.dot(ax[1]) / n) * R; var b := atan(d.dot(ax[2]) / n) * R
	var u := a / HALF * (2016.0 / 2048.0) * 0.5 + 0.5; var v := b / HALF * (2016.0 / 2048.0) * 0.5 + 0.5; var h := _pix(hs[f], u, v).r; var k := _pix(masks[f], u, v); var rim := smoothstep(HALF, HALF - 900.0, maxf(absf(a), absf(b)))
	return h + rim * (k.g * (_wrap(hs[6], a / 4096.0, b / 4096.0) + 2.2 * _wrap(hs[6], b / 17612.8, a / 17612.8)) + smoothstep(0.15, 0.7, k.r) * _wrap(hs[7], a / 4096.0, b / 4096.0))
## How much rock lies there, 0 for plain sand to 1.
func stony(d: Vector3) -> float:
	var m := d.abs(); var f := (0 if d.x > 0 else 1) if m.x >= m.y and m.x >= m.z else (2 if d.y > 0 else 3) if m.y >= m.z else (4 if d.z > 0 else 5); var ax: Array = AXES[f]; var n := d.dot(ax[0])
	return _pix(masks[f], atan(d.dot(ax[1]) / n) * R / HALF * 0.4921875 + 0.5, atan(d.dot(ax[2]) / n) * R / HALF * 0.4921875 + 0.5).r
## The nearest place with nothing but sand, or the smoothest one within 16 km. The search widens in rings and ends at the first good one.
func _sand(d: Vector3) -> Vector3:
	var side := d.cross(Vector3.UP).normalized(); var ahead := side.cross(d); var best := d; var low := INF
	for i in 27:
		var far := 300.0 * i + 12.0 * i * i
		for j in 1 if i == 0 else 8 + i / 2:
			var w := j * TAU / (8 + i / 2) + i; var e := (d * R + (side * cos(w) + ahead * sin(w)) * far).normalized(); var bad := 40.0 * stony(e) + far * 0.001
			if bad < low: # rock is quick to rule out, slopes are not
				var top := -INF; var deep := INF; for q in 6: var h := bare((e * R + (side * cos(q * PI / 3) + ahead * sin(q * PI / 3)) * (40.0 if q % 2 else 110.0)).normalized()); top = maxf(top, h); deep = minf(deep, h)
				bad += maxf(top - deep - 14.0, 0.0)
			if bad < low: low = bad; best = e
		if low < 2.0 + far * 0.001: break
	return best
## Where convoys stand while they rest: on open sand beside their way, since the rules know nothing of the land. {number: {x, d, w}}, w: how much of the step aside is made.
var camps := {}
func _camp(dt: float) -> void:
	for c: Dictionary in rules.convoys:
		var t := tag(c); var x := Convoy.part_of(rules, c)
		if _rests(c):
			if not camps.has(t) or not is_equal_approx(camps[t].x, x): camps[t] = {x = x, d = _sand(Convoy.spot(rules, c.from, c.to, c.way, x)), w = 0.0}
			camps[t].w = 1.0 if main.snap else move_toward(camps[t].w, 1.0, dt * 1.6)
		elif camps.has(t): camps[t].w -= dt * 0.7; if camps[t].w <= 0.0: camps.erase(t)
func seat(c: Dictionary) -> Vector3:
	var d := Convoy.spot(rules, c.from, c.to, c.way, Convoy.part_of(rules, c, main.realm.left)); var q: Dictionary = camps.get(tag(c), {}); return d if q.is_empty() else d.slerp(q.d, smoothstep(0.0, 1.0, q.w))
## The same with the finer land round the city on screen.
func ground(d: Vector3) -> float:
	if not ready: return 0.0
	var h := bare(d); var q := Planet.where(rules.cities[cur].f, d); var r := q.length(); if r < 11400.0: h = lerpf(h, main.land_y(q.x, q.y), fresh * (1.0 - smoothstep(9000.0, 11400.0, r)))
	return h
func to_world(d: Vector3, h: float) -> Vector3: var u := d * F; return Vector3(u.x, u.y - 1.0, u.z) * R + u * h
func eye() -> Vector3: var p: Vector3 = main.cam.position; return F * Vector3(p.x, p.y + R, p.z)
func _tile(f: int, a: float, b: float, size: float) -> Tile:
	var t := Tile.new(); t.f = f; t.a = a; t.b = b; t.size = size; var x: Array = AXES[f]; t.dir = (x[0] + x[1] * tan(a / R) + x[2] * tan(b / R)).normalized(); t.mid = t.dir * (R + _pix(hs[f], a / HALF * 0.4921875 + 0.5, b / HALF * 0.4921875 + 0.5).r); t.rad = size * 0.75 + minf(900.0, size * 0.5); return t
## Which tiles of ground to draw: fine ones close by, coarse ones far off, none behind the horizon or outside the view.
func _tiles() -> void:
	var c := eye(); var cb: Basis = F * main.cam.global_basis
	if c.distance_to(tiles_at) < main.dist * 0.0015 and cb.z.dot(tiles_way) > 0.999998: return
	tiles_at = c; tiles_way = cb.z; var ty := tan(deg_to_rad(main.cam.fov * 0.5)); var sz: Vector2 = main.vp.get_visible_rect().size; var tx := ty * sz.x / sz.y; var far := c.length(); var cd := c / far; var see := acos(clampf(R / far, 0.0, 1.0)) + 0.19
	var n0 := (cb.x + cb.z * tx).normalized(); var n1 := (-cb.x + cb.z * tx).normalized(); var n2 := (cb.y + cb.z * ty).normalized(); var n3 := (-cb.y + cb.z * ty).normalized(); var list: Array[Tile] = roots.duplicate(); var n := 0
	while not list.is_empty():
		var t: Tile = list.pop_back(); var o: Vector3 = t.mid - c; var r: float = t.rad
		if n0.dot(o) > r or n1.dot(o) > r or n2.dot(o) > r or n3.dot(o) > r: continue
		if t.dir.dot(cd) < cos(minf(see + r / R, PI)): continue
		if t.size > 160.0 and (t.size > 20000.0 or o.length() - r < SPLIT * t.size): # never too coarse, or the globe would have corners
			if t.kids.is_empty(): var h: float = t.size * 0.25; for k in 4: t.kids.append(_tile(t.f, t.a + (h if k & 1 else -h), t.b + (h if k & 2 else -h), t.size * 0.5))
			list.append_array(t.kids); continue
		if n >= MOST: break
		var i := n * 16 + 12; buf[i] = t.f; buf[i + 1] = t.a; buf[i + 2] = t.b; buf[i + 3] = t.size; n += 1
	used = n; mm.buffer = buf; mm.visible_instance_count = n

# ---- every frame ----
func frame(dt: float) -> void:
	if not ready: return
	if not stale.is_empty(): _roofs()
	_refuge(); _company(); _mode(); if on: _camp(dt); _travel(dt)
	var want := 1.0 if on else smoothstep(1300.0, BACK, main.dist); bend = want if main.snap else move_toward(bend, want, minf(dt, 0.05) * (3.2 if on else 1.4)); if want == 1.0 and bend > 0.97: bend = 1.0
	RenderingServer.global_shader_parameter_set("bend", bend); fresh = move_toward(fresh, 1.0, dt * 1.6)
	var round_ := bend >= 1.0; if round_ and not node.visible: tiles_at = Vector3.INF; _tiles() # the camera was placed before the land was round: without this the first frame has no ground
	node.visible = round_; for q in main.far_tiles: q.visible = not round_
	var show_: bool = not main.visiting and (not on or bound and main.dist < SHOWN)
	if main.land.visible != show_:
		if not show_: _portrait()
		main.land.visible = show_
	if round_:
		mat.set_shader_parameter("to_world", F.transposed()); mat.set_shader_parameter("site_on", fresh); mat.set_shader_parameter("site_mesh", 1.0 if show_ else 0.0); var at := []; var ins := []
		for j in rules.cities.size(): var f: Basis = rules.cities[j].f; at.append(Vector4(f.y.x, f.y.y, f.y.z, 0.0 if j == cur and show_ else 1.0)); ins.append(f.transposed())
		mat.set_shader_parameter("towns", at.size()); while at.size() < 16: at.append(Vector4.ZERO); ins.append(Basis.IDENTITY)
		mat.set_shader_parameter("town_at", at); mat.set_shader_parameter("town_in", ins)
	_sun(dt); _ships(dt); walkers.frame()
## Take the camera over from the city, and hand it back.
func _mode() -> void:
	var f: Basis = rules.cities[cur].f
	if not on:
		if main.to.dist > OUT and main.dist >= BACK: _enter()
	elif flight.is_empty() and watch == 0 and main.dist < BACK and main.to.dist < BACK and bound and main.land.visible:
		var q := Planet.where(f, GT.y); if absf(q.x) > 900.0 or q.y < -700.0 or q.y > 1420.0: return
		leave(q)
func _enter() -> void:
	var f: Basis = rules.cities[cur].f; var was: Transform3D = main.cam.global_transform; before = main.to.duplicate(); before.dist = minf(before.dist, 1400.0); on = true; bound = true; F = f; G = Planet.at(f, main.focus.x, main.focus.z); GT = Planet.at(f, main.to.focus.x, main.to.focus.z); base = main.focus.y; over = main.over; lift = main.lift; _slip(was, _pose())
	if main.bar: main.bar.put_down(); main.bar.wide(true)
func leave(q: Vector2) -> void: # back to the city's own camera
	var f: Basis = rules.cities[cur].f; var was: Transform3D = main.cam.global_transform; var way := (G * Vector3(sin(main.yaw), 0, cos(main.yaw))) * Planet.at(f, q.x, q.y); var turn := wrapf(atan2(way.x, way.z) - main.yaw, -PI, PI)
	main.yaw += turn; main.to.yaw += turn; var g := Planet.where(f, G.y); main.focus = Vector3(g.x, base, g.y); main.to.focus = Vector3(q.x, 0, q.y); on = false; F = f; bound = true; main.over = over; main.lift = lift; main.cam.global_transform = was; main._orbit(); _slip(was, main.cam.global_transform); main.cam.global_transform = was
	if main.bar: main.bar.wide(false)
## The two cameras differ by a hair; ease from one into the other instead of jumping.
func _slip(was: Transform3D, now: Transform3D) -> void: slip_p = was.origin - now.origin; slip_q = (was.basis * now.basis.inverse()).get_rotation_quaternion(); slipping = true
func settle(dt: float) -> void:
	if not slipping: return
	var k := exp(-dt * 7.0); slip_p *= k; slip_q = Quaternion.IDENTITY.slerp(slip_q, k); main.cam.global_transform = Transform3D(Basis(slip_q) * main.cam.global_basis, main.cam.position + slip_p); if slip_p.length() < main.dist * 1e-5 and slip_q.get_angle() < 1e-5: slipping = false
func pan(m: Vector2, dt: float) -> void: # m in screen widths a second, as in the city
	if m == Vector2.ZERO: return
	_free(); var v := Vector3(m.x, 0, m.y).rotated(Vector3.UP, main.yaw) * minf(main.dist * 0.7, 70000.0) * dt; GT = Planet.at(GT, v.x, v.z).orthonormalized()
func grab(rel: Vector2) -> void: # the ground follows the hand
	_free(); var w: float = minf(2.0 * main.dist * tan(deg_to_rad(14.0)) / main.vp.get_visible_rect().size.y, 260.0); var v := Vector3(-rel.x, 0, -rel.y / maxf(sin(_tilt()), 0.35)).rotated(Vector3.UP, main.yaw) * w; GT = Planet.at(GT, v.x, v.z).orthonormalized()
func _free() -> void: flight = {}; if watch: watch = 0; main.to.dist = maxf(main.to.dist, 150.0)
## Seen from afar the planet hangs upright in front of the camera, whatever the tilt was.
func _tilt() -> float: var k := smoothstep(log(9000.0), log(230000.0), log(main.dist)); return maxf(lerpf(maxf(main.pitch, 0.42 * smoothstep(2600.0, 9000.0, main.dist)), 1.40, k), over)
func _travel(dt: float) -> void:
	if not flight.is_empty(): _fly(dt)
	var ship := _keep_up(dt); var near := cur; for j in sites.size(): if rules.cities[j].who >= 0 and Planet.apart(G.y, rules.cities[j].f.y) < Planet.apart(G.y, rules.cities[near].f.y): near = j
	var gap := Planet.apart(G.y, rules.cities[near].f.y); var s: Dictionary = sites[near]
	if s.state in [1, 2] and gap < 50000.0 and main.dist < 130000.0: _send(s)
	if main.visiting: pass
	elif near != cur and gap < REACH and s.state == 3 and main.dist < 70000.0 and main.realm.shade(near): main.visit(near)
	var ok: bool = near == cur; if flight.has("city"): held = 0.0
	if gap < REACH and not ok and flight.is_empty() and main.to.dist < SHOWN * 1.1: held = main.to.dist; main.to.dist = SHOWN * 1.1 # its land is still on the way: wait above it
	elif held > 0.0 and ok and not main.visiting and main.args.get("late", "") != "old":
		if absf(main.to.dist - SHOWN * 1.1) < 1.0: main.to.dist = held # and then go down as far as was asked
		held = 0.0; if main.off: print("PLANET waited for the land")
	var k := 1.0 - exp(-minf(dt, 0.1) * 18.0) if not main.snap else 1.0; G = Basis(Quaternion(G.orthonormalized()).slerp(Quaternion(GT.orthonormalized()), k)); main.yaw = lerpf(main.yaw, main.to.yaw, k); main.pitch = lerpf(main.pitch, main.to.pitch, k); main.dist = exp(lerpf(log(main.dist), log(main.to.dist), k))
	if bend < 1.0: main.dist = minf(main.dist, maxf(BACK, 2700.0 * exp(1.1 * bend))) # a fast zoom may not outrun the land: flat, it ends 12 km out, and past it there is nothing
	var w: float = smoothstep(50000.0, 160000.0, main.dist) * (1.0 - pow(absf(G.y.y), 6.0)) # north comes to the top
	if w > 0.0: var n := Vector3(0, 1, 0) * G; var e := atan2(-n.x, -n.z) * minf(dt * 1.6 * w, 1.0); G = G * Basis(Vector3.UP, e); GT = GT * Basis(Vector3.UP, e)
	var h := lerpf(maxf(ground(G.y), 0.0) if watch == 0 else 0.0, ship.y, ship.x); base = lerpf(base, h, k * lerpf(0.35, 1.0, ship.x)); over *= exp(-dt * 1.5); _choose_frame(ok, gap)
	orbit(dt)
## The camera makes every move the followed ship makes, the more so the nearer it has come, so the ship stands still on the screen however uneven the frames are.
## Gives how closely it is tied (0 to 1) and the ship's height.
var tied := {id = 0, d = Vector3.ZERO, h = 0.0}
## Ships are followed by their number, convoys by one below zero, since every refuge counts its own.
static func tag(c: Dictionary) -> int: return -(int(c.id) * Planet.PLAYERS + int(c.who)) - 1
static func _rests(c: Dictionary) -> bool: return c.state in ["ask", "hold"]
func convoy(id: int) -> Dictionary: return Convoy.of(rules, (-id - 1) % Planet.PLAYERS, (-id - 1) / Planet.PLAYERS) if id < 0 else {}
var trod := {id = 0, h = 0.0} # the height a followed convoy is seen at, smoothed: it crosses a dune in a blink. Under a storm the eyes go up to the wall
func _place(id: int, dt: float) -> Array: # [direction, height], empty when it is gone
	if id > 0: var s := rules.ship(id); return [] if s.is_empty() else ship_at(s)
	var c := convoy(id); if c.is_empty(): return []
	var d := seat(c); var h := ground(d) + (8.0 if c.ask == "storm" else 1.0); trod = {id = id, h = h if trod.id != id else lerpf(trod.h, h, 1.0 - exp(-dt * (6.0 if c.state != "go" else 1.2)))}; return [d, trod.h]
func _keep_up(dt := 0.016) -> Vector2:
	var id: int = watch if watch else flight.get("ship", 0); var p := _place(id, dt) if id else []
	if p.is_empty():
		tied.id = 0; if watch: _free()
		return Vector2.ZERO
	var t: float = 1.0 if watch else minf(flight.t, 1.0); var e := t * t * t * (t * (t * 6.0 - 15.0) + 10.0)
	if tied.id == id: G = _carry(G, (G.y + (p[0] - tied.d) * e).normalized()); base += (p[1] - tied.h) * e
	tied = {id = id, d = p[0], h = p[1]}; if watch: GT = _carry(GT, p[0])
	return Vector2(e, p[1])
static func _carry(b: Basis, d: Vector3) -> Basis: var ax := b.y.cross(d); return b if ax.length() < 1e-9 else (Basis(ax.normalized(), b.y.angle_to(d)) * b).orthonormalized() # turn a frame to stand on another spot
func _choose_frame(ok: bool, gap: float) -> void:
	var was := F; var hold := ok and gap < REACH * (1.07 if bound else 1.0)
	if hold: F = rules.cities[cur].f; bound = true
	elif bound or not absf(Planet.where(F, G.y).length() - 5000.0) < 2600.0: F = Planet.at(G, 0.0, 5000.0); bound = false # keep the origin a few km off: the city's shaders look things up around it
	if F != was: tiles_at = Vector3.INF; var t := F.transposed() * was; slip_p = t * slip_p; slip_q = Quaternion(t.orthonormalized()) * slip_q * Quaternion(t.orthonormalized()).inverse()
func _pose() -> Transform3D:
	var g := F.transposed() * G; var t := _tilt(); var z := Vector3(sin(main.yaw) * cos(t), sin(t), cos(main.yaw) * cos(t)); var at := to_world(G.y, base); var p: Vector3 = at + g * z * main.dist; p += g.y * lift; var zz: Vector3 = (p - at).normalized(); var x := g * Vector3(cos(main.yaw), 0, -sin(main.yaw)); x = (x - zz * x.dot(zz)).normalized(); return Transform3D(Basis(x, zz.cross(x), zz), p)
func orbit(dt := 0.016) -> void:
	main.cam.fov = 28.0; var t := _pose(); var c := F * Vector3(t.origin.x, t.origin.y + R, t.origin.z); var alt := c.length() - R
	if alt < 3500.0:
		var d := c.normalized(); var side := d.cross(Vector3.UP).normalized() * 90.0 / R; var top := ground(d); for q in [side, -side, side.cross(d), -side.cross(d)]: top = maxf(top, ground((d + q).normalized()))
		clear = maxf(alt - top, 14.0); var need := maxf(lift + top + 14.0 - alt, 0.0); lift = need if main.snap else maxf(lerpf(lift, need, 0.15), need - 5.0); t = _pose()
	else: lift *= exp(-dt * 3.0)
	main.cam.global_transform = t; settle(dt); main.fit(); main.dusty(); if bend >= 1.0: _tiles()
## Shadows and clipping distances while travelling. False: near the ground beside the city, where the city's own rules hold.
func fit() -> bool:
	var alt := eye().length() - R; if bound and main.land.visible and main.dist < 3500.0 and alt < 3500.0 and Planet.where(F, G.y).length() < 3000.0: main.cam.far = 60000.0; return false
	var cam: Camera3D = main.cam; var o := cam.position; main.rings(main.dist * 0.75, main.dist * 4.0); main.sun_store(clampf((main.dist - 300.0) / 160.0, 0.0, 1.0)); if main.dist > 1500.0: cam.near = main.dist * 0.18 if alt > 1200.0 else 200.0
	if alt < 3500.0: cam.near = minf(cam.near, maxf(clear * 0.3, 3.0))
	if main.land.visible: main.crowd()
	cam.far = maxf(60000.0, sqrt(alt * alt + 2.0 * R * maxf(alt, 0.0)) * 1.05 + 40000.0); RenderingServer.global_shader_parameter_set("eye", Vector4(o.x, o.y, o.z, main.eye_k)); return true
## The sun keeps its place in the sky wherever you look, so the side you see is always lit. From space it stands a little aside, which shows the round.
func _sun(dt: float) -> void:
	var f: Basis = rules.cities[cur].f; var local: Vector3 = main.sun_dir; var want := f * local
	if on:
		var k := smoothstep(log(20000.0), log(200000.0), log(main.dist)); var flat := Vector2(local.x, local.z).normalized(); var high := lerpf(asin(clampf(local.y, 0.0, 1.0)), 0.86, k); var there := Vector3(flat.x * cos(high), sin(high), flat.y * cos(high)); want = G * there if not bound else (f * local).slerp(G * there, k).normalized()
	elif not sun_off: return
	if sun_off or main.snap == false: sun_now = sun_now.slerp(want, 1.0 - exp(-dt * (2.5 if on else 6.0))).normalized() if sun_off else want
	else: sun_now = want
	sun_off = on or sun_now.angle_to(want) > 0.0004; if not sun_off: sun_now = want
	var d := (sun_now * F).normalized(); main.sun.global_basis = main.lamp(d); RenderingServer.global_shader_parameter_set("sun_dir", d)
## Keep a small picture of the city's roofs for when it is too far to draw.
func _portrait() -> void:
	var im: Image = main.city.roofs.img.duplicate(); im.resize(1024, 1024, Image.INTERPOLATE_BILINEAR); im.resize(512, 512, Image.INTERPOLATE_BILINEAR); im.convert(Image.FORMAT_RH); town_pics[cur] = _picture(im); town_tex.update_layer(town_pics[cur], cur)

# ---- journeys ----
func _start(to: Basis, d: float) -> void:
	if not on: _enter()
	watch = 0; var arc := Planet.apart(G.y, to.y); flight = {a = G, b = to, t = 0.0, d0 = main.dist, d1 = d, hump = maxf(0.0, log(clampf(arc * 1.7, 1.0, 300000.0)) - maxf(log(main.dist), log(d))), long = clampf(1.6 + arc / 60000.0, 2.2, 5.0)}
func _fly(dt: float) -> void:
	flight.t += dt / flight.long; var t: float = minf(flight.t, 1.0); var e := t * t * t * (t * (t * 6.0 - 15.0) + 10.0); GT = Basis(Quaternion(flight.a.orthonormalized()).slerp(Quaternion(flight.b.orthonormalized()), e))
	if flight.has("ship"): var p := _place(flight.ship, dt); if p.size(): flight.b = _carry(flight.a, p[0])
	main.to.dist = exp(lerpf(log(flight.d0), log(flight.d1), e) + flight.hump * pow(sin(PI * t), 1.5)); if t >= 1.0: watch = flight.get("ship", 0); flight = {}
func go(j: int) -> void: var q: Vector3 = before.focus if j == cur and before.has("focus") else Vector3(6, 0, 82); _start(Planet.at(rules.cities[j].f, q.x, q.z), 1500.0 if on or j != cur else 600.0); flight.city = j
## Look down on a place from far above, without landing there.
func overlook(j: int) -> void: _start(Planet.at(rules.cities[j].f, 0.0, 0.0), 5600.0) # low enough to see the shape of the place
func out() -> void: # the whole globe
	if not on: _enter()
	_start(G, 400000.0)
func toggle() -> void:
	if on: go(cur)
	else: out()
func follow(id: int) -> void:
	if not on: _enter()
	var c := convoy(id); if not c.is_empty(): var p := _place(id, 1.0); _start(_carry(GT, p[0]), (230.0 if c.ask == "tire" else 72.0) if _rests(c) else 3000.0); flight.ship = id; main.to.pitch = 0.27 if _rests(c) else 0.5
	if not c.is_empty() and _rests(c): var x := Convoy.part_of(rules, c); var h: Vector3 = (Convoy.spot(rules, c.from, c.to, c.way, x + (-0.01 if c.back else 0.01)) - Convoy.spot(rules, c.from, c.to, c.way, x)) * flight.b; var gale: bool = c.ask == "storm"; main.to.yaw = main.yaw + wrapf((atan2(ConvoyView.WIND.x, ConvoyView.WIND.y) if gale else atan2(h.x, h.z) + 0.8) - main.yaw, -PI, PI); if gale: main.to.pitch = 0.055 # from ahead and a little aside, or into the wind
	if not c.is_empty(): return
	for s in rules.ships: if s.id == id: _start(_carry(GT, ship_at(s)[0]), 420.0); flight.ship = id; main.to.pitch = 0.42
## Straight home without a journey, for the menus and for saving.
func home() -> void:
	flight = {}; watch = 0
	var h: int = main.realm.home(); if cur != h or main.visiting: main.visit(h, true)
	if on: on = false; F = rules.cities[h].f; bound = true; main.to = before if before.has("focus") else {yaw = 0.35, pitch = 0.58, dist = 900.0, focus = Vector3(6, 0, 82)}; main.arrive(); slipping = false; if main.bar: main.bar.wide(false)
	bend = 0.0; main.land.visible = true

# ---- ships ----
var ways := {}
## A new game alone: the other cities go back to how they were found.
func anew() -> void:
	var r: Realm = main.realm; r.rules = Planet.alone(); r.kept = {}; r.left = 0.0; for j in r.sims.keys(): if j != cur: r.sims.erase(j)
	take_realm(); for j in sites.size(): if j != cur and sites[j].state > 0: _found(j)
## The height a ship keeps to on its way, a value for about every TICK steps of flying, evenly spread over the distance, so that it gathers height as gently as it gathers speed: clear of the highest ground it will meet, starting to climb long before a
## mountain, and never kinked. It climbs no faster than CLIMB. Worked out aside, since a long way takes a tenth of a second.
const TICK := 4.0; const CLIMB := 34.0; const ABOVE := 190.0
func _way(s: Dictionary) -> PackedFloat32Array:
	var far: int = s.b if s.a == s.home else s.a; var key := "%d %d" % [s.home, far]; if ways.has(key): return ways[key]
	if not ready or s.home == far: return PackedFloat32Array()
	ways[key] = PackedFloat32Array(); tasks.append(WorkerThreadPool.add_task(_plan_way.bind(key, rules.dock(s.home), rules.dock(far, s.home), ways, [_ground_of(s.home), _ground_of(far)]))); return ways[key]
func _ground_of(j: int) -> Array: return [rules.cities[j].f, sites[j].get("near_img"), sites[j].get("far_img"), rules.cities[j].pre]
func _plan_way(key: String, a: Vector3, b: Vector3, into: Dictionary, ends: Array) -> void:
	for e in ends: if e[2] == null: e[2] = heights(e[3] + "far") # a city we have not been to: just its map, for the moment
	_way_made.call_deferred(key, profile(a, b, ends), into)
func _way_made(key: String, w: PackedFloat32Array, into: Dictionary) -> void: into[key] = w
func profile(a: Vector3, b: Vector3, ends: Array) -> PackedFloat32Array:
	var all := Planet.apart(a, b); var long := all / Planet.SPEED + Planet.START; var n := ceili(long / TICK); var top := PackedFloat32Array(); var side := a.cross(b).normalized() * 70.0 / R; var was := 0.0
	for i in n + 1: # the highest ground between here and the next moment, over the width of the ship and a little more
		var g := all * i / n; var h := 0.0; var k := maxi(1, ceili((g - was) / 45.0))
		for q in k + 1: var d := a.slerp(b, lerpf(was, g, float(q) / k) / all); h = maxf(h, maxf(_high(d, ends), maxf(_high((d + side).normalized(), ends), _high((d - side).normalized(), ends))))
		was = g; top.append(h + ABOVE)
	var most := CLIMB * TICK / Sim.RATE; for i in range(1, n + 1): top[i] = maxf(top[i], top[i - 1] - most)
	for i in range(n - 1, -1, -1): top[i] = maxf(top[i], top[i + 1] - most)
	for turn in 2: # widen every height as far as the smoothing after it reaches, so that smoothing never cuts into a mountain
		var w := 9; var wide := PackedFloat32Array(); 
		for i in n + 1:
			var h := 0.0; for q in range(-w, w + 1): h = maxf(h, top[clampi(i + q, 0, n)])
			wide.append(h)
		for i in n + 1:
			var h := 0.0; for q in range(-w, w + 1): h += wide[clampi(i + q, 0, n)]
			top[i] = h / (2 * w + 1)
	return top
## Height of the land for a flight: the planet's own map, and near a city the city's finer one where it has been read.
func _high(d: Vector3, ends: Array) -> float:
	var h := bare(d) + 40.0
	for e in ends:
		if e[2] == null or d.dot(e[0].y) < 0.99: continue
		var q := Planet.where(e[0], d); if q.length() > 11000.0: continue
		var im: Image = e[1] if e[1] != null and absf(q.x) < 1500.0 and absf(q.y) < 1500.0 else e[2]; var size := 3072.0 if im == e[1] else 24576.0; h = maxf(h - 40.0, im.get_pixel(clampi(int((q.x / size + 0.5) * 2048), 0, 2047), clampi(int((q.y / size + 0.5) * 2048), 0, 2047)).r + (70.0 if im == e[1] else 0.0)) # and room for the tallest roofs
	return h
## Where a ship is: direction, height, which way it heads, how fast (0 to 1), and how steeply it climbs.
func ship_at(s: Dictionary) -> Array:
	var d := rules.dock(s.home); if not s.busy: return [d, maxf(ground(d), -20.0) + 24.0, rules.cities[s.home].f.x, 0.0, 0.0]
	var t: float = s.t + (0.0 if s.get("wait", false) else clampf(main.realm.left, 0.0, 1.0)) - Planet.LOAD; var all := rules.leg(s); var long := rules.takes(s); var g := Planet.along(clampf(t, 0.0, long), all, long); var e := rules.ends(s); var a: Vector3 = e[0]; var b: Vector3 = e[1]; d = a.slerp(b, g / all)
	var w := _way(s); var out_: bool = s.a == s.home; var fast := clampf(minf(t, long - t) / Planet.START, 0.0, 1.0); var x := g / all if out_ else 1.0 - g / all; var high := _level(w, x)
	var rise := (_level(w, x + 0.004) - _level(w, x - 0.004)) / (0.008 * all) * (1.0 if out_ else -1.0)
	var head: Vector3 = (b - a * a.dot(b)).normalized() if g < all * 0.5 else (d - a * a.dot(d)).normalized(); head = (head - d * d.dot(head)).normalized()
	if t < 0.0 or t > long: # straight up or down, turning between the way it flies and the way it stands on the sand
		var up_ := clampf((t if t < 0.0 else long - t) / Planet.RISE + 1.0, 0.0, 1.0); up_ = up_ * up_ * up_ * (up_ * (up_ * 6.0 - 15.0) + 10.0); high = lerpf(maxf(ground(d), -20.0) + 24.0, high, up_)
		var east: Vector3 = rules.cities[s.a if t < 0.0 else s.b].f.x; east = (east - d * d.dot(east)).normalized(); head = east.rotated(d, east.signed_angle_to(head, d) * up_)
	return [d, high, head, fast, rise * smoothstep(0.0, 1.0, fast)]
static func _level(w: PackedFloat32Array, part: float) -> float: # between the kept heights, along a smooth curve
	var n := w.size() - 1; if n < 3: return 900.0
	var x := clampf(part, 0.0, 1.0) * n; var i := mini(int(x), n - 1); return cubic_interpolate(w[i], w[i + 1], w[maxi(i - 1, 0)], w[mini(i + 2, n)], x - i)
func _ships(dt: float) -> void:
	var shade := Vector4.ZERO; var way := Vector4.ZERO; var c := eye(); var close := 9000.0
	for s in rules.ships:
		if not hull.has(s.id):
			var l := []; for i in 3: var n := MeshInstance3D.new(); n.mesh = main.desert.kinds.carrier[i]; n.material_override = main.desert.skin; n.set_instance_shader_parameter("unit", Vector4(0.30, 0, 0, 0)); n.visibility_range_begin = 0.0 if i == 0 else main.desert.ENDS[i - 1] * BIG; n.visibility_range_end = [330.0 * BIG, 900.0 * BIG, 30000.0][i]; n.extra_cull_margin = 8.0; main.world.add_child(n); l.append(n)
			hull[s.id] = {parts = l, head = Vector3.ZERO, due = 0.0}
		var p := ship_at(s); var u: Dictionary = hull[s.id]; var high: float = p[1] + sin(main.film_clock * 0.9 + s.id) * 1.2; var pos := to_world(p[0], high); var far := c.distance_to(p[0] * (R + high)); u.pos = pos; u.dir = p[0]; u.high = high; u.far = far; var show_ := far < 30000.0
		if u.head == Vector3.ZERO: u.head = p[2]
		u.head = u.head.slerp(p[2], 1.0 - exp(-dt * 0.7)) if u.head.angle_to(p[2]) < 3.0 else (u.head + p[0].cross(u.head) * dt * 0.7); u.head = (u.head - p[0] * p[0].dot(u.head)).normalized()
		for n in u.parts: if n.visible != show_: n.visible = show_
		var real := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bend < 1.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; for n in u.parts: if n.cast_shadow != real: n.cast_shadow = real # the planet's ground draws its shadow itself
		if not show_: continue
		var up: Vector3 = p[0] * F; var ahead: Vector3 = u.head * F; var tip: float = atan(p[4]) * 0.8 - 0.05 * p[3]; var nose := ahead * cos(tip) + up * sin(tip); var b := Basis(nose, (up - nose * up.dot(nose)).normalized(), nose.cross(up).normalized()); for n in u.parts: n.transform = Transform3D(b.scaled(Vector3.ONE * BIG), pos)
		if far < close: close = far; shade = Vector4(pos.x, pos.z, 48.0 * BIG, pos.y); way = Vector4(Vector2(ahead.x, ahead.z).normalized().x, Vector2(ahead.x, ahead.z).normalized().y, BIG, 0.0)
	mat.set_shader_parameter("cast", shade); mat.set_shader_parameter("cast_way", way)
