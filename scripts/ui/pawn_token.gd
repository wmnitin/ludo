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
	var col := theme.color_of(seat_i)
	if selected:
		var pulse := 0.2 + 0.12 * sin(float(Time.get_ticks_msec()) / 200.0)
		draw_circle(Vector2(size.x * 0.5, size.y * 0.55), size.x * 0.58, Color(col, pulse))
	var shadow := Rect2(size.x * 0.02, size.y * 0.84, size.x * 0.96, size.y * 0.14)
	draw_colored_polygon(WoodDraw.rounded(shadow, shadow.size.y * 0.5), Color(0.1, 0.05, 0.02, 0.38))
	var base := Rect2(size.x * 0.06, size.y * 0.7, size.x * 0.88, size.y * 0.16)
	draw_colored_polygon(WoodDraw.rounded(base, base.size.y * 0.45), col.darkened(0.38))
	draw_colored_polygon(WoodDraw.rounded(base.grow(-1.5), base.size.y * 0.4), col.darkened(0.12))
	var body := PackedVector2Array([
		Vector2(size.x * 0.32, size.y * 0.4),
		Vector2(size.x * 0.68, size.y * 0.4),
		Vector2(size.x * 0.86, size.y * 0.76),
		Vector2(size.x * 0.14, size.y * 0.76),
	])
	draw_colored_polygon(body, col.darkened(0.22))
	draw_colored_polygon(PackedVector2Array([
		Vector2(size.x * 0.38, size.y * 0.4),
		Vector2(size.x * 0.58, size.y * 0.4),
		Vector2(size.x * 0.7, size.y * 0.76),
		Vector2(size.x * 0.28, size.y * 0.76),
	]), Color(col.lightened(0.18), 0.55))
	var head := Vector2(size.x * 0.5, size.y * 0.28)
	var head_r := size.x * 0.3
	draw_circle(head + Vector2(1.2, 1.6), head_r, col.darkened(0.35))
	draw_circle(head, head_r, col)
	draw_circle(head + Vector2(-head_r * 0.28, -head_r * 0.32), head_r * 0.38, Color(1, 1, 1, 0.72))
	if stack_count > 1:
		var rad := size.x * 0.26
		var badge := Vector2(size.x * 0.86, size.y * 0.08)
		draw_circle(badge + Vector2(1, 1), rad, Color(0, 0, 0, 0.4))
		draw_circle(badge, rad, Color(0.1, 0.06, 0.03))
		var font := Session.ui_font()
		var label := str(stack_count)
		var font_size := maxi(14, int(rad * 2.05))
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := badge + Vector2(-text_size.x * 0.5, font.get_ascent(font_size) * 0.35)
		draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(seat_i, token_i)
		accept_event()
