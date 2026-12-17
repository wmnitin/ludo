class_name BotController
extends PlayerController

var difficulty := 1
var personality := 1


func kind() -> String:
	return "bot"


func begin(state: MatchState, moves: Array) -> void:
	super.begin(state, moves)
	var index := BotAI.choose(state, moves, difficulty, personality, state.bot_rng)
	call_deferred("_emit_choice", index)
