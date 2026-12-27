class_name Slab extends PanelContainer
## A panel cut from dark stone (shaders/slab.gdshader). What is on it stays flat and sharp.
static var shader: Shader; static var noise: Texture2D
var mat := ShaderMaterial.new(); var k := 1.0; var reach := 0.0
func _init(size_k: float, pad: Vector4, foot := 0.0) -> void: # pad: left, top, right, bottom; foot: how far the sides slope. Both at 1080 lines
	k = size_k; reach = 22.0 * k; var s := StyleBoxEmpty.new(); s.content_margin_left = pad.x * k; s.content_margin_top = pad.y * k; s.content_margin_right = pad.z * k; s.content_margin_bottom = pad.w * k; add_theme_stylebox_override("panel", s)
	if shader == null: shader = load("res://shaders/slab.gdshader"); noise = Ui.picture("noise")
	mat.shader = shader; mat.set_shader_parameter("noise_tex", noise); mat.set_shader_parameter("k", k); mat.set_shader_parameter("foot", foot * k); material = mat; mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: mat.set_shader_parameter("size", size); queue_redraw())
## Light leaking in along one edge: 1 left, 2 right, 3 top, 4 bottom.
func light(side: int, col: Color) -> Slab: mat.set_shader_parameter("side", side); mat.set_shader_parameter("seam", col); return self
func with(what: String, v: Variant) -> Slab: mat.set_shader_parameter(what, v); return self
func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size).grow(reach), Color.WHITE)
