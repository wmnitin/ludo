class_name SeatRow
extends Control

signal changed

var seat_index := 0
var player_name := "Mia"
var mode := "human_local" # human_local, bot, off

const _MODES: PackedStringArray = ["You", "Computer", "Off"]
## Opaque pixels of the setup pawn sprites sit just above the bitmap centre.
const PAWN_VISUAL_MID := 0.502
const PAWN_LEFT := 12.0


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
		return
	else:
		return
	if Session.audio != null:
		Session.audio.play("click")
	changed.emit()
	queue_redraw()
	accept_event()


func _name_column() -> Rect2:
	var left := PAWN_LEFT + size.y * 0.42 + 22.0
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
	var slot_w := size.y * 0.42
	if theme.pawn_textures.size() > seat_index and theme.pawn_textures[seat_index] != null:
		var tex := theme.pawn_textures[seat_index]
		var aspect := tex.get_width() / float(tex.get_height())
		var pw := slot_w
		var ph := pw / aspect
		if ph > size.y - 16.0:
			ph = size.y - 16.0
			pw = ph * aspect
		# Body and shadow share one sprite. Place that silhouette on the row centre.
		var at := Vector2(PAWN_LEFT + (slot_w - pw) * 0.5, size.y * 0.5 - ph * PAWN_VISUAL_MID)
		draw_texture_rect(tex, Rect2(at, Vector2(pw, ph)), false, Color.WHITE)
	var font := Session.ui_font()
	var name_size := int(clampf(size.y * 0.22, 24, 34))
	var name_col := _name_column()
	var seg := _segment_rect()
	# The name lives in the gap between the pawn and the mode pill, and shares the pill's vertical centre.
	var name_box := Rect2(name_col.position.x, seg.position.y, name_col.size.x, seg.size.y)
	var fitted := _ellipsis(font, player_name, name_size, name_box.size.x - 8.0)
	var text_w := font.get_string_size(fitted, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var name_baseline := WoodDraw.baseline(font, name_size, name_box)
	WoodDraw.carved(self, font, Vector2(name_box.position.x + (name_box.size.x - text_w) * 0.5, name_baseline), fitted, name_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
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
		var baseline := WoodDraw.baseline(font, font_size, piece)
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
	var piece_w := (seg.size.x - 8.0 - 12.0) / 3.0
	while font_size > 16:
		var widest := 0.0
		for text in _MODES:
			widest = maxf(widest, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
		if widest <= piece_w - 16.0:
			return font_size
		font_size -= 1
	return font_size


func _segment_pieces() -> Array[Rect2]:
	var seg := _segment_rect()
	var gap := 6.0
	var inner := Rect2(seg.position.x + 4.0, seg.position.y + 4.0, seg.size.x - 8.0, seg.size.y - 8.0)
	var piece_w := (inner.size.x - gap * 2.0) / 3.0
	var pieces: Array[Rect2] = []
	for i in 3:
		pieces.append(Rect2(inner.position.x + float(i) * (piece_w + gap), inner.position.y, piece_w, inner.size.y))
	return pieces
