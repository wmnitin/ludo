class_name SeatRow
extends Control

signal changed

var seat_index := 0
var player_name := "Mia"
var mode := "human_local" # human_local, bot, off

const _MODES: PackedStringArray = ["You", "Computer", "Off"]


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var seg := _segment_rect()
	if seg.has_point(event.position):
		var local_x: float = event.position.x - seg.position.x
		var index := clampi(int(local_x / (seg.size.x / 3.0)), 0, 2)
		mode = ["human_local", "bot", "off"][index]
	elif event.position.x < seg.position.x:
		player_name = Names.cycle(player_name, 1)
	else:
		return
	if Session.audio != null:
		Session.audio.play("click")
	changed.emit()
	queue_redraw()
	accept_event()


func _segment_rect() -> Rect2:
	var w := size.x * 0.48
	return Rect2(size.x - w - 14.0, size.y * 0.2, w, size.y * 0.6)


func _draw() -> void:
	var theme := Session.theme
	if theme == null:
		return
	modulate = Color(1, 1, 1, 1.0 if mode != "off" else 0.82)
	WoodDraw.panel(self, Rect2(Vector2.ZERO, size), 22, theme, false)
	var pawn_rect := Rect2(12, 6, size.y * 0.42, size.y - 12)
	if theme.pawn_textures.size() > seat_index and theme.pawn_textures[seat_index] != null:
		draw_texture_rect(theme.pawn_textures[seat_index], pawn_rect, false)
	var avatar := size.y * 0.62
	var avatar_rect := Rect2(pawn_rect.end.x + 8, (size.y - avatar) * 0.5, avatar, avatar)
	if theme.avatar_textures.size() > seat_index and theme.avatar_textures[seat_index] != null:
		draw_texture_rect(theme.avatar_textures[seat_index], avatar_rect, false)
	var font := Session.ui_font()
	var name_size := int(clampf(size.y * 0.26, 22, 36))
	WoodDraw.carved(self, font, Vector2(avatar_rect.end.x + 14, size.y * 0.64), player_name, name_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
	var seg := _segment_rect()
	WoodDraw.fill(self, seg, seg.size.y * 0.45, theme.walnut_deep)
	var current := 0 if mode == "human_local" else (1 if mode == "bot" else 2)
	var font_size := int(clampf(seg.size.y * 0.38, 16, 28))
	for i in 3:
		var piece := Rect2(seg.position.x + float(i) * seg.size.x / 3.0 + 4.0, seg.position.y + 4.0, seg.size.x / 3.0 - 8.0, seg.size.y - 8.0)
		var on := i == current
		if on:
			WoodDraw.fill(self, piece, piece.size.y * 0.45, theme.walnut_highlight)
		var text := _MODES[i]
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var pos := Vector2(piece.position.x + (piece.size.x - text_size.x) * 0.5, piece.position.y + (piece.size.y + text_size.y * 0.68) * 0.5)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.ink if on else theme.text_cream)
