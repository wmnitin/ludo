class_name SetupScreen
extends Control

signal back
signal start_match(specs: Array, rules: RulesConfig)

var rows: Array[SeatRow] = []
var difficulty := BotAI.MEDIUM
var leave_base := RulesConfig.SIX_ONLY
var _hint: Label
var _diff_bar: SegmentBar
var _leave_bar: SegmentBar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	leave_base = int(Session.settings.get("leave_base", RulesConfig.SIX_ONLY))
	_build()
	resized.connect(_layout)
	call_deferred("_layout")


func preset(kind: String) -> void:
	for i in rows.size():
		if kind == "pass":
			rows[i].mode = "human_local"
		else:
			rows[i].mode = "human_local" if i == 0 else "bot"
		rows[i].player_name = Names.default_for(i)
		rows[i].queue_redraw()
	difficulty = BotAI.MEDIUM
	_sync_bars()
	_refresh_hint()
	_layout()


func _build() -> void:
	WoodDraw.add_background(self)
	var back_button := WoodButton.new()
	back_button.name = "Back"
	back_button.glyph = "back"
	back_button.pressed.connect(func() -> void: back.emit())
	add_child(back_button)
	var title := Control.new()
	title.name = "Title"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.draw.connect(_draw_title)
	add_child(title)
	for i in 4:
		var row := SeatRow.new()
		row.seat_index = i
		row.player_name = Names.default_for(i)
		row.mode = "human_local" if i == 0 else "bot"
		row.changed.connect(_refresh_hint)
		add_child(row)
		rows.append(row)
	_diff_bar = SegmentBar.new()
	_diff_bar.name = "Diff"
	_diff_bar.labels = PackedStringArray(["Easy", "Medium", "Hard"])
	_diff_bar.selected = difficulty
	_diff_bar.changed.connect(_pick_diff)
	add_child(_diff_bar)
	var leave_label := Label.new()
	leave_label.name = "LeaveLabel"
	leave_label.text = "Leave base"
	leave_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	leave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	leave_label.add_theme_font_size_override("font_size", 40)
	leave_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	leave_label.add_theme_color_override("font_outline_color", Color(0.28, 0.14, 0.07))
	leave_label.add_theme_constant_override("outline_size", 8)
	add_child(leave_label)
	_leave_bar = SegmentBar.new()
	_leave_bar.name = "Leave"
	_leave_bar.labels = PackedStringArray(["6 only", "1 or 6"])
	_leave_bar.selected = leave_base
	_leave_bar.changed.connect(_on_leave_pick)
	add_child(_leave_bar)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 24)
	if Session.theme != null:
		_hint.add_theme_color_override("font_color", Session.theme.walnut_dark)
	add_child(_hint)
	var start := WoodButton.new()
	start.name = "Start"
	start.text = "START"
	start.primary = true
	start.pressed.connect(_on_start)
	add_child(start)
	Session.apply_font(self)
	leave_label.add_theme_constant_override("outline_size", 8)
	leave_label.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	leave_label.add_theme_color_override("font_outline_color", Color(0.28, 0.14, 0.07))
	_refresh_hint()


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var back_button: Control = get_node("Back")
	back_button.position = Vector2(inset.x, inset.y + 6)
	var touch := 48.0 * vp.x / 411.43
	back_button.size = Vector2(touch, touch)
	var width := minf(940.0, vp.x - inset.x - inset.z - 36.0)
	var x := (vp.x - width) * 0.5
	var title_h := 118.0
	var bar_h := maxf(48.0 * vp.x / 411.43, 96.0)
	var start_h := maxf(48.0 * vp.x / 411.43, 112.0)
	var hint_h := 36.0 if _hint.visible else 0.0
	var gaps := 14.0
	# Title, four row gaps, the gap under the rows, plus the 6 px and 8 px already used around the hint.
	var fixed := title_h + bar_h * 2.0 + start_h + hint_h + gaps * 6.0 + 14.0
	var below_back := inset.y + 6.0 + touch + 12.0
	var row_room := vp.y - inset.w - below_back - fixed
	var row_h := clampf((row_room - gaps * 3.0) / 4.0, 128.0, 320.0)
	var block := fixed + row_h * 4.0
	# Centre the stack in the viewport so the linen above the title matches the linen below START.
	var y := (vp.y - block) * 0.5
	if y < below_back:
		y = below_back
	var title: Control = get_node("Title")
	title.position = Vector2(x, y)
	title.size = Vector2(width, title_h)
	y += title_h + gaps
	for row in rows:
		row.position = Vector2(x, y)
		row.size = Vector2(width, row_h)
		row.queue_redraw()
		y += row_h + gaps
	_diff_bar.position = Vector2(x, y)
	_diff_bar.size = Vector2(width, bar_h)
	_diff_bar.queue_redraw()
	y += bar_h + gaps
	var leave_label: Control = get_node("LeaveLabel")
	leave_label.position = Vector2(x, y)
	leave_label.size = Vector2(280, bar_h)
	_leave_bar.position = Vector2(x + 290, y)
	_leave_bar.size = Vector2(width - 290, bar_h)
	_leave_bar.queue_redraw()
	y += bar_h + 6.0
	_hint.position = Vector2(x, y)
	_hint.size = Vector2(width, hint_h)
	y += hint_h
	var start: Control = get_node("Start")
	start.position = Vector2(x, y + 8.0)
	start.size = Vector2(width, start_h)
	start.modulate = Color.WHITE if _active_count() >= 2 else Color(0.7, 0.7, 0.7)


func _draw_title() -> void:
	var title: Control = get_node("Title")
	if Session.theme == null:
		return
	WoodDraw.plaque(title, Rect2(Vector2.ZERO, title.size), Session.theme)
	var font := Session.ui_font()
	var text := "New Game"
	var font_size := 64
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((title.size.x - text_size.x) * 0.5, WoodDraw.baseline(font, font_size, Rect2(Vector2.ZERO, title.size)))
	WoodDraw.carved(title, font, pos, text, font_size, Session.theme.text_cream, Color(Session.theme.walnut_deep, 0.95))


func _pick_diff(index: int) -> void:
	difficulty = index


func _on_leave_pick(index: int) -> void:
	leave_base = index
	Session.settings["leave_base"] = leave_base
	Session.save_settings()


func _sync_bars() -> void:
	if _diff_bar != null:
		_diff_bar.selected = difficulty
		_diff_bar.queue_redraw()
	if _leave_bar != null:
		_leave_bar.selected = leave_base
		_leave_bar.queue_redraw()


func _active_count() -> int:
	var n := 0
	for row in rows:
		if row.mode != "off":
			n += 1
	return n


func _refresh_hint() -> void:
	if _hint == null:
		return
	var humans := 0
	var bots := 0
	for row in rows:
		if row.mode == "human_local":
			humans += 1
		elif row.mode == "bot":
			bots += 1
	_hint.visible = humans + bots < 2
	_hint.text = "Choose at least two players" if _hint.visible else ""
	if is_inside_tree():
		_layout()


func _on_start() -> void:
	if _active_count() < 2:
		return
	var specs: Array = []
	for row in rows:
		specs.append({
			"active": row.mode != "off",
			"controller": row.mode if row.mode != "off" else "off",
			"name": row.player_name,
			"difficulty": difficulty,
			"personality": row.seat_index % 3,
			"avatar": row.seat_index,
		})
	var rules := Session.rules_from_settings()
	rules.leave_base = leave_base
	Session.settings["leave_base"] = leave_base
	Session.remember_setup(specs)
	start_match.emit(specs, rules)
