class_name DiceView
extends Control

signal roll_requested

var face := 1
var armed := false
var _spinning := false

const _PIPS: Array = [
	[],
	[Vector2(0.5, 0.5)],
	[Vector2(0.28, 0.28), Vector2(0.72, 0.72)],
	[Vector2(0.28, 0.28), Vector2(0.5, 0.5), Vector2(0.72, 0.72)],
	[Vector2(0.28, 0.28), Vector2(0.72, 0.28), Vector2(0.28, 0.72), Vector2(0.72, 0.72)],
	[Vector2(0.28, 0.28), Vector2(0.72, 0.28), Vector2(0.5, 0.5), Vector2(0.28, 0.72), Vector2(0.72, 0.72)],
	[Vector2(0.28, 0.24), Vector2(0.72, 0.24), Vector2(0.28, 0.5), Vector2(0.72, 0.5), Vector2(0.28, 0.76), Vector2(0.72, 0.76)],
]
const _PIP_COLORS: Array[Color] = [
	Color("d94b3d"), Color("3aa24f"), Color("e6b423"), Color("3b8fd0"), Color("f7f1e6"), Color("6e4124"),
]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pivot_offset = size * 0.5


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
	for i in 9:
		face = spinner.randi_range(1, 6)
		rotation = spinner.randf_range(-0.22, 0.22)
		queue_redraw()
		await get_tree().create_timer(0.045 + float(i) * 0.012).timeout
		if not is_instance_valid(self):
			return
	face = clampi(value, 1, 6)
	rotation = 0.0
	_spinning = false
	queue_redraw()


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	var rect := Rect2(Vector2.ZERO, size)
	WoodDraw.fill(self, rect, size.x * 0.18, theme.walnut_light)
	var inner := rect.grow(-size.x * 0.1)
	WoodDraw.fill(self, inner, size.x * 0.14, theme.cream)
	var pip_r := inner.size.x * 0.11
	var spots: Array = _PIPS[clampi(face, 1, 6)]
	for i in spots.size():
		var spot: Vector2 = spots[i]
		var at := inner.position + Vector2(spot.x * inner.size.x, spot.y * inner.size.y)
		draw_circle(at, pip_r, _PIP_COLORS[i % _PIP_COLORS.size()])
