class_name WoodButton
extends Button

## Rounded walnut button. `icon` draws a gear, a back chevron, or a pause mark
## instead of the caption.

var glyph := ""
var primary := false
## Dark circle used for the match-screen pause and help buttons.
var round_dark := false
## -1 hides the switch. 0 is off, 1 is on.
var switch_on := -1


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
	if round_dark:
		var center := rect.size * 0.5
		var rad := minf(rect.size.x, rect.size.y) * 0.5
		draw_circle(center, rad, Color(0.16, 0.09, 0.05))
		draw_arc(center, rad - 1.5, 0, TAU, 32, Color(0.45, 0.3, 0.18, 0.9), 2.0, true)
		if glyph != "":
			_draw_icon(rect, theme)
		elif text != "":
			var font := Session.ui_font()
			var font_size := int(minf(size.y * 0.52, 40))
			var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
			draw_string(font, Vector2(center.x - text_size.x * 0.5, WoodDraw.baseline(font, font_size, rect)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.98, 0.95, 0.88))
		return
	var radius := minf(size.y * 0.34, 40.0)
	WoodDraw.panel(self, rect, radius, theme, button_pressed)
	if primary:
		draw_rect(rect, Color(0.86, 0.58, 0.18, 0.28))
	if glyph != "":
		_draw_icon(rect, theme)
		return
	var font := Session.ui_font()
	var font_size := int(clampf(size.y * 0.36, 28, 48)) if switch_on >= 0 else int(clampf(size.y * 0.36, 48, 66))
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2(28.0, WoodDraw.baseline(font, font_size, rect)) if switch_on >= 0 else Vector2((size.x - text_size.x) * 0.5, WoodDraw.baseline(font, font_size, rect))
	if switch_on >= 0:
		var on := switch_on == 1
		var state_label := "ON" if on else "OFF"
		var state_size := int(clampf(size.y * 0.32, 22, 34))
		var state_w := font.get_string_size(state_label, HORIZONTAL_ALIGNMENT_LEFT, -1, state_size).x
		var track := Rect2(size.x - 118.0, size.y * 0.26, 96.0, size.y * 0.48)
		var state_pos := Vector2(track.position.x - state_w - 14.0, WoodDraw.baseline(font, state_size, Rect2(Vector2(track.position.x - state_w - 14.0, 0), Vector2(state_w, size.y))))
		draw_string(font, state_pos, state_label, HORIZONTAL_ALIGNMENT_LEFT, -1, state_size, Color(0.16, 0.42, 0.22) if on else Color(0.45, 0.28, 0.16))
		WoodDraw.fill(self, track, track.size.y * 0.5, Color(0.18, 0.48, 0.26) if on else Color(0.38, 0.26, 0.16))
		var knob_x := track.end.x - track.size.y * 0.62 if on else track.position.x + track.size.y * 0.62
		draw_circle(Vector2(knob_x, track.position.y + track.size.y * 0.5), track.size.y * 0.36, Color(0.98, 0.95, 0.9))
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
