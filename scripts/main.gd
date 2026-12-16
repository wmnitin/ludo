extends Control

var screen: Control


func _ready() -> void:
	if "--shots" in OS.get_cmdline_user_args():
		_shots()
	else:
		show_menu()


func show_menu() -> void:
	var menu := MenuScreen.new()
	menu.play_vs.connect(func() -> void: show_setup("vs"))
	menu.pass_play.connect(func() -> void: show_setup("pass"))
	menu.settings.connect(_open_settings)
	menu.continue_game.connect(_continue)
	_swap(menu)


func show_setup(kind: String) -> void:
	var setup := SetupScreen.new()
	setup.back.connect(show_menu)
	setup.start_match.connect(_start_match)
	_swap(setup)
	setup.preset(kind)


func show_game(state: MatchState) -> void:
	var game := GameScreen.new()
	game.exit_to_menu.connect(show_menu)
	game.open_settings.connect(_open_settings)
	game.restart_match.connect(_replay)
	game.match_over.connect(_on_match_over)
	_swap(game)
	game.begin(state)


func show_win(state: MatchState) -> void:
	var win := WinScreen.new()
	win.home.connect(show_menu)
	win.replay.connect(_replay)
	_swap(win)
	win.show_result(state)


func _open_settings() -> void:
	var settings := SettingsScreen.new()
	if get_tree().paused:
		settings.process_mode = Node.PROCESS_MODE_ALWAYS
	settings.back.connect(func() -> void:
		settings.queue_free()
	)
	add_child(settings)


func _continue() -> void:
	var state := Session.load_match()
	if state == null:
		show_menu()
		return
	show_game(state)


func _start_match(specs: Array, rules: RulesConfig) -> void:
	var seed := randi()
	if seed == 0:
		seed = 1
	show_game(MatchState.create(rules, specs, seed))


func _replay() -> void:
	if Session.last_specs.is_empty():
		show_setup("vs")
		return
	var seed := randi()
	if seed == 0:
		seed = 1
	show_game(MatchState.create(Session.rules_from_settings(), Session.last_specs, seed))


func _on_match_over(state: MatchState) -> void:
	show_win(state)


func _swap(next: Control) -> void:
	if is_instance_valid(screen):
		screen.hide()
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.queue_free()
	screen = next
	add_child(next)


func _shots() -> void:
	DisplayServer.window_set_size(Vector2i(540, 960))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/previews"))
	show_menu()
	await _settle()
	await _snap("01-home")
	show_setup("vs")
	var setup := screen as SetupScreen
	setup.rows[0].mode = "human_local"
	setup.rows[1].mode = "bot"
	setup.rows[2].mode = "off"
	setup.rows[3].mode = "human_local"
	setup.rows[0].player_name = "Mia"
	setup.rows[1].player_name = "Leo"
	setup.rows[2].player_name = "Finn"
	setup.rows[3].player_name = "Zoe"
	setup.difficulty = BotAI.MEDIUM
	setup.leave_base = RulesConfig.ONE_OR_SIX
	for row in setup.rows:
		row.queue_redraw()
	setup._sync_bars()
	setup._refresh_hint()
	await _settle()
	await _snap("02-setup")
	_open_settings()
	await _settle()
	await _snap("03-settings")
	for child in get_children():
		if child is SettingsScreen:
			child.queue_free()
	await get_tree().process_frame
	show_game(_demo_state())
	await _settle()
	await _snap("04-game")
	show_win(_demo_win())
	await _settle()
	await _snap("05-win")
	get_tree().quit()


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _snap(file_name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var path := "res://docs/previews/%s.png" % file_name
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())


func _demo_state() -> MatchState:
	var rules := RulesConfig.new()
	rules.leave_base = RulesConfig.SIX_ONLY
	var specs: Array = []
	for i in 4:
		specs.append({
			"active": true,
			"controller": "human_local" if i == 0 else "bot",
			"name": Names.default_for(i),
			"difficulty": BotAI.MEDIUM,
			"personality": i % 3,
			"avatar": i,
		})
	var state := MatchState.create(rules, specs, 5)
	state.current = 0
	state.phase = MatchState.PHASE_ROLL
	state.roll = 5
	# Painted stars sit on the art safe cells, one step ahead of the engine's
	# safe indices. These progress values stand on those stars, plus a pair
	# and a full yard, so the shot can be compared with the approved preview.
	_set_progress(state, 0, [1, 1, 9, -1])
	_set_progress(state, 1, [1, -1, -1, -1])
	_set_progress(state, 2, [1, -1, -1, -1])
	_set_progress(state, 3, [-1, -1, -1, -1])
	return state


func _demo_win() -> MatchState:
	var state := _demo_state()
	state.phase = MatchState.PHASE_OVER
	state.roll = 0
	state.ranks = [0, 1, 2, 3]
	for i in 4:
		state.players[i].rank = i + 1
		state.players[i].finished = i == 0
		if i == 0:
			_set_progress(state, i, [57, 57, 57, 57])
	return state


func _set_progress(state: MatchState, seat_i: int, values: Array) -> void:
	for i in 4:
		state.players[seat_i].progress[i] = int(values[i])
