class_name RemoteController
extends PlayerController

## Future networked seat.
## A transport would send the legal moves to the peer and, when their choice
## arrives, call receive_remote_move(index). No transport is implemented.


func kind() -> String:
	return "remote"


func receive_remote_move(index: int) -> void:
	_emit_choice(index)
