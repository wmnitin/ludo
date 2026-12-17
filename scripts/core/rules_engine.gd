class_name RulesEngine
extends RefCounted

## Applies the house rules in RulesConfig. Does not draw, animate, or choose.

static func roll(state: MatchState) -> Dictionary:
	if state.phase != MatchState.PHASE_ROLL:
		return {"ok": false, "reason": "not_roll_phase"}
	var value := _next_roll(state)
	state.roll = value
	state.ply += 1
	if value == 6:
		state.six_streak += 1
	else:
		state.six_streak = 0
	if state.rules.three_sixes_forfeit and state.six_streak >= 3:
		state.six_streak = 0
		_advance(state)
		return {
			"ok": true,
			"roll": value,
			"forfeit": true,
			"has_moves": false,
			"bonus_without_move": false,
		}
	var moves := legal_moves(state)
	if moves.is_empty():
		var bonus := state.rules.extra_roll_on_six and value == 6
		if bonus:
			state.phase = MatchState.PHASE_ROLL
		else:
			_advance(state)
		return {
			"ok": true,
			"roll": value,
			"forfeit": false,
			"has_moves": false,
			"bonus_without_move": bonus,
		}
	state.phase = MatchState.PHASE_MOVE
	return {
		"ok": true,
		"roll": value,
		"forfeit": false,
		"has_moves": true,
		"bonus_without_move": false,
	}


static func legal_moves(state: MatchState) -> Array:
	var out: Array = []
	if state.phase == MatchState.PHASE_OVER:
		return out
	if state.roll < 1 or state.roll > 6:
		return out
	if state.current < 0 or state.current >= state.players.size():
		return out
	var seat: MatchState.Seat = state.players[state.current]
	if not seat.active or seat.finished:
		return out
	for token in 4:
		var move := _move_for(state, state.current, token, state.roll)
		if not move.is_empty():
			out.append(move)
	return out


static func describe(state: MatchState, move: Dictionary) -> Dictionary:
	var seat_i := int(move.get("seat", state.current))
	var token := int(move.token)
	var dest := int(move.to)
	var from_p := int(move.get("from", -1))
	var captures := _captures(state, seat_i, dest)
	var reached := dest >= BoardGeometry.FINISH
	var on_track := dest >= 0 and dest <= BoardGeometry.LAST_TRACK
	var safe := false
	if on_track:
		var color := int(state.players[seat_i].color)
		var global_i := BoardGeometry.global_index(color, dest)
		safe = BoardGeometry.is_safe(global_i, state.rules.safe_starts, state.rules.safe_stars)
	var danger := 0
	if on_track:
		danger = threat_distance(state, seat_i, dest)
	var was := 0
	if from_p >= 0 and from_p <= BoardGeometry.LAST_TRACK:
		was = threat_distance(state, seat_i, from_p)
	var gain := 8 if from_p < 0 else dest - from_p
	return {
		"captures": captures,
		"capture_count": captures.size(),
		"reached_home": reached,
		"enters_home_column": dest >= BoardGeometry.HOME_ENTER and dest < BoardGeometry.FINISH,
		"leaves_base": from_p < 0,
		"lands_safe": safe or dest >= BoardGeometry.HOME_ENTER,
		"progress_gain": gain,
		"danger": danger,
		"was_danger": was,
	}


## Recovery if the UI is somehow in the move phase with nothing it can play.
static func abandon_move(state: MatchState) -> void:
	if state.phase == MatchState.PHASE_MOVE:
		_advance(state)


static func apply(state: MatchState, move: Dictionary) -> Dictionary:
	if state.phase != MatchState.PHASE_MOVE:
		return {"ok": false, "reason": "not_move_phase"}
	if not _is_legal(state, move):
		return {"ok": false, "reason": "illegal"}
	var seat_i := state.current
	var seat: MatchState.Seat = state.players[seat_i]
	var token := int(move.token)
	var dest := int(move.to)
	var info := describe(state, move)
	var captures: Array = info.captures
	seat.progress[token] = dest
	for hit in captures:
		var victim: MatchState.Seat = state.players[int(hit.seat)]
		victim.progress[int(hit.token)] = -1
	var player_finished := false
	if seat.all_home() and not seat.finished:
		seat.finished = true
		seat.rank = state.ranks.size() + 1
		state.ranks.append(seat_i)
		player_finished = true
	var game_over := false
	if player_finished:
		var still := state.unfinished_active()
		if state.rules.finish_mode == RulesConfig.FIRST_WINS or still <= 1:
			_place_remaining(state)
			game_over = true
	var bonus := false
	if not game_over and not player_finished:
		if state.rules.extra_roll_on_six and state.roll == 6:
			bonus = true
		if state.rules.extra_roll_on_capture and captures.size() > 0:
			bonus = true
		if state.rules.extra_roll_on_home and bool(info.reached_home):
			bonus = true
	if game_over:
		state.phase = MatchState.PHASE_OVER
	elif player_finished:
		_advance(state)
	elif bonus:
		state.phase = MatchState.PHASE_ROLL
	else:
		_advance(state)
	state.ply += 1
	return {
		"ok": true,
		"seat": seat_i,
		"token": token,
		"from": int(move.from),
		"to": dest,
		"captures": captures,
		"reached_home": bool(info.reached_home),
		"player_finished": player_finished,
		"bonus": bonus,
		"game_over": state.phase == MatchState.PHASE_OVER,
	}


## How soon an enemy already on the track can land on this progress.
## 0 means nobody can capture it on their next roll.
static func threat_distance(state: MatchState, seat_i: int, progress: int) -> int:
	if progress < 0 or progress > BoardGeometry.LAST_TRACK:
		return 0
	var color := int(state.players[seat_i].color)
	var global_i := BoardGeometry.global_index(color, progress)
	if BoardGeometry.is_safe(global_i, state.rules.safe_starts, state.rules.safe_stars):
		return 0
	var nearest := 0
	for other_i in state.players.size():
		if other_i == seat_i:
			continue
		var other: MatchState.Seat = state.players[other_i]
		if not other.active:
			continue
		for enemy_progress in other.progress:
			if enemy_progress < 0 or enemy_progress > BoardGeometry.LAST_TRACK:
				continue
			var enemy_global := BoardGeometry.global_index(other.color, enemy_progress)
			var dist := posmod(global_i - enemy_global, BoardGeometry.TRACK_LEN)
			if dist < 1 or dist > 6:
				continue
			# An enemy who would turn into their own column cannot reach us.
			if enemy_progress + dist > BoardGeometry.LAST_TRACK:
				continue
			if nearest == 0 or dist < nearest:
				nearest = dist
	return nearest


static func check_invariants(state: MatchState) -> String:
	if state.players.size() != 4:
		return "expected 4 seats"
	var occupied := {}
	for seat_i in state.players.size():
		var seat: MatchState.Seat = state.players[seat_i]
		var home := 0
		for p in seat.progress:
			if p < -1 or p > BoardGeometry.FINISH:
				return "progress out of range for seat %d" % seat_i
			if p >= BoardGeometry.FINISH:
				home += 1
			if p >= 0 and p <= BoardGeometry.LAST_TRACK:
				var g := BoardGeometry.global_index(seat.color, p)
				if not occupied.has(g):
					occupied[g] = {}
				occupied[g][seat.color] = true
		if seat.finished and home != 4:
			return "finished seat %d does not have 4 tokens home" % seat_i
		if home == 4 and state.phase != MatchState.PHASE_OVER and not seat.finished:
			return "seat %d is home but not marked finished" % seat_i
	for g in occupied.keys():
		var safe := BoardGeometry.is_safe(int(g), state.rules.safe_starts, state.rules.safe_stars)
		if not safe and occupied[g].size() > 1:
			return "two colours share unsafe square %d" % int(g)
	if state.phase == MatchState.PHASE_MOVE and legal_moves(state).is_empty():
		return "move phase with no legal move"
	if state.phase != MatchState.PHASE_OVER:
		var seat: MatchState.Seat = state.players[state.current]
		if not seat.active or seat.finished:
			return "current seat cannot play"
	var seen := {}
	for seat_i in state.ranks:
		if seen.has(seat_i):
			return "duplicate rank"
		seen[seat_i] = true
		if seat_i < 0 or seat_i >= 4:
			return "rank points at a missing seat"
	return ""


static func _next_roll(state: MatchState) -> int:
	if not state.forced_rolls.is_empty():
		return clampi(state.forced_rolls.pop_front(), 1, 6)
	return state.rng.randi_range(1, 6)


static func _move_for(state: MatchState, seat_i: int, token: int, roll_value: int) -> Dictionary:
	var seat: MatchState.Seat = state.players[seat_i]
	var progress := int(seat.progress[token])
	if progress >= BoardGeometry.FINISH:
		return {}
	if progress < 0:
		if not state.rules.can_leave(roll_value):
			return {}
		return {"seat": seat_i, "token": token, "from": -1, "to": 0}
	var dest := progress + roll_value
	if dest > BoardGeometry.FINISH:
		if state.rules.exact_to_home:
			return {}
		dest = BoardGeometry.FINISH
	if not state.rules.allow_stacking and dest < BoardGeometry.FINISH:
		for other in 4:
			if other == token:
				continue
			if int(seat.progress[other]) == dest:
				return {}
	return {"seat": seat_i, "token": token, "from": progress, "to": dest}


static func _captures(state: MatchState, seat_i: int, dest: int) -> Array:
	var hits: Array = []
	if dest < 0 or dest > BoardGeometry.LAST_TRACK:
		return hits
	var color := int(state.players[seat_i].color)
	var global_i := BoardGeometry.global_index(color, dest)
	if BoardGeometry.is_safe(global_i, state.rules.safe_starts, state.rules.safe_stars):
		return hits
	for other_i in state.players.size():
		if other_i == seat_i:
			continue
		var other: MatchState.Seat = state.players[other_i]
		if not other.active:
			continue
		for token in 4:
			var progress := int(other.progress[token])
			if progress < 0 or progress > BoardGeometry.LAST_TRACK:
				continue
			if BoardGeometry.global_index(other.color, progress) != global_i:
				continue
			hits.append({"seat": other_i, "token": token})
			if not state.rules.capture_all_on_square:
				return hits
	return hits


static func _is_legal(state: MatchState, move: Dictionary) -> bool:
	for candidate in legal_moves(state):
		if int(candidate.token) == int(move.token) and int(candidate.to) == int(move.to):
			return true
	return false


static func _advance(state: MatchState) -> void:
	var nxt := state.next_playable_after(state.current)
	if nxt < 0 or nxt == state.current:
		_place_remaining(state)
		state.phase = MatchState.PHASE_OVER
		return
	state.current = nxt
	state.phase = MatchState.PHASE_ROLL
	state.roll = 0
	state.six_streak = 0


static func _place_remaining(state: MatchState) -> void:
	# Seats still playing are ordered by tokens home, then total progress,
	# so a match that ends early still has a stable ranking.
	var pending: Array[int] = []
	for i in state.players.size():
		var seat: MatchState.Seat = state.players[i]
		if seat.active and seat.rank == 0:
			pending.append(i)
	pending.sort_custom(func(a: int, b: int) -> bool:
		var sa: MatchState.Seat = state.players[a]
		var sb: MatchState.Seat = state.players[b]
		if sa.finished != sb.finished:
			return sa.finished
		if sa.tokens_home() != sb.tokens_home():
			return sa.tokens_home() > sb.tokens_home()
		if _progress_sum(sa) != _progress_sum(sb):
			return _progress_sum(sa) > _progress_sum(sb)
		return a < b
	)
	for i in pending:
		var seat: MatchState.Seat = state.players[i]
		if seat.all_home() and not seat.finished:
			seat.finished = true
		seat.rank = state.ranks.size() + 1
		state.ranks.append(i)
	state.phase = MatchState.PHASE_OVER


static func _progress_sum(seat: MatchState.Seat) -> int:
	var total := 0
	for p in seat.progress:
		total += 0 if p < 0 else int(p)
	return total
