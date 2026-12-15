class_name PawnToken
extends Control

signal pressed(seat_i: int, token_i: int)

var seat_i := 0
var token_i := 0
var tint := Color.WHITE
var selected := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func place_at(center: Vector2) -> void:
	# The foot of the pawn sits on the square, not the texture's midpoint.
	position = center - Vector2(size.x * 0.5, size.y * 0.78)


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	var shadow := Rect2(size.x * 0.16, size.y * 0.8, size.x * 0.68, size.y * 0.12)
	draw_colored_polygon(WoodDraw.rounded(shadow, shadow.size.y), Color(0, 0, 0, 0.22))
	var tex: Texture2D = null
	if theme.pawn_textures.size() > seat_i:
		tex = theme.pawn_textures[seat_i]
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2(0, size.y * 0.02), Vector2(size.x, size.y * 0.9)), false)
	else:
		draw_circle(Vector2(size.x * 0.5, size.y * 0.32), size.x * 0.28, tint)
		WoodDraw.fill(self, Rect2(size.x * 0.32, size.y * 0.48, size.x * 0.36, size.y * 0.34), 8.0, tint)
	if selected:
		draw_arc(Vector2(size.x * 0.5, size.y * 0.42), minf(size.x, size.y) * 0.42, 0.0, TAU, 28, Color(theme.cream, 0.95), 4.0, true)


func _gui_input(event: InputEvent) -> void:
	if mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(seat_i, token_i)
		accept_event()
