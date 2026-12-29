class_name Expedition extends Ui
## Sending people into the deep desert to found a refuge: which of the four places, what it is like, what it takes. Opens from the Citadel and from the planet.
var main: Node; var to := -1; var said := ""; var due := 0.0; var live := {}
func _init(m: Node) -> void: main = m; layer = 6; visible = false
func _ready() -> void: get_viewport().size_changed.connect(func() -> void: if visible: _build())
func from() -> int: return main.realm.home()
## Whether this player's city stands far enough to think of it, and hasn't done it yet.
static func ready_for(r: Realm) -> bool: var h := r.home(); return h >= 0 and r.sims.has(h) and r.sims[h].stage >= Stages.LAST and r.sims[h].has("citadel") and r.rules.refuge(r.me) < 0 and r.rules.trek_of(r.me).is_empty() and r.leaving < 0
static func free_(r: Realm, j: int) -> bool: return Planet.deep(j) and r.rules.cities[j].who < 0 and not r.rules.treks.any(func(t): return t.to == j)
func open(where := -1) -> void:
	var r: Realm = main.realm; said = ""; if where >= 0: to = where
	if to < 0 or not free_(r, to): to = -1; for j in r.rules.cities.size(): if to < 0 and free_(r, j): to = j
	visible = true; _build(); if to >= 0: main.globe.overlook(to)
func shut() -> void: visible = false
func toggle() -> void:
	if visible: shut()
	else: open()
func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	live = {}; var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1500.0) * grow, minf(size.y / 860.0, size.x / 900.0))); var r: Realm = main.realm
	var side := HBoxContainer.new(); side.set_anchors_preset(Control.PRESET_FULL_RECT); side.offset_left = 44 * k; side.offset_top = 60 * k; side.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(side)
	var p := Slab.new(k, Vector4(44, 28, 44, 26), 20.0).with("groove", 9.0); p.mouse_filter = Control.MOUSE_FILTER_STOP; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; side.add_child(p)
	var v := VBoxContainer.new(); _gap(v, 12); v.custom_minimum_size.x = 560 * k; p.add_child(v); var head := _head("The deep desert", 27, GLOW, 0.34); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(head); v.add_child(_slots(8))
	v.add_child(_text("Your Citadel can send people to found a hidden refuge. Storms and worms keep every ship and machine out of there, so they live on what they carry and what they make by hand.", 17, DIM))
	for j in r.rules.cities.size():
		if not Planet.deep(j): continue
		var c: Dictionary = r.rules.cities[j]; var open_ := free_(r, j); var b := _button("", 18, func() -> void: to = j; said = ""; main.globe.overlook(j); _build.call_deferred()); b.disabled = not open_; _dress(b, to == j, Vector2(16, 9), true); b.custom_minimum_size.y = (136 if to == j else 46) * k; v.add_child(b)
		var m := MarginContainer.new(); for e in [["left", 16], ["right", 16], ["top", 9], ["bottom", 9]]: m.add_theme_constant_override("margin_" + e[0], roundi(e[1] * k))
		m.set_anchors_preset(Control.PRESET_FULL_RECT); m.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(m); var q := VBoxContainer.new(); _gap(q, 5); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(q)
		var top := HBoxContainer.new(); top.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(top); var n := _label(c.land, 19, GLOW if to == j else Color(SAND, 0.9 if open_ else 0.45), 500); n.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(n)
		top.add_child(_label("%s's refuge" % r.player(c.who) if c.who >= 0 else "someone is on the way" if not open_ else "%s away" % PlanetMarks.days(r.rules.trek_long(from(), j) / Sim.RATE), 15, DIM))
		if to == j:
			q.add_child(_text(c.about, 15, Color(SAND, 0.85))); var marks_ := HBoxContainer.new(); _gap(marks_, 16); marks_.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(marks_)
			for w in traits(c): var h := HBoxContainer.new(); _gap(h, 5); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; marks_.add_child(h); h.add_child(_glyph(w[0], 18, w[2])); h.add_child(_label(w[1], 14, w[2]))
	v.add_child(_line()); var row := HBoxContainer.new(); _gap(row, 22); row.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(row)
	for w in [["people", Refuge.PARTY, "people"], ["water", Refuge.PRICE.water, "water"], ["money", Refuge.PRICE.money, "money"]]:
		var h := HBoxContainer.new(); _gap(h, 7); row.add_child(h); h.add_child(_glyph(w[0], 24, Color(SAND, 0.8))); var l := _label("%s %s" % [Builder._big(w[1]), w[2]], 18, SAND, 500); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(l)
	live.said = _text("", 16, SPICE); v.add_child(live.said); var foot := HBoxContainer.new(); _gap(foot, 10); foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot)
	live.go = _button("Send them", 19, _send); _dress(live.go, true, Vector2(24, 9)); foot.add_child(live.go); var c := _button("Not now", 19, shut); _dress(c, false, Vector2(18, 9), true); foot.add_child(c); _read()
func _text(t: String, size: float, col: Color) -> Label: var l := _label(t, size, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = 520 * k; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
## What is good and bad about a place, in a word each: [icon, words, color].
static func traits(c: Dictionary) -> Array:
	var good := Color(0.62, 0.86, 0.90); var bad := SPICE; var plain := Color(SAND, 0.75)
	return [["water", "much dew" if c.air > 1.2 else "little dew" if c.air < 0.9 else "some dew", good if c.air > 1.2 else bad if c.air < 0.9 else plain], ["noise", "sand swallows noise" if c.quiet > 1.1 else "sand carries noise" if c.quiet < 0.9 else "ordinary sand", good if c.quiet > 1.1 else bad if c.quiet < 0.9 else plain],
		["worm", {d1 = "one gate", d2 = "open at both ends", d3 = "well closed", d4 = "open on all sides"}[c.pre], {d1 = plain, d2 = plain, d3 = good, d4 = bad}[c.pre]]] + ([["work", "good for crafts", good]] if c.work > 1.1 else [])
func _send() -> void:
	var r: Realm = main.realm; var why: String = r.found(from(), to); if why != "": said = why; _read(); return
	r.tell("%d people have set out for %s." % [Refuge.PARTY, r.rules.cities[to].land]); shut()
func _read() -> void:
	if not live.has("go"): return
	var r: Realm = main.realm; var f := from(); var why := said; if why == "" and f >= 0 and r.sims.has(f): why = "" if r.leaving >= 0 else r.sims[f].can_found()
	if to < 0: why = "All four places are taken."
	live.said.text = why; live.said.visible = why != ""; live.go.disabled = why != ""; live.go.modulate.a = 1.0 if why == "" else 0.45
func _process(dt: float) -> void:
	if not visible: return
	if main.busy(): shut(); return
	due -= dt; if due > 0.0: return
	due = 0.25; if to >= 0 and not free_(main.realm, to): open(); said = "Someone else was faster. Choose another place."
	_read()
func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and not main.busy(): shut(); get_viewport().set_input_as_handled()
