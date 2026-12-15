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
	modulate = Color.WHITE if int(get_meta("active")) == 1 or state.current == seat_index else Color(0.92, 0.92, 0.92)


func _draw() -> void:
	var theme := Session.theme
	var state: MatchState = get_meta("state") if has_meta("state") else null
	if theme == null or state == null:
		return
	var seat: MatchState.Seat = state.players[seat_index]
	var on := state.current == seat_index and state.phase != MatchState.PHASE_OVER
	WoodDraw.panel(self, Rect2(Vector2.ZERO, size), 18, theme, false)
	if on:
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color(theme.cream, 0.18), false, 4.0)
	var avatar := size.y * 0.7
	var avatar_rect := Rect2(8, (size.y - avatar) * 0.5, avatar, avatar)
	if theme.avatar_textures.size() > seat.avatar:
		WoodDraw.portrait(self, avatar_rect, theme.avatar_textures[seat.avatar], theme)
	var font := Session.ui_font()
	var name_size := int(clampf(size.y * 0.34, 34, 48))
	WoodDraw.carved(self, font, Vector2(avatar_rect.end.x + 12, size.y * 0.42), seat.name, name_size, theme.text_cream, Color(theme.walnut_deep, 0.95))
	var tag := ""
	if seat.controller == "bot":
		tag = "Computer"
	elif seat.controller == "human_local" and _one_human(state):
		tag = "You"
	if tag != "":
		var tag_size := int(clampf(size.y * 0.2, 18, 30))
		var pill_x := avatar_rect.end.x + 10.0
		var max_w := maxf(36.0, size.x - 12.0 - pill_x)
		while tag_size > 14 and font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x + 20.0 > max_w:
			tag_size -= 1
		var pill_w := minf(font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x + 20.0, max_w)
		var pill_h := float(tag_size) + 10.0
		var pill := Rect2(pill_x, minf(size.y * 0.52, size.y - pill_h - 8.0), pill_w, pill_h)
		WoodDraw.fill(self, pill, pill.size.y * 0.5, theme.walnut_deep)
		var text_w := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size).x
		var baseline := pill.position.y + (pill.size.y + font.get_ascent(tag_size) + font.get_descent(tag_size)) * 0.5
		draw_string(font, Vector2(pill.position.x + (pill.size.x - text_w) * 0.5, baseline), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, tag_size, theme.text_cream)
	var pip := 8.0
	var pip_x := size.x - 18.0 - 4.0 * (pip * 2.0)
	for i in 4:
		var progress := int(seat.progress[i])
		var col := theme.cream_shadow
		if progress >= BoardGeometry.FINISH:
			col = theme.star
		elif progress >= 0:
			col = theme.color_of(seat.color)
		draw_circle(Vector2(pip_x + float(i) * pip * 2.2, size.y - 16), pip * 0.45, col)
	if _emoji != "":
		draw_string(font, Vector2(size.x - 46, 28), _emoji, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, theme.ink)


func _one_human(state: MatchState) -> bool:
	var n := 0
	for seat in state.players:
		if seat.active and seat.controller == "human_local":
			n += 1
	return n == 1
