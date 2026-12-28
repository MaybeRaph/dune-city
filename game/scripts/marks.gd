class_name Marks extends Control
## Thin markers drawn over the desert: spice fields while a desert tool is held, harvesters with their routes and how full they are, thumpers, and the worm.
var bar: Builder; var font: Font; var over := 0 # the field under the mouse
func _init(b: Builder) -> void: bar = b; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _process(_dt: float) -> void: queue_redraw()
func on_screen(x: float, z: float, up := 0.0) -> Vector2:
	var cam: Camera3D = bar.main.cam; var p := Vector3(x, bar.main.land_y(x, z) + up, z); return Vector2(-1e6, 0) if cam.is_position_behind(p) else cam.unproject_position(p)
## A quiet label: dark plate, thin line, small text.
func _tag(at: Vector2, rows: Array, line: Color, filled := false) -> void:
	if not Rect2(Vector2.ZERO, size).grow(400.0 * bar.k).has_point(at): return # far off the screen its corners would fall together, which can't be drawn
	var k := bar.k; var fs := roundi(15 * k); var w := 0.0; for r in rows: w = maxf(w, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var box := Rect2(at - Vector2(w / 2 + 9 * k, 0), Vector2(w + 18 * k, (19 * rows.size() + 9) * k)); var s := 4.0 * k; var a := box.position; var b := box.end
	draw_colored_polygon(PackedVector2Array([a + Vector2(s, 0), Vector2(b.x - s, a.y), Vector2(b.x + s, b.y), Vector2(a.x - s, b.y)]), line if filled else Ui.NIGHT); draw_rect(Rect2(a.x + s, a.y, box.size.x - 2 * s, maxf(2, 2 * k)), line)
	for i in rows.size(): draw_string(font, box.position + Vector2(9 * k, (19 * i + 19) * k), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.10, 0.05, 0.02) if filled else Ui.SAND if i == 0 else Color(Ui.SAND, 0.7))
func _ring(f: Dictionary, col: Color, wide: float) -> void:
	var pts := PackedVector2Array(); var r: float = f.r * 1.02
	for i in 49: var a := i / 48.0 * TAU; var p := on_screen(f.x + cos(a) * r, f.z + sin(a) * r, 1.0); if p.x < -1e5: return
	for i in 49: var a := i / 48.0 * TAU; pts.append(on_screen(f.x + cos(a) * r, f.z + sin(a) * r, 1.0))
	draw_polyline(pts, col, wide, true)
func _circle(x: float, z: float, r: float, col: Color, wide: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := i / 32.0 * TAU; var p := on_screen(x + cos(a) * r, z + sin(a) * r, 1.0)
		if p.x < -1e5: return
		pts.append(p)
	draw_polyline(pts, col, wide, true)
func _draw() -> void:
	if font == null: font = bar._font(500, 0)
	var s: Sim = bar.main.sim; var d := s.sands; var k := bar.k
	if (s.dry() or s.storm() or bar.tool == "cistern") and bar.main.dist < 1500.0: # what is left in every large store, and how far this wind will bring it down
		var full := clampf(s.water / maxf(s.holds, 1.0), 0.0, 1.0); var low := clampf(s.after_wind() / maxf(s.holds, 1.0), 0.0, full); var falls := s.used > s.made and (s.dry() or s.storm()); var hue: Color = bar.HUES.airwell
		for id in s.wells:
			var h: Dictionary = s.houses[id]; if Sim.WORKS[h.piece].store < 200.0: continue
			var m := s.middle(h); var at := on_screen(m.x, m.y, 19.0); if at.x < -1e5: continue
			var tall := 38.0 * k; var wide := 9.0 * k; var a := at - Vector2(wide / 2, tall + 6 * k); draw_rect(Rect2(a, Vector2(wide, tall)).grow(2.0 * k), Ui.NIGHT); draw_rect(Rect2(a + Vector2(0, tall * (1.0 - low)), Vector2(wide, tall * low)), hue)
			if falls: var t := fmod(Time.get_ticks_msec() * 0.0009, 1.0); draw_rect(Rect2(a + Vector2(0, tall * (1.0 - full)), Vector2(wide, tall * (full - low))), Color(Ui.SPICE, 0.85)); var y := a.y + tall * (0.15 + 0.55 * t); draw_polyline(PackedVector2Array([Vector2(a.x + wide + 5 * k, y), Vector2(a.x + wide + 9 * k, y + 5 * k), Vector2(a.x + wide + 13 * k, y)]), Color(Ui.SPICE, sin(PI * t)), maxf(1.0, 2.0 * k), true)
	var red := Color(0.92, 0.27, 0.12); var hunted: int = d.worm.rig if d.worm.get("state", "") in ["hunt", "strike"] and d.worm.kind == "rig" and d.worm.seen else 0
	if bar.tool in bar.DESERT:
		for f in d.fields:
			var hot: bool = f.id == over; _ring(f, Ui.SPICE if hot else Color(Ui.SAND, 0.75), (3.0 if hot else 1.6) * maxf(k, 1.0)); var at := on_screen(f.x, f.z + f.r, 1.0)
			if at.x > -1e5: _tag(at + Vector2(0, 14 * k), ["%d spice, %s" % [f.left, bar.danger(f)], "Veins known" if f.seen else "Not scouted"], Ui.SPICE if hot else Color(Ui.SAND, 0.4))
		if bar.aim != Vector3.INF and bar.tool != "scout" and bar.aim.z > Sands.LAND.position.y - 60.0: _circle(bar.aim.x, bar.aim.z, Sands.WIDE + 4.0, Ui.SPICE, 2.4 * maxf(k, 1.0))
	elif bar.chosen_field: var f := d.field(bar.chosen_field); if not f.is_empty(): _ring(f, Ui.SPICE, 2.0 * maxf(k, 1.0))
	for r in d.rigs: # the routes, and a number with how full it is
		if r.state != Sands.WORK: continue
		var u: Dictionary = bar.main.desert.units.get(r.id, {}); var mine: bool = r.id == bar.chosen_rig; var top: Vector2 = on_screen(r.x, r.z, 27.0)
		if not u.has("last") or top.x < -1e5: continue
		if r.path.size() and (mine or bar.drawing == r.id):
			var line := PackedVector2Array([on_screen(r.x, r.z, 2.0)])
			for p in r.path: line.append(on_screen(p.x, p.y, 2.0))
			if not Array(line).any(func(q): return q.x < -1e5): draw_polyline(line, Color(Ui.SPICE, 0.9), 2.4 * maxf(k, 1.0), true); draw_circle(line[-1], 4.5 * maxf(k, 1.0), Ui.SPICE)
		if mine: _circle(r.x, r.z, 23.0, Ui.SPICE, 2.0 * maxf(k, 1.0))
		var col := red if r.id == hunted else Ui.SPICE if mine else Color(Ui.SAND, 0.5); var name_ := "%d" % d.number(r) + ("  still" if r.still else "  waiting" if r.called else ""); var at := top - Vector2(0, 30 * k); _tag(at, [name_], col); var wide := 46.0 * k; var low := at + Vector2(-wide / 2, 31 * k)
		draw_rect(Rect2(low, Vector2(wide, 4 * k)), Color(Ui.NIGHT, 0.8)); draw_rect(Rect2(low, Vector2(wide * r.load / Sands.HOLD, 4 * k)), Ui.SPICE)
	for q in d.thumpers: var at := on_screen(q.x, q.z, 20.0); if at.x > -1e5: _tag(at - Vector2(0, 26 * k), ["Thumper, %d s" % ceili((Sands.BEAT - q.t) / Sim.RATE)], Color(Ui.SAND, 0.5))
	if d.worm.get("state", "") != "hunt" or not d.worm.seen: return
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006); var prey := d.rig(d.worm.rig); var timed: bool = d.worm.kind == "rig" and not prey.is_empty() and d.watched(prey.x, prey.z); var a := on_screen(d.worm.x, d.worm.z, 6.0); var b := on_screen(d.worm.tx, d.worm.tz, 8.0)
	if a.x > -1e5 and b.x > -1e5: draw_dashed_line(a, b, Color(red, 0.55), 2.0 * maxf(k, 1.0), 10.0 * k)
	var edge := 60.0 * k; var in_view := a.x > edge and a.y > 150 * k and a.x < size.x - edge and a.y < size.y - 190 * k
	if not in_view: # keep it at the rim of the screen, on the side it comes from
		var o: Vector3 = bar.main.cam.global_basis.inverse() * (Vector3(d.worm.x, 0, d.worm.z) - Vector3(bar.main.focus.x, 0, bar.main.focus.z)); var way := Vector2(o.x, -o.y).normalized(); var mid := size / 2; var t := minf((mid.x - edge) / maxf(absf(way.x), 0.001), (mid.y - 190 * k) / maxf(absf(way.y), 0.001)); a = mid + way * t
	var q := (9.0 + 3.0 * beat) * k; draw_colored_polygon(PackedVector2Array([a + Vector2(0, -q), a + Vector2(q, 0), a + Vector2(0, q), a + Vector2(-q, 0)]), Color(red, 0.95)); _tag(a + Vector2(0, 16 * k), ["Worm, %d s" % ceili(d.worm_in(prey)) if timed else "Worm"], red)
