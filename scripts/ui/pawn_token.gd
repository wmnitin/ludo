class_name PawnToken
extends Control

signal pressed(seat_i: int, token_i: int)

var seat_i := 0
var token_i := 0
var tint := Color.WHITE
var selected := false
var stack_count := 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func place_at(center: Vector2) -> void:
	position = center - size * 0.5


func _process(_delta: float) -> void:
	if selected and visible:
		queue_redraw()


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	var shadow := Rect2(size.x * 0.08, size.y * 0.78, size.x * 0.84, size.y * 0.16)
	draw_colored_polygon(WoodDraw.rounded(shadow, shadow.size.y * 0.5), Color(0.12, 0.06, 0.03, 0.35))
	var tex: Texture2D = null
	if theme.pawn_textures.size() > seat_i:
		tex = theme.pawn_textures[seat_i]
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
		var gleam := Rect2(size.x * 0.28, size.y * 0.08, size.x * 0.22, size.y * 0.12)
		draw_colored_polygon(WoodDraw.rounded(gleam, gleam.size.y), Color(1, 1, 1, 0.28))
	else:
		draw_circle(Vector2(size.x * 0.5, size.y * 0.32), size.x * 0.28, tint)
		WoodDraw.fill(self, Rect2(size.x * 0.32, size.y * 0.48, size.x * 0.36, size.y * 0.34), 8.0, tint)
	if selected:
		var pulse := 0.45 + 0.35 * sin(float(Time.get_ticks_msec()) / 180.0)
		draw_arc(size * 0.5, minf(size.x, size.y) * 0.46, 0.0, TAU, 24, Color(theme.cream, pulse), 2.5, true)
	if stack_count > 1:
		var badge := Vector2(size.x * 0.78, size.y * 0.18)
		var rad := minf(size.x, size.y) * 0.34
		draw_circle(badge + Vector2(1, 1), rad, Color(0, 0, 0, 0.35))
		draw_circle(badge, rad, Color(0.18, 0.1, 0.06, 0.92))
		var font := Session.ui_font()
		var label := str(stack_count)
		var font_size := int(rad * 1.7)
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(font, badge - Vector2(text_size.x * 0.5, -font.get_ascent(font_size) * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.cream)


func _gui_input(event: InputEvent) -> void:
	if mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(seat_i, token_i)
		accept_event()
