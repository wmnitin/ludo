class_name BotAI
extends RefCounted

## Rule-based seat. Scores every legal move and, depending on difficulty,
## sometimes picks a worse legal one. No network calls.

const EASY := 0
const MEDIUM := 1
const HARD := 2

const AGGRESSIVE := 0
const CAREFUL := 1
const RUSHING := 2

const PERSONALITY_NAME: Array[String] = ["aggressive", "careful", "rushing"]
const DIFFICULTY_NAME: Array[String] = ["Easy", "Medium", "Hard"]


static func best_index(state: MatchState, moves: Array, personality: int) -> int:
	if moves.is_empty():
		return -1
	var ranked := _rank(state, moves, personality, null, 0.0)
	return int(ranked[0])


static func choose(state: MatchState, moves: Array, difficulty: int, personality: int, rng: LudoRng) -> int:
	if moves.is_empty():
		return -1
	var noise := 0.0
	match difficulty:
		EASY:
			noise = 6.0
		MEDIUM:
			noise = 1.6
		_:
			noise = 0.25
	var ranked: Array = _rank(state, moves, personality, rng, noise)
	var roll := rng.randf()
	match difficulty:
		EASY:
			if roll < 0.45:
				return int(ranked[0])
			return rng.randi_range(0, moves.size() - 1)
		MEDIUM:
			if roll < 0.80:
				return int(ranked[0])
			if roll < 0.94:
				return int(ranked[mini(1, ranked.size() - 1)])
			return rng.randi_range(0, moves.size() - 1)
		_:
			if roll < 0.97 or ranked.size() == 1:
				return int(ranked[0])
			return int(ranked[1])


static func score(state: MatchState, move: Dictionary, personality: int) -> float:
	var info := RulesEngine.describe(state, move)
	var weights := _weights(personality)
	var value := float(weights.advance) * float(info.progress_gain)
	if info.leaves_base:
		value += float(weights.leave) * (1.0 + 0.3 * float(_tokens_in_base(state)))
	value += float(weights.capture) * float(info.capture_count)
	for hit in info.captures:
		var victim: MatchState.Seat = state.players[int(hit.seat)]
		var victim_progress := int(victim.progress[int(hit.token)])
		value += float(weights.capture) * (float(maxi(victim_progress, 0)) / float(BoardGeometry.FINISH)) * 1.35
	if info.reached_home:
		value += float(weights.home)
	elif info.enters_home_column:
		value += float(weights.home) * 0.22
	if info.lands_safe and not info.reached_home:
		value += float(weights.safe)
	if int(info.danger) > 0:
		value -= float(weights.danger) * float(7 - int(info.danger))
	if int(info.was_danger) > 0 and int(info.danger) == 0:
		value += float(weights.escape)
	var from_p := int(move.from) if int(move.from) >= 0 else -6
	var mean := _mean_progress(state)
	value += float(weights.spread) * (mean - float(from_p)) * 0.08
	value += float(weights.lead) * (float(from_p) - mean) * 0.08
	if int(move.to) >= BoardGeometry.FINISH - 6:
		value += float(weights.lead) * 1.5
	return value


static func _rank(state: MatchState, moves: Array, personality: int, rng: LudoRng, noise: float) -> Array:
	var scored: Array[float] = []
	for i in moves.size():
		var value := score(state, moves[i], personality)
		if rng != null and noise > 0.0:
			value += rng.randf_range(-noise, noise)
		scored.append(value)
	# Selection by score, then by earlier index. A hand-rolled pass stays
	# deterministic; sort_custom is not a stable place to break ties.
	var order: Array = []
	var used: Array[bool] = []
	used.resize(moves.size())
	for _n in moves.size():
		var pick := -1
		for i in moves.size():
			if used[i]:
				continue
			if pick < 0 or scored[i] > scored[pick]:
				pick = i
		used[pick] = true
		order.append(pick)
	return order


static func _weights(personality: int) -> Dictionary:
	match personality:
		CAREFUL:
			return {
				"advance": 0.34,
				"leave": 11.0,
				"capture": 15.0,
				"home": 23.0,
				"safe": 9.0,
				"danger": 7.2,
				"escape": 13.0,
				"spread": 1.8,
				"lead": -0.15,
			}
		RUSHING:
			return {
				"advance": 0.72,
				"leave": 8.0,
				"capture": 14.0,
				"home": 40.0,
				"safe": 4.0,
				"danger": 3.0,
				"escape": 6.5,
				"spread": -0.6,
				"lead": 1.6,
			}
		_:
			return {
				"advance": 0.46,
				"leave": 12.0,
				"capture": 27.0,
				"home": 24.0,
				"safe": 3.2,
				"danger": 2.0,
				"escape": 6.0,
				"spread": 0.15,
				"lead": 0.35,
			}


static func _tokens_in_base(state: MatchState) -> int:
	var seat: MatchState.Seat = state.current_seat()
	var n := 0
	for p in seat.progress:
		if int(p) < 0:
			n += 1
	return n


static func _mean_progress(state: MatchState) -> float:
	var seat: MatchState.Seat = state.current_seat()
	var total := 0.0
	var n := 0
	for p in seat.progress:
		if int(p) >= BoardGeometry.FINISH:
			continue
		total += -6.0 if int(p) < 0 else float(p)
		n += 1
	if n == 0:
		return 0.0
	return total / float(n)
