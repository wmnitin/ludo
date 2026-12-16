class_name WoodButton
extends Button

## Rounded walnut button. `icon` draws a gear, a back chevron, or a pause mark
## instead of the caption.

var glyph := ""
var primary := false


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	pressed.connect(func() -> void:
		if Session.audio != null:
			Session.audio.play("click")
	)


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	var radius := size.x * 0.5 if glyph == "pause" and absf(size.x - size.y) < 4.0 else minf(size.y * 0.34, 40.0)
	WoodDraw.panel(self, rect, radius, theme, button_pressed)
	if primary:
		draw_rect(rect, Color(0.86, 0.58, 0.18, 0.28))
	if glyph != "":
		_draw_icon(rect, theme)
		return
	var font := Session.ui_font()
	var font_size := int(clampf(size.y * 0.36, 48, 66))
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((size.x - text_size.x) * 0.5, (size.y + text_size.y * 0.72) * 0.5)
	if button_pressed:
		pos.y += 2.0
	WoodDraw.carved(self, font, pos, text, font_size, theme.text_cream, Color(theme.walnut_deep, 0.9))


func _draw_icon(rect: Rect2, theme: LudoTheme) -> void:
	var center := rect.size * 0.5
	if button_pressed:
		center.y += 2.0
	var col := theme.text_cream
	if glyph == "gear":
		var pts := PackedVector2Array()
		var teeth := 8
		var outer := minf(rect.size.x, rect.size.y) * 0.28
		for i in teeth * 2:
			var a := float(i) / float(teeth * 2) * TAU - PI * 0.5
			var rad := outer if i % 2 == 0 else outer * 0.72
			pts.append(center + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(pts, col)
		draw_circle(center, outer * 0.34, theme.walnut)
	elif glyph == "back":
		var w := minf(rect.size.x, rect.size.y) * 0.22
		draw_polyline(PackedVector2Array([
			center + Vector2(w * 0.4, -w),
			center + Vector2(-w * 0.55, 0),
			center + Vector2(w * 0.4, w),
		]), col, 6.0, true)
	elif glyph == "pause":
		var w := minf(rect.size.x, rect.size.y) * 0.1
		var h := minf(rect.size.x, rect.size.y) * 0.28
		WoodDraw.fill(self, Rect2(center + Vector2(-w * 2.2, -h), Vector2(w, h * 2.0)), 3.0, col)
		WoodDraw.fill(self, Rect2(center + Vector2(w * 1.2, -h), Vector2(w, h * 2.0)), 3.0, col)
