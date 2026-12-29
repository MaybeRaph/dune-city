class_name Cargo extends Ui
## Sending goods to another city: what, how much and where to. Opens with Enter. Asking a friend for something uses the same panel.
var main: Node; var load := {spice = 0, water = 0, money = 0}; var to := -1; var again := false; var said := ""; var due := 0.0; var live := {}; var asking := false; var was_from := -1
const GOODS := [["spice", "Spice", "spiceworks"], ["water", "Water", "water"], ["money", "Money", "money"]]
func _init(m: Node) -> void: main = m; layer = 6; visible = false
func _ready() -> void: get_viewport().size_changed.connect(func() -> void: if visible: _build())
func from() -> int: var r: Realm = main.realm; return r.cur if r.mine(r.cur) and not Planet.deep(r.cur) else r.home()
func open(where := -1) -> void:
	var r: Realm = main.realm; var f := from(); said = ""; asking = false; visible = true; if where >= 0 and where != f: to = where
	elif not r.mine(r.cur): to = r.cur
	if to < 0 or to == f or r.rules.cities[to].who < 0 or Planet.deep(to): to = -1; for j in r.rules.cities.size(): if j != f and r.rules.cities[j].who >= 0 and not Planet.deep(j) and to < 0: to = j
	_build()
func shut() -> void: visible = false
func toggle() -> void:
	if visible: shut()
	else: open()
func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	live = {}; var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1500.0) * grow, minf(size.y / 900.0, size.x / 900.0))); var r: Realm = main.realm; var f := from(); was_from = f
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(mid); var p := Slab.new(k, Vector4(50, 30, 50, 28), 22.0).with("groove", 9.0); p.mouse_filter = Control.MOUSE_FILTER_STOP; mid.add_child(p)
	var v := VBoxContainer.new(); _gap(v, 13); v.custom_minimum_size.x = 720 * k; p.add_child(v); var head := _head("Cargo", 30, GLOW, 0.42); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(head); v.add_child(_slots(8))
	if to < 0: var l := _label("There is no other city to trade with yet.", 18, SAND); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); _foot(v, false); return
	var where := HFlowContainer.new(); where.add_theme_constant_override("h_separation", roundi(8 * k)); where.add_theme_constant_override("v_separation", roundi(8 * k)); v.add_child(where); where.add_child(_wide("Ask for goods from" if asking else "Send from %s to" % r.rules.cities[f].name))
	for j in r.rules.cities.size():
		if j == f or r.rules.cities[j].who < 0 or Planet.deep(j): continue
		var b := _button(r.rules.cities[j].name, 18, func() -> void: to = j; said = ""; _build.call_deferred()); _dress(b, to == j, Vector2(14, 7)); where.add_child(b)
	live.there = _label("", 16, DIM); v.add_child(live.there); v.add_child(_line())
	for g in GOODS:
		var h := HBoxContainer.new(); _gap(h, 10); v.add_child(h); h.add_child(_glyph(g[2], 28, Color(SAND, 0.8))); var n := _label(g[1], 20, SAND); n.custom_minimum_size.x = 90 * k; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(n); var have := _label("", 16, DIM); have.custom_minimum_size.x = 190 * k; have.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(have); live["have_" + g[0]] = have
		_step(h, "−", g[0], -1); var a := _label("0", 22, GLOW, 500); a.custom_minimum_size.x = 92 * k; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(a); live["take_" + g[0]] = a; _step(h, "+", g[0], 1); var most := _button("Most", 16, func() -> void: load[g[0]] = _room(g[0]); said = ""; _read()); _dress(most, false, Vector2(12, 6), true); h.add_child(most)
	live.full = _label("", 16, DIM); v.add_child(live.full); live.bar = _track(v, 0.0, 6); v.add_child(_line())
	if not asking:
		var h := HBoxContainer.new(); _gap(h, 8); v.add_child(h); var l := _label("Refined spice", 18, SAND); l.custom_minimum_size.x = 150 * k; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(l); live.keep = []
		for i in 3: var b := _button(["Sell it all", "Keep half", "Keep it all"][i], 17, func() -> void: if r.sims.has(f): r.sims[f].order({do = "keep", who = 0, to = i}); _read()); h.add_child(b); live.keep.append(b)
		live.store = _label("", 16, DIM); v.add_child(live.store); v.add_child(_line())
	live.ship = _label("", 17, SAND); live.ship.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; live.ship.custom_minimum_size.x = 720 * k; v.add_child(live.ship); _foot(v, true); _read()
func _wide(t: String) -> Label: var l := _label(t, 18, DIM); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.custom_minimum_size.y = 36 * k; return l
func _step(h: Control, t: String, what: String, by: int) -> void:
	var b := _button(t, 20, func() -> void: _change(what, by)); _dress(b, false, Vector2(13, 4), true); b.custom_minimum_size.x = 42 * k; h.add_child(b)
func _change(what: String, by: int) -> void: # steps of 25, larger with Shift; money in steps of 100
	var n := (100 if what == "money" else 25) * (10 if Input.is_key_pressed(KEY_SHIFT) else 1) * by; load[what] = clampi(load[what] + n, 0, _room(what)); said = ""; _read()
## The most of one thing that can be chosen: what the city has, and what still fits beside the rest.
func _room(what: String) -> int:
	var r: Realm = main.realm; var f := from(); var c: Sim = r.sims.get(f); if c == null: return 0
	if what == "money": return 100000 if asking else maxi(int(c.money), 0)
	var fits: int = int(Planet.HOLD) - load.water - load.spice + load[what]; return fits if asking else mini(fits, int(c.stock) if what == "spice" else int(c.water + c.barrels))
func _foot(v: Control, can: bool) -> void:
	var h := HBoxContainer.new(); _gap(h, 10); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h); var r: Realm = main.realm; var friend: bool = can and not r.mine(to)
	if can and not asking: var b := _button("Send it", 19, _send); _dress(b, true, Vector2(24, 9)); h.add_child(b); live.go = b; var q := _button("Keep sending it", 19, func() -> void: again = not again; _read()); h.add_child(q); live.again = q
	if can and asking: var b := _button("Ask for it", 19, func() -> void: if load.spice + load.water + load.money > 0: r.ask(to, from(), load.duplicate()); _none(); shut()); _dress(b, true, Vector2(24, 9)); h.add_child(b)
	if friend: var b := _button("Send instead" if asking else "Ask for goods instead", 19, func() -> void: asking = not asking; _none(); said = ""; _build.call_deferred()); _dress(b, false, Vector2(18, 9), true); h.add_child(b)
	var c := _button("Close", 19, shut); _dress(c, false, Vector2(18, 9), true); h.add_child(c)
func _none() -> void: load = {spice = 0, water = 0, money = 0}
func _send() -> void:
	var why: String = main.realm.send(from(), to, load, again); if why == "": _none(); again = false; said = ""
	else: said = why
	_read()
func _read() -> void:
	var r: Realm = main.realm; var f := from(); if not live.has("there") or not r.sims.has(f): return
	var c: Sim = r.sims[f]; var o := r.sum(to); var s := r.rules.ship_of(f); var days := PlanetMarks.days(r.rules.trip(f, to) / Sim.RATE); for g in ["spice", "water", "money"]: load[g] = clampi(load[g], 0, _room(g))
	live.there.text = "%s away by freighter. %s" % [days.capitalize() if days[0] > "9" else days, "They have %s people, %s water, %s spice in store and %s money." % [Builder._big(o.people), Builder._big(o.water), Builder._big(o.stock), Builder._big(o.money)] if o.has("people") else ""]
	for g in GOODS: live["have_" + g[0]].text = "" if asking else "%s in store" % Builder._big(c.stock) if g[0] == "spice" else "%s in store" % Builder._big(c.water + c.barrels) if g[0] == "water" else "%s in the purse" % Builder._big(c.money); live["take_" + g[0]].text = Builder._big(load[g[0]])
	live.full.text = "%s of %s aboard. Money weighs nothing." % [Builder._big(load.spice + load.water), Builder._big(Planet.HOLD)]; live.bar.anchor_right = clampf((load.spice + load.water) / Planet.HOLD, 0.0, 1.0)
	if live.has("keep"): for i in 3: _dress(live.keep[i], c.keep == i, Vector2(14, 6))
	if live.has("store"): live.store.text = "Your spice works sell everything. Keep some to have spice to send." if c.keep == 0 and c.stock < 1.0 else "%s of %s spice in store.%s" % [Builder._big(c.stock), Builder._big(c.cellar()), " It is being sold bit by bit." if c.keep == 0 else ""]
	var far: String = r.rules.cities[s.b if not s.back else s.a].name if s.busy else ""; var state := "Your freighter stands ready." if not s.busy else "Your freighter is on its way home from %s, %s left." % [far, PlanetMarks.days(r.rules.eta(s))] if s.back else "Your freighter is taking %s to %s, %s left." % [Realm.goods(s.load), far, PlanetMarks.days(r.rules.eta(s))]
	var loop: Dictionary = s.again; if not loop.is_empty(): state += " It keeps taking %s to %s." % [Realm.goods(loop), r.rules.cities[loop.to].name] + ("" if s.busy else " It waits until your city has that to spare.")
	live.ship.text = said if said != "" else state; live.ship.add_theme_color_override("font_color", SPICE if said != "" else SAND)
	if live.has("go"): var can: bool = not s.busy and load.spice + load.water + load.money > 0; live.go.disabled = not can; live.go.modulate.a = 1.0 if can else 0.45
	if live.has("again"):
		var on := not loop.is_empty(); live.again.text = "Stop sending it" if on else "Keep sending it: %s" % ("on" if again else "off"); _dress(live.again, again and not on, Vector2(18, 9), true)
		for q in live.again.pressed.get_connections(): live.again.pressed.disconnect(q.callable)
		live.again.pressed.connect((func() -> void: r.repeat(f, false); _read()) if on else (func() -> void: again = not again; _read()))
func _process(dt: float) -> void:
	if not visible: return
	if main.busy(): shut(); return
	due -= dt; if due > 0.0: return
	due = 0.25; if from() != was_from: open()
	else: _read()
func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and not main.busy(): shut(); get_viewport().set_input_as_handled()
