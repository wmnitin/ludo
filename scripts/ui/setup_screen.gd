class_name SetupScreen
extends Control

signal back
signal start_match(specs: Array, rules: RulesConfig)

var rows: Array[SeatRow] = []
var difficulty := BotAI.MEDIUM
var leave_base := RulesConfig.SIX_ONLY
var _hint: Label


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
	_refresh_hint()
	_layout()


func _build() -> void:
	var bg := TextureRect.new()
	bg.name = "Linen"
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Session.theme != null:
		bg.texture = Session.theme.linen_texture
		bg.stretch_mode = TextureRect.STRETCH_TILE
	add_child(bg)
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
	for i in 3:
		var button := WoodButton.new()
		button.name = "Diff%d" % i
		button.text = BotAI.DIFFICULTY_NAME[i]
		button.pressed.connect(_pick_diff.bind(i))
		add_child(button)
	var leave := Control.new()
	leave.name = "Leave"
	leave.mouse_filter = Control.MOUSE_FILTER_STOP
	leave.gui_input.connect(_on_leave)
	leave.draw.connect(_draw_leave)
	add_child(leave)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 24)
	if Session.theme != null:
		_hint.add_theme_color_override("font_color", Session.theme.walnut_dark)
	add_child(_hint)
	var start := WoodButton.new()
	start.name = "Start"
	start.text = "START"
	start.pressed.connect(_on_start)
	add_child(start)
	_refresh_hint()


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var back_button: Control = get_node("Back")
	back_button.position = Vector2(inset.x, inset.y + 6)
	back_button.size = Vector2(76, 76)
	var width := minf(900.0, vp.x - inset.x - inset.z - 48.0)
	var x := (vp.x - width) * 0.5
	var title: Control = get_node("Title")
	title.position = Vector2(x, inset.y + 92)
	title.size = Vector2(width, 110)
	var y := title.position.y + title.size.y + 18.0
	var bottom := vp.y - inset.w - 16.0
	var chrome := 110.0 + 86.0 + 64.0 + 36.0
	var row_h := clampf((bottom - y - chrome) / 4.2, 86.0, 132.0)
	for row in rows:
		row.position = Vector2(x, y)
		row.size = Vector2(width, row_h)
		row.queue_redraw()
		y += row_h + 12.0
	y += 6.0
	var seg_w := (width - 16.0) / 3.0
	for i in 3:
		var button: Control = get_node("Diff%d" % i)
		button.position = Vector2(x + float(i) * (seg_w + 8.0), y)
		button.size = Vector2(seg_w, 78)
		button.modulate = Color.WHITE if i == difficulty else Color(0.78, 0.72, 0.64)
	y += 94.0
	var leave: Control = get_node("Leave")
	leave.position = Vector2(x, y)
	leave.size = Vector2(width, 78)
	leave.queue_redraw()
	y += 84.0
	_hint.position = Vector2(x, y)
	_hint.size = Vector2(width, 32)
	var start: Control = get_node("Start")
	start.position = Vector2(x, bottom - 96.0)
	start.size = Vector2(width, 92)
	start.modulate = Color.WHITE if _active_count() >= 2 else Color(0.7, 0.7, 0.7)


func _draw_title() -> void:
	var title: Control = get_node("Title")
	if Session.theme == null:
		return
	WoodDraw.plaque(title, Rect2(Vector2.ZERO, title.size), Session.theme)
	var font := ThemeDB.fallback_font
	var text := "New Game"
	var font_size := 52
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var pos := Vector2((title.size.x - text_size.x) * 0.5, title.size.y * 0.68)
	title.draw_string(font, pos + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(Session.theme.walnut_deep, 0.45))
	title.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Session.theme.text_cream)


func _draw_leave() -> void:
	var leave: Control = get_node("Leave")
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.panel(leave, Rect2(Vector2.ZERO, leave.size), 18, theme, false)
	var font := ThemeDB.fallback_font
	var caption := "Leave base: 6 only" if leave_base == RulesConfig.SIX_ONLY else "Leave base: 1 or 6"
	leave.draw_string(font, Vector2(28, leave.size.y * 0.64), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, theme.text_cream)
	var knob_r := leave.size.y * 0.28
	var track := Rect2(leave.size.x - 150, leave.size.y * 0.28, 110, leave.size.y * 0.44)
	WoodDraw.fill(leave, track, track.size.y * 0.5, theme.walnut_deep)
	var knob_x := track.end.x - knob_r - 6.0 if leave_base == RulesConfig.ONE_OR_SIX else track.position.x + knob_r + 6.0
	leave.draw_circle(Vector2(knob_x, track.position.y + track.size.y * 0.5), knob_r, theme.cream)


func _on_leave(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		leave_base = RulesConfig.ONE_OR_SIX if leave_base == RulesConfig.SIX_ONLY else RulesConfig.SIX_ONLY
		Session.settings["leave_base"] = leave_base
		Session.save_settings()
		if Session.audio != null:
			Session.audio.play("click")
		get_node("Leave").queue_redraw()


func _pick_diff(index: int) -> void:
	difficulty = index
	_layout()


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
	if humans + bots < 2:
		_hint.text = "Choose at least two players"
	elif humans > 0 and bots > 0:
		_hint.text = "Mixed game"
	elif bots == 0:
		_hint.text = "Pass & Play"
	else:
		_hint.text = "Computer match"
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
