class_name ConvoyView
## A convoy out on the planet, seen close by whenever it stands still: people in file beside their sledges, lying flat while a worm listens, dug in under a storm.
## On the move it is only a marker, since a step of the rules takes it over a whole dune. It only reads the rules (Convoy).
const GAP := 4.6    # metres a sledge takes in the file
const TEAM := 4     # people to a sledge
var view: PlanetView; var main: Node; var folk: Array[MultiMesh] = []; var nodes := []; var sleds := []; var drum := []; var stood := {}
const WIND := Vector2(0.4200, -0.9075) # as the storm's own shaders have it
var gale := {} # the storm over a convoy close by: how far its front and its back are past the convoy, in metres, where that is along the wind, and how thick the dust is
func _init(v: PlanetView) -> void: view = v; main = v.main
## Where the i-th person of a file walks behind the first, in metres, and where the j-th sledge goes.
static func person(i: int) -> float: return i * GatherView.ACROSS + i / TEAM * GAP
static func sledge(j: int) -> float: return ((j + 1) * TEAM - 1) * GatherView.ACROSS + j * GAP + GAP * 0.5 + 0.4
static func teams(n: int) -> int: return ceili(float(n) / TEAM)
func _make() -> void:
	var mesh: Dictionary = main._models("people"); var mat: ShaderMaterial = main.shader("people"); mat.set_shader_parameter("party", true); mat.set_shader_parameter("afar", true)
	for k in 2:
		var mm: MultiMesh = main._crowd_mm(mesh["%s_lod0" % ["cloak", "robe"][k]], 48); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0); main.world.add_child(mi); folk.append(mm); nodes.append(mi)
func _thing(kind: String, look: float) -> Array:
	var out := []; for i in 3: var n := MeshInstance3D.new(); n.mesh = main.desert.kinds[kind][i]; n.material_override = main.desert.skin; n.set_instance_shader_parameter("unit", Vector4(look, 0, 0, 0)); n.visibility_range_begin = 0.0 if i == 0 else DesertView.ENDS[i - 1]; n.visibility_range_end = DesertView.ENDS[i]; n.extra_cull_margin = 4.0; n.visible = false; main.world.add_child(n); out.append(n)
	return out
func clear() -> void: stood = {}; gale = {}; for mm in folk: mm.visible_instance_count = 0
func frame() -> void:
	var c := view.eye(); var at := [0, 0]; var used := 0; var beats := false; var live := {}; var blows := {}
	if view.bend >= 1.0:
		for v: Dictionary in view.rules.convoys:
			if not v.state in ["ask", "hold"]: continue
			var p := view.rules; var x := Convoy.part_of(p, v); var d := view.seat(v); if c.distance_to(d * Planet.R) > 5000.0 or view.camps.get(PlanetView.tag(v), {w = 0.0}).w < 1.0: continue
			if folk.is_empty(): _make()
			var key := "%d %d" % [v.who, v.id]; live[key] = 1; var flat: bool = v.state == "hold" and v.said.text.contains("worm") or v.ask == "worm"; var dug: bool = v.state == "hold" and v.said.text.contains("storm")
			if not stood.has(key) or stood[key].n != v.n or not is_equal_approx(stood[key].x, x): stood[key] = _stand(p, v, d, x)
			var s: Dictionary = stood[key]; s.long = maxi(s.long, v.hold)
			if v.ask == "storm": blows = {front = lerpf(-1500.0, -480.0, 1.0 - float(v.due) / Convoy.ANSWER), back = -9000.0}
			elif dug: var gone: float = 4.5 * (s.long - v.hold); blows = {front = -480.0 + gone, back = -480.0 + gone - 4.5 * maxf(s.long - 160.0, 60.0)} # as fast as a storm over a city, and nearly past when they get up
			if v.ask == "storm" or dug: var w := view.to_world(d, 0.0); blows.at = Vector2(w.x, w.z).dot(WIND)
			s.low = move_toward(s.low, 0.30 if dug else 0.36 if flat else 1.0, 0.02)
			for i: int in s.folk.size():
				var k := i % 2; if at[k] >= 48: continue
				var q: Dictionary = s.folk[i]; var up: Vector3 = q.d * view.F; var ahead: Vector3 = (s.head.rotated(q.d, q.turn) * view.F); ahead = (ahead - up * up.dot(ahead)).normalized(); var b := Basis(up.cross(ahead), up * s.low, ahead)
				folk[k].set_instance_transform(at[k], Transform3D(b, view.to_world(q.d, q.h))); folk[k].set_instance_custom_data(at[k], Color(q.side, q.side, 0.0, 0.15 + 0.3 * q.side)); at[k] += 1
			for q in s.sleds:
				if used >= sleds.size(): sleds.append(_thing("sledge", 0.35 + 0.1 * (used % 3)))
				_put(sleds[used], q, s.head, Vector3.ONE); used += 1
			if v.state == "hold" and v.said.text.contains("thumper"): # planted far enough behind them
				if drum.is_empty(): drum = [_thing("thumper", 0.2), _thing("hammer", 0.2)]
				beats = true; var q: Dictionary = s.drum; _put(drum[0], q, s.head, Vector3.ONE * 0.15); _put(drum[1], {d = q.d, h = q.h + 0.15 * (4.6 + 6.0 * absf(sin(main.film_clock * 2.4)))}, s.head, Vector3.ONE * 0.15)
	if blows: blows.k = move_toward(gale.get("k", 0.0), 1.0, 0.012); gale = blows
	elif gale: gale.k -= 0.012; if gale.k <= 0.0 or view.bend < 1.0: gale = {}
	for k in folk.size(): folk[k].visible_instance_count = at[k]
	for i in range(used, sleds.size()): for n in sleds[i]: n.visible = false
	if not beats: for l in drum: for n in l: n.visible = false
	for key in stood.keys(): if not live.has(key): stood.erase(key)
func _put(parts: Array, q: Dictionary, head: Vector3, size: Vector3) -> void:
	var up: Vector3 = q.d * view.F; var on: Vector3 = q.get("lie", q.d) * view.F; up = on if q.has("lie") else up; var a := head * view.F; a = (a - up * up.dot(a)).normalized(); var t := Transform3D(Basis(a, up, a.cross(up)).scaled(size), view.to_world(q.d, q.h)); for n in parts: n.visible = true; n.transform = t
## Everyone's place while they stand there, worked out once: finding the height of the ground is slow.
func _stand(p: Planet, v: Dictionary, d: Vector3, x: float) -> Dictionary:
	var to := Convoy.spot(p, v.from, v.to, v.way, clampf(x + (-0.001 if v.back else 0.001), 0.0, 1.0)); var head := to - Convoy.spot(p, v.from, v.to, v.way, x); if head.length() < 1e-9: head = p.cities[v.to].f.y - d
	head = (head - d * d.dot(head)).normalized(); var side := d.cross(head).normalized(); var out := {n = v.n, x = x, head = head, folk = [], sleds = [], low = 1.0, long = int(v.hold)}; var put := func(back: float, across: float) -> Dictionary: var e: Vector3 = (d * Planet.R - head * back + side * across).normalized(); return {d = e, h = view.ground(e)}
	var mid := person(v.n - 1) * 0.5
	for i in int(v.n): var s := fmod((int(v.id) * 7 + i) * 0.618, 1.0); var q: Dictionary = put.call(person(i) - mid, (s - 0.5) * 1.8); q.side = s; q.turn = (s - 0.5) * 0.7; out.folk.append(q)
	for j in teams(v.n): # a sledge lies on the slope it stands on
		var q: Dictionary = put.call(sledge(j) - mid, 0.0); var f: Dictionary = put.call(sledge(j) - mid - 1.4, 0.0); var r: Dictionary = put.call(sledge(j) - mid, 1.0); q.lie = (d + head * -(f.h - q.h) / 1.4 + side * -(r.h - q.h)).normalized(); out.sleds.append(q)
	out.drum = put.call(mid + 34.0, 9.0); return out
