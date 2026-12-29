class_name Ultra
## The Ultra setting: everything a strong graphics card can add to the picture. Traced light (Rays), beams and glow in the air (Shafts), every window a lamp that is
## seen from any distance (Lamps), finer shapes much farther away, smoother edges.
## The Standard setting is not touched by any of this: its shaders are the same files without `ULTRA`, and nothing here runs or takes memory until it is switched on.
var main: Node; var on := false; var lamps: Lamps; var shafts: Shafts; var rays: Rays; var made := {}; var nodes := {}; var glint: ShaderMaterial; var seen := -1; var due := 0.0; var share := 0.5; var fade := 0.0; var was := {}
## Everything that was tuned by comparing pictures (bench=ultra). Any of them can be tried from the command line: u.lamp=4
var knobs := {
	lamp = 28.0, # how brightly windows light what is round them
	back = 1.0, # how much light walls and sand throw back
	wide = 0.009, # how wide the sun is, so how soft a long shadow gets
	share = 0.5, # rays for each pixel along a side
	power = 0.115, thick = 1.5, dark = 1.0, # beams: how bright, how much dust there is to see them in, how dark the shade between them
	air = 0.018, high = 16.0, # the glow over lamps, and how high it hangs
	gain = 2.2, least = 0.46, # windows as points of light, and how slowly they fade with distance
	bloom = 1.0, # how far bright things bleed into the dark round them
	reach = 2.0, # how much farther away fine shapes are drawn
	edge = 2.0, # smoothing of edges: 1 is two samples a pixel, 2 is four
	far = 0.34, # the lights of a city seen from above the planet
}
func _init(m: Node) -> void:
	main = m; for q in knobs: knobs[q] = float(m.args.get("u." + q, knobs[q]))
func _tune() -> void:
	glint.set_shader_parameter("gain", knobs.gain); glint.set_shader_parameter("floor_", knobs.least); shafts.power = knobs.power; shafts.thick = knobs.thick; shafts.dark = knobs.dark; shafts.lamp = knobs.air; shafts.high = knobs.high; share = knobs.share
	if rays: rays.lamp = knobs.lamp; rays.back = knobs.back; rays.wide = knobs.wide
## The same shader with the ULTRA parts in it.
func _more(name: String) -> Shader:
	if not made.has(name):
		var s: Shader = load("res://shaders/%s.gdshader" % name); var at := s.code.find("#include \""); if at < 0: made[name] = s; return s
		var q := Shader.new(); q.code = s.code.substr(0, at) + "#define ULTRA\n#include \"res://shaders/" + s.code.substr(at + 10); made[name] = q
	return made[name]
func turn(yes: bool) -> void:
	if yes == on: return
	on = yes; var e: Environment = main.env
	for w in main.painted_with: var m: ShaderMaterial = w[0].get_ref(); if m: m.shader = _more(w[1]) if on else load("res://shaders/%s.gdshader" % w[1])
	if on:
		if lamps == null: lamps = Lamps.new(main.city); glint = ShaderMaterial.new(); glint.shader = load("res://shaders/glint.gdshader")
		if shafts == null: shafts = Shafts.new(main)
		if rays == null and Rays.can() and main.args.get("rt", "1") == "1": rays = Rays.new(main)
		_tune(); main.set_lod(knobs.reach); was = {msaa = main.vp.msaa_3d}; main.vp.msaa_3d = int(knobs.edge) as Viewport.MSAA; seen = -1; due = 0.0; for sq in main.city.groups: lights(sq)
	else:
		_bleed(0)
		main.vp.msaa_3d = was.msaa; main.set_lod(1.0); shafts.close(); if rays: rays.close()
		for q in nodes.values(): q.queue_free()
		nodes.clear(); if sky_lights: sky_lights.queue_free(); sky_lights = null
	main.painted = []; main.paint_sky(false)
## The points of light of one group of buildings (CityView calls this whenever it rebuilds one).
func lights(sq: Vector3i) -> void:
	if not on or not lamps.glints.has(sq.z): return
	var g: Dictionary = main.city.groups[sq]; if not g.has("bufs"): return
	if not nodes.has(sq):
		var n := MultiMeshInstance3D.new(); var m: MultiMesh = main.city._mm(lamps.glints[sq.z]); n.multimesh = m; n.material_override = glint; n.position = g.mid; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; main.land.add_child(n); nodes[sq] = n
	var q: MultiMeshInstance3D = nodes[sq]; var b: PackedFloat32Array = g.bufs[3]; if q.multimesh.instance_count != b.size() / 16: q.multimesh.instance_count = b.size() / 16
	q.multimesh.buffer = b; q.multimesh.visible_instance_count = g.ids.size(); q.visible = not g.ids.is_empty(); q.custom_aabb = g.nodes[3].custom_aabb
func traced() -> bool: return on and rays != null and rays.ok and fade > 0.0
## Once a frame, when the camera is in its place.
func frame(at_once := false) -> void:
	if not on: return
	var dt := 1.0 / maxf(Engine.get_frames_per_second(), 10.0); var city: CityView = main.city; due -= dt; _beacons(9.0 if at_once else dt)
	if (city.turns != seen or lamps_for != main.land_tex[0]) and (due <= 0.0 or at_once) and not main.visiting: seen = city.turns; due = 0.7; lamps_for = main.land_tex[0]; lamps.update(lamps_for); if rays: rays.update()
	lamps.paint(main.land_tex[0], at_once); var p: Dictionary = main.look_now; var c: Color = p.sun.srgb_to_linear() * p.e; var col := Vector3(c.r, c.g, c.b); var pic: Vector2 = main.vp.get_visible_rect().size; var l := Shafts.lens(main.cam, pic.x / maxf(pic.y, 1.0)); _bleed(2 if pic.y * main.vp.scaling_3d_scale >= 700.0 else 1)
	var lit: bool = p.k.w > 0.0; for q in nodes.values(): q.visible = lit and q.multimesh.visible_instance_count > 0
	var near_: bool = main.land.visible and main.dist < 4200.0; shafts.frame(l, p, col, (1.0 - main.storm_now) * (1.0 - smoothstep(3000.0, 9000.0, main.dist)))
	fade = 1.0 if rays and rays.ok and near_ and not main.visiting else 0.0; RenderingServer.global_shader_parameter_set("rt_k", Vector4(fade, knobs.lamp * (1.0 if fade > 0.0 else 0.4), 0, 0))
	if fade > 0.0: var s: float = main.vp.scaling_3d_scale * share; rays.frame(l, p, col, Vector2i(maxi(int(pic.x * s), 64), maxi(int(pic.y * s), 36)))
var lamps_for: Texture2D
## How far bright things bleed into the dark: 0 as in Standard (main._halation), 1 stronger, 2 with two wider rings, which only a picture of 700 lines or more has room for.
var bled := 0
func _bleed(k: int) -> void:
	if k == bled: return
	bled = k; for i in 7: main.env.set_glow_level(i, lerpf([0.0, 0.7, 1.0, 0.7, 0.4, 0.0, 0.0][i], [0.0, 0.8, 1.0, 0.8, 0.7, 0.55 if k == 2 else 0.0, 0.35 if k == 2 else 0.0][i], knobs.bloom if k else 0.0))
## Sharpness of the 3D picture and reach of fine shapes, step by step, for main.govern(): Ultra starts at every pixel of the screen and never goes as low as Standard.
const LEVELS := [1.0, 0.85, 0.75, 0.667]
func reach(level: int) -> float: return knobs.reach * [1.0, 0.8, 0.65, 0.5][level]
## Every city of the planet as a cluster of lights, for when its houses are too far off to draw. Up to MOST lights a city, taken evenly from its houses.
const MOST := 220
var sky_lights: MeshInstance3D; var told := 0.0
func _beacons(dt: float) -> void:
	var g: PlanetView = main.globe; var want: bool = g != null and g.ready and g.node.visible and main.look_now.k.w > 0.0
	if sky_lights == null:
		if not want: return
		sky_lights = MeshInstance3D.new(); sky_lights.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; sky_lights.extra_cull_margin = 16000.0; var m := ShaderMaterial.new(); m.shader = load("res://shaders/beacon.gdshader"); sky_lights.material_override = m; main.world.add_child(sky_lights); told = 0.0
	if want and not sky_lights.visible: told = 0.0
	sky_lights.visible = want; if not want: return
	told -= dt; if told <= 0.0: told = 5.0; sky_lights.mesh = _all_cities(g)
	sky_lights.global_transform = Transform3D(g.F.transposed(), Vector3(0, -Planet.R, 0)); var m2: ShaderMaterial = sky_lights.material_override; m2.set_shader_parameter("gain", knobs.far); m2.set_shader_parameter("hidden_", g.cur if main.land.visible else -1)
func _all_cities(g: PlanetView) -> ArrayMesh:
	var r: Realm = main.realm; var v := PackedVector3Array(); var u := PackedVector2Array(); var s := PackedVector2Array(); var ix := PackedInt32Array()
	for j in g.rules.cities.size():
		var h: Array = r.sims[j].houses.values() if r.sims.has(j) else r.kept[j].houses if r.kept.has(j) else []; var n := mini(h.size(), MOST); var f: Basis = g.rules.cities[j].f
		for i in n:
			var q: Dictionary = h[i * h.size() / n]; var d := Planet.at(f, (q.x + q.w * 0.5 - Sim.N / 2.0) * Sim.CELL, (q.z + q.d * 0.5 - Sim.N / 2.0) * Sim.CELL).y; var p := d * (Planet.R + maxf(g.ground(d), 0.0) + 14.0); var k := v.size(); ix.append_array([k, k + 1, k + 2, k, k + 2, k + 3]); var bright := 0.4 + fmod(i * 0.618, 1.0)
			for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: v.append(p); u.append(c); s.append(Vector2(bright, j))
	if v.is_empty(): return null
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_TEX_UV2] = s; a[Mesh.ARRAY_INDEX] = ix; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return m
