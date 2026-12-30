class_name PlanetMarks extends Ui
## What is written over the planet: the cities, the ships and their routes, and one button that takes you out to the globe and back. Click a city to fly there,
## a ship to follow it.
var view: PlanetView; var main: Node; var pad: Control; var font: Font; var back: Button; var hits := []; var press := Vector2.INF; var fade := 0.0; var hint: Label; var list: VBoxContainer; var listed := ""; var plate: StyleBoxFlat; var due := 0.0; var plan: Button; var refuge: Button
const HUES := [SPICE, Color(0.45, 0.78, 0.82), Color(0.80, 0.86, 0.52), Color(0.90, 0.55, 0.52)] # the players, in the order they came
func _init(m: Node, v: PlanetView) -> void: main = m; view = v; layer = 4
func _ready() -> void: _build(); get_viewport().size_changed.connect(_build)
func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(size.y / 1080.0, size.x / 1500.0) * grow); font = _font(500, 0)
	pad = Control.new(); pad.set_anchors_preset(Control.PRESET_FULL_RECT); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; pad.draw.connect(_paint); add_child(pad)
	var row := HBoxContainer.new(); _gap(row, 8); row.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); row.grow_horizontal = Control.GROW_DIRECTION_BEGIN; row.offset_top = 104 * k; row.offset_right = -26 * k; add_child(row); var send := _button("Cargo  (Enter)", 17, func() -> void: main.cargo.toggle()); row.add_child(send); plan = _button("The deep desert", 17, func() -> void: main.expedition.toggle()); refuge = _button("Your refuge", 17, func() -> void: view.go(main.realm.rules.refuge(main.realm.me))); row.add_child(plan); row.add_child(refuge); back = _button("", 17, view.toggle); row.add_child(back)
	list = VBoxContainer.new(); _gap(list, 5); list.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); list.grow_horizontal = Control.GROW_DIRECTION_BEGIN; list.offset_top = 152 * k; list.offset_right = -26 * k; add_child(list); listed = ""
	var shade := StyleBoxFlat.new(); shade.bg_color = Color(NIGHT, 0.80); shade.content_margin_left = 18 * k; shade.content_margin_right = 18 * k; shade.content_margin_top = 9 * k; shade.content_margin_bottom = 9 * k; shade.border_color = Color(SAND, 0.4); shade.border_width_bottom = roundi(maxf(k, 1));
	for b in [send, plan, refuge, back]: _dress(b, false, Vector2(18, 9), true); b.add_theme_stylebox_override("normal", shade)
	plate = shade
	hint = _label("", 15, SAND); var under := StyleBoxFlat.new(); under.bg_color = Color(NIGHT, 0.55); under.set_corner_radius_all(roundi(3 * k)); under.content_margin_left = 14 * k; under.content_margin_right = 14 * k; under.content_margin_top = 5 * k; under.content_margin_bottom = 5 * k; hint.add_theme_stylebox_override("normal", under); hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); hint.grow_horizontal = Control.GROW_DIRECTION_BOTH; hint.grow_vertical = Control.GROW_DIRECTION_BEGIN; hint.offset_bottom = -30 * k; add_child(hint)
func _process(dt: float) -> void:
	visible = view.ready and not (main.title and main.title.on); if not visible: return
	fade = move_toward(fade, 1.0 if view.on and main.dist > 3200.0 else 0.0, dt * 2.5); back.text = "Back to the city  (Tab)" if view.on else "Planet  (Tab)"
	due -= dt; if due <= 0.0: due = 0.5; _players(); plan.visible = Expedition.ready_for(main.realm); var j: int = main.realm.rules.refuge(main.realm.me); refuge.visible = j >= 0 and (view.on or main.globe.cur != j)
	hint.visible = view.on; hint.text = "Following the convoy. Scroll to zoom, W A S D to let go." if view.watch < 0 else "Following the freighter. Scroll to zoom, W A S D to let go." if view.watch else "Click a city to fly there, or a ship to follow it. Drag to turn the planet, scroll to zoom." if main.dist > 6000.0 else "W A S D to move, drag to look around, scroll to zoom."
	pad.queue_redraw()
## Who is playing, and how their city is doing. A click flies there.
func _players() -> void:
	var r: Realm = main.realm; if not r.shared:
		if listed != "": listed = ""; for c in list.get_children(): c.queue_free()
		return
	var rows := []; for p in r.rules.players.size():
		var h := r.rules.held(p); var s: Dictionary = r.sum(h[0]) if h.size() else {}; rows.append(["%s%s   %s" % [r.player(p), " (you)" if p == r.me else "", "away" if not r.online(p) else "choosing a land" if h.is_empty() else "%s, %s people" % [s.get("rank", Stages.LIST[s.get("stage", 0)].name), Builder._big(s.get("people", 0))]], p, h[0] if h.size() else -1, r.online(p)])
	var code: String = r.link.way if r.link and r.link.host and r.link.way.length() == 11 else ""; if str(rows) + code == listed: return
	listed = str(rows) + code; for c in list.get_children(): list.remove_child(c); c.queue_free()
	for q in rows:
		var b := _button(q[0], 15, func() -> void: if q[2] >= 0: view.go(q[2])); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; _dress(b, false, Vector2(14, 5)); var box: StyleBoxFlat = plate.duplicate(); box.border_width_bottom = 0; box.border_width_left = roundi(5 * k); box.border_color = Color(HUES[q[1]], 1.0 if q[3] else 0.35); box.content_margin_top = 5 * k; box.content_margin_bottom = 5 * k; b.add_theme_stylebox_override("normal", box); b.modulate.a = 1.0 if q[3] else 0.7; list.add_child(b)
	if code != "": var b := _button("Code for friends: %s   Copy" % code, 15, func() -> void: DisplayServer.clipboard_set(code)); _dress(b, false, Vector2(14, 5)); var box: StyleBoxFlat = plate.duplicate(); box.border_width_bottom = 0; box.content_margin_top = 5 * k; box.content_margin_bottom = 5 * k; b.add_theme_stylebox_override("normal", box); list.add_child(b)
func _seen(d: Vector3, h: float) -> Vector2: # on screen, or far off it when behind the horizon
	var c := view.eye(); var far := c.length(); var p := d * (Planet.R + h); var o := p - c; var t := -c.dot(o) / o.length_squared(); if t > 0.0 and t < 1.0 and (c + o * t).length() < Planet.R - 60.0: return Vector2(-1e6, 0)
	if far < 1.0: return Vector2(-1e6, 0)
	var w := view.to_world(d, h); var cam: Camera3D = main.cam; return Vector2(-1e6, 0) if cam.is_position_behind(w) else cam.unproject_position(w)
func _tag(at: Vector2, rows: Array, line: Color, a: float) -> Rect2:
	if not Rect2(-pad.size * 0.2, pad.size * 1.4).has_point(at): return Rect2(at, Vector2.ZERO)
	var fs := roundi(17 * k); var w := 0.0; for i in rows.size(): w = maxf(w, font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs if i == 0 else roundi(14 * k)).x)
	var box := Rect2(at - Vector2(w / 2 + 11 * k, 0), Vector2(w + 22 * k, (21 * rows.size() + 10) * k)); var s := 4.0 * k; var p := box.position; var q := box.end
	pad.draw_colored_polygon(PackedVector2Array([p + Vector2(s, 0), Vector2(q.x - s, p.y), Vector2(q.x + s, q.y), Vector2(p.x - s, q.y)]), Color(NIGHT, NIGHT.a * a)); pad.draw_rect(Rect2(p.x + s, p.y, box.size.x - 2 * s, maxf(2, 2 * k)), Color(line, line.a * a))
	for i in rows.size(): pad.draw_string(font, p + Vector2(11 * k, (21 * i + 21) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs if i == 0 else roundi(14 * k), Color(SAND if i == 0 else DIM, (1.0 if i == 0 else 0.75) * a))
	return box
static func days(sec: float) -> String: var d := sec * Sim.RATE / Sim.DAY; return "%.1f days" % d if d >= 1.0 else "%d hours" % maxi(1, roundi(d * 24.0))
func about(s: Dictionary) -> Array:
	var r := view.rules; var name_ := "Your freighter" if s.who == main.realm.me else "%s's freighter" % main.realm.player(s.who)
	if not s.busy: return [name_, "At %s" % r.cities[s.home].name]
	if s.get("wait", false): return [name_, "Waiting for the sandstorm to pass"]
	if s.back: return [name_, "Going home, %s" % days(r.eta(s))]
	return [name_, "Loading %s" % Realm.goods(s.load)] if s.t < Planet.LOAD else [name_, "%s for %s, %s" % [Realm.goods(s.load), r.cities[s.b].name, days(r.eta(s))]]
func _paint() -> void:
	hits = []; if not view.ready or not view.on: return
	var a := fade; var r := view.rules; var wide := maxf(1.6 * k, 1.5)
	if a > 0.01:
		for s in r.ships: # the route: flown part solid, the rest dotted
			if not s.busy: continue
			var e := r.ends(s); var p0: Vector3 = e[0]; var p1: Vector3 = e[1]; var q := r.gone(s) / r.leg(s); var last := Vector2(-1e6, 0); var w := view._way(s)
			for i in 97:
				var x := i / 96.0; var h := w[int((x if s.a == s.home else 1.0 - x) * (w.size() - 1))] if w.size() else 900.0; var p := _seen(p0.slerp(p1, x), h)
				if p.x > -1e5 and last.x > -1e5 and p.distance_to(last) < 3000.0 and (x <= q or i % 2): pad.draw_line(last, p, Color(SPICE, 0.85 * a) if x <= q else Color(SAND, 0.5 * a), wide, true)
				last = p
		for t in r.treks: _trek(t, a, wide)
		var seek: bool = Expedition.ready_for(main.realm) or main.expedition.visible
		for j in r.cities.size():
			if r.cities[j].who < 0:
				if Planet.deep(j) and (seek or r.treks.any(func(t): return t.to == j)): _bare(j, a)
				continue
			var f: Basis = r.cities[j].f; var p := _seen(f.y, 60.0); if p.x < -1e5: continue
			var s: Dictionary = main.realm.sum(j); var m := 7.0 * k; var hot: bool = p.distance_to(pad.get_local_mouse_position()) < 34.0 * k; var hue: Color = HUES[r.cities[j].who]; var col: Color = GLOW if hot else hue if main.realm.shared else SAND
			if main.dist > 22000.0: pad.draw_arc(p, m * 1.7, 0, TAU, 32, Color(col, 0.9 * a), wide, true); pad.draw_rect(Rect2(p - Vector2.ONE * m * 0.5, Vector2.ONE * m), Color(hue, a))
			var rows := [r.cities[j].name]; if s.has("people"): rows.append("%s, %s people" % [s.get("rank", Stages.LIST[s.stage].name), Builder._big(s.people)])
			if not main.realm.online(r.cities[j].who): rows.append("%s is away, so it rests" % main.realm.player(r.cities[j].who))
			if s.get("storm", false): rows.append("A sandstorm is over it")
			if s.get("hunt", false): rows.append("A worm is hunting there"); col = GLOW
			var up := 0.0 if main.dist > 22000.0 else clampf(1100.0 / (2.0 * main.dist * 0.2493) * pad.size.y, 0.0, pad.size.y * 0.3); var box := _tag(p + Vector2(0, 20 * k + up), rows, col, a); hits.append([box.merge(Rect2(p - Vector2.ONE * 26 * k, Vector2.ONE * 52 * k)), "city", j])
	for c in r.convoys: _convoy(c, a, wide)
	for s in r.ships:
		var u: Dictionary = view.hull.get(s.id, {}); if not u.has("dir") or view.watch == s.id and main.dist < 1500.0: continue
		if not s.busy and main.dist > 22000.0: continue # at home it is part of its city
		var p := _seen(u.dir, u.high); if p.x < -1e5: continue
		var m := 7.0 * k; var hot: bool = p.distance_to(pad.get_local_mouse_position()) < 26.0 * k; var col: Color = GLOW if hot else HUES[s.who]
		if u.far > 2500.0 and pad.get_rect().grow(200.0).has_point(p): pad.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -m), p + Vector2(m, 0), p + Vector2(0, m), p + Vector2(-m, 0)]), Color(col, 0.95))
		var box := _tag(p - Vector2(0, 68 * k), about(s), col, 1.0) if u.far < 160000.0 or hot else Rect2(p, Vector2.ZERO); hits.push_front([box.merge(Rect2(p - Vector2.ONE * 20 * k, Vector2.ONE * 40 * k)), "ship", s.id])
## A place in the deep desert where nobody lives yet.
func _bare(j: int, a: float) -> void:
	var c: Dictionary = view.rules.cities[j]; var p := _seen(c.f.y, 60.0); if p.x < -1e5: return
	var m := 8.0 * k; var hot: bool = p.distance_to(pad.get_local_mouse_position()) < 34.0 * k or main.expedition.visible and main.expedition.to == j; var col: Color = GLOW if hot else Color(SAND, 0.7)
	var ring := PackedVector2Array(); for i in 5: ring.append(p + Vector2(0, -m * 1.5).rotated(i * TAU / 4.0))
	pad.draw_polyline(ring, Color(col, col.a * a), maxf(1.6 * k, 1.5), true); var box := _tag(p + Vector2(0, 22 * k), [c.land] + ([about_free(j)] if hot else []), col, a); hits.append([box.merge(Rect2(p - Vector2.ONE * 26 * k, Vector2.ONE * 52 * k)), "deep", j])
func about_free(j: int) -> String: return "Nobody lives here" if Expedition.free_(main.realm, j) else "Someone is on the way here"
## People on their way through the desert: the way they have come, and where they are.
func _trek(t: Dictionary, a: float, wide: float) -> void:
	var r := view.rules; var p0: Vector3 = r.cities[t.from].f.y; var p1: Vector3 = r.cities[t.to].f.y; var at := r.trek_at(t, main.realm.left); var q := p0.angle_to(at) / maxf(p0.angle_to(p1), 1e-6); var last := Vector2(-1e6, 0); var hue: Color = HUES[t.who]
	for i in 121:
		var x := i / 120.0; var p := _seen(p0.slerp(p1, x), 60.0); if p.x > -1e5 and last.x > -1e5 and p.distance_to(last) < 3000.0 and i % 3: pad.draw_line(last, p, Color(hue, 0.9 * a) if x <= q else Color(SAND, 0.38 * a), wide, true)
		last = p
	var p := _seen(at, 60.0); if p.x < -1e5: return
	pad.draw_circle(p, 5.0 * k, Color(hue, a)); var left: float = (r.trek_long(t.from, t.to) - t.t) / Sim.RATE
	_tag(p - Vector2(0, 62 * k), ["Your people" if t.who == main.realm.me else "%s's people" % main.realm.player(t.who), "%s, %s" % ["Packing up" if t.t < Planet.CAMPS else "Bound for %s" % r.cities[t.to].land, days(left)]], hue, a)
## A convoy between a refuge and its city: the way it takes, there or home, and how it fares.
func _convoy(c: Dictionary, a: float, wide: float) -> void:
	var r := view.rules; var hue: Color = HUES[c.who]; var x := Convoy.part_of(r, c, main.realm.left); var last := Vector2(-1e6, 0); var mine: bool = c.who == main.realm.me
	if a > 0.01:
		for i in 121:
			var y := i / 120.0; var p := _seen(Convoy.spot(r, c.from, c.to, c.way, y), 60.0); if p.x > -1e5 and last.x > -1e5 and p.distance_to(last) < 3000.0 and i % 3: pad.draw_line(last, p, Color(hue, 0.9 * a) if (y >= x if c.back else y <= x) else Color(SAND, 0.38 * a), wide, true)
			last = p
	var p := _seen(view.seat(c), 60.0); if p.x < -1e5: return
	var hot: bool = p.distance_to(pad.get_local_mouse_position()) < 26.0 * k; a = maxf(a, smoothstep(1200.0, 1700.0, main.dist)); if a < 0.01: return
	var col: Color = RED if mine and c.state == "ask" and c.ask != "find" else GLOW if hot else hue; pad.draw_circle(p, 5.0 * k, Color(col, a))
	var box := _tag(p - Vector2(0, 62 * k), ["Your convoy" if mine else "%s's convoy" % main.realm.player(c.who), "%d people, %s" % [c.n, Trail.doing(r, c) if mine or c.state != "ask" else "lying still"]], col, a); hits.push_front([box.merge(Rect2(p - Vector2.ONE * 20 * k, Vector2.ONE * 40 * k)), "convoy", PlanetView.tag(c)])
func _hit(at: Vector2) -> bool:
	for h in hits:
		if h[0].has_point(at):
			if h[1] == "city": view.go(h[2])
			elif h[1] == "deep":
				if Expedition.ready_for(main.realm): main.expedition.open(h[2])
			else: view.follow(h[2])
			return true
	return false
func _unhandled_input(e: InputEvent) -> void:
	if not visible or main.busy(): return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_TAB: view.toggle(); get_viewport().set_input_as_handled()
	elif view.on and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: press = e.position
		elif press.distance_to(e.position) < 6.0 * maxf(k, 1.0): if _hit(e.position): get_viewport().set_input_as_handled()
	elif view.on and e is InputEventMouseMotion and e.button_mask == MOUSE_BUTTON_MASK_LEFT and main.dist > 6000.0:
		if press.distance_to(e.position) > 6.0 * maxf(k, 1.0): view.grab(e.relative)
		get_viewport().set_input_as_handled()
