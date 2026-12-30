class_name Builder extends Ui
## The toolbar, and what the mouse does while a tool is held. It never changes the city itself: it sends commands to the rules (Sim.order), as a friend's copy will.
const TOOLS := [
	["street", "Street", KEY_R, "Drag to draw a street, 8 m wide. It has to join the landing pad's road."],
	["avenue", "Avenue", KEY_V, "Drag to draw an avenue, 16 m wide."],
	["homes", "Housing", KEY_H, "Drag over land beside a road. Tents come first, then stone houses, then dense blocks. The line under the button shows how much more the city wants."],
	["industry", "Industry", KEY_I, "Drag over land beside a road. Work for most people. It uses some water."],
	["trade", "Trade", KEY_T, "Drag over land beside a road. Markets give work too, but a city only needs so many."],
	["airwell", "Air well", KEY_G, "Click beside a road. Catches water from the air, enough for about 100 people. The ground shows where: the brighter the blue, the more it catches."],
	["greatwell", "Great well", KEY_B, "Click beside a road. Water for up to 900 people, but it needs 40 workers and open ground. The brighter the blue, the more it catches."],
	["cistern", "Cistern", KEY_C, "Click beside a road. Stores 800 water, for when a dry wind stops the air wells."],
	["spiceworks", "Spice works", KEY_P, "Click beside a road. Spice pays for the city. It comes with a harvester, a ship and a scout. Room for more harvesters comes with your milestones."],
	["scout", "Scout", KEY_O, "Click a spice field. A flyer finds its rich veins, then stays to watch for the worm."],
	["harvest", "Harvest", KEY_N, "Click the exact spot where a harvester should be set down. Scouted fields show their veins in dark red."],
	["thumper", "Thumper", KEY_K, "Click the open sand. A flyer plants a thumper there and the worm goes for that instead. The worm learns, so it works less often if you use it a lot."],
	["watchtower", "Watch tower", KEY_U, "Click beside a road. When the worm goes for a harvester, its spotters call in everyone in that spice field. One is enough for the whole city."],
	["shiphall", "Ship hall", KEY_Y, "Click beside a road. The nearest spice works gets a second ship, so two harvesters can be carried at once."],
	["citadel", "Citadel", KEY_0, "Click beside a road. From here you give standing orders: whole fleets go out and come home by themselves, with a ship beside every harvester."],
	["clear", "Clear", KEY_X, "Drag to remove buildings, districts and roads. The camp stays."]]
## The same for a refuge in the deep desert (Refuge).
const DEN := [
	["hearth", "Hearth", KEY_H, "Click where the refuge should stand. Your people put up their tents round it. Red sand is where the worm can come. The blue marks are cliffs that can take a rock hall later."],
	["veil", "Veil tent", KEY_T, "Click near the refuge. Beds for 6, put up at once, but it is no shelter: a storm can carry it off."],
	["burrow", "Burrow", KEY_B, "Click near the refuge. Beds for 8 under the sand, and shelter from storms for 12."],
	["rockhall", "Rock hall", KEY_R, "Click at the foot of a cliff, by one of the blue marks. Beds for 30 and shelter for 60, cut into the rock."],
	["dewsnare", "Dew snare", KEY_G, "Click near the refuge. Catches water for about 16 people. The brighter the blue, the more dew falls there."],
	["deepcistern", "Deep cistern", KEY_C, "Click near the refuge. Keeps 300 water far below the sand."],
	["stillhouse", "Still house", KEY_V, "Click near the refuge. Cleans used water, so 45 people need only half as much. It hums a little."],
	["crafthall", "Craft hall", KEY_I, "Click near the refuge. Ten people make 45 supplies a day here. It is the loudest thing you can build, so keep it off the red sand."],
	["cellar", "Cellar", KEY_P, "Click near the refuge. Room for 400 more supplies and 150 spice, in jars under the sand."],
	["weavehall", "Weaving hall", KEY_Y, "Click near the refuge. Eight people weave three dew suits a day here, each out of %d supplies and one spice. Whoever wears one needs half the water." % Refuge.FEEDS],
	["tenthall", "Tent hall", KEY_K, "Click near the refuge. Six people sew sand tents here. Every party and convoy that sets out takes them along, and lies out a storm under the sand, with a tube up to the air."],
	["shadenet", "Shade net", KEY_N, "Click near the refuge. Takes away most of the noise within the ring, and keeps tents standing in a storm."],
	["convoy", "Convoy", KEY_U, "Send people to your city with spice, and have them bring home what you need."],
	["gather", "Send a party", KEY_O, "Click one of the marked places. Six people walk there and bring back what they can carry. On open sand the worm can come for them."],
	["clear", "Clear", KEY_X, "Drag to take things down. Half of their supplies come back. The hearth stays."]]
var den: Refuge # the place on screen, if it is a refuge
var chosen_find := 0; var chosen_party := 0; var over_find := 0; var chosen_door := false # out in the land round it, and the door of the desert people
func tools() -> Array: return DEN if den else TOOLS
const ZONES := {homes = Sim.HOUSING, industry = Sim.INDUSTRY, trade = Sim.TRADE}
const PLACED := ["airwell", "greatwell", "cistern", "spiceworks", "watchtower", "shiphall", "citadel"]
const ORDERS := ["wait for you", "work near the rock", "work every field"]
const STAGES := {Sim.HOUSING: ["Tents", "Stone house", "Large house", "Grand block"], Sim.INDUSTRY: ["Shed", "Workshop", "Great workshop"], Sim.TRADE: ["Stall", "Market hall", "Great market"]}
const NOWHERE := Vector2(-1e6, -1e6)
const HUES := {watchtower = SAND, shiphall = SPICE, citadel = SAND, dewsnare = Color(0.62, 0.86, 0.90), deepcistern = Color(0.62, 0.86, 0.90), stillhouse = Color(0.62, 0.86, 0.90), weavehall = Color(0.62, 0.86, 0.90), tenthall = SAND, cellar = SPICE, spiceworks = SPICE, harvest = SPICE, scout = SPICE, thumper = SPICE, airwell = Color(0.62, 0.86, 0.90), greatwell = Color(0.62, 0.86, 0.90), cistern = Color(0.62, 0.86, 0.90), homes = Color(0.35, 0.72, 0.78), industry = Color(0.80, 0.30, 0.14), trade = Color(1.0, 0.68, 0.22), street = Color(0.95, 0.90, 0.80), avenue = Color(0.95, 0.90, 0.80), clear = Color(0.85, 0.12, 0.05)}
var main: Node; var me := 0 # which player this is
var miles: Milestones; var tight := 1.0; var shown := -1; var city: Sim # the stage the toolbar was built for, and in which city
var tool := ""; var from := Vector2i(-1, -1); var cells := {}; var clocks: Array[Button] = []; var tip: Label; var day: Label; var dock: Control; var facts := {}; var bars := {}; var store: ColorRect; var notes: VBoxContainer; var said := ""; var due := 0.0; var chosen := 0; var pressed := Vector2(-1, -1); var spot := {}; var spot_at := Vector3i(-1, 0, 0); var acts: HBoxContainer; var acts_now := ""; var said_labels: Array[Label] = []; var chosen_rig := 0; var chosen_field := 0; var marks: Marks; var threat: ColorRect; var lintel: Slab; var aim := Vector3.INF; var drawing := 0; var route_end := Vector2.ZERO # the rig whose route is being drawn, and where that has got to
var foot: Control; var ebb: ColorRect # the part of the store this wind will still take
const DESERT := ["scout", "harvest", "thumper"]
func _init(m: Node) -> void: main = m; layer = 5
func _ready() -> void: _build(); get_viewport().size_changed.connect(func() -> void: _build())
func _build(slim := 1.0, close := false) -> void: # close: narrower cells, the first thing to try when the toolbar is too long
	tight = slim; den = main.sim as Refuge; had_ = _has()
	for c in get_children(): remove_child(c); c.queue_free()
	cells.clear(); clocks.clear(); facts.clear(); bars.clear(); said = ""; acts_now = ""; var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(size.y / 1080.0, size.x / 1880.0) * grow); marks = Marks.new(self); marks.add_child(Gauges.new(self)); add_child(marks); marks.visible = not aside
	var bottom := VBoxContainer.new(); foot = bottom; bottom.visible = not aside; bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN; bottom.offset_bottom = 12 * k; _gap(bottom, 12); bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bottom); dock = bottom # the plinth runs on below the screen's edge
	var tips := Slab.new(k, Vector4(22, 10, 22, 10), 6.0).with("groove", 0.0).with("solid", 0.90); tips.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; bottom.add_child(tips); var line := BoxContainer.new(); _gap(line, 14); line.mouse_filter = Control.MOUSE_FILTER_IGNORE; tips.add_child(line); tip = _label("", 17, SAND); tip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; line.add_child(tip); acts = HBoxContainer.new(); _gap(acts, 6); acts.mouse_filter = Control.MOUSE_FILTER_IGNORE; acts.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; line.add_child(acts)
	var full := k; k *= tight # a long toolbar gets a little smaller, so that it fits
	var bar := Slab.new(k, Vector4(34, 13, 34, 26), 20.0); bar.mouse_filter = Control.MOUSE_FILTER_STOP; bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; bottom.add_child(bar)
	var row := HBoxContainer.new(); _gap(row, 2); bar.add_child(row)
	var when := VBoxContainer.new(); _gap(when, 5); when.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_child(when); day = _head("Day 1", 16, SAND, 0.16); day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; when.add_child(day); when.add_child(_dial()); var hands := HBoxContainer.new(); _gap(hands, 1); when.add_child(hands)
	for i in 4:
		var b := _button("", 12, pace.bind(i)); b.icon = icon(["pause", "play", "fast", "fastest"][i]); b.expand_icon = true; b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.custom_minimum_size = Vector2(33, 27) * k; hands.add_child(b); clocks.append(b)
		b.mouse_entered.connect(func() -> void: tip.text = ["Pause  (Space)", "Normal speed", "Three times as fast", "Eight times as fast"][i]; _tips(true)); b.mouse_exited.connect(_paint)
	shown = main.sim.stage; city = main.sim; guest = main.visiting_friend()
	if guest: _rule(row); var l := _label("You are a guest here. Only %s can build." % main.realm.player(main.realm.rules.cities[main.globe.cur].who), 18, SAND); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; row.add_child(l); _rule(row); row.add_child(_small("Send something  (Enter)", main.cargo.open, true)); row.add_child(_small("Go home", func() -> void: main.globe.go(main.realm.home()), false))
	else: _rule(row)
	for t in ([] if guest else tools()):
		if not city.opened(t[0]) or den and t[0] == "hearth" and den.lit() or den and not den.lit() and t[0] != "hearth": continue # what a later stage opens stays out of sight
		if t[0] in ["homes", "airwell", "spiceworks", "watchtower", "clear", "dewsnare", "crafthall", "gather"]: _rule(row)
		var b := _button(t[1], 13, hold.bind(t[0])); b.icon = icon(t[0]); b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; b.add_theme_constant_override("icon_max_width", roundi(38 * k)); b.add_theme_constant_override("h_separation", roundi(1 * k)); b.custom_minimum_size.x = (74 if close else 84) * k
		cells[t[0]] = b; var v := VBoxContainer.new(); _gap(v, 4); row.add_child(v); v.add_child(b)
		b.mouse_entered.connect(func() -> void: tip.text = "%s%s  (%s)" % [t[3], price(t[0]), OS.get_keycode_string(t[2])]; _tips(true)); b.mouse_exited.connect(_paint)
		if ZONES.has(t[0]): var h := MarginContainer.new(); h.add_theme_constant_override("margin_left", roundi(10 * k)); h.add_theme_constant_override("margin_right", roundi(10 * k)); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(h); bars[t[0]] = _track(h, 0.0, 3, HUES[t[0]])
	if den and den.lit() and not guest: # everyone lies still: a switch, not a tool
		_rule(row); hush_ = _button("Lie still", 13, hush); hush_.icon = icon("still"); hush_.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER; hush_.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP; hush_.add_theme_constant_override("icon_max_width", roundi(38 * k)); hush_.add_theme_constant_override("h_separation", roundi(1 * k)); hush_.custom_minimum_size.x = 84 * k; row.add_child(hush_)
		hush_.mouse_entered.connect(func() -> void: tip.text = "Everyone lies still until you say otherwise: no noise and no work, and the dew snares catch only half.  (L)"; _tips(true)); hush_.mouse_exited.connect(_paint)
	else: hush_ = null
	k = full
	var was := miles.how if miles else ""; miles = Milestones.new(self); add_child(miles); if was != "": miles.open(was)
	_top(); _paint(); _read()
	var need := bar.get_combined_minimum_size().x
	if need > size.x - 24 * k and slim == 1.0:
		if close: _build((size.x - 60 * k) / need, true)
		else: _build(1.0, true)
var hush_: Button; var was_lit := false
func hush() -> void: if den and not guest: main.order({do = "hush", who = me, on = not den.hushed}); due = 0.0; _paint()
## The sky at a glance: where the sun or the moon stands between its rising and its setting, and the weather, now or within a day.
var dial: Control
func _dial() -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(134, 21) * k; c.mouse_filter = Control.MOUSE_FILTER_STOP; var kk := k; dial = c
	c.draw.connect(func() -> void:
		var h: float = main.hour(); var s: Sim = main.sim; var sun: bool = Daylight.sunlit(h); var u := (h - 0.19) / 0.61 if sun else fposmod(h - 0.80, 1.0) / 0.39; var w := c.size.x - 34 * kk; var y := c.size.y - 3 * kk; var way := PackedVector2Array()
		for i in 25: var x := i / 24.0; way.append(Vector2(5 * kk + w * x, y - sin(PI * x) * 14 * kk))
		c.draw_polyline(way, Color(SAND, 0.22), maxf(1, 1.2 * kk), true); c.draw_line(Vector2(0, y), Vector2(w + 10 * kk, y), Color(SAND, 0.45), maxf(1, kk)); var p := Vector2(5 * kk + w * u, y - sin(PI * clampf(u, 0, 1)) * 14 * kk)
		if sun: c.draw_circle(p, 7.5 * kk, Color(SPICE, 0.25)); c.draw_circle(p, 4.6 * kk, Color(1.0, 0.80, 0.50))
		else: c.draw_circle(p, 4.6 * kk, Color(0.80, 0.88, 0.90)); c.draw_circle(p + Vector2(2.4, -1.4) * kk, 3.9 * kk, Color(0.075, 0.062, 0.052))
		var gale := s.storm() or s.storm_at - s.tick < Sim.DAY and s.storm_at > s.tick; if not (gale or s.dry() or s.dry_at - s.tick < Sim.DAY and s.dry_at > s.tick): return
		var hue := SPICE if s.storm() or s.dry() else Color(SAND, 0.75); var o := Vector2(c.size.x - 19 * kk, 4 * kk) # wind: three lines; a storm: a wall behind them
		if gale: c.draw_rect(Rect2(o + Vector2(12, -2) * kk, Vector2(6, 18) * kk), hue)
		for i in 3: c.draw_line(o + Vector2([2.0, -1.0, 3.0][i], 1.0 + 6.0 * i) * kk, o + Vector2(10.5 if gale else 18.0 - i * 2.0, 1.0 + 6.0 * i) * kk, hue, maxf(1, 1.8 * kk)))
	c.mouse_entered.connect(func() -> void: tip.text = heavens(); _tips(true)); c.mouse_exited.connect(_paint); return c
func heavens() -> String:
	var h: float = main.hour(); var s: Sim = main.sim; var sun: bool = Daylight.sunlit(h); var left: float = fposmod((0.80 if sun else 0.20) - h, 1.0) * (main.realm.long if main.realm else 15.0)
	var t: String = ("Morning" if h < 0.40 else "Midday" if h < 0.58 else "Afternoon" if h < 0.70 else "Evening") if sun else "Night"; t += ". %s in %s." % ["Night falls" if sun else "The sun rises", "less than a minute" if left < 1.0 else "about a minute" if left < 1.6 else "about %d minutes" % roundi(left)]
	if s.storm(): return t + "  A sandstorm is over the %s." % ("refuge" if den else "city")
	if s.dry(): return t + "  A dry wind is blowing."
	return t + "  A sandstorm is on its way." if s.storm_at - s.tick < Sim.DAY else t + "  A dry wind is on its way." if s.dry_at - s.tick < Sim.DAY else t + "  The air is calm."
## A lintel across the top: the city's stage in the middle, its purse and people on the left, water and worm on the right. What needs attention hangs below.
func _top(bare := false, slim := 1.0) -> void: # bare: without glyphs, when the lintel is too long
	var full := k; k *= slim
	var top := VBoxContainer.new(); top.set_anchors_preset(Control.PRESET_TOP_WIDE); top.offset_top = -12 * k; _gap(top, 10); top.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(top)
	var panel := Slab.new(k, Vector4(40, 20, 40, 14), -20.0); panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; top.add_child(panel); lintel = panel
	var row := HBoxContainer.new(); _gap(row, 4); panel.add_child(row)
	for f in [["money", "Supplies", 150, "store"] if den else ["money", "Money", 176, "money"], ["people", "People", 146, "people"], ["homes", "Free beds" if den else "Free homes", 84, "veil" if den else "house"], ["work", "Room to shelter", 128, "shelter"] if den else ["work", "Open jobs", 92, "work"], ["rank"], ["water", "Water used a day", 154, "water"], ["store", "Water in store", 154, "store"]] + ([["spice", "Spice", 74, "spice"]] + ([["suits", "Suits", 40, "suit"]] if had_[0] else []) + ([["teeth", "Teeth", 40, "tooth"]] if had_[1] else []) + ([["folk", "Desert people", 96, "folk"]] if had_[2] else []) if den else []) + [["worm", "Noise", 170, "noise"] if den else ["worm", "Worm", 170, "worm"]]:
		if f[0] != "money": _rule(row)
		if f[0] == "rank":
			var rank := VBoxContainer.new(); _gap(rank, 3); rank.custom_minimum_size.x = 232 * k; rank.mouse_filter = Control.MOUSE_FILTER_STOP; rank.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; row.add_child(rank)
			var name_ := _head("", 23, SAND, 0.26); name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rank.add_child(name_); facts.rank = name_; facts.gone = _track(rank, 0.0, 3); var next := _label("", 13, DIM); next.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; rank.add_child(next); facts.next = next
			rank.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: milestones.call_deferred())
			rank.mouse_entered.connect(func() -> void: name_.add_theme_color_override("font_color", GLOW); tip.text = "How far your %s has come. Click to see what the next stage takes and brings.  (M)" % ("refuge" if den else "city"); _tips(true)); rank.mouse_exited.connect(func() -> void: name_.add_theme_color_override("font_color", SAND); _paint()); continue
		var h := HBoxContainer.new(); _gap(h, 9); row.add_child(h); var g := _glyph(f[3], 29, Color(SAND, 0.72)); g.visible = not bare; h.add_child(g); facts[f[0] + "_mark"] = g
		var v := VBoxContainer.new(); _gap(v, 1); v.custom_minimum_size.x = f[2] * k; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v); var head := _label(f[1], 13, DIM); v.add_child(head); var l := _label("", 20, SAND, 500); v.add_child(l); facts[f[0]] = l; facts[f[0] + "_head"] = head
		if f[0] == "store": store = _track(v, 0.0, 3, HUES.airwell); var e := ColorRect.new(); e.color = SPICE; e.anchor_bottom = 1.0; e.mouse_filter = Control.MOUSE_FILTER_IGNORE; store.get_parent().add_child(e); ebb = e
		if f[0] == "worm": threat = _track(v, 0.0, 3)
		if f[0] in ["suits", "teeth", "folk"]:
			if f[0] == "folk": trust = _track(v, 0.0, 3)
			h.mouse_filter = Control.MOUSE_FILTER_STOP; v.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.mouse_entered.connect(func() -> void: tip.text = _tells(f[0]); _tips(true)); h.mouse_exited.connect(_paint)
	notes = VBoxContainer.new(); _gap(notes, 6); notes.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(notes); k = full
	var room := get_viewport().get_visible_rect().size.x - 24 * k; var need := panel.get_combined_minimum_size().x
	if need > room and slim == 1.0: remove_child(top); top.queue_free(); _top(true, room / need if bare else 1.0)
var had_ := [false, false, false, 0]; var trust: ColorRect
## Which of the desert people's things the refuge has come to know: suits, teeth, them, and how much they have taught it.
func _has() -> Array: return [den.suits >= 1.0 or den.built_any("weavehall"), den.teeth > 0 or den.hooks > 0, den.taught > 0 or den.bond != 0.0, den.taught] if den else [false, false, false, 0]
func _tells(what: String) -> String:
	match what:
		"suits": return "Dew suits keep a body's water: whoever wears one needs half as much, and a storm takes fewer of them. Your city's buyers pay %d money for one." % Convoy.CLOTH
		"teeth": return "Worm teeth. The desert people want them back, the city's buyers pay %s money for one, and %d of them make hooks to ride a worm.%s" % [_big(Convoy.TOOTH), Folk.HOOKS, " You have %s." % ("one set of hooks" if den.hooks == 1 else "%d sets of hooks" % den.hooks) if den.hooks else ""]
	return _trust()
## What the desert people think, and what comes next.
func _trust() -> String:
	var n := Folk.level(den); if n < 0: return "You have wronged the desert people. They take your water by night, until you give them what they need when they come."
	return "To the desert people you are %s. " % Folk.LEVELS[n].name.to_lower() + ("Nobody from outside has ever been more." if n >= Folk.LEVELS.size() - 1 else "%s bring: %s." % [Folk.LEVELS[n + 1].name, Folk.LEVELS[n + 1].brings.to_lower().left(1) + Folk.LEVELS[n + 1].brings.substr(1)] if n > 0 else "They watch what you do. Water is the gift that counts.")
## Lets go of everything, for when a menu comes in front.
func put_down() -> void:
	if tool != "": hold(tool)
	chosen = 0; chosen_rig = 0; chosen_field = 0; chosen_find = 0; chosen_party = 0; chosen_door = false; if miles.how != "": miles.shut()
	_paint()
func _tips(on: bool) -> void: tip.get_parent().get_parent().visible = on
## Opens and shuts the milestone panel.
func milestones() -> void:
	if miles.how != "": miles.shut()
	elif not guest: miles.open("look")
static func _big(n: float) -> String: var t := str(roundi(n)); return t if t.length() < 4 else t.left(-3) + "," + t.right(3)
func _read() -> void:
	if den: _facts()
	else: _city_facts()
	_news()
func _city_facts() -> void:
	var s: Sim = main.sim; var free := maxi(s.homes - s.people, 0); var open: int = maxi(s.jobs - s.people / 2, 0); var trend := s.trend()
	facts.rank.text = s.rank().name if not guest else main.realm.rules.cities[main.globe.cur].name; facts.next.text = s.rank().name if guest else "Next: %s" % Stages.LIST[s.stage + 1].name if s.stage < Stages.LAST else "Milestones"; facts.gone.anchor_right = Milestones.share(s)
	day.text = "Day %d" % s.day(); facts.people.text = _big(s.people) + ("   %+d today" % trend if trend != 0 else ""); facts.homes.text = _big(free)
	facts.work_head.text = "Out of work" if s.idle > 0 else "Open jobs"; facts.work.text = _big(s.idle if s.idle > 0 else open); facts.work.add_theme_color_override("font_color", SPICE if s.idle > s.people * 0.06 and s.idle > 5 else SAND)
	facts.water.text = "%s of %s" % [_big(s.used), _big(s.made)]; facts.water.add_theme_color_override("font_color", SPICE if s.used > s.made else SAND); facts.store.text = "%s of %s" % [_big(s.water), _big(s.holds)] + (" +%s" % _big(s.barrels) if s.barrels >= 1.0 else "")
	var falls := (s.dry() or s.storm()) and s.used > s.made; facts.store_head.text = "Falling %s a day" % _big(s.used - s.made) if falls else "Water in store"; facts.store_head.add_theme_color_override("font_color", SPICE if falls else DIM); ebb.visible = falls; ebb.anchor_right = clampf(s.water / maxf(s.holds, 1.0), 0.0, 1.0); ebb.anchor_left = minf(clampf(s.after_wind() / maxf(s.holds, 1.0), 0.0, 1.0), ebb.anchor_right); if dial: dial.queue_redraw()
	store.anchor_right = clampf(s.water / maxf(s.holds, 1.0), 0.0, 1.0); for b in bars: bars[b].anchor_right = clampf(s.want[ZONES[b]], 0.0, 1.0)
	if not guest: cells.harvest.modulate.a = 1.0 if s.sands.rigs.size() else 0.45; cells.scout.modulate.a = 1.0 if s.sands.flyers.size() else 0.45
	if cells.has("thumper"): cells.thumper.modulate.a = 1.0 if s.sands.flyers.size() and s.money >= Sands.THUMP else 0.45
	for t in PLACED: if cells.has(t): cells[t].modulate.a = 1.0 if s.money >= Sim.WORKS[t].cost else 0.45
	var day_pay := s.steady + s.spice_pay(); facts.money.text = "%s   %+d a day" % [_big(s.money), roundi(day_pay)]; facts.money.add_theme_color_override("font_color", SPICE if s.money < 150.0 else SAND)
	var d := s.sands; var fear := 1.0 if d.worm.size() else clampf(d.noise / d.wake, 0.0, 1.0) * 0.9; facts.worm.text = "Turning away" if d.worm.get("state", "") == "leave" else "Coming" if d.worm.size() else "Resting" if s.tick < d.rest else "Far away" if fear < 0.3 else "Listening" if fear < 0.65 else "Stirring"; facts.worm.add_theme_color_override("font_color", RED if d.worm.get("state", "") in ["hunt", "strike"] else SAND)
	threat.anchor_right = fear; threat.color = RED if fear > 0.65 else SPICE; facts.worm_mark.modulate = Color(SAND, 0.72).lerp(threat.color, smoothstep(0.25, 0.7, fear))
## The same row for a refuge: supplies, beds, shelter, water, and how loud it is.
func _facts() -> void:
	var s := den; var trend := s.trend(); var w: String = s.sands.worm.get("state", "")
	facts.rank.text = s.rank().name if not guest else main.realm.rules.cities[main.globe.cur].name; facts.next.text = s.rank().name if guest else "Next: %s" % s.steps()[s.stage + 1].name if s.stage < s.steps().size() - 1 else "Milestones"; facts.gone.anchor_right = Milestones.share(s)
	day.text = "Day %d" % s.day(); facts.people.text = _big(s.people) + ("   %+d today" % trend if trend != 0 else ""); facts.homes.text = _big(maxi(s.homes - s.people, 0)); facts.money.text = "%s   %+d a day" % [_big(s.money), roundi(s.steady)]; facts.money.add_theme_color_override("font_color", SPICE if s.steady < 0.0 and s.money < 60.0 else SAND)
	facts.work.text = "%s of %s" % [_big(s.shelter), _big(s.people)]; facts.work.add_theme_color_override("font_color", SAND if s.exposed() == 0 else RED if s.storm() else SPICE); facts.water.text = "%s of %s" % [_big(s.used), _big(s.made)]; facts.water.add_theme_color_override("font_color", SPICE if s.used > s.made else SAND); facts.store.text = "%s of %s" % [_big(s.water), _big(maxf(s.holds, s.water))]; store.anchor_right = clampf(s.water / maxf(s.holds, 1.0), 0.0, 1.0)
	var falls := s.used > s.made + 0.5; facts.store_head.text = "Falling %s a day" % _big(s.used - s.made) if falls else "Water in store"; facts.store_head.add_theme_color_override("font_color", SPICE if falls else DIM); ebb.visible = false; if dial: dial.queue_redraw()
	facts.worm_head.text = "The worm" if w != "" or s.circling else "Noise"; facts.worm.text = "Coming, %d s" % ceili(s.worm_due()) if w == "hunt" else "Here" if w == "strike" else "Circling the rock" if s.circling else "Turning away" if w == "leave" else "Called" if w in ["called", "mount"] else "Ridden" if w == "ride" else "Lying still" if s.hushed else "%.1f of %.1f" % [s.loud, s.bears()]; facts.worm.add_theme_color_override("font_color", RED if w in ["hunt", "strike"] else SPICE if s.loud > s.bears() else SAND)
	var out := s.away(); facts.people_head.text = "People, %d of them out" % out if out else "People"; facts.money_head.text = "Supplies, room for %s" % _big(maxf(s.room, 400.0)); facts.spice.text = "%d of %d" % [int(s.stock), int(s.jars)]; facts.spice.add_theme_color_override("font_color", SPICE if s.sharing else SAND); facts.spice_head.text = "Spice, shared" if s.sharing else "Spice"
	if facts.has("suits"): facts.suits.text = str(int(s.suits)); facts.suits_head.text = "Suits"
	if facts.has("teeth"): facts.teeth.text = str(s.teeth)
	if facts.has("folk"): facts.folk.text = Folk.named(s); facts.folk.add_theme_color_override("font_color", SPICE if Folk.level(s) < 0 else SAND); trust.anchor_right = Folk.share(s)
	if cells.has("convoy"): cells.convoy.modulate.a = 1.0 if s.can_convoy(Convoy.LEAST) == "" or s.convoys() > 0 else 0.45
	if cells.has("gather"): cells.gather.modulate.a = 1.0 if s.finds.any(func(f): return s.can_gather(f.id) == "") else 0.45
	threat.anchor_right = 1.0 if w != "" else s.stir; threat.color = RED if s.stir > 0.65 or w != "" else SPICE; facts.worm_mark.modulate = Color(SAND, 0.72).lerp(threat.color, smoothstep(0.25, 0.7, s.stir)); for t in cells: if Refuge.PIECES.has(t): cells[t].modulate.a = 1.0 if s.money >= Refuge.PIECES[t].cost else 0.45
	if hush_ and (not hush_.has_meta("on") or hush_.get_meta("on") != s.hushed): hush_.set_meta("on", s.hushed); hush_.text = "Back to work" if s.hushed else "Lie still"; _dress(hush_, s.hushed, Vector2(4, 5))
## What needs attention, below the lintel.
func _news() -> void:
	var s: Sim = main.sim; var now := s.news(); if guest: now = now.filter(func(n): return n[0] > 1).map(func(n): return n.slice(0, 3))
	if aside: now = []
	var post: Dictionary = main.realm.word() if main.realm else {}; if not post.is_empty(): now.insert(0 if now.is_empty() or now[0][0] < 2 else 1, [post.level, "post " + post.text, post.text, {post = post.acts}])
	now = now.slice(0, 2); if main.sound: main.sound.told(now)
	var key := str(now.map(func(n): return [n[1], n[3].get("back", false), n[3].get("still", false), n[3].get("all", false), n[3].get("rig", 0), n[3].get("hush", 0), n[3].get("home", 0)] if n.size() > 3 else [n[1]]))
	for i in now.size(): if key == said: said_labels[i].text = now[i][2] # only the words changed: keep the buttons under the mouse
	if key != said:
		said_labels.clear()
		said = key; for c in notes.get_children(): notes.remove_child(c); c.queue_free()
		for n in now:
			var p := Slab.new(k, Vector4(24, 9, 22, 9), 0.0).with("groove", 0.0).with("solid", 0.92).light(1, [Color(SAND, 0.55), SPICE, RED][n[0]]); p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; notes.add_child(p)
			var line := HBoxContainer.new(); line.add_theme_constant_override("separation", roundi(12 * k)); line.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.add_child(line); if n[1] in ["worm", "strike", "tremor"]: line.add_child(_glyph("worm", 22, RED if n[0] == 2 else SPICE))
			var l := _label(n[2], 17, SAND, 500); line.add_child(l); said_labels.append(l); var can: Dictionary = n[3] if n.size() > 3 else {}
			if can.get("back", false): line.add_child(_small("Call it back  (Z)", call_back.bind(can.rig), true))
			if can.get("still", false): line.add_child(_small("Lie still  (L)", lie_still.bind(can.rig, true), false))
			if can.get("all", false): line.add_child(_small("Call all back  (Z)", call_back.bind(0), true))
			if can.has("home"): line.add_child(_small("Call them home  (Z)", call_home.bind(can.home), true))
			if can.has("hush"): line.add_child(_small("Lie still  (L)" if can.hush else "Back to work  (L)", hush, true))
			if can.has("x"): line.add_child(_small("Show me  (J)" if n[1] in ["worm", "strike", "tremor"] else "Show me", look_at.bind(can.x, can.z), false))
			for a in can.get("post", []): line.add_child(_small(a[0], a[1], a == can.post[0]))
			if can.has("tool") and tool != can.tool: line.add_child(_small("Choose it", hold.bind(can.tool), false))
	if tool == "" and (chosen or chosen_rig or chosen_field or chosen_find or chosen_party or chosen_door): _paint()
## A small button in a line of text. It acts after the click is over, since acting may remove the button itself.
func _small(t: String, act: Callable, bright: bool) -> Button:
	var b := _button(t, 16, func() -> void: act.call_deferred()); _dress(b, bright, Vector2(14, 5), true); b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS; return b
func price(t: String) -> String: return " Costs %d." % Sands.THUMP if t == "thumper" else (" Costs %s%s." % [_big(main.sim.pieces()[t].cost), " supplies" if den else ""] if main.sim.pieces()[t].cost else "") if main.sim.pieces().has(t) else " Costs %d for every 10 m." % roundi(Sim.PAVE[Sim.STREET if t == "street" else Sim.AVENUE] * Sim.WIDE[1 if t == "street" else 2] * 2.5) if t in ["street", "avenue"] else ""
## How risky a field is, in words.
func danger(f: Dictionary) -> String: var v := Sands.deep(f.z); return "low risk" if v < 0.33 else "some risk" if v < 0.67 else "high risk"
func about_field(f: Dictionary) -> String: return "Spice field. About %d left, %s. Its spice is worth %.1f each. %s" % [f.left, danger(f), Sands.PRICE * Sands.pure(f.z) * main.sim.gift.spice, "The veins are known." if f.seen else "Nobody has seen its veins yet."]
## Everyone who is out, or one party, turns round.
func call_home(id: int) -> void:
	for p in den.parties.duplicate(): if id == 0 or p.id == id: main.order({do = "home", who = me, party = p.id})
	due = 0.0; _paint()
func call_back(rig: int) -> void:
	if den: call_home(0); return
	main.order({do = "back", who = me, rig = rig}); due = 0.0; _paint()
func lie_still(rig: int, on: bool) -> void: main.order({do = "still", who = me, rig = rig, on = on}); due = 0.0; _paint()
func look_at(x: float, z: float) -> void: main.to.focus = Vector3(x, 0, z); main.to.dist = clampf(main.to.dist, 420.0, 900.0)
func look_at_trouble() -> void: for n in main.sim.news(): if n.size() > 3 and n[3].has("x"): look_at(n[3].x, n[3].z); return
## The field or harvester under a point on the screen, 0 for none.
func field_at(m: Vector2) -> int:
	var cam: Camera3D = main.cam; var p := pick_land(cam.project_ray_origin(m), cam.project_ray_normal(m)); if p == Vector3.INF: return 0
	for f in main.sim.sands.fields: if Vector2(f.x - p.x, f.z - p.z).length() < f.r * 1.2: return f.id
	return 0
func rig_at(m: Vector2) -> int:
	var best := 0; var near := 34.0 * maxf(k, 0.5)
	for r in main.sim.sands.rigs:
		if r.state != Sands.WORK: continue
		var u: Dictionary = main.desert.units.get(r.id, {}); if not u.has("last") or main.cam.is_position_behind(u.last): continue
		var wide: float = maxf(near, 17.0 * main.vp.get_visible_rect().size.y / maxf(main.cam.position.distance_to(u.last), 1.0) * 2.0); var q: float = main.cam.unproject_position(u.last + Vector3(0, 7, 0)).distance_to(m); if q < wide: near = q; best = r.id
	return best
func about_rig(r: Dictionary) -> String:
	var d: Sands = main.sim.sands; var head := "Harvester %d. " % d.number(r)
	if r.state == Sands.HOME: return head + ("Next to go out." if r.out else "In the works.")
	if r.state == Sands.RIDE: return head + ("The ship is taking it out." if r.out else "The ship is bringing it home, %d spice on board." % r.load)
	var doing := "Lying still" if r.still else "Waiting for the ship" if r.called else "Rich sand" if r.rich > 0.7 else "Good sand" if r.rich > 0.35 else "Thin sand"
	return head + "%s. %d of %d spice, worth %s. The ship needs %d seconds to lift it.%s" % [doing, r.load, Sands.HOLD, _big(r.worth * Sands.PRICE), ceili(d.lift_in(main.sim, r)), "" if r.called or r.still or r.path.size() else " Click the sand to steer it."]
const TELLS := {beside = "Ticked, every ship stays out beside a harvester, ready to lift it. Each one makes a little noise.", decoys = "Ticked, a flyer plants a thumper for %d when the worm comes and the ships can't have everyone in time." % Sands.SENT}
## Buttons beside the line at the bottom: what can be done with the thing that was clicked.
func _acts() -> void:
	var s: Sim = main.sim; var want := []; var h: Dictionary = s.houses.get(chosen, {}) if not guest else {}
	if tool == "" and not h.is_empty() and h.kind == Sim.SPICE:
		if s.berths(chosen) > 0: want.append(["Buy a harvester (%s)" % _big(s.rig_price()), "rig", s.money >= s.rig_price()])
		if s.has("citadel"): var o: int = h.get("orders", 0); want.append(["Orders: %s" % ORDERS[o], "orders", true])
	if tool == "" and not h.is_empty() and h.piece == "citadel" and h.on: for i in 3: want.append(["All fleets %s" % ORDERS[i], "all%d" % i, s.yards.any(func(y): return s.houses[y].get("orders", 0) != i)])
	if tool == "" and not h.is_empty() and h.piece == "citadel" and h.on: want.append(["Send thumpers", "decoys", true, s.sands.decoys])
	if tool == "" and not h.is_empty() and h.piece == "citadel" and h.on and main.realm: want.append(["The deep desert", "deep", true] if Expedition.ready_for(main.realm) else ["Your refuge", "refuge", true] if main.realm.rules.refuge(main.realm.me) >= 0 else ["", "", false])
	var r: Dictionary = s.sands.rig(chosen_rig) if tool == "" and not guest else {}
	if not r.is_empty() and r.state == Sands.WORK:
		want.append(["Call it back", "back", true] if not r.called else ["Stay out here", "stay", r.load < Sands.HOLD - 0.5])
		want.append(["Start again" if r.still else "Lie still  (L)", "still", true])
	if not r.is_empty() and r.state != Sands.HOME: want.append(["Ship waits beside it: %s" % ("on" if s.sands.minder(r).size() else "off"), "near", true])
	elif not r.is_empty() and r.out: want.append(["Don't go", "back", true])
	var f: Dictionary = s.sands.field(chosen_field) if tool == "" and not guest else {}
	if not f.is_empty(): want.append(["Send the scout", "scout", s.sands.flyers.size() > 0]); want.append(["Send a harvester", "send", not s.sands.free_rig(s, me).is_empty()])
	if tool == "harvest" and not guest and s.sands.ships.size(): want.append(["Ships stay beside them", "beside", true, s.sands.stays(s)])
	if den and tool == "" and not guest:
		var q := den.party(chosen_party); var g := den.find(chosen_find)
		if not g.is_empty(): want.append(["Send a party", "gather", den.can_gather(chosen_find) == ""])
		if not q.is_empty(): want.append(["Call them home  (Z)", "party home", not q.state in [Refuge.BACK, Refuge.ALOFT]]); want.append(["Walk on" if q.soft else "Step softly", "soft", not q.state in [Refuge.AT_IT, Refuge.CALL, Refuge.ALOFT]])
		if chosen_door and Folk.known(den): want.append(["Bring them water (%d)" % Folk.GIFT, "bring water", Folk.can_bring(den, "water") == ""]); want.append(["Trade water for suits (%d)" % Folk.GIFT, "bring trade", Folk.can_bring(den, "trade") == ""]); if den.teeth > 0: want.append(["Give the teeth back (%d)" % den.teeth, "bring teeth", Folk.can_bring(den, "teeth") == ""])
		if not h.is_empty() and h.piece == "crafthall" and den.taught >= 3: want.append(["Make hooks (%d teeth, %d supplies)" % [Folk.HOOKS, Folk.FORGE], "forge", Folk.can_forge(den) == ""])
		if not h.is_empty() and h.piece in ["hearth", "cellar"]: want.append(["Keep the spice" if den.sharing else "Share out the spice", "share", den.sharing or den.stock >= 1.0])
	if str(want) == acts_now: return
	acts_now = str(want); for c in acts.get_children(): acts.remove_child(c); c.queue_free()
	for w in want: if w[0] != "":
		var b := _small(w[0], _act.bind(w[1]), w.size() > 3 and w[3]); b.disabled = not w[2]; b.modulate.a = 1.0 if w[2] else 0.4; acts.add_child(b)
		if w.size() > 3: _tick(b, w[3]); b.set_meta("tells", TELLS[w[1]]); b.mouse_entered.connect(_paint)
func _act(what: String) -> void:
	match what:
		"deep": main.expedition.open()
		"refuge": main.globe.go(main.realm.rules.refuge(main.realm.me))
		"rig": main.order({do = "rig", who = me, yard = chosen})
		"orders": main.order({do = "orders", who = me, yard = chosen, to = (main.sim.houses[chosen].get("orders", 0) + 1) % 3})
		"all0", "all1", "all2": for y in main.sim.yards: main.order({do = "orders", who = me, yard = y, to = int(what.right(1))})
		"back": call_back(chosen_rig)
		"stay": main.order({do = "stay", who = me, rig = chosen_rig})
		"still": lie_still(chosen_rig, not main.sim.sands.rig(chosen_rig).get("still", false))
		"near": var r: Dictionary = main.sim.sands.rig(chosen_rig); main.order({do = "near", who = me, rig = chosen_rig, on = main.sim.sands.minder(r).is_empty()})
		"decoys": main.order({do = "decoys", who = me, on = not main.sim.sands.decoys})
		"beside": main.order({do = "beside", who = me, on = not main.sim.sands.stays(main.sim)})
		"send": hold("harvest")
		"gather": var id: int = main.order({do = "gather", who = me, find = chosen_find}); if id: chosen_find = 0; chosen_party = id
		"party home": call_home(chosen_party)
		"soft": main.order({do = "soft", who = me, party = chosen_party, on = not den.party(chosen_party).get("soft", false)})
		"bring water", "bring trade", "bring teeth": var id: int = main.order({do = "bring", who = me, what = what.trim_prefix("bring ")}); if id: chosen_door = false; chosen_party = id
		"forge": main.order({do = "forge", who = me})
		"share": main.order({do = "share", who = me, on = not den.sharing})
		"scout": main.order({do = "scout", who = me, field = chosen_field})
	due = 0.0; _paint()
func _shares() -> String: return "  With spice in their food people get a quarter more done, and it uses %.1f a day." % (den.people * Refuge.SHARED) if den.stock >= 1.0 or den.sharing else ""
## A thing out in the land: what it is, how far, and what may come of it.
func about_find(f: Dictionary) -> String:
	var kind: Dictionary = Refuge.FINDS[f.kind]; var long := 0.0; var at := Vector2(f.x, f.z); for w in den.trail(at): long += at.distance_to(w); at = w
	var can: float = minf(kind.each * Refuge.CREW, f.left); var days: float = long / Refuge.WALK * (2.0 + Refuge.LADEN * 0.5) / Sim.DAY + can / (kind.fast * Refuge.CREW); var why := den.can_gather(f.id); if why == "" and den.storm_at - den.tick < days * Sim.DAY: why = "A storm comes before they are back%s." % (", but they carry sand tents" if den.tented() else ", and nothing out there shelters them")
	if f.kind == "lost": return "Someone lies in the sand, hurt and alone. A party could be back with them in about %s. %s%s" % [Sim.spell(roundi(days * Sim.DAY)), "It is open sand, where the worm can come.", "" if why == "" or guest else "  " + why]
	return "%s, about %d %s. A party brings back %d and is gone for about %s. %s%s" % [{spice = "Spice in the sand", wreck = "A wreck", hollow = "A dew hollow", teeth = "Old teeth of a worm"}[f.kind], roundi(f.left), {spice = "of it", wreck = "supplies", hollow = "water", teeth = "of them"}[f.kind], roundi(can), Sim.spell(roundi(days * Sim.DAY)), "It lies on open sand, where the worm can come." if den.on_sand(f) else "The rock keeps the worm away.", "" if why == "" or guest else "  " + why]
func about_party(p: Dictionary) -> String:
	if den.under(p): return "%d people. They lie under the sand in their tents, with a tube up to the air, until the storm is over." % p.n
	if p.state == Refuge.CALL: return "%d riders. They wait beside their thumper for the worm." % p.n
	if p.state == Refuge.ALOFT: return "%d riders on the back of a worm, bound for %s." % [p.n, main.realm.rules.cities[main.realm.home()].name]
	if p.kind == "gift": return "%d people. %s%s.%s" % [p.n, "Lying still" if den.hushed else "On the way to the door of the desert people" if p.state == Refuge.OUT else "On the way home", {water = ", with %d water" % roundi(p.load), trade = ", with %d water to trade" % roundi(p.load), teeth = ", with %d worm teeth" % roundi(p.load), suits = ", with %d dew suits" % roundi(p.load)}[p.what] if p.load >= 1.0 else "", "  The worm can hear them." if den.tread(p) > 0.0 else "  The worm can't hear them."]
	if p.kind == "convoy": return "A convoy of %d%s. %s%s.%s" % [p.n, " and %d newcomers" % p.guests if p.guests else "", "Lying still" if den.hushed else "Bound for %s" % main.realm.rules.cities[main.realm.home()].name if p.state == Refuge.OUT else "Coming home", ", hauling %d" % roundi(p.load) if p.load >= 1.0 else "", "  The worm can hear them." if den.tread(p) > 0.0 else "  The worm can't hear them."]
	var what: String = Refuge.WHAT[p.kind]; var doing: String = "Lying still" if den.hushed else "On the way to %s" % Refuge.FINDS[p.kind].called if p.state == Refuge.OUT else "On the way home" if p.state == Refuge.BACK else "They have all they can carry and wait for your word" if den.full(p) else "At work"
	return "%d people. %s%s. They carry %d of %d %s.%s" % [p.n, doing, ", stepping softly" if p.soft and p.state != Refuge.AT_IT else "", roundi(p.load), roundi(den.bears_away(p)), what, "  The worm can hear them." if den.tread(p) > 0.0 else "  The worm can't hear them."]
## The door in the rock: who lives there, as far as anyone knows.
func about_door() -> String:
	if not Folk.known(den): return "There is a door in this rock. Nobody answers."
	var why := Folk.can_bring(den, "water"); return "The door of the desert people. %s%s" % [_trust(), "" if why == "" or guest else "  " + why]
func door_at(m: Vector2) -> bool:
	if den.hold.is_empty() or not den.hold.area.has_area(): return false
	var at := marks.on_screen(den.hold.x, den.hold.z, 5.0); return at.x > -1e5 and at.distance_to(m) < maxf(30.0 * maxf(k, 0.5), 15.0 * main.vp.get_visible_rect().size.y / maxf(main.cam.position.distance_to(Vector3(den.hold.x, 0, den.hold.z)), 1.0) * 1.2)
## An order for the player's own refuge, also while the camera is somewhere else.
func den_order(s: Refuge, c: Dictionary) -> void:
	if s == main.sim: main.order(c)
	else: s.order(c)
	due = 0.0
## The camera goes to whoever stands at the refuge.
func go_see(s: Refuge) -> void:
	var j: int = main.realm.rules.refuge(main.realm.me); if main.globe.cur != j or main.globe.on: main.realm.show.call(j)
	var v := s.visit; if v: main.to.focus = Vector3(v.x, 0, v.z); main.to.dist = 130.0; main.to.pitch = 0.45
## The find or the party under a point on the screen, 0 for none.
func find_at(m: Vector2) -> int: return _nearest_to(m, den.finds, 12.0)
func party_at(m: Vector2) -> int: return _nearest_to(m, den.parties, 4.0)
func _nearest_to(m: Vector2, all: Array, wide: float) -> int:
	var best := 0; var near := 9e9
	for f in all:
		var at := marks.on_screen(f.x, f.z, 2.0); if at.x < -1e5: continue
		var r: float = maxf(30.0 * maxf(k, 0.5), wide * main.vp.get_visible_rect().size.y / maxf(main.cam.position.distance_to(Vector3(f.x, 0, f.z)), 1.0) * 1.6); var d := minf(at.distance_to(m), (at - Vector2(0, 26 * k)).distance_to(m)); if d < r and d < near: near = d; best = f.id
	return best
func _about_den(h: Dictionary) -> String:
	var s := den; var p: Dictionary = Refuge.PIECES[h.piece]; var head: String = Refuge.called(h.piece) + ". "; var loud := s._heard(h); var tail := "  The worm can reach it." if s._reached(h) >= 0 else "  The rock keeps the worm away."
	if loud > 0.0: tail = "  Noise %.1f%s.%s" % [loud, ", dulled by %s" % ("rock and a shade net" if s._reached(h) < 0 else "a shade net") if s._calm(Rect2i(h.x, h.z, h.w, h.d)) < 1.0 else ", dulled by the rock" if s._reached(h) < 0 else "", tail]
	match h.piece:
		"hearth": return "The hearth. It keeps %d water, %d supplies and %d spice, and shelters %d people in a storm.%s" % [p.store, p.room, p.jars, p.shelter, _shares()]
		"cellar": return head + "Room for %d supplies and %d spice.%s%s" % [p.room, p.jars, _shares(), tail]
		"dewsnare": return head + "Catches %d water a day here." % roundi(p.water * h.open * s.gift.air * (Refuge.SETTLES if s.hushed else 1.0)) + tail
		"stillhouse": return head + "Halves what up to %d people need." % p.saves + tail
		"deepcistern": return head + "Keeps %d water." % p.store
		"crafthall": return head + "Makes %d supplies a day, %d%% staffed.%s" % [roundi(p.makes * s.staff * s.gift.work), roundi(s.staff * 100), " " + Folk.can_forge(s) if s.taught >= 3 and s.teeth and Folk.can_forge(s) != "" else ""] + tail
		"weavehall": return head + ("The looms rest: %s." % {spice = "there is too little spice in store", supplies = "the supplies are needed to live on", room = "there are suits enough for everyone and for trade"}[s.loom] if s.loom != "" else "Weaves %.1f dew suits a day, %d%% staffed." % [p.weaves * s.staff * s.gift.work, roundi(s.staff * 100)]) + tail
		"tenthall": return head + "Whoever sets out from here takes sand tents along, and lies out a storm under the sand." + tail
		"shadenet": return head + "Takes away most of the noise close by."
	return head + "%d people, beds for %d. %s" % [h.people, h.homes, "Shelter for %d." % p.shelter if p.shelter else "No shelter in a storm."] + (tail if h.piece != "veil" else "")
## What a building is and how it is doing, in a line.
func about(id: int) -> String:
	var s: Sim = main.sim; if not s.houses.has(id): return ""
	var h: Dictionary = s.houses[id]; if den: return _about_den(h)
	if h.kind == Sim.WATER:
		var name: String = tools().filter(func(t): return t[0] == h.piece)[0][1]
		if not h.on: return "%s. It has lost its road and stands still." % name
		var air: float = s.gift.air
		if h.piece == "cistern": return "Cistern. Holds %s water when full." % _big(Sim.WORKS.cistern.store)
		return "%s. Catches %s water a day%s: %d%% of what fully open ground would give." % [name, _big(Sim.WORKS[h.piece].water * h.open * air * s.weather()), " in this storm" if s.storm() else " in this dry wind" if s.dry() else "", roundi(h.open * 100)]
	if h.kind == Sim.SPICE:
		var here := s.sands.rigs.filter(func(r): return r.yard == id).size(); return "Spice works. %d of %d harvesters, %d%% staffed.%s" % [here, s.rank().berths, roundi(s.crew * 100), " Refining %d spice." % h.spice if h.spice >= 1.0 else ""] if h.on else "Spice works. It has lost its road and stands still."
	if h.kind == Sim.CIVIC:
		if not h.on: return "%s. It has lost its road and stands still." % Sim.NAMES[h.piece].capitalize()
		if h.piece == "watchtower": return "Watch tower. When the worm goes for a harvester, its spotters call in every harvester in that field. One tower is enough for the whole city."
		if h.piece == "shiphall": return "Ship hall. " + ("Its ship serves the nearest spice works." if s.sands.ships.any(func(p): return p.home == id) else "Every spice works has two ships already, so it waits for a new one.")
		return "The Citadel. Your fleets work while you are busy, with a ship beside every harvester. One you steer yourself still brings more home."
	if h.homes: return "%s. %d people, room for %d." % ["Camp tent" if h.kind == Sim.CAMP else STAGES[h.kind][h.stage - 1] if not h.piece.begins_with("hut") else "Small stone house", h.people, h.homes]
	if h.piece == "pad": return "Landing pad. The landers bring %d water a day, and every new settler." % int(Sim.SHIPPED)
	return "%s. %d jobs, %d%% filled." % ["Camp hall" if h.kind == Sim.CAMP else STAGES[h.kind][h.stage - 1], h.jobs, roundi(s.staff * 100)]
## An upright cut between groups: dark, with a lit lip.
func _rule(row: Control) -> void:
	var c := ColorRect.new(); c.color = Color(0, 0, 0, 0.6); c.custom_minimum_size = Vector2(maxf(1, 1.5 * k), 0); var q := ColorRect.new(); q.color = Color(0.52, 0.41, 0.29, 0.40); q.anchor_left = 1.0; q.anchor_right = 1.0; q.anchor_bottom = 1.0; q.offset_right = maxf(1, k); c.add_child(q)
	var m := MarginContainer.new(); for e in [["left", 9], ["right", 9], ["top", 3], ["bottom", 3]]: m.add_theme_constant_override("margin_" + e[0], roundi(e[1] * k))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE; m.add_child(c); row.add_child(m)
func _paint() -> void:
	var full := k; k *= tight
	for t in cells: _dress(cells[t], t == tool, Vector2(4, 5))
	for i in clocks.size(): _dress(clocks[i], i == main.sim.speed, Vector2(5, 5))
	k = full
	tip.text = about(chosen) if tool == "" else ""; for t in tools(): if t[0] == tool: tip.text = t[3] + price(t[0])
	if tool == "" and chosen_rig: var r: Dictionary = main.sim.sands.rig(chosen_rig); tip.text = about_rig(r) if not r.is_empty() else ""
	if tool == "" and chosen_field: var f: Dictionary = main.sim.sands.field(chosen_field); tip.text = about_field(f) if not f.is_empty() else ""
	if den and chosen_party and den.party(chosen_party).is_empty(): chosen_party = 0 # they are home
	if den and chosen_find and den.find(chosen_find).is_empty(): chosen_find = 0
	if den and tool == "" and chosen_find: var g := den.find(chosen_find); tip.text = about_find(g) if not g.is_empty() else ""
	if den and tool == "" and chosen_party: var q := den.party(chosen_party); tip.text = about_party(q) if not q.is_empty() else ""
	if den and tool == "" and chosen_door: tip.text = about_door()
	var wide := [] # the widest line this may show, so that a tick beside it stays put while the words change
	if tool == "harvest": wide = [tip.text, TELLS.beside, "Nobody has seen the veins here, some risk. Scouting first pays off. Click to set a harvester down."]
	elif tool == "" and main.sim.houses.get(chosen, {}).get("piece", "") == "citadel": wide = [tip.text, TELLS.decoys]; var on := get_viewport().gui_get_hovered_control(); if on and on.has_meta("tells"): tip.text = on.get_meta("tells")
	tip.custom_minimum_size.x = wide.map(func(t): return tip.get_theme_font("font").get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tip.get_theme_font_size("font_size")).x).max() + 4.0 if wide.size() else 0.0
	_acts(); var both := acts.get_child_count() > 0 and tip.get_combined_minimum_size().x + acts.get_combined_minimum_size().x > get_viewport().get_visible_rect().size.x - 100 * k; if tip.get_parent().vertical != both: tip.get_parent().vertical = both; _gap(tip.get_parent(), 8 if both else 14) # too long for one line: the buttons go below
	tip.get_parent().get_parent().visible = tip.text != ""
func _process(dt: float) -> void:
	if main.sim.speed != seen_pace: seen_pace = main.sim.speed; _paint() # a friend may have changed it
	if den and den.lit() != was_lit:
		was_lit = den.lit(); if tool == "hearth": hold("hearth")
		_build()
	if den and den == city and _has() != had_: _build()
	if main.sim != city: # another city was loaded or started
		_build()
		if main.sim.ranked and not guest: miles.open("older")
	elif main.sim.stage != shown:
		_build(); if not guest: miles.open("reached")
	due -= dt; if due <= 0.0: due = 0.2; _read()
	if main.visiting_friend() != guest: _build()
	if tool != "": _preview()
func pace(i: int) -> void: main.order({do = "speed", who = me, to = i}); _paint()
func hold(t: String) -> void:
	if guest and t != "": return
	if t != "" and den and (not den.opened(t) or not cells.has(t)): var n := range(Refuge.STEPS.size()).filter(func(i): return t in Refuge.STEPS[i].opens); tip.text = "Light the hearth first." if not den.lit() else "There is only one hearth." if t == "hearth" else "The desert people know how to weave dew suits. Win their trust first." if n.is_empty() else "%s opens when your refuge is a %s.  (M shows your milestones)" % [Refuge.called(t), Refuge.STEPS[n[0]].name.to_lower()]; _tips(true); return
	if t != "" and not den and not Stages.opened(main.sim.stage, t): tip.text = "%s opens when your city is a%s %s.  (M shows your milestones)" % [tools().filter(func(q): return q[0] == t)[0][1], "n" if Stages.LIST[Stages.opens_at(t)].name[0] in "AO" else "", Stages.LIST[Stages.opens_at(t)].name]; _tips(true); return
	if t == "convoy": put_down(); main.trail.toggle(); return
	if miles.how != "": miles.shut()
	tool = "" if t == tool else t; chosen = 0; chosen_rig = 0; chosen_field = 0; chosen_find = 0; chosen_party = 0; chosen_door = false; over_find = 0; spot_at.x = -1; from = Vector2i(-1, -1); _show([], Color.TRANSPARENT); _paint(); said = ""; if tool in DESERT: _to_desert()
	if tool == "gather": _to_finds()
## Swing the camera out to the sand, unless a field is already in view.
func _to_desert() -> void:
	var all: Array = main.sim.sands.fields; var room := get_viewport().get_visible_rect().grow(-60 * k)
	if all.is_empty() or all.any(func(f): return room.has_point(marks.on_screen(f.x, f.z))): return
	var mid := Vector3.ZERO; for f in all: mid += Vector3(f.x, 0, f.z) / all.size()
	main.to.focus = mid + Vector3(0, 0, -60); main.to.dist = 1700.0; main.to.pitch = maxf(main.to.pitch, 0.62)
## The same for a refuge: pull back until something to gather is in view.
func _to_finds() -> void:
	var room := get_viewport().get_visible_rect().grow(-130 * k); if den.finds.is_empty() or den.finds.all(func(f): return room.has_point(marks.on_screen(f.x, f.z))): return
	var h := den.middle(den.hearth()); main.to.focus = Vector3(h.x, 0, h.y); main.to.dist = 1250.0; main.to.pitch = maxf(main.to.pitch, 0.75)
## The cell under the mouse: follow the line of sight down to the ground.
func pick() -> Vector2i: return pick_at(get_viewport().get_mouse_position())
func pick_at(m: Vector2) -> Vector2i:
	var cam: Camera3D = main.cam; return pick_ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
func pick_ray(o: Vector3, d: Vector3, roofs := false) -> Vector2i: # roofs: stop at buildings too
	var p := pick_land(o, d, roofs); var c := Vector2i(floori((p.x + Sim.HALF) / Sim.CELL), floori((p.z + Sim.HALF) / Sim.CELL)) if p != Vector3.INF else Vector2i(-1, -1); return c if Rect2i(0, 0, Sim.N, Sim.N).has_point(c) else Vector2i(-1, -1)
func pick_land(o: Vector3, d: Vector3, roofs := false) -> Vector3:
	var top := func(x: float, z: float) -> float: return main.land_y(x, z) + (main.city.roofs.at(x, z) if roofs and absf(x) < Sim.HALF - 4 and absf(z) < Sim.HALF - 4 else 0.0)
	if d.y > -0.01: return Vector3.INF
	var t := maxf((o.y - 130.0) / -d.y, 0.0); var step := 6.0
	for i in 900:
		var p := o + d * t
		if p.y < top.call(p.x, p.z):
			for q in 7: step *= 0.5; p = o + d * t; t += step if p.y > top.call(p.x, p.z) else -step
			return o + d * t
		t += step
	return Vector3.INF
func area(a: Vector2i, b: Vector2i) -> Rect2i: return Rect2i(Vector2i(mini(a.x, b.x), mini(a.y, b.y)), (a - b).abs() + Vector2i.ONE)
func command(a: Vector2i, b: Vector2i) -> Dictionary:
	if den and tool != "clear": return {do = "place", who = me, piece = tool, at = b}
	match tool:
		"street", "avenue": return {do = "road", who = me, kind = Sim.STREET if tool == "street" else Sim.AVENUE, a = a, b = b}
		"clear": return {do = "clear", who = me, area = area(a, b)}
		"airwell", "greatwell", "cistern", "spiceworks", "watchtower", "shiphall", "citadel": return {do = "place", who = me, piece = tool, at = b}
	return {do = "zone", who = me, kind = ZONES[tool], area = area(a, b)}
func _preview() -> void:
	if tool == "gather":
		over_find = find_at(get_viewport().get_mouse_position()) if get_viewport().gui_get_hovered_control() == null else 0; var g := den.find(over_find); var words_: String = about_find(g) + (" Click to send them." if den.can_gather(over_find) == "" else "") if not g.is_empty() else "Nothing lies out there now. Something turns up every day or two." if den.finds.is_empty() else tools().filter(func(t): return t[0] == "gather")[0][3]
		if tip.text != words_: tip.text = words_
		return
	if tool in DESERT:
		var d: Sands = main.sim.sands; var words: String = tools().filter(func(t): return t[0] == tool)[0][3] + price(tool); var m := get_viewport().get_mouse_position(); var cam: Camera3D = main.cam
		aim = pick_land(cam.project_ray_origin(m), cam.project_ray_normal(m)) if get_viewport().gui_get_hovered_control() == null else Vector3.INF; var f: Dictionary = d.field_at(aim.x, aim.z) if aim != Vector3.INF else {}; marks.over = f.get("id", 0)
		var on := get_viewport().gui_get_hovered_control(); if on and on.has_meta("tells"): words = on.get_meta("tells")
		if d.flyers.is_empty(): words = "Build a spice works first. It comes with a harvester, a ship and a scout flyer."
		elif tool == "harvest" and not f.is_empty():
			var v := d.under(aim.x, aim.z); words = "%s here, %s. " % ["A rich vein" if v > 17.0 else "Some spice" if v > 7.0 else "Hardly any spice", danger(f)] if f.seen else "Nobody has seen the veins here, %s. Scouting first pays off. " % danger(f)
			words += "Click to set a harvester down." if not d.free_rig(main.sim, me).is_empty() else "You have no harvester free."
		elif tool == "scout" and not f.is_empty(): words = "%d spice, %s. " % [f.left, danger(f)] + ("Click to keep watch here." if f.seen else "Click to find its veins.")
		elif tool == "thumper" and aim != Vector3.INF and not Sands.LAND.grow(80).has_point(Vector2(aim.x, aim.z)): words = "A thumper only works in the open sand."
		if tip.text != words: tip.text = words
		return
	var c := pick(); if c.x < 0 or get_viewport().gui_get_hovered_control() != null: _show([], Color.TRANSPARENT); return
	var a := from if from.x >= 0 else c
	if tool in PLACED or den and tool != "clear":
		var now := Vector3i(c.x, c.y, main.sim.tick / 10)
		if now != spot_at: spot_at = now; spot = main.sim.plot(tool, c); tip.text = verdict()
		_show([spot.area], HUES.clear if spot.why != "" else SPICE if den and spot.sand and tool != "hearth" and Refuge.PIECES[tool].noise > 1.0 else HUES.get(tool, SAND)); return
	if tool in ["street", "avenue"]:
		var parts := Sim.road_parts(a, c, Sim.STREET if tool == "street" else Sim.AVENUE); var fits := parts.all(func(r): return main.sim.road_fits(r)); var cost: int = main.sim.road_cost(parts, Sim.STREET if tool == "street" else Sim.AVENUE); if cost > main.sim.money: fits = false
		_show(parts, HUES[tool] if fits else HUES.clear); if from.x >= 0: tip.text = ("Costs %s." % _big(cost)) + (" You have %s." % _big(main.sim.money) if cost > main.sim.money else "")
		if parts.any(func(r): return not main.sim.inside_all(r)): tip.text = BEYOND
	else: _show([area(a, c)], HUES[tool]); if tool != "clear": tip.text = BEYOND if not den and not main.sim.inside(c.x, c.y) else tools().filter(func(t): return t[0] == tool)[0][3]
const BEYOND := "Beyond the city's land, which ends at the bright line. It grows with every milestone."
func _verdict_den() -> String:
	var p: Dictionary = Refuge.PIECES[tool]; var here := "  The worm can reach this spot." if spot.sand else "  Out of the worm's reach, and the rock holds the noise."
	match spot.why:
		"land": return "Too far out. People have to stay near the rock."
		"far": return "Too far from the rest of the refuge."
		"cliff": return "A rock hall has to stand with its back against a cliff. The blue marks show where."
		"slope": return "The ground is too uneven here."
		"taken": return "Something is in the way."
		"theirs": return "Not here. There is a door in this rock."
		"money": return "This costs %d supplies. You have %d." % [p.cost, int(den.money)]
		"one", "hearth", "stage": return "Not here."
	match tool:
		"hearth": return "Light the hearth here?" + here
		"dewsnare": return "Would catch %d water a day here." % roundi(p.water * spot.open * den.gift.air) + here
		"crafthall", "stillhouse": return "Room for it here.%s%s" % [" A shade net takes away most of its noise." if spot.calm < 1.0 else "", here]
		"tenthall": return "Room for it here. It needs %d people.%s" % [p.jobs, here]
		"shadenet": return "Takes away most of the noise within the ring."
		"weavehall": return "Room for it here. It needs %d people, supplies and spice.%s" % [p.jobs, here]
	return "Room for it here." + here
## What the player learns before placing a water work here.
func verdict() -> String:
	if den: return _verdict_den()
	var p: Dictionary = Sim.WORKS[tool]
	match spot.why:
		"land": return BEYOND
		"enough": return "A%s %s can run %s. The next milestone allows more." % ["n" if main.sim.rank().name[0] in "AO" else "", main.sim.rank().name.to_lower(), "one spice works" if main.sim.rank().yards == 1 else "%d spice works" % main.sim.rank().yards]
		"one": return "A city has only one Citadel."
		"noyard": return "Every spice works has two ships already. Build another spice works first."
		"road": return "Too far from a road that leads to the landing pad."
		"slope": return "The ground is too uneven here."
		"taken": return "Something is in the way."
		"money": return "This costs %s. You have %s." % [_big(p.cost), _big(main.sim.money)]
	if tool == "spiceworks": return "Room for a spice works here. It costs %s and needs %d workers." % [_big(p.cost), p.jobs]
	if tool in ["watchtower", "shiphall", "citadel"]: return "Room for it here. It costs %s, needs %d workers and %d money a day." % [_big(p.cost), p.jobs, p.keep]
	return "Room for 800 water here." if tool == "cistern" else "Would catch %d water a day here: %d%% of what fully open ground gives." % [roundi(p.water * spot.open * main.sim.gift.air), roundi(spot.open * 100)]
func _show(parts: Array, col: Color) -> void:
	var v := [Vector4.ZERO, Vector4.ZERO]; for i in mini(parts.size(), 2): var r: Rect2i = parts[i]; v[i] = Vector4(r.position.x, r.position.y, r.end.x, r.end.y)
	var c := col.srgb_to_linear()
	for m in main.soil: m.set_shader_parameter("pv_a", v[0]); m.set_shader_parameter("pv_b", v[1]); m.set_shader_parameter("pv_col", Vector4(c.r, c.g, c.b, col.a))
func _input(e: InputEvent) -> void: # before the settings menu sees it
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and (tool != "" or chosen_rig or chosen_party or chosen_door or miles.how != "") and not main.busy():
		if miles.how != "": miles.shut()
		elif tool == "": put_down()
		else: hold(tool)
		get_viewport().set_input_as_handled()
func _gather_click(m: Vector2) -> void:
	var f := find_at(m); if f == 0: return
	due = 0.0; var id: int = main.order({do = "gather", who = me, find = f}); if id == 0: return
	if den.finds.any(func(g): return den.can_gather(g.id) == ""): return # keep the tool while another party could go
	hold("gather"); chosen_party = id; _paint()
func _still_key() -> void:
	if den: hush(); return
	var d: Sands = main.sim.sands; var r := d.rig(chosen_rig if chosen_rig else d.worm.get("rig", 0))
	if not r.is_empty(): lie_still(r.id, not r.still)
## The player's harvesters by number, with the camera on the one that was asked for.
func choose_rig(n: int) -> void:
	if den:
		if n >= den.parties.size(): return
		if tool != "": hold(tool)
		var p: Dictionary = den.parties[n]; chosen = 0; chosen_find = 0; chosen_door = false; chosen_party = p.id; look_at(p.x, p.z); _paint(); return
	var mine: Array = main.sim.sands.rigs.filter(func(r): return r.who == me)
	if n >= mine.size(): return
	if tool != "": hold(tool)
	chosen = 0; chosen_field = 0; chosen_rig = mine[n].id; look_at(mine[n].x, mine[n].z); _paint()
func _land(m: Vector2) -> Vector3: var cam: Camera3D = main.cam; return pick_land(cam.project_ray_origin(m), cam.project_ray_normal(m))
func _desert_click(m: Vector2) -> void:
	var d: Sands = main.sim.sands; var p := _land(m)
	if p == Vector3.INF: return
	var f := d.field_at(p.x, p.z); due = 0.0
	match tool:
		"scout": if not f.is_empty() and main.order({do = "scout", who = me, field = f.id}): hold("scout")
		"thumper": if main.order({do = "thump", who = me, x = p.x, z = p.z}): hold("thumper")
		"harvest":
			var r := d.free_rig(main.sim, me)
			if main.order({do = "send", who = me, x = p.x, z = p.z}) and d.free_rig(main.sim, me).is_empty(): hold("harvest"); chosen_rig = r.id; _paint()
func _click(m: Vector2, add: bool) -> void:
	if den:
		chosen = 0; chosen_party = party_at(m); chosen_find = 0 if chosen_party else find_at(m)
		chosen_door = not chosen_party and not chosen_find and door_at(m); if chosen_party or chosen_find or chosen_door: _paint(); return
	var r := rig_at(m); var p := _land(m)
	if not r and chosen_rig and p != Vector3.INF and p.z > Sands.LAND.position.y - 30.0 and main.order({do = "drive", who = me, rig = chosen_rig, x = p.x, z = p.z, add = add}): _paint(); return
	var cam: Camera3D = main.cam; var c := pick_ray(cam.project_ray_origin(m), cam.project_ray_normal(m), true); chosen = 0; chosen_field = 0; chosen_rig = r
	if not chosen_rig: chosen = main.sim.built[c.y * Sim.N + c.x] if c.x >= 0 else 0
	if not chosen_rig and not chosen: chosen_field = field_at(m)
	_paint()
## Dragging from a harvester draws the way it should go.
func _draw_route(m: Vector2) -> void:
	var p := _land(m); var r: Dictionary = main.sim.sands.rig(drawing)
	if p == Vector3.INF or r.is_empty(): return
	var at := Vector2(p.x, p.z); var first := route_end == Vector2.INF
	if at.distance_to(Vector2(r.x, r.z) if first else route_end) < (22.0 if first else 15.0): return
	if main.order({do = "drive", who = me, rig = drawing, x = at.x, z = at.y, add = not first}): route_end = at; chosen_rig = drawing; chosen = 0; chosen_field = 0
## Out on the planet there is nothing to build on: the toolbar steps aside until the camera is back at a city.
func wide(on: bool) -> void: aside = on; _step_aside()
var aside := false; var guest := false; var seen_pace := -1 # guest: this is a friend's city
func _step_aside() -> void:
	if foot: foot.visible = not aside
	if marks: marks.visible = not aside
	if notes: notes.visible = true
func _unhandled_input(e: InputEvent) -> void:
	if main.busy(): return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER] and main.cargo: main.cargo.toggle(); get_viewport().set_input_as_handled(); return
	if aside and not (e is InputEventKey and e.keycode == KEY_SPACE): return
	if e is InputEventKey and e.pressed and not e.echo and not e.is_command_or_control_pressed():
		for t in tools(): if t[2] == e.keycode: hold(t[0]); get_viewport().set_input_as_handled(); return
		if e.keycode == KEY_M: milestones(); get_viewport().set_input_as_handled()
		if e.keycode == KEY_Z: call_back(0); get_viewport().set_input_as_handled()
		if e.keycode == KEY_L: _still_key(); get_viewport().set_input_as_handled()
		if e.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9] and not e.shift_pressed: choose_rig(e.keycode - KEY_1); get_viewport().set_input_as_handled()
		if e.keycode == KEY_J: look_at_trouble(); get_viewport().set_input_as_handled()
		if e.keycode == KEY_SPACE: pace(1 if main.sim.speed == 0 else 0); get_viewport().set_input_as_handled()
	elif (tool in DESERT or tool == "gather") and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: pressed = e.position
		elif pressed != NOWHERE and tool == "gather": pressed = NOWHERE; _gather_click(e.position)
		elif pressed != NOWHERE: pressed = NOWHERE; _desert_click(e.position) # the press began on the map too, not on a button that has gone since
		get_viewport().set_input_as_handled()
	elif tool != "" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var c := pick_at(e.position)
		if e.pressed: from = c
		elif from.x >= 0: if c.x >= 0: main.order(command(from, c))
		if not e.pressed: from = Vector2i(-1, -1)
		get_viewport().set_input_as_handled()
	elif tool == "" and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT: # a click, not a drag, asks about a building
		if e.pressed:
			pressed = e.position; drawing = rig_at(e.position); route_end = Vector2.INF
			if drawing: get_viewport().set_input_as_handled()
		elif drawing and route_end != Vector2.INF: drawing = 0; pressed = NOWHERE; _paint(); get_viewport().set_input_as_handled() # the route is drawn
		elif pressed.distance_to(e.position) < 6.0 * maxf(k, 1.0): pressed = NOWHERE; drawing = 0; _click(e.position, e.shift_pressed)
		else: drawing = 0
	elif drawing and e is InputEventMouseMotion and e.button_mask == MOUSE_BUTTON_MASK_LEFT: _draw_route(e.position); get_viewport().set_input_as_handled()
	elif tool != "" and e is InputEventMouseMotion and e.button_mask == MOUSE_BUTTON_MASK_LEFT: get_viewport().set_input_as_handled()
