extends Control

var screen: Control


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	if "--tags" in OS.get_cmdline_user_args():
		_tag_shots()
	elif "--dice" in OS.get_cmdline_user_args():
		_dice_clip()
	elif "--review" in OS.get_cmdline_user_args():
		_review()
	elif "--shots" in OS.get_cmdline_user_args():
		_shots()
	elif "--v126" in OS.get_cmdline_user_args():
		_v126()
	elif "--fonts" in OS.get_cmdline_user_args():
		_font_preview()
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
	win.change_players.connect(func() -> void: show_setup("pass" if _humans_in_last() >= 2 else "vs"))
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


func _humans_in_last() -> int:
	var n := 0
	for spec in Session.last_specs:
		if str(spec.get("controller", "")) == "human_local":
			n += 1
	return n


func _on_match_over(state: MatchState) -> void:
	show_win(state)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_go_back()


func _go_back() -> void:
	if screen is GameScreen:
		(screen as GameScreen)._open_pause()
		return
	if screen is SetupScreen or screen is WinScreen or screen is SettingsScreen:
		show_menu()
		return
	get_tree().quit()


func _swap(next: Control) -> void:
	if is_instance_valid(screen):
		screen.hide()
		screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		screen.queue_free()
	screen = next
	add_child(next)


func _review() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DisplayServer.window_set_size(Vector2i(1080, 1920))
	var out := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(out)
	for _i in 2:
		await get_tree().process_frame
	show_menu()
	await _settle()
	_snap_abs(out + "/review-home.png")
	show_setup("vs")
	await _settle()
	_snap_abs(out + "/review-setup.png")
	show_game(_review_green_state())
	for _i in 8:
		await get_tree().process_frame
	await _settle()
	_snap_abs(out + "/review-green.png")
	var green_game := screen as GameScreen
	print("tap-ready armed=", green_game.dice.armed, " awaiting=", green_game._awaiting_roll)
	green_game.dice.record_clip = false
	green_game._on_dice()
	var spun := false
	for _i in 20:
		await get_tree().process_frame
		if green_game.dice._spinning:
			spun = true
	while green_game.dice._spinning:
		await get_tree().process_frame
	print("after-tap phase=", green_game.state.phase, " roll=", green_game.state.roll, " face=", green_game.dice.face, " spun=", spun)
	show_game(_review_move_state())
	var move_game := screen as GameScreen
	await _wait_highlights(move_game)
	_snap_abs(out + "/review-move.png")
	_snap_abs(out + "/review-red-move.png")
	show_game(_review_star_state())
	var star_game := screen as GameScreen
	await _wait_highlights(star_game)
	_snap_abs(out + "/review-star.png")
	var board_game := screen as GameScreen
	board_game.dice.visible = false
	board_game._reaction.show_at("devil", board_game.board.base_center(0) + Vector2(0, -80))
	board_game._reaction.show_at("cry", board_game.board.base_center(3) + Vector2(0, -80))
	await get_tree().create_timer(0.25).timeout
	_snap_abs(out + "/review-cut.png")
	board_game._reaction.show_at("star", board_game.board.base_center(1) + Vector2(0, -80))
	await get_tree().create_timer(0.2).timeout
	_snap_abs(out + "/review-dance.png")
	board_game.dice.visible = true
	board_game._open_pause()
	await _settle()
	_snap_abs(out + "/review-pause.png")
	board_game._close_pause()
	show_win(_demo_win())
	await _settle()
	_snap_abs(out + "/review-win.png")
	_dice_clip()
	get_tree().quit()


func _dice_clip() -> void:
	# Dice tumble, four colours, frames saved by DiceView.
	DisplayServer.window_set_size(Vector2i(1080, 1920))
	for _i in 2:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute("/tmp/dieframes")
	for old in DirAccess.open("/tmp/dieframes").get_files():
		DirAccess.open("/tmp/dieframes").remove(old)
	show_game(_demo_state())
	await _settle()
	var live := screen as GameScreen
	live.dice.record_clip = true
	live.dice._frame_i = 0
	# Seeds chosen for a long slide, a clear first hop, and a path that stays inside the tray.
	var rolls := [[0, 6, 670], [1, 3, 759], [2, 5, 26], [3, 2, 683]]
	for spec in rolls:
		live.present_turn(int(spec[0]))
		await live.dice.animate_to(int(spec[1]), int(spec[2]))
	get_tree().quit()


func _tag_shots() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(out)
	var sizes: Array[Vector2i] = [Vector2i(1080, 2400)]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			sizes = [Vector2i(int(parts[0]), int(parts[1]))]
	for wh in sizes:
		DisplayServer.window_set_size(wh)
		for _i in 3:
			await get_tree().process_frame
		var suffix := str(wh.y)
		show_game(_review_green_state())
		await _settle()
		_measure_tags(screen as GameScreen, "green-" + suffix)
		_snap_abs(out + "/review-green-%s.png" % suffix)
		show_game(_review_move_state())
		await _wait_highlights(screen as GameScreen)
		_measure_tags(screen as GameScreen, "red-move-" + suffix)
		_snap_abs(out + "/review-red-move-%s.png" % suffix)
		var yellow := _demo_state()
		yellow.current = 2
		yellow.phase = MatchState.PHASE_ROLL
		yellow.players[2].controller = "human_local"
		show_game(yellow)
		await _settle()
		_measure_tags(screen as GameScreen, "yellow-" + suffix)
		_snap_abs(out + "/review-yellow-%s.png" % suffix)
		var board := (screen as GameScreen).board
		print("board-zoom=", snapped(board.zoom(), 0.001), " h=", wh.y)
		print("frame-left=", snapped(board.corner("bl").x, 0.1), " frame-right=", snapped(board.corner("br").x, 0.1), " view=", get_viewport_rect().size)
	get_tree().quit()


func _measure_tags(game: GameScreen, label: String) -> void:
	var names := ["Red", "Green", "Yellow", "Blue"]
	print("measure ", label)
	var first: Vector2 = (game.get_node("Tag0") as Control).size
	for i in 4:
		var tag := game.get_node("Tag%d" % i) as Control
		var base := game.board.base_center(i)
		var tag_cx := tag.position.x + tag.size.x * 0.5
		print("  ", names[i], " tag_cx=", snapped(tag_cx, 0.1), " base_cx=", snapped(base.x, 0.1), " dx=", snapped(tag_cx - base.x, 0.1), " size=", snapped(tag.size.x, 0.1), "x", snapped(tag.size.y, 0.1), " y=", snapped(tag.position.y, 0.1), " same=", tag.size.is_equal_approx(first))


func _review_green_state() -> MatchState:
	var state := _demo_state()
	state.current = 1
	state.phase = MatchState.PHASE_ROLL
	state.players[1].controller = "human_local"
	return state


func _wait_highlights(game: GameScreen) -> void:
	for _i in 45:
		await get_tree().process_frame
		if game != null and game._awaiting_move and not game.board._highlight.is_empty():
			break
	await _settle()


func _review_star_state() -> MatchState:
	var state := _demo_state()
	state.phase = MatchState.PHASE_MOVE
	state.roll = 3
	# Red progress 5 plus a roll of 3 lands on the painted star.
	_set_progress(state, 0, [5, -1, -1, -1])
	_set_progress(state, 1, [-1, -1, -1, -1])
	_set_progress(state, 2, [-1, -1, -1, -1])
	_set_progress(state, 3, [-1, -1, -1, -1])
	return state


func _review_move_state() -> MatchState:
	var state := _demo_state()
	state.phase = MatchState.PHASE_MOVE
	state.roll = 3
	# Red progress 5 lands on the star (SAFE). Progress 15 lands on green (CAPTURE).
	_set_progress(state, 0, [5, 15, -1, -1])
	_set_progress(state, 1, [5, -1, -1, -1])
	_set_progress(state, 2, [-1, -1, -1, -1])
	_set_progress(state, 3, [-1, -1, -1, -1])
	return state


func _snap_abs(path: String) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	print("saved ", path, " ", image.get_width(), "x", image.get_height())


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
	# Progress 0 is the painted start star: a token that has just left base.
	_set_progress(state, 0, [0, -1, -1, -1])
	_set_progress(state, 1, [-1, -1, -1, -1])
	_set_progress(state, 2, [-1, -1, -1, -1])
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
			_set_progress(state, i, [BoardGeometry.FINISH, BoardGeometry.FINISH, BoardGeometry.FINISH, BoardGeometry.FINISH])
	return state


func _set_progress(state: MatchState, seat_i: int, values: Array) -> void:
	for i in 4:
		state.players[seat_i].progress[i] = int(values[i])


func _two_player() -> MatchState:
	var rules := RulesConfig.new()
	rules.leave_base = RulesConfig.SIX_ONLY
	var specs: Array = []
	for i in 4:
		var on := i <= 1
		specs.append({
			"active": on,
			"controller": "human_local" if on else "off",
			"name": ["Red", "Green", "Yellow", "Blue"][i],
			"difficulty": BotAI.MEDIUM,
			"personality": i,
			"avatar": i,
		})
	var state := MatchState.create(rules, specs, 11)
	state.current = 0
	state.phase = MatchState.PHASE_MOVE
	state.roll = 6
	_set_progress(state, 0, [5, -1, -1, -1])
	_set_progress(state, 1, [-1, -1, -1, -1])
	return state


func _v126() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1080, 2400))
	for _i in 3:
		await get_tree().process_frame
	show_setup("vs")
	var setup := screen as SetupScreen
	setup.rows[0].mode = "human_local"
	setup.rows[1].mode = "human_local"
	setup.rows[2].mode = "off"
	setup.rows[3].mode = "off"
	setup.rows[0].player_name = "Red"
	setup.rows[1].player_name = "Green"
	setup.rows[2].player_name = "Yellow"
	setup.rows[3].player_name = "Blue"
	for row in setup.rows:
		row.queue_redraw()
	setup._sync_bars()
	setup._refresh_hint()
	await _settle()
	_snap_abs(out + "/review-setup-2400.png")
	var state := _two_player()
	show_game(state)
	var game := screen as GameScreen
	await _wait_highlights(game)
	_snap_abs(out + "/review-ring-2400.png")
	game._bubble("devil", game._above_pawn(game.board.pawn(0, 0)))
	game._bubble("cry", game._above_pawn(game.board.pawn(1, 0)))
	await get_tree().create_timer(0.22).timeout
	_snap_abs(out + "/review-emoji-capture-2400.png")
	var star := _two_player()
	star.phase = MatchState.PHASE_ROLL
	star.roll = 0
	_set_progress(star, 0, [8, -1, -1, -1])
	show_game(star)
	game = screen as GameScreen
	await _settle()
	game._bubble("star", game._above_pawn(game.board.pawn(0, 0)))
	await get_tree().create_timer(0.22).timeout
	_snap_abs(out + "/review-emoji-star-2400.png")
	var left := _two_player()
	left.phase = MatchState.PHASE_ROLL
	left.roll = 0
	_set_progress(left, 0, [0, -1, -1, -1])
	show_game(left)
	game = screen as GameScreen
	await _settle()
	game._bubble("rocket", game._above_pawn(game.board.pawn(0, 0)))
	await get_tree().create_timer(0.22).timeout
	_snap_abs(out + "/review-emoji-leave-2400.png")
	var won := _two_player()
	won.phase = MatchState.PHASE_OVER
	won.roll = 0
	won.ranks = [0, 1]
	won.players[0].finished = true
	won.players[0].rank = 1
	won.players[1].rank = 2
	_set_progress(won, 0, [BoardGeometry.FINISH, BoardGeometry.FINISH, BoardGeometry.FINISH, BoardGeometry.FINISH])
	show_win(won)
	await _settle()
	_snap_abs(out + "/review-win-2400.png")
	show_game(_demo_state())
	await _settle()
	_snap_abs(out + "/review-bases-2400.png")
	await _emoji_clip(out)
	get_tree().quit()


func _emoji_clip(out: String) -> void:
	var dir := "/tmp/emoji-clip"
	DirAccess.make_dir_recursive_absolute(dir)
	var old := DirAccess.open(dir)
	if old != null:
		for name in old.get_files():
			old.remove(name)
	var state := _two_player()
	state.phase = MatchState.PHASE_ROLL
	state.roll = 0
	show_game(state)
	await _settle()
	var game := screen as GameScreen
	var frame := 0
	game.dice.set_turn_color(game._die_color(0))
	game._banner("Red's turn — tap the dice", game._die_color(0))
	game.dice.animate_to(6, 670)
	while game.dice._spinning and frame < 90:
		await get_tree().process_frame
		if frame % 2 == 0:
			_save_clip_frame(dir, frame / 2)
		frame += 1
	game._bubble("dice", game._above(game.board.base_center(0), game.board.cell_size * 1.6))
	for _i in 10:
		await get_tree().process_frame
		_save_clip_frame(dir, frame / 2)
		frame += 2
	game.dice.set_turn_color(game._die_color(1))
	game._banner("Green's turn — tap the dice", game._die_color(1))
	game.board.glow_color = 1
	game.dice.animate_to(3, 759)
	while game.dice._spinning and frame < 220:
		await get_tree().process_frame
		if frame % 2 == 0:
			_save_clip_frame(dir, frame / 2)
		frame += 1
	game._bubble("rocket", game._above_pawn(game.board.pawn(1, 0)))
	game._bubble("star", game._above_pawn(game.board.pawn(0, 0)))
	for _i in 8:
		await get_tree().process_frame
		_save_clip_frame(dir, frame / 2)
		frame += 2
	game._bubble("devil", game._above_pawn(game.board.pawn(0, 0)))
	game._bubble("cry", game._above_pawn(game.board.pawn(1, 1)))
	for _i in 14:
		await get_tree().process_frame
		_save_clip_frame(dir, frame / 2)
		frame += 2
	print("clip-frames", frame / 2)


func _save_clip_frame(dir: String, index: int) -> void:
	var image := get_viewport().get_texture().get_image()
	image.save_png("%s/%04d.png" % [dir, index])


func _load_preview_font(path: String, weight: int) -> Font:
	var file := FontFile.new()
	if file.load_dynamic_font(path) != OK:
		push_error("font " + path)
		return Session.ui_font()
	if weight <= 0:
		return file
	var varied := FontVariation.new()
	varied.base_font = file
	varied.variation_opentype = {0x77676874: weight}
	return varied


func _font_preview() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var out := "/opt/cursor/artifacts"
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1080, 2400))
	for _i in 3:
		await get_tree().process_frame
	var fonts: Array = [
		["fredoka", load("res://assets/fonts/Fredoka-Bold.ttf"), 0],
		["nunito", "/tmp/fonts/Nunito-var.ttf", 800],
		["baloo2", "/tmp/fonts/Baloo2-var.ttf", 800],
		["poppins", "/tmp/fonts/Poppins-SemiBold.ttf", 0],
		["lilita", "/tmp/fonts/LilitaOne-Regular.ttf", 0],
	]
	for spec in fonts:
		var face: Font = spec[1] if spec[1] is Font else _load_preview_font(str(spec[1]), int(spec[2]))
		Session.theme.ui_font = face
		show_setup("vs")
		var setup := screen as SetupScreen
		setup.rows[0].mode = "human_local"
		setup.rows[1].mode = "bot"
		setup.rows[2].mode = "off"
		setup.rows[3].mode = "human_local"
		for row in setup.rows:
			row.queue_redraw()
		setup._sync_bars()
		await _settle()
		_snap_abs(out + "/fonts-%s-setup.png" % str(spec[0]))
		show_game(_demo_state())
		await _settle()
		_snap_abs(out + "/fonts-%s-game.png" % str(spec[0]))
	get_tree().quit()
