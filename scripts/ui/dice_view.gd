class_name DiceView
extends Control

signal roll_requested

var face := 1
var armed := false
var turn_color := Color(0.77, 0.44, 0.24)
var _spinning := false
var _faces: Array[Texture2D] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pivot_offset = size * 0.5
	for value in 6:
		_faces.append(load("res://assets/board3d/die-%d.png" % (value + 1)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size * 0.5


func _process(_delta: float) -> void:
	if armed and not _spinning:
		var pulse := 1.0 + sin(float(Time.get_ticks_msec()) / 160.0) * 0.045
		scale = Vector2(pulse, pulse)
	elif not _spinning:
		scale = Vector2.ONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if armed and not _spinning:
			roll_requested.emit()
			accept_event()


func animate_to(value: int) -> void:
	_spinning = true
	armed = false
	scale = Vector2.ONE
	if Session.audio != null:
		Session.audio.play("roll")
	var spinner := RandomNumberGenerator.new()
	spinner.randomize()
	for i in 10:
		face = spinner.randi_range(1, 6)
		rotation = spinner.randf_range(-0.45, 0.45)
		scale = Vector2(1.0 + spinner.randf_range(-0.06, 0.08), 1.0 + spinner.randf_range(-0.08, 0.06))
		queue_redraw()
		await get_tree().create_timer(0.04 + float(i) * 0.014).timeout
		if not is_instance_valid(self):
			return
	face = clampi(value, 1, 6)
	rotation = 0.0
	scale = Vector2.ONE
	_spinning = false
	queue_redraw()


func _draw() -> void:
	var index := clampi(face, 1, 6) - 1
	if index < _faces.size() and _faces[index] != null:
		draw_texture_rect(_faces[index], Rect2(Vector2.ZERO, size), false)
