class_name GatherView
## Draws what lies in the land round a refuge, and the people who go out for it on foot. It only reads the rules (Refuge): spice and dew are part of the ground
## (ground.gdshader), wrecks are the machines' own models half under the sand, and a party walks in file.
## The desert people who come to visit walk the same way, riders stand on the back of their worm (desertview.gd), and whoever is lost lies in the sand.
const ACROSS := 2.3 # metres between two people in file
const ROOM := 48   # people of one kind that can be out at once
const STRIDE := 1.9 # metres for two steps
var view: DesertView; var main: Node; var mms: Array[MultiMesh] = []; var folk: Array[MultiMeshInstance3D] = []; var seen := {}; var wrecks := {}; var sleds := {}; var tents := {}; var there := {}; var was_n := 0
func _init(v: DesertView) -> void: view = v; main = v.main
func _make() -> void:
	var mesh: Dictionary = main._models("people"); var mat: ShaderMaterial = main.shader("people"); mat.set_shader_parameter("party", true)
	for k in 2:
		var mm: MultiMesh = main._crowd_mm(mesh["%s_lod0" % ["cloak", "robe"][k]], ROOM); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = mat; mi.custom_aabb = AABB(Vector3(-900, -30, -900), Vector3(1800, 220, 1800)); mi.visibility_range_end = 1500.0; main.land.add_child(mi); mms.append(mm); folk.append(mi)
func reset() -> void:
	for id in wrecks: _free(id)
	for d: Dictionary in [sleds, tents]: for id in d: for l in d[id]: for n in l: n.queue_free()
	sleds.clear(); tents.clear(); wrecks.clear(); seen.clear(); there.clear(); for mm in mms: mm.visible_instance_count = 0
	for m in main.soil: m.set_shader_parameter("damp_n", 0)
	was_n = 0
func _free(id: int) -> void: for part in wrecks[id]: for n in part: n.queue_free()
## Spice for the ground to draw, as [x, z, radius, how strong]. Things come out of the sand and go back into it slowly.
func patches(s: Refuge, dt: float) -> Array:
	var out := []; var wet := []; var here := {}
	for f in s.finds:
		here[f.id] = 1; there[f.id] = [move_toward(there[f.id][0], 1.0, dt * 0.25) if there.has(f.id) else 1.0 if s.tick - f.born > 60 else 0.0, f.kind, f.x, f.z, sqrt(f.left / 110.0)]
	for id in there.keys():
		var t: Array = there[id]; if not here.has(id): t[0] = move_toward(t[0], 0.0, dt * 0.25)
		if t[0] <= 0.0 and not here.has(id): there.erase(id); continue
		var v := Vector4(t[2], t[3], 9.0 + 17.0 * t[4], t[0])
		if t[1] == "spice": out.append(v)
		elif t[1] == "hollow": v.z = 7.0 + 8.0 * t[4]; wet.append(v)
	if wet.size() or was_n: for m in main.soil: m.set_shader_parameter("damp_n", mini(wet.size(), 8)); m.set_shader_parameter("damp", view._fill(wet, 8))
	was_n = wet.size(); return out
## Where a party is on screen, between two steps of the rules.
func place(id: int) -> Vector3: return seen[id].pos if seen.has(id) else Vector3.INF
func frame(dt: float, s: Refuge, fresh: bool, part: float, pace: float) -> void:
	if s == null: return
	if mms.is_empty(): _make()
	for f in s.finds: if f.kind in ["wreck", "teeth"] and not wrecks.has(f.id): _wreck(f)
	for id in wrecks.keys():
		var up: float = there[id][0] if there.has(id) else 0.0
		if not there.has(id) and s.find(id).is_empty(): _free(id); wrecks.erase(id); continue
		for part_ in wrecks[id]: for n in part_: n.position.y = n.get_meta("y") - 14.0 * (1.0 - DesertView._ease(up)); n.visible = up > 0.0
	var live := {}; var at := [0, 0]
	for f in s.finds: if f.kind == "lost" and there.has(f.id): # face down where they fell, half blown over
		var b := Basis(Vector3.UP, f.id * 2.4) * Basis(Vector3.RIGHT, PI / 2); mms[f.id % 2].set_instance_transform(0, Transform3D(b, Vector3(f.x, 0.22 - 0.9 * (1.0 - there[f.id][0]), f.z))); mms[f.id % 2].set_instance_custom_data(0, Color(0.4, 0.0, 0.0, 0.72)); at[f.id % 2] = 1
	for p: Dictionary in s.parties + ([s.visit] if s.visit else []):
		var theirs: bool = s.visit and p.id == s.visit.id
		live[p.id] = 1; if not seen.has(p.id): seen[p.id] = {trail = [], dir = p.dir, gone = 0.0, n = p.n, walk = 0.0}
		var u: Dictionary = seen[p.id]; var q := view._slide(u, p.x, p.z, fresh, part); var old: Vector2 = u.get("at", q); var go := q.distance_to(old); u.at = q; u.gone += go; var walks := clampf(go / maxf(dt, 0.0001) / 2.0, 0.0, 1.0) if dt > 0.0 else 0.0
		if p.state != Refuge.AT_IT and go > 0.01: u.dir = view._aim(u.dir, (q - old).angle(), 1.0 - exp(-dt * 3.0 * maxf(pace, 0.4)))
		if u.trail.is_empty() or u.trail[0].distance_to(q) > 1.2: u.trail.push_front(q); if u.trail.size() > (64 if p.kind == "convoy" else 16): u.trail.pop_back()
		u.pos = Vector3(q.x, main.land_y(q.x, q.y), q.y); u.walk = move_toward(u.walk, walks, dt * 3.0)
		if p.state != Refuge.OUT and p.state != Refuge.BACK or s.hushed: u.walk = 0.0
		if p.state == Refuge.AT_IT and not theirs and not s.hushed and dt > 0.0 and p.kind != "hollow" and not s.full(p) and randf() < dt * pace * 1.6: var a := randf() * TAU; view._puff(u.pos + Vector3(cos(a) * 6.0, 0.4, sin(a) * 6.0), 1.4, 6.0, 3.0, Vector3(1.0, 0.7, -1.6), 0.5)
		if p.state == Refuge.CALL or p.state == Refuge.ALOFT: _riders(s, p, u, q, dt, pace, at); continue
		var under: bool = not theirs and s.under(p); u.dug = move_toward(u.get("dug", float(under)), float(under), dt * maxf(pace, 0.4) * 0.3); if u.dug > 0.0 or tents.has(p.id): _tents(p, u, q, dt, pace)
		if u.dug > 0.7: # nobody to be seen
			if p.kind == "convoy": _haul(p, u, q)
			continue
		for i: int in p.n:
			var side := fmod((p.id * 7 + i) * 0.618, 1.0); var c := q; var face: float = u.dir; var step: float = u.walk; var low := 1.0
			if theirs and p.state == Refuge.AT_IT: # they stand and wait, side by side, whoever is hurt laid down before them
				var fire: Vector2 = s.middle(s.hearth()); face = (fire - q).angle(); var f := Vector2.from_angle(face); c = q + Vector2(-f.y, f.x) * (i - (p.n - 1) * 0.5) * 1.9 - f * absf(i - (p.n - 1) * 0.5) * 0.5
				if p.kind == "hurt" and i == p.n - 1:
					c = q + f * 1.8; mms[i % 2].set_instance_transform(at[i % 2], Transform3D(Basis(Vector3.UP, -face) * Basis(Vector3.RIGHT, -PI / 2), Vector3(c.x, 0.3, c.y))); mms[i % 2].set_instance_custom_data(at[i % 2], Color(side, 0.0, 0.0, 0.72)); at[i % 2] += 1; continue
			elif p.state == Refuge.AT_IT: # round what they found, bent over it
				var a: float = i * TAU / Refuge.CREW + side + 0.12 * sin(main.film_clock * 0.21 + i * 1.7); var r := 3.4 + 3.4 * side; c = q + Vector2(cos(a), sin(a)) * r; face = a + PI; low = 0.80 + 0.14 * sin(main.film_clock * (1.1 + side) + i * 2.1) if not s.hushed else 0.45
			else:
				var want: float = (ConvoyView.person(i) if p.kind == "convoy" else i * ACROSS) + ACROSS * (0.3 * side - 0.15) * minf(i, 1.0); var from: Vector2 = q
				for w: Vector2 in u.trail:
					var d := from.distance_to(w); if d >= want: c = from.move_toward(w, want); want = -1.0; break
					want -= d; from = w; c = w
				if want > 0.0: c = from - Vector2(cos(u.dir), sin(u.dir)) * want
				c += Vector2(-sin(u.dir), cos(u.dir)) * (side - 0.5) * 1.5; if s.hushed: low = 0.35
			low = lerpf(low, 0.2, minf(u.dug * 1.4, 1.0)); var k: int = (i + p.id) % 2; var b := Basis(Vector3.UP, PI / 2 - face) * Basis.from_scale(Vector3(1.0, low, 1.0)); var t := Transform3D(b, Vector3(c.x, 0, c.y)); if at[k] >= ROOM: continue
			mms[k].set_instance_transform(at[k], t); mms[k].set_instance_custom_data(at[k], Color(side, fposmod(u.gone / STRIDE + side, 1.0), step, _cloth(i, side, theirs, p))); at[k] += 1
		if p.kind == "convoy": _haul(p, u, q)
	for d: Dictionary in [sleds, tents]:
		for id in d.keys():
			if live.has(id): continue
			for l in d[id]: for n in l: n.queue_free()
			d.erase(id)
	for k in 2: mms[k].visible_instance_count = at[k]
	for id in seen.keys(): if not live.has(id): seen.erase(id)
## The desert people, and whoever wears one of their suits, go in the same dun cloth. Everyone else wears what they came in.
static func _cloth(i: int, side: float, theirs: bool, p: Dictionary) -> float: return 0.72 if theirs or i < p.get("dressed", 0) else 0.15 + 0.3 * side
## Those who wait beside their thumper, step out of the worm's way, climb up its side and stand on its back, two by two, the sledges behind them.
func _riders(s: Refuge, p: Dictionary, u: Dictionary, q: Vector2, dt: float, pace: float, at: Array) -> void:
	var w := s.sands.worm; var up: bool = w.get("kind", "") == "ride" and w.state in ["mount", "ride"]; u.climb = move_toward(u.get("climb", 1.0 if p.state == Refuge.ALOFT else 0.0), 1.0 if up and (p.state == Refuge.ALOFT or w.t > 12) else 0.0, dt * maxf(pace, 0.4) * 0.22)
	if p.state == Refuge.CALL: var way := Vector2.from_angle(w.dir if w else p.id * 1.3); u.aside = u.get("aside", way.orthogonal()).lerp(way.orthogonal() * (1.0 if u.get("aside", way.orthogonal()).dot(way.orthogonal()) >= 0.0 else -1.0), 1.0 - exp(-dt * 2.0))
	var off: Vector2 = u.get("aside", Vector2.RIGHT); var by := q + off.normalized() * lerpf(10.0, 47.0, clampf(view.rise * 1.6, 0.0, 1.0)); var ahead := view.bed.basis.y; var f := Vector2(ahead.x, ahead.z).angle(); var rows: int = (p.n + 1) / 2
	var place := func(low: Vector2, a: float, across: float, e: float) -> Vector3: # up its side in a curve, as a hook would hold
		var ground := Vector3(low.x, main.land_y(low.x, low.y), low.y); if e <= 0.0: return ground
		var side := signf((low - Vector2(view.bed.origin.x, view.bed.origin.z)).dot(Vector2(view.bed.basis.x.x, view.bed.basis.x.z))); return ground.lerp(view.ridge(a, lerpf(side * 24.0, across, e)), minf(e * 2.2, 1.0))
	for i: int in p.n:
		var side := fmod((p.id * 7 + i) * 0.618, 1.0); var a := i * 2.399; var e := DesertView._ease(clampf(u.climb * 1.7 - 0.7 * i / p.n, 0.0, 1.0)); var on: Vector3 = place.call(by + Vector2(cos(a), sin(a)) * (1.5 + 0.9 * sqrt(i)), 8.0 - 2.7 * (i / 2), 1.7 if i % 2 else -1.7, e)
		var k: int = (i + p.id) % 2; if at[k] >= ROOM: continue
		var face := lerp_angle((q - by).angle(), f, e) + (side - 0.5) * 0.5; mms[k].set_instance_transform(at[k], Transform3D(Basis(Vector3.UP, PI / 2 - face), Vector3(on.x, on.y - main.land_y(on.x, on.z), on.z))); mms[k].set_instance_custom_data(at[k], Color(side, fposmod(main.film_clock * 0.9 + side, 1.0), 0.8 if e > 0.0 and e < 1.0 else 0.0, _cloth(i, side, false, p))); at[k] += 1
	var l: Array = sleds.get_or_add(p.id, []); var n := ConvoyView.teams(p.n); while l.size() < n: l.append(view._make("sledge", 0.35 + 0.1 * (l.size() % 3)))
	for j in l.size():
		if j >= n: view._show(l[j], false); continue
		var e := DesertView._ease(clampf(u.climb * 1.4 - 0.4, 0.0, 1.0)); var on: Vector3 = place.call(by + off.normalized() * 6.0 + off.orthogonal().normalized() * (j - (n - 1) * 0.5) * 3.4, 8.0 - 2.7 * rows - 3.4 - 5.2 * j, 0.0, e)
		view._show(l[j], true, Transform3D(Basis(ahead, view.bed.basis.z, view.bed.basis.x) if e > 0.5 else Basis(Vector3.UP, -off.angle()), on))
## A point so many metres back along the way a party has come.
static func _behind(u: Dictionary, q: Vector2, want: float) -> Vector2:
	var from := q
	for w: Vector2 in u.trail:
		var d := from.distance_to(w); if d >= want: return from.move_toward(w, want)
		want -= d; from = w
	return from - Vector2(cos(u.dir), sin(u.dir)) * want
## Three people to a tent, in a loose row where they stood: they rise as the sand is dug away, and only the ridge and the air tube are left to see.
const EACH := 3
func _tents(p: Dictionary, u: Dictionary, q: Vector2, dt: float, pace: float) -> void:
	var l: Array = tents.get_or_add(p.id, []); var n := ceili(float(p.n) / EACH); while l.size() < n: l.append(view._make("tent", 0.9))
	for j in l.size():
		if j >= n or u.dug <= 0.02: view._show(l[j], false); continue
		var side := fmod((p.id * 7 + j) * 0.618, 1.0); var c := _behind(u, q, j * 4.4) + Vector2(-sin(u.dir), cos(u.dir)) * ((side - 0.5) * 2.0 + (2.6 if j % 2 else -0.6)); var h: float = main.land_y(c.x, c.y)
		view._show(l[j], true, Transform3D(view._lie(c, Basis(Vector3.UP, -u.dir + (side - 0.5) * 1.1), 3.0), Vector3(c.x, h - 1.7 * (1.0 - DesertView._ease(u.dug)), c.y)))
		if u.dug < 0.95 and dt > 0.0 and randf() < dt * pace * 2.0: view._puff(Vector3(c.x, h + 0.3, c.y), 1.0, 4.5, 2.4, Vector3(0.8, 0.8, -1.4), 0.45)
## The sledges of a convoy, between those who pull them.
func _haul(p: Dictionary, u: Dictionary, q: Vector2) -> void:
	var l: Array = sleds.get_or_add(p.id, []); var n := ConvoyView.teams(p.n); while l.size() < n: l.append(view._make("sledge", 0.35 + 0.1 * (l.size() % 3)))
	for j in l.size():
		if j >= n: view._show(l[j], false); continue
		var far := ConvoyView.sledge(j); var a := _behind(u, q, far - 1.5); var b := _behind(u, q, far + 1.5); var m := _behind(u, q, far); var f := Vector3(a.x, main.land_y(a.x, a.y), a.y) - Vector3(b.x, main.land_y(b.x, b.y), b.y); f = f.normalized() if f.length() > 0.1 else Vector3(cos(u.dir), 0, sin(u.dir)); var side := f.cross(Vector3.UP).normalized()
		view._show(l[j], true, Transform3D(Basis(f, side.cross(f), side), Vector3(m.x, main.land_y(m.x, m.y), m.y)))
## An old machine that came down here long ago, or a ship that should never have tried.
func _wreck(f: Dictionary) -> void:
	if f.kind == "teeth":
		var t_: Array = view._make("teeth", 0.9); var ty: float = main.land_y(f.x, f.z); ty -= 0.9; view._show(t_, true, Transform3D(view._lie(Vector2(f.x, f.z), Basis(Vector3.UP, f.id * 1.7), 4.0), Vector3(f.x, ty, f.z))); for q in t_: q.set_meta("y", ty)
		wrecks[f.id] = [t_]; return
	var look := fmod(f.id * 0.377, 1.0); var big: bool = look > 0.45; var n: Array = view._make("carrier" if big else "flyer", 0.12 + 0.2 * look); var turn := Basis(Vector3.UP, look * 37.0) * Basis(Vector3.RIGHT, 0.34 if big else 0.42) * Basis(Vector3.BACK, 0.22 - 0.5 * fmod(look * 5.0, 1.0)); var y: float = main.land_y(f.x, f.z) - (1.5 if big else 0.6)
	var t := Transform3D(turn, Vector3(f.x, y, f.z)); view._show(n, true, t); for q in n: q.set_meta("y", y)
	wrecks[f.id] = [n]; if big: return
	var w: Array = view._make("wing", 0.12 + 0.2 * look); var wy := y + 0.5; view._show(w, true, Transform3D(Basis(Vector3.UP, look * 20.0) * Basis(Vector3.RIGHT, 0.12), Vector3(f.x + 9.0, wy, f.z + 5.0))) # a wing lies beside it
	for q in w: q.set_meta("y", wy)
	wrecks[f.id].append(w)
