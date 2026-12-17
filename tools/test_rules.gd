extends SceneTree

## Headless rules, geometry, bot, and full-game checks.
##   godot --headless --path . --script res://tools/test_rules.gd

var passed := 0
var failures: Array[String] = []


func _init() -> void:
	_geometry()
	_leave_base()
	_movement_and_home()
	_capture_and_safe()
	_extra_rolls_and_sixes()
	_win_modes()
	_stacking_and_exact_flag()
	_serialization()
	_controllers()
	_bot_preferences()
	_bot_games()
	_layout_metrics()
	_dice_colour_guard()
	if failures.is_empty():
		print("ALL CHECKS PASSED (%d)" % passed)
		quit(0)
	else:
		print("FAILED %d of %d" % [failures.size(), failures.size() + passed])
		for item in failures:
			print(" - ", item)
		quit(1)


func _dice_colour_guard() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/ui/dice_view.gd")
	check(src.contains("static func color_change_allowed"), "dice colour guard is defined")
	check(src.contains("return not spinning"), "pip colour must stay put while a roll is spinning")
	check(src.contains("Dice pip colour ignored during a roll"), "a mid-roll colour change is rejected")
	check(src.contains("if not color_change_allowed(_spinning)"), "a refresh during the tumble cannot recolour the pips")


func check(cond: bool, message: String) -> void:
	if cond:
		passed += 1
	else:
		failures.append(message)
		print("FAIL: ", message)


func _geometry() -> void:
	check(BoardGeometry.TRACK.size() == 52, "track has 52 squares")
	var seen := {}
	for i in BoardGeometry.TRACK.size():
		var cell: Vector2i = BoardGeometry.TRACK[i]
		check(cell.x >= 0 and cell.x < 15 and cell.y >= 0 and cell.y < 15, "track cell in bounds %d" % i)
		check(not BoardGeometry.is_yard_cell(cell), "track cell %d is not inside a yard" % i)
		var key := cell.x + cell.y * 15
		check(not seen.has(key), "track cell unique %s" % str(cell))
		seen[key] = true
		var nxt: Vector2i = BoardGeometry.TRACK[posmod(i + 1, 52)]
		check(BoardGeometry.chebyshev(cell, nxt) == 1, "track step %d is a king-move" % i)
	for color in 4:
		var entry: Vector2i = BoardGeometry.track_cell(color, BoardGeometry.LAST_TRACK)
		var first: Vector2i = BoardGeometry.HOME[color][0]
		var straight := absi(entry.x - first.x) + absi(entry.y - first.y)
		check(straight == 1, "home entry is the square directly in front for colour %d" % color)
		check(BoardGeometry.HOME[color].size() == 5, "five home squares for colour %d" % color)
		for step in BoardGeometry.HOME[color].size():
			var home_cell: Vector2i = BoardGeometry.HOME[color][step]
			check(not seen.has(home_cell.x + home_cell.y * 15), "home cell not on the track")
			if step > 0:
				var before: Vector2i = BoardGeometry.HOME[color][step - 1]
				check(BoardGeometry.chebyshev(before, home_cell) == 1, "home column connected")
	for star in BoardGeometry.STAR_INDEX:
		check(BoardGeometry.is_safe(star, true, true), "star is safe")
		check(not BoardGeometry.is_safe(star, true, false), "star safety is configurable")
	for start in BoardGeometry.START_INDEX:
		check(BoardGeometry.is_safe(start, true, true), "start is safe")
		check(not BoardGeometry.is_safe(start, false, true), "start safety is configurable")
	check(not BoardGeometry.is_safe(9, true, true), "an ordinary square is not safe")
	# The whole 15×15 is yards + track + home columns + centre.
	var covered := {}
	for cell in BoardGeometry.TRACK:
		covered[cell.x + cell.y * 15] = true
	for column in BoardGeometry.HOME:
		for cell in column:
			covered[cell.x + cell.y * 15] = true
	for y in 15:
		for x in 15:
			var key := x + y * 15
			if BoardGeometry.is_yard_cell(Vector2i(x, y)):
				check(not covered.has(key), "yard cell is not track or home")
				covered[key] = true
	for y in range(6, 9):
		for x in range(6, 9):
			covered[x + y * 15] = true
	check(covered.size() == 225, "every cell of the 15×15 board has a role, got %d" % covered.size())
	_painted_board()


func _painted_board() -> void:
	var file := FileAccess.open("res://assets/board3d/layout.json", FileAccess.READ)
	check(file != null, "layout.json opens")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	check(parsed is Dictionary, "layout.json parses")
	if not parsed is Dictionary:
		return
	var layout: Dictionary = parsed
	var painted: Array = layout.track
	var safe_indices: Array = layout.safe_indices
	var starts: Dictionary = layout.start_index
	var entries: Dictionary = layout.lane_entry_after_track_index
	var names: Array[String] = ["red", "green", "yellow", "blue"]
	check(painted.size() == BoardGeometry.TRACK.size(), "painted track length matches the engine")
	var safe := {}
	for item in painted:
		var index := int(item.index)
		var cell := Vector2i(int(item.col), int(item.row))
		check(BoardGeometry.TRACK[index] == cell, "track index %d is the painted cell" % index)
		if bool(item.safe):
			safe[index] = true
	check(safe.size() == 8, "the board paints eight safe squares")
	for index in safe_indices:
		check(bool(safe[int(index)]), "safe_indices lists a painted star")
		check(BoardGeometry.is_safe(int(index), true, true), "painted safe index %d is safe in the engine" % int(index))
	for i in BoardGeometry.TRACK_LEN:
		check(BoardGeometry.is_safe(i, true, true) == safe.has(i), "engine safe set matches the painted stars at %d" % i)
	check(BoardGeometry.LAST_TRACK + 1 == 51, "a colour walks 51 track squares, counting its start")
	check(BoardGeometry.HOME_ENTER == BoardGeometry.LAST_TRACK + 1, "the lane starts on the step after the entry square")
	check(BoardGeometry.FINISH == BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN, "the centre follows the five lane squares")
	for color in 4:
		var start_i := int(starts[names[color]])
		var entry_i := int(entries[names[color]])
		var start_cell := Vector2i(int(painted[start_i].col), int(painted[start_i].row))
		var entry_cell := Vector2i(int(painted[entry_i].col), int(painted[entry_i].row))
		check(BoardGeometry.track_cell(color, 0) == start_cell, "colour %d leaves base on its painted start star" % color)
		check(BoardGeometry.is_start(start_i), "painted start index is a start square")
		check(BoardGeometry.track_cell(color, BoardGeometry.LAST_TRACK) == entry_cell, "colour %d reaches the painted home-lane entry" % color)
		check(posmod(entry_i - start_i, BoardGeometry.TRACK_LEN) == BoardGeometry.LAST_TRACK, "entry is 50 moves, 51 squares, from the start")


func _leave_base() -> void:
	var six := _state(RulesConfig.SIX_ONLY)
	six.current = 0
	six.roll = 5
	six.phase = MatchState.PHASE_MOVE
	check(RulesEngine.legal_moves(six).is_empty(), "5 does not open a base on six-only")
	six.roll = 1
	check(RulesEngine.legal_moves(six).is_empty(), "1 does not open a base on six-only")
	six.roll = 6
	var opened := RulesEngine.legal_moves(six)
	check(opened.size() == 4, "a 6 can bring out any of the four tokens")
	var moved := RulesEngine.apply(six, opened[0])
	check(moved.ok and six.players[0].progress[0] == 0, "leaving base lands on the start square, not six ahead")
	check(six.phase == MatchState.PHASE_ROLL and six.current == 0, "a 6 that leaves base grants another roll")

	var either := _state(RulesConfig.ONE_OR_SIX)
	either.current = 0
	either.phase = MatchState.PHASE_MOVE
	either.roll = 1
	var leave_moves := RulesEngine.legal_moves(either)
	check(leave_moves.size() == 4, "1 opens the base when the setting allows it")
	var left := RulesEngine.apply(either, leave_moves[1])
	check(left.ok and either.players[0].progress[1] == 0, "leaving on a 1 lands on the start square")
	check(not left.bonus, "leaving on a 1 does not grant an extra roll")
	var six_open := _state(RulesConfig.ONE_OR_SIX)
	six_open.current = 0
	six_open.phase = MatchState.PHASE_MOVE
	six_open.roll = 2
	check(RulesEngine.legal_moves(six_open).is_empty(), "2 still does not open the base")
	six_open.roll = 6
	check(RulesEngine.legal_moves(six_open).size() == 4, "6 still opens the base")


func _movement_and_home() -> void:
	var state := _state(RulesConfig.SIX_ONLY)
	_sit(state, 0, 0, 10)
	state.current = 0
	state.roll = 4
	state.phase = MatchState.PHASE_MOVE
	var moves := RulesEngine.legal_moves(state)
	check(moves.size() == 1 and int(moves[0].to) == 14, "a token advances by the roll")
	check(RulesEngine.apply(state, moves[0]).ok, "advance applies")
	check(state.players[0].progress[0] == 14, "progress is 14")
	check(BoardGeometry.global_index(0, 14) == 14, "red progress matches the global track")

	var last_home := BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1
	_sit(state, 0, 0, last_home)
	state.current = 0
	state.roll = 1
	state.phase = MatchState.PHASE_MOVE
	# Other tokens are still in base, so this does not finish the player.
	var home := RulesEngine.legal_moves(state)
	check(home.size() == 1 and int(home[0].to) == BoardGeometry.FINISH, "exact 1 enters the centre from the last home square")
	state.roll = 2
	check(RulesEngine.legal_moves(state).is_empty(), "a 2 cannot overshoot the centre")
	state.roll = 1
	var reached := RulesEngine.apply(state, RulesEngine.legal_moves(state)[0])
	check(reached.reached_home and state.players[0].progress[0] == BoardGeometry.FINISH, "token reaches the centre")
	check(reached.bonus and state.current == 0, "reaching home grants another roll")

	_sit(state, 0, 1, BoardGeometry.HOME_ENTER + 2)
	state.roll = 4
	state.phase = MatchState.PHASE_MOVE
	check(RulesEngine.legal_moves(state).is_empty(), "must be exact when still short of the centre by less than the roll")
	state.roll = 3
	check(int(RulesEngine.legal_moves(state)[0].to) == BoardGeometry.FINISH, "exact roll from the third home square reaches the centre")


func _capture_and_safe() -> void:
	var state := _two()
	# Red progress 6 is global 6. A roll of 3 lands on global 9 (not safe).
	_sit(state, 0, 0, 6)
	_sit(state, 2, 0, posmod(9 - 26, 52))
	state.current = 0
	state.roll = 3
	state.phase = MatchState.PHASE_MOVE
	var info := RulesEngine.describe(state, RulesEngine.legal_moves(state)[0])
	check(info.capture_count == 1, "landing on an opponent captures")
	var applied := RulesEngine.apply(state, RulesEngine.legal_moves(state)[0])
	check(applied.ok and state.players[2].progress[0] == -1, "captured token returns to base")
	check(applied.bonus and state.current == 0 and state.phase == MatchState.PHASE_ROLL, "a capture grants another roll")

	var star := _two()
	_sit(star, 0, 0, 5)
	_sit(star, 2, 0, posmod(8 - 26, 52)) # global 8 is a star
	star.current = 0
	star.roll = 3
	star.phase = MatchState.PHASE_MOVE
	var star_move := RulesEngine.apply(star, RulesEngine.legal_moves(star)[0])
	check(star.players[0].progress[0] == 8, "red landed on the star")
	check(star.players[2].progress[0] != -1, "no capture on a star")
	check(not star_move.bonus, "landing on a star without a six is not an extra roll")

	var start := _two()
	_sit(start, 0, 0, 10)
	_sit(start, 2, 0, posmod(13 - 26, 52)) # green's start, global 13
	start.current = 0
	start.roll = 3
	start.phase = MatchState.PHASE_MOVE
	RulesEngine.apply(start, RulesEngine.legal_moves(start)[0])
	check(start.players[2].progress[0] != -1, "no capture on a colour's start square")

	# Two opponents on the same unsafe square are both sent back.
	var pile := _two()
	_sit(pile, 0, 0, 4)
	_sit(pile, 2, 0, posmod(6 - 26, 52))
	_sit(pile, 2, 1, posmod(6 - 26, 52))
	pile.current = 0
	pile.roll = 2
	pile.phase = MatchState.PHASE_MOVE
	var both := RulesEngine.apply(pile, {"token": 0, "from": 4, "to": 6})
	check(both.captures.size() == 2, "every opposing token on the square is captured")
	check(pile.players[2].progress[0] == -1 and pile.players[2].progress[1] == -1, "both tokens are back in base")


func _extra_rolls_and_sixes() -> void:
	var state := _two()
	_sit(state, 0, 0, 3)
	state.current = 0
	state.roll = 6
	state.phase = MatchState.PHASE_MOVE
	state.six_streak = 1
	var moved := RulesEngine.apply(state, RulesEngine.legal_moves(state)[0])
	check(moved.bonus and state.current == 0 and state.six_streak == 1, "a six keeps the turn and the streak")

	var quiet := _two()
	_sit(quiet, 0, 0, 3)
	quiet.current = 0
	quiet.roll = 2
	quiet.phase = MatchState.PHASE_MOVE
	quiet.six_streak = 2
	RulesEngine.apply(quiet, RulesEngine.legal_moves(quiet)[0])
	check(quiet.current != 0 and quiet.six_streak == 0, "a normal move passes the turn and clears the streak")

	# No legal use of a six still grants another roll.
	var stuck := _two()
	_sit(stuck, 0, 0, BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1)
	stuck.players[0].progress[1] = BoardGeometry.FINISH
	stuck.players[0].progress[2] = BoardGeometry.FINISH
	stuck.players[0].progress[3] = BoardGeometry.FINISH
	stuck.current = 0
	stuck.phase = MatchState.PHASE_ROLL
	stuck.forced_rolls = [6]
	var rolled := RulesEngine.roll(stuck)
	check(rolled.bonus_without_move and stuck.current == 0 and stuck.phase == MatchState.PHASE_ROLL, "an unusable 6 is still an extra roll")

	var forfeiting := _two()
	forfeiting.rules.three_sixes_forfeit = true
	forfeiting.current = 0
	forfeiting.phase = MatchState.PHASE_ROLL
	forfeiting.forced_rolls = [6, 6, 6]
	RulesEngine.roll(forfeiting)
	check(forfeiting.phase == MatchState.PHASE_MOVE, "first six can leave base")
	RulesEngine.apply(forfeiting, RulesEngine.legal_moves(forfeiting)[0])
	RulesEngine.roll(forfeiting)
	RulesEngine.apply(forfeiting, RulesEngine.legal_moves(forfeiting)[0])
	var before: Array = forfeiting.players[0].progress.duplicate()
	var third := RulesEngine.roll(forfeiting)
	check(third.forfeit, "the third six forfeits when the option is on")
	check(forfeiting.players[0].progress == before, "a forfeited six does not move a token")
	check(forfeiting.current != 0 and forfeiting.six_streak == 0, "the turn passes after a forfeit")

	var kept := _two()
	kept.rules.three_sixes_forfeit = false
	kept.current = 0
	kept.phase = MatchState.PHASE_ROLL
	kept.forced_rolls = [6, 6, 6]
	RulesEngine.roll(kept)
	RulesEngine.apply(kept, RulesEngine.legal_moves(kept)[0])
	RulesEngine.roll(kept)
	RulesEngine.apply(kept, RulesEngine.legal_moves(kept)[0])
	var third_ok := RulesEngine.roll(kept)
	check(not third_ok.forfeit and kept.phase == MatchState.PHASE_MOVE, "three sixes do not forfeit by default")
	check(kept.six_streak == 3, "the streak is allowed to reach three")


func _win_modes() -> void:
	var full := _two()
	full.rules.finish_mode = RulesConfig.FULL_PLACEMENT
	for token in 3:
		full.players[0].progress[token] = BoardGeometry.FINISH
	_sit(full, 0, 3, BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1)
	full.current = 0
	full.roll = 1
	full.phase = MatchState.PHASE_MOVE
	var ended := RulesEngine.apply(full, RulesEngine.legal_moves(full)[0])
	check(ended.game_over and ended.player_finished, "the last token home ends a two-player match")
	check(full.players[0].rank == 1 and full.players[2].rank == 2, "full placement ranks the winner and the last player")
	check(full.players[0].finished and not full.players[2].all_home(), "the last player does not need every token home")

	var first := _four(RulesConfig.SIX_ONLY, RulesConfig.FIRST_WINS)
	for token in 3:
		first.players[0].progress[token] = BoardGeometry.FINISH
	_sit(first, 0, 3, BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1)
	first.current = 0
	first.roll = 1
	first.phase = MatchState.PHASE_MOVE
	var early := RulesEngine.apply(first, RulesEngine.legal_moves(first)[0])
	check(early.game_over, "first-winner mode ends immediately")
	check(first.ranks.size() == 4 and first.ranks[0] == 0, "the winner is first and everyone is placed")
	check(first.players[1].tokens_home() == 0, "other players were not walked home")

	var ongoing := _four(RulesConfig.SIX_ONLY, RulesConfig.FULL_PLACEMENT)
	for token in 3:
		ongoing.players[0].progress[token] = BoardGeometry.FINISH
	_sit(ongoing, 0, 3, BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1)
	ongoing.current = 0
	ongoing.roll = 1
	ongoing.phase = MatchState.PHASE_MOVE
	var continued := RulesEngine.apply(ongoing, RulesEngine.legal_moves(ongoing)[0])
	check(not continued.game_over and ongoing.phase == MatchState.PHASE_ROLL, "full placement keeps going after first place")
	check(ongoing.current != 0, "the finished player is skipped")
	check(ongoing.players[0].rank == 1, "first place is recorded")


func _stacking_and_exact_flag() -> void:
	var state := _two()
	_sit(state, 0, 0, 4)
	_sit(state, 0, 1, 8)
	state.current = 0
	state.roll = 4
	state.phase = MatchState.PHASE_MOVE
	check(RulesEngine.legal_moves(state).size() == 2, "own tokens may land on each other")
	state.rules.allow_stacking = false
	var blocked := RulesEngine.legal_moves(state)
	check(blocked.size() == 1 and int(blocked[0].token) == 1, "stacking can be turned off in the rules config")

	var loose := _two()
	_sit(loose, 0, 0, BoardGeometry.FINISH - 2)
	for token in range(1, 4):
		loose.players[0].progress[token] = BoardGeometry.FINISH
	loose.rules.exact_to_home = false
	loose.current = 0
	loose.roll = 6
	loose.phase = MatchState.PHASE_MOVE
	var over := RulesEngine.legal_moves(loose)
	check(over.size() == 1 and int(over[0].to) == BoardGeometry.FINISH, "with exact-home off, a long roll still enters the centre")


func _serialization() -> void:
	var rules := RulesConfig.new()
	rules.leave_base = RulesConfig.ONE_OR_SIX
	rules.three_sixes_forfeit = true
	var state := MatchState.create(rules, _specs(4, BotAI.HARD), 4242)
	state.forced_rolls = [3, 6, 1]
	for step in 12:
		if state.phase == MatchState.PHASE_OVER:
			break
		if state.phase == MatchState.PHASE_ROLL:
			RulesEngine.roll(state)
		else:
			var moves := RulesEngine.legal_moves(state)
			var seat: MatchState.Seat = state.current_seat()
			var index := BotAI.choose(state, moves, seat.difficulty, seat.personality, state.bot_rng)
			RulesEngine.apply(state, moves[index])
	var snapshot: Dictionary = state.to_dict()
	var restored := MatchState.from_dict(snapshot)
	check(restored != null, "snapshot restores")
	check(JSON.stringify(restored.to_dict()) == JSON.stringify(snapshot), "a save round-trips")
	var twin := MatchState.from_dict(snapshot)
	for step in 10:
		if restored.phase == MatchState.PHASE_OVER:
			break
		_step(restored)
		_step(twin)
		if JSON.stringify(restored.to_dict()) != JSON.stringify(twin.to_dict()):
			break
	check(JSON.stringify(restored.to_dict()) == JSON.stringify(twin.to_dict()), "two restores play identically")
	check(restored.rules.leave_base == RulesConfig.ONE_OR_SIX, "leave-base rule survives a save")
	check(restored.rules.three_sixes_forfeit, "three-sixes option survives a save")
	var bad := MatchState.from_dict({"v": 99})
	check(bad == null, "an unknown save version is rejected")


func _controllers() -> void:
	var state := _two()
	state.players[0].controller = "human_local"
	state.players[2].controller = "bot"
	var human := PlayerController.make(state.players[0])
	var bot := PlayerController.make(state.players[2])
	var remote := RemoteController.new()
	check(human.kind() == "human_local", "human controller kind")
	check(bot.kind() == "bot", "bot controller kind")
	check(remote.kind() == "remote", "remote controller kind")
	var picked: Array[int] = []
	human.move_ready.connect(func(index: int) -> void: picked.append(index))
	human.begin(state, [])
	(human as HumanController).submit(2)
	check(picked.size() == 1 and picked[0] == 2, "a local human submits a move index")
	var remote_pick: Array[int] = []
	remote.move_ready.connect(func(index: int) -> void: remote_pick.append(index))
	remote.begin(state, [])
	remote.receive_remote_move(1)
	check(remote_pick.size() == 1 and remote_pick[0] == 1, "a remote seat can deliver a move later")
	remote.receive_remote_move(0)
	check(remote_pick.size() == 1, "a remote move is consumed once")


func _bot_preferences() -> void:
	var capture_state := _two()
	_sit(capture_state, 0, 0, 6)
	_sit(capture_state, 0, 1, 0)
	_sit(capture_state, 2, 0, posmod(9 - 26, 52))
	capture_state.current = 0
	capture_state.roll = 3
	capture_state.phase = MatchState.PHASE_MOVE
	var moves := RulesEngine.legal_moves(capture_state)
	var best := BotAI.best_index(capture_state, moves, BotAI.AGGRESSIVE)
	check(int(moves[best].to) == 9, "an aggressive bot prefers the capture")

	var rush := _two()
	_sit(rush, 0, 0, BoardGeometry.HOME_ENTER + BoardGeometry.HOME_LEN - 1)
	_sit(rush, 0, 1, 12)
	rush.current = 0
	rush.roll = 1
	rush.phase = MatchState.PHASE_MOVE
	var rush_moves := RulesEngine.legal_moves(rush)
	var rush_best := BotAI.best_index(rush, rush_moves, BotAI.RUSHING)
	check(int(rush_moves[rush_best].to) == BoardGeometry.FINISH, "a rushing bot takes the move that reaches home")

	var hits := 0
	for trial in 40:
		var rng := LudoRng.new()
		rng.set_seed(9000 + trial)
		var index := BotAI.choose(capture_state, moves, BotAI.HARD, BotAI.AGGRESSIVE, rng)
		check(index >= 0 and index < moves.size(), "hard bot index is legal")
		if int(moves[index].to) == 9:
			hits += 1
	check(hits >= 36, "hard bots take the capture on almost every try, got %d/40" % hits)

	var easy_legal := true
	for trial in 20:
		var rng := LudoRng.new()
		rng.set_seed(12000 + trial)
		var index := BotAI.choose(capture_state, moves, BotAI.EASY, BotAI.CAREFUL, rng)
		if index < 0 or index >= moves.size():
			easy_legal = false
	check(easy_legal, "easy bots only return a legal index")


func _bot_games() -> void:
	var plan: Array = []
	for i in 8:
		plan.append({"n": 4, "mask": [true, true, true, true], "leave": RulesConfig.SIX_ONLY, "finish": RulesConfig.FULL_PLACEMENT, "diff": BotAI.HARD, "seed": 1000 + i})
	for i in 8:
		plan.append({"n": 4, "mask": [true, true, true, true], "leave": RulesConfig.ONE_OR_SIX, "finish": RulesConfig.FULL_PLACEMENT, "diff": BotAI.HARD, "seed": 2000 + i})
	for i in 4:
		plan.append({"n": 4, "mask": [true, true, true, true], "leave": RulesConfig.SIX_ONLY, "finish": RulesConfig.FULL_PLACEMENT, "diff": BotAI.EASY, "seed": 3000 + i})
	for i in 4:
		plan.append({"n": 2, "mask": [true, false, true, false], "leave": RulesConfig.SIX_ONLY if i % 2 == 0 else RulesConfig.ONE_OR_SIX, "finish": RulesConfig.FULL_PLACEMENT, "diff": BotAI.MEDIUM, "seed": 4000 + i})
	for i in 4:
		plan.append({"n": 3, "mask": [true, true, true, false], "leave": RulesConfig.ONE_OR_SIX if i % 2 == 0 else RulesConfig.SIX_ONLY, "finish": RulesConfig.FULL_PLACEMENT, "diff": BotAI.HARD, "seed": 5000 + i})
	for i in 4:
		plan.append({"n": 4, "mask": [true, true, true, true], "leave": RulesConfig.SIX_ONLY if i % 2 == 0 else RulesConfig.ONE_OR_SIX, "finish": RulesConfig.FIRST_WINS, "diff": BotAI.HARD, "seed": 6000 + i})
	var longest := 0
	for spec in plan:
		var result := _play(spec)
		longest = maxi(longest, int(result.actions))
		var label := "seed %s players %s leave %s finish %s" % [spec.seed, spec.n, spec.leave, spec.finish]
		check(result.ok, "%s: %s" % [label, result.reason])
		if result.ok:
			check(result.home_winners == (1 if spec.finish == RulesConfig.FIRST_WINS else spec.n - 1), "%s home counts" % label)
	print("bot games: %d, longest %d actions" % [plan.size(), longest])
	check(true, "bot game batch finished")


func _play(spec: Dictionary) -> Dictionary:
	var rules := RulesConfig.new()
	rules.leave_base = int(spec.leave)
	rules.finish_mode = int(spec.finish)
	var seats: Array = []
	for i in 4:
		seats.append({
			"active": bool(spec.mask[i]),
			"controller": "bot" if spec.mask[i] else "off",
			"difficulty": int(spec.diff),
			"personality": i % 3,
			"name": Names.default_for(i),
		})
	var state := MatchState.create(rules, seats, int(spec.seed))
	var actions := 0
	while state.phase != MatchState.PHASE_OVER and actions < 8000:
		var before := state.ply
		var problem := _step(state)
		actions += 1
		if problem != "":
			return {"ok": false, "reason": problem, "actions": actions, "home_winners": 0}
		if state.ply <= before:
			return {"ok": false, "reason": "ply did not advance", "actions": actions, "home_winners": 0}
		var inv := RulesEngine.check_invariants(state)
		if inv != "":
			return {"ok": false, "reason": inv, "actions": actions, "home_winners": 0}
	if state.phase != MatchState.PHASE_OVER:
		return {"ok": false, "reason": "did not finish in 8000 actions", "actions": actions, "home_winners": 0}
	if state.ranks.size() != int(spec.n):
		return {"ok": false, "reason": "rank count %d" % state.ranks.size(), "actions": actions, "home_winners": 0}
	var winners := 0
	for seat in state.players:
		if seat.active and seat.all_home():
			winners += 1
		if seat.active and seat.rank <= 0:
			return {"ok": false, "reason": "active seat has no rank", "actions": actions, "home_winners": winners}
	if not state.players[state.ranks[0]].all_home():
		return {"ok": false, "reason": "first place is not home", "actions": actions, "home_winners": winners}
	return {"ok": true, "reason": "", "actions": actions, "home_winners": winners}


func _step(state: MatchState) -> String:
	if state.phase == MatchState.PHASE_ROLL:
		var info := RulesEngine.roll(state)
		if not info.ok:
			return "roll rejected"
		return ""
	if state.phase == MatchState.PHASE_MOVE:
		var moves := RulesEngine.legal_moves(state)
		if moves.is_empty():
			return "no legal move"
		var seat: MatchState.Seat = state.current_seat()
		var index := BotAI.choose(state, moves, seat.difficulty, seat.personality, state.bot_rng)
		if index < 0 or index >= moves.size():
			return "bot index %d" % index
		var applied := RulesEngine.apply(state, moves[index])
		if not applied.ok:
			return "apply rejected a chosen move"
		return ""
	return "bad phase"


func _layout_metrics() -> void:
	var sizes: Array[Vector2] = [Vector2(1080, 1920), Vector2(1080, 2340), Vector2(1080, 1500)]
	var inset := Vector4(24, 88, 24, 72)
	for vp in sizes:
		var metrics := LayoutMetrics.compute(vp, inset)
		var board: Rect2 = metrics.board
		var bottom: Rect2 = metrics.bottom
		var header: Rect2 = metrics.header
		check(board.size.x >= 280.0 and is_equal_approx(board.size.x, board.size.y), "square board on %s" % vp)
		check(board.position.y >= header.end.y - 1.0, "board sits below the header")
		check(board.end.x <= vp.x + 1.0 and board.position.x >= -1.0, "board stays on screen")
		check(bottom.end.y <= vp.y - 8.0, "dice row stays above the home indicator")
		check((metrics.dice as Vector2).y < vp.y - 8.0, "dice center is on screen for %s" % vp)
		check(board.end.y <= bottom.position.y + 8.0, "board does not cover the dice row")


func _state(leave: int) -> MatchState:
	var rules := RulesConfig.new()
	rules.leave_base = leave
	return MatchState.create(rules, _specs(4, BotAI.MEDIUM), 7)


func _two() -> MatchState:
	var rules := RulesConfig.new()
	var specs: Array = []
	for i in 4:
		var on := i == 0 or i == 2
		specs.append({
			"active": on,
			"controller": "bot" if on else "off",
			"difficulty": BotAI.HARD,
			"personality": i % 3,
		})
	var state := MatchState.create(rules, specs, 11)
	state.six_streak = 0
	return state


func _four(leave: int, finish: int) -> MatchState:
	var rules := RulesConfig.new()
	rules.leave_base = leave
	rules.finish_mode = finish
	return MatchState.create(rules, _specs(4, BotAI.HARD), 19)


func _specs(count: int, difficulty: int) -> Array:
	var specs: Array = []
	for i in 4:
		var on := i < count
		specs.append({
			"active": on,
			"controller": "bot" if on else "off",
			"difficulty": difficulty,
			"personality": i % 3,
			"name": Names.default_for(i),
		})
	return specs


func _sit(state: MatchState, seat_i: int, token: int, progress: int) -> void:
	state.players[seat_i].progress[token] = progress
