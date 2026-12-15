class_name MatchState
extends RefCounted

## Pure match data. The rules engine mutates it. A future remote seat reads the
## same snapshot the local seats do; nothing in here opens a socket.

const PHASE_ROLL := 0
const PHASE_MOVE := 1
const PHASE_OVER := 2

const SAVE_VERSION := 1

var rules: RulesConfig
var players: Array = [] # Array of Seat
var current: int = 0
var phase: int = PHASE_ROLL
var roll: int = 0
var six_streak: int = 0
var ranks: Array[int] = []
var rng: LudoRng
var bot_rng: LudoRng
var ply: int = 0
## Test hook. Consumed by the rules engine before the dice generator.
var forced_rolls: Array[int] = []
var seed_value: int = 1


func _init() -> void:
	# Built here, not in the property list: Godot shares Array defaults
	# across instances, and a generator must not be shared either.
	rules = RulesConfig.new()
	players = []
	ranks = []
	forced_rolls = []
	rng = LudoRng.new()
	bot_rng = LudoRng.new()


class Seat:
	var active: bool = false
	var color: int = 0
	var name: String = ""
	var controller: String = "off" # human_local, bot, remote, off
	var difficulty: int = 1
	var personality: int = 0
	var avatar: int = 0
	var progress: Array[int] = []
	var finished: bool = false # all four tokens in the centre
	var rank: int = 0

	func _init() -> void:
		progress = [-1, -1, -1, -1]

	func tokens_home() -> int:
		var n := 0
		for p in progress:
			if p >= BoardGeometry.FINISH:
				n += 1
		return n

	func all_home() -> bool:
		return tokens_home() == 4

	func to_dict() -> Dictionary:
		return {
			"active": active,
			"color": color,
			"name": name,
			"controller": controller,
			"difficulty": difficulty,
			"personality": personality,
			"avatar": avatar,
			"progress": progress.duplicate(),
			"finished": finished,
			"rank": rank,
		}

	static func from_dict(d: Dictionary) -> Seat:
		var seat := Seat.new()
		seat.active = bool(d.get("active", false))
		seat.color = int(d.get("color", 0))
		seat.name = str(d.get("name", ""))
		seat.controller = str(d.get("controller", "off"))
		seat.difficulty = int(d.get("difficulty", 1))
		seat.personality = int(d.get("personality", 0))
		seat.avatar = int(d.get("avatar", 0))
		seat.finished = bool(d.get("finished", false))
		seat.rank = int(d.get("rank", 0))
		seat.progress.clear()
		for p in d.get("progress", [-1, -1, -1, -1]):
			seat.progress.append(int(p))
		while seat.progress.size() < 4:
			seat.progress.append(-1)
		return seat


static func create(rules: RulesConfig, seat_specs: Array, seed: int) -> MatchState:
	var state := MatchState.new()
	state.rules = rules.duplicate_rules()
	state.seed_value = seed
	state.rng.set_seed(seed)
	state.bot_rng.set_seed((seed ^ 0x0B07) & 0xFFFFFFFF)
	if state.bot_rng.state == 0:
		state.bot_rng.state = 1
	for i in 4:
		var spec: Dictionary = seat_specs[i] if i < seat_specs.size() else {}
		var seat := Seat.new()
		seat.color = i
		seat.avatar = int(spec.get("avatar", i))
		seat.name = str(spec.get("name", Names.default_for(i)))
		seat.difficulty = int(spec.get("difficulty", 1))
		seat.personality = int(spec.get("personality", i % 3))
		var controller := str(spec.get("controller", "off"))
		var active := bool(spec.get("active", controller != "off"))
		if controller == "off":
			active = false
		if not active:
			controller = "off"
		seat.active = active
		seat.controller = controller
		state.players.append(seat)
	var active_ids: Array[int] = []
	for i in state.players.size():
		if state.players[i].active:
			active_ids.append(i)
	if active_ids.is_empty():
		state.phase = PHASE_OVER
	else:
		state.current = active_ids[state.rng.randi_range(0, active_ids.size() - 1)]
		state.phase = PHASE_ROLL
	return state


func current_seat() -> Seat:
	return players[current]


func active_count() -> int:
	var n := 0
	for seat in players:
		if seat.active:
			n += 1
	return n


func unfinished_active() -> int:
	var n := 0
	for seat in players:
		if seat.active and not seat.finished:
			n += 1
	return n


## Next active seat who has not got all four tokens home, searching forward.
## Returns -1 when nobody qualifies. May return `from_index` when that seat
## is the only one still playing.
func next_playable_after(from_index: int) -> int:
	var n := players.size()
	if n == 0:
		return -1
	for step in range(1, n + 1):
		var i := posmod(from_index + step, n)
		var seat: Seat = players[i]
		if seat.active and not seat.finished:
			return i
	return -1


func to_dict() -> Dictionary:
	var seats: Array = []
	for seat in players:
		seats.append(seat.to_dict())
	var forced: Array[int] = []
	for roll_value in forced_rolls:
		forced.append(int(roll_value))
	return {
		"v": SAVE_VERSION,
		"rules": rules.to_dict(),
		"players": seats,
		"current": current,
		"phase": phase,
		"roll": roll,
		"six_streak": six_streak,
		"ranks": ranks.duplicate(),
		"rng": rng.state,
		"bot_rng": bot_rng.state,
		"ply": ply,
		"forced_rolls": forced,
		"seed": seed_value,
	}


static func from_dict(d: Dictionary) -> MatchState:
	if int(d.get("v", 0)) != SAVE_VERSION:
		return null
	var state := MatchState.new()
	state.rules = RulesConfig.from_dict(d.get("rules", {}))
	state.players.clear()
	for raw in d.get("players", []):
		state.players.append(Seat.from_dict(raw))
	state.current = int(d.get("current", 0))
	state.phase = int(d.get("phase", PHASE_ROLL))
	state.roll = int(d.get("roll", 0))
	state.six_streak = int(d.get("six_streak", 0))
	state.ranks.clear()
	for rank_seat in d.get("ranks", []):
		state.ranks.append(int(rank_seat))
	state.rng.state = int(d.get("rng", 1))
	state.bot_rng.state = int(d.get("bot_rng", 1))
	if state.rng.state == 0:
		state.rng.state = 1
	if state.bot_rng.state == 0:
		state.bot_rng.state = 1
	state.ply = int(d.get("ply", 0))
	state.seed_value = int(d.get("seed", 1))
	state.forced_rolls.clear()
	for roll_value in d.get("forced_rolls", []):
		state.forced_rolls.append(int(roll_value))
	return state
