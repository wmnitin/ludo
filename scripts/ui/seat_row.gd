class_name SeatRow
extends Control

signal changed

var seat_index := 0
var player_name := "Mia"
var mode := "human_local" # human_local, bot, off


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if event.position.x > size.x * 0.58:
		mode = _next_mode(mode)
	else:
		player_name = Names.cycle(player_name, 1)
	if Session.audio != null:
		Session.audio.play("click")
	changed.emit()
	queue_redraw()
	accept_event()


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	modulate = Color(1, 1, 1, 1.0 if mode != "off" else 0.78)
	WoodDraw.panel(self, Rect2(Vector2.ZERO, size), 20, theme, false)
	var pawn_rect := Rect2(14, 8, size.y * 0.5, size.y - 16)
	if theme.pawn_textures.size() > seat_index:
		draw_texture_rect(theme.pawn_textures[seat_index], pawn_rect, false)
	var avatar_rect := Rect2(size.y * 0.62, 8, size.y - 16, size.y - 16)
	if theme.avatar_textures.size() > seat_index:
		draw_texture_rect(theme.avatar_textures[seat_index], avatar_rect, false)
	var font := ThemeDB.fallback_font
	var name_size := int(clampf(size.y * 0.28, 20, 34))
	var name_pos := Vector2(avatar_rect.end.x + 16, size.y * 0.62)
	draw_string(font, name_pos, player_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size, theme.ink)
	var pill := Rect2(size.x - size.x * 0.34, size.y * 0.22, size.x * 0.3, size.y * 0.56)
	var pill_color := theme.walnut_dark if mode != "off" else theme.walnut_deep
	WoodDraw.fill(self, pill, pill.size.y * 0.5, pill_color)
	var caption := "You" if mode == "human_local" else ("Computer" if mode == "bot" else "Off")
	var cap_size := int(clampf(pill.size.y * 0.42, 16, 28))
	var cap := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_size)
	var cap_x := pill.position.x + 14.0 if mode != "off" else pill.end.x - cap.x - 14.0
	draw_string(font, Vector2(cap_x, pill.position.y + (pill.size.y + cap.y * 0.7) * 0.5), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, cap_size, theme.text_cream)
	var knob_r := pill.size.y * 0.32
	var knob_x := pill.end.x - knob_r - 8.0 if mode != "off" else pill.position.x + knob_r + 8.0
	draw_circle(Vector2(knob_x, pill.position.y + pill.size.y * 0.5), knob_r, theme.cream)


static func _next_mode(current: String) -> String:
	match current:
		"human_local":
			return "bot"
		"bot":
			return "off"
		_:
			return "human_local"
