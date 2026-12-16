class_name DiceView
extends Control

signal roll_requested

var face := 1
var armed := false
var turn_color := Color(0.77, 0.44, 0.24)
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
	var theme := Session.theme
	if theme == null:
		return
	var rect := Rect2(Vector2(size.x * 0.08, size.y * 0.08), size * 0.84)
	draw_colored_polygon(WoodDraw.rounded(rect.grow(size.x * 0.05), size.x * 0.18), Color(0.15, 0.08, 0.04, 0.28))
	draw_colored_polygon(WoodDraw.rounded(rect, size.x * 0.16), Color("f6e7cc"))
	var shade := Rect2(rect.position + Vector2(rect.size.x * 0.55, rect.size.y * 0.18), Vector2(rect.size.x * 0.4, rect.size.y * 0.7))
	draw_colored_polygon(WoodDraw.rounded(shade, size.x * 0.1), Color(0.72, 0.58, 0.4, 0.28))
	var sheen := Rect2(rect.position + Vector2(size.x * 0.1, size.y * 0.08), Vector2(rect.size.x * 0.42, rect.size.y * 0.22))
	draw_colored_polygon(WoodDraw.rounded(sheen, size.x * 0.08), Color(1, 1, 1, 0.4))
	var pip_r := rect.size.x * 0.075
	var spots: Array = _PIPS[clampi(face, 1, 6)]
	for spot in spots:
		var at: Vector2 = rect.position + Vector2(float(spot.x) * rect.size.x, float(spot.y) * rect.size.y)
		var red := Color("d23b32")
		draw_circle(at + Vector2(1.0, 1.2), pip_r, Color(0.4, 0.08, 0.06, 0.35))
		draw_circle(at, pip_r, red)
		draw_circle(at + Vector2(-pip_r * 0.28, -pip_r * 0.28), pip_r * 0.22, Color(1, 0.75, 0.7, 0.45))
