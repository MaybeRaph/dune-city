class_name Gauges extends Control
## What is left in the city's water store, on a small stone plaque over every cistern and great well: while a wind or a storm eats into it, or while a cistern is being placed.
## Blue is what will still be there when the wind ends, orange what it will take. They all show the one store, so close neighbours share a plaque.
const CALM := 0.78 # how solid a plaque gets
var bar: Builder; var made := {}; var size_k := 0.0
func _init(b: Builder) -> void: bar = b; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE
func _plaque() -> Dictionary: # small and quiet: the number is in the bar at the top
	var k := bar.k; var p := Slab.new(k, Vector4(8, 4, 9, 4), 3.0).with("groove", 0.0).with("solid", 0.80); p.modulate.a = 0.0; add_child(p); var h := HBoxContainer.new(); bar._gap(h, 5); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(h)
	h.add_child(bar._glyph("cistern", 13, Color(Ui.SAND, 0.55))); var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; v.custom_minimum_size.x = 34 * k; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(v)
	var stay := bar._track(v, 0.0, 3, Color(bar.HUES.airwell, 0.80)); var goes := ColorRect.new(); goes.color = Ui.SPICE; goes.anchor_bottom = 1.0; goes.mouse_filter = Control.MOUSE_FILTER_IGNORE; stay.get_parent().add_child(goes)
	return {box = p, stay = stay, goes = goes, at = Vector2.ZERO, on = false}
func _process(dt: float) -> void:
	var s: Sim = bar.main.sim; var bad := s.dry() or s.storm(); var show_: bool = (bad or bar.tool in ["cistern", "deepcistern"]) and bar.main.dist < 1500.0 and not (bar.main.globe and bar.main.globe.on)
	if size_k != bar.k: for q in made.values(): q.box.queue_free()
	if size_k != bar.k: made.clear(); size_k = bar.k
	for q in made.values(): q.on = false
	if show_:
		var full := clampf(s.water / maxf(s.holds, 1.0), 0.0, 1.0); var falls := bad and s.used > s.made; var low := clampf(s.after_wind() / maxf(s.holds, 1.0), 0.0, full) if falls else full; var taken: Array[Rect2] = []; var top := 170.0 * bar.k; var foot: float = size.y - 150.0 * bar.k
		for id in s.wells:
			if not s.houses.has(id) or s.pieces()[s.houses[id].piece].get("store", 0.0) < 200.0: continue
			var m := s.middle(s.houses[id]); var at: Vector2 = bar.marks.on_screen(m.x, m.y, 20.0); if at.x < 0.0 or at.x > size.x or at.y < top or at.y > foot: continue
			var room := Rect2(at - Vector2(125, 100) * bar.k, Vector2(250, 200) * bar.k); if taken.any(func(r): return r.intersects(room)): continue
			taken.append(room); if not made.has(id): made[id] = _plaque()
			var q: Dictionary = made[id]; q.on = true; q.at = at; q.stay.anchor_right = low; q.goes.anchor_left = low; q.goes.anchor_right = full; q.goes.color.a = 0.70 + 0.12 * sin(Time.get_ticks_msec() * 0.002)
	for id in made.keys():
		var q: Dictionary = made[id]; q.box.modulate.a = move_toward(q.box.modulate.a, CALM if q.on else 0.0, dt * 2.5); if q.box.modulate.a <= 0.0 and not q.on: q.box.queue_free(); made.erase(id); continue
		if not q.on: var h: Variant = s.houses.get(id); if h != null: var m := s.middle(h); q.at = bar.marks.on_screen(m.x, m.y, 20.0)
		q.box.position = (q.at - Vector2(q.box.size.x / 2, q.box.size.y + 3.0 * bar.k)).round()
