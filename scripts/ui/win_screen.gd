class_name WinScreen
extends Control

signal home
signal replay

var state: MatchState
var _bits: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	for i in 28:
		_bits.append({
			"p": Vector2(randf_range(40.0, 1040.0), randf_range(-360.0, 1500.0) if i % 2 == 0 else randf_range(-900.0, -60.0)),
			"v": Vector2(randf_range(-36.0, 36.0), randf_range(90.0, 200.0)),
			"c": i % 5,
			"s": randf_range(7.0, 14.0),
			"spin": randf() * TAU,
		})
	resized.connect(_layout)
	call_deferred("_layout")


func show_result(match_state: MatchState) -> void:
	state = match_state
	var heading: Label = get_node("Heading")
	if state == null or state.ranks.is_empty():
		heading.text = "Game over"
		return
	var winner: MatchState.Seat = state.players[state.ranks[0]]
	heading.text = "%s wins" % winner.name
	get_node("Places").queue_redraw()
	get_node("Hero").queue_redraw()


func _build() -> void:
	WoodDraw.add_background(self)
	var confetti := Control.new()
	confetti.name = "Confetti"
	confetti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confetti.draw.connect(_draw_confetti)
	add_child(confetti)
	var hero := Control.new()
	hero.name = "Hero"
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero.draw.connect(_draw_hero)
	add_child(hero)
	var heading := Label.new()
	heading.name = "Heading"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 60)
	if Session.theme != null:
		heading.add_theme_color_override("font_color", Session.theme.text_cream)
	add_child(heading)
	var places := Control.new()
	places.name = "Places"
	places.mouse_filter = Control.MOUSE_FILTER_IGNORE
	places.draw.connect(_draw_places)
	add_child(places)
	var again := WoodButton.new()
	again.name = "Again"
	again.text = "Play again"
	again.pressed.connect(func() -> void: replay.emit())
	add_child(again)
	var home_button := WoodButton.new()
	home_button.name = "Home"
	home_button.text = "Home"
	home_button.pressed.connect(func() -> void: home.emit())
	add_child(home_button)
	Session.apply_font(self)


func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.y < 10.0:
		return
	WoodDraw.fit_linen(self)
	var confetti := get_node("Confetti") as Control
	confetti.position = Vector2.ZERO
	confetti.size = vp
	var inset := SafeArea.insets(self)
	var width := minf(820.0, vp.x - 64.0)
	var hero: Control = get_node("Hero")
	hero.position = Vector2((vp.x - width) * 0.5, inset.y + 36.0)
	hero.size = Vector2(width, 280)
	var heading: Control = get_node("Heading")
	heading.position = Vector2(hero.position.x, hero.position.y + 150)
	heading.size = Vector2(width, 80)
	var places: Control = get_node("Places")
	places.position = Vector2(hero.position.x, hero.position.y + hero.size.y + 24)
	places.size = Vector2(width, minf(420.0, vp.y * 0.32))
	var again: Control = get_node("Again")
	again.position = Vector2((vp.x - width) * 0.5, vp.y - inset.w - 250)
	again.size = Vector2(width, 108)
	var home_button: Control = get_node("Home")
	home_button.position = Vector2(again.position.x, again.position.y + 124)
	home_button.size = again.size


func _draw_hero() -> void:
	var hero: Control = get_node("Hero")
	var theme := Session.theme
	if theme == null:
		return
	WoodDraw.plaque(hero, Rect2(Vector2.ZERO, hero.size), theme)
	if state == null or state.ranks.is_empty():
		return
	var winner: MatchState.Seat = state.players[state.ranks[0]]
	if theme.avatar_textures.size() > winner.avatar and theme.avatar_textures[winner.avatar] != null:
		hero.draw_texture_rect(theme.avatar_textures[winner.avatar], Rect2(36, 36, 120, 120), false)
	if theme.pawn_textures.size() > winner.color and theme.pawn_textures[winner.color] != null:
		hero.draw_texture_rect(theme.pawn_textures[winner.color], Rect2(hero.size.x - 130, 24, 90, 130), false)


func _draw_places() -> void:
	var places: Control = get_node("Places")
	var theme := Session.theme
	if theme == null or state == null:
		return
	var count := maxi(state.ranks.size(), 1)
	var gap := 10.0
	var row_h := (places.size.y - gap * float(count - 1)) / float(count)
	var font := Session.ui_font()
	for place in state.ranks.size():
		var seat: MatchState.Seat = state.players[state.ranks[place]]
		var rect := Rect2(0, float(place) * (row_h + gap), places.size.x, row_h)
		WoodDraw.panel(places, rect, 16, theme, false)
		var tag := "Computer" if seat.controller == "bot" else ""
		var line := "%d   %s" % [place + 1, seat.name]
		var font_size := int(clampf(row_h * 0.38, 20, 34))
		places.draw_string(font, Vector2(24, rect.position.y + row_h * 0.68), line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, theme.text_cream)
		if tag != "":
			var tag_size := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4)
			places.draw_string(font, Vector2(rect.size.x - tag_size.x - 24, rect.position.y + row_h * 0.66), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size - 4, theme.walnut_highlight)


func _process(delta: float) -> void:
	if size.y < 100.0:
		return
	for bit in _bits:
		bit.p += bit.v * delta
		bit.v.y += 160.0 * delta
		bit.spin += delta * 2.0
		if bit.p.y > size.y + 40.0:
			bit.p = Vector2(randf_range(20.0, size.x - 20.0), randf_range(-280.0, -40.0))
			bit.v = Vector2(randf_range(-30.0, 30.0), randf_range(80.0, 170.0))
	var confetti := get_node_or_null("Confetti") as Control
	if confetti != null:
		confetti.queue_redraw()


func _draw_confetti() -> void:
	var theme := Session.theme
	var confetti := get_node_or_null("Confetti") as CanvasItem
	if theme == null or confetti == null:
		return
	var colors: Array[Color] = [theme.pawn_red, theme.pawn_green, theme.pawn_yellow, theme.pawn_blue, theme.walnut_light]
	for bit in _bits:
		var p: Vector2 = bit.p
		if p.y < -8.0:
			continue
		var col: Color = colors[int(bit.c) % colors.size()]
		confetti.draw_circle(p, float(bit.s), col)
