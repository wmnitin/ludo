class_name PlayerCard
extends Control

var seat_index := 0
var _emoji := ""
var _emoji_until := 0


func show_emoji(text: String) -> void:
	_emoji = text
	_emoji_until = Time.get_ticks_msec() + 1400
	queue_redraw()


func _process(_delta: float) -> void:
	if _emoji != "" and Time.get_ticks_msec() > _emoji_until:
		_emoji = ""
		queue_redraw()


func refresh(state: MatchState, active_seat: int) -> void:
	set_meta("active", state.current == seat_index and state.phase != MatchState.PHASE_OVER)
	set_meta("state", state)
	visible = state.players[seat_index].active
	queue_redraw()
	modulate = Color.WHITE if state.current == seat_index else Color(0.72, 0.72, 0.72)


func _draw() -> void:
	var theme := Session.theme
	var state: MatchState = get_meta("state") if has_meta("state") else null
	if theme == null or state == null:
		return
	var seat: MatchState.Seat = state.players[seat_index]
	var on := state.current == seat_index and state.phase != MatchState.PHASE_OVER
	if on:
		var glow := theme.color_of(seat.color)
		draw_colored_polygon(WoodDraw.rounded(Rect2(Vector2.ZERO, size).grow(8), 24), Color(glow, 0.55))
	WoodDraw.panel(self, Rect2(Vector2.ZERO, size), 18, theme, false, Color(0.55, 0.36, 0.2, 0.42))
	var avatar := minf(size.x, size.y) * 0.42
	var avatar_rect := Rect2((size.x - avatar) * 0.5, size.y * 0.08, avatar, avatar)
	if theme.avatar_textures.size() > seat.avatar:
		WoodDraw.portrait(self, avatar_rect, theme.avatar_textures[seat.avatar], theme)
	var font := Session.ui_font()
	var name_size := int(clampf(size.y * 0.16, 22, 36))
	var name := seat.name
	var name_w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	var name_y := avatar_rect.end.y + name_size * 0.95
	WoodDraw.carved(self, font, Vector2((size.x - name_w) * 0.5, name_y), name, name_size, theme.text_cream, Color(theme.walnut_deep, 0.8))
	if on and seat.controller == "human_local":
		var chip := "YOU"
		var chip_size := int(clampf(size.y * 0.11, 14, 22))
		var chip_w := font.get_string_size(chip, HORIZONTAL_ALIGNMENT_LEFT, -1, chip_size).x + 16.0
		var chip_rect := Rect2(size.x - chip_w - 8.0, 8.0, chip_w, chip_size + 8.0)
		draw_colored_polygon(WoodDraw.rounded(chip_rect, chip_rect.size.y * 0.5), theme.color_of(seat.color))
		draw_string(font, Vector2(chip_rect.position.x + 8.0, chip_rect.position.y + chip_size), chip, HORIZONTAL_ALIGNMENT_LEFT, -1, chip_size, Color.WHITE)
	var tag := "Computer" if seat.controller == "bot" else "You"
	var tag_size := int(clampf(size.y * 0.12, 16, 26))
	var tag_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
	draw_string(font, Vector2((size.x - tag_w) * 0.5, name_y + tag_size * 1.15), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, Color(theme.cream, 0.82))
	if _emoji != "":
		draw_string(font, Vector2(size.x - 36, 28), _emoji, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, theme.ink)


func _one_human(state: MatchState) -> bool:
	var n := 0
	for seat in state.players:
		if seat.active and seat.controller == "human_local":
			n += 1
	return n == 1
