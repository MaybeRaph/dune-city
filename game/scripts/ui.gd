class_name Ui extends CanvasLayer
## The look every panel shares, after the films' interiors: dark carved stone (Slab), niches lit from inside (Niche), wide thin capitals, one accent (spice orange).
const SAND := Color(0.93, 0.87, 0.78); const DIM := Color(0.93, 0.87, 0.78, 0.68); const SPICE := Color(0.94, 0.62, 0.30); const RED := Color(0.96, 0.30, 0.14); const NIGHT := Color(0.055, 0.045, 0.038, 0.86); const GLOW := Color(1.0, 0.95, 0.86)
const ICONS := ["street", "avenue", "homes", "industry", "trade", "airwell", "greatwell", "cistern", "spiceworks", "scout", "harvest", "thumper", "watchtower", "shiphall", "citadel", "clear", "money", "people", "house", "work", "water", "store", "worm", "pause", "play", "fast", "fastest", "day", "look", "back", "still", "ship", "hearth", "veil", "burrow", "rockhall", "dewsnare", "stillhouse", "deepcistern", "crafthall", "shadenet", "noise", "shelter", "storm", "walk", "cellar", "gather", "spice", "wreck", "hollow", "convoy", "tooth", "suit", "folk", "weavehall", "ride", "tenthall"] # as in art/icons.py
var k := 1.0 # size on this screen, 1 at 1080 lines
static var grow := 1.0 # the player's Interface size
static var seen := {}
static func picture(n: String) -> Texture2D:
	if not seen.has(n): var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/%s.png" % n)); im.generate_mipmaps(); seen[n] = ImageTexture.create_from_image(im)
	return seen[n]
static func icon(n: String) -> Texture2D:
	var key := "icon " + n
	if not seen.has(key): var a := AtlasTexture.new(); var i := ICONS.find(n); a.atlas = picture("icons"); a.region = Rect2(i % 8 * 160, i / 8 * 160, 160, 160); a.filter_clip = true; seen[key] = a
	return seen[key]
## Plain text and numbers. The Mac hands over only the first cut of a family, which for Avenir Next is the bold one, so this is Avenir, made a little heavier where asked.
func _font(weight: int, gap: int) -> Font:
	var f := SystemFont.new(); f.font_names = PackedStringArray(["Avenir", "Helvetica Neue", "Segoe UI", "Noto Sans"]); f.font_weight = weight; var v := FontVariation.new(); v.base_font = f; v.variation_embolden = 0.12 if weight <= 400 else 0.42; v.spacing_glyph = roundi(gap * k); return v
func _label(t: String, size: float, col: Color, weight := 400, gap := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", _font(weight, gap)); l.add_theme_font_size_override("font_size", roundi(size * k)); l.add_theme_color_override("font_color", col); return l
## Cut lettering: round, thin, far apart, always capitals.
func _cut(size: float, wide := 0.24) -> Font:
	var f := SystemFont.new(); f.font_names = PackedStringArray(["Futura", "Jost", "Century Gothic", "Avenir", "Segoe UI"]); f.font_weight = 400; var v := FontVariation.new(); v.base_font = f; v.spacing_glyph = roundi(size * wide * k); return v
func _head(t: String, size: float, col: Color, wide := 0.24) -> Label:
	var l := Label.new(); l.text = t; l.uppercase = true; l.add_theme_font_override("font", _cut(size, wide)); l.add_theme_font_size_override("font_size", roundi(size * k)); l.add_theme_color_override("font_color", col); return l
func _glyph(n: String, size: float, col: Color) -> TextureRect:
	var t := TextureRect.new(); t.texture = icon(n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.custom_minimum_size = Vector2.ONE * size * k; t.modulate = col; t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; t.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.size_flags_vertical = Control.SIZE_SHRINK_CENTER; return t
## Bone on stone; lit from inside when chosen.
func _dress(b: Button, on: bool, pad := Vector2(14, 7), plain := false) -> void:
	var clear := Color(SAND, 0.0); var lit := Niche.new(Color(0.30, 0.14, 0.05, 0.55), Color(0.68, 0.33, 0.10, 0.95), Color(1.0, 0.76, 0.42), k, pad)
	b.add_theme_stylebox_override("normal", lit if on else Niche.new(Color(SAND, 0.05), Color(SAND, 0.11), Color(SAND, 0.34), k, pad) if plain else Niche.new(clear, clear, clear, k, pad)); b.add_theme_stylebox_override("hover", lit if on else Niche.new(Color(SAND, 0.06), Color(SAND, 0.20), Color(SAND, 0.55), k, pad)); b.add_theme_stylebox_override("pressed", Niche.new(Color(0.30, 0.14, 0.05, 0.4), Color(SPICE, 0.6), SPICE, k, pad)); b.add_theme_stylebox_override("disabled", Niche.new(clear, Color(SAND, 0.05), Color(SAND, 0.15), k, pad))
	var col := GLOW if on else Color(SAND, 0.84)
	for c in ["font_color", "icon_normal_color"]: b.add_theme_color_override(c, col)
	for c in ["font_hover_color", "font_pressed_color", "icon_hover_color", "icon_pressed_color"]: b.add_theme_color_override(c, GLOW)
func _button(t: String, size: float, act: Callable) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", _font(500, 0)); b.add_theme_font_size_override("font_size", roundi(size * k)); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; b.pressed.connect(act); b.pressed.connect(Sound.ui.bind("click")); b.mouse_entered.connect(func() -> void: if not b.disabled: Sound.ui("hover")); return b
## Turns a button into a choice that stays: a small square cut into it before the words, lit and ticked while it is on.
func _tick(b: Button, on: bool) -> void:
	var kk := k; var wide := {}; for n in ["normal", "hover", "pressed", "disabled"]: wide[b.get_theme_stylebox(n)] = 1 # some of them are the same one
	for q in wide: q.content_margin_left += 25 * k
	b.draw.connect(func() -> void:
		var w := roundf(16 * kk); var o := Vector2(13 * kk, (b.size.y - w) / 2).round(); var lip := maxf(1, roundf(1.4 * kk)); b.draw_rect(Rect2(o, Vector2(w, w)), Color(0.012, 0.008, 0.006, 0.80)); b.draw_rect(Rect2(o + Vector2(0, w), Vector2(w, lip)), Color(SAND, 0.45)); b.draw_rect(Rect2(o + Vector2(w, 0), Vector2(lip, w + lip)), Color(SAND, 0.25))
		if on: b.draw_rect(Rect2(o, Vector2(w, w)).grow(-2 * kk), Color(SPICE, 0.45)); b.draw_polyline(PackedVector2Array([o + Vector2(0.20, 0.52) * w, o + Vector2(0.42, 0.76) * w, o + Vector2(0.84, 0.20) * w]), GLOW, maxf(1.5, 2.4 * kk), true))
## A row of deep slots, the films' signature detail, as a divider.
func _slots(tall := 9.0, faint := 1.0) -> Control:
	var c := Control.new(); c.custom_minimum_size.y = tall * k; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var kk := k
	c.draw.connect(func() -> void:
		var n := maxi(1, int(c.size.x / (11.0 * kk))); var step := c.size.x / n; var w := 4.2 * kk
		for i in n: var x := (i + 0.5) * step - w / 2; c.draw_rect(Rect2(x, 0, w, c.size.y), Color(0.012, 0.008, 0.006, 0.85 * faint)); c.draw_rect(Rect2(x + w, 0, maxf(1.0, kk), c.size.y), Color(0.62, 0.49, 0.35, 0.60 * faint)); c.draw_rect(Rect2(x, c.size.y, w + kk, maxf(1.0, kk)), Color(0.62, 0.49, 0.35, 0.45 * faint)))
	c.resized.connect(c.queue_redraw); return c
## An engraved line, dark with a lit lower lip.
func _line() -> Control:
	var c := ColorRect.new(); c.color = Color(0.0, 0.0, 0.0, 0.55); c.custom_minimum_size.y = maxf(1, k); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; var q := ColorRect.new(); q.color = Color(0.52, 0.41, 0.29, 0.35); q.anchor_top = 1.0; q.anchor_right = 1.0; q.anchor_bottom = 1.0; q.offset_bottom = maxf(1, k); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(q); return c
## A gauge cut into the stone. Returns the part that fills.
func _track(at: Control, part: float, tall: float, col := SPICE) -> ColorRect:
	var t := ColorRect.new(); t.color = Color(0.0, 0.0, 0.0, 0.62); t.custom_minimum_size.y = maxf(2, tall * k); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; at.add_child(t); var lip := ColorRect.new(); lip.color = Color(SAND, 0.20); lip.anchor_top = 1.0; lip.anchor_right = 1.0; lip.anchor_bottom = 1.0; lip.offset_bottom = maxf(1, k); lip.mouse_filter = Control.MOUSE_FILTER_IGNORE; t.add_child(lip)
	var f := ColorRect.new(); f.color = col; f.mouse_filter = Control.MOUSE_FILTER_IGNORE; f.anchor_right = part; f.anchor_bottom = 1.0; t.add_child(f); return f
## A slider: a cut groove with a notch for every step and a lit block to drag. set_ gets the step it stands on.
func _slide(wide: float, steps: int, at: int, set_: Callable) -> Control:
	var c := Control.new(); c.custom_minimum_size = Vector2(wide, 34) * k; c.size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; c.set_meta("at", at); var kk := k; var m := 9.0 * kk
	c.draw.connect(func() -> void:
		var y := c.size.y / 2; var run := c.size.x - 2 * m; var x: float = m + run * int(c.get_meta("at")) / (steps - 1)
		c.draw_rect(Rect2(m, y - 2.5 * kk, run, 5 * kk), Color(0, 0, 0, 0.62)); c.draw_rect(Rect2(m, y + 2.5 * kk, run, maxf(1, kk)), Color(SAND, 0.20)); c.draw_rect(Rect2(m, y - 2.5 * kk, x - m, 5 * kk), Color(SPICE, 0.75))
		for i in steps: c.draw_rect(Rect2(m + run * i / (steps - 1) - 0.5 * kk, y + 7 * kk, maxf(1, kk), 5 * kk), Color(SAND, 0.4))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 5 * kk, y - 12 * kk), Vector2(x + 5 * kk, y - 12 * kk), Vector2(x + 8 * kk, y + 12 * kk), Vector2(x - 8 * kk, y + 12 * kk)]), SPICE); c.draw_rect(Rect2(x - 5 * kk, y - 12 * kk, 10 * kk, maxf(1, 1.6 * kk)), GLOW))
	c.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT or e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var i := clampi(roundi((e.position.x - m) / (c.size.x - 2 * m) * (steps - 1)), 0, steps - 1); if i != c.get_meta("at"): c.set_meta("at", i); c.queue_redraw(); set_.call(i); Sound.ui("click"))
	return c
func _gap(box: Container, px: float) -> void: box.add_theme_constant_override("separation", roundi(px * k))
