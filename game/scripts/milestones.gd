class_name Milestones extends Control
## The panel that shows how far the city has come, what the next stage asks for and what it brings. It opens by itself when a stage is reached.
var bar: Builder; var how := ""; var due := 0.0; var rows := [] # how: "" closed, "look", "reached", "older"
func _init(b: Builder) -> void: bar = b; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false
static func parts(s: Sim) -> Array: # what the next stage asks for: [words, how much there is, how much it takes]
	if s.stage >= s.steps().size() - 1: return []
	var n: Dictionary = s.steps()[s.stage + 1]; if s is Refuge: return [["People", s.people, n.people], [Refuge.called(n.piece), int(s.built_any(n.piece)), 1]]
	return [["People", s.people, n.people], ["Spice brought home", floori(s.sands.hauled), n.spice], [Sim.NAMES[n.piece].capitalize(), int(s.built_any(n.piece)), 1]]
static func share(s: Sim) -> float: # 0 to 1 on the way to the next stage
	var p := parts(s); return 1.0 if p.is_empty() else p.reduce(func(q, r): return q + clampf(float(r[1]) / r[2], 0.0, 1.0), 0.0) / p.size()
func shut() -> void: how = ""; visible = false; bar.main.sim.ranked = false
func open(what: String, fit := 1.0) -> void: # fit: smaller, when a large interface would not fit the screen
	var full := bar.k; bar.k *= fit
	how = what; visible = true; rows.clear(); for c in get_children(): remove_child(c); c.queue_free()
	var s: Sim = bar.main.sim; var k := bar.k; var here: Dictionary = s.rank(); var end := s.stage >= s.steps().size() - 1; var den := s is Refuge; var many := s.steps().size(); var an := "n" if here.name[0] in "AO" else ""
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); mid.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(mid)
	var p := Slab.new(k, Vector4(58, 34, 58, 30), 26.0).with("groove", 9.0); p.mouse_filter = Control.MOUSE_FILTER_STOP; mid.add_child(p); if what == "reached": p.light(3, Ui.SPICE)
	var v := VBoxContainer.new(); bar._gap(v, 14); v.custom_minimum_size.x = 1120 * k; p.add_child(v)
	var over := bar._label({look = "Your refuge is a%s" % an if den else "Your city is a%s" % an, reached = "Milestone reached. Your refuge is now a%s" % an if den else "Milestone reached. Your city is now a%s" % an, older = "Cities now grow in stages. From what you have built, yours is a%s" % an}[what], 17, Ui.DIM); over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(over)
	var name_ := bar._head(here.name, 50, Ui.GLOW, 0.42); name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(name_)
	frieze = TextureRect.new(); frieze.texture = Ui.picture("frieze"); frieze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; frieze.custom_minimum_size = Vector2(1120, 1120 * 0.18) * k; frieze.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; frieze.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/frieze.gdshader"); frieze.material = m; v.add_child(frieze)
	lit = s.stage / float(many) if what == "reached" else _goal(s); m.set_shader_parameter("lit", lit)
	var strip := HBoxContainer.new(); bar._gap(strip, 0); v.add_child(strip)
	for i in many: var l := bar._head(s.steps()[i].name, 14, Ui.SPICE if i == s.stage else Color(Ui.SAND, 0.8) if i < s.stage else Color(Ui.SAND, 0.42), 0.16); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; l.custom_minimum_size.x = 1120.0 / many * k; strip.add_child(l)
	v.add_child(bar._slots(8))
	if what == "reached" and not den:
		var gift := bar._label("+%s money from the offworld buyers" % Builder._big(here.gift), 19, Ui.SPICE, 500); gift.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(gift)
	var two := HBoxContainer.new(); bar._gap(two, 56); v.add_child(two)
	if what == "reached": _list(two, "New in your refuge" if den else "New in your city", here.news + (["More land to build on"] if not end and not den else []), true)
	if end and den: two.add_child(bar._label("There is no higher stage. Nobody in the north knows how many of you there are.", 19, Ui.SAND))
	elif end: two.add_child(bar._label("There is no higher stage for your city. From the Citadel you can send\npeople into the deep desert, to found a hidden refuge.", 19, Ui.SAND))
	else:
		var n: Dictionary = s.steps()[s.stage + 1]; var q := VBoxContainer.new(); bar._gap(q, 11); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; two.add_child(q); q.add_child(bar._head("Next: %s" % n.name, 17, Ui.SAND, 0.16))
		for r in parts(s):
			var w := VBoxContainer.new(); bar._gap(w, 4); q.add_child(w); var h := HBoxContainer.new(); w.add_child(h); var a := bar._label(r[0], 18, Ui.SAND); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); var c := bar._label("", 18, Ui.SAND, 500); h.add_child(c); rows.append([bar._track(w, 0.0, 6), c])
		if what != "reached": _list(two, "It brings", n.news + ([] if den else ["More land, and %s money" % Builder._big(n.gift)]), false)
	if den and (s.taught > 0 or s.bond != 0.0): _folk(v, s, k)
	var foot := HBoxContainer.new(); foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot); var go := bar._small("Carry on" if what != "look" else "Close  (M)", shut, true); foot.add_child(go); _read(); bar.k = full
	var room := bar.get_viewport().get_visible_rect().size - Vector2(60, 290) * bar.k; var need := p.get_combined_minimum_size(); var part := minf(room.x / need.x, room.y / need.y); if part < 1.0 and fit == 1.0: open(what, part)
## How the desert people see this refuge, under its own milestones.
func _folk(v: Control, s: Refuge, k: float) -> void:
	v.add_child(bar._slots(8)); var n := Folk.level(s); var h := HBoxContainer.new(); bar._gap(h, 24); v.add_child(h); var a := bar._head("The desert people", 17, Ui.SAND, 0.16); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a)
	for i in range(1, Folk.LEVELS.size()): h.add_child(bar._label(Folk.LEVELS[i].name, 17, Ui.SPICE if i == n else Color(Ui.SAND, 0.8) if i < n else Color(Ui.SAND, 0.42), 500))
	bar._track(v, Folk.share(s), 6); var t := bar._label(bar._trust(), 17, Ui.RED if n < 0 else Color(Ui.SAND, 0.80)); t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t.custom_minimum_size.x = 1100 * k; v.add_child(t)
var frieze: TextureRect; var lit := 0.0
## How far along the carving the light has come: six stages, side by side.
static func _goal(s: Sim) -> float: return 1.0 if s.stage >= s.steps().size() - 1 else (s.stage + 1 + share(s)) / s.steps().size()
func _list(v: Control, head: String, all: Array, bright: bool) -> void:
	var q := VBoxContainer.new(); bar._gap(q, 7); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; v.add_child(q); q.add_child(bar._head(head, 17, Ui.SAND, 0.16))
	for t in all: var l := bar._label(t, 18, Ui.SAND if bright else Color(Ui.SAND, 0.80)); q.add_child(l)
func _read() -> void:
	var p := parts(bar.main.sim)
	for i in mini(rows.size(), p.size()):
		var r: Array = p[i]; rows[i][0].anchor_right = clampf(float(r[1]) / r[2], 0.0, 1.0); rows[i][1].text = ("Built" if r[1] else "Not built yet") if r[2] == 1 else "%s of %s" % [Builder._big(r[1]), Builder._big(r[2])]; rows[i][1].add_theme_color_override("font_color", Ui.SPICE if r[1] >= r[2] else Ui.SAND)
func _process(dt: float) -> void:
	if not visible: return
	due -= dt; if due <= 0.0: due = 0.3; _read()
	var goal := _goal(bar.main.sim); if absf(goal - lit) > 0.0005: lit = move_toward(lit, goal, dt * (0.03 + 0.5 * absf(goal - lit))); frieze.material.set_shader_parameter("lit", lit) # sunlight moves along the carving
