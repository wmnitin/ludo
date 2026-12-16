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
		dice.face = state.roll
		dice.queue_redraw()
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
	title.text = "Ludo"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 52)
	if Session.theme != null:
		title.add_theme_color_override("font_color", Session.theme.ink)
	add_child(title)
	var pause := WoodButton.new()
	pause.name = "Pause"
	pause.glyph = "pause"
	pause.pressed.connect(_open_pause)
	add_child(pause)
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
	for i in 4:
		var card := PlayerCard.new()
		card.seat_index = i
		add_child(card)
		cards.append(card)
	board = BoardView.new()
	board.token_pressed.connect(_on_token)
	add_child(board)
	dice = DiceView.new()
	dice.roll_requested.connect(_on_dice)
	add_child(dice)
	var tray := Control.new()
	tray.name = "Tray"
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tray_tex = load("res://assets/board3d/die-tray.png")
	tray.draw.connect(_draw_tray)
	add_child(tray)
	move_child(tray, dice.get_index())
	_build_overlay("Pass", "Pass the phone", "Continue", _ack_pass)
	_build_overlay("PauseOverlay", "Paused", "Resume", _close_pause)
	Session.apply_font(self)
	_plain_on_linen(_status)
	_plain_on_linen(_rule)
	_plain_on_linen(title)
	_status.visible = false
	_rule.visible = false


func _build_overlay(node_name: String, title: String, button_text: String, action: Callable) -> void:
	var layer := Control.new()
	layer.name = node_name
	layer.visible = false
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.draw.connect(func() -> void:
		if Session.theme != null:
			layer.draw_rect(Rect2(Vector2.ZERO, layer.size), Color(Session.theme.linen, 0.94))
	)
	add_child(layer)
	var heading := Label.new()
	heading.name = "Heading"
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	if Session.theme != null:
		heading.add_theme_color_override("font_color", Session.theme.ink)
	layer.add_child(heading)
	var detail := Label.new()
	detail.name = "Detail"
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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


func _plain_on_linen(label: Label) -> void:
	label.add_theme_constant_override("outline_size", 0)
	if Session.theme != null:
		label.add_theme_color_override("font_color", Session.theme.ink)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0 or board == null:
		return
	WoodDraw.fit_linen(self)
	var inset := SafeArea.insets(self)
	var left := maxf(inset.x, 14.0)
	var right := maxf(inset.z, 14.0)
	var top := maxf(inset.y, 8.0)
	var bottom_inset := maxf(inset.w, 10.0)
	var width := vp.x - left - right
	var gap := 8.0
	var header_h := clampf(vp.y * 0.044, 62.0, 84.0)
	var avail_h := vp.y - top - bottom_inset
	var plate := (width - gap * 2.0) / 3.2
	var board_s := width
	var block := header_h + gap * 3.0 + plate * 2.0 + board_s
	if block > avail_h:
		board_s = maxf(280.0, avail_h - header_h - gap * 3.0 - plate * 2.0)
		plate = minf(plate, (board_s - gap * 2.0) / 3.2)
		block = header_h + gap * 3.0 + plate * 2.0 + board_s
	var y := top + maxf(0.0, (avail_h - block) * 0.5)
	var bar: Control = get_node("Bar")
	bar.position = Vector2(left, y)
	bar.size = Vector2(width, header_h)
	bar.queue_redraw()
	var pause: Control = get_node("Pause")
	var pause_s := header_h - 16.0
	pause.position = Vector2(left + 10.0, y + 8.0)
	pause.size = Vector2(pause_s, pause_s)
	var title: Control = get_node("Title")
	title.position = bar.position
	title.size = bar.size
	y += header_h + gap
	var board_x := left + (width - board_s) * 0.5
	cards[0].position = Vector2(board_x, y)
	cards[0].size = Vector2(plate, plate)
	cards[1].position = Vector2(board_x + board_s - plate, y)
	cards[1].size = cards[0].size
	y += plate + gap
	board.position = Vector2(board_x, y)
	board.size = Vector2(board_s, board_s)
	y += board_s + gap
	cards[3].position = Vector2(board_x, y)
	cards[3].size = Vector2(plate, plate)
	cards[2].position = Vector2(board_x + board_s - plate, y)
	cards[2].size = cards[3].size
	var tray: Control = get_node("Tray")
	tray.size = Vector2(plate, plate)
	tray.position = Vector2(board_x + (board_s - plate) * 0.5, y)
	var dice_size := plate * 0.80
	dice.size = Vector2(dice_size, dice_size)
	dice.position = tray.position + (tray.size - dice.size) * 0.5
	tray.queue_redraw()
	_layout_overlay("Pass")
	_layout_overlay("PauseOverlay")
	if state != null:
		board.clear_moves(state)
		if _awaiting_move:
			board.show_moves(state, _legal)


func _layout_overlay(node_name: String) -> void:
	var layer: Control = get_node(node_name)
	layer.position = Vector2.ZERO
	layer.size = size
	var heading: Control = layer.get_node("Heading")
	heading.position = Vector2(0, size.y * 0.28)
	heading.size = Vector2(size.x, 70)
	var detail: Control = layer.get_node("Detail")
	detail.position = Vector2(40, size.y * 0.38)
	detail.size = Vector2(size.x - 80, 80)
	var button: Control = layer.get_node("Action")
	var width := minf(640.0, size.x - 120.0)
	button.position = Vector2((size.x - width) * 0.5, size.y * 0.52)
	button.size = Vector2(width, 100)
	if layer.has_node("Restart"):
		var restart: Control = layer.get_node("Restart")
		restart.position = Vector2(button.position.x, button.position.y + 120)
		restart.size = button.size
		var home: Control = layer.get_node("Home")
		home.position = Vector2(button.position.x, restart.position.y + 120)
		home.size = button.size


func _draw_bar() -> void:
	var bar: Control = get_node("Bar")
	if Session.theme == null:
		return
	WoodDraw.panel(bar, Rect2(Vector2.ZERO, bar.size), bar.size.y * 0.42, Session.theme, false, Color(0.62, 0.42, 0.24, 0.28))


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
		_status.text = "%s is thinking…" % seat.name
		await _pause(randf_range(0.55, 1.2), gen)
		if gen != _gen:
			return
	if state.phase == MatchState.PHASE_ROLL:
		if seat.controller != "human_local":
			_do_roll(gen)
		else:
			_awaiting_roll = true
			dice.armed = true
			_status.text = "Tap the dice"
		return
	if state.phase == MatchState.PHASE_MOVE:
		_do_move(gen)


func _should_pass() -> bool:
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
	var layer: Control = get_node("Pass")
	layer.get_node("Heading").text = "Pass the phone"
	layer.get_node("Detail").text = "It's %s's turn" % seat.name
	layer.visible = true
	dice.armed = false


func _ack_pass() -> void:
	_block_pass = true
	get_node("Pass").visible = false
	_turn(_gen)


func _do_roll(gen: int) -> void:
	_awaiting_roll = false
	dice.armed = false
	var roller := state.current
	var info := RulesEngine.roll(state)
	if not bool(info.get("ok", false)):
		_status.text = "Couldn't roll"
		return
	Session.save_match(state)
	_refresh()
	await dice.animate_to(int(info.roll))
	if not is_instance_valid(self) or gen != _gen:
		return
	_buzz(12)
	var seat: MatchState.Seat = state.players[roller]
	if bool(info.forfeit):
		_status.text = "Three sixes — turn passed"
		await _pause(0.7, gen)
	elif not bool(info.has_moves):
		_status.text = "No move"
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
		var think := randf_range(0.35, 0.7) if _legal.size() == 1 else randf_range(0.6, 1.6)
		_status.text = "%s is choosing…" % seat.name
		await _pause(think, gen)
		if not is_instance_valid(self) or gen != _gen:
			return
		_controller.begin(state, _legal)
	elif seat.controller == "human_local":
		_status.text = "Tap a highlighted pawn"
		_controller.begin(state, _legal)
		if _legal.size() == 1:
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
		if _bot_emoji(state.players[int(hit.seat)]) and randf() < 0.7:
			_emoji(int(hit.seat), "😮")
	if result.captures.size() > 0 and _bot_emoji(seat) and randf() < 0.55:
		_emoji(seat_i, "😄")
	if bool(result.reached_home):
		if Session.audio != null:
			Session.audio.play("home")
		if _bot_emoji(seat):
			_emoji(seat_i, "🎉")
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
		dice.turn_color = Session.theme.color_of(seat.color)
		dice.queue_redraw()
	if _status.text == "":
		_status.text = "%s's turn" % seat.name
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
	await get_tree().create_timer(seconds).timeout
	if gen != _gen:
		return


func _open_pause() -> void:
	if get_node("Pass").visible:
		return
	_paused = true
	get_tree().paused = true
	get_node("PauseOverlay").visible = true


func _close_pause() -> void:
	_paused = false
	get_tree().paused = false
	get_node("PauseOverlay").visible = false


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
