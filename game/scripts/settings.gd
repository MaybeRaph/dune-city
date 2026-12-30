class_name Settings extends Ui
## The settings menu (Esc). Every choice applies at once, with the city still visible behind it, and is kept in user://settings.cfg.
## Mouse: click a choice. Keyboard: up and down to pick a row, left and right to change it.
signal changed
signal quit_asked
signal window_asked(full: bool) # only when the player picks a Display choice
signal new_city
signal title_asked
const FILE := "user://settings.cfg"
## key, name, choices, values, default, one line of help per choice
const ROWS := [
	["window", "Display", ["Fullscreen", "Window"], [true, false], 1, ["Fills the screen.", "Runs in a window."]],
	["res", "Resolution", ["Auto", "2160p", "1620p", "1440p", "1080p"], [0, 2160, 1620, 1440, 1080], 0, ["As sharp as your Mac can hold. Eases off when it gets hot, then recovers.", "Full 4K. The heaviest choice.", "Three quarters of 4K. What Auto starts from.", "Softer, and cooler.", "The softest and the coolest."]],
	["fps", "FPS cap", ["30", "60", "120", "144", "240", "Unlimited"], [30, 60, 120, 144, 240, 0], 5, ["The coolest and quietest.", "Smooth and steady. Best for long sessions.", "Smoother, but runs hotter.", "Matches a 144 Hz screen. Runs hot.", "More than most screens can show. Runs hot.", "As fast as the Mac allows. Runs the hottest."]],
	["look", "Graphics", ["Standard", "Ultra"], [false, true], 0, ["Made to run smoothly on a small laptop.", "Traced light and shade, beams in the dust, and city lights you can see from any distance. Needs a strong graphics card."]],
	["grain", "Film grain", ["Off", "Light", "Film"], [0.0, 0.5, 1.0], 2, ["A clean picture.", "Half strength, close to Part Two.", "Measured from the films."]],
	["counter", "FPS counter", ["Off", "On"], [false, true], 1, ["Hides the numbers in the corner.", "Shows frame rate and 3D sharpness."]],
	["size", "Interface size", ["80%", "90%", "100%", "115%", "130%"], [0.8, 0.9, 1.0, 1.15, 1.3], 2, ["The smallest bars and text.", "A little smaller.", "The size it was drawn for.", "A little larger.", "The largest. Long bars stop growing where the screen ends."]],
	["day", "Day length", ["8 min", "9 min", "10 min", "11 min", "12 min", "13 min", "14 min", "15 min", "16 min", "17 min", "18 min", "19 min", "20 min"], [8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0], 7, ["Real minutes from one sunrise to the next, in your own city. The city works at the same pace either way."]],
	["pace", "When danger comes", ["Slow down", "Keep the speed"], [false, true], 0, ["A worm, a storm or a milestone brings the game back to normal speed, so there is time to act.", "The game stays as fast as you set it, whatever happens. At eight times the speed a worm is there in seconds."]],
	["loud", "Volume", ["0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], 8, ["Everything together."]],
	["air", "Surroundings", ["0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], 10, ["Wind, sand, storms, and the city itself."]],
	["works", "Effects", ["0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], 10, ["Machines, building, people, and the worm."]],
	["menus", "Menus", ["0%", "10%", "20%", "30%", "40%", "50%", "60%", "70%", "80%", "90%", "100%"], [0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], 10, ["Buttons, messages and warnings."]],
]
const SLIDES := ["day", "loud", "air", "works", "menus"] # rows with a slider instead of buttons
const BESIDE := ["air", "menus"] # and those that share a line with the row before
var pick := {}; var row := 0; var panel: Slab; var help: Label; var cells := {}; var names := {}; var shade: ColorRect; var file := FILE

func _init(from := FILE) -> void:
	file = from; layer = 10
	for r in ROWS: pick[r[0]] = r[4]
	var c := ConfigFile.new()
	if c.load(file) == OK:
		for r in ROWS: # stored by name, so new choices can be added later without mixing up old files
			var i: int = r[2].find(str(c.get_value("settings", r[0], ""))); if i >= 0: pick[r[0]] = i
func value(key: String) -> Variant:
	for r in ROWS: if r[0] == key: return r[3][pick[key]]
	return null
func save() -> void:
	var c := ConfigFile.new(); for r in ROWS: c.set_value("settings", r[0], r[2][pick[r[0]]])
	c.save(file)

func _ready() -> void: visible = false; _build(); get_viewport().size_changed.connect(_build)
func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	cells.clear(); names.clear(); var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1100.0) * grow, minf(size.y / 1060.0, size.x / 1000.0)))
	shade = ColorRect.new(); shade.color = Color(0.03, 0.02, 0.015, 0.22); shade.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(shade)
	var mid := CenterContainer.new(); mid.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(mid)
	panel = Slab.new(k, Vector4(64, 38, 64, 34), 22.0).with("groove", 9.0); panel.mouse_filter = Control.MOUSE_FILTER_STOP; mid.add_child(panel)
	var v := VBoxContainer.new(); _gap(v, 10); panel.add_child(v)
	var name_ := _head("Settings", 32, GLOW, 0.42); name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(name_); v.add_child(_slots(9))
	var line: HBoxContainer; sliders.clear()
	for i in ROWS.size():
		var r: Array = ROWS[i]; var h: HBoxContainer = line if r[0] in BESIDE else HBoxContainer.new(); line = h; if not r[0] in BESIDE: _gap(h, 4); v.add_child(h)
		var n := _label(r[1], 20, SAND); n.custom_minimum_size.x = 190 * k; n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(n); names[r[0]] = n; cells[r[0]] = []
		if r[0] in SLIDES: # a slider. How long a day is the host sets in a shared world, when it is opened
			if r[0] == "day": h.visible = not together
			if r[0] in BESIDE: n.custom_minimum_size.x = 130 * k
			var say := _label(r[2][pick[r[0]]], 19, GLOW, 500); say.custom_minimum_size.x = 76 * k; var s := _slide(420 if r[0] == "day" else 200, r[2].size(), pick[r[0]], func(j: int) -> void: say.text = r[2][j]; choose(i, j)); s.mouse_entered.connect(func() -> void: help.text = r[5][0]); s.mouse_exited.connect(_paint); h.add_child(s); h.add_child(say); sliders[r[0]] = [s, say]; continue
		for j in r[2].size():
			var b := _button(r[2][j], 19, choose.bind(i, j)); b.mouse_entered.connect(func() -> void: help.text = _say(i, j)); b.mouse_exited.connect(_paint); h.add_child(b); cells[r[0]].append(b)
	help = _label("", 17, DIM); help.custom_minimum_size = Vector2(780 * k, 26 * k); v.add_child(help); v.add_child(_line())
	var keys := GridContainer.new(); keys.columns = 6; keys.add_theme_constant_override("h_separation", roundi(20 * k)); keys.add_theme_constant_override("v_separation", roundi(5 * k)); v.add_child(keys)
	for q in KEYS: var a := _label(q[0], 15, SAND, 500); keys.add_child(a); var b := _label(q[1], 15, DIM); b.custom_minimum_size.x = 120 * k; keys.add_child(b)
	v.add_child(_line()); var foot := HBoxContainer.new(); _gap(foot, 10); foot.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(foot)
	for q in [["Back", func() -> void: open(false)]] if front else [["Resume", func() -> void: open(false)]] + ([] if together else [["New city", _fresh]]) + [["Leave this world" if together else "Main menu", func() -> void: open(false); title_asked.emit()], ["Quit game", func() -> void: quit_asked.emit()]]:
		var b := _button(q[0], 19, q[1]); foot.add_child(b); _dress(b, false, Vector2(20, 8), true); if q[0] == "New city": fresh = b
	_paint()
const KEYS := [["W A S D", "Move"], ["Q  E", "Turn"], ["Wheel", "Zoom"], ["Right drag", "Tilt and turn"], ["Space", "Pause"], ["M", "Milestones"], ["Tab", "The planet"], ["Enter", "Cargo"], ["Shift + 1 to 4", "Hold one light"], ["Shift + 5", "Let the day run"], ["F", "Fullscreen"]]
var front := false # opened from the start menu
var together := false # in a shared world, where nobody can start over
func _paint() -> void:
	for i in ROWS.size():
		var r: Array = ROWS[i]; names[r[0]].add_theme_color_override("font_color", SPICE if i == row else SAND)
		for j in cells[r[0]].size(): _dress(cells[r[0]][j], pick[r[0]] == j)
	help.text = _say(row, pick[ROWS[row][0]])
	for r in ROWS: if sliders.has(r[0]): var s: Array = sliders[r[0]]; s[0].set_meta("at", pick[r[0]]); s[0].queue_redraw(); s[1].text = r[2][pick[r[0]]]
func _say(i: int, j: int) -> String:
	if ROWS[i][0] == "look" and j == 1 and not Rays.can(): return "Beams in the dust, and city lights you can see from any distance. This graphics card can't trace light, so that part stays off."
	return ROWS[i][5][mini(j, ROWS[i][5].size() - 1)]
func choose(i: int, j: int) -> void:
	row = i; pick[ROWS[i][0]] = j; _paint(); save(); changed.emit()
	if ROWS[i][0] == "window": window_asked.emit(ROWS[i][3][j])
var sliders := {}; var fresh: Button; var sure := false
## Starting over throws the city away, so it takes a second press.
func _fresh() -> void:
	if sure: sure = false; new_city.emit(); open(false)
	else: sure = true; fresh.text = "Lose this city and start over?"; _dress(fresh, true, Vector2(20, 8))
func open(on: bool, from_front := false) -> void:
	visible = on; sure = false
	var shared_: bool = in_world.call()
	if on and (front != from_front or together != shared_): front = from_front; together = shared_; _build()
	if not front and not together: fresh.text = "New city"
	if on: _paint()
	else: shut.emit()
signal shut
func set_silently(key: String, v: Variant) -> void: # for changes made outside the menu, such as the F key
	for r in ROWS: if r[0] == key: pick[key] = r[3].find(v)
	_paint(); save()
var in_world := func() -> bool: return false
var hold_back := func() -> bool: return false # true while the start menu is in front, where Esc opens nothing
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed): return
	if e.keycode == KEY_ESCAPE and not e.echo and (visible or not hold_back.call()): open(not visible); get_viewport().set_input_as_handled(); return
	if not visible: return
	var n: int = ROWS[row][2].size()
	match e.keycode:
		KEY_UP, KEY_DOWN:
			row = posmod(row + (1 if e.keycode == KEY_DOWN else -1), ROWS.size()); if together and ROWS[row][0] == "day": row = posmod(row + (1 if e.keycode == KEY_DOWN else -1), ROWS.size())
			_paint()
		KEY_LEFT: choose(row, maxi(pick[ROWS[row][0]] - 1, 0))
		KEY_RIGHT: choose(row, mini(pick[ROWS[row][0]] + 1, n - 1))
		_: return
	get_viewport().set_input_as_handled()
