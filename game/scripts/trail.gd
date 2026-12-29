class_name Trail extends Ui
## Convoys between a refuge and its city. One panel plans them: who goes, what they take, what they should bring home and which way. And wherever the player is, a small
## card asks what a convoy should do when something happens to it (Convoy), or how the desert people should be met (Folk). It only reads the rules and gives orders.
var main: Node; var plan := {n = 8, spice = 0, teeth = 0, cloth = 0, thumpers = 0, supplies = 0, water = 0, people = 0, way = Convoy.OPEN, again = false}; var opened := false; var said := ""; var due := 0.0; var live := {}; var asks := ""; var card: Control; var sheet: Control; var clock: ColorRect; var left: Label; var about: Label; var listed := ""
const TAKES := [["n", "People", "people", 2], ["spice", "Spice", "spice", 5], ["cloth", "Dew suits", "suit", 5], ["teeth", "Worm teeth", "tooth", 1], ["thumpers", "Thumpers", "thumper", 1]]
const BRINGS := [["supplies", "Supplies", "store", 10], ["water", "Water", "water", 10], ["people", "Newcomers", "people", 1]]
func _init(m: Node) -> void: main = m; layer = 6
## Only what the refuge has.
func takes() -> Array: var s := den(); return TAKES.filter(func(q): return not (q[0] == "cloth" and s.suits < 1.0 or q[0] == "teeth" and s.teeth < 1))
func _ready() -> void: get_viewport().size_changed.connect(rebuild)
func rebuild() -> void: asks = ""; if opened: _build()
func den() -> Refuge: var j: int = main.realm.rules.refuge(main.realm.me); return main.realm.sims.get(j) as Refuge if j >= 0 else null
func city() -> Sim: return main.realm.sims.get(main.realm.home())
func open() -> void:
	if den() == null: return
	opened = true; said = ""; _build()
func shut() -> void: opened = false; if sheet: sheet.queue_free(); sheet = null
func toggle() -> void:
	if opened: shut()
	else: open()
func _size(tall: float) -> void: var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1500.0) * grow, minf(size.y / tall, size.x / 900.0)))

# ---- the plan ----
func _text(t: String, size: float, col: Color, wide := 640.0) -> Label: var l := _label(t, size, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wide * k; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
func _build() -> void:
	if sheet: remove_child(sheet); sheet.queue_free()
	live = {}; _size(960.0); var r: Realm = main.realm; var s := den(); var j: int = r.rules.refuge(r.me); var h := r.home(); listed = _under_way()
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(mid); sheet = mid; var p := Slab.new(k, Vector4(50, 28, 50, 26), 22.0).with("groove", 9.0); p.mouse_filter = Control.MOUSE_FILTER_STOP; mid.add_child(p)
	var v := VBoxContainer.new(); _gap(v, 11); v.custom_minimum_size.x = 660 * k; p.add_child(v); var head := _head("Convoy", 30, GLOW, 0.42); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(head); v.add_child(_slots(8))
	v.add_child(_text("No ship flies in the deep desert, so your people walk to %s, hauling sledges. The city buys their spice, and they bring home what you ask for." % r.rules.cities[h].name, 16, DIM))
	for c in r.rules.convoys: if c.who == r.me: _row(v, c)
	v.add_child(_line()); v.add_child(_part("They take")); for q in takes(): _count(v, q)
	v.add_child(_part("They bring home")); for q in BRINGS: _count(v, q)
	v.add_child(_line()); var ways := HBoxContainer.new(); _gap(ways, 10); v.add_child(ways); live.ways = []
	for w in 3 if s.taught >= 3 else 2: var b := _button("%s\n%s, %s" % [["Over the open sand", "Along the rock", "On the back of a worm"][w], ["quick and dangerous", "slow and safer", "quickest of all"][w], PlanetMarks.days(Convoy.long(r.rules, j, h, w) / Sim.RATE)], 17 if s.taught < 3 else 15, func() -> void: plan.way = w; said = ""; _read()); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ways.add_child(b); live.ways.append(b)
	live.sum = _text("", 16, SAND); v.add_child(live.sum); live.said = _text("", 16, SPICE); v.add_child(live.said)
	var foot := HBoxContainer.new(); _gap(foot, 10); foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot); live.go = _button("Send them", 19, _send); _dress(live.go, true, Vector2(24, 9)); foot.add_child(live.go)
	if s.stage >= 2: live.again = _button("", 19, _again); foot.add_child(live.again)
	var c := _button("Close", 19, shut); _dress(c, false, Vector2(18, 9), true); foot.add_child(c); _read()
func _part(t: String) -> Label: return _label(t, 16, DIM)
func _row(v: Control, c: Dictionary) -> void:
	var h := HBoxContainer.new(); _gap(h, 12); v.add_child(h); h.add_child(_glyph("convoy", 26, SPICE if c.state == "ask" else Color(SAND, 0.8))); var l := _text(state_of(main.realm.rules, c), 16, SAND, 470); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); live["row%d" % c.id] = l
	var b := _button("Show me", 16, func() -> void: shut(); main.globe.follow(PlanetView.tag(c))); _dress(b, false, Vector2(14, 5), true); h.add_child(b)
func _count(v: Control, q: Array) -> void:
	var h := HBoxContainer.new(); _gap(h, 10); v.add_child(h); h.add_child(_glyph(q[2], 25, Color(SAND, 0.8))); var n := _label(q[1], 19, SAND); n.custom_minimum_size.x = 118 * k; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(n)
	var have := _label("", 15, DIM); have.custom_minimum_size.x = 232 * k; have.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(have); live["have_" + q[0]] = have
	for by in [-1, 0, 1]:
		if by == 0: var a := _label("", 21, GLOW, 500); a.custom_minimum_size.x = 62 * k; a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(a); live[q[0]] = a; continue
		var b := _button("−" if by < 0 else "+", 19, func() -> void: _change(q, by)); _dress(b, false, Vector2(12, 3), true); b.custom_minimum_size.x = 40 * k; h.add_child(b)
	var most := _button("Most", 15, func() -> void: plan[q[0]] = _room(q[0]); said = ""; _read()); _dress(most, false, Vector2(11, 5), true); h.add_child(most)
func _change(q: Array, by: int) -> void: plan[q[0]] += by * q[3] * (5 if Input.is_key_pressed(KEY_SHIFT) else 1); said = ""; _read()
## The most of one thing that can be chosen, with everything else as it is.
func _room(what: String) -> int:
	var s := den(); var c := city(); if s == null or c == null: return 0
	var can: Dictionary = c.can_supply({supplies = 1 << 20, water = 1 << 20, people = Convoy.MOST}); var hauls := Convoy.hauls(plan.n)
	match what:
		"n": return clampi(s.people - s.away() - Refuge.STAY, Convoy.LEAST, Convoy.MOST)
		"spice": return mini(int(s.stock), maxi(hauls - plan.teeth - plan.cloth, 0))
		"teeth": return mini(s.teeth, maxi(hauls - plan.spice - plan.cloth, 0))
		"cloth": return mini(int(s.suits), maxi(hauls - plan.spice - plan.teeth, 0))
		"thumpers": return clampi(int(s.money / Convoy.DRUM), 0, Convoy.DRUMS)
		"supplies": return clampi(can.supplies, 0, maxi(hauls - plan.water, 0))
		"water": return clampi(can.water, 0, maxi(hauls - plan.supplies, 0))
	return mini(can.people, plan.n)
func _again() -> void:
	var s := den(); if s.standing.is_empty(): plan.again = not plan.again
	else: s.order({do = "standing", who = main.realm.me}); plan.again = false
	_read()
func _want() -> Dictionary: return {supplies = plan.supplies, water = plan.water, people = plan.people}
func _send() -> void:
	var s := den(); var why := _why(s); if why == "" and s.order({do = "convoy", who = main.realm.me, n = plan.n, spice = plan.spice, teeth = plan.teeth, cloth = plan.cloth, thumpers = plan.thumpers, way = plan.way, want = _want(), again = plan.again}) == 0: why = "They found no way out of here."
	said = why; if why == "": main.realm.tell("%d people have set out for %s." % [plan.n, main.realm.rules.cities[main.realm.home()].name]); shut()
	else: _read()
func _why(s: Refuge) -> String: return s.can_convoy(plan.n, plan.spice, plan.thumpers, plan.teeth, plan.cloth, plan.way)
func _read() -> void:
	var s := den(); var c := city(); if not live.has("go"): return
	if s == null or c == null: shut(); return
	if s.taught < 3 and plan.way == Convoy.RIDE: plan.way = Convoy.OPEN
	plan.n = clampi(plan.n, Convoy.LEAST, _room("n")); for q in ["spice", "teeth", "cloth", "thumpers", "supplies", "water", "people"]: plan[q] = clampi(plan[q], 0, _room(q))
	for q in TAKES + BRINGS: if live.has(q[0]): live[q[0]].text = str(plan[q[0]])
	if live.has("cloth"): live.have_cloth.text = "%d in all, some worn" % int(s.suits)
	if live.has("teeth"): live.have_teeth.text = "%d. The desert people mind" % s.teeth
	var can: Dictionary = c.can_supply({supplies = 1 << 20, water = 1 << 20, people = Convoy.MOST}); live.have_n.text = "%d could go" % maxi(s.people - s.away() - Refuge.STAY, 0); live.have_spice.text = "%d in store" % int(s.stock); live.have_thumpers.text = "%d supplies each" % Convoy.DRUM; live.have_supplies.text = "%d money each in the city" % Convoy.COSTS; live.have_water.text = "%s to spare in the city" % Builder._big(can.water); live.have_people.text = "who would like to come along"
	for w in live.ways.size(): _dress(live.ways[w], plan.way == w, Vector2(14, 8), true)
	var pays := float(Convoy.worth(plan)); var costs: float = plan.supplies * Convoy.COSTS
	live.sum.text = "They can haul %d each way. %s%s%s" % [Convoy.hauls(plan.n), "The city pays %s for that. " % Builder._big(pays) if pays else "", "The supplies cost it %s. " % Builder._big(costs) if costs else "", "Calling a worm takes %d supplies, there and back." % roundi(Convoy.CALLS * Convoy.DRUM) if plan.way == Convoy.RIDE else "More people haul more, but a worm hears them sooner." if plan.n >= 14 else "A thumper draws a worm away from them." if plan.way == Convoy.OPEN and plan.thumpers == 0 else ""]
	var why := said if said != "" else _why(s); if why == "" and s.stir > 0.55 and plan.way == Convoy.OPEN: why = "The sand is stirring. They may wake the worm on their way out."
	live.said.text = why; live.said.visible = why != ""; var ok := _why(s) == ""; live.go.disabled = not ok; live.go.modulate.a = 1.0 if ok else 0.45
	if live.has("again"): var on := not s.standing.is_empty(); live.again.text = "Stop sending them" if on else "Send them again and again: %s" % ("on" if plan.again else "off"); _dress(live.again, plan.again and not on, Vector2(18, 9), true)
	for q in main.realm.rules.convoys: if live.has("row%d" % q.id): live["row%d" % q.id].text = state_of(main.realm.rules, q)
func _under_way() -> String: return str(main.realm.rules.convoys.filter(func(c): return c.who == main.realm.me).map(func(c): return c.id))
## A convoy in a line: who, with what, where to, and how it goes.
static func state_of(p: Planet, c: Dictionary) -> String:
	var load := []; for q in ["spice", "teeth", "cloth", "supplies", "water"]: if c.get(q, 0) >= 1: load.append(Convoy.some(q, roundi(c[q])))
	if c.guests: load.append("%d newcomers" % c.guests)
	return "%d people%s, %s." % [c.n, " with " + ", ".join(load) if load.size() else "", doing(p, c)]
static func doing(p: Planet, c: Dictionary) -> String:
	if c.state == "there": return "loading in the city"
	if c.state == "ask": return "waiting for your word"
	if c.state == "hold": return "lying still"
	return "%s%s, %s left" % ["riding a worm, " if c.way == Convoy.RIDE else "", "on the way home" if c.back else "bound for %s" % p.cities[c.to].name, PlanetMarks.days(maxf(Convoy.span(p, c) - c.t, 0.0) / Sim.RATE)]

# ---- the card ----
static func odds_in_words(x: float) -> String: return "almost always works" if x >= 0.94 else "mostly works" if x >= 0.78 else "works more often than not" if x >= 0.58 else "an even chance" if x >= 0.45 else "fails more often than not"
static func price_of(how: String, c: Dictionary) -> String:
	return {still = "but takes a while", thump = "and uses up %s" % ("your last one" if c.thumpers == 1 else "one of %d" % c.thumpers), run = "and costs the most if it fails", dig = "and they lose half a day or more", on = "and the open kills", look = "It may be worth a load. A worm may hear them dig", past = "Nothing won, nothing lost", down = "and the rest of the way is over open sand", hold = "and they stay quick"}[how]
## The card itself, at the right edge: what has happened, then the choices (_choice), then how long there is (_foot).
func _card(glyph: String, title: String, text: String, hue: Color) -> VBoxContainer:
	_size(860.0)
	var side := HBoxContainer.new(); side.set_anchors_preset(Control.PRESET_FULL_RECT); side.alignment = BoxContainer.ALIGNMENT_END; side.offset_right = -34 * k; side.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(side); card = side
	var p := Slab.new(k, Vector4(26, 18, 26, 18), 8.0).with("groove", 0.0).with("solid", 0.94).light(1, hue); p.mouse_filter = Control.MOUSE_FILTER_STOP; p.size_flags_vertical = Control.SIZE_SHRINK_CENTER; side.add_child(p); var v := VBoxContainer.new(); _gap(v, 9); p.add_child(v)
	var top := HBoxContainer.new(); _gap(top, 10); v.add_child(top); top.add_child(_glyph(glyph, 26, hue)); var t := _label(title, 20, GLOW, 500); t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; top.add_child(t)
	v.add_child(_text(text, 16, SAND, 350)); about = _text("", 15, DIM, 350); v.add_child(about); return v
func _choice(v: Control, words: String, small: String, act: Callable, can := true) -> void:
		var b := _button("", 17, act); b.disabled = not can; b.modulate.a = 1.0 if can else 0.5; _dress(b, false, Vector2(16, 8), true); v.add_child(b); var m := VBoxContainer.new(); _gap(m, 1); m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); m.offset_left = 16 * k; m.offset_top = 7 * k; m.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(m); b.custom_minimum_size.y = 56 * k
		m.add_child(_label(words, 17, GLOW, 500)); m.add_child(_label(small, 14, DIM))
func _foot(v: Control, hue: Color, show: Callable) -> void:
	clock = _track(v, 1.0, 4, hue); var foot := HBoxContainer.new(); _gap(foot, 10); v.add_child(foot); left = _label("", 14, DIM); left.size_flags_horizontal = Control.SIZE_EXPAND_FILL; left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; foot.add_child(left)
	var see := _button("Show me", 15, show); _dress(see, false, Vector2(13, 5), true); foot.add_child(see)
func _drop() -> void:
	if card: remove_child(card); card.queue_free(); card = null
func _ask(c: Dictionary) -> void:
	_drop(); if c.is_empty(): return
	var kind: Dictionary = Convoy.KINDS[c.ask]; var hue := SPICE if c.ask == "find" else RED; var v := _card({worm = "worm", storm = "storm", find = "spice" if not c.back else "wreck", tire = "ride"}[c.ask], kind.title, kind.text, hue)
	for a in Convoy.answers(c): _choice(v, a[1], price_of(a[0], c) + "." if c.ask == "find" else "%s, %s." % [odds_in_words(a[2]).capitalize().left(1) + odds_in_words(a[2]).substr(1) if a[0] != "down" else "Safe", price_of(a[0], c)], func() -> void: main.realm.answer(c.id, a[0]); _drop.call_deferred())
	_foot(v, hue, func() -> void: main.globe.follow(PlanetView.tag(c)))
## The desert people stand at the refuge and wait to be met.
func _meet(s: Refuge) -> void:
	_drop(); if s == null: return
	var kind: Dictionary = Folk.KINDS[s.visit.kind]; var v := _card("folk", kind.title, kind.text, SPICE)
	for a: Dictionary in Folk.answers(s): _choice(v, a.words, _terms(s, a) if a.why == "" else a.why + ".", func() -> void: main.bar.den_order(s, {do = "reply", who = main.realm.me, how = a.how}); main.realm.hush(kind.title + "."); _drop.call_deferred(), a.why == "")
	_foot(v, SPICE, func() -> void: main.bar.go_see(s))
## What an answer costs and brings, in a line.
static func _terms(s: Refuge, a: Dictionary) -> String:
	var gives := []; for q in [["water", "%d water"], ["supplies", "%d supplies"], ["spice", "%d spice"]]: if a.has(q[0]): gives.append(q[1] % a[q[0]])
	var gets := "%d dew suits" % a.suits if a.has("suits") else "%d spice" % a.gives if a.has("gives") else ""
	match a.how:
		"vow": return "Wake no worm until then. They will remember it."
		"give": return "All %d of them." % s.teeth if s.teeth > 1 else "It is only one."
		"yes": return "%d more people." % a.people
		"no": return "They won't forget that." if a.bond <= -8.0 else "They will be sorry to hear it." if a.bond < 0.0 else "Nobody minds."
	return "%s%s." % [" and ".join(gives), " for " + gets if gets != "" else ""]
func _process(dt: float) -> void:
	if main.realm == null: return
	var busy: bool = main.busy(); if card: card.visible = not busy
	if opened and (busy or den() == null): shut()
	var c: Dictionary = main.realm.asking(); var s: Refuge = main.realm.callers() if c.is_empty() else null; var key := "%d %d" % [c.id, c.said.n] if not c.is_empty() else "visit %d %s" % [s.visit.id, Folk.answers(s).map(func(a): return a.why == "")] if s else ""
	if key != asks:
		asks = key
		if s: _meet(s)
		else: _ask(c)
	if card and s: clock.anchor_right = clampf(float(s.visit.due) / Folk.WAITS, 0.0, 1.0); left.text = "They wait another %d s" % ceili(float(s.visit.due) / Sim.RATE); about.text = "To them you are %s. You have %d water, %d supplies and %d spice." % [Folk.named(s).to_lower(), int(s.water), int(s.money), int(s.stock)]
	if card and not c.is_empty(): clock.anchor_right = clampf(float(c.due) / Convoy.ANSWER, 0.0, 1.0); left.text = "In %d s they decide themselves" % ceili(float(c.due) / Sim.RATE); about.text = "%s They are %s from %s." % [state_of(main.realm.rules, c).trim_suffix(", waiting for your word.") + ".", PlanetMarks.days(maxf(Convoy.span(main.realm.rules, c) - c.t, 0.0) / Sim.RATE), main.realm.rules.cities[c.from if c.back else c.to].name]
	if not opened: return
	due -= dt; if due > 0.0: return
	due = 0.25; if _under_way() != listed: _build()
	else: _read()
func _input(e: InputEvent) -> void:
	if opened and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and not main.busy(): shut(); get_viewport().set_input_as_handled()
