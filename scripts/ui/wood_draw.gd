class_name WoodDraw
extends RefCounted

static func add_background(parent: Node) -> void:
	var theme: LudoTheme = Session.theme
	var bg := TextureRect.new()
	bg.name = "Linen"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	if theme != null:
		bg.texture = theme.linen_texture
	parent.add_child(bg)
	var shade := TextureRect.new()
	shade.name = "Shade"
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	if theme != null:
		shade.texture = theme.shade_texture
	parent.add_child(shade)


static func fit_linen(host: Control) -> void:
	var vp := host.get_viewport_rect().size
	for node_name in ["Linen", "Shade"]:
		var linen := host.get_node_or_null(node_name) as Control
		if linen == null:
			continue
		linen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		linen.position = Vector2.ZERO
		linen.size = vp


static func rounded(rect: Rect2, radius: float, steps := 5) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var r := minf(radius, minf(rect.size.x, rect.size.y) * 0.5)
	if r < 1.0:
		pts.append(rect.position)
		pts.append(rect.position + Vector2(rect.size.x, 0))
		pts.append(rect.end)
		pts.append(rect.position + Vector2(0, rect.size.y))
		return pts
	var centers := [
		rect.position + Vector2(r, r),
		rect.position + Vector2(rect.size.x - r, r),
		rect.position + Vector2(rect.size.x - r, rect.size.y - r),
		rect.position + Vector2(r, rect.size.y - r),
	]
	var angles: Array[float] = [PI, PI * 1.5, 0.0, PI * 0.5]
	for i in 4:
		for s in steps + 1:
			var a := angles[i] + (PI * 0.5) * (float(s) / float(steps))
			pts.append(centers[i] + Vector2(cos(a), sin(a)) * r)
	return pts


static func panel(ci: CanvasItem, rect: Rect2, radius: float, theme: LudoTheme, pressed := false, tint: Color = Color.WHITE) -> void:
	var body := rect
	if pressed:
		body.position.y += 3.0
		body.size.y -= 3.0
	var shadow := body
	shadow.position += Vector2(0, 10)
	ci.draw_colored_polygon(rounded(shadow, radius), Color(theme.walnut_deep, 0.30))
	if theme.walnut_texture != null:
		_wood(ci, body, radius, theme.walnut_texture, tint)
	else:
		ci.draw_colored_polygon(rounded(body, radius), theme.walnut)
	var lip := body.grow(-3.0)
	lip.size.y *= 0.22
	ci.draw_colored_polygon(rounded(lip, maxf(4.0, radius - 3.0)), Color(1, 1, 1, 0.16))
	var foot := Rect2(body.position + Vector2(8, body.size.y - 9), Vector2(body.size.x - 16, 7))
	ci.draw_colored_polygon(rounded(foot, 4.0), Color(0, 0, 0, 0.18))


static func _wood(ci: CanvasItem, rect: Rect2, radius: float, tex: Texture2D, tint: Color) -> void:
	var pts := rounded(rect, radius, 6)
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	for p in pts:
		var uv := Vector2((p.x - rect.position.x) / rect.size.x, (p.y - rect.position.y) / rect.size.y)
		uvs.append(uv)
		var shade := lerpf(1.08, 0.9, uv.y)
		cols.append(Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a))
	ci.draw_polygon(pts, cols, uvs, tex)


static func carved(ci: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, fill: Color, shadow: Color) -> void:
	if font_size < 8:
		return
	var dark := Color(shadow.r, shadow.g, shadow.b, minf(shadow.a, 1.0))
	ci.draw_string(font, pos + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, dark)
	ci.draw_string(font, pos + Vector2(-1.5, -1.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.28))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)


static func plaque(ci: CanvasItem, rect: Rect2, theme: LudoTheme) -> void:
	panel(ci, rect, rect.size.y * 0.28, theme, false)


static func fill(ci: CanvasItem, rect: Rect2, radius: float, color: Color) -> void:
	if rect.size.x < 2.0 or rect.size.y < 2.0:
		return
	ci.draw_colored_polygon(rounded(rect, radius), color)


static func star(center: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 5:
		var a := -PI * 0.5 + float(i) * TAU / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * outer)
		var b := a + PI / 5.0
		pts.append(center + Vector2(cos(b), sin(b)) * inner)
	return pts


static func _grain(ci: CanvasItem, rect: Rect2, theme: LudoTheme) -> void:
	var ink := Color(theme.walnut_deep, 0.13)
	var y := rect.position.y + 10.0
	var i := 0
	while y < rect.end.y - 8.0:
		var amp := 1.4 + float(i % 3) * 0.4
		var pts := PackedVector2Array()
		var x := rect.position.x + 12.0
		while x < rect.end.x - 12.0:
			var wobble := sin(x * 0.04 + float(i)) * amp
			pts.append(Vector2(x, y + wobble))
			x += 10.0
		if pts.size() >= 2:
			ci.draw_polyline(pts, ink, 1.0, true)
		y += 7.0
		i += 1
