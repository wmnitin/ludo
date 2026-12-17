class_name SettingsScreen
extends Control

signal back

var _rows: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_layout)
	call_deferred("_layout")


func _build() -> void:
	WoodDraw.add_background(self)
	var back_button := WoodButton.new()
	back_button.name = "Back"
	back_button.glyph = "back"
	back_button.pressed.connect(func() -> void: back.emit())
	add_child(back_button)
	var title := Label.new()
	title.name = "Title"
	title.text = "Settings"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	if Session.theme != null:
		title.add_theme_color_override("font_color", Session.theme.ink)
	add_child(title)
	_rows = [
		{"key": "sfx", "label": "Sound effects"},
		{"key": "music", "label": "Music"},
		{"key": "vibrate", "label": "Vibration"},
		{"key": "emoji", "label": "Reactions"},
		{"key": "pass_phone", "label": "Pass the phone"},
		{"key": "colorblind", "label": "Colour-blind marks"},
		{"key": "speed", "label": "Pawn speed", "choices": ["Slow", "Normal", "Fast"]},
		{"key": "leave_base", "label": "Leave base", "choices": ["6 only", "1 or 6"]},
		{"key": "finish_mode", "label": "Match length", "choices": ["First winner", "Play for places"]},
		{"key": "three_sixes", "label": "Three sixes cancels the turn"},
	]
	for i in _rows.size():
		var row := Control.new()
		row.name = "Row%d" % i
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(_on_row.bind(i))
		row.draw.connect(_draw_row.bind(i))
		add_child(row)
	var note := Label.new()
	note.name = "Note"
	note.text = "Rule changes apply to the next match.\nLudo 1.2.4  ·  ThinkPuff Games"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 22)
	if Session.theme != null:
		note.add_theme_color_override("font_color", Session.theme.walnut_dark)
	add_child(note)
	Session.apply_font(self)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var back_button: Control = get_node("Back")
	back_button.position = Vector2(inset.x, inset.y + 6)
	back_button.size = Vector2(76, 76)
	var width := minf(880.0, vp.x - inset.x - inset.z - 40.0)
	var x := (vp.x - width) * 0.5
	var title: Control = get_node("Title")
	title.position = Vector2(0, inset.y + 18)
	title.size = Vector2(vp.x, 70)
	var y := title.position.y + 88.0
	var row_h := clampf((vp.y - inset.w - 120.0 - y) / float(_rows.size() + 1), 72.0, 100.0)
	for i in _rows.size():
		var row: Control = get_node("Row%d" % i)
		row.position = Vector2(x, y)
		row.size = Vector2(width, row_h - 10.0)
		row.queue_redraw()
		y += row_h
	var note: Control = get_node("Note")
	note.position = Vector2(x, vp.y - inset.w - 88)
	note.size = Vector2(width, 72)


func _draw_row(index: int) -> void:
	var row: Control = get_node("Row%d" % index)
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.panel(row, Rect2(Vector2.ZERO, row.size), 16, theme, false)
	var spec: Dictionary = _rows[index]
	var font := Session.ui_font()
	var label_size := 34
	var baseline := (row.size.y + font.get_ascent(label_size) + font.get_descent(label_size)) * 0.5
	WoodDraw.carved(row, font, Vector2(24, baseline), str(spec.label), label_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
	var value := _value_text(spec)
	var value_size := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 32)
	WoodDraw.carved(row, font, Vector2(row.size.x - value_size.x - 24, baseline), value, 32, theme.text_cream, Color(theme.walnut_deep, 0.95))


func _value_text(spec: Dictionary) -> String:
	var key := str(spec.key)
	if spec.has("choices"):
		var index := int(Session.settings.get(key, 0))
		var choices: Array = spec.choices
		return str(choices[clampi(index, 0, choices.size() - 1)])
	return "On" if bool(Session.settings.get(key, false)) else "Off"


func _on_row(event: InputEvent, index: int) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var spec: Dictionary = _rows[index]
	var key := str(spec.key)
	if spec.has("choices"):
		var choices: Array = spec.choices
		var current := int(Session.settings.get(key, 0))
		Session.settings[key] = (current + 1) % choices.size()
	else:
		Session.settings[key] = not bool(Session.settings.get(key, false))
	_apply_audio()
	Session.save_settings()
	if Session.audio != null:
		Session.audio.play("click")
	get_node("Row%d" % index).queue_redraw()


func _apply_audio() -> void:
	if Session.audio == null:
		return
	Session.audio.set_sfx(bool(Session.settings.sfx))
	Session.audio.set_music(bool(Session.settings.music))
