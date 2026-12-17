class_name PlayerController
extends RefCounted

## A seat asks its controller for a move index into the legal-move list.
## Implementations: HumanController, BotController, RemoteController.
## RemoteController is the plug for a later networked player. This build
## never opens a connection.

signal move_ready(index: int)

var _open := false


func kind() -> String:
	return "none"


func begin(_state: MatchState, _moves: Array) -> void:
	_open = true


func cancel() -> void:
	_open = false


func _emit_choice(index: int) -> void:
	if not _open:
		return
	_open = false
	move_ready.emit(index)


static func make(seat: MatchState.Seat) -> PlayerController:
	match seat.controller:
		"human_local":
			return HumanController.new()
		"bot":
			var bot := BotController.new()
			bot.difficulty = seat.difficulty
			bot.personality = seat.personality
			return bot
		"remote":
			return RemoteController.new()
		_:
			return PlayerController.new()
