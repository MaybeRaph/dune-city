class_name Together extends Ui
## Playing with friends, from the start menu: open a world, carry one on, or join a friend's. A new player also picks the land their camp will stand on.
const WIDE := 860.0
var main: Node; var page := "door"; var link: Link; var said := ""; var words: Label; var found := {}; var ear: PacketPeerUDP; var minutes := 15.0; var clock := 0.0; var typed := ""; var called := ""; var key := ""; var open_to := 0; var next := {}; var place := -1; var panel: Slab; var opened := false
func _init(m: Node) -> void: main = m; layer = 10; visible = false
func _ready() -> void: _me(); get_viewport().size_changed.connect(func() -> void: if visible: show_page(page))
## Who this player is: a name, and a secret that only the host ever sees, which brings them back to their own city.
func _me() -> void:
	var c := ConfigFile.new(); var file: String = main.profile; c.load(file); key = c.get_value("me", "key", ""); called = c.get_value("me", "name", "")
	if key.length() < 16: key = Crypto.new().generate_random_bytes(16).hex_encode(); c.set_value("me", "key", key); c.save(file)
func _keep_name(t: String) -> void: called = Link.neat(t); var c := ConfigFile.new(); c.load(main.profile); c.set_value("me", "key", key); c.set_value("me", "name", called); c.save(main.profile)
func open() -> void: said = ""; page = "door"; show_page("door"); visible = true; _listen(true)
func shut() -> void:
	visible = false; _listen(false); if link and link.realm != main.realm: link.close(); link = null
func notice(why: String) -> void: open(); said = why; show_page("door")
## Games on the same network call out once a second.
func _listen(on: bool) -> void:
	if ear: ear.close(); ear = null
	found.clear(); if on and not main.off: ear = PacketPeerUDP.new(); if ear.bind(Link.SHOUT) != OK: ear = null
func _process(dt: float) -> void:
	if not visible: return
	clock += dt; if link and link.realm != main.realm: link.poll(dt)
	if ear == null: return
	var was := str(found.keys())
	while ear.get_available_packet_count() > 0:
		var b := ear.get_packet(); var ip := ear.get_packet_ip(); var v: Variant = bytes_to_var(b) if b.size() < 500 and b.size() > 8 else null
		if v is Dictionary and v.get("game", "") == "dune-city" and v.get("port") is int and v.get("name") is String: found["%s:%d" % [ip, v.port]] = {name = Link.neat(v.name), here = int(v.get("here", 1)), day = int(v.get("day", 1)), at = clock, ip = ip, port = v.port, ok = v.get("proto") == Link.PROTO and v.get("version") == Link.version()}
	for f in found.keys(): if clock - found[f].at > 4.0: found.erase(f)
	if str(found.keys()) != was and page == "join": show_page("join")
func _input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); _back()
func _back() -> void:
	if page == "door": shut()
	elif page in ["wait", "land"] and link: link.close(); link = null; said = ""; show_page("join")
	else: said = ""; show_page("door")

# ---- the pages ----
func show_page(p: String) -> void:
	page = p; for c in get_children(): remove_child(c); c.queue_free()
	var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1300.0) * grow, minf(size.y / 860.0, size.x / 1180.0))); var gone: float = main.title.pylon.position.x + main.title.pylon.size.x + 20.0 # beside the pylon, not over it
	if (size.x - gone) / 1010.0 < k * 0.72: gone = 0.0 # too narrow a window for that
	k = minf(k, (size.x - gone) / 1010.0)
	var shade := ColorRect.new(); shade.color = Color(0.03, 0.02, 0.015, 0.45); shade.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(shade)
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.offset_left = gone; add_child(mid); panel = Slab.new(k, Vector4(60, 38, 60, 34), 22.0).with("groove", 9.0); panel.mouse_filter = Control.MOUSE_FILTER_STOP; mid.add_child(panel)
	var v := VBoxContainer.new(); _gap(v, 15); v.custom_minimum_size.x = WIDE * k; panel.add_child(v)
	var head := _head({door = "Play together", host = "Open your world", join = "Join a friend", wait = "One moment", land = "Choose your land"}[p], 32, GLOW, 0.36); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(head); v.add_child(_slots(9)); words = _text("", 17, DIM)
	match p:
		"door": _door(v)
		"host": _host(v)
		"join": _join(v)
		"wait": words.text = said; v.add_child(words)
		"land": _land(v)
	if p in ["door", "host", "join"] and said != "": words.text = said; words.add_theme_color_override("font_color", SPICE); v.add_child(words)
	v.add_child(_line()); var foot := HBoxContainer.new(); foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot); _add(foot, "Back" if p != "wait" else "Cancel", _back)
func _text(t: String, size: float, col: Color) -> Label: var l := _label(t, size, col); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = WIDE * k; return l
func _add(at: Control, t: String, act: Callable, lit := false) -> Button: var b := _button(t, 19, func() -> void: act.call_deferred()); _dress(b, lit, Vector2(20, 9), true); at.add_child(b); return b
func _field(at: Control, name_: String, t: String, hint: String, long: int, wide: float) -> LineEdit:
	var h := HBoxContainer.new(); _gap(h, 16); at.add_child(h); var l := _label(name_, 20, SAND); l.custom_minimum_size.x = 170 * k; h.add_child(l)
	var e := LineEdit.new(); e.text = t; e.placeholder_text = hint; e.max_length = long; e.custom_minimum_size.x = wide * k; e.add_theme_font_override("font", _font(500, 0)); e.add_theme_font_size_override("font_size", roundi(20 * k)); e.add_theme_color_override("font_color", GLOW); e.add_theme_color_override("font_placeholder_color", Color(SAND, 0.35)); e.add_theme_color_override("caret_color", SPICE); e.add_theme_color_override("selection_color", Color(SPICE, 0.4))
	for n in ["normal", "focus"]: e.add_theme_stylebox_override(n, Niche.new(Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.35), Color(SPICE, 0.9) if n == "focus" else Color(SAND, 0.35), k, Vector2(14, 9)))
	h.add_child(e); return e
func _named() -> bool:
	if called != "": return true
	said = "First type your name, so your friends know who you are."; show_page(page); return false
func _door(v: Control) -> void:
	v.add_child(_text("Up to four players share the planet. Everyone builds a city of their own, and freighters carry spice, water and money between them. Your own city stays as it is, for when you play alone.", 18, SAND))
	var e := _field(v, "Your name", called, "Type your name", 18, 420); e.text_changed.connect(_keep_name)
	var two := HBoxContainer.new(); _gap(two, 14); v.add_child(two); _add(two, "Open a new world", func() -> void: if _named(): next = {}; minutes = 15.0; said = ""; show_page("host"), true); _add(two, "Join a friend", func() -> void: if _named(): said = ""; show_page("join"), true)
	var old: Array = main.worlds(); if not old.is_empty(): v.add_child(_head("Carry on", 16, SAND, 0.2))
	for w in old: _add(v, "%s, day %d%s" % [w.name, w.day, ", with " + ", ".join(w.players.slice(1)) if w.players.size() > 1 else ""], func() -> void: if _named(): next = w; minutes = w.long; said = ""; show_page("host")).alignment = HORIZONTAL_ALIGNMENT_LEFT
func _host(v: Control) -> void:
	v.add_child(_text("Your computer runs the world and keeps it. The others can play while you are here, and everyone finds their city as they left it next time.", 18, SAND)); var h := HBoxContainer.new(); _gap(h, 8); v.add_child(h); var l := _label("Who can join", 20, SAND); l.custom_minimum_size.x = 170 * k; h.add_child(l)
	for i in 2: var b := _button(["Friends on my network", "Friends on the internet"][i], 19, func() -> void: open_to = i; show_page.call_deferred("host")); h.add_child(b); _dress(b, open_to == i)
	v.add_child(_text(["Friends in the same home see your world in their list by themselves.", "Your router is asked to let friends in while you play. You get a code to send them. The code holds your internet address, so give it only to people you trust."][open_to], 17, DIM))
	var d := HBoxContainer.new(); _gap(d, 16); v.add_child(d); var dl := _label("Day length", 20, SAND); dl.custom_minimum_size.x = 170 * k; d.add_child(dl); var say := _label("%d min" % roundi(minutes), 19, GLOW, 500); say.custom_minimum_size.x = 70 * k; d.add_child(_slide(380, 13, roundi(minutes) - 8, func(i: int) -> void: minutes = i + 8.0; say.text = "%d min" % (i + 8))); d.add_child(say); d.add_child(_label("from sunrise to sunrise", 17, DIM))
	if next.is_empty(): _lands(v)
	var go := HBoxContainer.new(); go.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(go); var b := _add(go, "Open the world", _start, true); b.disabled = next.is_empty() and place < 0; b.modulate.a = 0.45 if b.disabled else 1.0
func _join(v: Control) -> void:
	v.add_child(_head("On your network", 16, SAND, 0.2)); if found.is_empty(): v.add_child(_text("No open world seen yet. Your friend has to open theirs first.", 17, DIM))
	for f in found: var g: Dictionary = found[f]; _add(v, "%s's world, day %d, %d of %d players" % [g.name, g.day, g.here, Planet.PLAYERS] if g.ok else "%s's world needs another version of the game" % g.name, _reach.bind(g.ip, g.port), true).disabled = not g.ok
	v.add_child(_head("Over the internet", 16, SAND, 0.2)); var e := _field(v, "Code", typed, "ABCDE-FGHJK", 40, 340); e.text_changed.connect(func(t: String) -> void: typed = t); e.text_submitted.connect(func(_t: String) -> void: _by_code.call_deferred()); _add(e.get_parent(), "Join", _by_code, true)
func _by_code() -> void:
	var a := Link.address(typed); if a.is_empty(): said = "That code isn't right. It has ten letters and numbers. Ask your friend to send it again."; show_page("join"); return
	_reach(a[0], a[1])
func _reach(ip: String, port: int) -> void:
	said = "Looking for your friend's world…"; link = Link.joining(ip, port, called, key); if link == null: said = "This computer could not open a connection."; show_page("join"); return
	link.ended.connect(func(why: String) -> void: link = null; said = why; show_page("join")); link.welcomed.connect(_welcomed); show_page("wait")
func _welcomed(has: bool) -> void:
	if has: _go()
	else: place = -1; show_page("land")
func _land(v: Control) -> void:
	v.add_child(_text("Every land is good at something and short of something else. That is what the freighters are for.", 18, SAND)); _lands(v); var go := HBoxContainer.new(); go.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(go)
	var b := _add(go, "Land here", _claim, true); b.disabled = place < 0; b.modulate.a = 0.45 if b.disabled else 1.0
## The four lands, with what each is good at.
func _lands(v: Control) -> void:
	var r: Planet = link.realm.rules if link and link.realm else Planet.new(); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", roundi(12 * k)); g.add_theme_constant_override("v_separation", roundi(12 * k)); v.add_child(g)
	for j in Planet.SITES.size():
		if Planet.deep(j): continue # nobody can start there
		var s: Dictionary = Planet.SITES[j]; var who: int = r.cities[j].who; var b := _button("", 18, func() -> void: place = j; show_page.call_deferred(page)); b.custom_minimum_size = Vector2((WIDE - 12) / 2, 128) * k; _dress(b, place == j, Vector2(16, 10), true); g.add_child(b); b.disabled = who >= 0; b.modulate.a = 0.5 if who >= 0 else 1.0
		var q := VBoxContainer.new(); _gap(q, 5); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.set_anchors_preset(Control.PRESET_FULL_RECT); q.offset_left = 18 * k; q.offset_right = -18 * k; q.offset_top = 11 * k; b.add_child(q); q.add_child(_head(s.land, 17, GLOW if place == j else SAND, 0.16))
		var t := _label("%s's city stands here." % r.players[who].name if who >= 0 else s.about, 15, DIM); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; q.add_child(t); var h := HBoxContainer.new(); _gap(h, 18); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; q.add_child(h)
		for w in [["water", s.air, 1.6], ["spice", s.spice, 1.5], ["money", s.work, 1.35]]:
			var c := HBoxContainer.new(); _gap(c, 6); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(c); c.add_child(_glyph("spiceworks" if w[0] == "spice" else w[0], 20, SAND)); var bar := MarginContainer.new(); bar.custom_minimum_size.x = 74 * k; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bar.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(bar); _track(bar, clampf(w[1] / w[2], 0.0, 1.0), 5, SPICE if w[1] >= 1.0 else Color(SAND, 0.6))
## The host opens the doors.
func _start() -> void:
	var r: Realm; var keys := [key]
	if next.is_empty(): r = Realm.world(called, "%s's world" % called); r.sky = 0.30; main.world_file = "%s/%d.world" % [main.worlds_dir, int(Time.get_unix_time_from_system())]
	else: var d: Dictionary = main.read(next.file); r = Realm.world(called, d.name); r.rules.restore(d.rules); r.rules.players[0].name = called; r.kept = d.cities; r.pace = maxi(d.pace, 1); r.sky = d.get("sky", 0.4); keys = d.keys; main.world_file = next.file; for j in r.kept: r.sums[j] = Realm.of_save(r.kept[j])
	link = Link.hosting(r, keys, main.args.has("loop"), int(main.args.get("port", str(Link.PORT)))); if link == null: said = "This computer could not open the game to others. Is it already open in another window?"; show_page("host"); return
	r.long = minutes; if next.is_empty(): r.rules.claim(place, 0, "%s's city" % called)
	if open_to == 1: link.door.connect(func(c: String, why: String) -> void: r.tell("Friends can join with this code: %s" % c if c != "" else why, 0 if c != "" else 1, [["Copy it", func() -> void: DisplayServer.clipboard_set(c)]] if c != "" else [], 60.0)); link.open_door()
	_go()
func _claim() -> void:
	if place < 0 or link == null or link.realm == null: return
	var r := link.realm; said = "Your camp is landing…"; show_page("wait"); r.link.tell({do = "claim", j = place, name = "%s's city" % called})
	for i in 300: # until the host says so
		await get_tree().process_frame
		if link == null or link.realm != r: return
		if r.home() >= 0: _go(); return
		if r.rules.cities[place].who >= 0: said = ""; place = -1; show_page("land"); return
	show_page("land")
func _go() -> void:
	var l := link; link = null; visible = false; _listen(false); for c in l.ended.get_connections(): l.ended.disconnect(c.callable)
	l.ended.connect(func(why: String) -> void: main.leave_world(why)); main.enter(l.realm)
