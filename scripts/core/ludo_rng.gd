class_name LudoRng
extends RefCounted

## Small deterministic generator. The state is one integer, so a saved game
## resumes the same dice and bot choices.

var state: int = 1


func set_seed(s: int) -> void:
	state = s & 0xFFFFFFFF
	if state == 0:
		state = 1


func next_u32() -> int:
	var x := state
	x = (x ^ ((x << 13) & 0xFFFFFFFF)) & 0xFFFFFFFF
	x = (x ^ (x >> 17)) & 0xFFFFFFFF
	x = (x ^ ((x << 5) & 0xFFFFFFFF)) & 0xFFFFFFFF
	state = x
	return x


func randi_range(a: int, b: int) -> int:
	if b <= a:
		return a
	var span := b - a + 1
	return a + int(next_u32() % span)


func randf() -> float:
	# Do not call the global randf() from in here. A bare randf() inside this
	# class resolves to the engine generator and ignores `state`.
	return float(next_u32()) / 4294967296.0


func randf_range(a: float, b: float) -> float:
	return lerpf(a, b, float(next_u32()) / 4294967296.0)
