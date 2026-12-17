class_name GameScreen
extends Control

signal exit_to_menu
signal open_settings
signal restart_match
signal match_over(state: MatchState)

var state: MatchState
var board: BoardView
var dice: DiceView
var cards: Array[PlayerCard] = []
var _status: Label
var _rule: Label
var _gen := 0
var _seen_seat := -1
var _block_pass := false
var _awaiting_roll := false
var _awaiting_move := false
var _legal: Array = []
var _choice := -1
var _controller: PlayerController
var _paused := false
var _tray_tex: Texture2D
var _reaction: ReactionView
var _undo: Dictionary = {}
var _skip := false
var _help: Control
var _ui_layer: CanvasLayer
var _banner_color := Color("cc2b23")
var _pause_w := 96.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_layout)
	call_deferred("_layout")


func begin(match_state: MatchState) -> void:
	state = match_state
	_seen_seat = -1
	_block_pass = false
	if state.roll >= 1:
		dice.show_face(state.roll)
	_refresh()
	_kick()


func _build() -> void:
	WoodDraw.add_background(self)
	var bar := Control.new()
	bar.name = "Bar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.draw.connect(_draw_bar)
	add_child(bar)
	var title := Label.new()
	title.name = "Title"
	title.text = ""
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.clip_text = true
	title.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	title.add_theme_color_override("font_outline_color", Color(0.22, 0.10, 0.05))
	title.add_theme_constant_override("outline_size", 8)
	add_child(title)
	var pause := WoodButton.new()
	pause.name = "Pause"
	pause.glyph = "pause"
	pause.round_dark = true
	pause.pressed.connect(_open_pause)
	add_child(pause)
	var help := WoodButton.new()
	help.name = "Help"
	help.text = "?"
	help.round_dark = true
	help.pressed.connect(_show_help)
	add_child(help)
	_status = Label.new()
	_status.name = "Status"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_status.add_theme_font_size_override("font_size", 48)
	if Session.theme != null:
		_status.add_theme_color_override("font_color", Session.theme.ink)
	add_child(_status)
	_rule = Label.new()
	_rule.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rule.add_theme_font_size_override("font_size", 34)
	if Session.theme != null:
		_rule.add_theme_color_override("font_color", Session.theme.walnut_dark)
	add_child(_rule)
	board = BoardView.new()
	board.token_pressed.connect(_on_token)
	add_child(board)
	dice = DiceView.new()
	dice.roll_requested.connect(_on_dice)
	add_child(dice)
	_reaction = ReactionView.new()
	_reaction.name = "Reaction"
	_reaction.z_index = 6
	add_child(_reaction)
	var undo := WoodButton.new()
	undo.name = "Undo"
	undo.text = "Undo"
	undo.visible = false
	undo.pressed.connect(_undo_move)
	add_child(undo)
	var hint := Label.new()
	hint.name = "Hint"
	hint.text = "Tap the dice to roll"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 32)
	hint.add_theme_color_override("font_color", Color(0.98, 0.95, 0.90))
	hint.add_theme_color_override("font_outline_color", Color(0.22, 0.12, 0.06))
	hint.add_theme_constant_override("outline_size", 8)
	add_child(hint)
	for i in 4:
		var tag := Control.new()
		tag.name = "Tag%d" % i
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.z_index = 30
		tag.draw.connect(_paint_tag.bind(i))
		add_child(tag)
	for node_name in ["Bar", "Pause", "Help", "Title", "Hint"]:
		var front := get_node(node_name)
		move_child(front, get_child_count() - 1)
	for i in 4:
		move_child(get_node("Tag%d" % i), get_child_count() - 1)
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "OverlayLayer"
	_ui_layer.layer = 30
	_ui_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_ui_layer)
	_build_overlay("Pass", "Pass the phone", "Continue", _ack_pass)
	_build_overlay("PauseOverlay", "Paused", "Resume", _close_pause)
	Session.apply_font(self)
	_plain_on_linen(_status)
	_plain_on_linen(_rule)
	_status.visible = false
	_rule.visible = false


func _build_overlay(node_name: String, title: String, button_text: String, action: Callable) -> void:
	var layer := Control.new()
	layer.name = node_name
	layer.visible = false
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	if node_name == "PauseOverlay":
		var blur := ColorRect.new()
		blur.name = "Blur"
		blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
		blur.set_anchors_preset(Control.PRESET_FULL_RECT)
		blur.material = _pause_blur_material()
		layer.add_child(blur)
	layer.draw.connect(func() -> void:
		if not layer.has_node("Blur"):
			layer.draw_rect(Rect2(Vector2.ZERO, layer.size), Color(0.12, 0.08, 0.05, 0.62))
		if Session.theme != null and layer.has_meta("sheet"):
			var sheet: Rect2 = layer.get_meta("sheet")
			layer.draw_colored_polygon(WoodDraw.rounded(sheet, 28), Color(Session.theme.linen, 0.98))
		elif Session.theme != null:
			var sheet := Rect2(layer.size.x * 0.08, layer.size.y * 0.28, layer.size.x * 0.84, layer.size.y * 0.36)
			layer.draw_colored_polygon(WoodDraw.rounded(sheet, 28), Color(Session.theme.linen, 0.98))
	)
	_ui_layer.add_child(layer)
	var heading := Label.new()
	heading.name = "Heading"
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	if Session.theme != null:
		heading.add_theme_color_override("font_color", Session.theme.ink)
	layer.add_child(heading)
	var detail := Label.new()
	detail.name = "Detail"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.add_theme_font_size_override("font_size", 32)
	if Session.theme != null:
		detail.add_theme_color_override("font_color", Session.theme.walnut_dark)
	layer.add_child(detail)
	var button := WoodButton.new()
	button.name = "Action"
	button.text = button_text
	button.pressed.connect(action)
	layer.add_child(button)
	if node_name == "PauseOverlay":
		for spec in [["Sound", "sfx"], ["Music", "music"], ["Haptics", "vibrate"]]:
			var toggle := WoodButton.new()
			toggle.name = spec[0]
			toggle.text = spec[0]
			toggle.pressed.connect(_toggle_setting.bind(spec[1], toggle))
			layer.add_child(toggle)
		var how := WoodButton.new()
		how.name = "How"
		how.text = "How to play"
		how.pressed.connect(_show_help)
		layer.add_child(how)
		var restart := WoodButton.new()
		restart.name = "Restart"
		restart.text = "Restart"
		restart.pressed.connect(_restart)
		layer.add_child(restart)
		var home := WoodButton.new()
		home.name = "Home"
		home.text = "Home"
		home.pressed.connect(_leave)
		layer.add_child(home)
	Session.apply_font(layer)


func _pause_blur_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = "shader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;\nvoid fragment() {\n\tvec3 col = vec3(0.0);\n\tfloat wsum = 0.0;\n\tvec2 px = vec2(0.0034, 0.0019);\n\tfor (int y = -3; y <= 3; y++) {\n\t\tfor (int x = -3; x <= 3; x++) {\n\t\t\tfloat w = 1.0 - length(vec2(float(x), float(y))) / 5.0;\n\t\t\tw = max(w, 0.05);\n\t\t\tcol += texture(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px).rgb * w;\n\t\t\twsum += w;\n\t\t}\n\t}\n\tcol = col / wsum;\n\tCOLOR = vec4(col * 0.55 + vec3(0.08, 0.05, 0.03), 0.86);\n}\n"
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _plain_on_linen(label: Label) -> void:
	label.add_theme_constant_override("outline_size", 0)
	if Session.theme != null:
		label.add_theme_color_override("font_color", Session.theme.ink)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0 or board == null:
		return
	WoodDraw.fit_linen(self)
	for node_name in ["Linen", "Shade"]:
		var cover := get_node_or_null(node_name) as CanvasItem
		if cover != null:
			cover.visible = false
	var inset := SafeArea.insets(self)
	var margin := 16.0 * vp.x / 411.43
	var touch := 48.0 * vp.x / 411.43
	var left := maxf(inset.x, margin)
	var right := maxf(inset.z, margin)
	var top := maxf(inset.y, margin * 0.5)
	var bottom_inset := maxf(inset.w, margin * 0.5)
	var width := vp.x - left - right
	var gap := 8.0 * vp.x / 411.43
	var header_h := touch
	var y := top
	var bar: Control = get_node("Bar")
	bar.position = Vector2(left, y)
	bar.size = Vector2(width, header_h)
	bar.queue_redraw()
	var pause: Control = get_node("Pause")
	var pause_s := header_h - 12.0
	_pause_w = pause_s
	pause.position = bar.position + Vector2(6.0, 6.0)
	pause.size = Vector2(pause_s, pause_s)
	var help: Control = get_node("Help")
	help.size = Vector2(pause_s, pause_s)
	help.position = bar.position + Vector2(width - pause_s - 6.0, 6.0)
	var title: Control = get_node("Title")
	var chip := 36.0
	title.position = bar.position + Vector2(pause_s + chip + 8.0, 0)
	title.size = Vector2(width - pause_s * 2.0 - chip - 28.0, header_h)
	_fit_banner()
	board.position = Vector2.ZERO
	var hint_block := 42.0
	board.set_vertical_frame(y + header_h, hint_block)
	board.size = vp
	board.relayout()
	var felt := board.felt_rect()
	# Extra room above the felt so a hop lifts the die clear of the rim. The bottom stays on the tray.
	var extra := felt.size.y * 0.7
	dice.size = Vector2(felt.size.x, felt.size.y + extra)
	dice.position = Vector2(felt.position.x, felt.position.y - extra)
	var hint: Control = get_node("Hint")
	var hint_y := board.tray_bottom() + 18.0
	hint.position = Vector2(left, hint_y)
	hint.size = Vector2(width, 42.0)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.98, 0.95, 0.90))
	hint.add_theme_color_override("font_outline_color", Color(0.22, 0.12, 0.06))
	hint.add_theme_constant_override("outline_size", 8)
	var react_w := vp.x * 0.46
	_reaction.position = Vector2.ZERO
	_reaction.size = vp
	var undo: Control = get_node("Undo")
	undo.size = Vector2(touch * 2.2, touch * 0.85)
	undo.position = Vector2(felt.position.x, felt.position.y - undo.size.y - 8.0)
	_layout_tags(touch)
	_layout_overlay("Pass")
	_layout_overlay("PauseOverlay")
	if state != null:
		board.clear_moves(state)
		if _awaiting_move:
			board.show_moves(state, _legal)


func _layout_overlay(node_name: String) -> void:
	var layer: Control = _ui_layer.get_node(node_name)
	var vp := get_viewport_rect().size
	layer.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layer.position = Vector2.ZERO
	layer.size = vp
	var heading: Control = layer.get_node("Heading")
	var detail: Control = layer.get_node("Detail")
	var width := minf(720.0, vp.x - 160.0)
	var x := (vp.x - width) * 0.5
	var row_h := maxf(48.0 * vp.x / 411.43, 88.0)
	if layer.has_node("Restart"):
		_sync_toggles()
		var sheet_h := 36.0 + 70.0 + 7.0 * (row_h + 10.0)
		var y := maxf(vp.y * 0.08, (vp.y - sheet_h) * 0.42)
		layer.set_meta("sheet", Rect2(x - 28.0, y, width + 56.0, sheet_h))
		heading.position = Vector2(0, y + 28.0)
		heading.size = Vector2(vp.x, 56)
		detail.position = Vector2(x, y + 84)
		detail.size = Vector2(width, 8)
		y += 96.0
		for name in ["Sound", "Music", "Haptics", "How", "Action", "Restart", "Home"]:
			var row: Control = layer.get_node(name)
			row.position = Vector2(x, y)
			row.size = Vector2(width, row_h)
			if row is WoodButton and name == "Action":
				(row as WoodButton).primary = true
			y += row_h + 10.0
	else:
		heading.position = Vector2(0, vp.y * 0.3)
		heading.size = Vector2(vp.x, 70)
		detail.position = Vector2(x, vp.y * 0.4)
		detail.size = Vector2(width, 80)
		var button: Control = layer.get_node("Action")
		button.position = Vector2(x, vp.y * 0.52)
		button.size = Vector2(width, row_h)


func _draw_bar() -> void:
	var bar: Control = get_node("Bar")
	if Session.theme == null:
		return
	bar.draw_colored_polygon(WoodDraw.rounded(Rect2(Vector2.ZERO, bar.size), bar.size.y * 0.5), Color(0.29, 0.16, 0.09))
	var chip_r := minf(9.0, bar.size.y * 0.16)
	var chip_at := Vector2(_pause_w + 18.0, bar.size.y * 0.5)
	bar.draw_circle(chip_at, chip_r + 2.0, Color(0.1, 0.05, 0.03, 0.8))
	bar.draw_circle(chip_at, chip_r, _banner_color)


const TAG_COLORS: Array[Color] = [Color("cc2b23"), Color("2b913d"), Color("f2b719"), Color("2860c6")]


func _layout_tags(_touch: float) -> void:
	var dp := get_viewport_rect().size.x / 411.43
	var h := 40.0 * dp
	var font := Session.ui_font() if Session != null else ThemeDB.fallback_font
	var font_size := int(clampf(15.0 * dp, 20, 32))
	var text_w := font.get_string_size("Yellow", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var w := text_w + 36.0 * dp
	# 24 px at 1080 wide, from the outermost frame pixel (front face and drop shadow), mirrored.
	var gap := 24.0 * get_viewport_rect().size.x / 1080.0
	var above := board.frame_y(true) - gap - h
	var below := board.frame_y(false) + gap
	for i in 4:
		var tag: Control = get_node("Tag%d" % i)
		var center_x := board.base_center(i).x
		var y := above if i <= 1 else below
		tag.position = Vector2(center_x - w * 0.5, y)
		tag.size = Vector2(w, h)
		tag.visible = _color_active(i)
		tag.queue_redraw()


func _paint_tag(i: int) -> void:
	var tag: Control = get_node("Tag%d" % i)
	var names := ["Red", "Green", "Yellow", "Blue"]
	var col: Color = TAG_COLORS[i]
	var active := state.current_seat().color if state != null else -1
	var on := i == active
	var font := Session.ui_font() if Session != null else ThemeDB.fallback_font
	var font_size := int(clampf(tag.size.y * 0.42, 18, 32))
	var radius := tag.size.y * 0.5
	var pill := Rect2(Vector2.ZERO, tag.size)
	if on:
		tag.draw_colored_polygon(WoodDraw.rounded(pill, radius), col)
		var mid := tag.size.x * 0.5
		var pointer := PackedVector2Array()
		if i <= 1:
			pointer = PackedVector2Array([Vector2(mid - 8, tag.size.y), Vector2(mid + 8, tag.size.y), Vector2(mid, tag.size.y + 10)])
		else:
			pointer = PackedVector2Array([Vector2(mid - 8, 0), Vector2(mid + 8, 0), Vector2(mid, -10)])
		tag.draw_colored_polygon(pointer, col)
	else:
		tag.draw_colored_polygon(WoodDraw.rounded(pill, radius), Color(0.22, 0.13, 0.08, 0.92))
	var dot_r := tag.size.y * 0.16
	var text_gap := tag.size.y * 0.16
	var text_w := font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var group_w := dot_r * 2.0 + text_gap + text_w
	var group_x := (tag.size.x - group_w) * 0.5
	var mid_y := tag.size.y * 0.5
	var dot_col := Color(0.99, 0.97, 0.94) if on else col
	tag.draw_circle(Vector2(group_x + dot_r, mid_y), dot_r, dot_col)
	var baseline := WoodDraw.baseline(font, font_size, Rect2(Vector2.ZERO, tag.size))
	var text_x := group_x + dot_r * 2.0 + text_gap
	var ink := Color(0.28, 0.14, 0.05) if on and i == 2 else Color(0.98, 0.96, 0.92)
	tag.draw_string(font, Vector2(text_x, baseline), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


func _draw_tray() -> void:
	var tray: Control = get_node("Tray")
	if _tray_tex == null:
		return
	tray.draw_texture_rect(_tray_tex, Rect2(Vector2.ZERO, tray.size), false)


func _kick() -> void:
	_gen += 1
	_turn(_gen)


func _turn(gen: int) -> void:
	if not is_instance_valid(self) or gen != _gen or state == null:
		return
	if state.phase == MatchState.PHASE_OVER:
		_finish()
		return
	if state.current != _seen_seat:
		_seen_seat = state.current
		_block_pass = false
	_refresh()
	if _should_pass():
		_show_pass()
		return
	var seat: MatchState.Seat = state.current_seat()
	if seat.controller == "bot" and state.phase == MatchState.PHASE_ROLL:
		_banner("%s is thinking…" % _color_name(seat), _die_color(seat.color))
		await _pause(randf_range(0.55, 1.2), gen)
		if gen != _gen:
			return
	if state.phase == MatchState.PHASE_ROLL:
		if seat.controller != "human_local":
			_do_roll(gen)
		else:
			_awaiting_roll = true
			dice.armed = true
			_banner("%s's turn — tap the dice" % _color_name(seat), _die_color(seat.color))
		return
	if state.phase == MatchState.PHASE_MOVE:
		_do_move(gen)


func _should_pass() -> bool:
	if not bool(Session.settings.get("pass_phone", false)):
		return false
	if _block_pass:
		return false
	var seat: MatchState.Seat = state.current_seat()
	if seat.controller != "human_local":
		return false
	var humans := 0
	for other in state.players:
		if other.active and not other.finished and other.controller == "human_local":
			humans += 1
	return humans >= 2


func _show_pass() -> void:
	var seat: MatchState.Seat = state.current_seat()
	var layer: Control = _ui_layer.get_node("Pass")
	layer.get_node("Heading").text = "Pass the phone"
	layer.get_node("Detail").text = "It's %s's turn" % seat.name
	layer.visible = true
	dice.armed = false


func _ack_pass() -> void:
	_block_pass = true
	_ui_layer.get_node("Pass").visible = false
	_turn(_gen)


## Used by the dice clip so the banner and the glowing home match the colour that is rolling.
func present_turn(color_i: int) -> void:
	if state == null:
		return
	for i in state.players.size():
		if int(state.players[i].color) == color_i:
			state.current = i
			break
	var seat: MatchState.Seat = state.current_seat()
	_banner("%s's turn — tap the dice" % _color_name(seat), _die_color(seat.color))
	board.glow_color = seat.color
	dice.set_turn_color(_die_color(seat.color))
	for i in 4:
		var tag := get_node_or_null("Tag%d" % i) as Control
		if tag != null:
			tag.queue_redraw()


func _do_roll(gen: int) -> void:
	_awaiting_roll = false
	dice.armed = false
	_undo = {}
	var roller := state.current
	var info := RulesEngine.roll(state)
	if not bool(info.get("ok", false)):
		_status.text = "Couldn't roll"
		return
	Session.save_match(state)
	_refresh()
	# roll() may already have handed the turn on. The tumble still belongs to the roller.
	var rolling: MatchState.Seat = state.players[roller]
	dice.set_turn_color(_die_color(rolling.color))
	_banner("%s's turn" % _color_name(rolling), _die_color(rolling.color))
	board.glow_color = rolling.color
	await dice.animate_to(int(info.roll))
	if not is_instance_valid(self) or gen != _gen:
		return
	_buzz(12)
	var seat: MatchState.Seat = state.players[roller]
	if int(info.roll) == 6:
		_bubble("dice", _above(board.base_center(rolling.color), board.cell_size * 1.6))
		Session.pulse("bonus")
	if bool(info.forfeit):
		_banner("Three sixes — turn passed", Color("c4553a"))
		await _pause(1.0, gen)
	elif not bool(info.has_moves):
		_banner("No move — you need a 6 to leave base" if int(info.roll) != 6 else "No move", Color("c4553a"))
		if _bot_emoji(seat) and int(info.roll) <= 2 and randf() < 0.4:
			_emoji(state.current, "😅")
		await _pause(0.4, gen)
	if gen != _gen:
		return
	_turn(gen)


func _on_dice() -> void:
	if not _awaiting_roll or _paused:
		return
	_awaiting_roll = false
	_do_roll(_gen)


func _do_move(gen: int) -> void:
	_legal = RulesEngine.legal_moves(state)
	if _legal.is_empty():
		RulesEngine.abandon_move(state)
		_turn(gen)
		return
	_awaiting_move = true
	_choice = -1
	board.show_moves(state, _legal)
	var seat: MatchState.Seat = state.current_seat()
	_drop_controller()
	_controller = PlayerController.make(seat)
	_controller.move_ready.connect(_on_choice)
	if seat.controller == "bot":
		var think := Session.step_time() * (1.5 if _legal.size() == 1 else 2.4)
		_banner("%s is choosing…" % _color_name(seat), _die_color(seat.color))
		await _pause(think, gen)
		if not is_instance_valid(self) or gen != _gen:
			return
		_controller.begin(state, _legal)
	elif seat.controller == "human_local":
		_banner("Rolled %d — tap a glowing pawn" % state.roll, Session.theme.color_of(seat.color) if Session.theme != null else Color.WHITE)
		_controller.begin(state, _legal)
		if _same_outcome(_legal) or _legal.size() == 1:
			await _pause(0.5, gen)
			if is_instance_valid(self) and gen == _gen and _choice < 0 and _controller is HumanController:
				(_controller as HumanController).submit(0)
	else:
		_status.text = "Waiting for the other player"
		_controller.begin(state, _legal)
	while is_instance_valid(self) and _choice < 0 and gen == _gen:
		await get_tree().process_frame
	if not is_instance_valid(self) or gen != _gen or _choice < 0 or _choice >= _legal.size():
		return
	var move: Dictionary = _legal[_choice]
	_awaiting_move = false
	await _animate(move, gen)
	if gen != _gen:
		return
	_turn(gen)


func _on_choice(index: int) -> void:
	_choice = index


func _on_token(seat_i: int, token_i: int) -> void:
	if not _awaiting_move or _choice >= 0 or not (_controller is HumanController):
		return
	for i in _legal.size():
		if int(_legal[i].seat) == seat_i and int(_legal[i].token) == token_i:
			(_controller as HumanController).submit(i)
			return


func _animate(move: Dictionary, gen: int) -> void:
	if _humans() >= 2:
		_undo = state.to_dict()
	else:
		_undo = {}
	board.clear_moves(state)
	var seat_i := int(move.seat)
	var token_i := int(move.token)
	var from_p := int(move.from)
	var rolled := state.roll
	var result := RulesEngine.apply(state, move)
	if not bool(result.get("ok", false)):
		board.clear_moves(state)
		return
	Session.save_match(state)
	var seat: MatchState.Seat = state.players[seat_i]
	var pawn := board.pawn(seat_i, token_i)
	pawn.visible = true
	pawn.z_index = 30
	pawn.stack_count = 0
	var from_anchor := pawn.anchor_point()
	pawn.apply_scale(board.solo_scale())
	pawn.place_at(from_anchor)
	var pts := board.route_pixels(seat.color, from_p, int(move.to), token_i)
	if not pts.is_empty():
		pts[0] = from_anchor
	for i in range(1, pts.size()):
		await _glide(pawn, pts[i - 1], pts[i], Session.step_time(), board.cell_size * 0.28)
		if gen != _gen or not is_instance_valid(self):
			return
		if Session.audio != null:
			Session.audio.play("step")
	pawn.scale = Vector2(1.14, 0.82)
	await get_tree().create_timer(0.08).timeout
	if is_instance_valid(pawn):
		pawn.scale = Vector2.ONE
	for hit in result.captures:
		var victim := board.pawn(int(hit.seat), int(hit.token))
		victim.visible = true
		var from_victim := victim.anchor_point()
		victim.apply_scale(board.solo_scale())
		victim.place_at(from_victim)
		var back := board.pixel_for(state.players[int(hit.seat)].color, -1, int(hit.token))
		if Session.audio != null:
			Session.audio.play("capture")
		await _glide(victim, from_victim, back, 0.34, board.cell_size * 0.85)
	if result.captures.size() > 0:
		var victim_seat := int(result.captures[0].seat)
		var victim_token := int(result.captures[0].token)
		_bubble("devil", _above_pawn(pawn))
		var victim := board.pawn(victim_seat, victim_token)
		_bubble("cry", _above_pawn(victim))
		_play_react_sound("cut")
	if bool(result.get("player_finished", false)):
		_bubble("trophy", _above_pawn(pawn))
		_play_react_sound("win")
	elif bool(result.reached_home):
		Session.pulse("home")
		_bubble("home", _above_pawn(pawn))
		_play_react_sound("home")
	elif from_p < 0:
		Session.pulse("hop")
		_bubble("rocket", _above_pawn(pawn))
		_play_react_sound("hop")
	elif int(move.to) <= BoardGeometry.LAST_TRACK and BoardGeometry.is_star(BoardGeometry.global_index(seat.color, int(move.to))):
		Session.pulse("safe")
		_bubble("star", _above_pawn(pawn))
		_play_react_sound("safe")
	elif rolled == 6 and bool(result.bonus) and Session.audio != null:
		Session.audio.play("bonus")
	if bool(result.bonus) or result.captures.size() > 0:
		_buzz(14)
	pawn.z_index = 1
	_refresh()


func _glide(pawn: Control, a: Vector2, b: Vector2, dur: float, lift: float) -> void:
	var tween := create_tween()
	tween.tween_method(_along.bind(pawn, a, b, lift), 0.0, 1.0, maxf(dur, 0.02))
	await tween.finished


func _along(t: float, pawn: Control, a: Vector2, b: Vector2, lift: float) -> void:
	if not is_instance_valid(pawn):
		return
	var at := a.lerp(b, t) + Vector2(0, -sin(t * PI) * lift)
	if pawn is PawnToken:
		(pawn as PawnToken).place_at(at)
	else:
		pawn.position = at - pawn.size * 0.5


func _center_of(pawn: Control) -> Vector2:
	if pawn is PawnToken:
		return (pawn as PawnToken).anchor_point()
	return pawn.position + pawn.size * 0.5


func _refresh() -> void:
	if state == null:
		return
	for card in cards:
		card.refresh(state, state.current)
	if not _awaiting_move:
		board.clear_moves(state)
	var seat: MatchState.Seat = state.current_seat()
	if Session.theme != null:
		dice.set_turn_color(_die_color(seat.color))
		_banner(_banner_for(seat), _die_color(seat.color))
		board.glow_color = seat.color
	var undo: Control = get_node("Undo")
	undo.visible = not _undo.is_empty() and _humans() >= 2 and state.phase == MatchState.PHASE_ROLL
	_rule.text = "Out on a 6" if state.rules.leave_base == RulesConfig.SIX_ONLY else "Out on 1 or 6"


func _finish() -> void:
	_awaiting_roll = false
	_awaiting_move = false
	dice.armed = false
	Session.save_match(state)
	if Session.audio != null:
		Session.audio.play("win")
	_buzz(30)
	match_over.emit(state)


func _pause(seconds: float, gen: int) -> void:
	var left := seconds
	while left > 0.0:
		if _skip:
			_skip = false
			return
		var slice := minf(0.05, left)
		await get_tree().create_timer(slice).timeout
		if gen != _gen or not is_instance_valid(self):
			return
		left -= slice


func _open_pause() -> void:
	if _ui_layer.get_node("Pass").visible:
		return
	_paused = true
	_layout()
	_sync_toggles()
	get_tree().paused = true
	_ui_layer.get_node("PauseOverlay").visible = true


func _close_pause() -> void:
	_paused = false
	get_tree().paused = false
	_ui_layer.get_node("PauseOverlay").visible = false


func _leave() -> void:
	_gen += 1
	get_tree().paused = false
	_paused = false
	if state != null and state.phase != MatchState.PHASE_OVER:
		Session.save_match(state)
	exit_to_menu.emit()


func _drop_controller() -> void:
	if _controller != null:
		_controller.cancel()
		_controller = null


func _emoji(seat_i: int, text: String) -> void:
	if seat_i >= 0 and seat_i < cards.size():
		cards[seat_i].show_emoji(text)


func _bot_emoji(seat: MatchState.Seat) -> bool:
	return seat.controller == "bot" and bool(Session.settings.get("emoji", true))


func _restart() -> void:
	_gen += 1
	_paused = false
	get_tree().paused = false
	restart_match.emit()


func _buzz(ms: int) -> void:
	if not bool(Session.settings.get("vibrate", true)):
		return
	Input.vibrate_handheld(ms)


func _input(event: InputEvent) -> void:
	if _paused or state == null:
		return
	var tap := false
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tap = true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		tap = true
	if not tap:
		return
	if state.current_seat().controller == "bot":
		_skip = true
		return
	var at := (event as InputEventMouse).position if event is InputEventMouse else (event as InputEventScreenTouch).position
	if _awaiting_roll and (dice.get_global_rect().has_point(at) or board.felt_rect().has_point(at)):
		_on_dice()
		get_viewport().set_input_as_handled()


func _banner(text: String, color: Color) -> void:
	var title: Label = get_node("Title")
	title.text = text
	_banner_color = color
	title.add_theme_color_override("font_color", Color(0.99, 0.96, 0.90))
	title.add_theme_color_override("font_outline_color", Color(0.22, 0.10, 0.05))
	title.add_theme_constant_override("outline_size", 0)
	_fit_banner()
	var bar: Control = get_node_or_null("Bar")
	if bar != null:
		bar.queue_redraw()


func _fit_banner() -> void:
	var title: Label = get_node("Title")
	var font := title.get_theme_font("font")
	if font == null:
		font = ThemeDB.fallback_font
	var max_w := title.size.x - 6.0
	var font_size := 36
	if max_w > 40.0 and not title.text.is_empty():
		while font_size > 16 and font.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_w:
			font_size -= 1
	title.add_theme_font_size_override("font_size", font_size)


func _banner_for(seat: MatchState.Seat) -> String:
	if state.phase == MatchState.PHASE_ROLL and seat.controller == "human_local":
		return "%s's turn — tap the dice" % _color_name(seat)
	if state.phase == MatchState.PHASE_MOVE and seat.controller == "human_local":
		return "Rolled %d — tap a glowing pawn" % state.roll
	return "%s's turn" % _color_name(seat)


func _color_name(seat: MatchState.Seat) -> String:
	return ["Red", "Green", "Yellow", "Blue"][clampi(seat.color, 0, 3)]


func _die_color(color_i: int) -> Color:
	var cols := [Color("cc2b23"), Color("2b913d"), Color("f2b719"), Color("2860c6")]
	return cols[clampi(color_i, 0, 3)]


func _humans() -> int:
	var n := 0
	if state == null:
		return 0
	for seat in state.players:
		if seat.active and seat.controller == "human_local":
			n += 1
	return n


func _same_outcome(moves: Array) -> bool:
	if moves.size() < 2:
		return false
	var dest := int(moves[0].to)
	for move in moves:
		if int(move.to) != dest:
			return false
	return true


func _color_active(color_i: int) -> bool:
	if state == null:
		return true
	for seat in state.players:
		if int(seat.color) == color_i:
			return seat.active
	return true


func _bubble(kind: String, at: Vector2) -> void:
	if not bool(Session.settings.get("emoji", true)) or _reaction == null:
		return
	_reaction.show_at(kind, at)


func _above_pawn(pawn: Control) -> Vector2:
	if pawn is PawnToken:
		var token := pawn as PawnToken
		return token.anchor_point() + Vector2(0, -token.size.y * 0.92)
	return pawn.position


func _above(at: Vector2, lift: float) -> Vector2:
	return at + Vector2(0, -lift)


func _play_react_sound(kind: String) -> void:
	if Session.audio == null:
		return
	match kind:
		"cut":
			Session.audio.play("slap")
			Session.audio.play("capture")
			Session.pulse("slap")
		"win":
			Session.audio.play("win")
		"home":
			Session.audio.play("home")
		"safe":
			Session.audio.play("safe")
		"hop":
			Session.audio.play("hop")
		_:
			Session.audio.play("bonus")


func _undo_move() -> void:
	if _undo.is_empty():
		return
	state = MatchState.from_dict(_undo)
	_undo = {}
	_gen += 1
	_awaiting_roll = false
	_awaiting_move = false
	_refresh()
	_kick()


func _sync_toggles() -> void:
	var layer: Node = _ui_layer.get_node("PauseOverlay")
	for spec in [["Sound", "sfx"], ["Music", "music"], ["Haptics", "vibrate"]]:
		var button := layer.get_node(spec[0]) as WoodButton
		if button == null:
			continue
		button.text = spec[0]
		button.switch_on = 1 if bool(Session.settings.get(spec[1], true)) else 0
		button.queue_redraw()


func _toggle_setting(key: String, button: WoodButton) -> void:
	Session.settings[key] = not bool(Session.settings.get(key, true))
	button.text = button.name
	button.switch_on = 1 if bool(Session.settings[key]) else 0
	button.queue_redraw()
	Session.save_settings()
	if Session.audio != null:
		Session.audio.set_sfx(bool(Session.settings.sfx))
		Session.audio.set_music(bool(Session.settings.music))


func _show_help() -> void:
	if _help != null and is_instance_valid(_help):
		_help.queue_free()
		_help = null
		return
	_help = Control.new()
	_help.set_anchors_preset(Control.PRESET_FULL_RECT)
	_help.mouse_filter = Control.MOUSE_FILTER_STOP
	_help.process_mode = Node.PROCESS_MODE_ALWAYS
	_help.z_index = 10
	_help.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_show_help()
	)
	_ui_layer.add_child(_help)
	_help.position = Vector2.ZERO
	_help.size = get_viewport_rect().size
	var lines := "How to play\n\nRoll a 6 to leave base.\nStars and starts are safe.\nA 6, a capture, or getting home earns another roll.\nThree sixes can cancel the turn if that rule is on.\n\nTap anywhere to close."
	var label := Label.new()
	label.text = lines
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 36)
	if Session.theme != null:
		label.add_theme_color_override("font_color", Session.theme.ink)
	_help.add_child(label)
	label.position = Vector2(80, size.y * 0.18)
	label.size = Vector2(size.x - 160, size.y * 0.6)
	Session.apply_font(_help)
	_help.draw.connect(func() -> void:
		_help.draw_rect(Rect2(Vector2.ZERO, _help.size), Color(0.96, 0.91, 0.84, 0.96))
	)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _paused:
				_close_pause()
			else:
				_open_pause()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_on_dice()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _paused:
			get_tree().paused = false
