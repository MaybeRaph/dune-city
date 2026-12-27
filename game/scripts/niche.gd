class_name Niche extends StyleBox
## A button's place in the stone: a shallow recess with sloping sides. The chosen one is lit from inside, brightest at its foot.
var top: Color; var low: Color; var lip: Color; var k := 1.0
func _init(a: Color, b: Color, edge: Color, size_k: float, pad := Vector2(14, 7)) -> void:
	top = a; low = b; lip = edge; k = size_k; content_margin_left = pad.x * k; content_margin_right = pad.x * k; content_margin_top = pad.y * k; content_margin_bottom = pad.y * k
func _draw(to: RID, r: Rect2) -> void:
	var s := minf(3.5 * k, r.size.x * 0.06); var a := r.position; var b := r.end; var h := maxf(1.0, roundf(1.6 * k))
	if top.a + low.a > 0.0: RenderingServer.canvas_item_add_polygon(to, [a + Vector2(s, 0), Vector2(b.x - s, a.y), b, Vector2(a.x, b.y)], [top, top, low, low])
	if lip.a > 0.0: RenderingServer.canvas_item_add_rect(to, Rect2(a.x, b.y - h, r.size.x, h), lip)
