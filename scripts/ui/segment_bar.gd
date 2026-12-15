class_name SegmentBar
extends Control

signal changed(index: int)

var labels: PackedStringArray = PackedStringArray()
var selected := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if labels.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var count := labels.size()
		var index := clampi(int(event.position.x / (size.x / float(count))), 0, count - 1)
		if index != selected:
			selected = index
			changed.emit(index)
			if Session.audio != null:
				Session.audio.play("click")
		queue_redraw()
		accept_event()


func _draw() -> void:
	var theme := Session.theme
	if theme == null or labels.is_empty():
		return
	WoodDraw.fill(self, Rect2(Vector2.ZERO, size), size.y * 0.5, theme.walnut_dark)
	var count := labels.size()
	var font := Session.ui_font()
	var font_size := int(clampf(size.y * 0.42, 28, 44))
	for i in count:
		var rect := Rect2(float(i) * size.x / float(count) + 4.0, 4.0, size.x / float(count) - 8.0, size.y - 8.0)
		var on := i == selected
		if on:
			WoodDraw.fill(self, rect, rect.size.y * 0.5, theme.cream)
		var text := labels[i]
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := rect.position.y + (rect.size.y + font.get_ascent(font_size) + font.get_descent(font_size)) * 0.5
		var pos := Vector2(rect.position.x + (rect.size.x - text_size.x) * 0.5, baseline)
		if on:
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.ink)
		else:
			WoodDraw.carved(self, font, pos, text, font_size, theme.text_cream, Color(theme.walnut_deep, 0.9))
