class_name ReactionView
extends Control

## Cartoon reaction played in the dice spot. Tap skips it.

signal finished

var _kind := ""
var _color := Color.WHITE
var _t := 0.0
var _playing := false
var _generation := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func play(kind: String, color: Color) -> void:
	_generation += 1
	var gen := _generation
	_kind = kind
	_color = color
	_t = 0.0
	_playing = true
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	var limit := 2.2
	while _playing and _t < limit and gen == _generation:
		_t += get_process_delta_time()
		queue_redraw()
		await get_tree().process_frame
		if not is_instance_valid(self):
			return
	if gen == _generation and _playing:
		_end()


func skip() -> void:
	if _playing:
		_end()


func _end() -> void:
	_playing = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		skip()
		accept_event()


func _draw() -> void:
	if not _playing:
		return
	var center := size * 0.5
	var bob := sin(_t * 8.0) * size.y * 0.03
	var squash := 1.0
	if _kind == "excited" or _kind == "happy" or _kind == "win":
		bob = absf(sin(_t * 7.0)) * size.y * 0.08
		squash = 1.0 - absf(sin(_t * 7.0)) * 0.12
	elif _kind == "crying" or _kind == "slap":
		bob = sin(_t * 18.0) * size.y * 0.02
	var body := Vector2(size.x * 0.42, size.y * 0.62 * squash)
	var origin := center + Vector2(0, bob - body.y * 0.05)
	draw_circle(origin + Vector2(0, body.y * 0.42), body.x * 0.55, Color(0, 0, 0, 0.18))
	draw_colored_polygon(PackedVector2Array([
		origin + Vector2(-body.x * 0.28, -body.y * 0.05),
		origin + Vector2(body.x * 0.28, -body.y * 0.05),
		origin + Vector2(body.x * 0.55, body.y * 0.48),
		origin + Vector2(-body.x * 0.55, body.y * 0.48),
	]), _color)
	var head := origin + Vector2(0, -body.y * 0.28)
	var hr := body.x * 0.42
	draw_circle(head, hr, _color)
	draw_circle(head + Vector2(-hr * 0.22, -hr * 0.28), hr * 0.22, Color(1, 1, 1, 0.55))
	_face(head, hr)
	if _kind == "win":
		_trophy(origin + Vector2(0, -body.y * 0.95))
	if _kind == "excited":
		_arms(origin, body, true)
	if _kind == "slap" or _kind == "angry":
		_arms(origin, body, false)


func _face(head: Vector2, hr: float) -> void:
	var eye := hr * 0.28
	var look := Vector2.ZERO
	var brow := 0.0
	var mouth := "smile"
	match _kind:
		"crying":
			brow = 0.35
			mouth = "sad"
		"smug":
			look = Vector2(eye * 0.2, 0)
			brow = -0.15
			mouth = "smirk"
		"angry", "slap":
			brow = 0.45
			mouth = "flat"
		"excited", "happy", "win":
			mouth = "open"
	for side in [-1.0, 1.0]:
		var at := head + Vector2(side * hr * 0.38, -hr * 0.05) + look
		draw_circle(at, eye, Color.WHITE)
		draw_circle(at + Vector2(0, eye * 0.05), eye * 0.48, Color(0.1, 0.08, 0.08))
		draw_circle(at + Vector2(-eye * 0.2, -eye * 0.25), eye * 0.18, Color.WHITE)
		var by := at + Vector2(0, -eye * 1.35)
		draw_line(by + Vector2(-eye, brow * eye * side), by + Vector2(eye, -brow * eye * side), Color(0.15, 0.08, 0.06), maxf(3.0, hr * 0.08), true)
	var mouth_at := head + Vector2(0, hr * 0.38)
	if mouth == "sad":
		draw_arc(mouth_at + Vector2(0, hr * 0.15), hr * 0.28, PI * 1.15, PI * 1.85, 12, Color(0.25, 0.05, 0.05), 3.0, true)
		draw_line(head + Vector2(-hr * 0.38, hr * 0.15), head + Vector2(-hr * 0.5, hr * 0.55), Color(0.45, 0.75, 0.95), 3.0, true)
	elif mouth == "open":
		draw_circle(mouth_at, hr * 0.18, Color(0.35, 0.08, 0.08))
	elif mouth == "smirk":
		draw_line(mouth_at + Vector2(-hr * 0.2, 0), mouth_at + Vector2(hr * 0.28, -hr * 0.08), Color(0.25, 0.05, 0.05), 3.0, true)
	else:
		draw_line(mouth_at + Vector2(-hr * 0.22, 0), mouth_at + Vector2(hr * 0.22, 0), Color(0.25, 0.05, 0.05), 3.0, true)


func _arms(origin: Vector2, body: Vector2, up: bool) -> void:
	var y := -body.y * 0.15 if up else body.y * 0.05
	var spread := body.x * (0.95 if up else 0.7)
	draw_line(origin + Vector2(-body.x * 0.2, 0), origin + Vector2(-spread, y), _color.darkened(0.15), 8.0, true)
	draw_line(origin + Vector2(body.x * 0.2, 0), origin + Vector2(spread, y), _color.darkened(0.15), 8.0, true)
	draw_circle(origin + Vector2(-spread, y), 7.0, _color)
	draw_circle(origin + Vector2(spread, y), 7.0, _color)


func _trophy(at: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-16, 8), at + Vector2(16, 8), at + Vector2(12, -14), at + Vector2(-12, -14),
	]), Color("e2b341"))
	draw_rect(Rect2(at + Vector2(-8, 8), Vector2(16, 8)), Color("c4922a"))
