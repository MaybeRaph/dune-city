class_name Title extends Ui
## The start menu: a pylon of dark stone standing in front of the player's own city at low sun. The city waits meanwhile; only its people and the wind go on.
var main: Node; var on := false; var items: Array[Button] = []; var row := 0; var sure := false; var clock := 0.0; var dark: ColorRect; var glow: TextureRect; var light := "day"; var pylon: Slab; var leaving := false; var company: Together
func _init(m: Node) -> void: main = m; layer = 9
func _ready() -> void: visible = false; _build(); get_viewport().size_changed.connect(_build)
func _build() -> void:
	for c in get_children(): remove_child(c); c.queue_free()
	items.clear(); var size := get_viewport().get_visible_rect().size; k = maxf(0.2, minf(minf(size.y / 1080.0, size.x / 1100.0) * grow, size.y / 800.0))
	var wash := TextureRect.new(); var g := Gradient.new(); g.colors = PackedColorArray([Color(0.02, 0.012, 0.008, 0.62), Color(0.02, 0.012, 0.008, 0.0)]); var gt := GradientTexture2D.new(); gt.gradient = g; gt.width = 256; gt.height = 4; wash.texture = gt; wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; wash.size = Vector2(1100 * k, size.y); wash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(wash)
	pylon = Slab.new(k, Vector4(64, 0, 64, 0), 30.0).with("groove", 11.0).with("solid", 0.985).light(2, Color(1.0, 0.66, 0.34, 0.55)); pylon.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(pylon); pylon.position = Vector2(minf(120.0 * k, size.x * 0.06), -40 * k); pylon.size = Vector2(470 * k, size.y + 80 * k)
	var v := VBoxContainer.new(); v.alignment = BoxContainer.ALIGNMENT_CENTER; _gap(v, 10); pylon.add_child(v)
	var disc := Control.new(); disc.custom_minimum_size = Vector2(300, 300) * k; disc.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(disc)
	glow = TextureRect.new(); var h := Gradient.new(); h.colors = PackedColorArray([Color(1.0, 0.72, 0.36, 0.95), Color(0.95, 0.45, 0.14, 0.45), Color(0.9, 0.35, 0.1, 0.0)]); h.offsets = PackedFloat32Array([0.0, 0.45, 1.0]); var ht := GradientTexture2D.new(); ht.gradient = h; ht.fill = GradientTexture2D.FILL_RADIAL; ht.fill_from = Vector2(0.5, 0.5); ht.fill_to = Vector2(1.0, 0.5); ht.width = 256; ht.height = 256; glow.texture = ht; glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; glow.set_anchors_preset(Control.PRESET_CENTER); disc.add_child(glow); _middle(glow, 230)
	var e := TextureRect.new(); e.texture = picture("emblem"); e.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; e.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; e.mouse_filter = Control.MOUSE_FILTER_IGNORE; disc.add_child(e); _middle(e, 300)
	var air := Control.new(); air.custom_minimum_size.y = 34 * k; v.add_child(air); v.add_child(_slots(12)); var air2 := Control.new(); air2.custom_minimum_size.y = 22 * k; v.add_child(air2)
	var old: bool = main.saved; var s: Sim = main.sim
	for q in ([["Continue", go_on]] if old else []) + [["New city", fresh if old else go_on], ["Play together", func() -> void: company.open()], ["Settings", func() -> void: main.opt.open(true, true)], ["Quit", func() -> void: main.opt.quit_asked.emit()]]:
		var b := _button(q[0].to_upper(), 21, q[1]); b.add_theme_font_override("font", _cut(21, 0.34)); var i := items.size(); b.mouse_entered.connect(func() -> void: if row != i: row = i; _paint()); v.add_child(b); items.append(b)
		if q[0] == "Continue": var l := _label("%s, day %d, %s people" % [s.rank().name, s.day(), Builder._big(s.people)], 16, DIM); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(l); var gap := Control.new(); gap.custom_minimum_size.y = 8 * k; v.add_child(gap)
	var ver := _label("Version " + Link.version(), 14, Color(DIM, 0.6)); ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; var room := Control.new(); room.custom_minimum_size.y = 6 * k; v.add_child(room); v.add_child(ver)
	dark = ColorRect.new(); dark.color = Color(0.02, 0.012, 0.008, 0.0); dark.set_anchors_preset(Control.PRESET_FULL_RECT); dark.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(dark); row = mini(row, items.size() - 1); _paint()
func _middle(c: Control, wide: float) -> void: c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.set_anchors_preset(Control.PRESET_CENTER); c.offset_left = -wide / 2 * k; c.offset_right = wide / 2 * k; c.offset_top = -wide / 2 * k; c.offset_bottom = wide / 2 * k
func _paint() -> void: for i in items.size(): _dress(items[i], i == row, Vector2(16, 11))
## Shows the menu. The light and the camera the player had come back when they carry on.
func open(at_once := false) -> void:
	if on: return
	if main.globe: main.globe.home()
	row = 0; sure = false; leaving = false; on = true; light = main.held; main.bar.put_down()
	if at_once: _show_up()
	else: visible = true; pylon.visible = false; _fade(_show_up)
func _show_up() -> void:
	main.bar.visible = false; main.hud_show(); visible = true; clock = 0.0; main.still_air(); main.apply_preset("low")
	_build(); pose(0.0, true)
func go_on() -> void:
	if not leaving: leaving = true; _fade(_leave)
func _leave() -> void:
	on = false; pylon.visible = false; get_child(0).visible = false
	if light == "": main.let_sky()
	else: main.apply_preset(light)
	main.bar.visible = true; main.hud_show(); main.arrive()
## To a shared world and back: dark while the land is read, then the city.
func leave_dark() -> void: leaving = true; create_tween().tween_property(dark, "color:a", 1.0, 0.45)
func into() -> void:
	dark.color.a = 1.0; _leave(); var u := create_tween(); u.tween_interval(0.25); u.tween_property(dark, "color:a", 0.0, 0.9); u.tween_callback(func() -> void: if not on: visible = false)
## Starting over throws the saved city away, so it takes a second press.
func fresh() -> void:
	if leaving: return
	if sure: leaving = true; light = ""; _fade(func() -> void: _leave(); main.fresh_city(); main.arrive())
	else: sure = true; var b: Button = items[1]; b.text = "LOSE YOUR CITY?"
func _fade(then: Callable) -> void:
	var t := create_tween(); t.tween_property(dark, "color:a", 1.0, 0.45); t.tween_callback(then); t.tween_callback(func() -> void: dark.color.a = 1.0; var u := create_tween(); u.tween_interval(0.15); u.tween_property(dark, "color:a", 0.0, 0.9); u.tween_callback(func() -> void: if not on: visible = false))
## A slow drift past the city, seen low over the sand with the sun ahead.
func pose(dt: float, jump := false) -> void:
	clock += dt; var a: float = main.VIEW_YAW + 0.10 * sin(clock * 0.035); var wide: float = 420.0; main.yaw = a; main.pitch = 0.17; main.dist = wide
	var c: Vector3 = main.heart(); var side := Vector3(cos(a), 0, -sin(a)); main.focus = Vector3(c.x, main.focus.y, c.z) - side * 40.0 # the city stands right of the pylon
	if jump: main.snap = true
	main._orbit(); main.snap = false; glow.modulate.a = 0.80 + 0.20 * sin(clock * 0.9)
func _input(e: InputEvent) -> void:
	if not on or main.opt.visible or company.visible or leaving or not (e is InputEventKey and e.pressed): return
	match e.keycode:
		KEY_UP, KEY_W: row = posmod(row - 1, items.size()); _paint()
		KEY_DOWN, KEY_S: row = posmod(row + 1, items.size()); _paint()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if not e.echo: items[row].pressed.emit()
		_: return
	get_viewport().set_input_as_handled()
