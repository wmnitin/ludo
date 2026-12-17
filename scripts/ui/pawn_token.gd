class_name PawnToken
extends Control

signal pressed(seat_i: int, token_i: int)

## Pawn image is 401×788. The anchor is the middle of the base.
const IMAGE_SIZE := Vector2(802, 1576)
const ANCHOR_PX := Vector2(401, 1400)
const SHADOW_SIZE := Vector2(428, 186)

var seat_i := 0
var token_i := 0
var tint := Color.WHITE
var selected := false
var stack_count := 0
var badge_radius := 16.0
var tex: Texture2D
var shadow_tex: Texture2D
var _px := 0.16
var _anchor := ANCHOR_PX


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = false


func apply_scale(px_per_image: float) -> void:
	_px = px_per_image
	var tex_size := IMAGE_SIZE
	if tex != null:
		tex_size = tex.get_size()
	size = tex_size * px_per_image
	if tex_size.y > 1200.0:
		_anchor = ANCHOR_PX
	else:
		# Table pawns are cropped to the silhouette. The contact is the base lip.
		_anchor = Vector2(tex_size.x * 0.5, tex_size.y - 4.0)
	pivot_offset = _anchor * px_per_image


## `anchor` is the base-centre contact point, in parent pixels.
func place_at(anchor: Vector2) -> void:
	position = anchor - _anchor * _px


func anchor_point() -> Vector2:
	return position + _anchor * _px


func _process(_delta: float) -> void:
	if selected and visible:
		queue_redraw()


func _draw() -> void:
	var anchor := _anchor * _px
	if shadow_tex != null:
		var shadow_size := SHADOW_SIZE * _px
		draw_texture_rect(shadow_tex, Rect2(anchor - shadow_size * 0.5, shadow_size), false)
	else:
		var shadow_w := size.x * 0.62
		var shadow_h := maxf(3.0, size.x * 0.16)
		var oval := Rect2(anchor + Vector2(-shadow_w * 0.5, -shadow_h * 0.35), Vector2(shadow_w, shadow_h))
		draw_set_transform(oval.get_center(), 0.0, oval.size * 0.5)
		draw_circle(Vector2.ZERO, 1.0, Color(0.05, 0.03, 0.02, 0.38))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if tex != null:
		draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
	if selected:
		var pulse := 0.55 + 0.45 * sin(float(Time.get_ticks_msec()) / 160.0)
		var foot := anchor + Vector2(0, size.x * 0.04)
		var rad := maxf(12.0, size.x * 0.55)
		draw_arc(foot, rad, 0.0, TAU, 40, Color(1.0, 0.9, 0.4, 0.98), maxf(5.0, size.x * 0.12), true)
		draw_arc(foot, rad * 1.16, 0.0, TAU, 40, Color(1.0, 0.72, 0.16, 0.65 * pulse), maxf(3.0, size.x * 0.06), true)
	if Session != null and bool(Session.settings.get("colorblind", false)):
		var mark := "RGBY"[clampi(seat_i, 0, 3)]
		var font := Session.ui_font()
		var mark_size := maxi(12, int(size.x * 0.28))
		draw_string(font, Vector2(size.x * 0.38, size.y * 0.22), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, mark_size, Color.WHITE)
	if stack_count >= 4:
		var badge := Vector2(size.x * 0.9, size.y * 0.16)
		var rad := badge_radius
		draw_circle(badge + Vector2(1.2, 1.4), rad, Color(0, 0, 0, 0.45))
		draw_circle(badge, rad, Color(0.16, 0.09, 0.05))
		var font := Session.ui_font()
		var label := str(stack_count)
		var font_size := maxi(14, int(rad * 1.55))
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := Vector2(badge.x - text_size.x * 0.5, WoodDraw.baseline(font, font_size, Rect2(badge - Vector2(rad, rad), Vector2(rad * 2, rad * 2))))
		draw_string(font, baseline, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)


func _gui_input(event: InputEvent) -> void:
	if mouse_filter != Control.MOUSE_FILTER_STOP:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(seat_i, token_i)
		accept_event()
