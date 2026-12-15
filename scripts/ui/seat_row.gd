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
		var index := 0
		var pieces := _segment_pieces()
		for i in pieces.size():
			if (pieces[i] as Rect2).has_point(event.position):
				index = i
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


func _name_column() -> Rect2:
	var avatar := size.y * 0.62
	var left := 12.0 + size.y * 0.42 + 8.0 + avatar + 14.0
	var col_w := clampf(size.x * 0.16, 108.0, 168.0)
	var max_col := size.x - left - size.x * 0.46 - 36.0
	col_w = minf(col_w, maxf(88.0, max_col))
	return Rect2(left, 0.0, col_w, size.y)


func _segment_rect() -> Rect2:
	var h := size.y * 0.42
	var left := _name_column().end.x + 22.0
	return Rect2(left, (size.y - h) * 0.5, maxf(160.0, size.x - left - 14.0), h)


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
		WoodDraw.portrait(self, avatar_rect, theme.avatar_textures[seat_index], theme)
	var font := Session.ui_font()
	var name_size := int(clampf(size.y * 0.22, 24, 34))
	var name_col := _name_column()
	var name_baseline := (size.y + font.get_ascent(name_size) + font.get_descent(name_size)) * 0.5
	var fitted := _ellipsis(font, player_name, name_size, name_col.size.x - 8.0)
	WoodDraw.carved(self, font, Vector2(name_col.position.x, name_baseline), fitted, name_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
	var seg := _segment_rect()
	WoodDraw.fill(self, seg, seg.size.y * 0.5, theme.walnut_deep)
	var current := 0 if mode == "human_local" else (1 if mode == "bot" else 2)
	var font_size := _segment_font_size(seg)
	var pieces := _segment_pieces()
	for i in 3:
		var piece: Rect2 = pieces[i]
		var on := i == current
		if on:
			WoodDraw.fill(self, piece, piece.size.y * 0.5, theme.cream)
		var text := _MODES[i]
		var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var baseline := piece.position.y + (piece.size.y + font.get_ascent(font_size) + font.get_descent(font_size)) * 0.5
		var pos := Vector2(piece.position.x + (piece.size.x - text_size.x) * 0.5, baseline)
		if on:
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.ink)
		else:
			WoodDraw.carved(self, font, pos, text, font_size, theme.text_cream, Color(theme.walnut_deep, 0.9))


func _ellipsis(font: Font, text: String, font_size: int, max_w: float) -> String:
	if font == null or font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= max_w:
		return text
	var cut := text
	while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_w:
		cut = cut.substr(0, cut.length() - 1)
	return cut + "…"


func _segment_font_size(seg: Rect2) -> int:
	var font := Session.ui_font()
	var font_size := int(clampf(seg.size.y * 0.46, 20, 32))
	if font == null:
		return font_size
	while font_size > 18:
		var used := 0.0
		for text in _MODES:
			used += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 36.0
		if used <= seg.size.x - 8.0:
			return font_size
		font_size -= 1
	return font_size


func _segment_pieces() -> Array[Rect2]:
	var seg := _segment_rect()
	var font := Session.ui_font()
	var font_size := _segment_font_size(seg)
	var widths: Array[float] = []
	var used := 0.0
	for text in _MODES:
		var w := 80.0
		if font != null:
			w = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 36.0
		widths.append(w)
		used += w
	var scale := 1.0
	if used > seg.size.x - 8.0:
		scale = (seg.size.x - 8.0) / used
	var pieces: Array[Rect2] = []
	var x := seg.position.x + 4.0
	for i in 3:
		var piece_w := widths[i] * scale
		pieces.append(Rect2(x, seg.position.y + 4.0, piece_w, seg.size.y - 8.0))
		x += piece_w
	return pieces
