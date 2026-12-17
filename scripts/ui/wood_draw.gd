class_name WoodDraw
extends RefCounted

static func add_background(parent: Node) -> void:
	var theme: LudoTheme = Session.theme
	var bg := TextureRect.new()
	bg.name = "Linen"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bg.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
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


static func panel(ci: CanvasItem, rect: Rect2, radius: float, theme: LudoTheme, pressed := false, tint: Color = Color.WHITE, show_lip := true) -> void:
	var body := rect
	if pressed:
		body.position.y += 3.0
		body.size.y -= 3.0
	var shadow := body
	shadow.position += Vector2(0, 8)
	ci.draw_colored_polygon(rounded(shadow, radius), Color(theme.walnut_deep, 0.22))
	if theme.walnut_texture != null:
		_wood(ci, body, radius, theme.walnut_texture)
	else:
		ci.draw_colored_polygon(rounded(body, radius), theme.walnut)
	if tint.a > 0.01 and (tint.r < 0.98 or tint.g < 0.98 or tint.b < 0.98):
		var glaze := Color(tint.r, tint.g, tint.b, clampf(tint.a, 0.0, 0.72))
		ci.draw_colored_polygon(rounded(body, radius), glaze)
	if show_lip:
		var lip := Rect2(body.position + Vector2(10, 5), Vector2(body.size.x - 20, maxf(6.0, minf(body.size.y * 0.16, 14.0))))
		ci.draw_colored_polygon(rounded(lip, 6.0), Color(1, 1, 1, 0.16))
		var foot := Rect2(body.position + Vector2(10, body.size.y - 10), Vector2(body.size.x - 20, 8))
		ci.draw_colored_polygon(rounded(foot, 5.0), Color(0, 0, 0, 0.16))


static func _wood(ci: CanvasItem, rect: Rect2, radius: float, tex: Texture2D) -> void:
	# 1 texel = 1 viewport pixel, so a 1024 photo stays at native density on a 1080-wide screen.
	ci.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ci.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
	var pts := rounded(rect, radius, 8)
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var origin := ci.get_global_transform().origin
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	for p in pts:
		var world := origin + p
		uvs.append(Vector2(world.x / tw, world.y / th))
		cols.append(Color.WHITE)
	ci.draw_polygon(pts, cols, uvs, tex)


## Baseline that centres the em box. Godot 4.7 reports descent as a positive distance below the baseline.
static func baseline(font: Font, font_size: int, rect: Rect2) -> float:
	var ascent := font.get_ascent(font_size)
	var descent := absf(font.get_descent(font_size))
	return rect.position.y + rect.size.y * 0.5 + (ascent - descent) * 0.5


static func carved(ci: CanvasItem, font: Font, pos: Vector2, text: String, font_size: int, fill: Color, shadow: Color) -> void:
	if font_size < 8:
		return
	var dark := Color(shadow.r, shadow.g, shadow.b, minf(shadow.a, 1.0))
	var o := maxf(1.6, float(font_size) * 0.045)
	var offsets: Array[Vector2] = [
		Vector2(-o, 0), Vector2(o, 0), Vector2(0, -o), Vector2(0, o),
		Vector2(-o, -o), Vector2(o, -o), Vector2(-o, o), Vector2(o, o),
	]
	for d in offsets:
		ci.draw_string(font, pos + d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, dark)
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, fill)


static func portrait(ci: CanvasItem, rect: Rect2, tex: Texture2D, theme: LudoTheme) -> void:
	var center := rect.position + rect.size * 0.5
	var rad := minf(rect.size.x, rect.size.y) * 0.5
	ci.draw_circle(center, rad, theme.cream)
	ci.draw_arc(center, maxf(2.0, rad - 2.0), 0.0, TAU, 36, theme.walnut, 3.0, true)
	if tex != null:
		ci.draw_texture_rect(tex, rect.grow(-3.0), false)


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
