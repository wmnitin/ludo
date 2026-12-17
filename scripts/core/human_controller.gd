class_name HumanController
extends PlayerController

## Local human. The board calls submit() with the legal-move index they tapped.


func kind() -> String:
	return "human_local"


func submit(index: int) -> void:
	_emit_choice(index)
